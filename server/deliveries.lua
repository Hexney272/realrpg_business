-- RealRPG Business System - NPC Delivery Missions
-- Route-based delivery jobs for business employees

-- ============================================
-- DELIVERY ROUTE MANAGEMENT
-- ============================================

---@param businessId string
---@param data table
---@param source number
---@return table
function RealRPG.CreateDeliveryRoute(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_orders')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.label then
        return { success = false, message = 'Route name required' }
    end

    local routeId = MySQL.insert.await([[
        INSERT INTO `realrpg_delivery_routes`
        (`business_id`, `label`, `description`, `reward_min`, `reward_max`,
         `xp_reward`, `required_rank`, `vehicle_model`, `cooldown_minutes`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.label,
        data.description or '',
        data.reward_min or 100,
        data.reward_max or 500,
        data.xp_reward or 10,
        data.required_rank or 1,
        data.vehicle_model or nil,
        data.cooldown_minutes or 5
    })

    if not routeId then
        return { success = false, message = 'Database error' }
    end

    -- Insert waypoints if provided
    if data.waypoints and #data.waypoints > 0 then
        for i, wp in ipairs(data.waypoints) do
            MySQL.insert.await([[
                INSERT INTO `realrpg_delivery_waypoints`
                (`route_id`, `order_index`, `label`, `coords`,
                 `drop_animation`, `wait_time`)
                VALUES (?, ?, ?, ?, ?, ?)
            ]], {
                routeId, i,
                wp.label or ('Stop %d'):format(i),
                json.encode(wp.coords),
                wp.drop_animation or 'WORLD_HUMAN_STAND_MOBILE',
                wp.wait_time or 3
            })
        end
    end

    RealRPG.AddLog(businessId, 'route_created',
        ('%s created delivery route "%s"'):format(playerName, data.label),
        playerName)

    return { success = true, message = 'Delivery route created', route_id = routeId }
end


---@param businessId string
---@param routeId number
---@param source number
---@return table
function RealRPG.DeleteDeliveryRoute(businessId, routeId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_orders')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local route = MySQL.single.await(
        'SELECT * FROM `realrpg_delivery_routes` WHERE `id` = ? AND `business_id` = ?',
        { routeId, businessId }
    )

    if not route then
        return { success = false, message = 'Route not found' }
    end

    MySQL.update.await('DELETE FROM `realrpg_delivery_routes` WHERE `id` = ?', { routeId })
    RealRPG.AddLog(businessId, 'route_deleted', ('%s deleted route "%s"'):format(playerName, route.label), playerName)

    return { success = true, message = 'Route deleted' }
end

---@param businessId string
---@return table
function RealRPG.GetDeliveryRoutes(businessId)
    local routes = MySQL.query.await([[
        SELECT * FROM `realrpg_delivery_routes`
        WHERE `business_id` = ? AND `is_active` = 1
        ORDER BY `label`
    ]], { businessId })

    for _, route in ipairs(routes or {}) do
        local waypoints = MySQL.query.await([[
            SELECT * FROM `realrpg_delivery_waypoints`
            WHERE `route_id` = ?
            ORDER BY `order_index`
        ]], { route.id })

        for _, wp in ipairs(waypoints or {}) do
            if wp.coords then wp.coords = json.decode(wp.coords) or {} end
        end

        route.waypoints = waypoints or {}
    end

    return routes or {}
end


---@param businessId string
---@param routeId number
---@param source number
---@return table
function RealRPG.StartDelivery(businessId, routeId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check if employee
    local employee = MySQL.single.await([[
        SELECT e.*, r.`grade` FROM `realrpg_employees` e
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`business_id` = ? AND e.`identifier` = ?
    ]], { businessId, identifier })

    if not employee and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'Not employed at this business' }
    end

    -- Get route
    local route = MySQL.single.await(
        'SELECT * FROM `realrpg_delivery_routes` WHERE `id` = ? AND `business_id` = ? AND `is_active` = 1',
        { routeId, businessId }
    )

    if not route then
        return { success = false, message = 'Route not found or inactive' }
    end

    -- Check rank requirement
    if employee and employee.grade < route.required_rank then
        return { success = false, message = ('Requires rank %d+'):format(route.required_rank) }
    end

    -- Check cooldown
    local lastDelivery = MySQL.single.await([[
        SELECT `completed_at` FROM `realrpg_delivery_history`
        WHERE `business_id` = ? AND `route_id` = ? AND `employee_identifier` = ?
        ORDER BY `completed_at` DESC LIMIT 1
    ]], { businessId, routeId, identifier })

    if lastDelivery then
        local cooldownEnd = lastDelivery.completed_at -- simplified check
        -- In production, check TIMESTAMPDIFF
    end

    -- Get waypoints
    local waypoints = MySQL.query.await([[
        SELECT * FROM `realrpg_delivery_waypoints`
        WHERE `route_id` = ? ORDER BY `order_index`
    ]], { routeId })

    if not waypoints or #waypoints == 0 then
        return { success = false, message = 'Route has no waypoints' }
    end

    for _, wp in ipairs(waypoints) do
        if wp.coords then wp.coords = json.decode(wp.coords) or {} end
    end

    -- Calculate reward
    local reward = math.random(route.reward_min, route.reward_max)

    return {
        success = true,
        message = 'Delivery started!',
        route = {
            id = route.id,
            label = route.label,
            vehicle_model = route.vehicle_model,
            reward = reward,
            xp_reward = route.xp_reward,
            waypoints = waypoints
        }
    }
end

---@param businessId string
---@param routeId number
---@param completedStops number
---@param totalStops number
---@param reward number
---@param source number
---@return table
function RealRPG.CompleteDelivery(businessId, routeId, completedStops, totalStops, reward, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Only pay if at least 1 stop completed
    if completedStops <= 0 then
        return { success = false, message = 'No deliveries completed' }
    end

    -- Scale reward based on completion
    local scaledReward = math.floor(reward * (completedStops / totalStops))

    -- Pay employee
    RealRPG.Bridge.AddMoney(source, scaledReward, 'cash')

    -- Record in history
    MySQL.insert.await([[
        INSERT INTO `realrpg_delivery_history`
        (`business_id`, `route_id`, `employee_identifier`, `employee_name`, `reward`, `completed_stops`, `total_stops`)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], { businessId, routeId, identifier, playerName, scaledReward, completedStops, totalStops })

    RealRPG.AddLog(businessId, 'delivery_completed',
        ('%s completed delivery (%d/%d stops, earned $%d)'):format(playerName, completedStops, totalStops, scaledReward),
        playerName)

    return {
        success = true,
        message = ('Delivery complete! Earned $%d (%d/%d stops)'):format(scaledReward, completedStops, totalStops),
        reward = scaledReward
    }
end

---@param businessId string
---@return table
function RealRPG.GetDeliveryHistory(businessId, limit)
    limit = limit or 50
    local history = MySQL.query.await([[
        SELECT dh.*, dr.`label` as `route_label`
        FROM `realrpg_delivery_history` dh
        INNER JOIN `realrpg_delivery_routes` dr ON dr.`id` = dh.`route_id`
        WHERE dh.`business_id` = ?
        ORDER BY dh.`completed_at` DESC
        LIMIT ?
    ]], { businessId, limit })
    return history or {}
end
