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
    local player_index = storage.ai_agent.player_index or 1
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
            main = {}
        },
        crafting_queue = {}
    }

    -- Get character stats (might not exist early game or if player died)
    if player.character and player.character.valid then
        response.health = player.character.health
        response.max_health = player.character.max_health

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

    -- Note: In Factorio 2.0, the quickbar is a UI shortcut bar, not an inventory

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
-- Results are capped at MAX_ENTITIES to avoid flooding the LLM context.
-- Entities are prioritized: player-placed buildings > resources > natural terrain.
function query.scan_area(params)
    local player_index = storage.ai_agent.player_index or 1
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Get parameters
    local center = params.center or player.position
    local radius = params.radius or 30
    local filters = params.filters or {}

    -- Clamp radius (soft cap at 50, no error -- just clamp)
    local MAX_RADIUS = 50
    if radius > MAX_RADIUS then
        radius = MAX_RADIUS
    end
    if radius <= 0 then
        radius = 30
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

    -- Categorize entities by priority for capping
    local MAX_ENTITIES = 200
    local total_found = #entities

    -- Separate into priority buckets
    local player_entities = {}  -- Buildings, machines, belts, inserters, etc.
    local resources = {}        -- Ore patches, resource nodes
    local natural = {}          -- Trees, rocks, fish, etc.

    -- Types considered "natural terrain" (low priority)
    local natural_types = {
        ["tree"] = true,
        ["simple-entity"] = true,  -- rocks, boulders
        ["fish"] = true,
        ["cliff"] = true,
        ["corpse"] = true,
        ["particle"] = true,
    }

    for _, entity in pairs(entities) do
        if entity.valid then
            if entity.type == "resource" then
                table.insert(resources, entity)
            elseif natural_types[entity.type] then
                table.insert(natural, entity)
            else
                table.insert(player_entities, entity)
            end
        end
    end

    -- Build the result list with priority: player_entities > resources > natural
    local selected = {}
    local remaining = MAX_ENTITIES

    -- First: all player-placed entities (most important)
    for _, entity in pairs(player_entities) do
        if remaining <= 0 then break end
        table.insert(selected, entity)
        remaining = remaining - 1
    end

    -- Second: resources (ore patches)
    for _, entity in pairs(resources) do
        if remaining <= 0 then break end
        table.insert(selected, entity)
        remaining = remaining - 1
    end

    -- Third: natural terrain (trees, rocks) -- often the bulk
    for _, entity in pairs(natural) do
        if remaining <= 0 then break end
        table.insert(selected, entity)
        remaining = remaining - 1
    end

    -- Serialize results
    local result = {
        entities = {},
        area_scanned = {
            center = center,
            radius = radius,
            entity_count = #selected,
            total_in_area = total_found,
            capped = total_found > MAX_ENTITIES
        }
    }

    for _, entity in pairs(selected) do
        local serialized = serialize_entity_detailed(entity)
        if serialized then
            table.insert(result.entities, serialized)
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
        max_health = entity.max_health,
        force = entity.force.name
    }

    -- Type-specific fields
    if entity.type == "assembling-machine" or entity.type == "furnace" then
        local recipe = entity.get_recipe()
        data.recipe = recipe and recipe.name or nil
        data.status = get_entity_status(entity)
        data.crafting_progress = entity.crafting_progress
        data.crafting_speed = entity.crafting_speed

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

-- Find nearest resource patch of a given type
function query.find_nearest_resource(params)
    local player_index = storage.ai_agent.player_index or 1
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Validate parameters
    if not params.resource_type then
        return {success = false, error = "InvalidParams", message = "Must provide resource_type"}
    end

    local origin = params.origin or player.position
    local max_distance = params.max_distance or 500
    local min_amount = params.min_amount or 1
    local surface = player.surface

    -- Search for resource entities in expanding radius
    local search_radius = math.min(max_distance, 200)  -- Start with smaller radius
    local resource_entities = surface.find_entities_filtered{
        position = origin,
        radius = search_radius,
        type = "resource",
        name = params.resource_type
    }

    -- If not found in initial radius, try full radius
    if #resource_entities == 0 and search_radius < max_distance then
        resource_entities = surface.find_entities_filtered{
            position = origin,
            radius = max_distance,
            type = "resource",
            name = params.resource_type
        }
    end

    if #resource_entities == 0 then
        return {
            success = true,
            result = {
                found = false,
                resource_type = params.resource_type
            }
        }
    end

    -- Group resources into patches (cluster nearby resources)
    -- Simple approach: find centroid and bounds of all found resources
    local total_amount = 0
    local min_x, min_y = math.huge, math.huge
    local max_x, max_y = -math.huge, -math.huge
    local sum_x, sum_y = 0, 0

    for _, entity in pairs(resource_entities) do
        if entity.valid then
            total_amount = total_amount + entity.amount
            sum_x = sum_x + entity.position.x
            sum_y = sum_y + entity.position.y
            min_x = math.min(min_x, entity.position.x)
            min_y = math.min(min_y, entity.position.y)
            max_x = math.max(max_x, entity.position.x)
            max_y = math.max(max_y, entity.position.y)
        end
    end

    local tile_count = #resource_entities
    local center_x = sum_x / tile_count
    local center_y = sum_y / tile_count
    local distance = util.calculate_distance(origin, {x = center_x, y = center_y})

    -- Skip if below minimum amount
    if total_amount < min_amount then
        return {
            success = true,
            result = {
                found = false,
                resource_type = params.resource_type
            }
        }
    end

    -- Determine richness
    local avg_per_tile = total_amount / tile_count
    local richness = "low"
    if avg_per_tile > 2000 then
        richness = "very-high"
    elseif avg_per_tile > 1000 then
        richness = "high"
    elseif avg_per_tile > 300 then
        richness = "medium"
    end

    return {
        success = true,
        result = {
            found = true,
            resource_type = params.resource_type,
            patch = {
                center = {x = center_x, y = center_y},
                distance = distance,
                total_amount = total_amount,
                tile_count = tile_count,
                richness = richness,
                bounding_box = {
                    left_top = {x = min_x, y = min_y},
                    right_bottom = {x = max_x, y = max_y}
                }
            }
        }
    }
end

-- Get production statistics for an item
function query.get_production_stats(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    if not params.item_name then
        return {success = false, error = "InvalidParams", message = "Must provide item_name"}
    end

    local force = player.force
    local item_name = params.item_name

    -- Get production and consumption stats from force statistics
    local item_production_stats = force.item_production_statistics
    local fluid_production_stats = force.fluid_production_statistics

    -- Try item stats first, then fluid
    local production_count = item_production_stats.get_input_count(item_name)
    local consumption_count = item_production_stats.get_output_count(item_name)

    if production_count == 0 and consumption_count == 0 then
        -- Try as fluid
        production_count = fluid_production_stats.get_input_count(item_name)
        consumption_count = fluid_production_stats.get_output_count(item_name)
    end

    -- Estimate rates from flow statistics (per 5 seconds by default)
    local flow_precision_index = 1  -- 5 second precision
    local production_flow = item_production_stats.get_flow_count{
        name = item_name,
        input = true,
        precision_index = flow_precision_index,
        count = false
    }
    local consumption_flow = item_production_stats.get_flow_count{
        name = item_name,
        input = false,
        precision_index = flow_precision_index,
        count = false
    }

    -- Count storage: scan nearby chests and machines
    local total_stored = 0
    local surface = player.surface
    local storage_entities = surface.find_entities_filtered{
        position = player.position,
        radius = 200,
        force = player.force
    }

    for _, entity in pairs(storage_entities) do
        if entity.valid then
            -- Check all possible inventories
            local invs_to_check = {
                defines.inventory.chest,
                defines.inventory.furnace_result,
                defines.inventory.furnace_source,
                defines.inventory.assembling_machine_input,
                defines.inventory.assembling_machine_output,
            }
            for _, inv_type in pairs(invs_to_check) do
                local inv = entity.get_inventory(inv_type)
                if inv and inv.valid then
                    total_stored = total_stored + inv.get_item_count(item_name)
                end
            end
        end
    end

    -- Determine trend
    local net_rate = production_flow - consumption_flow
    local trend = "stable"
    if net_rate > 0.1 then
        trend = "increasing"
    elseif net_rate < -0.1 then
        trend = "decreasing"
    end

    return {
        success = true,
        result = {
            item_name = item_name,
            production = {
                total = production_count,
                rate = production_flow
            },
            consumption = {
                total = consumption_count,
                rate = consumption_flow
            },
            net_rate = net_rate,
            current_storage = total_stored,
            trend = trend
        }
    }
end

-- Get research status - current research, completed, available
function query.get_research_status(params)
    local player_index = storage.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    local force = player.force
    local result = {
        current_research = nil,
        completed_research = {},
        available_research = {},
        research_queue = {}
    }

    -- Current research
    if force.current_research then
        local tech = force.current_research
        local progress = force.research_progress or 0

        -- Count science consumed vs required
        local required_science = {}
        local science_consumed = {}
        for _, ingredient in pairs(tech.research_unit_ingredients) do
            table.insert(required_science, {
                name = ingredient.name,
                count = ingredient.amount * tech.research_unit_count
            })
        end

        -- Count working and idle labs
        local labs_working = 0
        local labs_idle = 0
        local surface = player.surface
        local lab_entities = surface.find_entities_filtered{
            type = "lab",
            force = force
        }
        for _, lab in pairs(lab_entities) do
            if lab.valid then
                if lab.status == defines.entity_status.working then
                    labs_working = labs_working + 1
                else
                    labs_idle = labs_idle + 1
                end
            end
        end

        result.current_research = {
            name = tech.name,
            progress = progress,
            level = tech.level or 1,
            required_science = required_science,
            labs_working = labs_working,
            labs_idle = labs_idle
        }
    end

    -- Completed research
    for name, tech in pairs(force.technologies) do
        if tech.researched then
            table.insert(result.completed_research, name)
        end
    end

    -- Available research (not researched, prerequisites met)
    for name, tech in pairs(force.technologies) do
        if not tech.researched and tech.enabled then
            local prereqs_met = true
            local prerequisites = {}
            for _, prereq in pairs(tech.prerequisites) do
                table.insert(prerequisites, prereq.name)
                if not prereq.researched then
                    prereqs_met = false
                end
            end

            if prereqs_met then
                local required_science = {}
                for _, ingredient in pairs(tech.research_unit_ingredients) do
                    table.insert(required_science, {
                        name = ingredient.name,
                        count = ingredient.amount * tech.research_unit_count
                    })
                end

                -- Determine unlocks
                local unlocks = {}
                if tech.effects then
                    for _, effect in pairs(tech.effects) do
                        if effect.type == "unlock-recipe" then
                            table.insert(unlocks, effect.recipe)
                        end
                    end
                end

                table.insert(result.available_research, {
                    name = tech.name,
                    can_research = true,
                    required_science = required_science,
                    prerequisites = prerequisites,
                    unlocks = unlocks
                })
            end
        end
    end

    -- Research queue
    if force.research_queue then
        for _, tech in pairs(force.research_queue) do
            table.insert(result.research_queue, tech.name)
        end
    end

    return {success = true, result = result}
end

-- Scan area for obstacles (trees, rocks, cliffs)
function query.scan_obstacles(params)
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

    local obstacles = {}

    -- Trees
    local trees = surface.find_entities_filtered{
        area = area,
        type = "tree"
    }
    for _, tree in pairs(trees) do
        table.insert(obstacles, {
            entity_id = tree.unit_number,
            type = "tree",
            name = tree.name,
            position = {x = tree.position.x, y = tree.position.y},
            can_be_removed = true,
            health = tree.health or 0
        })
    end

    -- Rocks (simple-entity type with rock names)
    local rocks = surface.find_entities_filtered{
        area = area,
        name = {"rock-big", "rock-huge", "sand-rock-big"}
    }
    for _, rock in pairs(rocks) do
        table.insert(obstacles, {
            entity_id = rock.unit_number,
            type = "rock",
            name = rock.name,
            position = {x = rock.position.x, y = rock.position.y},
            can_be_removed = true,
            health = rock.health or 0
        })
    end

    -- Cliffs
    local cliffs = surface.find_entities_filtered{
        area = area,
        type = "cliff"
    }
    for _, cliff in pairs(cliffs) do
        table.insert(obstacles, {
            entity_id = cliff.unit_number,
            type = "cliff",
            name = cliff.name,
            position = {x = cliff.position.x, y = cliff.position.y},
            can_be_removed = false,
            health = 0
        })
    end

    return {
        success = true,
        result = {
            obstacles = obstacles,
            counts = {
                trees = #trees,
                rocks = #rocks,
                cliffs = #cliffs
            },
            total = #obstacles,
            center = {x = center_x, y = center_y},
            radius = radius
        }
    }
end

return query
