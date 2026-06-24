-- RealRPG Business System - Zone Management
-- Business zones, auto clock-out zones, restricted areas

-- ============================================
-- ZONE CRUD
-- ============================================

---@param businessId string
---@param data table { label, type, points, min_z, max_z, thickness, data }
---@param source number
---@return table
function RealRPG.CreateZone(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    -- Validate points (need at least 3 for a polygon)
    if not data.points or #data.points < 3 then
        return { success = false, message = 'At least 3 zone points are required' }
    end

    -- Validate type
    local validTypes = { 'business', 'clock_out', 'restricted', 'custom' }
    local validType = false
    for _, t in ipairs(validTypes) do
        if t == data.type then validType = true break end
    end
    if not validType then
        data.type = 'business'
    end

    local zoneId = MySQL.insert.await([[
        INSERT INTO `realrpg_zones`
        (`business_id`, `label`, `type`, `points`, `min_z`, `max_z`, `thickness`, `data`, `placed_by`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Zone',
        data.type,
        json.encode(data.points),
        data.min_z or nil,
        data.max_z or nil,
        data.thickness or 4.0,
        data.data and json.encode(data.data) or nil,
        playerName
    })

    if not zoneId then
        return { success = false, message = 'Database error' }
    end

    RealRPG.AddLog(businessId, 'zone_created', ('%s created %s zone "%s"'):format(playerName, data.type, data.label or 'Zone'), playerName)

    TriggerClientEvent('realrpg:client:reloadZones', -1)

    return { success = true, message = 'Zone created successfully', zone_id = zoneId }
end

---@param businessId string
---@param zoneId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdateZone(businessId, zoneId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local zone = MySQL.single.await(
        'SELECT * FROM `realrpg_zones` WHERE `id` = ? AND `business_id` = ?',
        { zoneId, businessId }
    )

    if not zone then
        return { success = false, message = 'Zone not found' }
    end

    local updates = {}
    local params = {}

    if data.label then
        table.insert(updates, '`label` = ?')
        table.insert(params, data.label)
    end

    if data.type then
        table.insert(updates, '`type` = ?')
        table.insert(params, data.type)
    end

    if data.points then
        table.insert(updates, '`points` = ?')
        table.insert(params, json.encode(data.points))
    end

    if data.min_z ~= nil then
        table.insert(updates, '`min_z` = ?')
        table.insert(params, data.min_z)
    end

    if data.max_z ~= nil then
        table.insert(updates, '`max_z` = ?')
        table.insert(params, data.max_z)
    end

    if data.thickness then
        table.insert(updates, '`thickness` = ?')
        table.insert(params, data.thickness)
    end

    if data.data then
        table.insert(updates, '`data` = ?')
        table.insert(params, json.encode(data.data))
    end

    if data.is_active ~= nil then
        table.insert(updates, '`is_active` = ?')
        table.insert(params, data.is_active and 1 or 0)
    end

    if #updates == 0 then
        return { success = false, message = 'No changes' }
    end

    table.insert(params, zoneId)
    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_zones` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'zone_updated', ('%s updated zone "%s"'):format(playerName, data.label or zone.label), playerName)

    TriggerClientEvent('realrpg:client:reloadZones', -1)

    return { success = true, message = 'Zone updated successfully' }
end

---@param businessId string
---@param zoneId number
---@param source number
---@return table
function RealRPG.DeleteZone(businessId, zoneId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local zone = MySQL.single.await(
        'SELECT * FROM `realrpg_zones` WHERE `id` = ? AND `business_id` = ?',
        { zoneId, businessId }
    )

    if not zone then
        return { success = false, message = 'Zone not found' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_zones` WHERE `id` = ? AND `business_id` = ?',
        { zoneId, businessId }
    )

    RealRPG.AddLog(businessId, 'zone_deleted', ('%s deleted zone "%s"'):format(playerName, zone.label), playerName)

    TriggerClientEvent('realrpg:client:reloadZones', -1)

    return { success = true, message = 'Zone deleted successfully' }
end

---@param businessId string
---@return table
function RealRPG.GetZones(businessId)
    local zones = MySQL.query.await([[
        SELECT * FROM `realrpg_zones` WHERE `business_id` = ? AND `is_active` = 1 ORDER BY `type`, `label`
    ]], { businessId })

    for _, zone in ipairs(zones or {}) do
        if zone.points then zone.points = json.decode(zone.points) or {} end
        if zone.data then zone.data = json.decode(zone.data) or {} end
    end

    return zones or {}
end

---@return table
function RealRPG.GetAllZones()
    local zones = MySQL.query.await([[
        SELECT z.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_zones` z
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = z.`business_id`
        WHERE z.`is_active` = 1
    ]], {})

    for _, zone in ipairs(zones or {}) do
        if zone.points then zone.points = json.decode(zone.points) or {} end
        if zone.data then zone.data = json.decode(zone.data) or {} end
    end

    return zones or {}
end

-- ============================================
-- AUTO CLOCK-OUT HANDLING
-- ============================================

-- Called from client when player leaves a clock_out zone
RegisterNetEvent('realrpg:server:autoClockOut', function(businessId)
    local source = source
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    if not identifier then return end

    -- Check if clocked in
    local employee = MySQL.single.await(
        'SELECT * FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ? AND `is_clocked_in` = 1',
        { businessId, identifier }
    )

    if employee then
        RealRPG.ClockOut(businessId, identifier, source)

        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Auto Clock-Out',
            description = 'You have been automatically clocked out (left zone)',
            type = 'inform'
        })
    end
end)
