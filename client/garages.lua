-- RealRPG Business System - Client Garage Interaction
-- ox_target based garage points, vehicle spawn/store

local garages = {}
local garageTargets = {}
local spawnedVehicles = {} -- { plate = entityHandle }

CreateThread(function()
    Wait(3200)
    RealRPG.LoadGarages()
end)

function RealRPG.LoadGarages()
    RealRPG.UnloadGarages()

    local allGarages = lib.callback.await('realrpg:server:getAllGarages', false)
    if not allGarages then return end

    garages = allGarages

    for _, g in ipairs(garages) do
        if g.coords and g.coords.x then
            local targetId = ('garage_%d'):format(g.id)

            exports.ox_target:addSphereZone({
                coords = vector3(g.coords.x, g.coords.y, g.coords.z),
                radius = 2.0,
                debug = Config.Debug,
                options = {
                    {
                        name = targetId .. '_take',
                        label = ('Take Vehicle (%s)'):format(g.label),
                        icon = 'fa-solid fa-car',
                        onSelect = function()
                            RealRPG.OpenGarageMenu(g)
                        end,
                        canInteract = function()
                            if g.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == g.business_name
                            end
                            return true
                        end,
                    },
                    {
                        name = targetId .. '_store',
                        label = 'Store Vehicle',
                        icon = 'fa-solid fa-warehouse',
                        onSelect = function()
                            RealRPG.StoreVehicle(g)
                        end,
                        canInteract = function()
                            if g.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == g.business_name
                            end
                            local veh = GetVehiclePedIsIn(PlayerPedId(), false)
                            return veh ~= 0
                        end,
                    }
                }
            })

            table.insert(garageTargets, targetId .. '_take')
            table.insert(garageTargets, targetId .. '_store')
        end
    end

    RealRPG.Debug(('Loaded %d garages'):format(#garages))
end

function RealRPG.UnloadGarages()
    for _, targetId in ipairs(garageTargets) do
        exports.ox_target:removeZone(targetId)
    end
    garageTargets = {}
    garages = {}
end


---@param g table garage data
function RealRPG.OpenGarageMenu(g)
    local vehicles = lib.callback.await('realrpg:server:getGarageVehicles', false, g.id)

    if not vehicles or #vehicles == 0 then
        lib.notify({ title = g.label, description = 'No vehicles available', type = 'inform' })
        return
    end

    local options = {}

    for _, veh in ipairs(vehicles) do
        local statusText = veh.is_out == 1 and '(OUT)' or '(Available)'
        local statusColor = veh.is_out == 1 and 'red' or 'green'

        table.insert(options, {
            title = ('%s [%s]'):format(veh.label, veh.plate),
            description = statusText,
            icon = 'car',
            disabled = veh.is_out == 1,
            onSelect = function()
                RealRPG.SpawnVehicleFromGarage(veh.id, g.id)
            end,
        })
    end

    lib.registerContext({
        id = 'realrpg_garage_menu',
        title = g.label or 'Business Garage',
        options = options,
    })

    lib.showContext('realrpg_garage_menu')
end

---@param vehicleId number
---@param garageId number
function RealRPG.SpawnVehicleFromGarage(vehicleId, garageId)
    local result = lib.callback.await('realrpg:server:spawnGarageVehicle', false, vehicleId, garageId)

    if not result.success then
        lib.notify({ title = 'Garage', description = result.message, type = 'error' })
        return
    end

    local vehData = result.vehicle
    local modelHash = joaat(vehData.model)

    lib.requestModel(modelHash, 10000)
    if not HasModelLoaded(modelHash) then
        lib.notify({ title = 'Garage', description = 'Failed to load vehicle model', type = 'error' })
        return
    end

    local coords = vehData.spawn_coords
    local veh = CreateVehicle(modelHash, coords.x, coords.y, coords.z, vehData.spawn_heading, true, false)

    if veh and veh ~= 0 then
        SetVehicleNumberPlateText(veh, vehData.plate)

        -- Apply saved properties if available
        if vehData.properties then
            lib.setVehicleProperties(veh, vehData.properties)
        end

        -- Set player into vehicle
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)

        spawnedVehicles[vehData.plate] = { handle = veh, vehicle_id = vehData.vehicle_id }

        lib.notify({ title = 'Garage', description = ('Spawned: %s'):format(vehData.label), type = 'success' })
    end

    SetModelAsNoLongerNeeded(modelHash)
end


---@param g table garage data
function RealRPG.StoreVehicle(g)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)

    if veh == 0 then
        veh = GetVehiclePedIsIn(ped, true) -- last vehicle
    end

    if veh == 0 then
        lib.notify({ title = 'Garage', description = 'No vehicle found nearby', type = 'error' })
        return
    end

    local plate = GetVehicleNumberPlateText(veh):gsub('%s+', '')

    -- Check if this is a business vehicle
    local vehicleData = spawnedVehicles[plate]
    if not vehicleData then
        lib.notify({ title = 'Garage', description = 'This is not a business vehicle', type = 'error' })
        return
    end

    -- Get current vehicle properties
    local properties = lib.getVehicleProperties(veh)

    -- Exit vehicle first
    TaskLeaveVehicle(ped, veh, 0)
    Wait(1500)

    -- Store on server
    local result = lib.callback.await('realrpg:server:storeGarageVehicle', false, vehicleData.vehicle_id, properties)

    if result.success then
        -- Delete vehicle entity
        DeleteEntity(veh)
        spawnedVehicles[plate] = nil
        lib.notify({ title = 'Garage', description = 'Vehicle stored', type = 'success' })
    else
        lib.notify({ title = 'Garage', description = result.message, type = 'error' })
    end
end

-- Reload event
RegisterNetEvent('realrpg:client:reloadGarages', function()
    RealRPG.LoadGarages()
end)
