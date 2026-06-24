-- RealRPG Business System - Client Placeables
-- Loads and renders all placed features: props, peds, blips, targets

local loadedPlaceables = {}
local spawnedProps = {}
local spawnedPeds = {}
local createdBlips = {}
local createdTargets = {}

-- ============================================
-- LOADING / UNLOADING
-- ============================================

CreateThread(function()
    Wait(3000)
    RealRPG.LoadAllPlaceables()
end)

function RealRPG.LoadAllPlaceables()
    RealRPG.UnloadAllPlaceables()

    local placeables = lib.callback.await('realrpg:server:getAllPlaceables', false)
    if not placeables then return end

    loadedPlaceables = placeables

    for _, p in ipairs(placeables) do
        RealRPG.SpawnPlaceable(p)
    end

    RealRPG.Debug(('Loaded %d placeables'):format(#placeables))
end

function RealRPG.UnloadAllPlaceables()
    -- Remove props
    for _, handle in ipairs(spawnedProps) do
        if DoesEntityExist(handle) then
            DeleteEntity(handle)
        end
    end
    spawnedProps = {}

    -- Remove peds
    for _, handle in ipairs(spawnedPeds) do
        if DoesEntityExist(handle) then
            DeleteEntity(handle)
        end
    end
    spawnedPeds = {}

    -- Remove blips
    for _, handle in ipairs(createdBlips) do
        if DoesBlipExist(handle) then
            RemoveBlip(handle)
        end
    end
    createdBlips = {}

    -- Remove targets
    for _, targetId in ipairs(createdTargets) do
        exports.ox_target:removeZone(targetId)
    end
    createdTargets = {}

    loadedPlaceables = {}
end


-- ============================================
-- SPAWN LOGIC PER TYPE
-- ============================================

---@param p table placeable data from DB
function RealRPG.SpawnPlaceable(p)
    if not p.coords or not p.coords.x then return end

    local pType = p.type

    if pType == 'prop' then
        RealRPG.SpawnProp(p)
    elseif pType == 'ped' then
        RealRPG.SpawnPed(p)
    elseif pType == 'blip' then
        RealRPG.SpawnBlip(p)
    elseif pType == 'seat' then
        RealRPG.SpawnSeatTarget(p)
    elseif pType == 'tv' then
        RealRPG.SpawnTVTarget(p)
    elseif pType == 'poster' or pType == 'dui_board' then
        RealRPG.SpawnMediaTarget(p)
    elseif pType == 'animation_target' then
        RealRPG.SpawnAnimationTarget(p)
    elseif pType == 'boss_menu' then
        RealRPG.SpawnBossMenuTarget(p)
    elseif pType == 'duty' then
        RealRPG.SpawnDutyTarget(p)
    elseif pType == 'clothing' then
        RealRPG.SpawnClothingTarget(p)
    elseif pType == 'locker' then
        RealRPG.SpawnLockerTarget(p)
    elseif pType == 'trash' then
        RealRPG.SpawnTrashTarget(p)
    elseif pType == 'buyable_target' then
        RealRPG.SpawnBuyableTarget(p)
    end
end


-- ============================================
-- PROP SPAWNING
-- ============================================

---@param p table
function RealRPG.SpawnProp(p)
    if not p.model then return end

    local modelHash = joaat(p.model)
    lib.requestModel(modelHash, 5000)

    if not HasModelLoaded(modelHash) then
        RealRPG.Debug(('Failed to load prop model: %s'):format(p.model))
        return
    end

    local rot = p.rotation or { x = 0.0, y = 0.0, z = 0.0 }
    local obj = CreateObject(modelHash, p.coords.x, p.coords.y, p.coords.z, false, false, false)

    if obj and obj ~= 0 then
        SetEntityRotation(obj, rot.x, rot.y, rot.z, 2, true)
        FreezeEntityPosition(obj, true)
        SetEntityCollision(obj, true, true)
        table.insert(spawnedProps, obj)
    end

    SetModelAsNoLongerNeeded(modelHash)
end

-- ============================================
-- PED SPAWNING
-- ============================================

---@param p table
function RealRPG.SpawnPed(p)
    if not p.model then return end

    local modelHash = joaat(p.model)
    lib.requestModel(modelHash, 5000)

    if not HasModelLoaded(modelHash) then
        RealRPG.Debug(('Failed to load ped model: %s'):format(p.model))
        return
    end

    local heading = (p.rotation and p.rotation.z) or 0.0
    local ped = CreatePed(4, modelHash, p.coords.x, p.coords.y, p.coords.z - 1.0, heading, false, true)

    if ped and ped ~= 0 then
        SetEntityInvincible(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        FreezeEntityPosition(ped, true)
        TaskStartScenarioInPlace(ped, p.data and p.data.scenario or 'WORLD_HUMAN_STAND_IMPATIENT', 0, true)
        table.insert(spawnedPeds, ped)

        -- Add target interaction if ped has data.target
        if p.data and p.data.target_label then
            local targetId = ('ped_target_%d'):format(p.id)
            exports.ox_target:addLocalEntity(ped, {
                {
                    name = targetId,
                    label = p.data.target_label,
                    icon = p.data.target_icon or 'fa-solid fa-comments',
                    onSelect = function()
                        if p.data.target_event then
                            TriggerEvent(p.data.target_event, p)
                        end
                    end,
                }
            })
            table.insert(createdTargets, targetId)
        end
    end

    SetModelAsNoLongerNeeded(modelHash)
end


-- ============================================
-- BLIP SPAWNING
-- ============================================

---@param p table
function RealRPG.SpawnBlip(p)
    local blipData = p.data or {}
    local blip = AddBlipForCoord(p.coords.x, p.coords.y, p.coords.z)

    SetBlipSprite(blip, blipData.sprite or 1)
    SetBlipDisplay(blip, blipData.display or 4)
    SetBlipScale(blip, blipData.scale or 0.8)
    SetBlipColour(blip, blipData.color or 0)
    SetBlipAsShortRange(blip, blipData.short_range ~= false)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(p.label or 'Business')
    EndTextCommandSetBlipName(blip)

    table.insert(createdBlips, blip)
end

-- ============================================
-- SEAT TARGET
-- ============================================

---@param p table
function RealRPG.SpawnSeatTarget(p)
    local targetId = ('seat_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.0,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Sit Down',
                icon = 'fa-solid fa-chair',
                onSelect = function()
                    RealRPG.SitDown(p)
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end

---@param p table
function RealRPG.SitDown(p)
    local ped = PlayerPedId()
    local seatData = p.data or {}
    local scenario = seatData.scenario or 'PROP_HUMAN_SEAT_BENCH'
    local heading = (p.rotation and p.rotation.z) or GetEntityHeading(ped)

    SetEntityCoords(ped, p.coords.x, p.coords.y, p.coords.z, false, false, false, false)
    SetEntityHeading(ped, heading)
    Wait(100)
    TaskStartScenarioInPlace(ped, scenario, 0, true)

    -- Wait for player to press a key to stand up
    while true do
        Wait(500)
        if IsControlJustPressed(0, 73) or IsControlJustPressed(0, 202) then -- X or ESC
            ClearPedTasks(ped)
            break
        end
    end
end


-- ============================================
-- TV TARGET (DUI video playback)
-- ============================================

---@param p table
function RealRPG.SpawnTVTarget(p)
    local targetId = ('tv_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 2.0,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Watch TV',
                icon = 'fa-solid fa-tv',
                onSelect = function()
                    local tvData = p.data or {}
                    if tvData.url then
                        lib.notify({
                            title = 'TV',
                            description = 'Now playing: ' .. (tvData.title or tvData.url),
                            type = 'inform'
                        })
                    else
                        lib.notify({
                            title = 'TV',
                            description = 'No content set for this TV',
                            type = 'inform'
                        })
                    end
                end,
                canInteract = function()
                    return true
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end

-- ============================================
-- MEDIA TARGETS (Poster, DUI Board)
-- ============================================

---@param p table
function RealRPG.SpawnMediaTarget(p)
    local targetId = ('media_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.5,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'View',
                icon = 'fa-solid fa-image',
                onSelect = function()
                    local mediaData = p.data or {}
                    if mediaData.image_url then
                        -- Send to NUI to display image
                        SendNUIMessage({
                            action = 'showMedia',
                            data = {
                                type = p.type,
                                url = mediaData.image_url or mediaData.url,
                                title = p.label,
                            }
                        })
                        SetNuiFocus(true, true)
                    else
                        lib.notify({
                            title = p.label or 'Board',
                            description = 'No content set',
                            type = 'inform'
                        })
                    end
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end


-- ============================================
-- ANIMATION TARGET
-- ============================================

---@param p table
function RealRPG.SpawnAnimationTarget(p)
    local targetId = ('anim_%d'):format(p.id)
    local animData = p.data or {}

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.5,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Use',
                icon = animData.icon or 'fa-solid fa-person-walking',
                onSelect = function()
                    RealRPG.PlayPlaceableAnimation(p)
                end,
                canInteract = function()
                    return RealRPG.CanInteractWithPlaceable(p)
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end

---@param p table
function RealRPG.PlayPlaceableAnimation(p)
    local animData = p.data or {}
    local dict = animData.dict
    local clip = animData.clip
    local duration = animData.duration or 5000

    if not dict or not clip then
        lib.notify({ title = 'Error', description = 'No animation configured', type = 'error' })
        return
    end

    lib.requestAnimDict(dict, 5000)

    local ped = PlayerPedId()
    TaskPlayAnim(ped, dict, clip, 8.0, -8.0, duration, animData.flag or 1, 0, false, false, false)

    Wait(duration)
    ClearPedTasks(ped)
end

-- ============================================
-- BOSS MENU TARGET
-- ============================================

---@param p table
function RealRPG.SpawnBossMenuTarget(p)
    local targetId = ('boss_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.5,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Boss Menu',
                icon = 'fa-solid fa-briefcase',
                onSelect = function()
                    -- Open tablet to boss section
                    RealRPG.OpenTablet()
                    Wait(300)
                    SendNUIMessage({ action = 'navigate', page = 'employees' })
                end,
                canInteract = function()
                    return RealRPG.CanInteractWithPlaceable(p)
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end


-- ============================================
-- DUTY TARGET (Clock In/Out)
-- ============================================

---@param p table
function RealRPG.SpawnDutyTarget(p)
    local targetId = ('duty_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.5,
        debug = Config.Debug,
        options = {
            {
                name = targetId .. '_in',
                label = 'Clock In',
                icon = 'fa-solid fa-clock',
                onSelect = function()
                    local result = lib.callback.await('realrpg:server:clockIn', false, p.business_id)
                    lib.notify({
                        title = 'Duty',
                        description = result.message,
                        type = result.success and 'success' or 'error'
                    })
                end,
                canInteract = function()
                    return RealRPG.CanInteractWithPlaceable(p)
                end,
            },
            {
                name = targetId .. '_out',
                label = 'Clock Out',
                icon = 'fa-solid fa-right-from-bracket',
                onSelect = function()
                    local result = lib.callback.await('realrpg:server:clockOut', false, p.business_id)
                    lib.notify({
                        title = 'Duty',
                        description = result.message,
                        type = result.success and 'success' or 'error'
                    })
                end,
                canInteract = function()
                    return RealRPG.CanInteractWithPlaceable(p)
                end,
            }
        }
    })

    table.insert(createdTargets, targetId .. '_in')
    table.insert(createdTargets, targetId .. '_out')
end

-- ============================================
-- CLOTHING TARGET
-- ============================================

---@param p table
function RealRPG.SpawnClothingTarget(p)
    local targetId = ('clothing_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.5,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Change Outfit',
                icon = 'fa-solid fa-shirt',
                onSelect = function()
                    local clothingData = p.data or {}
                    if clothingData.event then
                        TriggerEvent(clothingData.event)
                    else
                        TriggerEvent('esx_skin:openMenu')
                    end
                end,
                canInteract = function()
                    return RealRPG.CanInteractWithPlaceable(p)
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end

-- ============================================
-- LOCKER TARGET (Personal Storage)
-- ============================================

---@param p table
function RealRPG.SpawnLockerTarget(p)
    local targetId = ('locker_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.5,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Personal Locker',
                icon = 'fa-solid fa-lock',
                onSelect = function()
                    -- Open personal stash via ox_inventory
                    local identifier = RealRPG.Bridge.GetIdentifier()
                    local stashId = ('biz_locker_%s_%s'):format(p.business_id, identifier)
                    exports['ox_inventory']:openInventory('stash', stashId)
                end,
                canInteract = function()
                    return RealRPG.CanInteractWithPlaceable(p)
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end


-- ============================================
-- TRASH CAN TARGET
-- ============================================

---@param p table
function RealRPG.SpawnTrashTarget(p)
    local targetId = ('trash_%d'):format(p.id)

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 1.0,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Trash Can',
                icon = 'fa-solid fa-trash',
                onSelect = function()
                    local stashId = ('biz_trash_%s_%d'):format(p.business_id, p.id)
                    exports['ox_inventory']:openInventory('stash', stashId)
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end

-- ============================================
-- BUYABLE BUSINESS TARGET
-- ============================================

---@param p table
function RealRPG.SpawnBuyableTarget(p)
    local targetId = ('buyable_%d'):format(p.id)
    local buyData = p.data or {}

    exports.ox_target:addSphereZone({
        coords = vector3(p.coords.x, p.coords.y, p.coords.z),
        radius = 2.0,
        debug = Config.Debug,
        options = {
            {
                name = targetId,
                label = p.label or 'Purchase Business',
                icon = 'fa-solid fa-building',
                onSelect = function()
                    local confirm = lib.alertDialog({
                        header = 'Purchase Business',
                        content = ('Would you like to purchase this business for **$%s**?'):format(
                            tostring(buyData.price or 0)
                        ),
                        centered = true,
                        cancel = true,
                    })

                    if confirm == 'confirm' then
                        local result = lib.callback.await('realrpg:server:purchaseBusiness', false, {
                            placeable_id = p.id,
                            business_id = p.business_id,
                        })
                        lib.notify({
                            title = 'Business',
                            description = result.message,
                            type = result.success and 'success' or 'error'
                        })
                    end
                end,
            }
        }
    })

    table.insert(createdTargets, targetId)
end

-- ============================================
-- UTILITY: CAN INTERACT CHECK
-- ============================================

---@param p table
---@return boolean
function RealRPG.CanInteractWithPlaceable(p)
    -- Check job lock
    if p.job_locked == 1 then
        local job = RealRPG.Bridge.GetJob()
        if job ~= p.business_name then
            return false
        end
    end

    -- Check boss only
    if p.boss_only == 1 then
        -- Only grade 3+ can use boss-only targets
        local _, grade = RealRPG.Bridge.GetJob()
        if grade < 3 then
            return false
        end
    end

    return true
end

-- ============================================
-- RELOAD EVENT
-- ============================================

RegisterNetEvent('realrpg:client:reloadPlaceables', function()
    RealRPG.LoadAllPlaceables()
end)
