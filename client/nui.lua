-- RealRPG Business System - NUI Callbacks
-- Handles all communication from NUI to client/server

-- Close tablet from NUI
RegisterNUICallback('close', function(_, cb)
    RealRPG.CloseTablet()
    cb('ok')
end)

-- Get businesses
RegisterNUICallback('getMyBusinesses', function(_, cb)
    local result = lib.callback.await('realrpg:server:getMyBusinesses', false)
    cb(result)
end)

-- Get all businesses (admin)
RegisterNUICallback('getAllBusinesses', function(_, cb)
    local result = lib.callback.await('realrpg:server:getAllBusinesses', false)
    cb(result)
end)

-- Create business
RegisterNUICallback('createBusiness', function(data, cb)
    local result = lib.callback.await('realrpg:server:createBusiness', false, data)
    cb(result)
end)


-- Update business
RegisterNUICallback('updateBusiness', function(data, cb)
    local result = lib.callback.await('realrpg:server:updateBusiness', false, data.businessId, data.updates)
    cb(result)
end)

-- Delete business
RegisterNUICallback('deleteBusiness', function(data, cb)
    local result = lib.callback.await('realrpg:server:deleteBusiness', false, data.businessId)
    cb(result)
end)

-- Get employees
RegisterNUICallback('getEmployees', function(data, cb)
    local result = lib.callback.await('realrpg:server:getEmployees', false, data.businessId)
    cb(result)
end)

-- Hire employee
RegisterNUICallback('hireEmployee', function(data, cb)
    local result = lib.callback.await('realrpg:server:hireEmployee', false, data.businessId, data.employee)
    cb(result)
end)

-- Fire employee
RegisterNUICallback('fireEmployee', function(data, cb)
    local result = lib.callback.await('realrpg:server:fireEmployee', false, data.businessId, data.identifier)
    cb(result)
end)

-- Promote employee
RegisterNUICallback('promoteEmployee', function(data, cb)
    local result = lib.callback.await('realrpg:server:promoteEmployee', false, data.businessId, data.identifier, data.rankId)
    cb(result)
end)

-- Get ranks
RegisterNUICallback('getRanks', function(data, cb)
    local result = lib.callback.await('realrpg:server:getRanks', false, data.businessId)
    cb(result)
end)

-- Create rank
RegisterNUICallback('createRank', function(data, cb)
    local result = lib.callback.await('realrpg:server:createRank', false, data.businessId, data.rank)
    cb(result)
end)


-- Update rank
RegisterNUICallback('updateRank', function(data, cb)
    local result = lib.callback.await('realrpg:server:updateRank', false, data.businessId, data.rankId, data.rank)
    cb(result)
end)

-- Delete rank
RegisterNUICallback('deleteRank', function(data, cb)
    local result = lib.callback.await('realrpg:server:deleteRank', false, data.businessId, data.rankId)
    cb(result)
end)

-- Deposit money
RegisterNUICallback('deposit', function(data, cb)
    local result = lib.callback.await('realrpg:server:deposit', false, data.businessId, data.amount)
    cb(result)
end)

-- Withdraw money
RegisterNUICallback('withdraw', function(data, cb)
    local result = lib.callback.await('realrpg:server:withdraw', false, data.businessId, data.amount)
    cb(result)
end)

-- Run payroll
RegisterNUICallback('runPayroll', function(data, cb)
    local result = lib.callback.await('realrpg:server:runPayroll', false, data.businessId)
    cb(result)
end)

-- Get transactions
RegisterNUICallback('getTransactions', function(data, cb)
    local result = lib.callback.await('realrpg:server:getTransactions', false, data.businessId, data.limit)
    cb(result)
end)

-- Get finance summary
RegisterNUICallback('getFinanceSummary', function(data, cb)
    local result = lib.callback.await('realrpg:server:getFinanceSummary', false, data.businessId)
    cb(result)
end)

-- Clock in
RegisterNUICallback('clockIn', function(data, cb)
    local result = lib.callback.await('realrpg:server:clockIn', false, data.businessId)
    cb(result)
end)

-- Clock out
RegisterNUICallback('clockOut', function(data, cb)
    local result = lib.callback.await('realrpg:server:clockOut', false, data.businessId)
    cb(result)
end)

-- Get logs
RegisterNUICallback('getLogs', function(data, cb)
    local result = lib.callback.await('realrpg:server:getLogs', false, data.businessId, data.limit)
    cb(result)
end)

-- Get online players
RegisterNUICallback('getOnlinePlayers', function(_, cb)
    local result = lib.callback.await('realrpg:server:getOnlinePlayers', false)
    cb(result)
end)



-- ============================================
-- PHASE 2: Items, Crafting, Menu NUI Callbacks
-- ============================================

-- Get items
RegisterNUICallback('getItems', function(data, cb)
    local result = lib.callback.await('realrpg:server:getItems', false, data.businessId)
    cb(result)
end)

-- Create item
RegisterNUICallback('createItem', function(data, cb)
    local result = lib.callback.await('realrpg:server:createItem', false, data.businessId, data)
    cb(result)
end)

-- Update item
RegisterNUICallback('updateItem', function(data, cb)
    local result = lib.callback.await('realrpg:server:updateItem', false, data.businessId, data.itemId, data.data)
    cb(result)
end)

-- Delete item
RegisterNUICallback('deleteItem', function(data, cb)
    local result = lib.callback.await('realrpg:server:deleteItem', false, data.businessId, data.itemId)
    cb(result)
end)

-- Get recipes
RegisterNUICallback('getRecipes', function(data, cb)
    local result = lib.callback.await('realrpg:server:getRecipes', false, data.businessId, data.category)
    cb(result)
end)

-- Create recipe
RegisterNUICallback('createRecipe', function(data, cb)
    local result = lib.callback.await('realrpg:server:createRecipe', false, data.businessId, data)
    cb(result)
end)

-- Update recipe
RegisterNUICallback('updateRecipe', function(data, cb)
    local result = lib.callback.await('realrpg:server:updateRecipe', false, data.businessId, data.recipeId, data.data)
    cb(result)
end)

-- Delete recipe
RegisterNUICallback('deleteRecipe', function(data, cb)
    local result = lib.callback.await('realrpg:server:deleteRecipe', false, data.businessId, data.recipeId)
    cb(result)
end)

-- Get menu items
RegisterNUICallback('getMenuItems', function(data, cb)
    local result = lib.callback.await('realrpg:server:getMenuItems', false, data.businessId)
    cb(result)
end)

-- Add menu item
RegisterNUICallback('addMenuItem', function(data, cb)
    local result = lib.callback.await('realrpg:server:addMenuItem', false, data.businessId, data)
    cb(result)
end)

-- Update menu item
RegisterNUICallback('updateMenuItem', function(data, cb)
    local result = lib.callback.await('realrpg:server:updateMenuItem', false, data.businessId, data.menuItemId, data.data)
    cb(result)
end)

-- Remove menu item
RegisterNUICallback('removeMenuItem', function(data, cb)
    local result = lib.callback.await('realrpg:server:removeMenuItem', false, data.businessId, data.menuItemId)
    cb(result)
end)

-- Get sales analytics
RegisterNUICallback('getSalesAnalytics', function(data, cb)
    local result = lib.callback.await('realrpg:server:getSalesAnalytics', false, data.businessId)
    cb(result)
end)



-- ============================================
-- PHASE 3: Placeables NUI Callbacks
-- ============================================

-- Get placeables for business
RegisterNUICallback('getPlaceables', function(data, cb)
    local result = lib.callback.await('realrpg:server:getPlaceablesForBusiness', false, data.businessId)
    cb(result)
end)

-- Delete placeable
RegisterNUICallback('deletePlaceable', function(data, cb)
    local result = lib.callback.await('realrpg:server:deletePlaceable', false, data.businessId, data.placeableId)
    cb(result)
end)

-- Toggle placeable
RegisterNUICallback('togglePlaceable', function(data, cb)
    local result = lib.callback.await('realrpg:server:togglePlaceable', false, data.businessId, data.placeableId)
    cb(result)
end)

-- Start placement mode from NUI
RegisterNUICallback('startPlacement', function(data, cb)
    -- Close NUI first, then enter placement mode
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })

    Wait(200)

    RealRPG.StartPlacement(data.type, {
        businessId = data.businessId,
        model = data.model,
    })

    cb('ok')
end)

-- Close media viewer
RegisterNUICallback('closeMedia', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)



-- ============================================
-- PHASE 4: Orders & Deliveries NUI Callbacks
-- ============================================

-- Get order catalog
RegisterNUICallback('getOrderCatalog', function(data, cb)
    local result = lib.callback.await('realrpg:server:getOrderCatalog', false, data.businessId)
    cb(result)
end)

-- Add to catalog
RegisterNUICallback('addToCatalog', function(data, cb)
    local result = lib.callback.await('realrpg:server:addToCatalog', false, data.businessId, data.item)
    cb(result)
end)

-- Remove from catalog
RegisterNUICallback('removeFromCatalog', function(data, cb)
    local result = lib.callback.await('realrpg:server:removeFromCatalog', false, data.businessId, data.catalogItemId)
    cb(result)
end)

-- Place order
RegisterNUICallback('placeOrder', function(data, cb)
    local result = lib.callback.await('realrpg:server:placeOrder', false, data.businessId, data.order)
    cb(result)
end)

-- Get orders
RegisterNUICallback('getOrders', function(data, cb)
    local result = lib.callback.await('realrpg:server:getOrders', false, data.businessId, data.status)
    cb(result)
end)

-- Cancel order
RegisterNUICallback('cancelOrder', function(data, cb)
    local result = lib.callback.await('realrpg:server:cancelOrder', false, data.businessId, data.orderId)
    cb(result)
end)

-- Get delivery routes
RegisterNUICallback('getDeliveryRoutes', function(data, cb)
    local result = lib.callback.await('realrpg:server:getDeliveryRoutes', false, data.businessId)
    cb(result)
end)

-- Start delivery
RegisterNUICallback('startDelivery', function(data, cb)
    -- Close NUI first
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    Wait(300)

    RealRPG.StartDeliveryMission(data.businessId, data.routeId)
    cb({ success = true })
end)

-- Get delivery history
RegisterNUICallback('getDeliveryHistory', function(data, cb)
    local result = lib.callback.await('realrpg:server:getDeliveryHistory', false, data.businessId)
    cb(result)
end)



-- ============================================
-- PHASE 5: Hiring NUI Callbacks
-- ============================================

-- Hiring settings
RegisterNUICallback('getHiringSettings', function(data, cb)
    local result = lib.callback.await('realrpg:server:getHiringSettings', false, data.businessId)
    cb(result)
end)

RegisterNUICallback('updateHiringSettings', function(data, cb)
    local result = lib.callback.await('realrpg:server:updateHiringSettings', false, data.businessId, data.settings)
    cb(result)
end)

-- Questions
RegisterNUICallback('getApplicationQuestions', function(data, cb)
    local result = lib.callback.await('realrpg:server:getApplicationQuestions', false, data.businessId)
    cb(result)
end)

RegisterNUICallback('addApplicationQuestion', function(data, cb)
    local result = lib.callback.await('realrpg:server:addApplicationQuestion', false, data.businessId, data.question)
    cb(result)
end)

RegisterNUICallback('deleteApplicationQuestion', function(data, cb)
    local result = lib.callback.await('realrpg:server:deleteApplicationQuestion', false, data.businessId, data.questionId)
    cb(result)
end)

-- Applications
RegisterNUICallback('getApplications', function(data, cb)
    local result = lib.callback.await('realrpg:server:getApplications', false, data.businessId, data.status)
    cb(result)
end)

RegisterNUICallback('getMyApplications', function(_, cb)
    local result = lib.callback.await('realrpg:server:getMyApplications', false)
    cb(result)
end)

RegisterNUICallback('submitApplication', function(data, cb)
    local result = lib.callback.await('realrpg:server:submitApplication', false, data.businessId, data.answers)
    cb(result)
end)

RegisterNUICallback('reviewApplication', function(data, cb)
    local result = lib.callback.await('realrpg:server:reviewApplication', false, data.businessId, data.applicationId, data.decision, data.notes, data.rankId)
    cb(result)
end)

RegisterNUICallback('withdrawApplication', function(data, cb)
    local result = lib.callback.await('realrpg:server:withdrawApplication', false, data.businessId, data.applicationId)
    cb(result)
end)

-- Hiring businesses (for player browsing)
RegisterNUICallback('getHiringBusinesses', function(_, cb)
    local result = lib.callback.await('realrpg:server:getHiringBusinesses', false)
    cb(result)
end)

-- Emails
RegisterNUICallback('getApplicationEmails', function(data, cb)
    local result = lib.callback.await('realrpg:server:getApplicationEmails', false, data.applicationId)
    cb(result)
end)

RegisterNUICallback('sendApplicationEmail', function(data, cb)
    local result = lib.callback.await('realrpg:server:sendApplicationEmail', false, data.applicationId, data.subject, data.body, data.senderType)
    cb(result)
end)



-- ============================================
-- PHASE 6: Media & Displays NUI Callbacks
-- ============================================

RegisterNUICallback('getDuiScreens', function(data, cb)
    local result = lib.callback.await('realrpg:server:getDuiScreens', false, data.businessId, data.typeFilter)
    cb(result)
end)

RegisterNUICallback('createDuiScreen', function(data, cb)
    local result = lib.callback.await('realrpg:server:createDuiScreen', false, data.businessId, data.screen)
    cb(result)
end)

RegisterNUICallback('updateDuiScreen', function(data, cb)
    local result = lib.callback.await('realrpg:server:updateDuiScreen', false, data.businessId, data.screenId, data.data)
    cb(result)
end)

RegisterNUICallback('deleteDuiScreen', function(data, cb)
    local result = lib.callback.await('realrpg:server:deleteDuiScreen', false, data.businessId, data.screenId)
    cb(result)
end)

RegisterNUICallback('getMediaLibrary', function(data, cb)
    local result = lib.callback.await('realrpg:server:getMediaLibrary', false, data.businessId)
    cb(result)
end)

RegisterNUICallback('addMedia', function(data, cb)
    local result = lib.callback.await('realrpg:server:addMedia', false, data.businessId, data.media)
    cb(result)
end)

RegisterNUICallback('deleteMedia', function(data, cb)
    local result = lib.callback.await('realrpg:server:deleteMedia', false, data.businessId, data.mediaId)
    cb(result)
end)
