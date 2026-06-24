-- RealRPG Business System - Hiring & Application System
-- Full job application flow with questions and reviews

-- ============================================
-- HIRING SETTINGS
-- ============================================

---@param businessId string
---@return table
function RealRPG.GetHiringSettings(businessId)
    local settings = MySQL.single.await(
        'SELECT * FROM `realrpg_hiring_settings` WHERE `business_id` = ?',
        { businessId }
    )

    if not settings then
        -- Create default settings
        MySQL.insert.await([[
            INSERT INTO `realrpg_hiring_settings` (`business_id`, `is_hiring`)
            VALUES (?, 0)
        ]], { businessId })
        return { business_id = businessId, is_hiring = 0, max_pending_applications = 20, require_questions = 1 }
    end

    return settings
end

---@param businessId string
---@param data table
---@param source number
---@return table
function RealRPG.UpdateHiringSettings(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    -- Ensure row exists
    RealRPG.GetHiringSettings(businessId)

    local updates = {}
    local params = {}

    if data.is_hiring ~= nil then
        table.insert(updates, '`is_hiring` = ?')
        table.insert(params, data.is_hiring and 1 or 0)
    end
    if data.hiring_message ~= nil then
        table.insert(updates, '`hiring_message` = ?')
        table.insert(params, data.hiring_message)
    end
    if data.auto_reject_message ~= nil then
        table.insert(updates, '`auto_reject_message` = ?')
        table.insert(params, data.auto_reject_message)
    end
    if data.auto_accept_message ~= nil then
        table.insert(updates, '`auto_accept_message` = ?')
        table.insert(params, data.auto_accept_message)
    end
    if data.default_rank_id ~= nil then
        table.insert(updates, '`default_rank_id` = ?')
        table.insert(params, data.default_rank_id)
    end
    if data.max_pending_applications ~= nil then
        table.insert(updates, '`max_pending_applications` = ?')
        table.insert(params, data.max_pending_applications)
    end
    if data.require_questions ~= nil then
        table.insert(updates, '`require_questions` = ?')
        table.insert(params, data.require_questions and 1 or 0)
    end

    if #updates == 0 then
        return { success = false, message = 'No changes' }
    end

    table.insert(params, businessId)
    MySQL.update.await(
        ('UPDATE `realrpg_hiring_settings` SET %s WHERE `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    RealRPG.AddLog(businessId, 'hiring_settings_updated', ('%s updated hiring settings'):format(playerName), playerName)
    return { success = true, message = 'Hiring settings updated' }
end


-- ============================================
-- APPLICATION QUESTIONS
-- ============================================

---@param businessId string
---@return table
function RealRPG.GetApplicationQuestions(businessId)
    local questions = MySQL.query.await([[
        SELECT * FROM `realrpg_application_questions`
        WHERE `business_id` = ? AND `is_active` = 1
        ORDER BY `sort_order`, `id`
    ]], { businessId })

    for _, q in ipairs(questions or {}) do
        if q.options then q.options = json.decode(q.options) or {} end
    end

    return questions or {}
end

---@param businessId string
---@param data table { question, type, options, required, sort_order }
---@param source number
---@return table
function RealRPG.AddApplicationQuestion(businessId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    if not data.question or #data.question < 3 then
        return { success = false, message = 'Question text required (min 3 chars)' }
    end

    MySQL.insert.await([[
        INSERT INTO `realrpg_application_questions`
        (`business_id`, `question`, `type`, `options`, `required`, `sort_order`)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        businessId,
        data.question,
        data.type or 'text',
        data.options and json.encode(data.options) or nil,
        data.required ~= false and 1 or 0,
        data.sort_order or 0
    })

    return { success = true, message = 'Question added' }
end

---@param businessId string
---@param questionId number
---@param data table
---@param source number
---@return table
function RealRPG.UpdateApplicationQuestion(businessId, questionId, data, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    local updates = {}
    local params = {}

    if data.question then
        table.insert(updates, '`question` = ?')
        table.insert(params, data.question)
    end
    if data.type then
        table.insert(updates, '`type` = ?')
        table.insert(params, data.type)
    end
    if data.options then
        table.insert(updates, '`options` = ?')
        table.insert(params, json.encode(data.options))
    end
    if data.required ~= nil then
        table.insert(updates, '`required` = ?')
        table.insert(params, data.required and 1 or 0)
    end
    if data.sort_order ~= nil then
        table.insert(updates, '`sort_order` = ?')
        table.insert(params, data.sort_order)
    end
    if data.is_active ~= nil then
        table.insert(updates, '`is_active` = ?')
        table.insert(params, data.is_active and 1 or 0)
    end

    if #updates == 0 then return { success = false, message = 'No changes' } end

    table.insert(params, questionId)
    table.insert(params, businessId)
    MySQL.update.await(
        ('UPDATE `realrpg_application_questions` SET %s WHERE `id` = ? AND `business_id` = ?'):format(table.concat(updates, ', ')),
        params
    )

    return { success = true, message = 'Question updated' }
end

---@param businessId string
---@param questionId number
---@param source number
---@return table
function RealRPG.DeleteApplicationQuestion(businessId, questionId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission' }
    end

    MySQL.update.await(
        'DELETE FROM `realrpg_application_questions` WHERE `id` = ? AND `business_id` = ?',
        { questionId, businessId }
    )

    return { success = true, message = 'Question removed' }
end


-- ============================================
-- JOB APPLICATIONS
-- ============================================

---@param businessId string
---@param answers table { question_id: answer, ... }
---@param source number
---@return table
function RealRPG.SubmitApplication(businessId, answers, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    -- Check if business is hiring
    local settings = RealRPG.GetHiringSettings(businessId)
    if settings.is_hiring == 0 then
        return { success = false, message = 'This business is not currently hiring' }
    end

    -- Check if already has a pending/reviewing application
    local existing = MySQL.scalar.await([[
        SELECT COUNT(*) FROM `realrpg_applications`
        WHERE `business_id` = ? AND `applicant_identifier` = ? AND `status` IN ('pending', 'reviewing')
    ]], { businessId, identifier })

    if existing > 0 then
        return { success = false, message = 'You already have a pending application here' }
    end

    -- Check if already employed
    local employed = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_employees` WHERE `business_id` = ? AND `identifier` = ?',
        { businessId, identifier }
    )

    if employed > 0 then
        return { success = false, message = 'You are already employed here' }
    end

    -- Check max pending applications
    local pendingCount = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `realrpg_applications` WHERE `business_id` = ? AND `status` = \'pending\'',
        { businessId }
    )

    if pendingCount >= settings.max_pending_applications then
        return { success = false, message = 'Application limit reached. Please try again later.' }
    end

    -- Validate required answers
    if settings.require_questions == 1 then
        local questions = RealRPG.GetApplicationQuestions(businessId)
        for _, q in ipairs(questions) do
            if q.required == 1 then
                local answer = answers[tostring(q.id)]
                if not answer or answer == '' then
                    return { success = false, message = ('Question "%s" is required'):format(q.question:sub(1, 30)) }
                end
            end
        end
    end

    -- Submit application
    MySQL.insert.await([[
        INSERT INTO `realrpg_applications`
        (`business_id`, `applicant_identifier`, `applicant_name`, `status`, `answers`)
        VALUES (?, ?, ?, 'pending', ?)
    ]], { businessId, identifier, playerName, json.encode(answers) })

    RealRPG.AddLog(businessId, 'application_received', ('%s submitted a job application'):format(playerName), playerName)

    return { success = true, message = 'Application submitted successfully! You will be notified of the result.' }
end

---@param businessId string
---@param statusFilter? string
---@return table
function RealRPG.GetApplications(businessId, statusFilter)
    local query = 'SELECT * FROM `realrpg_applications` WHERE `business_id` = ?'
    local params = { businessId }

    if statusFilter and statusFilter ~= 'all' then
        query = query .. ' AND `status` = ?'
        table.insert(params, statusFilter)
    end

    query = query .. ' ORDER BY `submitted_at` DESC'

    local apps = MySQL.query.await(query, params)

    for _, app in ipairs(apps or {}) do
        if app.answers then app.answers = json.decode(app.answers) or {} end
    end

    return apps or {}
end

---@param identifier string
---@return table
function RealRPG.GetMyApplications(identifier)
    local apps = MySQL.query.await([[
        SELECT a.*, b.`label` as `business_label`, b.`category` as `business_category`
        FROM `realrpg_applications` a
        INNER JOIN `realrpg_businesses` b ON b.`business_id` = a.`business_id`
        WHERE a.`applicant_identifier` = ?
        ORDER BY a.`submitted_at` DESC
    ]], { identifier })

    for _, app in ipairs(apps or {}) do
        if app.answers then app.answers = json.decode(app.answers) or {} end
    end

    return apps or {}
end

---@param businessId string
---@param applicationId number
---@param decision string 'accepted' or 'rejected'
---@param notes? string
---@param rankId? number
---@param source number
---@return table
function RealRPG.ReviewApplication(businessId, applicationId, decision, notes, rankId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)
    local playerName = RealRPG.Bridge.GetPlayerName(source)

    local hasAccess = RealRPG.HasBusinessAccess(businessId, identifier, 'manage_employees')
    if not hasAccess and not RealRPG.IsAdmin(source) then
        return { success = false, message = 'No permission to review applications' }
    end

    local application = MySQL.single.await(
        'SELECT * FROM `realrpg_applications` WHERE `id` = ? AND `business_id` = ?',
        { applicationId, businessId }
    )

    if not application then
        return { success = false, message = 'Application not found' }
    end

    if application.status ~= 'pending' and application.status ~= 'reviewing' then
        return { success = false, message = 'Application already processed' }
    end

    -- Update application status
    MySQL.update.await([[
        UPDATE `realrpg_applications`
        SET `status` = ?, `reviewer_identifier` = ?, `reviewer_name` = ?,
            `review_notes` = ?, `rank_id` = ?, `reviewed_at` = NOW()
        WHERE `id` = ?
    ]], { decision, identifier, playerName, notes or nil, rankId or nil, applicationId })

    -- If accepted, hire the person
    if decision == 'accepted' then
        local settings = RealRPG.GetHiringSettings(businessId)
        local hireRankId = rankId or settings.default_rank_id

        -- Get lowest rank if no rank specified
        if not hireRankId then
            local lowestRank = MySQL.single.await(
                'SELECT `id` FROM `realrpg_ranks` WHERE `business_id` = ? ORDER BY `grade` ASC LIMIT 1',
                { businessId }
            )
            hireRankId = lowestRank and lowestRank.id
        end

        if hireRankId then
            -- Hire them
            local hireResult = RealRPG.HireEmployee(businessId, {
                identifier = application.applicant_identifier,
                name = application.applicant_name,
                rank_id = hireRankId,
            }, source)

            if not hireResult.success then
                return { success = false, message = 'Accepted but could not hire: ' .. hireResult.message }
            end
        end

        -- Send acceptance email
        local acceptMsg = settings.auto_accept_message or ('Congratulations %s! Your application to %s has been accepted. Welcome to the team!'):format(
            application.applicant_name,
            RealRPG.GetBusiness(businessId).label
        )

        RealRPG.SendApplicationEmail(applicationId, 'business', playerName, 'Application Accepted!', acceptMsg)
    else
        -- Send rejection email
        local settings = RealRPG.GetHiringSettings(businessId)
        local rejectMsg = settings.auto_reject_message or ('Thank you for your interest, %s. Unfortunately, your application to %s has not been successful at this time.'):format(
            application.applicant_name,
            RealRPG.GetBusiness(businessId).label
        )

        RealRPG.SendApplicationEmail(applicationId, 'business', playerName, 'Application Update', rejectMsg)
    end

    -- Notify applicant if online
    local applicantSource = RealRPG.Bridge.GetSourceFromIdentifier(application.applicant_identifier)
    if applicantSource then
        local business = RealRPG.GetBusiness(businessId)
        TriggerClientEvent('ox_lib:notify', applicantSource, {
            title = business and business.label or 'Business',
            description = decision == 'accepted'
                and 'Your job application has been accepted!'
                or 'Your job application has been reviewed.',
            type = decision == 'accepted' and 'success' or 'inform'
        })
    end

    RealRPG.AddLog(businessId, 'application_' .. decision,
        ('%s %s application from %s'):format(playerName, decision, application.applicant_name),
        playerName)

    return { success = true, message = ('Application %s'):format(decision) }
end

---@param businessId string
---@param applicationId number
---@param source number
---@return table
function RealRPG.WithdrawApplication(businessId, applicationId, source)
    local identifier = RealRPG.Bridge.GetIdentifier(source)

    local application = MySQL.single.await(
        'SELECT * FROM `realrpg_applications` WHERE `id` = ? AND `applicant_identifier` = ?',
        { applicationId, identifier }
    )

    if not application then
        return { success = false, message = 'Application not found' }
    end

    if application.status ~= 'pending' and application.status ~= 'reviewing' then
        return { success = false, message = 'Cannot withdraw a processed application' }
    end

    MySQL.update.await(
        'UPDATE `realrpg_applications` SET `status` = \'withdrawn\' WHERE `id` = ?',
        { applicationId }
    )

    return { success = true, message = 'Application withdrawn' }
end


-- ============================================
-- APPLICATION EMAILS
-- ============================================

---@param applicationId number
---@param senderType string 'business' or 'applicant'
---@param senderName string
---@param subject string
---@param body string
---@return table
function RealRPG.SendApplicationEmail(applicationId, senderType, senderName, subject, body)
    MySQL.insert.await([[
        INSERT INTO `realrpg_application_emails`
        (`application_id`, `sender_type`, `sender_name`, `subject`, `body`)
        VALUES (?, ?, ?, ?, ?)
    ]], { applicationId, senderType, senderName, subject, body })

    return { success = true, message = 'Email sent' }
end

---@param applicationId number
---@return table
function RealRPG.GetApplicationEmails(applicationId)
    local emails = MySQL.query.await([[
        SELECT * FROM `realrpg_application_emails`
        WHERE `application_id` = ?
        ORDER BY `created_at` ASC
    ]], { applicationId })
    return emails or {}
end

---@param applicationId number
function RealRPG.MarkEmailsRead(applicationId, readerType)
    -- Mark all emails from the other side as read
    local otherType = readerType == 'applicant' and 'business' or 'applicant'
    MySQL.update.await([[
        UPDATE `realrpg_application_emails`
        SET `is_read` = 1
        WHERE `application_id` = ? AND `sender_type` = ?
    ]], { applicationId, otherType })
end

-- ============================================
-- HIRING BUSINESSES LIST (for players to browse)
-- ============================================

---@return table
function RealRPG.GetHiringBusinesses()
    local businesses = MySQL.query.await([[
        SELECT b.`business_id`, b.`label`, b.`category`, b.`description`, b.`logo_url`,
               hs.`hiring_message`, COUNT(e.`id`) as `employee_count`
        FROM `realrpg_businesses` b
        INNER JOIN `realrpg_hiring_settings` hs ON hs.`business_id` = b.`business_id`
        LEFT JOIN `realrpg_employees` e ON e.`business_id` = b.`business_id`
        WHERE hs.`is_hiring` = 1 AND b.`is_open` = 1
        GROUP BY b.`business_id`
        ORDER BY b.`label`
    ]], {})

    return businesses or {}
end
