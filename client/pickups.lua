-- RealRPG Business System - Package Pickup Points
-- ox_target interaction for collecting delivered orders

local pickupPoints = {}
local pickupTargets = {}

CreateThread(function()
    Wait(3600)
    RealRPG.LoadPickupPoints()
end)

function RealRPG.LoadPickupPoints()
    RealRPG.UnloadPickupPoints()

    local points = lib.callback.await('realrpg:server:getAllPickupPoints', false)
    if not points then return end

    pickupPoints = points

    for _, point in ipairs(points) do
        if point.coords and point.coords.x then
            local targetId = ('pickup_%d'):format(point.id)

            exports.ox_target:addSphereZone({
                coords = vector3(point.coords.x, point.coords.y, point.coords.z),
                radius = 1.5,
                debug = Config.Debug,
                options = {
                    {
                        name = targetId,
                        label = point.label or 'Collect Package',
                        icon = 'fa-solid fa-box',
                        onSelect = function()
                            RealRPG.OpenPickupMenu(point)
                        end,
                        canInteract = function()
                            if point.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == point.business_name
                            end
                            return true
                        end,
                    }
                }
            })

            table.insert(pickupTargets, targetId)
        end
    end

    RealRPG.Debug(('Loaded %d pickup points'):format(#points))
end


function RealRPG.UnloadPickupPoints()
    for _, targetId in ipairs(pickupTargets) do
        exports.ox_target:removeZone(targetId)
    end
    pickupTargets = {}
    pickupPoints = {}
end

---@param point table
function RealRPG.OpenPickupMenu(point)
    local orders = lib.callback.await('realrpg:server:getDeliveredOrders', false, point.business_id, point.id)

    if not orders or #orders == 0 then
        lib.notify({
            title = point.label or 'Pickup',
            description = 'No packages to collect',
            type = 'inform'
        })
        return
    end

    local options = {}

    for _, order in ipairs(orders) do
        local itemCount = 0
        for _, item in ipairs(order.items or {}) do
            itemCount = itemCount + (item.quantity or 0)
        end

        table.insert(options, {
            title = ('Order #%d'):format(order.id),
            description = ('%d items | Ordered by %s'):format(itemCount, order.ordered_by),
            icon = 'box',
            metadata = {
                { label = 'Status', value = order.status },
                { label = 'Total Cost', value = ('$%d'):format(order.total_cost) },
            },
            onSelect = function()
                RealRPG.CollectOrder(order)
            end,
        })
    end

    lib.registerContext({
        id = 'realrpg_pickup_menu',
        title = point.label or 'Package Pickup',
        options = options,
    })

    lib.showContext('realrpg_pickup_menu')
end

---@param order table
function RealRPG.CollectOrder(order)
    -- Picking up animation
    local success = lib.progressBar({
        duration = 3000,
        label = 'Collecting order...',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = true, combat = true },
        anim = {
            dict = 'anim@heists@box_carry@',
            clip = 'idle',
            flag = 49,
        },
    })

    if not success then return end

    local result = lib.callback.await('realrpg:server:collectOrder', false, order.id)

    if result.success then
        lib.notify({
            title = 'Package Collected',
            description = result.message,
            type = 'success'
        })
    else
        lib.notify({
            title = 'Pickup',
            description = result.message,
            type = 'error'
        })
    end
end

-- Reload event
RegisterNetEvent('realrpg:client:reloadPickupPoints', function()
    RealRPG.LoadPickupPoints()
end)
