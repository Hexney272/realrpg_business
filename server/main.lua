-- RealRPG Business System - Server Main
-- Handles initialization and core server logic

local isReady = false

-- Initialize the resource
CreateThread(function()
    -- Wait a moment for database connection
    Wait(1000)

    -- Ensure database tables exist
    MySQL.query.await([[
        SELECT 1 FROM `realrpg_businesses` LIMIT 1
    ]], {}, function() end)

    isReady = true
    RealRPG.Debug('Server initialized successfully')
end)

---@return boolean
function RealRPG.IsReady()
    return isReady
end

-- Admin command to open business creator
RegisterCommand('createbusiness', function(source)
    if source == 0 then
        print('[RealRPG] This command cannot be used from console')
        return
    end

    if not RealRPG.IsAdmin(source) then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'RealRPG',
            description = 'You do not have permission to use this command.',
            type = 'error'
        })
        return
    end

    TriggerClientEvent('realrpg:client:openCreator', source)
end, false)
