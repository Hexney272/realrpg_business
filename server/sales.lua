-- RealRPG Business System - Sales & Register System
-- Menu management, pricing, discounts, sale processing, employee cuts

-- ============================================
-- MENU MANAGEMENT
-- ============================================

---@param businessId string
---@param data table { item_name, label, price, category, description, image_url, stock, discount_percent, sort_order }
---@param source number
---@return table
function RealRPG.AddMenuItem(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_sales')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to manage sales' }
    end

    if not data.item_name or not data.label or not data.price then
        return { success = false, message = 'Item name, label, and price are required' }
    end

    if data.price < 0 then
        return { success = false, message = 'Price cannot be negative' }
    end

    -- Check if item already on menu
    local existing = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_menu_items` WHERE `business_id` = ? AND `item_name` = ?',
        { businessId, data.item_name }
    )

    if existing > 0 then
        return { success = false, message = 'This item is already on the menu' }
    end

    local insertId = MySQL.insert.await([[
        INSERT INTO `realrpg_menu_items` 
        (`business_id`, `item_name`, `label`, `price`, `category`, `description`, `image_url`, `stock`, `discount_percent`, `sort_order`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.item_name,
        data.label,
        data.price,
        data.category or 'general',
        data.description or '',
        data.image_url or '',
        data.stock or -1, -- -1 = unlimited
        data.discount_percent or 0,
        data.sort_order or 0
    })

    RealRPG.AddLog(businessId, 'menu_item_added', ('%s added "%s" to menu ($%d)'):format(playerName, data.label, data.price), playerName)

    return { success = true, message = 'Item added to menu', menu_item_id = insertId }
end

---@param businessId string
---@param menuItemId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdateMenuItem(businessId, menuItemId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_sales')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local menuItem = MySQL.single.await(
        'SELECT * FROM `realrpg_menu_items` WHERE `id` = ? AND `business_id` = ?',
        { menuItemId, businessId }
    )

    if not menuItem then
        return { success = false, message = 'Menu item not found' }
    end

    local updates = {}
    local params = {}

    if data.label then
        table.insert(updates, '`label` = ?')
        table.insert(params, data.label)
    end

    if data.price ~= nil then
        table.insert(updates, '`price` = ?')
        table.insert(params, data.price)
    end

    if data.category then
        table.insert(updates, '`category` = ?')
        table.insert(params, data.category)
    end

    if data.description ~= nil then
        table.insert(updates, '`description` = ?')
        table.insert(params, data.description)
    end

    if data.image_url ~= nil then
        table.insert(updates, '`image_url` = ?')
        table.insert(params, data.image_url)
    end

    if data.is_available ~= nil then
        table.insert(updates, '`is_available` = ?')
        table.insert(params, data.is_available and 1 or 0)
    end

    if data.stock ~= nil then
        table.insert(updates, '`stock` = ?')
        table.insert(params, data.stock)
    end

    if data.discount_percent ~= nil then
        table.insert(updates, '`discount_percent` = ?')
        table.insert(params, math.max(0, math.min(100, data.discount_percent)))
    end

    if data.sort_order ~= nil then
        table.insert(updates, '`sort_order` = ?')
        table.insert(params, data.sort_order)
    end

    if #updates == 0 then
        return { success = false, message = 'No changes' }
    end

    table.insert(params, menuItemId)
    table.insert(params, businessId)

    MySQL.update.await(
        ('UPDATE `realrpg_menu_items` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'menu_item_updated', ('%s updated menu item "%s"'):format(playerName, data.label or menuItem.label), playerName)

    return { success = true, message = 'Menu item updated' }
end

---@param businessId string
---@param menuItemId number
---@param source number
---@return table
function RealRPG.RemoveMenuItem(businessId, menuItemId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_sales')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local menuItem = MySQL.single.await(
        'SELECT * FROM `realrpg_menu_items` WHERE `id` = ? AND `business_id` = ?',
        { menuItemId, businessId }
    )

    if not menuItem then
        return { success = false, message = 'Menu item not found' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_menu_items` WHERE `id` = ? AND `business_id` = ?',
        { menuItemId, businessId }
    )

    RealRPG.AddLog(businessId, 'menu_item_removed', ('%s removed "%s" from menu'):format(playerName, menuItem.label), playerName)

    return { success = true, message = 'Item removed from menu' }
end

---@param businessId string
---@return table
function RealRPG.GetMenuItems(businessId)
    local items = MySQL.query.await([[
        SELECT * FROM `realrpg_menu_items` 
        WHERE `business_id` = ? 
        ORDER BY `sort_order` ASC, `category` ASC, `label` ASC
    ]], { businessId })

    return items or {}
end

---@param businessId string
---@return table
function RealRPG.GetAvailableMenuItems(businessId)
    local items = MySQL.query.await([[
        SELECT * FROM `realrpg_menu_items` 
        WHERE `business_id` = ? AND `is_available` = 1 AND (`stock` = -1 OR `stock` > 0)
        ORDER BY `sort_order` ASC, `category` ASC, `label` ASC
    ]], { businessId })

    return items or {}
end

-- ============================================
-- REGISTER MANAGEMENT
-- ============================================

---@param businessId string
---@param data table { label, coords, job_locked }
---@param source number
---@return table
function RealRPG.CreateRegister(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.coords then
        return { success = false, message = 'Coordinates are required' }
    end

    local registerId = MySQL.insert.await([[
        INSERT INTO `realrpg_registers` (`business_id`, `label`, `coords`, `job_locked`)
        VALUES (?, ?, ?, ?)
    ]], {
        businessId,
        data.label or 'Register',
        json.encode(data.coords),
        data.job_locked and 1 or 0
    })

    RealRPG.AddLog(businessId, 'register_placed', ('%s placed a register'):format(playerName), playerName)

    return { success = true, message = 'Register placed', register_id = registerId }
end

---@param businessId string
---@param registerId number
---@param source number
---@return table
function RealRPG.DeleteRegister(businessId, registerId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_features')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_registers` WHERE `id` = ? AND `business_id` = ?',
        { registerId, businessId }
    )

    RealRPG.AddLog(businessId, 'register_removed', ('%s removed a register'):format(playerName), playerName)

    return { success = true, message = 'Register removed' }
end

---@param businessId string
---@return table
function RealRPG.GetRegisters(businessId)
    local registers = MySQL.query.await([[
        SELECT * FROM `realrpg_registers` WHERE `business_id` = ? AND `is_active` = 1
    ]], { businessId })

    for _, reg in ipairs(registers or {}) do
        if reg.coords then reg.coords = json.decode(reg.coords) or {} end
    end

    return registers or {}
end

---@return table
function RealRPG.GetAllRegisters()
    local registers = MySQL.query.await([[
        SELECT r.*, b.`name` as `business_name`, b.`label` as `business_label`
        FROM `realrpg_registers` r
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = r.`business_id`
        WHERE r.`is_active` = 1
    ]], {})

    for _, reg in ipairs(registers or {}) do
        if reg.coords then reg.coords = json.decode(reg.coords) or {} end
    end

    return registers or {}
end

-- ============================================
-- SALE PROCESSING
-- ============================================

---@param businessId string
---@param data table { register_id, items: [{menu_item_id, quantity, price_override}], customer_source, payment_method }
---@param source number (employee source)
---@return table
function RealRPG.ProcessSale(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Verify employee
    local employee = MySQL.single.await([[
        SELECT e.*, r.`grade`, r.`permissions` FROM `realrpg_employees` e
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`business_id` = ? AND e.`identifier` = ?
    ]], { businessId, identifier })

    if not employee and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'Not employed at this business' }
    end

    local permissions = employee and json.decode(employee.permissions) or {}
    if not permissions.manage_sales and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to process sales' }
    end

    if not data.items or #data.items == 0 then
        return { success = false, message = 'No items in order' }
    end

    -- Get business settings
    local business = RealRPG.GetBusiness(businessId)
    if not business then
        return { success = false, message = 'Business not found' }
    end

    local settings = business.settings or {}
    local employeeCutPercent = settings.employee_sale_cut or Config.DefaultEmployeeSaleCut
    local businessCutPercent = settings.business_sale_cut or Config.DefaultBusinessSaleCut

    -- Calculate order totals
    local subtotal = 0
    local totalDiscount = 0
    local saleItems = {}

    for _, orderItem in ipairs(data.items) do
        local menuItem = MySQL.single.await(
            'SELECT * FROM `realrpg_menu_items` WHERE `id` = ? AND `business_id` = ?',
            { orderItem.menu_item_id, businessId }
        )

        if not menuItem then
            return { success = false, message = ('Menu item #%d not found'):format(orderItem.menu_item_id) }
        end

        if menuItem.is_available == 0 then
            return { success = false, message = ('"%s" is not available'):format(menuItem.label) }
        end

        -- Check stock
        if menuItem.stock ~= -1 and menuItem.stock < (orderItem.quantity or 1) then
            return { success = false, message = ('"%s" is out of stock'):format(menuItem.label) }
        end

        local quantity = orderItem.quantity or 1
        local unitPrice = orderItem.price_override or menuItem.price
        local discount = menuItem.discount_percent or 0
        local discountAmount = math.floor(unitPrice * (discount / 100))
        local finalPrice = (unitPrice - discountAmount) * quantity

        subtotal = subtotal + (unitPrice * quantity)
        totalDiscount = totalDiscount + (discountAmount * quantity)

        table.insert(saleItems, {
            item_name = menuItem.item_name,
            label = menuItem.label,
            quantity = quantity,
            unit_price = unitPrice,
            discount = discount,
            total = finalPrice
        })

        -- Reduce stock if not unlimited
        if menuItem.stock ~= -1 then
            MySQL.update.await(
                'UPDATE `realrpg_menu_items` SET `stock` = `stock` - ? WHERE `id` = ?',
                { quantity, menuItem.id }
            )
        end
    end

    local total = subtotal - totalDiscount

    -- Calculate cuts
    local employeeCut = math.floor(total * (employeeCutPercent / 100))
    local businessCut = total - employeeCut

    -- Charge customer if specified
    local customerIdentifier = nil
    local customerName = nil

    if data.customer_source and data.customer_source > 0 then
        local customerXPlayer = RealRPG.Bridge.GetPlayer(data.customer_source)
        if customerXPlayer then
            customerIdentifier = customerXPlayer.identifier
            customerName = customerXPlayer.getName()

            local paymentMethod = data.payment_method or 'cash'
            local charged = false

            if paymentMethod == 'bank' then
                if customerXPlayer.getAccount('bank').money >= total then
                    customerXPlayer.removeAccountMoney('bank', total, 'Business purchase at ' .. business.label)
                    charged = true
                end
            else
                if customerXPlayer.getMoney() >= total then
                    customerXPlayer.removeMoney(total, 'Business purchase at ' .. business.label)
                    charged = true
                end
            end

            if not charged then
                return { success = false, message = 'Customer has insufficient funds' }
            end

            -- Give items to customer
            for _, saleItem in ipairs(saleItems) do
                exports['ox_inventory']:AddItem(data.customer_source, saleItem.item_name, saleItem.quantity)
            end
        end
    end

    -- Give employee their cut
    if employeeCut > 0 and source > 0 then
        RealRPG.Bridge.AddMoney(source, employeeCut, 'cash')
    end

    -- Add business cut to business balance
    if businessCut > 0 then
        MySQL.update.await(
            'UPDATE `realrpg_businesses` SET `balance` = `balance` + ? WHERE `business_id` = ?',
            { businessCut, businessId }
        )
    end

    -- Record sale
    MySQL.insert.await([[
        INSERT INTO `realrpg_sales` 
        (`business_id`, `register_id`, `employee_identifier`, `employee_name`, `customer_identifier`, `customer_name`, `items`, `subtotal`, `discount`, `total`, `employee_cut`, `business_cut`, `payment_method`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.register_id,
        identifier,
        playerName,
        customerIdentifier,
        customerName,
        json.encode(saleItems),
        subtotal,
        totalDiscount,
        total,
        employeeCut,
        businessCut,
        data.payment_method or 'cash'
    })

    -- Record income transaction
    RealRPG.AddTransaction(businessId, 'income', businessCut, ('Sale by %s - %d items ($%d total)'):format(playerName, #saleItems, total), playerName)

    RealRPG.AddLog(businessId, 'sale_processed', ('%s processed a sale: $%d (%d items)'):format(playerName, total, #saleItems), playerName)

    return {
        success = true,
        message = ('Sale complete! Total: $%d'):format(total),
        sale = {
            subtotal = subtotal,
            discount = totalDiscount,
            total = total,
            employee_cut = employeeCut,
            business_cut = businessCut,
            items = saleItems
        }
    }
end

-- ============================================
-- SALES ANALYTICS
-- ============================================

---@param businessId string
---@param limit? number
---@return table
function RealRPG.GetSalesHistory(businessId, limit)
    limit = limit or 50

    local sales = MySQL.query.await([[
        SELECT * FROM `realrpg_sales`
        WHERE `business_id` = ?
        ORDER BY `created_at` DESC
        LIMIT ?
    ]], { businessId, limit })

    for _, sale in ipairs(sales or {}) do
        if sale.items then sale.items = json.decode(sale.items) or {} end
    end

    return sales or {}
end

---@param businessId string
---@return table
function RealRPG.GetSalesAnalytics(businessId)
    -- Today's sales
    local todaySales = MySQL.single.await([[
        SELECT COUNT(*) as `count`, COALESCE(SUM(`total`), 0) as `revenue`
        FROM `realrpg_sales`
        WHERE `business_id` = ? AND DATE(`created_at`) = CURDATE()
    ]], { businessId })

    -- This week's sales
    local weekSales = MySQL.single.await([[
        SELECT COUNT(*) as `count`, COALESCE(SUM(`total`), 0) as `revenue`
        FROM `realrpg_sales`
        WHERE `business_id` = ? AND `created_at` >= DATE_SUB(NOW(), INTERVAL 7 DAY)
    ]], { businessId })

    -- Top selling items
    local topItems = MySQL.query.await([[
        SELECT 
            JSON_UNQUOTE(JSON_EXTRACT(item.value, '$.label')) as `label`,
            JSON_UNQUOTE(JSON_EXTRACT(item.value, '$.item_name')) as `item_name`,
            SUM(CAST(JSON_UNQUOTE(JSON_EXTRACT(item.value, '$.quantity')) AS UNSIGNED)) as `total_qty`,
            SUM(CAST(JSON_UNQUOTE(JSON_EXTRACT(item.value, '$.total')) AS UNSIGNED)) as `total_revenue`
        FROM `realrpg_sales` s
        CROSS JOIN JSON_TABLE(s.`items`, '$[*]' COLUMNS (value JSON PATH '$')) AS item
        WHERE s.`business_id` = ?
        GROUP BY `item_name`, `label`
        ORDER BY `total_qty` DESC
        LIMIT 10
    ]], { businessId })

    -- Top employees by sales
    local topEmployees = MySQL.query.await([[
        SELECT `employee_name`, COUNT(*) as `sale_count`, SUM(`total`) as `total_revenue`
        FROM `realrpg_sales`
        WHERE `business_id` = ?
        GROUP BY `employee_identifier`, `employee_name`
        ORDER BY `total_revenue` DESC
        LIMIT 10
    ]], { businessId })

    return {
        today = todaySales or { count = 0, revenue = 0 },
        week = weekSales or { count = 0, revenue = 0 },
        top_items = topItems or {},
        top_employees = topEmployees or {},
    }
end
