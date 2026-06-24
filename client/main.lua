-- RealRPG Business System - Client Main
-- Handles tablet command and basic client logic

local isTabletOpen = false

-- Register tablet command
RegisterCommand(Config.TabletCommand, function()
    if isTabletOpen then
        RealRPG.CloseTablet()
    else
        RealRPG.OpenTablet()
    end
end, false)

-- Keybind suggestion
TriggerEvent('chat:addSuggestion', '/' .. Config.TabletCommand, 'Open your business tablet')

function RealRPG.OpenTablet()
    if isTabletOpen then return end
    isTabletOpen = true

    -- Get player data for the UI
    local isAdmin = lib.callback.await('realrpg:server:isAdmin', false)
    local businesses = lib.callback.await('realrpg:server:getMyBusinesses', false)

    -- Send data to NUI
    SendNUIMessage({
        action = 'open',
        data = {
            isAdmin = isAdmin,
            businesses = businesses,
            categories = Config.BusinessCategories,
            playerName = RealRPG.Bridge.GetPlayerName(),
        }
    })

    SetNuiFocus(true, true)
end

function RealRPG.CloseTablet()
    if not isTabletOpen then return end
    isTabletOpen = false

    SendNUIMessage({ action = 'close' })
    SetNuiFocus(false, false)
end
