-- RealRPG Business System - Client Tablet Logic
-- Handles admin business creator on client side

-- Event for admin to open business creator
RegisterNetEvent('realrpg:client:openCreator', function()
    RealRPG.OpenTablet()
    -- Small delay to let NUI open, then navigate to creator
    Wait(200)
    SendNUIMessage({
        action = 'navigate',
        page = 'creator'
    })
end)
