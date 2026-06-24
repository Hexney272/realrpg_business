-- RealRPG Business System - Client Zone Management
-- Handles business zones, auto clock-out, zone visualization

local activeZones = {}
local playerInsideZones = {} -- Track which zones player is inside

CreateThread(function()
    Wait(3500)
    RealRPG.LoadZones()
end)

function RealRPG.LoadZones()
    RealRPG.UnloadZones()

    local zones = lib.callback.await('realrpg:server:getAllZones', false)
    if not zones then return end

    for _, zone in ipairs(zones) do
        if zone.points and #zone.points >= 3 then
            RealRPG.CreateClientZone(zone)
        end
    end

    RealRPG.Debug(('Loaded %d zones'):format(#zones))
end

function RealRPG.UnloadZones()
    for _, zoneObj in ipairs(activeZones) do
        if zoneObj.remove then
            zoneObj:remove()
        end
    end
    activeZones = {}
    playerInsideZones = {}
end


---@param zone table
function RealRPG.CreateClientZone(zone)
    local points = {}
    for _, pt in ipairs(zone.points) do
        table.insert(points, vec3(pt.x, pt.y, pt.z or 0.0))
    end

    local polyZone = lib.zones.poly({
        points = points,
        thickness = zone.thickness or 4.0,
        debug = Config.Debug,
        onEnter = function()
            playerInsideZones[zone.id] = zone
            RealRPG.OnEnterZone(zone)
        end,
        onExit = function()
            playerInsideZones[zone.id] = nil
            RealRPG.OnExitZone(zone)
        end,
    })

    table.insert(activeZones, polyZone)
end

---@param zone table
function RealRPG.OnEnterZone(zone)
    if zone.type == 'business' then
        lib.notify({
            title = zone.business_label or 'Business',
            description = ('Entering: %s'):format(zone.label),
            type = 'inform',
            duration = 3000,
        })
    end
end

---@param zone table
function RealRPG.OnExitZone(zone)
    if zone.type == 'clock_out' then
        -- Auto clock-out when leaving zone
        TriggerServerEvent('realrpg:server:autoClockOut', zone.business_id)
    elseif zone.type == 'business' then
        lib.notify({
            title = zone.business_label or 'Business',
            description = ('Leaving: %s'):format(zone.label),
            type = 'inform',
            duration = 3000,
        })
    end
end

---@return table
function RealRPG.GetCurrentZones()
    return playerInsideZones
end

---@param businessId string
---@return boolean
function RealRPG.IsInBusinessZone(businessId)
    for _, zone in pairs(playerInsideZones) do
        if zone.business_id == businessId and zone.type == 'business' then
            return true
        end
    end
    return false
end

-- Reload event
RegisterNetEvent('realrpg:client:reloadZones', function()
    RealRPG.LoadZones()
end)
