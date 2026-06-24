-- RealRPG Business System - Client Elevator System
-- Multi-floor elevator interaction with ox_target + ox_lib menu

local elevators = {}
local elevatorTargets = {}

CreateThread(function()
    Wait(3400)
    RealRPG.LoadElevators()
end)

function RealRPG.LoadElevators()
    RealRPG.UnloadElevators()

    local allElevators = lib.callback.await('realrpg:server:getAllElevators', false)
    if not allElevators then return end

    elevators = allElevators

    for _, elev in ipairs(elevators) do
        for _, floor in ipairs(elev.floors or {}) do
            if floor.coords and floor.coords.x then
                local targetId = ('elev_%d_floor_%d'):format(elev.id, floor.id)

                exports.ox_target:addSphereZone({
                    coords = vector3(floor.coords.x, floor.coords.y, floor.coords.z),
                    radius = 1.5,
                    debug = Config.Debug,
                    options = {
                        {
                            name = targetId,
                            label = ('%s - %s'):format(elev.label, floor.label),
                            icon = 'fa-solid fa-elevator',
                            onSelect = function()
                                RealRPG.OpenElevatorMenu(elev, floor)
                            end,
                            canInteract = function()
                                if elev.job_locked == 1 then
                                    local job = RealRPG.Bridge.GetJob()
                                    return job == elev.business_name
                                end
                                return true
                            end,
                        }
                    }
                })

                table.insert(elevatorTargets, targetId)
            end
        end
    end

    RealRPG.Debug(('Loaded %d elevators'):format(#elevators))
end

function RealRPG.UnloadElevators()
    for _, targetId in ipairs(elevatorTargets) do
        exports.ox_target:removeZone(targetId)
    end
    elevatorTargets = {}
    elevators = {}
end


---@param elev table elevator data
---@param currentFloor table floor data for current position
function RealRPG.OpenElevatorMenu(elev, currentFloor)
    local options = {}

    for _, floor in ipairs(elev.floors or {}) do
        if floor.id ~= currentFloor.id then
            table.insert(options, {
                title = floor.label,
                description = ('Floor %d'):format(floor.floor_number),
                icon = 'door-open',
                onSelect = function()
                    RealRPG.TravelToFloor(elev, floor)
                end,
            })
        else
            table.insert(options, {
                title = floor.label .. ' (Current)',
                description = ('Floor %d - You are here'):format(floor.floor_number),
                icon = 'location-dot',
                disabled = true,
            })
        end
    end

    lib.registerContext({
        id = 'realrpg_elevator_menu',
        title = elev.label or 'Elevator',
        options = options,
    })

    lib.showContext('realrpg_elevator_menu')
end

---@param elev table
---@param targetFloor table
function RealRPG.TravelToFloor(elev, targetFloor)
    local ped = PlayerPedId()

    -- Fade out
    DoScreenFadeOut(500)
    Wait(600)

    -- Teleport
    local coords = targetFloor.coords
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
    SetEntityHeading(ped, targetFloor.heading or 0.0)

    Wait(500)

    -- Fade in
    DoScreenFadeIn(500)

    lib.notify({
        title = elev.label or 'Elevator',
        description = ('Arrived at %s'):format(targetFloor.label),
        type = 'inform',
        duration = 2000,
    })
end

-- Reload event
RegisterNetEvent('realrpg:client:reloadElevators', function()
    RealRPG.LoadElevators()
end)
