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

-- Action handlers will be added in later stories:
-- - craft_item
-- - mine_entity
-- - place_entity
-- - set_recipe
-- etc.

return action
