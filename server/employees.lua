-- RealRPG Business System - Employee Management

---@param businessId string
---@param data table { identifier, name, rank_id }
---@param source number
---@return table
function RealRPG.HireEmployee(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check permissions
    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to hire employees' }
    end

    -- Check max employees
    local currentCount = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_employees` WHERE `business_id` = ?',
        { businessId }
    )

    if currentCount >= Config.MaxEmployeesPerBusiness then
        return { success = false, message = 'Maximum employee limit reached' }
    end

    -- Check if already employed
    local existing = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ?',
        { businessId, data.identifier }
    )

    if existing > 0 then
        return { success = false, message = 'This person is already employed here' }
    end

    -- Verify rank exists
    local rank = MySQL.single.await(
        'SELECT * FROM `realrpg_ranks` WHERE `id` = ? AND `business_id` = ?',
        { data.rank_id, businessId }
    )

    if not rank then
        return { success = false, message = 'Invalid rank' }
    end

    -- Insert employee
    MySQL.insert.await([[
        INSERT INTO `realrpg_employees` (`business_id`, `identifier`, `name`, `rank_id`)
        VALUES (?, ?, ?, ?)
    ]], { businessId, data.identifier, data.name, data.rank_id })

    -- Set the player's job if they're online
    local targetSource = RealRPG.Bridge.GetSourceFromIdentifier(data.identifier)
    if targetSource then
        local business = RealRPG.GetBusiness(businessId)
        if business then
            RealRPG.Bridge.SetJob(targetSource, business.name, rank.grade)
        end

        TriggerClientEvent('ox_lib:notify', targetSource, {
            title = 'RealRPG Business',
            description = ('You have been hired at %s as %s'):format(
                RealRPG.GetBusiness(businessId).label,
                rank.name
            ),
            type = 'success'
        })
    end

    RealRPG.AddLog(businessId, 'employee_hired', ('%s hired %s as %s'):format(playerName, data.name, rank.name), playerName)

    return { success = true, message = 'Employee hired successfully' }
end

---@param businessId string
---@param employeeIdentifier string
---@param source number
---@return table
function RealRPG.FireEmployee(businessId, employeeIdentifier, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check permissions
    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to fire employees' }
    end

    -- Get employee info before deletion
    local employee = MySQL.single.await([[
        SELECT e.*, r.`name` as `rank_name` FROM `realrpg_employees` e
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`business_id` = ? AND e.`identifier` = ?
    ]], { businessId, employeeIdentifier })

    if not employee then
        return { success = false, message = 'Employee not found' }
    end

    -- Cannot fire the owner
    local business = RealRPG.GetBusiness(businessId)
    if business and business.owner_identifier == employeeIdentifier then
        return { success = false, message = 'Cannot fire the business owner' }
    end

    -- Delete employee
    MySQL.update.await(
        'DELETE FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ?',
        { businessId, employeeIdentifier }
    )

    -- Set player to unemployed if online
    local targetSource = RealRPG.Bridge.GetSourceFromIdentifier(employeeIdentifier)
    if targetSource then
        RealRPG.Bridge.SetJob(targetSource, 'unemployed', 0)

        TriggerClientEvent('ox_lib:notify', targetSource, {
            title = 'RealRPG Business',
            description = ('You have been fired from %s'):format(business.label),
            type = 'error'
        })
    end

    RealRPG.AddLog(businessId, 'employee_fired', ('%s fired %s'):format(playerName, employee.name), playerName)

    return { success = true, message = 'Employee fired successfully' }
end

---@param businessId string
---@param employeeIdentifier string
---@param newRankId number
---@param source number
---@return table
function RealRPG.PromoteEmployee(businessId, employeeIdentifier, newRankId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    -- Verify rank exists
    local rank = MySQL.single.await(
        'SELECT * FROM `realrpg_ranks` WHERE `id` = ? AND `business_id` = ?',
        { newRankId, businessId }
    )

    if not rank then
        return { success = false, message = 'Invalid rank' }
    end

    -- Update employee rank
    MySQL.update.await(
        'UPDATE `realrpg_employees` SET `rank_id` = ? WHERE `business_id` = ? AND `identifier` = ?',
        { newRankId, businessId, employeeIdentifier }
    )

    -- Update job grade if online
    local targetSource = RealRPG.Bridge.GetSourceFromIdentifier(employeeIdentifier)
    if targetSource then
        local business = RealRPG.GetBusiness(businessId)
        if business then
            RealRPG.Bridge.SetJob(targetSource, business.name, rank.grade)
        end

        TriggerClientEvent('ox_lib:notify', targetSource, {
            title = 'RealRPG Business',
            description = ('Your rank has been changed to %s'):format(rank.name),
            type = 'inform'
        })
    end

    local employee = MySQL.single.await(
        'SELECT `name` FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ?',
        { businessId, employeeIdentifier }
    )

    RealRPG.AddLog(businessId, 'employee_promoted', ('%s changed %s rank to %s'):format(playerName, employee and employee.name or 'Unknown', rank.name), playerName)

    return { success = true, message = 'Employee rank updated' }
end

---@param businessId string
---@return table
function RealRPG.GetEmployees(businessId)
    local employees = MySQL.query.await([[
        SELECT e.*, r.`name` as `rank_name`, r.`grade` as `rank_grade`, r.`permissions` as `rank_permissions`
        FROM `realrpg_employees` e
        INNER JOIN `realrpg_ranks` r ON r.`id` = e.`rank_id`
        WHERE e.`business_id` = ?
        ORDER BY r.`grade` DESC, e.`name` ASC
    ]], { businessId })

    for _, emp in ipairs(employees or {}) do
        if emp.rank_permissions then
            emp.rank_permissions = json.decode(emp.rank_permissions) or {}
        end
    end

    return employees or {}
end

---@param businessId string
---@param employeeIdentifier string
---@param source number
---@return table
function RealRPG.ClockIn(businessId, employeeIdentifier, source)
    -- Check if already clocked in
    local employee = MySQL.single.await(
        'SELECT * FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ?',
        { businessId, employeeIdentifier }
    )

    if not employee then
        return { success = false, message = 'Not employed at this business' }
    end

    if employee.is_clocked_in == 1 then
        return { success = false, message = 'Already clocked in' }
    end

    MySQL.update.await([[
        UPDATE `realrpg_employees` SET `is_clocked_in` = 1, `last_clock_in` = NOW()
        WHERE `business_id` = ? AND `identifier` = ?
    ]], { businessId, employeeIdentifier })

    -- Add worker hours record
    MySQL.insert.await([[
        INSERT INTO `realrpg_worker_hours` (`business_id`, `employee_identifier`, `clock_in`)
        VALUES (?, ?, NOW())
    ]], { businessId, employeeIdentifier })

    RealRPG.AddLog(businessId, 'clock_in', ('%s clocked in'):format(employee.name), employee.name)

    return { success = true, message = 'Clocked in successfully' }
end

---@param businessId string
---@param employeeIdentifier string
---@param source number
---@return table
function RealRPG.ClockOut(businessId, employeeIdentifier, source)
    local employee = MySQL.single.await(
        'SELECT * FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ?',
        { businessId, employeeIdentifier }
    )

    if not employee then
        return { success = false, message = 'Not employed at this business' }
    end

    if employee.is_clocked_in == 0 then
        return { success = false, message = 'Not clocked in' }
    end

    -- Calculate hours worked
    local hoursWorked = MySQL.scalar.await([[
        SELECT TIMESTAMPDIFF(MINUTE, `clock_in`, NOW()) / 60.0
        FROM `realrpg_worker_hours`
        WHERE `business_id` = ? AND `employee_identifier` = ? AND `clock_out` IS NULL
        ORDER BY `clock_in` DESC LIMIT 1
    ]], { businessId, employeeIdentifier })

    hoursWorked = tonumber(hoursWorked) or 0

    -- Update employee
    MySQL.update.await([[
        UPDATE `realrpg_employees`
        SET `is_clocked_in` = 0, `total_hours` = `total_hours` + ?
        WHERE `business_id` = ? AND `identifier` = ?
    ]], { hoursWorked, businessId, employeeIdentifier })

    -- Close worker hours record
    MySQL.update.await([[
        UPDATE `realrpg_worker_hours`
        SET `clock_out` = NOW(), `hours` = ?
        WHERE `business_id` = ? AND `employee_identifier` = ? AND `clock_out` IS NULL
    ]], { hoursWorked, businessId, employeeIdentifier })

    RealRPG.AddLog(businessId, 'clock_out', ('%s clocked out (%.2f hours)'):format(employee.name, hoursWorked), employee.name)

    return { success = true, message = ('Clocked out. Worked %.2f hours.'):format(hoursWorked) }
end
