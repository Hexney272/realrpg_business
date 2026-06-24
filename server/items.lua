-- RealRPG Business System - Item Management
-- Custom item creation, editing, deletion for businesses

---@param businessId string
---@param data table { item_name, label, type, description, image_url, weight, stackable, max_stack, effects, animation, metadata }
---@param source number
---@return table
function RealRPG.CreateItem(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_items')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to manage items' }
    end

    -- Validate required fields
    if not data.item_name or not data.label then
        return { success = false, message = 'Item name and label are required' }
    end

    -- Sanitize item_name
    data.item_name = data.item_name:lower():gsub('%s+', '_'):gsub('[^a-z0-9_]', '')

    if #data.item_name < 2 then
        return { success = false, message = 'Item name must be at least 2 characters' }
    end

    -- Check if item already exists
    local existing = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_items` WHERE `item_name` = ?',
        { data.item_name }
    )

    if existing > 0 then
        return { success = false, message = 'An item with this name already exists' }
    end

    -- Prepare effects JSON
    local effects = data.effects or {}
    local animation = data.animation or {}
    local metadata = data.metadata or {}

    local insertId = MySQL.insert.await([[
        INSERT INTO `realrpg_items` 
        (`business_id`, `item_name`, `label`, `type`, `description`, `image_url`, `weight`, `stackable`, `max_stack`, `effects`, `animation`, `metadata`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.item_name,
        data.label,
        data.type or 'item',
        data.description or '',
        data.image_url or '',
        data.weight or 100,
        data.stackable and 1 or 0,
        data.max_stack or 50,
        json.encode(effects),
        json.encode(animation),
        json.encode(metadata)
    })

    if not insertId then
        return { success = false, message = 'Failed to create item' }
    end

    RealRPG.AddLog(businessId, 'item_created', ('%s created item "%s" (%s)'):format(playerName, data.label, data.item_name), playerName)

    return { success = true, message = 'Item created successfully', item_id = insertId }
end

---@param businessId string
---@param itemId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdateItem(businessId, itemId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_items')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local item = MySQL.single.await(
        'SELECT * FROM `realrpg_items` WHERE `id` = ? AND `business_id` = ?',
        { itemId, businessId }
    )

    if not item then
        return { success = false, message = 'Item not found' }
    end

    local updates = {}
    local params = {}

    if data.label then
        table.insert(updates, '`label` = ?')
        table.insert(params, data.label)
    end

    if data.type then
        table.insert(updates, '`type` = ?')
        table.insert(params, data.type)
    end

    if data.description ~= nil then
        table.insert(updates, '`description` = ?')
        table.insert(params, data.description)
    end

    if data.image_url ~= nil then
        table.insert(updates, '`image_url` = ?')
        table.insert(params, data.image_url)
    end

    if data.weight then
        table.insert(updates, '`weight` = ?')
        table.insert(params, data.weight)
    end

    if data.stackable ~= nil then
        table.insert(updates, '`stackable` = ?')
        table.insert(params, data.stackable and 1 or 0)
    end

    if data.max_stack then
        table.insert(updates, '`max_stack` = ?')
        table.insert(params, data.max_stack)
    end

    if data.effects then
        table.insert(updates, '`effects` = ?')
        table.insert(params, json.encode(data.effects))
    end

    if data.animation then
        table.insert(updates, '`animation` = ?')
        table.insert(params, json.encode(data.animation))
    end

    if data.metadata then
        table.insert(updates, '`metadata` = ?')
        table.insert(params, json.encode(data.metadata))
    end

    if #updates == 0 then
        return { success = false, message = 'No changes provided' }
    end

    table.insert(params, itemId)
    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_items` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'item_updated', ('%s updated item "%s"'):format(playerName, data.label or item.label), playerName)

    return { success = true, message = 'Item updated successfully' }
end

---@param businessId string
---@param itemId number
---@param source number
---@return table
function RealRPG.DeleteItem(businessId, itemId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_items')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local item = MySQL.single.await(
        'SELECT * FROM `realrpg_items` WHERE `id` = ? AND `business_id` = ?',
        { itemId, businessId }
    )

    if not item then
        return { success = false, message = 'Item not found' }
    end

    -- Check if item is used in any recipes
    local usedInRecipes = MySQL.scalar.await([[
        SELECT COUNT(*) FROM `realrpg_recipe_ingredients` ri
        INNER JOIN `realrpg_recipes` r ON r.`id` = ri.`recipe_id`
        WHERE ri.`item_name` = ? AND r.`business_id` = ?
    ]], { item.item_name, businessId })

    -- Check if item is a recipe result
    local isRecipeResult = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_recipes` WHERE `result_item` = ? AND `business_id` = ?',
        { item.item_name, businessId }
    )

    if (usedInRecipes or 0) > 0 or (isRecipeResult or 0) > 0 then
        return { success = false, message = 'Cannot delete: item is used in recipes. Remove it from recipes first.' }
    end

    -- Check if item is on menu
    local onMenu = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_menu_items` WHERE `item_name` = ? AND `business_id` = ?',
        { item.item_name, businessId }
    )

    if (onMenu or 0) > 0 then
        return { success = false, message = 'Cannot delete: item is on the sales menu. Remove it first.' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_items` WHERE `id` = ? AND `business_id` = ?',
        { itemId, businessId }
    )

    RealRPG.AddLog(businessId, 'item_deleted', ('%s deleted item "%s" (%s)'):format(playerName, item.label, item.item_name), playerName)

    return { success = true, message = 'Item deleted successfully' }
end

---@param businessId string
---@return table
function RealRPG.GetItems(businessId)
    local items = MySQL.query.await([[
        SELECT * FROM `realrpg_items` WHERE `business_id` = ? ORDER BY `type`, `label`
    ]], { businessId })

    for _, item in ipairs(items or {}) do
        if item.effects then item.effects = json.decode(item.effects) or {} end
        if item.animation then item.animation = json.decode(item.animation) or {} end
        if item.metadata then item.metadata = json.decode(item.metadata) or {} end
    end

    return items or {}
end

---@param businessId string
---@param itemId number
---@return table|nil
function RealRPG.GetItem(businessId, itemId)
    local item = MySQL.single.await(
        'SELECT * FROM `realrpg_items` WHERE `id` = ? AND `business_id` = ?',
        { itemId, businessId }
    )

    if item then
        if item.effects then item.effects = json.decode(item.effects) or {} end
        if item.animation then item.animation = json.decode(item.animation) or {} end
        if item.metadata then item.metadata = json.decode(item.metadata) or {} end
    end

    return item
end

-- ============================================
-- MYSTERY BOX SYSTEM
-- ============================================

---@param itemId number
---@param rewards table { { reward_item, reward_count, chance }, ... }
---@param source number
---@return table
function RealRPG.SetMysteryBoxRewards(businessId, itemId, rewards, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_items')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local item = MySQL.single.await(
        'SELECT * FROM `realrpg_items` WHERE `id` = ? AND `type` = ?',
        { itemId, 'mystery_box' }
    )

    if not item then
        return { success = false, message = 'Mystery box item not found' }
    end

    -- Validate total chance
    local totalChance = 0
    for _, reward in ipairs(rewards) do
        totalChance = totalChance + (reward.chance or 0)
    end

    if totalChance > 100 then
        return { success = false, message = 'Total reward chance cannot exceed 100%' }
    end

    -- Clear existing rewards
    MySQL.update.await('DELETE FROM `realrpg_mystery_box_items` WHERE `item_id` = ?', { itemId })

    -- Insert new rewards
    for _, reward in ipairs(rewards) do
        MySQL.insert.await([[
            INSERT INTO `realrpg_mystery_box_items` (`item_id`, `reward_item`, `reward_count`, `chance`)
            VALUES (?, ?, ?, ?)
        ]], { itemId, reward.reward_item, reward.reward_count or 1, reward.chance or 10 })
    end

    return { success = true, message = 'Mystery box rewards updated' }
end

---@param itemId number
---@return table
function RealRPG.GetMysteryBoxRewards(itemId)
    local rewards = MySQL.query.await(
        'SELECT * FROM `realrpg_mystery_box_items` WHERE `item_id` = ?',
        { itemId }
    )
    return rewards or {}
end

---@param itemId number
---@param source number
---@return table
function RealRPG.OpenMysteryBox(itemId, source)
    local rewards = RealRPG.GetMysteryBoxRewards(itemId)
    if #rewards == 0 then
        return { success = false, message = 'This mystery box has no rewards configured' }
    end

    -- Roll for reward
    local roll = math.random() * 100
    local cumulative = 0
    local wonReward = nil

    for _, reward in ipairs(rewards) do
        cumulative = cumulative + reward.chance
        if roll <= cumulative then
            wonReward = reward
            break
        end
    end

    if not wonReward then
        return { success = false, message = 'Better luck next time! No reward.' }
    end

    -- Give item to player via ox_inventory
    exports['ox_inventory']:AddItem(source, wonReward.reward_item, wonReward.reward_count)

    return {
        success = true,
        message = ('You won: %s x%d!'):format(wonReward.reward_item, wonReward.reward_count),
        reward = wonReward
    }
end
