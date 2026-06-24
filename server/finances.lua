-- RealRPG Business System - Finance Management

---@param businessId string
---@param amount number
---@param source number
---@return table
function RealRPG.DepositMoney(businessId, amount, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_finances')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if amount <= 0 then
        return { success = false, message = 'Invalid amount' }
    end

    -- Remove money from player
    local removed = RealRPG.Bridge.RemoveMoney(source, amount)
    if not removed then
        return { success = false, message = 'Insufficient funds' }
    end

    -- Add to business balance
    MySQL.update.await(
        'UPDATE `realrpg_businesses` SET `balance` = `balance` + ? WHERE `business_id` = ?',
        { amount, businessId }
    )

    -- Record transaction
    RealRPG.AddTransaction(businessId, 'deposit', amount, ('Deposit by %s'):format(playerName), playerName)

    return { success = true, message = ('Deposited %s'):format(RealRPG.FormatMoney(amount)) }
end

---@param businessId string
---@param amount number
---@param source number
---@return table
function RealRPG.WithdrawMoney(businessId, amount, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_finances')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if amount <= 0 then
        return { success = false, message = 'Invalid amount' }
    end

    -- Check business balance
    local business = RealRPG.GetBusiness(businessId)
    if not business or business.balance < amount then
        return { success = false, message = 'Insufficient business funds' }
    end

    -- Remove from business balance
    MySQL.update.await(
        'UPDATE `realrpg_businesses` SET `balance` = `balance` - ? WHERE `business_id` = ?',
        { amount, businessId }
    )

    -- Add to player
    RealRPG.Bridge.AddMoney(source, amount, 'bank')

    -- Record transaction
    RealRPG.AddTransaction(businessId, 'withdrawal', amount, ('Withdrawal by %s'):format(playerName), playerName)

    return { success = true, message = ('Withdrew %s'):format(RealRPG.FormatMoney(amount)) }
end

---@param businessId string
---@param source number
---@return table
function RealRPG.RunPayroll(businessId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_finances')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local business = RealRPG.GetBusiness(businessId)
    if not business then
        return { success = false, message = 'Business not found' }
    end

    local employees = MySQL.query.await([[
        SELECT e.*, r.`salary`, r.`name` as `rank_name`
        FROM `realrpg_employees` e
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`business_id` = ? AND r.`grade` < 4
    ]], { businessId })

    if not employees or #employees == 0 then
        return { success = false, message = 'No employees to pay' }
    end

    local totalPayroll = 0
    local paidCount = 0

    for _, emp in ipairs(employees) do
        local salary = emp.salary_override or emp.salary or Config.DefaultSalary
        if salary > 0 then
            totalPayroll = totalPayroll + salary
        end
    end

    -- Check if business can afford payroll
    if business.balance < totalPayroll then
        return { success = false, message = ('Insufficient funds. Need %s, have %s'):format(
            RealRPG.FormatMoney(totalPayroll),
            RealRPG.FormatMoney(business.balance)
        )}
    end

    -- Pay each employee
    for _, emp in ipairs(employees) do
        local salary = emp.salary_override or emp.salary or Config.DefaultSalary
        if salary > 0 then
            -- Try to pay if online
            local targetSource = RealRPG.Bridge.GetSourceFromIdentifier(emp.identifier)
            if targetSource then
                RealRPG.Bridge.AddMoney(targetSource, salary, 'bank')

                TriggerClientEvent('ox_lib:notify', targetSource, {
                    title = business.label,
                    description = ('You received your paycheck: %s'):format(RealRPG.FormatMoney(salary)),
                    type = 'success'
                })
            end

            -- Record payroll
            MySQL.insert.await([[
                INSERT INTO `realrpg_payroll` (`business_id`, `employee_identifier`, `employee_name`, `amount`, `hours_worked`)
                VALUES (?, ?, ?, ?, ?)
            ]], { businessId, emp.identifier, emp.name, salary, emp.total_hours or 0 })

            paidCount = paidCount + 1
        end
    end

    -- Deduct from business
    MySQL.update.await(
        'UPDATE `realrpg_businesses` SET `balance` = `balance` - ? WHERE `business_id` = ?',
        { totalPayroll, businessId }
    )

    -- Record transaction
    RealRPG.AddTransaction(businessId, 'payroll', totalPayroll, ('Payroll: %d employees, total %s'):format(paidCount, RealRPG.FormatMoney(totalPayroll)), playerName)

    RealRPG.AddLog(businessId, 'payroll_run', ('%s ran payroll: %d employees paid %s'):format(playerName, paidCount, RealRPG.FormatMoney(totalPayroll)), playerName)

    return {
        success = true,
        message = ('Payroll complete. Paid %d employees (%s total)'):format(paidCount, RealRPG.FormatMoney(totalPayroll))
    }
end

---@param businessId string
---@param type string
---@param amount number
---@param description string
---@param performedBy string
function RealRPG.AddTransaction(businessId, type, amount, description, performedBy)
    MySQL.insert.await([[
        INSERT INTO `realrpg_transactions` (`business_id`, `type`, `amount`, `description`, `performed_by`)
        VALUES (?, ?, ?, ?, ?)
    ]], { businessId, type, amount, description, performedBy })
end

---@param businessId string
---@param limit? number
---@return table
function RealRPG.GetTransactions(businessId, limit)
    limit = limit or 50

    local transactions = MySQL.query.await([[
        SELECT * FROM `realrpg_transactions`
        WHERE `business_id` = ?
        ORDER BY `created_at` DESC
        LIMIT ?
    ]], { businessId, limit })

    return transactions or {}
end

---@param businessId string
---@return table
function RealRPG.GetFinanceSummary(businessId)
    local business = RealRPG.GetBusiness(businessId)
    if not business then return {} end

    -- Get total income
    local totalIncome = MySQL.scalar.await([[
        SELECT COALESCE(SUM(`amount`), 0) FROM `realrpg_transactions`
        WHERE `business_id` = ? AND `type` IN ('income', 'deposit')
    ]], { businessId })

    -- Get total expenses
    local totalExpenses = MySQL.scalar.await([[
        SELECT COALESCE(SUM(`amount`), 0) FROM `realrpg_transactions`
        WHERE `business_id` = ? AND `type` IN ('expense', 'payroll', 'withdrawal', 'tax')
    ]], { businessId })

    -- Get today's income
    local todayIncome = MySQL.scalar.await([[
        SELECT COALESCE(SUM(`amount`), 0) FROM `realrpg_transactions`
        WHERE `business_id` = ? AND `type` = 'income' AND DATE(`created_at`) = CURDATE()
    ]], { businessId })

    -- Get this week's income
    local weekIncome = MySQL.scalar.await([[
        SELECT COALESCE(SUM(`amount`), 0) FROM `realrpg_transactions`
        WHERE `business_id` = ? AND `type` = 'income' AND `created_at` >= DATE_SUB(NOW(), INTERVAL 7 DAY)
    ]], { businessId })

    return {
        balance = business.balance,
        total_income = tonumber(totalIncome) or 0,
        total_expenses = tonumber(totalExpenses) or 0,
        today_income = tonumber(todayIncome) or 0,
        week_income = tonumber(weekIncome) or 0,
    }
end
