-- RealRPG Business System - Placement Tool
-- Admin/Owner debug camera for placing features in the world

local isPlacementMode = false
local placementCam = nil
local previewProp = nil
local currentPlacementType = nil
local currentPlacementData = nil

-- ============================================
-- PLACEMENT MODE ACTIVATION
-- ============================================

---@param type string
---@param data? table
function RealRPG.StartPlacement(type, data)
    if isPlacementMode then
        RealRPG.StopPlacement()
        return
    end

    isPlacementMode = true
    currentPlacementType = type
    currentPlacementData = data or {}

    -- Show instructions
    lib.notify({
        title = 'Placement Mode',
        description = 'LMB: Place | RMB: Cancel | Scroll: Rotate | WASD: Move Camera',
        type = 'inform',
        duration = 10000,
    })

    -- If placing a prop, show preview
    if type == 'prop' and currentPlacementData.model then
        RealRPG.CreatePreviewProp(currentPlacementData.model)
    end

    -- Start placement thread
    CreateThread(function()
        RealRPG.PlacementLoop()
    end)
end

function RealRPG.StopPlacement()
    isPlacementMode = false
    currentPlacementType = nil
    currentPlacementData = nil

    if previewProp and DoesEntityExist(previewProp) then
        DeleteEntity(previewProp)
        previewProp = nil
    end
end


-- ============================================
-- PREVIEW PROP
-- ============================================

---@param model string
function RealRPG.CreatePreviewProp(model)
    if previewProp and DoesEntityExist(previewProp) then
        DeleteEntity(previewProp)
    end

    local modelHash = joaat(model)
    lib.requestModel(modelHash, 5000)

    if not HasModelLoaded(modelHash) then return end

    local coords = GetEntityCoords(PlayerPedId())
    previewProp = CreateObject(modelHash, coords.x, coords.y, coords.z, false, false, false)

    if previewProp and previewProp ~= 0 then
        SetEntityAlpha(previewProp, 150, false)
        SetEntityCollision(previewProp, false, false)
        FreezeEntityPosition(previewProp, true)
    end

    SetModelAsNoLongerNeeded(modelHash)
end

-- ============================================
-- PLACEMENT LOOP
-- ============================================

function RealRPG.PlacementLoop()
    local rotation = 0.0

    while isPlacementMode do
        Wait(0)

        -- Get ground position from player aim/center screen
        local hit, coords, _ = RealRPG.RaycastFromCamera()

        if hit and coords then
            -- Move preview prop to position
            if previewProp and DoesEntityExist(previewProp) then
                SetEntityCoords(previewProp, coords.x, coords.y, coords.z, false, false, false, false)
                SetEntityRotation(previewProp, 0.0, 0.0, rotation, 2, true)
            end

            -- Draw marker if no preview prop
            if not previewProp or not DoesEntityExist(previewProp) then
                DrawMarker(28, coords.x, coords.y, coords.z + 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.4, 0.4, 0.4, 0, 200, 0, 150, false, true, 2, false, nil, nil, false)
            end

            -- Scroll to rotate
            if IsControlPressed(0, 241) then -- scroll up
                rotation = rotation + 5.0
                if rotation > 360.0 then rotation = rotation - 360.0 end
            end
            if IsControlPressed(0, 242) then -- scroll down
                rotation = rotation - 5.0
                if rotation < 0.0 then rotation = rotation + 360.0 end
            end

            -- LMB - Confirm placement
            if IsControlJustPressed(0, 24) then
                RealRPG.ConfirmPlacement(coords, rotation)
                break
            end
        end

        -- RMB or ESC - Cancel
        if IsControlJustPressed(0, 25) or IsControlJustPressed(0, 202) then
            RealRPG.StopPlacement()
            lib.notify({ title = 'Placement', description = 'Cancelled', type = 'error' })
            break
        end

        -- Draw help text
        RealRPG.DrawPlacementHUD(rotation)
    end
end


-- ============================================
-- CONFIRM PLACEMENT
-- ============================================

---@param coords vector3
---@param rotation number
function RealRPG.ConfirmPlacement(coords, rotation)
    RealRPG.StopPlacement()

    -- Send to NUI for final data input or directly save
    SendNUIMessage({
        action = 'confirmPlacement',
        data = {
            type = currentPlacementType,
            coords = { x = coords.x, y = coords.y, z = coords.z },
            rotation = { x = 0.0, y = 0.0, z = rotation },
            model = currentPlacementData and currentPlacementData.model or nil,
        }
    })

    SetNuiFocus(true, true)
end

-- ============================================
-- RAYCAST UTILITY
-- ============================================

---@return boolean, vector3|nil, vector3|nil
function RealRPG.RaycastFromCamera()
    local camCoords = GetGameplayCamCoord()
    local camRot = GetGameplayCamRot(2)

    local forwardX = -math.sin(math.rad(camRot.z)) * math.cos(math.rad(camRot.x))
    local forwardY = math.cos(math.rad(camRot.z)) * math.cos(math.rad(camRot.x))
    local forwardZ = math.sin(math.rad(camRot.x))

    local endCoords = vector3(
        camCoords.x + forwardX * 50.0,
        camCoords.y + forwardY * 50.0,
        camCoords.z + forwardZ * 50.0
    )

    local rayHandle = StartShapeTestRay(camCoords.x, camCoords.y, camCoords.z, endCoords.x, endCoords.y, endCoords.z, -1, PlayerPedId(), 0)
    local _, hit, hitCoords, surfaceNormal, _ = GetShapeTestResult(rayHandle)

    if hit == 1 then
        return true, hitCoords, surfaceNormal
    end

    return false, nil, nil
end

-- ============================================
-- HUD OVERLAY
-- ============================================

---@param rotation number
function RealRPG.DrawPlacementHUD(rotation)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextScale(0.0, 0.35)
    SetTextColour(255, 255, 255, 200)
    SetTextDropshadow(0, 0, 0, 0, 255)
    SetTextEdge(1, 0, 0, 0, 150)
    SetTextEntry('STRING')
    AddTextComponentString(('~g~LMB~w~ Place | ~r~RMB~w~ Cancel | ~b~Scroll~w~ Rotate (%.0f)'):format(rotation))
    DrawText(0.5, 0.93)
end

-- ============================================
-- NUI CALLBACK FOR SAVING PLACED ITEM
-- ============================================

RegisterNUICallback('savePlacement', function(data, cb)
    if not data.businessId or not data.type or not data.coords then
        cb({ success = false, message = 'Missing data' })
        return
    end

    local result = lib.callback.await('realrpg:server:createPlaceable', false, data.businessId, {
        type = data.type,
        label = data.label,
        coords = data.coords,
        rotation = data.rotation,
        model = data.model,
        data = data.data,
        job_locked = data.job_locked,
        boss_only = data.boss_only,
        help_text = data.help_text,
    })

    cb(result)
end)

RegisterNUICallback('cancelPlacement', function(_, cb)
    RealRPG.StopPlacement()
    cb('ok')
end)

-- ============================================
-- TELEPORT TO PLACEABLE (from NUI list)
-- ============================================

RegisterNUICallback('teleportToPlaceable', function(data, cb)
    if not data.coords then
        cb({ success = false })
        return
    end

    local ped = PlayerPedId()
    SetEntityCoords(ped, data.coords.x, data.coords.y, data.coords.z, false, false, false, false)

    cb({ success = true })
end)
