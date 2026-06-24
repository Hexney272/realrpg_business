-- RealRPG Business System - Orders & Delivery Management
-- Business ordering system with timed delivery

-- ============================================
-- ORDER CATALOG MANAGEMENT
-- ============================================

---@param businessId string
---@param data table { item_name, label, cost_per_unit, min_order, max_order, category, delivery_time }
---@param source number
---@return table
function RealRPG.AddToCatalog(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_orders')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.item_name or not data.label then
        return { success = false, message = 'Item name and label required' }
    end

    local existing = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_order_catalog` WHERE `business_id` = ? AND `item_name` = ?',
        { businessId, data.item_name }
    )

    if existing > 0 then
        return { success = false, message = 'Item already in catalog' }
    end

    MySQL.insert.await([[
        INSERT INTO `realrpg_order_catalog`
        (`business_id`, `item_name`, `label`, `cost_per_unit`, `min_order`, `max_order`, `category`, `delivery_time`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.item_name,
        data.label,
        data.cost_per_unit or 10,
        data.min_order or 1,
        data.max_order or 100,
        data.category or 'general',
        data.delivery_time or 5
    })

    RealRPG.AddLog(businessId, 'catalog_item_added', ('%s added "%s" to order catalog'):format(playerName, data.label), playerName)
    return { success = true, message = 'Item added to catalog' }
end

---@param businessId string
---@param catalogItemId number
---@param source number
---@return table
function RealRPG.RemoveFromCatalog(businessId, catalogItemId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_orders')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_order_catalog` WHERE `id` = ? AND `business_id` = ?',
        { catalogItemId, businessId }
    )

    return { success = true, message = 'Removed from catalog' }
end

---@param businessId string
---@return table
function RealRPG.GetOrderCatalog(businessId)
    local items = MySQL.query.await([[
        SELECT * FROM `realrpg_order_catalog`
        WHERE `business_id` = ? AND `is_active` = 1
        ORDER BY `category`, `label`
    ]], { businessId })
    return items or {}
end

-- ============================================
-- ORDER PLACEMENT & MANAGEMENT
-- ============================================

---@param businessId string
---@param data table { items: [{catalog_id, item_name, quantity, cost}], order_type, notes, pickup_point_id }
---@param source number
---@return table
function RealRPG.PlaceOrder(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_orders')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to place orders' }
    end

    if not data.items or #data.items == 0 then
        return { success = false, message = 'No items in order' }
    end

    -- Calculate total cost and validate items
    local totalCost = 0
    local maxDeliveryTime = 0
    local orderItems = {}

    for _, item in ipairs(data.items) do
        local catalogItem = MySQL.single.await(
            'SELECT * FROM `realrpg_order_catalog` WHERE `id` = ? AND `business_id` = ?',
            { item.catalog_id, businessId }
        )

        if not catalogItem then
            return { success = false, message = ('Catalog item #%d not found'):format(item.catalog_id) }
        end

        local quantity = item.quantity or 1
        if quantity < catalogItem.min_order then
            return { success = false, message = ('Minimum order for "%s" is %d'):format(catalogItem.label, catalogItem.min_order) }
        end
        if quantity > catalogItem.max_order then
            return { success = false, message = ('Maximum order for "%s" is %d'):format(catalogItem.label, catalogItem.max_order) }
        end

        local itemCost = quantity * catalogItem.cost_per_unit
        totalCost = totalCost + itemCost

        if catalogItem.delivery_time > maxDeliveryTime then
            maxDeliveryTime = catalogItem.delivery_time
        end

        table.insert(orderItems, {
            item_name = catalogItem.item_name,
            label = catalogItem.label,
            quantity = quantity,
            cost_per_unit = catalogItem.cost_per_unit,
            total_cost = itemCost
        })
    end

    -- Check business funds
    local business = RealRPG.GetBusiness(businessId)
    if not business or business.balance < totalCost then
        return { success = false, message = ('Insufficient funds. Need $%d, have $%d'):format(totalCost, business and business.balance or 0) }
    end

    -- Deduct from business
    MySQL.update.await(
        'UPDATE `realrpg_businesses` SET `balance` = `balance` - ? WHERE `business_id` = ?',
        { totalCost, businessId }
    )

    -- Create order
    local orderId = MySQL.insert.await([[
        INSERT INTO `realrpg_orders`
        (`business_id`, `order_type`, `status`, `items`, `total_cost`, `notes`, `ordered_by`, `ordered_by_identifier`, `pickup_point_id`, `delivery_time`)
        VALUES (?, ?, 'pending', ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.order_type or 'supply',
        json.encode(orderItems),
        totalCost,
        data.notes or nil,
        playerName,
        identifier,
        data.pickup_point_id or nil,
        maxDeliveryTime
    })

    -- Record expense
    RealRPG.AddTransaction(businessId, 'expense', totalCost, ('Order #%d: %d items'):format(orderId, #orderItems), playerName)
    RealRPG.AddLog(businessId, 'order_placed', ('%s placed order #%d ($%d, %d items)'):format(playerName, orderId, totalCost, #orderItems), playerName)

    -- Schedule automatic delivery
    SetTimeout(maxDeliveryTime * 60000, function()
        RealRPG.DeliverOrder(orderId)
    end)

    return {
        success = true,
        message = ('Order placed! $%d charged. Delivery in %d minutes.'):format(totalCost, maxDeliveryTime),
        order_id = orderId,
        total_cost = totalCost,
        delivery_time = maxDeliveryTime
    }
end

---@param orderId number
function RealRPG.DeliverOrder(orderId)
    local order = MySQL.single.await(
        'SELECT * FROM `realrpg_orders` WHERE `id` = ?',
        { orderId }
    )

    if not order then return end
    if order.status == 'delivered' or order.status == 'cancelled' then return end

    -- Mark as delivered
    MySQL.update.await([[
        UPDATE `realrpg_orders` SET `status` = 'delivered', `delivered_at` = NOW()
        WHERE `id` = ?
    ]], { orderId })

    -- If there's a pickup point, items will be collected there
    -- If no pickup point, add directly to supply stock
    if not order.pickup_point_id then
        local items = json.decode(order.items) or {}
        -- Find first supply station for this business and add items
        local station = MySQL.single.await(
            'SELECT `id` FROM `realrpg_supply_stations` WHERE `business_id` = ? AND `is_active` = 1 LIMIT 1',
            { order.business_id }
        )

        if station then
            for _, item in ipairs(items) do
                -- Check if stock item exists
                local stockItem = MySQL.single.await(
                    'SELECT * FROM `realrpg_supply_stock` WHERE `supply_station_id` = ? AND `item_name` = ?',
                    { station.id, item.item_name }
                )

                if stockItem then
                    MySQL.update.await(
                        'UPDATE `realrpg_supply_stock` SET `quantity` = LEAST(`quantity` + ?, `max_quantity`) WHERE `supply_station_id` = ? AND `item_name` = ?',
                        { item.quantity, station.id, item.item_name }
                    )
                else
                    MySQL.insert.await([[
                        INSERT INTO `realrpg_supply_stock` (`supply_station_id`, `business_id`, `item_name`, `quantity`, `max_quantity`, `cost_per_unit`)
                        VALUES (?, ?, ?, ?, ?, ?)
                    ]], { station.id, order.business_id, item.item_name, item.quantity, item.quantity * 2, item.cost_per_unit })
                end
            end
        end
    end

    RealRPG.AddLog(order.business_id, 'order_delivered', ('Order #%d delivered'):format(orderId), 'System')

    -- Notify online employees
    local employees = MySQL.query.await(
        'SELECT `identifier` FROM `realrpg_employees` WHERE `business_id` = ?',
        { order.business_id }
    )

    for _, emp in ipairs(employees or {}) do
        local empSource = RealRPG.Bridge.GetSourceFromIdentifier(emp.identifier)
        if empSource then
            TriggerClientEvent('ox_lib:notify', empSource, {
                title = 'Order Delivered',
                description = ('Order #%d has been delivered!'):format(orderId),
                type = 'success'
            })
        end
    end
end

---@param businessId string
---@param orderId number
---@param source number
---@return table
function RealRPG.CancelOrder(businessId, orderId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_orders')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local order = MySQL.single.await(
        'SELECT * FROM `realrpg_orders` WHERE `id` = ? AND `business_id` = ?',
        { orderId, businessId }
    )

    if not order then
        return { success = false, message = 'Order not found' }
    end

    if order.status ~= 'pending' then
        return { success = false, message = 'Can only cancel pending orders' }
    end

    -- Refund
    MySQL.update.await(
        'UPDATE `realrpg_businesses` SET `balance` = `balance` + ? WHERE `business_id` = ?',
        { order.total_cost, businessId }
    )

    MySQL.update.await(
        'UPDATE `realrpg_orders` SET `status` = \'cancelled\' WHERE `id` = ?',
        { orderId }
    )

    RealRPG.AddTransaction(businessId, 'deposit', order.total_cost, ('Refund: Order #%d cancelled'):format(orderId), playerName)
    RealRPG.AddLog(businessId, 'order_cancelled', ('%s cancelled order #%d (refund $%d)'):format(playerName, orderId, order.total_cost), playerName)

    return { success = true, message = ('Order cancelled. $%d refunded.'):format(order.total_cost) }
end

---@param businessId string
---@param status? string
---@return table
function RealRPG.GetOrders(businessId, status)
    local query = 'SELECT * FROM `realrpg_orders` WHERE `business_id` = ?'
    local params = { businessId }

    if status and status ~= 'all' then
        query = query .. ' AND `status` = ?'
        table.insert(params, status)
    end

    query = query .. ' ORDER BY `created_at` DESC LIMIT 50'

    local orders = MySQL.query.await(query, params)

    for _, order in ipairs(orders or {}) do
        if order.items then order.items = json.decode(order.items) or {} end
    end

    return orders or {}
end

---@param orderId number
---@param source number
---@return table
function RealRPG.CollectOrder(orderId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local order = MySQL.single.await(
        'SELECT * FROM `realrpg_orders` WHERE `id` = ? AND `status` = \'delivered\'',
        { orderId }
    )

    if not order then
        return { success = false, message = 'Order not found or not yet delivered' }
    end

    -- Check if player is employee
    local employee = MySQL.single.await(
        'SELECT * FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ?',
        { order.business_id, identifier }
    )

    if not employee and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'Not employed at this business' }
    end

    local items = json.decode(order.items) or {}
    local givenItems = {}

    -- Give items to player
    for _, item in ipairs(items) do
        local canCarry = exports['ox_inventory']:CanCarryItem(source, item.item_name, item.quantity)
        if canCarry then
            exports['ox_inventory']:AddItem(source, item.item_name, item.quantity)
            table.insert(givenItems, { item_name = item.item_name, quantity = item.quantity })
        else
            return { success = false, message = ('Inventory full. Cannot carry "%s" x%d'):format(item.item_name, item.quantity) }
        end
    end

    -- Mark order as collected (delete or update status)
    MySQL.update.await(
        'UPDATE `realrpg_orders` SET `status` = \'delivered\' WHERE `id` = ?',
        { orderId }
    )

    -- Actually mark as collected by removing from active
    MySQL.update.await('DELETE FROM `realrpg_orders` WHERE `id` = ?', { orderId })

    local playerName = RealRPG.Bridge.GetPlayerName(source)
    RealRPG.AddLog(order.business_id, 'order_collected', ('%s collected order #%d (%d items)'):format(playerName, orderId, #givenItems), playerName)

    return { success = true, message = ('Collected %d items from order #%d'):format(#givenItems, orderId) }
end
