RealRPG = {}

---@param msg string
function RealRPG.Debug(msg)
    if Config.Debug then
        print(('[^3RealRPG^7] %s'):format(msg))
    end
end

---@param source number
---@return boolean
function RealRPG.IsAdmin(source)
    if not source then return false end
    local playerGroup = RealRPG.Bridge.GetPlayerGroup(source)
    for _, group in ipairs(Config.AdminGroups) do
        if playerGroup == group then
            return true
        end
    end
    return false
end

---@param permissions table
---@param permission string
---@return boolean
function RealRPG.HasPermission(permissions, permission)
    if not permissions then return false end
    return permissions[permission] == true
end

---@param str string
---@return string
function RealRPG.Trim(str)
    return str:match('^%s*(.-)%s*$')
end

---@param tbl table
---@return number
function RealRPG.TableLength(tbl)
    local count = 0
    for _ in pairs(tbl) do count = count + 1 end
    return count
end

---@return string
function RealRPG.GenerateId()
    local chars = 'abcdefghijklmnopqrstuvwxyz0123456789'
    local id = ''
    for _ = 1, 8 do
        local idx = math.random(1, #chars)
        id = id .. chars:sub(idx, idx)
    end
    return id
end

---@param amount number
---@return string
function RealRPG.FormatMoney(amount)
    local formatted = tostring(math.floor(amount))
    local k
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", '%1,%2')
        if k == 0 then break end
    end
    return Config.Currency .. formatted
end
