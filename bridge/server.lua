RealRPG.Bridge = {}

local ESX = exports['es_extended']:getSharedObject()

---@param source number
---@return table|nil
function RealRPG.Bridge.GetPlayer(source)
    return ESX.GetPlayerFromId(source)
end

---@param source number
---@return string|nil
function RealRPG.Bridge.GetIdentifier(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        return xPlayer.identifier
    end
    return nil
end

---@param source number
---@return string
function RealRPG.Bridge.GetPlayerName(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        return xPlayer.getName()
    end
    return 'Unknown'
end

---@param source number
---@return string
function RealRPG.Bridge.GetPlayerGroup(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        return xPlayer.getGroup()
    end
    return 'user'
end

---@param source number
---@param amount number
---@return boolean
function RealRPG.Bridge.RemoveMoney(source, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        if xPlayer.getAccount('bank').money >= amount then
            xPlayer.removeAccountMoney('bank', amount, 'RealRPG Business')
            return true
        elseif xPlayer.getMoney() >= amount then
            xPlayer.removeMoney(amount, 'RealRPG Business')
            return true
        end
    end
    return false
end

---@param source number
---@param amount number
---@param accountType? string
function RealRPG.Bridge.AddMoney(source, amount, accountType)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        if accountType == 'cash' then
            xPlayer.addMoney(amount, 'RealRPG Business')
        else
            xPlayer.addAccountMoney('bank', amount, 'RealRPG Business')
        end
    end
end

---@param source number
---@return number
function RealRPG.Bridge.GetMoney(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        return xPlayer.getAccount('bank').money + xPlayer.getMoney()
    end
    return 0
end

---@param identifier string
---@return number|nil
function RealRPG.Bridge.GetSourceFromIdentifier(identifier)
    local xPlayer = ESX.GetPlayerFromIdentifier(identifier)
    if xPlayer then
        return xPlayer.source
    end
    return nil
end

---@param source number
---@param job string
---@param grade number
function RealRPG.Bridge.SetJob(source, job, grade)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        xPlayer.setJob(job, grade)
    end
end

---@param source number
---@return string, number
function RealRPG.Bridge.GetJob(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        return xPlayer.getJob().name, xPlayer.getJob().grade
    end
    return 'unemployed', 0
end

---@return table
function RealRPG.Bridge.GetAllPlayers()
    return ESX.GetExtendedPlayers()
end
