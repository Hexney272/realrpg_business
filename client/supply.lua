-- RealRPG Business System - Client Supply Cabinet & Stocking
-- Uses ox_target for supply station interaction points

local supplyStations = {}
local supplyTargets = {}

-- Load all supply stations on resource start
CreateThread(function()
    Wait(3000)
    RealRPG.LoadSupplyStations()
end)

function RealRPG.LoadSupplyStations()
    RealRPG.UnloadSupplyStations()

    local stations = lib.callback.await('realrpg:server:getAllSupplyStations', false)
    if not stations then return end

    supplyStations = stations

    for _, station in ipairs(stations) do
        if station.coords and station.coords.x then
            local targetId = ('supply_%d'):format(station.id)

            exports.ox_target:addSphereZone({
                coords = vector3(station.coords.x, station.coords.y, station.coords.z),
                radius = 1.5,
                debug = Config.Debug,
                options = {
                    {
                        name = targetId .. '_take',
                        label = ('Take from %s'):format(station.label or 'Supply Cabinet'),
                        icon = 'fa-solid fa-box-open',
                        onSelect = function()
                            RealRPG.OpenSupplyTake(station)
                        end,
                        canInteract = function()
                            if station.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == station.business_name
                            end
                            return true
                        end
                    },
                    {
                        name = targetId .. '_stock',
                        label = ('Restock %s'):format(station.label or 'Supply Cabinet'),
                        icon = 'fa-solid fa-boxes-stacking',
                        onSelect = function()
                            RealRPG.OpenSupplyRestock(station)
                        end,
                        canInteract = function()
                            if station.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == station.business_name
                            end
                            return true
                        end
                    },
                    {
                        name = targetId .. '_order',
                        label = 'Order Supplies',
                        icon = 'fa-solid fa-truck',
                        onSelect = function()
                            RealRPG.OpenSupplyOrder(station)
                        end,
                        canInteract = function()
                            if station.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == station.business_name
                            end
                            return true
                        end
                    },
                }
            })

            table.insert(supplyTargets, targetId .. '_take')
            table.insert(supplyTargets, targetId .. '_stock')
            table.insert(supplyTargets, targetId .. '_order')
        end
    end

    RealRPG.Debug(('Loaded %d supply stations'):format(#stations))
end

function RealRPG.UnloadSupplyStations()
    for _, targetId in ipairs(supplyTargets) do
        exports.ox_target:removeZone(targetId)
    end
    supplyTargets = {}
    supplyStations = {}
end

-- ============================================
-- TAKE FROM SUPPLY
-- ============================================

---@param station table
function RealRPG.OpenSupplyTake(station)
    local stockItems = lib.callback.await('realrpg:server:getStockItems', false, station.id)

    if not stockItems or #stockItems == 0 then
        lib.notify({
            title = station.label or 'Supply Cabinet',
            description = 'No items in stock',
            type = 'inform'
        })
        return
    end

    local options = {}

    for _, item in ipairs(stockItems) do
        if item.quantity > 0 then
            table.insert(options, {
                title = item.item_name,
                description = ('In stock: %d / %d'):format(item.quantity, item.max_quantity),
                icon = 'box',
                metadata = {
                    { label = 'Available', value = tostring(item.quantity) },
                },
                onSelect = function()
                    RealRPG.TakeSupplyItem(station, item)
                end,
            })
        end
    end

    if #options == 0 then
        lib.notify({
            title = station.label or 'Supply Cabinet',
            description = 'All items are out of stock',
            type = 'inform'
        })
        return
    end

    lib.registerContext({
        id = 'realrpg_supply_take',
        title = station.label or 'Supply Cabinet',
        options = options,
    })

    lib.showContext('realrpg_supply_take')
end

---@param station table
---@param item table
function RealRPG.TakeSupplyItem(station, item)
    local input = lib.inputDialog(('Take: %s'):format(item.item_name), {
        {
            type = 'number',
            label = ('Amount (max %d)'):format(item.quantity),
            default = 1,
            min = 1,
            max = item.quantity,
            required = true,
        }
    })

    if not input then return end

    local amount = input[1]

    local result = lib.callback.await('realrpg:server:takeFromStock', false, {
        station_id = station.id,
        business_id = station.business_id,
        item_name = item.item_name,
        amount = amount,
    })

    if result.success then
        lib.notify({
            title = 'Supply',
            description = result.message,
            type = 'success'
        })
    else
        lib.notify({
            title = 'Supply',
            description = result.message,
            type = 'error'
        })
    end
end

-- ============================================
-- RESTOCK (deposit items from player inventory)
-- ============================================

---@param station table
function RealRPG.OpenSupplyRestock(station)
    local stockItems = lib.callback.await('realrpg:server:getStockItems', false, station.id)

    if not stockItems or #stockItems == 0 then
        lib.notify({
            title = station.label or 'Supply Cabinet',
            description = 'No items configured for this station',
            type = 'inform'
        })
        return
    end

    local options = {}

    for _, item in ipairs(stockItems) do
        local spaceLeft = item.max_quantity - item.quantity
        if spaceLeft > 0 then
            table.insert(options, {
                title = item.item_name,
                description = ('Stock: %d / %d (space for %d more)'):format(item.quantity, item.max_quantity, spaceLeft),
                icon = 'boxes-stacking',
                onSelect = function()
                    RealRPG.RestockSupplyItem(station, item)
                end,
            })
        end
    end

    if #options == 0 then
        lib.notify({
            title = station.label or 'Supply Cabinet',
            description = 'All items are fully stocked',
            type = 'success'
        })
        return
    end

    lib.registerContext({
        id = 'realrpg_supply_restock',
        title = ('Restock - %s'):format(station.label or 'Supply Cabinet'),
        options = options,
    })

    lib.showContext('realrpg_supply_restock')
end

---@param station table
---@param item table
function RealRPG.RestockSupplyItem(station, item)
    local spaceLeft = item.max_quantity - item.quantity

    local input = lib.inputDialog(('Restock: %s'):format(item.item_name), {
        {
            type = 'number',
            label = ('Amount to deposit (space for %d)'):format(spaceLeft),
            default = 1,
            min = 1,
            max = spaceLeft,
            required = true,
        }
    })

    if not input then return end

    local amount = input[1]

    -- Progress bar for stocking animation
    local success = lib.progressBar({
        duration = 2000,
        label = 'Restocking...',
        useWhileDead = false,
        canCancel = true,
        disable = {
            car = true,
            move = true,
            combat = true,
        },
        anim = {
            dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@',
            clip = 'machinic_loop_mechandbagofdite',
            flag = 16,
        },
    })

    if not success then
        lib.notify({ title = 'Supply', description = 'Cancelled', type = 'error' })
        return
    end

    local result = lib.callback.await('realrpg:server:restockItem', false, {
        station_id = station.id,
        business_id = station.business_id,
        item_name = item.item_name,
        amount = amount,
    })

    if result.success then
        lib.notify({
            title = 'Supply',
            description = result.message,
            type = 'success'
        })
    else
        lib.notify({
            title = 'Supply',
            description = result.message,
            type = 'error'
        })
    end
end

-- ============================================
-- ORDER SUPPLIES (buy with business funds)
-- ============================================

---@param station table
function RealRPG.OpenSupplyOrder(station)
    local stockItems = lib.callback.await('realrpg:server:getStockItems', false, station.id)

    if not stockItems or #stockItems == 0 then
        lib.notify({
            title = 'Orders',
            description = 'No items configured for this station',
            type = 'inform'
        })
        return
    end

    local options = {}

    for _, item in ipairs(stockItems) do
        local spaceLeft = item.max_quantity - item.quantity
        if spaceLeft > 0 then
            table.insert(options, {
                title = item.item_name,
                description = ('$%d/unit | Stock: %d/%d | Space: %d'):format(item.cost_per_unit, item.quantity, item.max_quantity, spaceLeft),
                icon = 'truck',
                metadata = {
                    { label = 'Cost per unit', value = ('$%d'):format(item.cost_per_unit) },
                    { label = 'Max order', value = tostring(spaceLeft) },
                },
                onSelect = function()
                    RealRPG.OrderSupplyItem(station, item)
                end,
            })
        end
    end

    if #options == 0 then
        lib.notify({
            title = 'Orders',
            description = 'All items are fully stocked',
            type = 'success'
        })
        return
    end

    lib.registerContext({
        id = 'realrpg_supply_order',
        title = ('Order Supplies - %s'):format(station.label or 'Supply Cabinet'),
        options = options,
    })

    lib.showContext('realrpg_supply_order')
end

---@param station table
---@param item table
function RealRPG.OrderSupplyItem(station, item)
    local spaceLeft = item.max_quantity - item.quantity

    local input = lib.inputDialog(('Order: %s ($%d/unit)'):format(item.item_name, item.cost_per_unit), {
        {
            type = 'number',
            label = ('Quantity (max %d) - Total: updates below'):format(spaceLeft),
            default = 10,
            min = 1,
            max = spaceLeft,
            required = true,
        }
    })

    if not input then return end

    local amount = input[1]
    local totalCost = amount * item.cost_per_unit

    -- Confirm order
    local confirm = lib.alertDialog({
        header = 'Confirm Supply Order',
        content = ('Order %d x %s for **$%d** from business funds?'):format(amount, item.item_name, totalCost),
        centered = true,
        cancel = true,
    })

    if confirm ~= 'confirm' then return end

    local result = lib.callback.await('realrpg:server:orderSupply', false, {
        station_id = station.id,
        business_id = station.business_id,
        item_name = item.item_name,
        amount = amount,
    })

    if result.success then
        lib.notify({
            title = 'Order',
            description = result.message,
            type = 'success'
        })
    else
        lib.notify({
            title = 'Order',
            description = result.message,
            type = 'error'
        })
    end
end

-- Reload supply stations when triggered by server
RegisterNetEvent('realrpg:client:reloadSupplyStations', function()
    RealRPG.LoadSupplyStations()
end)
