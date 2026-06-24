-- RealRPG Business System - Client Media & DUI Displays
-- Renders DUI screens, poster boards, TVs in world

local duiScreens = {}
local duiHandles = {}
local duiObjects = {}

CreateThread(function()
    Wait(4000)
    RealRPG.LoadMediaScreens()
end)

function RealRPG.LoadMediaScreens()
    RealRPG.UnloadMediaScreens()

    local screens = lib.callback.await('realrpg:server:getAllDuiScreens', false)
    if not screens then return end

    duiScreens = screens

    for _, screen in ipairs(screens) do
        RealRPG.CreateDuiScreen(screen)
    end

    RealRPG.Debug(('Loaded %d DUI screens'):format(#screens))
end

function RealRPG.UnloadMediaScreens()
    for _, handle in ipairs(duiHandles) do
        if handle.duiObj then
            DestroyDui(handle.duiObj)
        end
        if handle.txd then
            -- Cleanup runtime texture
        end
    end
    duiHandles = {}

    for _, obj in ipairs(duiObjects) do
        if DoesEntityExist(obj) then
            DeleteEntity(obj)
        end
    end
    duiObjects = {}

    duiScreens = {}
end


---@param screen table
function RealRPG.CreateDuiScreen(screen)
    local url = screen.url or screen.image_url
    if not url or url == '' then return end
    if not screen.coords or not screen.coords.x then return end

    local screenType = screen.type

    -- For TVs: use render target on existing prop
    if screenType == 'tv' and screen.render_target then
        RealRPG.CreateDuiOnRenderTarget(screen)
    -- For posters/boards: create a scaleform or 3D rendered plane
    elseif screenType == 'poster' or screenType == 'menu_board' or screenType == 'advertisement' then
        RealRPG.CreateDuiPoster(screen)
    -- Generic DUI
    else
        RealRPG.CreateGenericDui(screen)
    end
end

---@param screen table
function RealRPG.CreateDuiOnRenderTarget(screen)
    local url = screen.url or screen.image_url
    if not url then return end

    local duiObj = CreateDui(url, screen.width or 1920, screen.height or 1080)
    if not duiObj then return end

    local duiHandle = GetDuiHandle(duiObj)

    -- Create runtime texture dictionary
    local txdName = ('realrpg_tv_%d'):format(screen.id)
    local txd = CreateRuntimeTxd(txdName)
    local tx = CreateRuntimeTextureFromDuiHandle(txd, 'screen', duiHandle)

    table.insert(duiHandles, {
        id = screen.id,
        duiObj = duiObj,
        txd = txdName,
        renderTarget = screen.render_target,
    })

    -- Register named render target
    local renderTargetId = 0
    if not IsNamedRendertargetRegistered(screen.render_target) then
        RegisterNamedRendertarget(screen.render_target, false)
    end
    if IsNamedRendertargetRegistered(screen.render_target) then
        renderTargetId = GetNamedRendertargetRenderId(screen.render_target)
    end

    -- Render loop for this TV
    CreateThread(function()
        while duiObj do
            Wait(0)

            if IsNamedRendertargetRegistered(screen.render_target) then
                SetTextRenderId(GetNamedRendertargetRenderId(screen.render_target))
                SetScriptGfxDrawOrder(4)
                SetScriptGfxDrawBehindPausemenu(true)

                DrawSprite(txdName, 'screen', 0.5, 0.5, 1.0, 1.0, 0.0, 255, 255, 255, 255)

                SetTextRenderId(GetDefaultScriptRendertargetRenderId())
            end

            -- Check if screen still exists
            local found = false
            for _, h in ipairs(duiHandles) do
                if h.id == screen.id then found = true break end
            end
            if not found then break end
        end
    end)
end

---@param screen table
function RealRPG.CreateDuiPoster(screen)
    local url = screen.url or screen.image_url
    if not url then return end

    -- Create DUI browser
    local duiObj = CreateDui(url, screen.width or 512, screen.height or 512)
    if not duiObj then return end

    local duiHandle = GetDuiHandle(duiObj)

    -- Create texture
    local txdName = ('realrpg_poster_%d'):format(screen.id)
    local txd = CreateRuntimeTxd(txdName)
    local tx = CreateRuntimeTextureFromDuiHandle(txd, 'poster', duiHandle)

    table.insert(duiHandles, {
        id = screen.id,
        duiObj = duiObj,
        txd = txdName,
        type = 'poster',
    })

    -- If a model prop is specified, spawn and apply texture
    if screen.model then
        local modelHash = joaat(screen.model)
        lib.requestModel(modelHash, 5000)

        if HasModelLoaded(modelHash) then
            local rot = screen.rotation or { x = 0, y = 0, z = 0 }
            local obj = CreateObject(modelHash, screen.coords.x, screen.coords.y, screen.coords.z, false, false, false)
            if obj and obj ~= 0 then
                SetEntityRotation(obj, rot.x, rot.y, rot.z, 2, true)
                FreezeEntityPosition(obj, true)
                table.insert(duiObjects, obj)
            end
            SetModelAsNoLongerNeeded(modelHash)
        end
    end

    -- Also add ox_target to view poster up close
    local targetId = ('media_screen_%d'):format(screen.id)
    exports.ox_target:addSphereZone({
        coords = vector3(screen.coords.x, screen.coords.y, screen.coords.z),
        radius = 2.0,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = ('View: %s'):format(screen.label or 'Display'),
                icon = 'fa-solid fa-eye',
                onSelect = function()
                    SendNUIMessage({
                        action = 'showMedia',
                        data = {
                            type = screen.type,
                            url = url,
                            title = screen.label,
                        }
                    })
                    SetNuiFocus(true, true)
                end,
            }
        }
    })
end


---@param screen table
function RealRPG.CreateGenericDui(screen)
    local url = screen.url or screen.image_url
    if not url then return end

    local duiObj = CreateDui(url, screen.width or 1920, screen.height or 1080)
    if not duiObj then return end

    table.insert(duiHandles, {
        id = screen.id,
        duiObj = duiObj,
        type = 'generic',
    })

    -- Add ox_target interaction
    local targetId = ('dui_generic_%d'):format(screen.id)
    exports.ox_target:addSphereZone({
        coords = vector3(screen.coords.x, screen.coords.y, screen.coords.z),
        radius = 2.5,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = screen.label or 'View Screen',
                icon = 'fa-solid fa-tv',
                onSelect = function()
                    SendNUIMessage({
                        action = 'showMedia',
                        data = {
                            type = screen.type,
                            url = url,
                            title = screen.label,
                            width = screen.width,
                            height = screen.height,
                        }
                    })
                    SetNuiFocus(true, true)
                end,
            }
        }
    })
end

---@param screenId number
---@param newUrl string
function RealRPG.ChangeDuiUrl(screenId, newUrl)
    for _, handle in ipairs(duiHandles) do
        if handle.id == screenId and handle.duiObj then
            SetDuiUrl(handle.duiObj, newUrl)
            break
        end
    end
end

-- Reload event
RegisterNetEvent('realrpg:client:reloadMedia', function()
    RealRPG.LoadMediaScreens()
end)
