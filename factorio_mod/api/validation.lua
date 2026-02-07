-- api/validation.lua
-- Validation handlers for checking action feasibility

local util = require("lib.util")
local validation = {}

-- Check if an entity can be placed at a specific location
function validation.check_can_place(params)
    local player_index = storage.ai_agent.player_index or 1
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Validate parameters
    if not params.entity_name then
        return {success = false, error = "InvalidParams", message = "Must provide entity_name"}
    end

    local valid, error_msg = util.validate_position(params.position)
    if not valid then
        return {success = false, error = "InvalidPosition", message = error_msg}
    end

    -- Parse direction
    local direction = defines.direction.north
    local direction_str = params.direction or "north"
    local dir_map = {
        north = defines.direction.north,
        east = defines.direction.east,
        south = defines.direction.south,
        west = defines.direction.west
    }
    direction = dir_map[direction_str] or defines.direction.north

    local surface = player.surface
    local collisions = {}
    local warnings = {}

    -- Check if entity prototype exists
    local proto = prototypes.entity[params.entity_name]
    if not proto then
        return {
            success = true,
            result = {
                can_place = false,
                position = params.position,
                direction = direction_str,
                in_inventory = false,
                inventory_count = 0,
                in_reach = false,
                collisions = {},
                warnings = {},
                reason = string.format("Entity '%s' does not exist", params.entity_name)
            }
        }
    end

    -- Check player inventory
    local in_inventory = false
    local inventory_count = 0
    local main_inv = player.get_main_inventory()
    if main_inv and main_inv.valid then
        inventory_count = main_inv.get_item_count(params.entity_name)
        in_inventory = inventory_count > 0
    end

    -- Check reach distance
    local distance = util.calculate_distance(player.position, params.position)
    local in_reach = distance <= player.build_distance + 1

    -- Check if can place
    local can_place = surface.can_place_entity{
        name = params.entity_name,
        position = params.position,
        direction = direction,
        force = player.force
    }

    -- Check for existing entities at position (for collision info)
    if not can_place then
        local blocking = surface.find_entities_filtered{
            position = params.position,
            radius = 2
        }
        for _, entity in pairs(blocking) do
            if entity.valid then
                table.insert(collisions, string.format("%s at (%.1f, %.1f)",
                    entity.name, entity.position.x, entity.position.y))
            end
        end
    end

    -- Check for trees/rocks that would be removed
    local removable = surface.find_entities_filtered{
        position = params.position,
        radius = 2,
        type = {"tree", "simple-entity"}
    }
    for _, entity in pairs(removable) do
        if entity.valid then
            table.insert(warnings, string.format("Will remove %s at (%.1f, %.1f)",
                entity.name, entity.position.x, entity.position.y))
        end
    end

    -- Determine reason if can't place
    local reason = nil
    if not can_place then
        if #collisions > 0 then
            reason = "Position blocked by existing entities"
        else
            reason = "Position is not valid for this entity type"
        end
    elseif not in_inventory and (params.check_inventory == nil or params.check_inventory) then
        reason = string.format("Player does not have '%s' in inventory", params.entity_name)
    elseif not in_reach then
        reason = string.format("Position is %.1f tiles away, build distance is %.1f",
            distance, player.build_distance)
    end

    -- Overall can_place considers inventory and reach if check_inventory is true
    local final_can_place = can_place
    if params.check_inventory then
        final_can_place = can_place and in_inventory and in_reach
    end

    return {
        success = true,
        result = {
            can_place = final_can_place,
            position = params.position,
            direction = direction_str,
            in_inventory = in_inventory,
            inventory_count = inventory_count,
            in_reach = in_reach,
            collisions = collisions,
            warnings = warnings,
            reason = reason
        }
    }
end

return validation
