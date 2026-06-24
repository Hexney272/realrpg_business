-- RealRPG Business System - Media & Display Management
-- DUI screens, poster boards, TVs, menu boards

-- ============================================
-- DUI SCREEN CRUD
-- ============================================

---@param businessId string
---@param data table
---@param source number
---@return table
function RealRPG.CreateDuiScreen(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.coords then
        return { success = false, message = 'Coordinates required' }
    end

    if not data.type then
        data.type = 'tv'
    end

    local screenId = MySQL.insert.await([[
        INSERT INTO `realrpg_dui_screens`
        (`business_id`, `label`, `type`, `url`, `image_url`, `coords`,
         `rotation`, `scale`, `model`, `render_target`, `width`, `height`,
         `job_locked`, `placed_by`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Screen',
        data.type,
        data.url or nil,
        data.image_url or nil,
        json.encode(data.coords),
        data.rotation and json.encode(data.rotation) or nil,
        data.scale and json.encode(data.scale) or nil,
        data.model or nil,
        data.render_target or nil,
        data.width or 1920,
        data.height or 1080,
        data.job_locked and 1 or 0,
        playerName
    })

    RealRPG.AddLog(businessId, 'screen_created',
        ('%s placed %s screen "%s"'):format(playerName, data.type, data.label or 'Screen'),
        playerName)

    TriggerClientEvent('realrpg:client:reloadMedia', -1)

    return { success = true, message = 'Screen placed', screen_id = screenId }
end


---@param businessId string
---@param screenId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdateDuiScreen(businessId, screenId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local screen = MySQL.single.await(
        'SELECT * FROM `realrpg_dui_screens` WHERE `id` = ? AND `business_id` = ?',
        { screenId, businessId }
    )

    if not screen then
        return { success = false, message = 'Screen not found' }
    end

    local updates = {}
    local params = {}

    if data.label then
        table.insert(updates, '`label` = ?')
        table.insert(params, data.label)
    end
    if data.url ~= nil then
        table.insert(updates, '`url` = ?')
        table.insert(params, data.url ~= '' and data.url or nil)
    end
    if data.image_url ~= nil then
        table.insert(updates, '`image_url` = ?')
        table.insert(params, data.image_url ~= '' and data.image_url or nil)
    end
    if data.coords then
        table.insert(updates, '`coords` = ?')
        table.insert(params, json.encode(data.coords))
    end
    if data.rotation then
        table.insert(updates, '`rotation` = ?')
        table.insert(params, json.encode(data.rotation))
    end
    if data.scale then
        table.insert(updates, '`scale` = ?')
        table.insert(params, json.encode(data.scale))
    end
    if data.model ~= nil then
        table.insert(updates, '`model` = ?')
        table.insert(params, data.model ~= '' and data.model or nil)
    end
    if data.render_target ~= nil then
        table.insert(updates, '`render_target` = ?')
        table.insert(params, data.render_target ~= '' and data.render_target or nil)
    end
    if data.width then
        table.insert(updates, '`width` = ?')
        table.insert(params, data.width)
    end
    if data.height then
        table.insert(updates, '`height` = ?')
        table.insert(params, data.height)
    end
    if data.is_active ~= nil then
        table.insert(updates, '`is_active` = ?')
        table.insert(params, data.is_active and 1 or 0)
    end

    if #updates == 0 then
        return { success = false, message = 'No changes' }
    end

    table.insert(params, screenId)
    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_dui_screens` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'screen_updated', ('%s updated screen "%s"'):format(playerName, data.label or screen.label), playerName)
    TriggerClientEvent('realrpg:client:reloadMedia', -1)

    return { success = true, message = 'Screen updated' }
end

---@param businessId string
---@param screenId number
---@param source number
---@return table
function RealRPG.DeleteDuiScreen(businessId, screenId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local screen = MySQL.single.await(
        'SELECT * FROM `realrpg_dui_screens` WHERE `id` = ? AND `business_id` = ?',
        { screenId, businessId }
    )

    if not screen then
        return { success = false, message = 'Screen not found' }
    end

    MySQL.update.await('DELETE FROM `realrpg_dui_screens` WHERE `id` = ?', { screenId })
    RealRPG.AddLog(businessId, 'screen_deleted', ('%s removed screen "%s"'):format(playerName, screen.label), playerName)
    TriggerClientEvent('realrpg:client:reloadMedia', -1)

    return { success = true, message = 'Screen removed' }
end


---@param businessId string
---@param typeFilter? string
---@return table
function RealRPG.GetDuiScreens(businessId, typeFilter)
    local query = 'SELECT * FROM `realrpg_dui_screens` WHERE `business_id` = ? AND `is_active` = 1'
    local params = { businessId }

    if typeFilter and typeFilter ~= 'all' then
        query = query .. ' AND `type` = ?'
        table.insert(params, typeFilter)
    end

    query = query .. ' ORDER BY `type`, `label`'

    local screens = MySQL.query.await(query, params)

    for _, s in ipairs(screens or {}) do
        if s.coords then s.coords = json.decode(s.coords) or {} end
        if s.rotation then s.rotation = json.decode(s.rotation) or {} end
        if s.scale then s.scale = json.decode(s.scale) or {} end
    end

    return screens or {}
end

---@return table
function RealRPG.GetAllDuiScreens()
    local screens = MySQL.query.await([[
        SELECT ds.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_dui_screens` ds
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = ds.`business_id`
        WHERE ds.`is_active` = 1
    ]], {})

    for _, s in ipairs(screens or {}) do
        if s.coords then s.coords = json.decode(s.coords) or {} end
        if s.rotation then s.rotation = json.decode(s.rotation) or {} end
        if s.scale then s.scale = json.decode(s.scale) or {} end
    end

    return screens or {}
end

-- ============================================
-- MEDIA LIBRARY
-- ============================================

---@param businessId string
---@param data table { label, type, url, thumbnail_url }
---@param source number
---@return table
function RealRPG.AddMedia(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.url or data.url == '' then
        return { success = false, message = 'URL is required' }
    end

    MySQL.insert.await([[
        INSERT INTO `realrpg_media_library`
        (`business_id`, `label`, `type`, `url`, `thumbnail_url`, `uploaded_by`)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Media',
        data.type or 'image',
        data.url,
        data.thumbnail_url or nil,
        playerName
    })

    return { success = true, message = 'Media added to library' }
end

---@param businessId string
---@param mediaId number
---@param source number
---@return table
function RealRPG.DeleteMedia(businessId, mediaId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_media_library` WHERE `id` = ? AND `business_id` = ?',
        { mediaId, businessId }
    )

    return { success = true, message = 'Media removed' }
end

---@param businessId string
---@return table
function RealRPG.GetMediaLibrary(businessId)
    local media = MySQL.query.await([[
        SELECT * FROM `realrpg_media_library`
        WHERE `business_id` = ?
        ORDER BY `created_at` DESC
    ]], { businessId })
    return media or {}
end
