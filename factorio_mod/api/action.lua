-- api/action.lua
-- Action handlers for commands that change game state

local util = require("lib.util")
local action = {}

-- Move player to a target position
function action.move_to(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Validate parameters
    local valid, error_msg = util.validate_position(params.position)
    if not valid then
        return {success = false, error = "InvalidPosition", message = error_msg}
    end

    local target = params.position
    local radius = params.radius or 0.5
    local timeout = params.timeout or 30  -- seconds

    -- Check if already at target
    local distance = util.calculate_distance(player.position, target)
    if distance <= radius then
        return {
            success = true,
            result = {
                status = "completed",
                final_position = {x = player.position.x, y = player.position.y},
                distance_traveled = 0,
                time_taken = 0,
                path_blocked = false
            }
        }
    end

    -- Check if target is reachable (rough check for water)
    local surface = player.surface
    local tiles = surface.find_tiles_filtered{
        position = target,
        radius = 1,
        name = {"water", "deepwater"}
    }

    if #tiles > 0 then
        return {
            success = false,
            error = "PathBlocked",
            message = "Target position is in water"
        }
    end

    -- Start movement
    local movement_id = global.ai_agent.next_movement_id or 1
    global.ai_agent.next_movement_id = movement_id + 1

    global.ai_agent.active_movements = global.ai_agent.active_movements or {}
    global.ai_agent.active_movements[movement_id] = {
        player_index = player_index,
        target = target,
        radius = radius,
        started_at = game.tick,
        start_position = {x = player.position.x, y = player.position.y},
        timeout_ticks = timeout * 60,
        status = "moving"
    }

    -- Set player walking state
    local direction = util.calculate_direction(player.position, target)
    player.walking_state = {
        walking = true,
        direction = direction
    }

    return {
        success = true,
        result = {
            status = "moving",
            movement_id = movement_id,
            estimated_time = distance / 5.5  -- Player speed ~5.5 tiles/s
        }
    }
end

-- Check movement status (query handler)
function action.get_movement_status(params)
    local movement_id = params.movement_id

    if not global.ai_agent.active_movements then
        return {success = false, error = "NoActiveMovements", message = "No active movements"}
    end

    local movement = global.ai_agent.active_movements[movement_id]
    if not movement then
        return {success = false, error = "MovementNotFound", message = "Movement not found"}
    end

    return {success = true, result = movement}
end

-- Mine an entity (resource, tree, rock, building)
function action.mine_entity(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Find entity by ID or position
    local entity = nil

    if params.entity_id then
        -- Find by unit_number - scan nearby entities
        local surface = player.surface
        local entities = surface.find_entities_filtered{
            position = player.position,
            radius = 100
        }
        for _, e in pairs(entities) do
            if e.valid and e.unit_number == params.entity_id then
                entity = e
                break
            end
        end
    elseif params.position then
        local valid, error_msg = util.validate_position(params.position)
        if not valid then
            return {success = false, error = "InvalidPosition", message = error_msg}
        end
        -- Find entity at position
        local surface = player.surface
        local entities = surface.find_entities_filtered{
            position = params.position,
            radius = 0.5
        }
        if #entities > 0 then
            entity = entities[1]
        end
    else
        return {success = false, error = "InvalidParams", message = "Must provide entity_id or position"}
    end

    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound", message = "Entity not found"}
    end

    -- Check if entity is minable
    if not entity.minable then
        return {success = false, error = "NotMinable", message = "Entity is not minable"}
    end

    -- Check reach distance
    local distance = util.calculate_distance(player.position, entity.position)
    if distance > player.reach_distance + 1 then
        return {
            success = false,
            error = "OutOfReach",
            message = string.format("Entity is %.1f tiles away, reach is %.1f", distance, player.reach_distance)
        }
    end

    -- Get entity info before mining
    local entity_name = entity.name
    local entity_type = entity.type
    local entity_position = {x = entity.position.x, y = entity.position.y}

    -- Get player inventory before mining
    local inv_before = {}
    local main_inv = player.get_main_inventory()
    if main_inv and main_inv.valid then
        local contents = main_inv.get_contents()
        for name, count in pairs(contents) do
            inv_before[name] = count
        end
    end

    -- Mine the entity
    local mine_success = player.mine_entity(entity, true)

    if not mine_success then
        return {
            success = false,
            error = "MineFailed",
            message = "Failed to mine entity (inventory full or entity cannot be mined)"
        }
    end

    -- Calculate items received by comparing inventory
    local items_received = {}
    local main_inv_after = player.get_main_inventory()
    if main_inv_after and main_inv_after.valid then
        local contents = main_inv_after.get_contents()
        for name, count in pairs(contents) do
            local before_count = inv_before[name] or 0
            if count > before_count then
                table.insert(items_received, {name = name, count = count - before_count})
            end
        end
    end

    return {
        success = true,
        result = {
            entity_mined = entity_name,
            entity_type = entity_type,
            position = entity_position,
            items_received = items_received,
            entity_destroyed = true
        }
    }
end

-- Place an entity (building, belt, inserter, etc.)
function action.place_entity(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Validate parameters
    if not params.name then
        return {success = false, error = "InvalidParams", message = "Must provide entity name"}
    end

    local valid, error_msg = util.validate_position(params.position)
    if not valid then
        return {success = false, error = "InvalidPosition", message = error_msg}
    end

    -- Parse direction
    local direction = defines.direction.north
    if params.direction then
        local dir_map = {
            north = defines.direction.north,
            east = defines.direction.east,
            south = defines.direction.south,
            west = defines.direction.west
        }
        direction = dir_map[params.direction] or defines.direction.north
    end

    -- Check if player has the item in inventory
    local main_inv = player.get_main_inventory()
    if not main_inv or not main_inv.valid then
        return {success = false, error = "NoInventory", message = "Player has no inventory"}
    end

    local item_count = main_inv.get_item_count(params.name)
    if item_count < 1 then
        return {
            success = false,
            error = "NoItem",
            message = string.format("Player does not have '%s' in inventory (has %d)", params.name, item_count)
        }
    end

    -- Check reach distance
    local distance = util.calculate_distance(player.position, params.position)
    if distance > player.build_distance + 1 then
        return {
            success = false,
            error = "OutOfReach",
            message = string.format("Position is %.1f tiles away, build distance is %.1f", distance, player.build_distance)
        }
    end

    -- Check if can place
    local surface = player.surface
    local can_place = surface.can_place_entity{
        name = params.name,
        position = params.position,
        direction = direction,
        force = player.force
    }

    if not can_place then
        return {
            success = false,
            error = "CannotPlace",
            message = string.format("Cannot place '%s' at (%.1f, %.1f) - position blocked or invalid",
                params.name, params.position.x, params.position.y)
        }
    end

    -- Place the entity
    local entity = surface.create_entity{
        name = params.name,
        position = params.position,
        direction = direction,
        force = player.force,
        player = player
    }

    if not entity or not entity.valid then
        return {success = false, error = "PlaceFailed", message = "Failed to create entity"}
    end

    -- Remove item from inventory
    main_inv.remove({name = params.name, count = 1})

    -- Set recipe if provided (for assembling machines)
    if params.recipe then
        if entity.type == "assembling-machine" or entity.type == "furnace" then
            local recipe_set = pcall(function()
                entity.set_recipe(params.recipe)
            end)
            if not recipe_set then
                -- Recipe set failed, but entity is placed
            end
        end
    end

    return {
        success = true,
        result = {
            entity_id = entity.unit_number,
            name = entity.name,
            type = entity.type,
            position = {x = entity.position.x, y = entity.position.y},
            direction = params.direction or "north",
            item_consumed = true
        }
    }
end

-- Craft items using player's crafting queue
function action.craft_item(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Validate parameters
    if not params.recipe then
        return {success = false, error = "InvalidParams", message = "Must provide recipe name"}
    end

    local count = params.count or 1
    if count < 1 then
        return {success = false, error = "InvalidParams", message = "Count must be at least 1"}
    end

    -- Check if recipe exists and is enabled
    local recipe = player.force.recipes[params.recipe]
    if not recipe then
        return {
            success = false,
            error = "RecipeNotFound",
            message = string.format("Recipe '%s' not found", params.recipe)
        }
    end

    if not recipe.enabled then
        return {
            success = false,
            error = "RecipeNotUnlocked",
            message = string.format("Recipe '%s' is not unlocked", params.recipe)
        }
    end

    -- Check ingredients availability
    local main_inv = player.get_main_inventory()
    if not main_inv or not main_inv.valid then
        return {success = false, error = "NoInventory", message = "Player has no inventory"}
    end

    local missing_ingredients = {}
    local ingredients_info = {}
    local max_craftable = count

    for _, ingredient in pairs(recipe.ingredients) do
        local available = main_inv.get_item_count(ingredient.name)
        local needed = ingredient.amount * count

        table.insert(ingredients_info, {
            name = ingredient.name,
            required = needed,
            available = available
        })

        if available < needed then
            local can_make = math.floor(available / ingredient.amount)
            if can_make < max_craftable then
                max_craftable = can_make
            end
            table.insert(missing_ingredients, {
                name = ingredient.name,
                required = needed,
                available = available,
                short = needed - available
            })
        end
    end

    if max_craftable < 1 then
        return {
            success = true,
            result = {
                recipe = params.recipe,
                count_queued = 0,
                can_craft = false,
                max_craftable = 0,
                missing_ingredients = missing_ingredients,
                ingredients_available = ingredients_info
            }
        }
    end

    -- Actually craft (begin_crafting returns count actually queued)
    local actual_count = math.min(count, max_craftable)
    local crafted = player.begin_crafting{recipe = params.recipe, count = actual_count}

    -- Get crafting time
    local crafting_time = recipe.energy * actual_count

    return {
        success = true,
        result = {
            recipe = params.recipe,
            count_queued = crafted,
            can_craft = true,
            max_craftable = max_craftable,
            crafting_time = crafting_time,
            missing_ingredients = missing_ingredients,
            ingredients_available = ingredients_info
        }
    }
end

return action
