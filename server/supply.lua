-- RealRPG Business System - Supply Stations & Item Stocking

-- ============================================
-- SUPPLY STATION MANAGEMENT
-- ============================================

---@param businessId string
---@param data table { label, coords, job_locked }
---@param source number
---@return table
function RealRPG.CreateSupplyStation(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.coords then
        return { success = false, message = 'Coordinates are required' }
    end

    local stationId = MySQL.insert.await([[
        INSERT INTO `realrpg_supply_stations` (`business_id`, `label`, `coords`, `job_locked`)
        VALUES (?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Supply Cabinet',
        json.encode(data.coords),
        data.job_locked and 1 or 0
    })

    RealRPG.AddLog(businessId, 'supply_station_created', ('%s placed a supply station'):format(playerName), playerName)

    return { success = true, message = 'Supply station placed', station_id = stationId }
end

---@param businessId string
---@param stationId number
---@param source number
---@return table
function RealRPG.DeleteSupplyStation(businessId, stationId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_supply_stations` WHERE `id` = ? AND `business_id` = ?',
        { stationId, businessId }
    )

    RealRPG.AddLog(businessId, 'supply_station_deleted', ('%s removed a supply station'):format(playerName), playerName)

    return { success = true, message = 'Supply station removed' }
end

---@param businessId string
---@return table
function RealRPG.GetSupplyStations(businessId)
    local stations = MySQL.query.await([[
        SELECT * FROM `realrpg_supply_stations` WHERE `business_id` = ? AND `is_active` = 1
    ]], { businessId })

    for _, station in ipairs(stations or {}) do
        if station.coords then station.coords = json.decode(station.coords) or {} end
    end

    return stations or {}
end

---@return table
function RealRPG.GetAllSupplyStations()
    local stations = MySQL.query.await([[
        SELECT ss.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_supply_stations` ss
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = ss.`business_id`
        WHERE ss.`is_active` = 1
    ]], {})

    for _, station in ipairs(stations or {}) do
        if station.coords then station.coords = json.decode(station.coords) or {} end
    end

    return stations or {}
end

-- ============================================
-- STOCK MANAGEMENT
-- ============================================

---@param stationId number
---@param businessId string
---@param data table { item_name, max_quantity, cost_per_unit }
---@param source number
---@return table
function RealRPG.AddStockItem(stationId, businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_items')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.item_name then
        return { success = false, message = 'Item name is required' }
    end

    -- Check if already in stock list
    local existing = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_supply_stock` WHERE `supply_station_id` = ? AND `item_name` = ?',
        { stationId, data.item_name }
    )

    if existing > 0 then
        return { success = false, message = 'This item is already configured for this station' }
    end

    MySQL.insert.await([[
        INSERT INTO `realrpg_supply_stock` (`supply_station_id`, `business_id`, `item_name`, `quantity`, `max_quantity`, `cost_per_unit`)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        stationId,
        businessId,
        data.item_name,
        0,
        data.max_quantity or 100,
        data.cost_per_unit or 10
    })

    RealRPG.AddLog(businessId, 'stock_item_added', ('%s added "%s" to supply station'):format(playerName, data.item_name), playerName)

    return { success = true, message = 'Stock item added' }
end

---@param stationId number
---@param businessId string
---@param itemName string
---@param source number
---@return table
function RealRPG.RemoveStockItem(stationId, businessId, itemName, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_items')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_supply_stock` WHERE `supply_station_id` = ? AND `item_name` = ?',
        { stationId, itemName }
    )

    RealRPG.AddLog(businessId, 'stock_item_removed', ('%s removed "%s" from supply station'):format(playerName, itemName), playerName)

    return { success = true, message = 'Stock item removed' }
end

---@param stationId number
---@param itemName string
---@param data table { max_quantity, cost_per_unit }
---@param source number
---@return table
function RealRPG.UpdateStockItem(stationId, businessId, itemName, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_items')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local updates = {}
    local params = {}

    if data.max_quantity then
        table.insert(updates, '`max_quantity` = ?')
        table.insert(params, data.max_quantity)
    end

    if data.cost_per_unit then
        table.insert(updates, '`cost_per_unit` = ?')
        table.insert(params, data.cost_per_unit)
    end

    if #updates == 0 then
        return { success = false, message = 'No changes' }
    end

    table.insert(params, stationId)
    table.insert(params, itemName)

    MySQL.update.await(
        ('UPDATE `realrpg_supply_stock` SET %s WHERE `supply_station_id` = ? AND `item_name` = ?'):format(table.concat(updates, ', ')),
        params
    )

    return { success = true, message = 'Stock item updated' }
end

---@param stationId number
---@return table
function RealRPG.GetStockItems(stationId)
    local items = MySQL.query.await([[
        SELECT * FROM `realrpg_supply_stock` WHERE `supply_station_id` = ? ORDER BY `item_name`
    ]], { stationId })

    return items or {}
end

-- ============================================
-- STOCKING / RESTOCKING (player interaction)
-- ============================================

---@param stationId number
---@param businessId string
---@param itemName string
---@param amount number
---@param source number
---@return table
function RealRPG.RestockItem(stationId, businessId, itemName, amount, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check if employee
    local employee = MySQL.single.await([[
        SELECT e.* FROM `realrpg_employees` e
        WHERE e.`business_id` = ? AND e.`identifier` = ?
    ]], { businessId, identifier })

    if not employee and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'Not employed at this business' }
    end

    if amount <= 0 then
        return { success = false, message = 'Invalid amount' }
    end

    -- Get stock item info
    local stockItem = MySQL.single.await(
        'SELECT * FROM `realrpg_supply_stock` WHERE `supply_station_id` = ? AND `item_name` = ?',
        { stationId, itemName }
    )

    if not stockItem then
        return { success = false, message = 'Item not configured for this station' }
    end

    -- Check max capacity
    local spaceAvailable = stockItem.max_quantity - stockItem.quantity
    if spaceAvailable <= 0 then
        return { success = false, message = 'Stock is already full' }
    end

    local actualAmount = math.min(amount, spaceAvailable)

    -- Check if player has the items
    local playerCount = exports['ox_inventory']:GetItemCount(source, itemName)
    if playerCount < actualAmount then
        actualAmount = playerCount
    end

    if actualAmount <= 0 then
        return { success = false, message = 'You don\'t have any of this item' }
    end

    -- Remove from player inventory
    exports['ox_inventory']:RemoveItem(source, itemName, actualAmount)

    -- Add to stock
    MySQL.update.await(
        'UPDATE `realrpg_supply_stock` SET `quantity` = `quantity` + ? WHERE `supply_station_id` = ? AND `item_name` = ?',
        { actualAmount, stationId, itemName }
    )

    RealRPG.AddLog(businessId, 'item_stocked', ('%s stocked %d x %s'):format(playerName, actualAmount, itemName), playerName)

    return { success = true, message = ('Stocked %d x %s'):format(actualAmount, itemName) }
end

---@param stationId number
---@param businessId string
---@param itemName string
---@param amount number
---@param source number
---@return table
function RealRPG.TakeFromStock(stationId, businessId, itemName, amount, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check if employee
    local employee = MySQL.single.await([[
        SELECT e.* FROM `realrpg_employees` e
        WHERE e.`business_id` = ? AND e.`identifier` = ?
    ]], { businessId, identifier })

    if not employee and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'Not employed at this business' }
    end

    if amount <= 0 then
        return { success = false, message = 'Invalid amount' }
    end

    -- Get stock item info
    local stockItem = MySQL.single.await(
        'SELECT * FROM `realrpg_supply_stock` WHERE `supply_station_id` = ? AND `item_name` = ?',
        { stationId, itemName }
    )

    if not stockItem then
        return { success = false, message = 'Item not found in stock' }
    end

    local actualAmount = math.min(amount, stockItem.quantity)
    if actualAmount <= 0 then
        return { success = false, message = 'No stock available' }
    end

    -- Check if player can carry
    local canCarry = exports['ox_inventory']:CanCarryItem(source, itemName, actualAmount)
    if not canCarry then
        return { success = false, message = 'Your inventory is full' }
    end

    -- Remove from stock
    MySQL.update.await(
        'UPDATE `realrpg_supply_stock` SET `quantity` = `quantity` - ? WHERE `supply_station_id` = ? AND `item_name` = ?',
        { actualAmount, stationId, itemName }
    )

    -- Give to player
    exports['ox_inventory']:AddItem(source, itemName, actualAmount)

    RealRPG.AddLog(businessId, 'item_taken', ('%s took %d x %s from stock'):format(playerName, actualAmount, itemName), playerName)

    return { success = true, message = ('Took %d x %s from stock'):format(actualAmount, itemName) }
end

-- ============================================
-- ORDER SUPPLIES (purchase from business funds)
-- ============================================

---@param stationId number
---@param businessId string
---@param itemName string
---@param amount number
---@param source number
---@return table
function RealRPG.OrderSupply(stationId, businessId, itemName, amount, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_orders')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to order supplies' }
    end

    if amount <= 0 then
        return { success = false, message = 'Invalid amount' }
    end

    -- Get stock item info
    local stockItem = MySQL.single.await(
        'SELECT * FROM `realrpg_supply_stock` WHERE `supply_station_id` = ? AND `item_name` = ?',
        { stationId, itemName }
    )

    if not stockItem then
        return { success = false, message = 'Item not configured for this station' }
    end

    -- Check capacity
    local spaceAvailable = stockItem.max_quantity - stockItem.quantity
    if spaceAvailable <= 0 then
        return { success = false, message = 'Stock is full, no orders needed' }
    end

    local actualAmount = math.min(amount, spaceAvailable)
    local totalCost = actualAmount * stockItem.cost_per_unit

    -- Check business balance
    local business = RealRPG.GetBusiness(businessId)
    if not business or business.balance < totalCost then
        return { success = false, message = ('Insufficient funds. Need $%d, have $%d'):format(totalCost, business and business.balance or 0) }
    end

    -- Deduct from business balance
    MySQL.update.await(
        'UPDATE `realrpg_businesses` SET `balance` = `balance` - ? WHERE `business_id` = ?',
        { totalCost, businessId }
    )

    -- Add to stock
    MySQL.update.await(
        'UPDATE `realrpg_supply_stock` SET `quantity` = `quantity` + ? WHERE `supply_station_id` = ? AND `item_name` = ?',
        { actualAmount, stationId, itemName }
    )

    -- Record expense
    RealRPG.AddTransaction(businessId, 'expense', totalCost, ('Supply order: %d x %s @ $%d each'):format(actualAmount, itemName, stockItem.cost_per_unit), playerName)

    RealRPG.AddLog(businessId, 'supply_ordered', ('%s ordered %d x %s ($%d)'):format(playerName, actualAmount, itemName, totalCost), playerName)

    return {
        success = true,
        message = ('Ordered %d x %s for $%d'):format(actualAmount, itemName, totalCost),
        cost = totalCost,
        quantity_added = actualAmount
    }
end
