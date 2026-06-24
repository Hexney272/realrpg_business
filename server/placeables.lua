-- RealRPG Business System - Placeable Features Server
-- Universal CRUD for all placed world features

-- Valid placeable types
local VALID_TYPES = {
    'prop', 'ped', 'blip', 'target', 'register', 'crafting_station',
    'supply_cabinet', 'locker', 'boss_menu', 'duty', 'clothing',
    'trash', 'garage', 'seat', 'animation_target', 'tv', 'poster',
    'dui_board', 'buyable_target'
}

---@param typeStr string
---@return boolean
local function isValidType(typeStr)
    for _, t in ipairs(VALID_TYPES) do
        if t == typeStr then return true end
    end
    return false
end

-- ============================================
-- CRUD OPERATIONS
-- ============================================

---@param businessId string
---@param data table { type, label, coords, rotation, model, data, job_locked, boss_only, help_text }
---@param source number
---@return table
function RealRPG.CreatePlaceable(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to manage features' }
    end

    -- Validate type
    if not data.type or not isValidType(data.type) then
        return { success = false, message = 'Invalid feature type: ' .. tostring(data.type) }
    end

    -- Validate coords
    if not data.coords or not data.coords.x then
        return { success = false, message = 'Valid coordinates are required' }
    end

    -- Sanitize label
    local label = data.label or data.type:gsub('_', ' '):gsub('^%l', string.upper)

    local insertId = MySQL.insert.await([[
        INSERT INTO `realrpg_placeables`
        (`business_id`, `type`, `label`, `coords`, `rotation`, `model`, `data`, `job_locked`, `boss_only`, `help_text`, `placed_by`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.type,
        label,
        json.encode(data.coords),
        data.rotation and json.encode(data.rotation) or nil,
        data.model or nil,
        data.data and json.encode(data.data) or nil,
        data.job_locked and 1 or 0,
        data.boss_only and 1 or 0,
        data.help_text or nil,
        playerName
    })

    if not insertId then
        return { success = false, message = 'Database error' }
    end

    RealRPG.AddLog(businessId, 'placeable_created', ('%s placed %s "%s"'):format(playerName, data.type, label), playerName)

    -- Notify all clients to reload placeables
    TriggerClientEvent('realrpg:client:reloadPlaceables', -1)

    return { success = true, message = 'Feature placed successfully', placeable_id = insertId }
end

---@param businessId string
---@param placeableId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdatePlaceable(businessId, placeableId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local placeable = MySQL.single.await(
        'SELECT * FROM `realrpg_placeables` WHERE `id` = ? AND `business_id` = ?',
        { placeableId, businessId }
    )

    if not placeable then
        return { success = false, message = 'Feature not found' }
    end

    local updates = {}
    local params = {}

    if data.label then
        table.insert(updates, '`label` = ?')
        table.insert(params, data.label)
    end

    if data.coords then
        table.insert(updates, '`coords` = ?')
        table.insert(params, json.encode(data.coords))
    end

    if data.rotation then
        table.insert(updates, '`rotation` = ?')
        table.insert(params, json.encode(data.rotation))
    end

    if data.model ~= nil then
        table.insert(updates, '`model` = ?')
        table.insert(params, data.model ~= '' and data.model or nil)
    end

    if data.data then
        table.insert(updates, '`data` = ?')
        table.insert(params, json.encode(data.data))
    end

    if data.job_locked ~= nil then
        table.insert(updates, '`job_locked` = ?')
        table.insert(params, data.job_locked and 1 or 0)
    end

    if data.boss_only ~= nil then
        table.insert(updates, '`boss_only` = ?')
        table.insert(params, data.boss_only and 1 or 0)
    end

    if data.help_text ~= nil then
        table.insert(updates, '`help_text` = ?')
        table.insert(params, data.help_text ~= '' and data.help_text or nil)
    end

    if data.is_active ~= nil then
        table.insert(updates, '`is_active` = ?')
        table.insert(params, data.is_active and 1 or 0)
    end

    if #updates == 0 then
        return { success = false, message = 'No changes provided' }
    end

    table.insert(params, placeableId)
    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_placeables` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'placeable_updated', ('%s updated %s "%s"'):format(playerName, placeable.type, data.label or placeable.label), playerName)

    TriggerClientEvent('realrpg:client:reloadPlaceables', -1)

    return { success = true, message = 'Feature updated successfully' }
end

---@param businessId string
---@param placeableId number
---@param source number
---@return table
function RealRPG.DeletePlaceable(businessId, placeableId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local placeable = MySQL.single.await(
        'SELECT * FROM `realrpg_placeables` WHERE `id` = ? AND `business_id` = ?',
        { placeableId, businessId }
    )

    if not placeable then
        return { success = false, message = 'Feature not found' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_placeables` WHERE `id` = ? AND `business_id` = ?',
        { placeableId, businessId }
    )

    RealRPG.AddLog(businessId, 'placeable_deleted', ('%s removed %s "%s"'):format(playerName, placeable.type, placeable.label), playerName)

    TriggerClientEvent('realrpg:client:reloadPlaceables', -1)

    return { success = true, message = 'Feature removed successfully' }
end

---@param businessId string
---@param typeFilter? string
---@return table
function RealRPG.GetPlaceables(businessId, typeFilter)
    local query = 'SELECT * FROM `realrpg_placeables` WHERE `business_id` = ? AND `is_active` = 1'
    local params = { businessId }

    if typeFilter and typeFilter ~= 'all' then
        query = query .. ' AND `type` = ?'
        table.insert(params, typeFilter)
    end

    query = query .. ' ORDER BY `type`, `label`'

    local placeables = MySQL.query.await(query, params)

    for _, p in ipairs(placeables or {}) do
        if p.coords then p.coords = json.decode(p.coords) or {} end
        if p.rotation then p.rotation = json.decode(p.rotation) or {} end
        if p.data then p.data = json.decode(p.data) or {} end
    end

    return placeables or {}
end

---@return table
function RealRPG.GetAllPlaceables()
    local placeables = MySQL.query.await([[
        SELECT p.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_placeables` p
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = p.`business_id`
        WHERE p.`is_active` = 1
        ORDER BY p.`business_id`, p.`type`
    ]], {})

    for _, p in ipairs(placeables or {}) do
        if p.coords then p.coords = json.decode(p.coords) or {} end
        if p.rotation then p.rotation = json.decode(p.rotation) or {} end
        if p.data then p.data = json.decode(p.data) or {} end
    end

    return placeables or {}
end

---@param businessId string
---@param includeInactive? boolean
---@return table
function RealRPG.GetAllPlaceablesForBusiness(businessId, includeInactive)
    local query = 'SELECT * FROM `realrpg_placeables` WHERE `business_id` = ?'
    if not includeInactive then
        query = query .. ' AND `is_active` = 1'
    end
    query = query .. ' ORDER BY `type`, `label`'

    local placeables = MySQL.query.await(query, { businessId })

    for _, p in ipairs(placeables or {}) do
        if p.coords then p.coords = json.decode(p.coords) or {} end
        if p.rotation then p.rotation = json.decode(p.rotation) or {} end
        if p.data then p.data = json.decode(p.data) or {} end
    end

    return placeables or {}
end

-- ============================================
-- BULK OPERATIONS
-- ============================================

---@param businessId string
---@param placeableId number
---@param newCoords table { x, y, z }
---@param newRotation? table { x, y, z }
---@param source number
---@return table
function RealRPG.MovePlaceable(businessId, placeableId, newCoords, newRotation, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local placeable = MySQL.single.await(
        'SELECT * FROM `realrpg_placeables` WHERE `id` = ? AND `business_id` = ?',
        { placeableId, businessId }
    )

    if not placeable then
        return { success = false, message = 'Feature not found' }
    end

    local updates = { '`coords` = ?' }
    local params = { json.encode(newCoords) }

    if newRotation then
        table.insert(updates, '`rotation` = ?')
        table.insert(params, json.encode(newRotation))
    end

    table.insert(params, placeableId)
    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_placeables` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'placeable_moved', ('%s moved %s "%s"'):format(playerName, placeable.type, placeable.label), playerName)

    TriggerClientEvent('realrpg:client:reloadPlaceables', -1)

    return { success = true, message = 'Feature moved successfully' }
end

---@param businessId string
---@param placeableId number
---@param source number
---@return table
function RealRPG.TogglePlaceable(businessId, placeableId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local placeable = MySQL.single.await(
        'SELECT * FROM `realrpg_placeables` WHERE `id` = ? AND `business_id` = ?',
        { placeableId, businessId }
    )

    if not placeable then
        return { success = false, message = 'Feature not found' }
    end

    local newState = placeable.is_active == 1 and 0 or 1

    MySQL.update.await(
        'UPDATE `realrpg_placeables` SET `is_active` = ? WHERE `id` = ? AND `business_id` = ?',
        { newState, placeableId, businessId }
    )

    TriggerClientEvent('realrpg:client:reloadPlaceables', -1)

    return { success = true, message = ('Feature %s'):format(newState == 1 and 'enabled' or 'disabled') }
end
