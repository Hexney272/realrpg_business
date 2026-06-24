-- RealRPG Business System - Client Register Interaction & Sales Flow
-- Uses ox_target for register points, NUI for register UI

local registers = {}
local registerTargets = {}
local activeRegister = nil
local activeRegisterBusiness = nil

-- Load all registers on resource start
CreateThread(function()
    Wait(2500)
    RealRPG.LoadRegisters()
end)

function RealRPG.LoadRegisters()
    RealRPG.UnloadRegisters()

    local allRegisters = lib.callback.await('realrpg:server:getAllRegisters', false)
    if not allRegisters then return end

    registers = allRegisters

    for _, reg in ipairs(registers) do
        if reg.coords and reg.coords.x then
            local targetId = ('register_%d'):format(reg.id)

            exports.ox_target:addSphereZone({
                coords = vector3(reg.coords.x, reg.coords.y, reg.coords.z),
                radius = 1.5,
                debug = Config.Debug,
                options = {
                    {
                        name = targetId .. '_sell',
                        label = ('Use Register (%s)'):format(reg.label or 'Register'),
                        icon = 'fa-solid fa-cash-register',
                        onSelect = function()
                            RealRPG.OpenRegister(reg)
                        end,
                        canInteract = function()
                            if reg.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == reg.business_name
                            end
                            return true
                        end
                    },
                    {
                        name = targetId .. '_order',
                        label = 'Order (Customer)',
                        icon = 'fa-solid fa-receipt',
                        onSelect = function()
                            RealRPG.OpenCustomerOrder(reg)
                        end,
                        canInteract = function()
                            -- Customers can always access the order menu
                            return true
                        end
                    }
                }
            })

            table.insert(registerTargets, targetId .. '_sell')
            table.insert(registerTargets, targetId .. '_order')
        end
    end

    RealRPG.Debug(('Loaded %d registers'):format(#registers))
end

function RealRPG.UnloadRegisters()
    for _, targetId in ipairs(registerTargets) do
        exports.ox_target:removeZone(targetId)
    end
    registerTargets = {}
    registers = {}
end

-- ============================================
-- EMPLOYEE REGISTER (sell to nearby player)
-- ============================================

---@param reg table
function RealRPG.OpenRegister(reg)
    activeRegister = reg
    activeRegisterBusiness = reg.business_id

    -- Get available menu items
    local menuItems = lib.callback.await('realrpg:server:getAvailableMenu', false, reg.business_id)

    if not menuItems or #menuItems == 0 then
        lib.notify({
            title = reg.label or 'Register',
            description = 'No items available for sale',
            type = 'inform'
        })
        return
    end

    -- Get nearby players for customer selection
    local nearbyPlayers = RealRPG.GetNearbyPlayers(5.0)

    -- Open NUI register
    SendNUIMessage({
        action = 'openRegister',
        data = {
            register = reg,
            menuItems = menuItems,
            nearbyPlayers = nearbyPlayers,
        }
    })

    SetNuiFocus(true, true)
end

-- ============================================
-- CUSTOMER ORDERING
-- ============================================

---@param reg table
function RealRPG.OpenCustomerOrder(reg)
    local menuItems = lib.callback.await('realrpg:server:getAvailableMenu', false, reg.business_id)

    if not menuItems or #menuItems == 0 then
        lib.notify({
            title = 'Menu',
            description = 'No items available right now',
            type = 'inform'
        })
        return
    end

    -- Build context menu for customers
    local options = {}
    local categories = {}

    for _, item in ipairs(menuItems) do
        local cat = item.category or 'general'
        if not categories[cat] then
            categories[cat] = {}
        end
        table.insert(categories[cat], item)
    end

    for category, catItems in pairs(categories) do
        table.insert(options, {
            title = ('--- %s ---'):format(category:sub(1, 1):upper() .. category:sub(2)),
            disabled = true,
        })

        for _, item in ipairs(catItems) do
            local price = item.price
            local discountText = ''

            if item.discount_percent > 0 then
                local discounted = math.floor(price * (1 - item.discount_percent / 100))
                discountText = (' ~~$%d~~ '):format(price)
                price = discounted
            end

            local stockText = ''
            if item.stock ~= -1 then
                stockText = (' | Stock: %d'):format(item.stock)
            end

            table.insert(options, {
                title = item.label,
                description = ('%s$%d%s%s'):format(discountText, price, stockText, item.description and (' - ' .. item.description) or ''),
                icon = 'shopping-basket',
                onSelect = function()
                    RealRPG.CustomerBuyItem(reg, item)
                end,
            })
        end
    end

    lib.registerContext({
        id = 'realrpg_customer_menu',
        title = reg.business_label or 'Menu',
        options = options,
    })

    lib.showContext('realrpg_customer_menu')
end

---@param reg table
---@param item table
function RealRPG.CustomerBuyItem(reg, item)
    local price = item.price
    if item.discount_percent > 0 then
        price = math.floor(price * (1 - item.discount_percent / 100))
    end

    -- Ask for quantity
    local input = lib.inputDialog(('Buy %s'):format(item.label), {
        {
            type = 'number',
            label = 'Quantity',
            default = 1,
            min = 1,
            max = 10,
            required = true,
        },
        {
            type = 'select',
            label = 'Payment Method',
            options = {
                { value = 'cash', label = ('Cash ($%d each)'):format(price) },
                { value = 'bank', label = ('Bank ($%d each)'):format(price) },
            },
            default = 'cash',
            required = true,
        }
    })

    if not input then return end

    local quantity = input[1]
    local paymentMethod = input[2]

    -- Self-service purchase (no employee needed)
    local result = lib.callback.await('realrpg:server:customerPurchase', false, {
        business_id = reg.business_id,
        register_id = reg.id,
        menu_item_id = item.id,
        quantity = quantity,
        payment_method = paymentMethod,
    })

    if result.success then
        lib.notify({
            title = 'Purchase',
            description = result.message,
            type = 'success'
        })
    else
        lib.notify({
            title = 'Purchase',
            description = result.message,
            type = 'error'
        })
    end
end

-- ============================================
-- NUI REGISTER CALLBACKS
-- ============================================

RegisterNUICallback('closeRegister', function(_, cb)
    SetNuiFocus(false, false)
    activeRegister = nil
    activeRegisterBusiness = nil
    cb('ok')
end)

RegisterNUICallback('processSale', function(data, cb)
    if not activeRegister or not activeRegisterBusiness then
        cb({ success = false, message = 'No active register' })
        return
    end

    local result = lib.callback.await('realrpg:server:processSale', false, activeRegisterBusiness, {
        register_id = activeRegister.id,
        items = data.items,
        customer_source = data.customer_source,
        payment_method = data.payment_method or 'cash',
    })

    cb(result)
end)

RegisterNUICallback('getRegisterMenu', function(data, cb)
    if not activeRegisterBusiness then
        cb({})
        return
    end
    local items = lib.callback.await('realrpg:server:getAvailableMenu', false, activeRegisterBusiness)
    cb(items or {})
end)

RegisterNUICallback('getNearbyPlayers', function(_, cb)
    local players = RealRPG.GetNearbyPlayers(5.0)
    cb(players)
end)

-- ============================================
-- UTILITY
-- ============================================

---@param radius number
---@return table
function RealRPG.GetNearbyPlayers(radius)
    local players = {}
    local myPed = PlayerPedId()
    local myCoords = GetEntityCoords(myPed)

    for _, playerId in ipairs(GetActivePlayers()) do
        if playerId ~= PlayerId() then
            local targetPed = GetPlayerPed(playerId)
            local targetCoords = GetEntityCoords(targetPed)
            local distance = #(myCoords - targetCoords)

            if distance <= radius then
                table.insert(players, {
                    serverId = GetPlayerServerId(playerId),
                    name = GetPlayerName(playerId),
                    distance = math.floor(distance * 10) / 10,
                })
            end
        end
    end

    return players
end

-- Reload registers when triggered by server
RegisterNetEvent('realrpg:client:reloadRegisters', function()
    RealRPG.LoadRegisters()
end)
