-- RealRPG Business System - Business Garage System
-- Vehicle management, spawn/despawn, garage creation

-- ============================================
-- GARAGE CRUD
-- ============================================

---@param businessId string
---@param data table { label, coords, spawn_coords, spawn_heading, job_locked }
---@param source number
---@return table
function RealRPG.CreateGarage(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.coords or not data.spawn_coords then
        return { success = false, message = 'Garage and spawn coordinates required' }
    end

    local garageId = MySQL.insert.await([[
        INSERT INTO `realrpg_garages`
        (`business_id`, `label`, `coords`, `spawn_coords`, `spawn_heading`, `job_locked`, `placed_by`)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Business Garage',
        json.encode(data.coords),
        json.encode(data.spawn_coords),
        data.spawn_heading or 0.0,
        data.job_locked and 1 or 0,
        playerName
    })

    RealRPG.AddLog(businessId, 'garage_created', ('%s created garage "%s"'):format(playerName, data.label or 'Business Garage'), playerName)
    TriggerClientEvent('realrpg:client:reloadGarages', -1)

    return { success = true, message = 'Garage created', garage_id = garageId }
end


---@param businessId string
---@param garageId number
---@param source number
---@return table
function RealRPG.DeleteGarage(businessId, garageId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local garage = MySQL.single.await(
        'SELECT * FROM `realrpg_garages` WHERE `id` = ? AND `business_id` = ?',
        { garageId, businessId }
    )

    if not garage then
        return { success = false, message = 'Garage not found' }
    end

    MySQL.update.await('DELETE FROM `realrpg_garages` WHERE `id` = ? AND `business_id` = ?', { garageId, businessId })
    RealRPG.AddLog(businessId, 'garage_deleted', ('%s removed garage "%s"'):format(playerName, garage.label), playerName)
    TriggerClientEvent('realrpg:client:reloadGarages', -1)

    return { success = true, message = 'Garage removed' }
end


---@param businessId string
---@return table
function RealRPG.GetGarages(businessId)
    local garages = MySQL.query.await([[
        SELECT * FROM `realrpg_garages` WHERE `business_id` = ? AND `is_active` = 1
    ]], { businessId })

    for _, g in ipairs(garages or {}) do
        if g.coords then g.coords = json.decode(g.coords) or {} end
        if g.spawn_coords then g.spawn_coords = json.decode(g.spawn_coords) or {} end
    end

    return garages or {}
end

---@return table
function RealRPG.GetAllGarages()
    local garages = MySQL.query.await([[
        SELECT g.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_garages` g
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = g.`business_id`
        WHERE g.`is_active` = 1
    ]], {})

    for _, g in ipairs(garages or {}) do
        if g.coords then g.coords = json.decode(g.coords) or {} end
        if g.spawn_coords then g.spawn_coords = json.decode(g.spawn_coords) or {} end
    end

    return garages or {}
end


-- ============================================
-- VEHICLE MANAGEMENT
-- ============================================

---@param businessId string
---@param garageId number
---@param data table { model, label, plate, properties }
---@param source number
---@return table
function RealRPG.AddVehicleToGarage(businessId, garageId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.model or not data.label then
        return { success = false, message = 'Model and label are required' }
    end

    -- Generate plate if not provided
    local plate = data.plate
    if not plate or plate == '' then
        plate = ('BIZ%s'):format(tostring(math.random(10000, 99999)))
    end

    -- Check plate uniqueness
    local existingPlate = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_garage_vehicles` WHERE `plate` = ?',
        { plate }
    )
    if existingPlate > 0 then
        return { success = false, message = 'Plate already exists' }
    end

    MySQL.insert.await([[
        INSERT INTO `realrpg_garage_vehicles`
        (`business_id`, `garage_id`, `model`, `label`, `plate`, `properties`)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        businessId, garageId, data.model, data.label, plate,
        data.properties and json.encode(data.properties) or nil
    })

    RealRPG.AddLog(businessId, 'vehicle_added', ('%s added vehicle "%s" (%s)'):format(playerName, data.label, plate), playerName)

    return { success = true, message = 'Vehicle added to garage' }
end

---@param businessId string
---@param vehicleId number
---@param source number
---@return table
function RealRPG.RemoveVehicleFromGarage(businessId, vehicleId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local vehicle = MySQL.single.await(
        'SELECT * FROM `realrpg_garage_vehicles` WHERE `id` = ? AND `business_id` = ?',
        { vehicleId, businessId }
    )
    if not vehicle then
        return { success = false, message = 'Vehicle not found' }
    end

    MySQL.update.await('DELETE FROM `realrpg_garage_vehicles` WHERE `id` = ?', { vehicleId })
    RealRPG.AddLog(businessId, 'vehicle_removed', ('%s removed vehicle "%s"'):format(playerName, vehicle.label), playerName)

    return { success = true, message = 'Vehicle removed' }
end


---@param garageId number
---@return table
function RealRPG.GetGarageVehicles(garageId)
    local vehicles = MySQL.query.await([[
        SELECT * FROM `realrpg_garage_vehicles` WHERE `garage_id` = ? ORDER BY `label`
    ]], { garageId })

    for _, v in ipairs(vehicles or {}) do
        if v.properties then v.properties = json.decode(v.properties) or {} end
    end

    return vehicles or {}
end

---@param vehicleId number
---@param garageId number
---@param source number
---@return table
function RealRPG.SpawnGarageVehicle(vehicleId, garageId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local vehicle = MySQL.single.await(
        'SELECT v.*, g.`spawn_coords`, g.`spawn_heading`, g.`business_id` FROM `realrpg_garage_vehicles` v INNER JOIN `realrpg_garages` g ON g.`id` = v.`garage_id` WHERE v.`id` = ? AND v.`garage_id` = ?',
        { vehicleId, garageId }
    )

    if not vehicle then
        return { success = false, message = 'Vehicle not found' }
    end

    if vehicle.is_out == 1 then
        return { success = false, message = 'Vehicle is already out' }
    end

    -- Mark as out
    MySQL.update.await(
        'UPDATE `realrpg_garage_vehicles` SET `is_out` = 1, `last_used_by` = ? WHERE `id` = ?',
        { playerName, vehicleId }
    )

    local spawnCoords = json.decode(vehicle.spawn_coords) or {}
    local properties = vehicle.properties and json.decode(vehicle.properties) or nil

    return {
        success = true,
        message = 'Vehicle spawned',
        vehicle = {
            model = vehicle.model,
            plate = vehicle.plate,
            label = vehicle.label,
            spawn_coords = spawnCoords,
            spawn_heading = vehicle.spawn_heading,
            properties = properties,
            vehicle_id = vehicle.id,
        }
    }
end

---@param vehicleId number
---@param properties? table
---@param source number
---@return table
function RealRPG.StoreGarageVehicle(vehicleId, properties, source)
    local vehicle = MySQL.single.await(
        'SELECT * FROM `realrpg_garage_vehicles` WHERE `id` = ?',
        { vehicleId }
    )

    if not vehicle then
        return { success = false, message = 'Vehicle not found' }
    end

    -- Update stored state and optionally save properties
    local query = 'UPDATE `realrpg_garage_vehicles` SET `is_out` = 0'
    local params = {}

    if properties then
        query = query .. ', `properties` = ?'
        table.insert(params, json.encode(properties))
    end

    query = query .. ' WHERE `id` = ?'
    table.insert(params, vehicleId)

    MySQL.update.await(query, params)

    return { success = true, message = 'Vehicle stored' }
end
