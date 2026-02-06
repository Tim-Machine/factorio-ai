-- api/query.lua
-- Query handlers for read-only information retrieval

local util = require("lib.util")
local query = {}

-- Test handler for API validation
function query.test(params)
    return {
        success = true,
        message = "API is working correctly",
        echo = params
    }
end

-- Get comprehensive player information
function query.get_player_info(params)
    -- Get player (default to player 1)
    local player_index = global.ai_agent.player_index or 1
    local player = game.players[player_index]

    -- Validate player exists
    if not player or not player.valid then
        return {
            success = false,
            error = "PlayerNotFound",
            message = "Player " .. player_index .. " not found or invalid"
        }
    end

    -- Build response
    local response = {
        position = {
            x = player.position.x,
            y = player.position.y
        },
        surface = player.surface.name,
        health = 0,
        max_health = 0,
        walking_state = "standing",
        build_distance = player.build_distance,
        reach_distance = player.reach_distance,
        inventory = {
            main = {},
            quickbar = {}
        },
        crafting_queue = {}
    }

    -- Get character stats (might not exist early game or if player died)
    if player.character and player.character.valid then
        response.health = player.character.health
        response.max_health = player.character.prototype.max_health

        -- Walking state
        if player.walking_state and player.walking_state.walking then
            response.walking_state = "walking"
        end
    end

    -- Serialize inventories
    local main_inv = player.get_main_inventory()
    if main_inv and main_inv.valid then
        response.inventory.main = util.serialize_inventory(main_inv)
    end

    local quickbar_inv = player.get_quickbar()
    if quickbar_inv and quickbar_inv.valid then
        response.inventory.quickbar = util.serialize_inventory(quickbar_inv)
    end

    -- Serialize crafting queue
    if player.crafting_queue then
        for _, queue_item in pairs(player.crafting_queue) do
            table.insert(response.crafting_queue, {
                recipe = queue_item.recipe,
                count = queue_item.count,
                progress = queue_item.progress or 0
            })
        end
    end

    -- Armor (optional field)
    local armor_inv = player.get_inventory(defines.inventory.character_armor)
    if armor_inv and armor_inv.valid and not armor_inv.is_empty() then
        response.armor = armor_inv[1].name
    end

    -- Mining target (optional field)
    if player.mining_state and player.mining_state.mining then
        local target = player.mining_state.target
        if target and target.valid then
            response.mining_target = target.unit_number
        end
    end

    -- Selected entity (optional field)
    if player.selected and player.selected.valid then
        response.selected_entity = player.selected.unit_number
    end

    return {success = true, result = response}
end

-- Scan area for entities
function query.scan_area(params)
    local player_index = global.ai_agent.player_index or 1
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Get parameters
    local center = params.center or player.position
    local radius = params.radius or player.reach_distance
    local filters = params.filters or {}

    -- Validate radius
    local MAX_RADIUS = 100
    if radius > MAX_RADIUS then
        return {
            success = false,
            error = "InvalidRadius",
            message = string.format("Radius %d exceeds maximum %d", radius, MAX_RADIUS)
        }
    end

    -- Build search parameters
    local search_params = {
        position = center,
        radius = radius
    }

    -- Apply filters
    if filters.type then
        search_params.type = filters.type
    end

    if filters.name then
        search_params.name = filters.name
    end

    if filters.force then
        search_params.force = filters.force
    end

    -- Find entities
    local surface = player.surface
    local entities = surface.find_entities_filtered(search_params)

    -- Serialize results
    local result = {
        entities = {},
        area_scanned = {
            center = center,
            radius = radius,
            entity_count = #entities
        }
    }

    for _, entity in pairs(entities) do
        if entity.valid then
            local serialized = serialize_entity_detailed(entity)
            if serialized then
                table.insert(result.entities, serialized)
            end
        end
    end

    return {success = true, result = result}
end

-- Detailed entity serialization
function serialize_entity_detailed(entity)
    local data = {
        id = entity.unit_number,
        name = entity.name,
        type = entity.type,
        position = {x = entity.position.x, y = entity.position.y},
        direction = entity.direction,
        health = entity.health,
        max_health = entity.prototype.max_health,
        force = entity.force.name
    }

    -- Type-specific fields
    if entity.type == "assembling-machine" or entity.type == "furnace" then
        local recipe = entity.get_recipe()
        data.recipe = recipe and recipe.name or nil
        data.status = get_entity_status(entity)
        data.crafting_progress = entity.crafting_progress
        data.crafting_speed = entity.prototype.crafting_speed

        -- Inventory
        data.inventory = {
            input = util.serialize_inventory(entity.get_inventory(defines.inventory.assembling_machine_input)),
            output = util.serialize_inventory(entity.get_inventory(defines.inventory.assembling_machine_output))
        }
    end

    if entity.type == "mining-drill" then
        data.status = get_entity_status(entity)
        local target = entity.mining_target
        if target and target.valid then
            data.mining_target = target.name
        end
        data.mining_progress = entity.mining_progress
    end

    if entity.type == "resource" then
        data.amount = entity.amount
    end

    if entity.type == "container" or entity.type == "logistic-container" then
        data.inventory = {
            main = util.serialize_inventory(entity.get_inventory(defines.inventory.chest))
        }
    end

    if entity.type == "inserter" then
        data.status = get_entity_status(entity)
        local pickup = entity.pickup_target
        local drop = entity.drop_target
        if pickup and pickup.valid then
            data.pickup_target = pickup.unit_number
        end
        if drop and drop.valid then
            data.drop_target = drop.unit_number
        end
    end

    if entity.type == "transport-belt" or entity.type == "underground-belt" or entity.type == "splitter" then
        -- Belt entities have direction, already captured above
    end

    return data
end

-- Get entity working status
function get_entity_status(entity)
    if not entity.status then
        return nil
    end

    if entity.status == defines.entity_status.working then
        return "working"
    elseif entity.status == defines.entity_status.no_power then
        return "no-power"
    elseif entity.status == defines.entity_status.no_fuel then
        return "no-fuel"
    elseif entity.status == defines.entity_status.no_ingredients then
        return "no-input"
    elseif entity.status == defines.entity_status.full_output then
        return "output-full"
    elseif entity.status == defines.entity_status.disabled_by_control_behavior then
        return "disabled"
    elseif entity.status == defines.entity_status.disabled_by_script then
        return "disabled"
    else
        return "idle"
    end
end

-- Query handlers will be added in later stories:
-- - get_inventory
-- - get_crafting_queue
-- - get_research_progress
-- etc.

return query
