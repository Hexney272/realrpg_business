-- RealRPG Business System - Recipe & Crafting System

-- ============================================
-- RECIPE MANAGEMENT
-- ============================================

---@param businessId string
---@param data table { name, result_item, result_count, craft_time, required_rank, category, ingredients }
---@param source number
---@return table
function RealRPG.CreateRecipe(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_crafting')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to manage crafting' }
    end

    -- Validate
    if not data.name or not data.result_item then
        return { success = false, message = 'Recipe name and result item are required' }
    end

    if not data.ingredients or #data.ingredients == 0 then
        return { success = false, message = 'At least one ingredient is required' }
    end

    -- Insert recipe
    local recipeId = MySQL.insert.await([[
        INSERT INTO `realrpg_recipes` (`business_id`, `name`, `result_item`, `result_count`, `craft_time`, `required_rank`, `category`)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.name,
        data.result_item,
        data.result_count or 1,
        data.craft_time or 5,
        data.required_rank or 1,
        data.category or 'general'
    })

    if not recipeId then
        return { success = false, message = 'Failed to create recipe' }
    end

    -- Insert ingredients
    for _, ingredient in ipairs(data.ingredients) do
        if ingredient.item_name and ingredient.count and ingredient.count > 0 then
            MySQL.insert.await([[
                INSERT INTO `realrpg_recipe_ingredients` (`recipe_id`, `item_name`, `count`)
                VALUES (?, ?, ?)
            ]], { recipeId, ingredient.item_name, ingredient.count })
        end
    end

    RealRPG.AddLog(businessId, 'recipe_created', ('%s created recipe "%s"'):format(playerName, data.name), playerName)

    return { success = true, message = 'Recipe created successfully', recipe_id = recipeId }
end

---@param businessId string
---@param recipeId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdateRecipe(businessId, recipeId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_crafting')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local recipe = MySQL.single.await(
        'SELECT * FROM `realrpg_recipes` WHERE `id` = ? AND `business_id` = ?',
        { recipeId, businessId }
    )

    if not recipe then
        return { success = false, message = 'Recipe not found' }
    end

    -- Update recipe fields
    local updates = {}
    local params = {}

    if data.name then
        table.insert(updates, '`name` = ?')
        table.insert(params, data.name)
    end

    if data.result_item then
        table.insert(updates, '`result_item` = ?')
        table.insert(params, data.result_item)
    end

    if data.result_count then
        table.insert(updates, '`result_count` = ?')
        table.insert(params, data.result_count)
    end

    if data.craft_time then
        table.insert(updates, '`craft_time` = ?')
        table.insert(params, data.craft_time)
    end

    if data.required_rank then
        table.insert(updates, '`required_rank` = ?')
        table.insert(params, data.required_rank)
    end

    if data.category then
        table.insert(updates, '`category` = ?')
        table.insert(params, data.category)
    end

    if data.is_active ~= nil then
        table.insert(updates, '`is_active` = ?')
        table.insert(params, data.is_active and 1 or 0)
    end

    if #updates > 0 then
        table.insert(params, recipeId)
        table.insert(params, businessId)
        MySQL.update.await(
            ('UPDATE `realrpg_recipes` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
            params
        )
    end

    -- Update ingredients if provided
    if data.ingredients then
        -- Remove old ingredients
        MySQL.update.await('DELETE FROM `realrpg_recipe_ingredients` WHERE `recipe_id` = ?', { recipeId })

        -- Insert new ingredients
        for _, ingredient in ipairs(data.ingredients) do
            if ingredient.item_name and ingredient.count and ingredient.count > 0 then
                MySQL.insert.await([[
                    INSERT INTO `realrpg_recipe_ingredients` (`recipe_id`, `item_name`, `count`)
                    VALUES (?, ?, ?)
                ]], { recipeId, ingredient.item_name, ingredient.count })
            end
        end
    end

    RealRPG.AddLog(businessId, 'recipe_updated', ('%s updated recipe "%s"'):format(playerName, data.name or recipe.name), playerName)

    return { success = true, message = 'Recipe updated successfully' }
end

---@param businessId string
---@param recipeId number
---@param source number
---@return table
function RealRPG.DeleteRecipe(businessId, recipeId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_crafting')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local recipe = MySQL.single.await(
        'SELECT * FROM `realrpg_recipes` WHERE `id` = ? AND `business_id` = ?',
        { recipeId, businessId }
    )

    if not recipe then
        return { success = false, message = 'Recipe not found' }
    end

    -- Ingredients are cascade deleted
    MySQL.update.await(
        'DELETE FROM `realrpg_recipes` WHERE `id` = ? AND `business_id` = ?',
        { recipeId, businessId }
    )

    RealRPG.AddLog(businessId, 'recipe_deleted', ('%s deleted recipe "%s"'):format(playerName, recipe.name), playerName)

    return { success = true, message = 'Recipe deleted successfully' }
end

---@param businessId string
---@param category? string
---@return table
function RealRPG.GetRecipes(businessId, category)
    local query = [[
        SELECT r.*, GROUP_CONCAT(
            CONCAT(ri.`item_name`, ':', ri.`count`) SEPARATOR '|'
        ) as `ingredient_list`
        FROM `realrpg_recipes` r
        LEFT JOIN `realrpg_recipe_ingredients` ri ON ri.`recipe_id` = r.`id`
        WHERE r.`business_id` = ?
    ]]
    local params = { businessId }

    if category and category ~= 'all' then
        query = query .. ' AND r.`category` = ?'
        table.insert(params, category)
    end

    query = query .. ' GROUP BY r.`id` ORDER BY r.`category`, r.`name`'

    local recipes = MySQL.query.await(query, params)

    -- Parse ingredient list into structured data
    for _, recipe in ipairs(recipes or {}) do
        recipe.ingredients = {}
        if recipe.ingredient_list then
            for part in recipe.ingredient_list:gmatch('[^|]+') do
                local item_name, count = part:match('(.+):(%d+)')
                if item_name then
                    table.insert(recipe.ingredients, {
                        item_name = item_name,
                        count = tonumber(count) or 1
                    })
                end
            end
        end
        recipe.ingredient_list = nil
    end

    return recipes or {}
end

---@param recipeId number
---@return table|nil
function RealRPG.GetRecipeWithIngredients(recipeId)
    local recipe = MySQL.single.await(
        'SELECT * FROM `realrpg_recipes` WHERE `id` = ?',
        { recipeId }
    )

    if not recipe then return nil end

    local ingredients = MySQL.query.await(
        'SELECT * FROM `realrpg_recipe_ingredients` WHERE `recipe_id` = ?',
        { recipeId }
    )

    recipe.ingredients = ingredients or {}
    return recipe
end

-- ============================================
-- CRAFTING EXECUTION
-- ============================================

---@param businessId string
---@param recipeId number
---@param source number
---@return table
function RealRPG.CraftItem(businessId, recipeId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check if player is employee of this business
    local employee = MySQL.single.await([[
        SELECT e.*, r.`grade` FROM `realrpg_employees` e
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`business_id` = ? AND e.`identifier` = ?
    ]], { businessId, identifier })

    if not employee and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'You are not employed at this business' }
    end

    -- Get recipe
    local recipe = RealRPG.GetRecipeWithIngredients(recipeId)
    if not recipe then
        return { success = false, message = 'Recipe not found' }
    end

    if recipe.is_active == 0 then
        return { success = false, message = 'This recipe is currently disabled' }
    end

    -- Check rank requirement
    if employee and employee.grade < recipe.required_rank then
        return { success = false, message = 'Your rank is too low for this recipe' }
    end

    -- Check if player has all ingredients
    local missingItems = {}
    for _, ingredient in ipairs(recipe.ingredients) do
        local playerCount = exports['ox_inventory']:GetItemCount(source, ingredient.item_name)
        if playerCount < ingredient.count then
            table.insert(missingItems, {
                item = ingredient.item_name,
                need = ingredient.count,
                have = playerCount
            })
        end
    end

    if #missingItems > 0 then
        local missing = {}
        for _, m in ipairs(missingItems) do
            table.insert(missing, ('%s (need %d, have %d)'):format(m.item, m.need, m.have))
        end
        return { success = false, message = 'Missing ingredients: ' .. table.concat(missing, ', ') }
    end

    -- Check if player can carry result
    local canCarry = exports['ox_inventory']:CanCarryItem(source, recipe.result_item, recipe.result_count)
    if not canCarry then
        return { success = false, message = 'Your inventory is full' }
    end

    -- Remove ingredients
    for _, ingredient in ipairs(recipe.ingredients) do
        exports['ox_inventory']:RemoveItem(source, ingredient.item_name, ingredient.count)
    end

    -- Give result item
    exports['ox_inventory']:AddItem(source, recipe.result_item, recipe.result_count)

    -- Log the craft
    RealRPG.AddLog(businessId, 'item_crafted', ('%s crafted "%s" x%d'):format(playerName, recipe.name, recipe.result_count), playerName)

    return {
        success = true,
        message = ('Crafted %s x%d!'):format(recipe.result_item, recipe.result_count),
        craft_time = recipe.craft_time
    }
end

-- ============================================
-- CRAFTING STATION MANAGEMENT
-- ============================================

---@param businessId string
---@param data table { label, coords, categories, job_locked }
---@param source number
---@return table
function RealRPG.CreateCraftingStation(businessId, data, source)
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
        INSERT INTO `realrpg_crafting_stations` (`business_id`, `label`, `coords`, `categories`, `job_locked`)
        VALUES (?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Crafting Station',
        json.encode(data.coords),
        json.encode(data.categories or {}),
        data.job_locked and 1 or 0
    })

    RealRPG.AddLog(businessId, 'station_created', ('%s placed a crafting station'):format(playerName), playerName)

    return { success = true, message = 'Crafting station placed', station_id = stationId }
end

---@param businessId string
---@param stationId number
---@param source number
---@return table
function RealRPG.DeleteCraftingStation(businessId, stationId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_crafting_stations` WHERE `id` = ? AND `business_id` = ?',
        { stationId, businessId }
    )

    RealRPG.AddLog(businessId, 'station_deleted', ('%s removed a crafting station'):format(playerName), playerName)

    return { success = true, message = 'Crafting station removed' }
end

---@param businessId string
---@return table
function RealRPG.GetCraftingStations(businessId)
    local stations = MySQL.query.await([[
        SELECT * FROM `realrpg_crafting_stations` WHERE `business_id` = ? AND `is_active` = 1
    ]], { businessId })

    for _, station in ipairs(stations or {}) do
        if station.coords then station.coords = json.decode(station.coords) or {} end
        if station.categories then station.categories = json.decode(station.categories) or {} end
    end

    return stations or {}
end

---@return table
function RealRPG.GetAllCraftingStations()
    local stations = MySQL.query.await([[
        SELECT cs.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_crafting_stations` cs
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = cs.`business_id`
        WHERE cs.`is_active` = 1
    ]], {})

    for _, station in ipairs(stations or {}) do
        if station.coords then station.coords = json.decode(station.coords) or {} end
        if station.categories then station.categories = json.decode(station.categories) or {} end
    end

    return stations or {}
end
