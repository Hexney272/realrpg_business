-- RealRPG Business System - Client Delivery Missions
-- Route-based NPC delivery job system with GPS waypoints

local activeDelivery = nil
local deliveryBlips = {}
local deliveryVehicle = nil
local currentWaypointIndex = 0


-- ============================================
-- START DELIVERY
-- ============================================

---@param businessId string
---@param routeId number
function RealRPG.StartDeliveryMission(businessId, routeId)
    if activeDelivery then
        lib.notify({
            title = 'Delivery',
            description = 'You already have an active delivery',
            type = 'error'
        })
        return
    end

    local result = lib.callback.await('realrpg:server:startDelivery', false, businessId, routeId)

    if not result.success then
        lib.notify({ title = 'Delivery', description = result.message, type = 'error' })
        return
    end

    local route = result.route
    activeDelivery = {
        businessId = businessId,
        routeId = route.id,
        label = route.label,
        reward = route.reward,
        xpReward = route.xp_reward,
        waypoints = route.waypoints,
        completedStops = 0,
        totalStops = #route.waypoints,
    }
    currentWaypointIndex = 1

    lib.notify({
        title = 'Delivery Started',
        description = ('Route: %s | Stops: %d | Reward: $%d'):format(route.label, #route.waypoints, route.reward),
        type = 'success',
        duration = 5000,
    })

    -- Spawn delivery vehicle if specified
    if route.vehicle_model then
        RealRPG.SpawnDeliveryVehicle(route.vehicle_model)
    end

    -- Set first waypoint
    RealRPG.SetDeliveryWaypoint(currentWaypointIndex)

    -- Start delivery monitoring thread
    CreateThread(function()
        RealRPG.DeliveryLoop()
    end)
end


-- ============================================
-- DELIVERY LOOP
-- ============================================

function RealRPG.DeliveryLoop()
    while activeDelivery do
        Wait(500)

        if not activeDelivery then break end

        local wp = activeDelivery.waypoints[currentWaypointIndex]
        if not wp then break end

        local ped = PlayerPedId()
        local myCoords = GetEntityCoords(ped)
        local wpCoords = vector3(wp.coords.x, wp.coords.y, wp.coords.z)
        local dist = #(myCoords - wpCoords)

        -- Check if player arrived at waypoint
        if dist < 3.0 then
            RealRPG.ArriveAtWaypoint(wp)
        end
    end
end

---@param wp table waypoint data
function RealRPG.ArriveAtWaypoint(wp)
    local waitTime = (wp.wait_time or 3) * 1000
    local anim = wp.drop_animation or 'WORLD_HUMAN_STAND_MOBILE'

    -- Remove arrival blip
    RealRPG.ClearDeliveryBlips()

    lib.notify({
        title = ('Stop %d/%d'):format(currentWaypointIndex, activeDelivery.totalStops),
        description = wp.label or 'Delivering package...',
        type = 'inform',
    })

    -- Progress bar for drop-off
    local success = lib.progressBar({
        duration = waitTime,
        label = ('Delivering at %s...'):format(wp.label or 'location'),
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = true, combat = true },
        anim = {
            dict = 'anim@heists@box_carry@',
            clip = 'idle',
            flag = 49,
        },
    })

    if success then
        activeDelivery.completedStops = activeDelivery.completedStops + 1

        lib.notify({
            title = 'Delivered!',
            description = ('Stop %d complete (%d/%d)'):format(
                currentWaypointIndex, activeDelivery.completedStops, activeDelivery.totalStops
            ),
            type = 'success',
        })

        currentWaypointIndex = currentWaypointIndex + 1

        -- Check if all stops completed
        if currentWaypointIndex > activeDelivery.totalStops then
            RealRPG.FinishDelivery()
        else
            -- Set next waypoint
            RealRPG.SetDeliveryWaypoint(currentWaypointIndex)
        end
    else
        lib.notify({ title = 'Delivery', description = 'Drop-off cancelled', type = 'error' })
    end
end


-- ============================================
-- FINISH / CANCEL
-- ============================================

function RealRPG.FinishDelivery()
    if not activeDelivery then return end

    local result = lib.callback.await('realrpg:server:completeDelivery', false,
        activeDelivery.businessId,
        activeDelivery.routeId,
        activeDelivery.completedStops,
        activeDelivery.totalStops,
        activeDelivery.reward
    )

    if result.success then
        lib.notify({
            title = 'Delivery Complete!',
            description = result.message,
            type = 'success',
            duration = 5000,
        })
    else
        lib.notify({ title = 'Delivery', description = result.message, type = 'error' })
    end

    RealRPG.CleanupDelivery()
end

function RealRPG.CancelDelivery()
    if not activeDelivery then return end

    -- Still pay for completed stops
    if activeDelivery.completedStops > 0 then
        RealRPG.FinishDelivery()
    else
        lib.notify({ title = 'Delivery', description = 'Delivery cancelled', type = 'error' })
        RealRPG.CleanupDelivery()
    end
end

function RealRPG.CleanupDelivery()
    RealRPG.ClearDeliveryBlips()

    -- Remove delivery vehicle if business-spawned
    if deliveryVehicle and DoesEntityExist(deliveryVehicle) then
        DeleteEntity(deliveryVehicle)
    end
    deliveryVehicle = nil

    activeDelivery = nil
    currentWaypointIndex = 0
end


-- ============================================
-- GPS & BLIPS
-- ============================================

---@param index number
function RealRPG.SetDeliveryWaypoint(index)
    RealRPG.ClearDeliveryBlips()

    local wp = activeDelivery.waypoints[index]
    if not wp or not wp.coords then return end

    -- Set GPS waypoint
    SetNewWaypoint(wp.coords.x, wp.coords.y)

    -- Create blip
    local blip = AddBlipForCoord(wp.coords.x, wp.coords.y, wp.coords.z)
    SetBlipSprite(blip, 1)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 1.0)
    SetBlipColour(blip, 5) -- Yellow
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, 5)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(('Delivery Stop %d'):format(index))
    EndTextCommandSetBlipName(blip)

    table.insert(deliveryBlips, blip)
end

function RealRPG.ClearDeliveryBlips()
    for _, blip in ipairs(deliveryBlips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    deliveryBlips = {}
end

-- ============================================
-- VEHICLE SPAWNING
-- ============================================

---@param model string
function RealRPG.SpawnDeliveryVehicle(model)
    local modelHash = joaat(model)
    lib.requestModel(modelHash, 10000)

    if not HasModelLoaded(modelHash) then
        RealRPG.Debug('Failed to load delivery vehicle: ' .. model)
        return
    end

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    -- Spawn slightly behind player
    local veh = CreateVehicle(modelHash, coords.x - 3.0, coords.y, coords.z, heading, true, false)

    if veh and veh ~= 0 then
        deliveryVehicle = veh
        SetVehicleNumberPlateText(veh, 'DELIVERY')
        SetEntityAsMissionEntity(veh, true, true)

        lib.notify({
            title = 'Delivery',
            description = 'Your delivery vehicle is ready',
            type = 'inform',
        })
    end

    SetModelAsNoLongerNeeded(modelHash)
end

-- ============================================
-- COMMAND / CANCEL KEYBIND
-- ============================================

RegisterCommand('canceldelivery', function()
    if activeDelivery then
        RealRPG.CancelDelivery()
    else
        lib.notify({ title = 'Delivery', description = 'No active delivery', type = 'inform' })
    end
end, false)

TriggerEvent('chat:addSuggestion', '/canceldelivery', 'Cancel your current delivery mission')
