-- RealRPG Business System - Rank Management

---@param businessId string
---@return table
function RealRPG.GetRanks(businessId)
    local ranks = MySQL.query.await([[
        SELECT * FROM `realrpg_ranks` WHERE `business_id` = ? ORDER BY `grade` DESC
    ]], { businessId })

    for _, rank in ipairs(ranks or {}) do
        if rank.permissions then
            rank.permissions = json.decode(rank.permissions) or {}
        end
    end

    return ranks or {}
end

---@param businessId string
---@param data table { name, grade, salary, permissions }
---@param source number
---@return table
function RealRPG.CreateRank(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_ranks')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to manage ranks' }
    end

    -- Check max ranks
    local currentCount = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_ranks` WHERE `business_id` = ?',
        { businessId }
    )

    if currentCount >= Config.MaxRanksPerBusiness then
        return { success = false, message = 'Maximum rank limit reached' }
    end

    -- Validate
    if not data.name or #data.name < 1 then
        return { success = false, message = 'Rank name is required' }
    end

    local insertId = MySQL.insert.await([[
        INSERT INTO `realrpg_ranks` (`business_id`, `name`, `grade`, `salary`, `permissions`)
        VALUES (?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.name,
        data.grade or 1,
        data.salary or Config.DefaultSalary,
        json.encode(data.permissions or {})
    })

    RealRPG.AddLog(businessId, 'rank_created', ('%s created rank "%s"'):format(playerName, data.name), playerName)

    return { success = true, message = 'Rank created successfully', rank_id = insertId }
end

---@param businessId string
---@param rankId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdateRank(businessId, rankId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_ranks')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local rank = MySQL.single.await(
        'SELECT * FROM `realrpg_ranks` WHERE `id` = ? AND `business_id` = ?',
        { rankId, businessId }
    )

    if not rank then
        return { success = false, message = 'Rank not found' }
    end

    local updates = {}
    local params = {}

    if data.name then
        table.insert(updates, '`name` = ?')
        table.insert(params, data.name)
    end

    if data.grade then
        table.insert(updates, '`grade` = ?')
        table.insert(params, data.grade)
    end

    if data.salary ~= nil then
        table.insert(updates, '`salary` = ?')
        table.insert(params, data.salary)
    end

    if data.permissions then
        table.insert(updates, '`permissions` = ?')
        table.insert(params, json.encode(data.permissions))
    end

    if #updates == 0 then
        return { success = false, message = 'No changes' }
    end

    table.insert(params, rankId)
    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_ranks` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'rank_updated', ('%s updated rank "%s"'):format(playerName, data.name or rank.name), playerName)

    return { success = true, message = 'Rank updated successfully' }
end

---@param businessId string
---@param rankId number
---@param source number
---@return table
function RealRPG.DeleteRank(businessId, rankId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_ranks')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local rank = MySQL.single.await(
        'SELECT * FROM `realrpg_ranks` WHERE `id` = ? AND `business_id` = ?',
        { rankId, businessId }
    )

    if not rank then
        return { success = false, message = 'Rank not found' }
    end

    -- Check if any employees have this rank
    local employeesWithRank = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_employees` WHERE `rank_id` = ?',
        { rankId }
    )

    if employeesWithRank > 0 then
        return { success = false, message = 'Cannot delete rank - employees are assigned to it. Reassign them first.' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_ranks` WHERE `id` = ? AND `business_id` = ?',
        { rankId, businessId }
    )

    RealRPG.AddLog(businessId, 'rank_deleted', ('%s deleted rank "%s"'):format(playerName, rank.name), playerName)

    return { success = true, message = 'Rank deleted successfully' }
end
