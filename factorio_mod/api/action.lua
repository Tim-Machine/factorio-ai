-- api/action.lua
-- Action handlers for commands that change game state

local util = require("lib.util")
local action = {}

-- Move player to a target position
function action.move_to(params)
    local player_index = storage.ai_agent.player_index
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
    local movement_id = storage.ai_agent.next_movement_id or 1
    storage.ai_agent.next_movement_id = movement_id + 1

    storage.ai_agent.active_movements = storage.ai_agent.active_movements or {}
    storage.ai_agent.active_movements[movement_id] = {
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

    if not storage.ai_agent.active_movements then
        return {success = false, error = "NoActiveMovements", message = "No active movements"}
    end

    local movement = storage.ai_agent.active_movements[movement_id]
    if not movement then
        return {success = false, error = "MovementNotFound", message = "Movement not found"}
    end

    return {success = true, result = movement}
end

-- Mine an entity (resource, tree, rock, building)
function action.mine_entity(params)
    local player_index = storage.ai_agent.player_index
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
        inv_before = util.contents_to_dict(main_inv.get_contents())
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
        local inv_after = util.contents_to_dict(main_inv_after.get_contents())
        for name, count in pairs(inv_after) do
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
    local player_index = storage.ai_agent.player_index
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
    local player_index = storage.ai_agent.player_index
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

-- Insert items from player inventory into an entity's inventory
function action.insert_item(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    if not player.character or not player.character.valid then
        return {success = false, error = "NoCharacter", message = "Player has no character (may need to respawn)"}
    end

    -- Find entity
    if not params.entity_id then
        return {success = false, error = "InvalidParams", message = "Must provide entity_id"}
    end

    if not params.items or #params.items == 0 then
        return {success = false, error = "InvalidParams", message = "Must provide items array"}
    end

    -- Find entity by unit_number
    local entity = nil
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

    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound", message = "Entity not found"}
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

    -- Determine target inventory using type-checking (not or-chaining)
    local inventory_type = params.inventory_type or "input"
    local target_inv = nil

    if inventory_type == "fuel" then
        target_inv = entity.get_fuel_inventory()
    elseif inventory_type == "input" then
        -- Type-specific input resolution
        if entity.type == "furnace" then
            target_inv = entity.get_inventory(defines.inventory.furnace_source)
        elseif entity.type == "assembling-machine" then
            target_inv = entity.get_inventory(defines.inventory.assembling_machine_input)
        elseif entity.type == "container" or entity.type == "logistic-container" then
            target_inv = entity.get_inventory(defines.inventory.chest)
        elseif entity.type == "mining-drill" then
            target_inv = entity.get_fuel_inventory()
        elseif entity.type == "lab" then
            target_inv = entity.get_inventory(defines.inventory.lab_input)
        end
    elseif inventory_type == "main" then
        target_inv = entity.get_inventory(defines.inventory.chest)
    else
        -- Auto-detect based on entity type
        if entity.type == "furnace" then
            target_inv = entity.get_fuel_inventory()
        elseif entity.type == "container" or entity.type == "logistic-container" then
            target_inv = entity.get_inventory(defines.inventory.chest)
        elseif entity.type == "assembling-machine" then
            target_inv = entity.get_inventory(defines.inventory.assembling_machine_input)
        elseif entity.type == "mining-drill" then
            target_inv = entity.get_fuel_inventory()
        end
    end

    if not target_inv or not target_inv.valid then
        return {success = false, error = "NoInventory", message = "Entity has no suitable inventory for type: " .. entity.type}
    end

    local player_inv = player.get_main_inventory()
    if not player_inv or not player_inv.valid then
        return {success = false, error = "NoPlayerInventory", message = "Player has no inventory"}
    end

    local items_inserted = {}
    local items_remaining = {}
    local inventory_full = false

    for _, item_req in pairs(params.items) do
        local item_name = item_req.name
        local item_count = item_req.count or 1

        -- Check player has items
        local player_has = player_inv.get_item_count(item_name)
        local to_insert = math.min(item_count, player_has)

        if to_insert > 0 then
            local inserted = target_inv.insert({name = item_name, count = to_insert})
            if inserted > 0 then
                player_inv.remove({name = item_name, count = inserted})
                table.insert(items_inserted, {name = item_name, count = inserted})
            end
            if inserted < to_insert then
                inventory_full = true
                table.insert(items_remaining, {name = item_name, count = to_insert - inserted})
            end
        else
            table.insert(items_remaining, {name = item_name, count = item_count})
        end
    end

    return {
        success = true,
        result = {
            entity_id = entity.unit_number,
            items_inserted = items_inserted,
            items_remaining = items_remaining,
            inventory_full = inventory_full
        }
    }
end

-- Take items from an entity's inventory to player inventory
function action.take_item(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    if not player.character or not player.character.valid then
        return {success = false, error = "NoCharacter", message = "Player has no character (may need to respawn)"}
    end

    if not params.entity_id then
        return {success = false, error = "InvalidParams", message = "Must provide entity_id"}
    end

    if not params.items or #params.items == 0 then
        return {success = false, error = "InvalidParams", message = "Must provide items array"}
    end

    -- Find entity by unit_number
    local entity = nil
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

    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound", message = "Entity not found"}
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

    -- Determine source inventory using type-checking (not or-chaining)
    local inventory_type = params.inventory_type or "output"
    local source_inv = nil

    if inventory_type == "output" then
        -- Type-specific output resolution
        if entity.type == "furnace" then
            source_inv = entity.get_inventory(defines.inventory.furnace_result)
        elseif entity.type == "assembling-machine" then
            source_inv = entity.get_inventory(defines.inventory.assembling_machine_output)
        elseif entity.type == "mining-drill" then
            source_inv = entity.get_inventory(defines.inventory.mining_drill_output)
        elseif entity.type == "container" or entity.type == "logistic-container" then
            source_inv = entity.get_inventory(defines.inventory.chest)
        elseif entity.type == "lab" then
            source_inv = entity.get_inventory(defines.inventory.lab_input)
        end
    elseif inventory_type == "main" then
        source_inv = entity.get_inventory(defines.inventory.chest)
    elseif inventory_type == "fuel" then
        source_inv = entity.get_fuel_inventory()
    else
        -- Auto-detect fallback (same type-checking approach)
        if entity.type == "furnace" then
            source_inv = entity.get_inventory(defines.inventory.furnace_result)
        elseif entity.type == "container" or entity.type == "logistic-container" then
            source_inv = entity.get_inventory(defines.inventory.chest)
        elseif entity.type == "assembling-machine" then
            source_inv = entity.get_inventory(defines.inventory.assembling_machine_output)
        elseif entity.type == "mining-drill" then
            source_inv = entity.get_inventory(defines.inventory.mining_drill_output)
        end
    end

    if not source_inv or not source_inv.valid then
        return {success = false, error = "NoInventory", message = "Entity has no suitable inventory"}
    end

    local player_inv = player.get_main_inventory()
    if not player_inv or not player_inv.valid then
        return {success = false, error = "NoPlayerInventory", message = "Player has no inventory"}
    end

    local items_taken = {}
    local items_remaining_in_entity = {}
    local player_inventory_full = false

    for _, item_req in pairs(params.items) do
        local item_name = item_req.name
        local item_count = item_req.count or 1

        -- Check entity has items
        local entity_has = source_inv.get_item_count(item_name)
        local to_take = math.min(item_count, entity_has)

        if to_take > 0 then
            local inserted = player_inv.insert({name = item_name, count = to_take})
            if inserted > 0 then
                source_inv.remove({name = item_name, count = inserted})
                table.insert(items_taken, {name = item_name, count = inserted})
            end
            if inserted < to_take then
                player_inventory_full = true
            end
            -- Report remaining in entity
            local remaining = source_inv.get_item_count(item_name)
            if remaining > 0 then
                table.insert(items_remaining_in_entity, {name = item_name, count = remaining})
            end
        end
    end

    return {
        success = true,
        result = {
            entity_id = entity.unit_number,
            items_taken = items_taken,
            items_remaining_in_entity = items_remaining_in_entity,
            player_inventory_full = player_inventory_full
        }
    }
end

-- Get entity inventory contents (for production monitoring)
function action.get_inventory(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    if not params.entity_id then
        return {success = false, error = "InvalidParams", message = "Must provide entity_id"}
    end

    -- Find entity by unit_number
    local entity = nil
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

    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound", message = "Entity not found"}
    end

    local inventories = {}

    -- Try all known inventory types
    local inv_types = {
        {name = "main", def = defines.inventory.chest},
        {name = "input", def = defines.inventory.furnace_source},
        {name = "output", def = defines.inventory.furnace_result},
        {name = "assembler_input", def = defines.inventory.assembling_machine_input},
        {name = "assembler_output", def = defines.inventory.assembling_machine_output},
    }

    for _, inv_type in pairs(inv_types) do
        local inv = entity.get_inventory(inv_type.def)
        if inv and inv.valid then
            local items = util.serialize_inventory(inv)
            if #items > 0 or inv_type.name == "main" then
                -- Count empty slots by iterating the inventory
                local used_slots = 0
                for i = 1, #inv do
                    if inv[i].valid_for_read then
                        used_slots = used_slots + 1
                    end
                end
                inventories[inv_type.name] = {
                    size = #inv,
                    items = items,
                    empty_slots = #inv - used_slots
                }
            end
        end
    end

    -- Fuel inventory
    local fuel_inv = entity.get_fuel_inventory()
    if fuel_inv and fuel_inv.valid then
        local items = util.serialize_inventory(fuel_inv)
        local used_slots = 0
        for i = 1, #fuel_inv do
            if fuel_inv[i].valid_for_read then
                used_slots = used_slots + 1
            end
        end
        inventories["fuel"] = {
            size = #fuel_inv,
            items = items,
            empty_slots = #fuel_inv - used_slots
        }
    end

    return {
        success = true,
        result = {
            entity_id = entity.unit_number,
            entity_name = entity.name,
            inventories = inventories
        }
    }
end

-- Set or change the recipe for a crafting machine (assembler/furnace/chemical plant)
function action.set_recipe(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    if not params.entity_id then
        return {success = false, error = "InvalidParams", message = "Must provide entity_id"}
    end

    if not params.recipe then
        return {success = false, error = "InvalidParams", message = "Must provide recipe name"}
    end

    -- Find entity by unit_number
    local entity = nil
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

    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound", message = "Entity not found"}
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

    -- Verify entity supports recipes
    if entity.type ~= "assembling-machine" and entity.type ~= "furnace" and entity.type ~= "chemical-plant" then
        return {
            success = false,
            error = "UnsupportedEntity",
            message = string.format("Entity type '%s' does not support recipe changes", entity.type)
        }
    end

    -- Get old recipe
    local old_recipe_obj = entity.get_recipe()
    local old_recipe = old_recipe_obj and old_recipe_obj.name or nil

    -- Check if recipe exists and is enabled
    local recipe_proto = player.force.recipes[params.recipe]
    if not recipe_proto then
        return {
            success = false,
            error = "RecipeNotFound",
            message = string.format("Recipe '%s' not found", params.recipe)
        }
    end

    if not recipe_proto.enabled then
        return {
            success = false,
            error = "RecipeNotUnlocked",
            message = string.format("Recipe '%s' is not unlocked", params.recipe)
        }
    end

    -- Collect items from current input/output before changing recipe
    local items_returned = {}
    local player_inv = player.get_main_inventory()

    -- Try to collect leftover items from the current recipe
    if old_recipe then
        local inv_types = {}
        if entity.type == "furnace" then
            table.insert(inv_types, defines.inventory.furnace_source)
            table.insert(inv_types, defines.inventory.furnace_result)
        elseif entity.type == "assembling-machine" then
            table.insert(inv_types, defines.inventory.assembling_machine_input)
            table.insert(inv_types, defines.inventory.assembling_machine_output)
        end

        for _, inv_def in pairs(inv_types) do
            local inv = entity.get_inventory(inv_def)
            if inv and inv.valid then
                local contents_dict = util.contents_to_dict(inv.get_contents())
                for item_name, count in pairs(contents_dict) do
                    if player_inv and player_inv.valid then
                        local inserted = player_inv.insert({name = item_name, count = count})
                        if inserted > 0 then
                            inv.remove({name = item_name, count = inserted})
                            table.insert(items_returned, {name = item_name, count = inserted})
                        end
                    end
                end
            end
        end
    end

    -- Set the new recipe
    local success_set = pcall(function()
        entity.set_recipe(params.recipe)
    end)

    if not success_set then
        return {
            success = false,
            error = "SetRecipeFailed",
            message = string.format("Failed to set recipe '%s' on entity", params.recipe)
        }
    end

    return {
        success = true,
        result = {
            entity_id = entity.unit_number,
            old_recipe = old_recipe,
            new_recipe = params.recipe,
            items_returned = items_returned
        }
    }
end

-- Rotate an entity to change its direction
function action.rotate_entity(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    if not params.entity_id then
        return {success = false, error = "InvalidParams", message = "Must provide entity_id"}
    end

    -- Find entity by unit_number
    local entity = nil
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

    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound", message = "Entity not found"}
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

    local old_direction = entity.direction

    -- Determine new direction
    if params.direction then
        local dir_map = {
            north = defines.direction.north,
            east = defines.direction.east,
            south = defines.direction.south,
            west = defines.direction.west
        }
        local new_dir = dir_map[params.direction]
        if new_dir then
            entity.direction = new_dir
        else
            return {success = false, error = "InvalidDirection", message = "Direction must be north, east, south, or west"}
        end
    elseif params.reverse then
        -- For underground belts/pipes, toggle type
        if entity.type == "underground-belt" then
            if entity.belt_to_ground_type == "input" then
                entity.belt_to_ground_type = "output"
            else
                entity.belt_to_ground_type = "input"
            end
        else
            -- Rotate 180 degrees (Factorio 2.0: 16 directions, so +8 = 180°)
            entity.direction = (entity.direction + 8) % 16
        end
    else
        -- Rotate clockwise 90° (Factorio 2.0: 16 directions, so +4 = 90°)
        entity.direction = (entity.direction + 4) % 16
    end

    -- Map direction number back to string
    local dir_names = {
        [defines.direction.north] = "north",
        [defines.direction.east] = "east",
        [defines.direction.south] = "south",
        [defines.direction.west] = "west",
    }

    return {
        success = true,
        result = {
            entity_id = entity.unit_number,
            old_direction = dir_names[old_direction] or tostring(old_direction),
            new_direction = dir_names[entity.direction] or tostring(entity.direction)
        }
    }
end

-- Start researching a technology
function action.start_research(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    if not params.technology then
        return {success = false, error = "InvalidParams", message = "Must provide technology name"}
    end

    local force = player.force
    local tech_name = params.technology

    -- Check technology exists
    local tech = force.technologies[tech_name]
    if not tech then
        return {
            success = false,
            error = "TechNotFound",
            message = string.format("Technology '%s' not found", tech_name)
        }
    end

    -- Check if already researched
    if tech.researched then
        return {
            success = true,
            result = {
                technology = tech_name,
                prerequisites_met = true,
                already_researched = true,
                started = false
            }
        }
    end

    -- Check prerequisites
    local prerequisites_met = true
    local missing_prereqs = {}
    for _, prereq in pairs(tech.prerequisites) do
        if not prereq.researched then
            prerequisites_met = false
            table.insert(missing_prereqs, prereq.name)
        end
    end

    if not prerequisites_met then
        return {
            success = false,
            error = "PrerequisitesNotMet",
            message = string.format("Missing prerequisites: %s", table.concat(missing_prereqs, ", "))
        }
    end

    -- Start research
    force.current_research = tech

    return {
        success = true,
        result = {
            technology = tech_name,
            prerequisites_met = true,
            already_researched = false,
            started = true
        }
    }
end

-- Clear all removable obstacles (trees, rocks) in an area. Skips cliffs.
function action.clear_obstacles(params)
    local player_index = storage.ai_agent.player_index or 1
    local player = game.players[player_index]

    if not player or not player.valid then
        return {
            success = false,
            error = "PlayerNotFound",
            message = "Player not found or invalid"
        }
    end

    local surface = player.surface
    local center_x = params.center and params.center.x or player.position.x
    local center_y = params.center and params.center.y or player.position.y
    local radius = params.radius or 30

    -- Clamp radius
    if radius > 100 then radius = 100 end
    if radius <= 0 then radius = 30 end

    local area = {
        {center_x - radius, center_y - radius},
        {center_x + radius, center_y + radius}
    }

    local cleared = {}
    local failed = {}
    local skipped = {}

    -- Find removable obstacles (trees and rocks)
    local trees = surface.find_entities_filtered{
        area = area,
        type = "tree",
        name = {
            "tree-01",
            "tree-02",
            "tree-02-red",
            "tree-03",
            "tree-04",
            "tree-05",
            "tree-06",
            "tree-06-brown",
            "tree-07",
            "tree-08",
            "tree-08-brown",
            "tree-08-red",
            "tree-09",
            "tree-09-brown",
            "tree-09-red"
        }
    }
    local rocks = surface.find_entities_filtered{
        area = area,
        name = {"big-rock", "huge-rock", "big-sand-rock"}
    }

    -- Combine into a single list
    local to_clear = {}
    for _, tree in pairs(trees) do table.insert(to_clear, tree) end
    for _, rock in pairs(rocks) do table.insert(to_clear, rock) end

    -- Mine each obstacle
    for _, entity in pairs(to_clear) do
        if entity.valid then
            local mine_success = player.mine_entity(entity, true)
            if mine_success then
                table.insert(cleared, {
                    entity_id = entity.unit_number,
                    type = entity.type == "tree" and "tree" or "rock",
                    name = entity.name,
                    position = {x = entity.position.x, y = entity.position.y}
                })
            else
                table.insert(failed, {
                    entity_id = entity.unit_number,
                    type = entity.type == "tree" and "tree" or "rock",
                    name = entity.name,
                    position = {x = entity.position.x, y = entity.position.y},
                    reason = "Mining failed"
                })
            end
        end
    end

    -- Report cliffs as skipped
    local cliffs = surface.find_entities_filtered{
        area = area,
        type = "cliff"
    }
    for _, cliff in pairs(cliffs) do
        table.insert(skipped, {
            entity_id = cliff.unit_number,
            type = "cliff",
            name = cliff.name,
            position = {x = cliff.position.x, y = cliff.position.y},
            reason = "Requires cliff explosives"
        })
    end

    return {
        success = true,
        result = {
            cleared = cleared,
            failed = failed,
            skipped = skipped,
            counts = {
                cleared = #cleared,
                failed = #failed,
                skipped = #skipped
            }
        }
    }
end

return action
