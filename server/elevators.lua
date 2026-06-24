-- RealRPG Business System - Multi-Floor Elevator System

-- ============================================
-- ELEVATOR CRUD
-- ============================================

---@param businessId string
---@param data table { label, job_locked, floors: [{label, coords, heading, floor_number}] }
---@param source number
---@return table
function RealRPG.CreateElevator(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.floors or #data.floors < 2 then
        return { success = false, message = 'At least 2 floors required' }
    end

    local elevatorId = MySQL.insert.await([[
        INSERT INTO `realrpg_elevators`
        (`business_id`, `label`, `job_locked`, `placed_by`)
        VALUES (?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Elevator',
        data.job_locked and 1 or 0,
        playerName
    })

    if not elevatorId then
        return { success = false, message = 'Database error' }
    end

    -- Insert floors
    for _, floor in ipairs(data.floors) do
        MySQL.insert.await([[
            INSERT INTO `realrpg_elevator_floors`
            (`elevator_id`, `floor_number`, `label`, `coords`, `heading`)
            VALUES (?, ?, ?, ?, ?)
        ]], {
            elevatorId,
            floor.floor_number or 1,
            floor.label or ('Floor %d'):format(floor.floor_number or 1),
            json.encode(floor.coords),
            floor.heading or 0.0
        })
    end

    RealRPG.AddLog(businessId, 'elevator_created', ('%s created elevator "%s" (%d floors)'):format(playerName, data.label or 'Elevator', #data.floors), playerName)
    TriggerClientEvent('realrpg:client:reloadElevators', -1)

    return { success = true, message = 'Elevator created', elevator_id = elevatorId }
end


---@param businessId string
---@param elevatorId number
---@param source number
---@return table
function RealRPG.DeleteElevator(businessId, elevatorId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local elevator = MySQL.single.await(
        'SELECT * FROM `realrpg_elevators` WHERE `id` = ? AND `business_id` = ?',
        { elevatorId, businessId }
    )

    if not elevator then
        return { success = false, message = 'Elevator not found' }
    end

    -- Floors are cascade deleted
    MySQL.update.await('DELETE FROM `realrpg_elevators` WHERE `id` = ? AND `business_id` = ?', { elevatorId, businessId })
    RealRPG.AddLog(businessId, 'elevator_deleted', ('%s removed elevator "%s"'):format(playerName, elevator.label), playerName)
    TriggerClientEvent('realrpg:client:reloadElevators', -1)

    return { success = true, message = 'Elevator removed' }
end

---@param elevatorId number
---@param floorData table { floor_number, label, coords, heading }
---@param source number
---@return table
function RealRPG.AddElevatorFloor(elevatorId, floorData, source)
    if not floorData.coords then
        return { success = false, message = 'Coordinates required' }
    end

    MySQL.insert.await([[
        INSERT INTO `realrpg_elevator_floors` (`elevator_id`, `floor_number`, `label`, `coords`, `heading`)
        VALUES (?, ?, ?, ?, ?)
    ]], {
        elevatorId,
        floorData.floor_number or 1,
        floorData.label or ('Floor %d'):format(floorData.floor_number or 1),
        json.encode(floorData.coords),
        floorData.heading or 0.0
    })

    TriggerClientEvent('realrpg:client:reloadElevators', -1)
    return { success = true, message = 'Floor added' }
end

---@param floorId number
---@return table
function RealRPG.RemoveElevatorFloor(floorId)
    MySQL.update.await('DELETE FROM `realrpg_elevator_floors` WHERE `id` = ?', { floorId })
    TriggerClientEvent('realrpg:client:reloadElevators', -1)
    return { success = true, message = 'Floor removed' }
end


---@param businessId string
---@return table
function RealRPG.GetElevators(businessId)
    local elevators = MySQL.query.await([[
        SELECT * FROM `realrpg_elevators` WHERE `business_id` = ? AND `is_active` = 1
    ]], { businessId })

    for _, elev in ipairs(elevators or {}) do
        local floors = MySQL.query.await([[
            SELECT * FROM `realrpg_elevator_floors` WHERE `elevator_id` = ? ORDER BY `floor_number`
        ]], { elev.id })

        for _, floor in ipairs(floors or {}) do
            if floor.coords then floor.coords = json.decode(floor.coords) or {} end
        end

        elev.floors = floors or {}
    end

    return elevators or {}
end

---@return table
function RealRPG.GetAllElevators()
    local elevators = MySQL.query.await([[
        SELECT e.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_elevators` e
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = e.`business_id`
        WHERE e.`is_active` = 1
    ]], {})

    for _, elev in ipairs(elevators or {}) do
        local floors = MySQL.query.await([[
            SELECT * FROM `realrpg_elevator_floors` WHERE `elevator_id` = ? ORDER BY `floor_number`
        ]], { elev.id })

        for _, floor in ipairs(floors or {}) do
            if floor.coords then floor.coords = json.decode(floor.coords) or {} end
        end

        elev.floors = floors or {}
    end

    return elevators or {}
end
