-- RealRPG Business System - Client Crafting Station Interaction
-- Uses ox_target for world interaction points

local craftingStations = {}
local craftingTargets = {}

-- Load all crafting stations on resource start
CreateThread(function()
    Wait(2000) -- Wait for server to be ready
    RealRPG.LoadCraftingStations()
end)

function RealRPG.LoadCraftingStations()
    -- Remove existing targets
    RealRPG.UnloadCraftingStations()

    local stations = lib.callback.await('realrpg:server:getAllCraftingStations', false)
    if not stations then return end

    craftingStations = stations

    for _, station in ipairs(stations) do
        if station.coords and station.coords.x then
            local targetId = ('crafting_%d'):format(station.id)

            exports.ox_target:addSphereZone({
                coords = vector3(station.coords.x, station.coords.y, station.coords.z),
                radius = 1.5,
                debug = Config.Debug,
                options = {
                    {
                        name = targetId,
                        label = station.label or 'Crafting Station',
                        icon = 'fa-solid fa-hammer',
                        onSelect = function()
                            RealRPG.OpenCraftingMenu(station)
                        end,
                        canInteract = function()
                            if station.job_locked == 1 then
                                local job = RealRPG.Bridge.GetJob()
                                return job == station.business_name
                            end
                            return true
                        end
                    }
                }
            })

            table.insert(craftingTargets, targetId)
        end
    end

    RealRPG.Debug(('Loaded %d crafting stations'):format(#stations))
end

function RealRPG.UnloadCraftingStations()
    for _, targetId in ipairs(craftingTargets) do
        exports.ox_target:removeZone(targetId)
    end
    craftingTargets = {}
    craftingStations = {}
end

---@param station table
function RealRPG.OpenCraftingMenu(station)
    -- Get recipes for this station's business
    local recipes = lib.callback.await('realrpg:server:getRecipesForStation', false, station.id, station.business_id)

    if not recipes or #recipes == 0 then
        lib.notify({
            title = 'Crafting Station',
            description = 'No recipes available at this station',
            type = 'inform'
        })
        return
    end

    -- Build context menu options
    local options = {}

    -- Group by category
    local categories = {}
    for _, recipe in ipairs(recipes) do
        local cat = recipe.category or 'general'
        if not categories[cat] then
            categories[cat] = {}
        end
        table.insert(categories[cat], recipe)
    end

    for category, catRecipes in pairs(categories) do
        -- Add category header
        table.insert(options, {
            title = category:sub(1, 1):upper() .. category:sub(2),
            disabled = true,
        })

        for _, recipe in ipairs(catRecipes) do
            -- Build ingredient description
            local ingredientText = {}
            for _, ing in ipairs(recipe.ingredients or {}) do
                table.insert(ingredientText, ('%s x%d'):format(ing.item_name, ing.count))
            end

            table.insert(options, {
                title = recipe.name,
                description = ('Result: %s x%d | Time: %ds'):format(recipe.result_item, recipe.result_count, recipe.craft_time),
                metadata = {
                    { label = 'Ingredients', value = table.concat(ingredientText, ', ') },
                    { label = 'Required Rank', value = tostring(recipe.required_rank) },
                },
                icon = 'hammer',
                onSelect = function()
                    RealRPG.StartCrafting(station.business_id, recipe)
                end,
            })
        end
    end

    lib.registerContext({
        id = 'realrpg_crafting_menu',
        title = station.label or 'Crafting Station',
        options = options,
    })

    lib.showContext('realrpg_crafting_menu')
end

---@param businessId string
---@param recipe table
function RealRPG.StartCrafting(businessId, recipe)
    -- Confirm crafting
    local confirm = lib.alertDialog({
        header = ('Craft: %s'):format(recipe.name),
        content = ('This will take %d seconds. Do you want to proceed?'):format(recipe.craft_time),
        centered = true,
        cancel = true,
    })

    if confirm ~= 'confirm' then return end

    -- Play crafting animation
    local craftTime = recipe.craft_time * 1000

    -- Progress bar with animation
    local success = lib.progressBar({
        duration = craftTime,
        label = ('Crafting %s...'):format(recipe.name),
        useWhileDead = false,
        canCancel = true,
        disable = {
            car = true,
            move = true,
            combat = true,
        },
        anim = {
            dict = 'mini@repair',
            clip = 'fixing_a_player',
            flag = 1,
        },
    })

    if not success then
        lib.notify({
            title = 'Crafting',
            description = 'Crafting cancelled',
            type = 'error'
        })
        return
    end

    -- Send craft request to server
    local result = lib.callback.await('realrpg:server:craftItem', false, businessId, recipe.id)

    if result.success then
        lib.notify({
            title = 'Crafting',
            description = result.message,
            type = 'success'
        })
    else
        lib.notify({
            title = 'Crafting',
            description = result.message,
            type = 'error'
        })
    end
end

-- Reload stations when triggered by server (e.g. after admin places new one)
RegisterNetEvent('realrpg:client:reloadCraftingStations', function()
    RealRPG.LoadCraftingStations()
end)
