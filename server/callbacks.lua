-- RealRPG Business System - Server Callbacks (ox_lib)
-- All NUI <-> Server communication

-- Get player's businesses
lib.callback.register('realrpg:server:getMyBusinesses', function(source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    if not identifier then return { owned = {}, employed = {} } end
    return RealRPG.GetPlayerBusinesses(identifier)
end)

-- Get all businesses (admin)
lib.callback.register('realrpg:server:getAllBusinesses', function(source)
    if not RealRPG.IsAdmin(source) then return {} end
    return RealRPG.GetAllBusinesses()
end)

-- Get single business details
lib.callback.register('realrpg:server:getBusiness', function(source, businessId)
    return RealRPG.GetBusiness(businessId)
end)


-- Create business (admin only)
lib.callback.register('realrpg:server:createBusiness', function(source, data)
    return RealRPG.CreateBusiness(source, data)
end)

-- Update business
lib.callback.register('realrpg:server:updateBusiness', function(source, businessId, data)
    return RealRPG.UpdateBusiness(businessId, data, source)
end)

-- Delete business (admin only)
lib.callback.register('realrpg:server:deleteBusiness', function(source, businessId)
    return RealRPG.DeleteBusiness(businessId, source)
end)

-- Get employees
lib.callback.register('realrpg:server:getEmployees', function(source, businessId)
    return RealRPG.GetEmployees(businessId)
end)

-- Hire employee
lib.callback.register('realrpg:server:hireEmployee', function(source, businessId, data)
    return RealRPG.HireEmployee(businessId, data, source)
end)

-- Fire employee
lib.callback.register('realrpg:server:fireEmployee', function(source, businessId, employeeIdentifier)
    return RealRPG.FireEmployee(businessId, employeeIdentifier, source)
end)


-- Promote/change employee rank
lib.callback.register('realrpg:server:promoteEmployee', function(source, businessId, employeeIdentifier, newRankId)
    return RealRPG.PromoteEmployee(businessId, employeeIdentifier, newRankId, source)
end)

-- Get ranks
lib.callback.register('realrpg:server:getRanks', function(source, businessId)
    return RealRPG.GetRanks(businessId)
end)

-- Create rank
lib.callback.register('realrpg:server:createRank', function(source, businessId, data)
    return RealRPG.CreateRank(businessId, data, source)
end)

-- Update rank
lib.callback.register('realrpg:server:updateRank', function(source, businessId, rankId, data)
    return RealRPG.UpdateRank(businessId, rankId, data, source)
end)

-- Delete rank
lib.callback.register('realrpg:server:deleteRank', function(source, businessId, rankId)
    return RealRPG.DeleteRank(businessId, rankId, source)
end)

-- Finance: Deposit
lib.callback.register('realrpg:server:deposit', function(source, businessId, amount)
    return RealRPG.DepositMoney(businessId, amount, source)
end)

-- Finance: Withdraw
lib.callback.register('realrpg:server:withdraw', function(source, businessId, amount)
    return RealRPG.WithdrawMoney(businessId, amount, source)
end)

-- Finance: Run Payroll
lib.callback.register('realrpg:server:runPayroll', function(source, businessId)
    return RealRPG.RunPayroll(businessId, source)
end)


-- Finance: Get transactions
lib.callback.register('realrpg:server:getTransactions', function(source, businessId, limit)
    return RealRPG.GetTransactions(businessId, limit)
end)

-- Finance: Get summary
lib.callback.register('realrpg:server:getFinanceSummary', function(source, businessId)
    return RealRPG.GetFinanceSummary(businessId)
end)

-- Clock In
lib.callback.register('realrpg:server:clockIn', function(source, businessId)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    return RealRPG.ClockIn(businessId, identifier, source)
end)

-- Clock Out
lib.callback.register('realrpg:server:clockOut', function(source, businessId)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    return RealRPG.ClockOut(businessId, identifier, source)
end)

-- Get Logs
lib.callback.register('realrpg:server:getLogs', function(source, businessId, limit)
    limit = limit or 100
    local logs = MySQL.query.await([[
        SELECT * FROM `realrpg_logs`
        WHERE `business_id` = ?
        ORDER BY `created_at` DESC
        LIMIT ?
    ]], { businessId, limit })
    return logs or {}
end)

-- Get online players (for hiring)
lib.callback.register('realrpg:server:getOnlinePlayers', function(source)
    local players = {}
    local xPlayers = RealRPG.Bridge.GetAllPlayers()
    for _, xPlayer in pairs(xPlayers) do
        table.insert(players, {
            source = xPlayer.source,
            identifier = xPlayer.identifier,
            name = xPlayer.getName(),
            job = xPlayer.getJob().name,
        })
    end
    return players
end)

-- Check if player is admin
lib.callback.register('realrpg:server:isAdmin', function(source)
    return RealRPG.IsAdmin(source)
end)


-- ============================================
-- PHASE 2: Items, Crafting, Sales, Supply
-- ============================================

-- ITEMS
lib.callback.register('realrpg:server:getItems', function(source, businessId)
    return RealRPG.GetItems(businessId)
end)

lib.callback.register('realrpg:server:createItem', function(source, businessId, data)
    return RealRPG.CreateItem(businessId, data, source)
end)

lib.callback.register('realrpg:server:updateItem', function(source, businessId, itemId, data)
    return RealRPG.UpdateItem(businessId, itemId, data, source)
end)

lib.callback.register('realrpg:server:deleteItem', function(source, businessId, itemId)
    return RealRPG.DeleteItem(businessId, itemId, source)
end)

-- RECIPES
lib.callback.register('realrpg:server:getRecipes', function(source, businessId, category)
    return RealRPG.GetRecipes(businessId, category)
end)

lib.callback.register('realrpg:server:createRecipe', function(source, businessId, data)
    return RealRPG.CreateRecipe(businessId, data, source)
end)

lib.callback.register('realrpg:server:updateRecipe', function(source, businessId, recipeId, data)
    return RealRPG.UpdateRecipe(businessId, recipeId, data, source)
end)

lib.callback.register('realrpg:server:deleteRecipe', function(source, businessId, recipeId)
    return RealRPG.DeleteRecipe(businessId, recipeId, source)
end)

-- CRAFTING
lib.callback.register('realrpg:server:craftItem', function(source, businessId, recipeId)
    return RealRPG.CraftItem(businessId, recipeId, source)
end)

lib.callback.register('realrpg:server:getAllCraftingStations', function(source)
    return RealRPG.GetAllCraftingStations()
end)

lib.callback.register('realrpg:server:getRecipesForStation', function(source, stationId, businessId)
    -- Get station to check categories filter
    local stations = RealRPG.GetCraftingStations(businessId)
    local station = nil
    for _, s in ipairs(stations) do
        if s.id == stationId then
            station = s
            break
        end
    end

    local recipes = RealRPG.GetRecipes(businessId)

    -- Filter by station categories if set
    if station and station.categories and #station.categories > 0 then
        local filtered = {}
        for _, recipe in ipairs(recipes) do
            for _, cat in ipairs(station.categories) do
                if recipe.category == cat then
                    table.insert(filtered, recipe)
                    break
                end
            end
        end
        return filtered
    end

    -- Return only active recipes
    local active = {}
    for _, recipe in ipairs(recipes) do
        if recipe.is_active == 1 then
            table.insert(active, recipe)
        end
    end
    return active
end)

-- MENU
lib.callback.register('realrpg:server:getMenuItems', function(source, businessId)
    return RealRPG.GetMenuItems(businessId)
end)

lib.callback.register('realrpg:server:getAvailableMenu', function(source, businessId)
    return RealRPG.GetAvailableMenuItems(businessId)
end)

lib.callback.register('realrpg:server:addMenuItem', function(source, businessId, data)
    return RealRPG.AddMenuItem(businessId, data, source)
end)

lib.callback.register('realrpg:server:updateMenuItem', function(source, businessId, menuItemId, data)
    return RealRPG.UpdateMenuItem(businessId, menuItemId, data, source)
end)

lib.callback.register('realrpg:server:removeMenuItem', function(source, businessId, menuItemId)
    return RealRPG.RemoveMenuItem(businessId, menuItemId, source)
end)

-- SALES
lib.callback.register('realrpg:server:processSale', function(source, businessId, data)
    return RealRPG.ProcessSale(businessId, data, source)
end)

lib.callback.register('realrpg:server:getSalesAnalytics', function(source, businessId)
    return RealRPG.GetSalesAnalytics(businessId)
end)

lib.callback.register('realrpg:server:getSalesHistory', function(source, businessId, limit)
    return RealRPG.GetSalesHistory(businessId, limit)
end)

-- Customer self-service purchase
lib.callback.register('realrpg:server:customerPurchase', function(source, data)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local menuItem = MySQL.single.await(
        'SELECT * FROM `realrpg_menu_items` WHERE `id` = ? AND `business_id` = ?',
        { data.menu_item_id, data.business_id }
    )

    if not menuItem then
        return { success = false, message = 'Item not found' }
    end

    if menuItem.is_available == 0 then
        return { success = false, message = 'Item is not available' }
    end

    if menuItem.stock ~= -1 and menuItem.stock < (data.quantity or 1) then
        return { success = false, message = 'Out of stock' }
    end

    local quantity = data.quantity or 1
    local unitPrice = menuItem.price
    local discount = menuItem.discount_percent or 0
    local discountAmount = math.floor(unitPrice * (discount / 100))
    local finalPrice = (unitPrice - discountAmount) * quantity

    -- Charge customer
    local charged = false
    if data.payment_method == 'bank' then
        local xPlayer = RealRPG.Bridge.GetPlayer(source)
        if xPlayer and xPlayer.getAccount('bank').money >= finalPrice then
            xPlayer.removeAccountMoney('bank', finalPrice, 'Business purchase')
            charged = true
        end
    else
        local xPlayer = RealRPG.Bridge.GetPlayer(source)
        if xPlayer and xPlayer.getMoney() >= finalPrice then
            xPlayer.removeMoney(finalPrice, 'Business purchase')
            charged = true
        end
    end

    if not charged then
        return { success = false, message = 'Insufficient funds' }
    end

    -- Give item
    exports['ox_inventory']:AddItem(source, menuItem.item_name, quantity)

    -- Update stock
    if menuItem.stock ~= -1 then
        MySQL.update.await(
            'UPDATE `realrpg_menu_items` SET `stock` = `stock` - ? WHERE `id` = ?',
            { quantity, menuItem.id }
        )
    end

    -- Add income to business
    MySQL.update.await(
        'UPDATE `realrpg_businesses` SET `balance` = `balance` + ? WHERE `business_id` = ?',
        { finalPrice, data.business_id }
    )

    -- Record sale
    MySQL.insert.await([[
        INSERT INTO `realrpg_sales`
        (`business_id`, `register_id`, `employee_identifier`, `employee_name`, `customer_identifier`, `customer_name`, `items`, `subtotal`, `discount`, `total`, `employee_cut`, `business_cut`, `payment_method`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        data.business_id,
        data.register_id,
        'self-service',
        'Self-Service',
        identifier,
        playerName,
        json.encode({{ item_name = menuItem.item_name, label = menuItem.label, quantity = quantity, unit_price = unitPrice, total = finalPrice }}),
        unitPrice * quantity,
        discountAmount * quantity,
        finalPrice,
        0,
        finalPrice,
        data.payment_method or 'cash'
    })

    RealRPG.AddTransaction(data.business_id, 'income', finalPrice, ('Self-service: %s x%d by %s'):format(menuItem.label, quantity, playerName), playerName)

    return { success = true, message = ('Purchased %s x%d for $%d'):format(menuItem.label, quantity, finalPrice) }
end)

-- REGISTERS
lib.callback.register('realrpg:server:getAllRegisters', function(source)
    return RealRPG.GetAllRegisters()
end)

-- SUPPLY STATIONS
lib.callback.register('realrpg:server:getAllSupplyStations', function(source)
    return RealRPG.GetAllSupplyStations()
end)

lib.callback.register('realrpg:server:getStockItems', function(source, stationId)
    return RealRPG.GetStockItems(stationId)
end)

lib.callback.register('realrpg:server:restockItem', function(source, data)
    return RealRPG.RestockItem(data.station_id, data.business_id, data.item_name, data.amount, source)
end)

lib.callback.register('realrpg:server:takeFromStock', function(source, data)
    return RealRPG.TakeFromStock(data.station_id, data.business_id, data.item_name, data.amount, source)
end)

lib.callback.register('realrpg:server:orderSupply', function(source, data)
    return RealRPG.OrderSupply(data.station_id, data.business_id, data.item_name, data.amount, source)
end)



-- ============================================
-- PHASE 3: Placeables, Zones, Garages, Elevators
-- ============================================

-- PLACEABLES
lib.callback.register('realrpg:server:getAllPlaceables', function(source)
    return RealRPG.GetAllPlaceables()
end)

lib.callback.register('realrpg:server:getPlaceables', function(source, businessId, typeFilter)
    return RealRPG.GetPlaceables(businessId, typeFilter)
end)

lib.callback.register('realrpg:server:getPlaceablesForBusiness', function(source, businessId)
    return RealRPG.GetAllPlaceablesForBusiness(businessId, true)
end)

lib.callback.register('realrpg:server:createPlaceable', function(source, businessId, data)
    return RealRPG.CreatePlaceable(businessId, data, source)
end)

lib.callback.register('realrpg:server:updatePlaceable', function(source, businessId, placeableId, data)
    return RealRPG.UpdatePlaceable(businessId, placeableId, data, source)
end)

lib.callback.register('realrpg:server:deletePlaceable', function(source, businessId, placeableId)
    return RealRPG.DeletePlaceable(businessId, placeableId, source)
end)

lib.callback.register('realrpg:server:movePlaceable', function(source, businessId, placeableId, coords, rotation)
    return RealRPG.MovePlaceable(businessId, placeableId, coords, rotation, source)
end)

lib.callback.register('realrpg:server:togglePlaceable', function(source, businessId, placeableId)
    return RealRPG.TogglePlaceable(businessId, placeableId, source)
end)

-- ZONES
lib.callback.register('realrpg:server:getAllZones', function(source)
    return RealRPG.GetAllZones()
end)

lib.callback.register('realrpg:server:getZones', function(source, businessId)
    return RealRPG.GetZones(businessId)
end)

lib.callback.register('realrpg:server:createZone', function(source, businessId, data)
    return RealRPG.CreateZone(businessId, data, source)
end)

lib.callback.register('realrpg:server:updateZone', function(source, businessId, zoneId, data)
    return RealRPG.UpdateZone(businessId, zoneId, data, source)
end)

lib.callback.register('realrpg:server:deleteZone', function(source, businessId, zoneId)
    return RealRPG.DeleteZone(businessId, zoneId, source)
end)

-- GARAGES
lib.callback.register('realrpg:server:getAllGarages', function(source)
    return RealRPG.GetAllGarages()
end)

lib.callback.register('realrpg:server:getGarages', function(source, businessId)
    return RealRPG.GetGarages(businessId)
end)

lib.callback.register('realrpg:server:createGarage', function(source, businessId, data)
    return RealRPG.CreateGarage(businessId, data, source)
end)

lib.callback.register('realrpg:server:deleteGarage', function(source, businessId, garageId)
    return RealRPG.DeleteGarage(businessId, garageId, source)
end)

lib.callback.register('realrpg:server:getGarageVehicles', function(source, garageId)
    return RealRPG.GetGarageVehicles(garageId)
end)

lib.callback.register('realrpg:server:addVehicleToGarage', function(source, businessId, garageId, data)
    return RealRPG.AddVehicleToGarage(businessId, garageId, data, source)
end)

lib.callback.register('realrpg:server:removeVehicleFromGarage', function(source, businessId, vehicleId)
    return RealRPG.RemoveVehicleFromGarage(businessId, vehicleId, source)
end)

lib.callback.register('realrpg:server:spawnGarageVehicle', function(source, vehicleId, garageId)
    return RealRPG.SpawnGarageVehicle(vehicleId, garageId, source)
end)

lib.callback.register('realrpg:server:storeGarageVehicle', function(source, vehicleId, properties)
    return RealRPG.StoreGarageVehicle(vehicleId, properties, source)
end)

-- ELEVATORS
lib.callback.register('realrpg:server:getAllElevators', function(source)
    return RealRPG.GetAllElevators()
end)

lib.callback.register('realrpg:server:getElevators', function(source, businessId)
    return RealRPG.GetElevators(businessId)
end)

lib.callback.register('realrpg:server:createElevator', function(source, businessId, data)
    return RealRPG.CreateElevator(businessId, data, source)
end)

lib.callback.register('realrpg:server:deleteElevator', function(source, businessId, elevatorId)
    return RealRPG.DeleteElevator(businessId, elevatorId, source)
end)

lib.callback.register('realrpg:server:addElevatorFloor', function(source, elevatorId, floorData)
    return RealRPG.AddElevatorFloor(elevatorId, floorData, source)
end)

lib.callback.register('realrpg:server:removeElevatorFloor', function(source, floorId)
    return RealRPG.RemoveElevatorFloor(floorId)
end)



-- ============================================
-- PHASE 4: Orders & Deliveries
-- ============================================

-- ORDER CATALOG
lib.callback.register('realrpg:server:getOrderCatalog', function(source, businessId)
    return RealRPG.GetOrderCatalog(businessId)
end)

lib.callback.register('realrpg:server:addToCatalog', function(source, businessId, data)
    return RealRPG.AddToCatalog(businessId, data, source)
end)

lib.callback.register('realrpg:server:removeFromCatalog', function(source, businessId, catalogItemId)
    return RealRPG.RemoveFromCatalog(businessId, catalogItemId, source)
end)

-- ORDERS
lib.callback.register('realrpg:server:getOrders', function(source, businessId, status)
    return RealRPG.GetOrders(businessId, status)
end)

lib.callback.register('realrpg:server:placeOrder', function(source, businessId, data)
    return RealRPG.PlaceOrder(businessId, data, source)
end)

lib.callback.register('realrpg:server:cancelOrder', function(source, businessId, orderId)
    return RealRPG.CancelOrder(businessId, orderId, source)
end)

lib.callback.register('realrpg:server:collectOrder', function(source, orderId)
    return RealRPG.CollectOrder(orderId, source)
end)

lib.callback.register('realrpg:server:getDeliveredOrders', function(source, businessId, pickupPointId)
    local orders = MySQL.query.await([[
        SELECT * FROM `realrpg_orders`
        WHERE `business_id` = ? AND `status` = 'delivered'
        AND (`pickup_point_id` = ? OR `pickup_point_id` IS NULL)
        ORDER BY `delivered_at` DESC
    ]], { businessId, pickupPointId })

    for _, order in ipairs(orders or {}) do
        if order.items then order.items = json.decode(order.items) or {} end
    end
    return orders or {}
end)

-- DELIVERY MISSIONS
lib.callback.register('realrpg:server:getDeliveryRoutes', function(source, businessId)
    return RealRPG.GetDeliveryRoutes(businessId)
end)

lib.callback.register('realrpg:server:createDeliveryRoute', function(source, businessId, data)
    return RealRPG.CreateDeliveryRoute(businessId, data, source)
end)

lib.callback.register('realrpg:server:deleteDeliveryRoute', function(source, businessId, routeId)
    return RealRPG.DeleteDeliveryRoute(businessId, routeId, source)
end)

lib.callback.register('realrpg:server:startDelivery', function(source, businessId, routeId)
    return RealRPG.StartDelivery(businessId, routeId, source)
end)

lib.callback.register('realrpg:server:completeDelivery', function(source, businessId, routeId, completedStops, totalStops, reward)
    return RealRPG.CompleteDelivery(businessId, routeId, completedStops, totalStops, reward, source)
end)

lib.callback.register('realrpg:server:getDeliveryHistory', function(source, businessId)
    return RealRPG.GetDeliveryHistory(businessId)
end)

-- PICKUP POINTS
lib.callback.register('realrpg:server:getAllPickupPoints', function(source)
    local points = MySQL.query.await([[
        SELECT pp.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_pickup_points` pp
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = pp.`business_id`
        WHERE pp.`is_active` = 1
    ]], {})

    for _, p in ipairs(points or {}) do
        if p.coords then p.coords = json.decode(p.coords) or {} end
    end
    return points or {}
end)



-- ============================================
-- PHASE 5: Hiring System
-- ============================================

-- Hiring settings
lib.callback.register('realrpg:server:getHiringSettings', function(source, businessId)
    return RealRPG.GetHiringSettings(businessId)
end)

lib.callback.register('realrpg:server:updateHiringSettings', function(source, businessId, data)
    return RealRPG.UpdateHiringSettings(businessId, data, source)
end)

-- Application questions
lib.callback.register('realrpg:server:getApplicationQuestions', function(source, businessId)
    return RealRPG.GetApplicationQuestions(businessId)
end)

lib.callback.register('realrpg:server:addApplicationQuestion', function(source, businessId, data)
    return RealRPG.AddApplicationQuestion(businessId, data, source)
end)

lib.callback.register('realrpg:server:updateApplicationQuestion', function(source, businessId, questionId, data)
    return RealRPG.UpdateApplicationQuestion(businessId, questionId, data, source)
end)

lib.callback.register('realrpg:server:deleteApplicationQuestion', function(source, businessId, questionId)
    return RealRPG.DeleteApplicationQuestion(businessId, questionId, source)
end)

-- Applications
lib.callback.register('realrpg:server:submitApplication', function(source, businessId, answers)
    return RealRPG.SubmitApplication(businessId, answers, source)
end)

lib.callback.register('realrpg:server:getApplications', function(source, businessId, statusFilter)
    return RealRPG.GetApplications(businessId, statusFilter)
end)

lib.callback.register('realrpg:server:getMyApplications', function(source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    if not identifier then return {} end
    return RealRPG.GetMyApplications(identifier)
end)

lib.callback.register('realrpg:server:reviewApplication', function(source, businessId, applicationId, decision, notes, rankId)
    return RealRPG.ReviewApplication(businessId, applicationId, decision, notes, rankId, source)
end)

lib.callback.register('realrpg:server:withdrawApplication', function(source, businessId, applicationId)
    return RealRPG.WithdrawApplication(businessId, applicationId, source)
end)

-- Emails
lib.callback.register('realrpg:server:getApplicationEmails', function(source, applicationId)
    return RealRPG.GetApplicationEmails(applicationId)
end)

lib.callback.register('realrpg:server:sendApplicationEmail', function(source, applicationId, subject, body, senderType)
    local playerName = RealRPG.Bridge.GetPlayerName(source)
    return RealRPG.SendApplicationEmail(applicationId, senderType or 'business', playerName, subject, body)
end)

lib.callback.register('realrpg:server:markEmailsRead', function(source, applicationId, readerType)
    RealRPG.MarkEmailsRead(applicationId, readerType)
    return true
end)

-- Hiring businesses list
lib.callback.register('realrpg:server:getHiringBusinesses', function(source)
    return RealRPG.GetHiringBusinesses()
end)



-- ============================================
-- PHASE 6: Media & Displays
-- ============================================

lib.callback.register('realrpg:server:getAllDuiScreens', function(source)
    return RealRPG.GetAllDuiScreens()
end)

lib.callback.register('realrpg:server:getDuiScreens', function(source, businessId, typeFilter)
    return RealRPG.GetDuiScreens(businessId, typeFilter)
end)

lib.callback.register('realrpg:server:createDuiScreen', function(source, businessId, data)
    return RealRPG.CreateDuiScreen(businessId, data, source)
end)

lib.callback.register('realrpg:server:updateDuiScreen', function(source, businessId, screenId, data)
    return RealRPG.UpdateDuiScreen(businessId, screenId, data, source)
end)

lib.callback.register('realrpg:server:deleteDuiScreen', function(source, businessId, screenId)
    return RealRPG.DeleteDuiScreen(businessId, screenId, source)
end)

lib.callback.register('realrpg:server:getMediaLibrary', function(source, businessId)
    return RealRPG.GetMediaLibrary(businessId)
end)

lib.callback.register('realrpg:server:addMedia', function(source, businessId, data)
    return RealRPG.AddMedia(businessId, data, source)
end)

lib.callback.register('realrpg:server:deleteMedia', function(source, businessId, mediaId)
    return RealRPG.DeleteMedia(businessId, mediaId, source)
end)
