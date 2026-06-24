RealRPG.Bridge = {}

local ESX = exports['es_extended']:getSharedObject()

---@return table
function RealRPG.Bridge.GetPlayerData()
    return ESX.GetPlayerData()
end

---@return string
function RealRPG.Bridge.GetIdentifier()
    local playerData = ESX.GetPlayerData()
    return playerData.identifier or ''
end

---@return string
function RealRPG.Bridge.GetPlayerName()
    local playerData = ESX.GetPlayerData()
    if playerData and playerData.firstName and playerData.lastName then
        return playerData.firstName .. ' ' .. playerData.lastName
    end
    return GetPlayerName(PlayerId()) or 'Unknown'
end

---@return string
function RealRPG.Bridge.GetPlayerGroup()
    local playerData = ESX.GetPlayerData()
    if playerData then
        return playerData.group or 'user'
    end
    return 'user'
end

---@return string, number
function RealRPG.Bridge.GetJob()
    local playerData = ESX.GetPlayerData()
    if playerData and playerData.job then
        return playerData.job.name, playerData.job.grade
    end
    return 'unemployed', 0
end
