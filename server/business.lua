-- RealRPG Business System - Business CRUD Operations

---@param data table { name, label, category, description, logo_url }
---@param source number
---@return table|nil
function RealRPG.CreateBusiness(source, data)
    if not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    if not identifier then
        return { success = false, message = 'Player not found' }
    end

    -- Validate data
    if not data.name or not data.label or not data.category then
        return { success = false, message = 'Missing required fields' }
    end

    data.name = RealRPG.Trim(data.name):lower():gsub('%s+', '_')
    data.label = RealRPG.Trim(data.label)

    -- Check if business name already exists
    local existing = MySQL.scalar.await('SELECT COUNT(*) FROM `realrpg_businesses` WHERE `name` = ?', { data.name })
    if existing > 0 then
        return { success = false, message = 'A business with this name already exists' }
    end

    -- Generate unique business ID
    local businessId = RealRPG.GenerateId()

    -- Insert business
    local insertId = MySQL.insert.await([[
        INSERT INTO `realrpg_businesses` (`business_id`, `name`, `label`, `category`, `owner_identifier`, `owner_name`, `description`, `logo_url`, `balance`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.name,
        data.label,
        data.category,
        data.owner_identifier or identifier,
        data.owner_name or playerName,
        data.description or '',
        data.logo_url or '',
        data.starting_balance or 0
    })

    if not insertId then
        return { success = false, message = 'Database error while creating business' }
    end

    -- Create default ranks
    for _, rank in ipairs(Config.DefaultRanks) do
        local salary = Config.DefaultSalary
        if rank.grade == 4 then salary = 0 end -- Owner doesn't get salary

        MySQL.insert.await([[
            INSERT INTO `realrpg_ranks` (`business_id`, `name`, `grade`, `salary`, `permissions`)
            VALUES (?, ?, ?, ?, ?)
        ]], {
            businessId,
            rank.name,
            rank.grade,
            salary,
            json.encode(rank.permissions)
        })
    end

    -- Add owner as employee with Owner rank
    local ownerRank = MySQL.scalar.await([[
        SELECT `id` FROM `realrpg_ranks` WHERE `business_id` = ? AND `grade` = 4
    ]], { businessId })

    if ownerRank then
        local ownerIdentifier = data.owner_identifier or identifier
        local ownerName = data.owner_name or playerName

        MySQL.insert.await([[
            INSERT INTO `realrpg_employees` (`business_id`, `identifier`, `name`, `rank_id`)
            VALUES (?, ?, ?, ?)
        ]], {
            businessId,
            ownerIdentifier,
            ownerName,
            ownerRank
        })
    end

    -- Log creation
    RealRPG.AddLog(businessId, 'business_created', ('Business "%s" created by %s'):format(data.label, playerName), playerName)

    RealRPG.Debug(('Business "%s" (%s) created by %s'):format(data.label, businessId, playerName))

    return {
        success = true,
        message = 'Business created successfully',
        business_id = businessId
    }
end

---@param businessId string
---@return table|nil
function RealRPG.GetBusiness(businessId)
    local business = MySQL.single.await([[
        SELECT * FROM `realrpg_businesses` WHERE `business_id` = ?
    ]], { businessId })

    if business and business.settings then
        business.settings = json.decode(business.settings) or {}
    end

    return business
end

---@param identifier string
---@return table
function RealRPG.GetPlayerBusinesses(identifier)
    -- Get businesses where player is owner
    local owned = MySQL.query.await([[
        SELECT b.* FROM `realrpg_businesses` b
        WHERE b.`owner_identifier` = ?
        ORDER BY b.`created_at` DESC
    ]], { identifier })

    -- Get businesses where player is employee
    local employed = MySQL.query.await([[
        SELECT b.*, e.`rank_id`, r.`name` as `rank_name`, r.`grade` as `rank_grade`, r.`permissions` as `rank_permissions`
        FROM `realrpg_businesses` b
        INNER JOIN `realrpg_employees` e ON e.`business_id` = b.`business_id`
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`identifier` = ?
        ORDER BY b.`created_at` DESC
    ]], { identifier })

    -- Parse permissions JSON
    for _, biz in ipairs(employed) do
        if biz.rank_permissions then
            biz.rank_permissions = json.decode(biz.rank_permissions) or {}
        end
        if biz.settings then
            biz.settings = json.decode(biz.settings) or {}
        end
    end

    for _, biz in ipairs(owned) do
        if biz.settings then
            biz.settings = json.decode(biz.settings) or {}
        end
    end

    return {
        owned = owned or {},
        employed = employed or {}
    }
end

---@return table
function RealRPG.GetAllBusinesses()
    local businesses = MySQL.query.await([[
        SELECT * FROM `realrpg_businesses` ORDER BY `created_at` DESC
    ]], {})

    for _, biz in ipairs(businesses or {}) do
        if biz.settings then
            biz.settings = json.decode(biz.settings) or {}
        end
    end

    return businesses or {}
end

---@param businessId string
---@param data table
---@param source number
---@return table
function RealRPG.UpdateBusiness(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check permissions
    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_settings')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local updates = {}
    local params = {}

    if data.label then
        table.insert(updates, '`label` = ?')
        table.insert(params, data.label)
    end

    if data.description ~= nil then
        table.insert(updates, '`description` = ?')
        table.insert(params, data.description)
    end

    if data.logo_url ~= nil then
        table.insert(updates, '`logo_url` = ?')
        table.insert(params, data.logo_url)
    end

    if data.is_open ~= nil then
        table.insert(updates, '`is_open` = ?')
        table.insert(params, data.is_open and 1 or 0)
    end

    if data.settings then
        table.insert(updates, '`settings` = ?')
        table.insert(params, json.encode(data.settings))
    end

    if #updates == 0 then
        return { success = false, message = 'No changes provided' }
    end

    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_businesses` SET %s WHERE `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'business_updated', ('Business settings updated by %s'):format(playerName), playerName)

    return { success = true, message = 'Business updated successfully' }
end

---@param businessId string
---@param source number
---@return table
function RealRPG.DeleteBusiness(businessId, source)
    if not RealRPG.IsAdmin(source) then
        return { success = false, message = 'Only admins can delete businesses' }
    end

    local business = RealRPG.GetBusiness(businessId)
    if not business then
        return { success = false, message = 'Business not found' }
    end

    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Delete business (cascades to employees, ranks, etc.)
    MySQL.update.await('DELETE FROM `realrpg_businesses` WHERE `business_id` = ?', { businessId })

    RealRPG.Debug(('Business "%s" deleted by %s'):format(business.label, playerName))

    return { success = true, message = 'Business deleted successfully' }
end

---@param businessId string
---@param identifier string
---@param permission string
---@return boolean
function RealRPG.HasBusinessAccess(businessId, identifier, permission)
    local business = RealRPG.GetBusiness(businessId)
    if not business then return false end

    -- Owner has all permissions
    if business.owner_identifier == identifier then
        return true
    end

    -- Check employee rank permissions
    local employee = MySQL.single.await([[
        SELECT e.*, r.`permissions`, r.`grade`
        FROM `realrpg_employees` e
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`business_id` = ? AND e.`identifier` = ?
    ]], { businessId, identifier })

    if not employee then return false end

    local permissions = json.decode(employee.permissions) or {}
    return permissions[permission] == true
end

---@param businessId string
---@param action string
---@param details string
---@param performedBy string
function RealRPG.AddLog(businessId, action, details, performedBy)
    MySQL.insert.await([[
        INSERT INTO `realrpg_logs` (`business_id`, `action`, `details`, `performed_by`)
        VALUES (?, ?, ?, ?)
    ]], { businessId, action, details, performedBy })
end
