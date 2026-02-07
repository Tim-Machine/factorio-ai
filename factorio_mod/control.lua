-- control.lua
-- Main entry point for Factorio AI Agent mod

-- Load modules
local util = require("lib.util")
local config = require("config")
local query_handlers = require("api.query")
local action_handlers = require("api.action")
local knowledge_handlers = require("api.knowledge")
local validation_handlers = require("api.validation")

-- GUI modules
local gui_state = require("gui.state")
local gui_main = require("gui.main")
local gui_events = require("gui.events")

-- Initialize storage state (persists across saves)
script.on_init(function()
    util.log("Factorio AI Agent mod initializing...")

    storage.ai_agent = {
        enabled = false,
        player_index = 1,
        version = "0.1.0",
        initialized_at = game.tick,
        request_count = 0,
        paused = false,
    }

    -- Initialize GUI state
    gui_state.initialize()

    util.log("Initialization complete")
end)

-- Load existing state
script.on_load(function()
    util.log("Factorio AI Agent mod loaded")
end)

-- Player joined: create GUI if needed
script.on_event(defines.events.on_player_joined_game, function(event)
    local player = game.players[event.player_index]
    if player and player.valid then
        gui_state.ensure()
        local prefs = gui_state.get_player_prefs(player.index)
        if prefs.visible then
            gui_main.create(player)
        end
    end
end)

-- Configuration changes
script.on_configuration_changed(function(data)
    util.log("Configuration changed, mod version: " .. storage.ai_agent.version)

    -- Ensure GUI state exists after configuration changes
    gui_state.ensure()

    -- Handle version migrations if needed
    if data.mod_changes and data.mod_changes["factorio-ai-agent"] then
        local old_version = data.mod_changes["factorio-ai-agent"].old_version
        local new_version = data.mod_changes["factorio-ai-agent"].new_version
        util.log(string.format("Migrating from %s to %s", old_version or "none", new_version))
    end

    -- Rebuild GUIs after config change
    gui_main.create_all()
end)

-- Periodic tick (every second)
script.on_nth_tick(60, function(event)
    if storage.ai_agent.enabled then
        -- API requests are processed via RCON remote interface
        -- No periodic processing needed
    end
end)

-- GUI update tick (every 30 ticks = ~0.5 seconds)
script.on_nth_tick(30, function(event)
    gui_main.update_all()
end)

-- Hotkey handler (Shift+A toggle)
script.on_event("ai-toggle-gui", function(event)
    gui_events.on_toggle_gui(event)
end)

-- GUI click handler
script.on_event(defines.events.on_gui_click, function(event)
    gui_events.on_gui_click(event)
end)

-- GUI dropdown selection handler
script.on_event(defines.events.on_gui_selection_state_changed, function(event)
    gui_events.on_gui_selection_state_changed(event)
end)

-- Movement update tick (every 10 ticks, ~6 times per second)
script.on_nth_tick(10, function(event)
    if not storage.ai_agent.active_movements then return end

    for movement_id, movement in pairs(storage.ai_agent.active_movements) do
        local player = game.players[movement.player_index]

        if player and player.valid then
            local distance = util.calculate_distance(player.position, movement.target)
            local ticks_elapsed = game.tick - movement.started_at

            -- Check if reached target
            if distance <= movement.radius then
                movement.status = "completed"
                movement.final_position = {x = player.position.x, y = player.position.y}
                movement.distance_traveled = util.calculate_distance(
                    movement.start_position,
                    movement.final_position
                )
                movement.time_taken = ticks_elapsed / 60.0
                movement.path_blocked = false
                player.walking_state = {walking = false}

            -- Check if timeout
            elseif ticks_elapsed > movement.timeout_ticks then
                movement.status = "timeout"
                movement.final_position = {x = player.position.x, y = player.position.y}
                movement.distance_traveled = util.calculate_distance(
                    movement.start_position,
                    movement.final_position
                )
                movement.time_taken = ticks_elapsed / 60.0
                movement.path_blocked = false
                player.walking_state = {walking = false}

            else
                -- Still moving, update direction
                local direction = util.calculate_direction(player.position, movement.target)
                player.walking_state = {
                    walking = true,
                    direction = direction
                }
            end
        end
    end

    -- Clean up completed movements (after 60 seconds)
    for movement_id, movement in pairs(storage.ai_agent.active_movements) do
        if movement.status ~= "moving" then
            local ticks_since_completion = game.tick - (movement.started_at + (movement.time_taken or 0) * 60)
            if ticks_since_completion > 3600 then  -- 60 seconds
                storage.ai_agent.active_movements[movement_id] = nil
            end
        end
    end
end)

-- ============================================================================
-- API Handler (Story 1-4)
-- ============================================================================

local api = {}

function api.handle_request(request_json)
    local success, request = pcall(helpers.json_to_table, request_json)

    if not success then
        return helpers.table_to_json({
            success = false,
            error = "Invalid JSON",
            message = request  -- Error message
        })
    end

    -- Validate request structure
    if not request.endpoint or not request.params then
        return helpers.table_to_json({
            success = false,
            error = "Invalid request structure",
            message = "Request must have 'endpoint' and 'params' fields"
        })
    end

    -- Parse endpoint (e.g., "query/get_player_info")
    local parts = {}
    for part in string.gmatch(request.endpoint, "[^/]+") do
        table.insert(parts, part)
    end

    if #parts ~= 2 then
        return helpers.table_to_json({
            success = false,
            error = "Invalid endpoint format",
            message = "Endpoint must be in format 'category/tool_name'"
        })
    end

    local category = parts[1]  -- "query", "action", "knowledge"
    local tool_name = parts[2]  -- "get_player_info", "scan_area", etc.

    -- Route to handler
    local handler
    if category == "query" then
        handler = query_handlers[tool_name]
    elseif category == "action" then
        handler = action_handlers[tool_name]
    elseif category == "knowledge" then
        handler = knowledge_handlers[tool_name]
    elseif category == "validation" then
        handler = validation_handlers[tool_name]
    else
        return helpers.table_to_json({
            success = false,
            error = "Unknown category",
            message = "Category must be query, action, knowledge, or validation"
        })
    end

    if not handler then
        return helpers.table_to_json({
            success = false,
            error = "Unknown tool",
            message = string.format("Tool %s not found in category %s", tool_name, category)
        })
    end

    -- Execute handler
    local handler_success, result = pcall(handler, request.params)

    if not handler_success then
        util.log("Handler error: " .. tostring(result), "ERROR")
        return helpers.table_to_json({
            success = false,
            error = "HandlerError",
            message = tostring(result)
        })
    end

    -- Increment request counter
    storage.ai_agent.request_count = storage.ai_agent.request_count + 1

    -- Log request if debug mode is enabled
    if config.debug_mode then
        util.log(string.format("API request: %s (params: %d fields)",
            request.endpoint,
            util.table_size(request.params or {})))
    end

    -- Return result
    return helpers.table_to_json(result)
end

-- Register remote interface (RCON access point)
remote.add_interface("ai_agent", {
    -- Execute API request
    execute = function(request_json)
        return api.handle_request(request_json)
    end,

    -- Health check
    health = function()
        return helpers.table_to_json({
            success = true,
            status = "healthy",
            version = storage.ai_agent.version,
            tick = game.tick,
            enabled = storage.ai_agent.enabled,
            request_count = storage.ai_agent.request_count
        })
    end,

    -- GUI: Update status display (called by agent server via RCON)
    update_status = function(json_str)
        gui_state.ensure()
        local success, data = pcall(helpers.json_to_table, json_str)
        if not success or not data then
            return helpers.table_to_json({success = false, error = "Invalid JSON"})
        end

        local gs = storage.ai_agent.gui_state
        if data.status then gs.status = data.status end
        if data.current_action then gs.current_action = data.current_action end
        if data.current_goal then gs.current_goal = data.current_goal end
        if data.api_connected ~= nil then gs.api_connected = data.api_connected end
        gs.last_decision_tick = game.tick

        return helpers.table_to_json({success = true})
    end,

    -- GUI: Update action queue (called by agent server via RCON)
    update_action_queue = function(json_str)
        gui_state.ensure()
        local success, data = pcall(helpers.json_to_table, json_str)
        if not success or not data then
            return helpers.table_to_json({success = false, error = "Invalid JSON"})
        end

        if data.queue then
            storage.ai_agent.action_queue = data.queue
        end

        return helpers.table_to_json({success = true})
    end,

    -- GUI: Log a decision (called by agent server via RCON)
    log_decision = function(json_str)
        gui_state.ensure()
        local success, data = pcall(helpers.json_to_table, json_str)
        if not success or not data then
            return helpers.table_to_json({success = false, error = "Invalid JSON"})
        end

        data.tick = game.tick
        gui_state.add_decision(data)

        return helpers.table_to_json({success = true})
    end,

    -- GUI: Add an alert (called by agent server via RCON)
    add_alert = function(json_str)
        gui_state.ensure()
        local success, data = pcall(helpers.json_to_table, json_str)
        if not success or not data then
            return helpers.table_to_json({success = false, error = "Invalid JSON"})
        end

        data.tick = game.tick
        gui_state.add_alert(data)

        return helpers.table_to_json({success = true})
    end,

    -- GUI: Get GUI control state (agent server reads pause/stop/speed settings)
    get_gui_state = function()
        gui_state.ensure()
        return helpers.table_to_json({
            success = true,
            result = {
                enabled = storage.ai_agent.enabled,
                paused = storage.ai_agent.paused or false,
                decision_interval = storage.ai_agent.gui_state and storage.ai_agent.gui_state.decision_interval or 5,
                status = storage.ai_agent.gui_state and storage.ai_agent.gui_state.status or "disconnected",
            }
        })
    end,

    -- GUI: Set agent control state (from GUI actions, also callable via RCON)
    set_agent_control = function(json_str)
        gui_state.ensure()
        local success, data = pcall(helpers.json_to_table, json_str)
        if not success or not data then
            return helpers.table_to_json({success = false, error = "Invalid JSON"})
        end

        if data.enabled ~= nil then
            storage.ai_agent.enabled = data.enabled
        end
        if data.paused ~= nil then
            storage.ai_agent.paused = data.paused
        end
        if data.decision_interval then
            if storage.ai_agent.gui_state then
                storage.ai_agent.gui_state.decision_interval = data.decision_interval
            end
        end

        return helpers.table_to_json({success = true})
    end,
})

-- Health check command
commands.add_command("ai-health", "Check API health", function(cmd)
    local result = remote.call("ai_agent", "health")
    game.players[cmd.player_index].print(result)
end)

-- Debug commands
commands.add_command("ai-status", "Show AI agent status", function(cmd)
    local player = game.players[cmd.player_index]

    if not storage.ai_agent then
        player.print("AI Agent: Not initialized")
        return
    end

    player.print(string.format(
        "=== AI Agent Status ===\n" ..
        "Enabled: %s\n" ..
        "Version: %s\n" ..
        "Requests Processed: %d\n" ..
        "Uptime: %d ticks",
        tostring(storage.ai_agent.enabled),
        storage.ai_agent.version,
        storage.ai_agent.request_count,
        game.tick - storage.ai_agent.initialized_at
    ))
end)

commands.add_command("ai-enable", "Enable AI agent control", function(cmd)
    storage.ai_agent.enabled = true
    game.players[cmd.player_index].print("AI Agent: Enabled")
end)

commands.add_command("ai-disable", "Disable AI agent control", function(cmd)
    storage.ai_agent.enabled = false
    game.players[cmd.player_index].print("AI Agent: Disabled")
end)

-- Test get_player_info command
commands.add_command("ai-test-player-info", "Test get_player_info tool", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "query/get_player_info",
        params = {}
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Player Info Result ===")
    player.print(result)
end)

-- Test move_to command
commands.add_command("ai-test-move", "Test move_to action (moves 10 tiles north)", function(cmd)
    local player = game.players[cmd.player_index]
    local target_x = player.position.x
    local target_y = player.position.y - 10  -- North is negative Y

    local request = helpers.table_to_json({
        endpoint = "action/move_to",
        params = {
            position = {x = target_x, y = target_y},
            radius = 1.0,
            timeout = 10
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Move To Result ===")
    player.print(result)
end)

-- Test mine_entity command (mines nearest entity)
commands.add_command("ai-test-mine", "Test mine_entity action (mines nearest resource/tree)", function(cmd)
    local player = game.players[cmd.player_index]

    -- Find nearest minable entity
    local entities = player.surface.find_entities_filtered{
        position = player.position,
        radius = player.reach_distance,
        limit = 1
    }

    if #entities == 0 then
        player.print("No entities in reach to mine")
        return
    end

    local target = entities[1]
    player.print(string.format("Mining: %s (id: %s)", target.name, tostring(target.unit_number)))

    local request = helpers.table_to_json({
        endpoint = "action/mine_entity",
        params = {
            position = {x = target.position.x, y = target.position.y}
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Mine Entity Result ===")
    player.print(result)
end)

-- Test craft_item command
commands.add_command("ai-test-craft", "Test craft_item action (crafts 1 wooden chest)", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "action/craft_item",
        params = {
            recipe = "wooden-chest",
            count = 1
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Craft Item Result ===")
    player.print(result)
end)

-- Test place_entity command
commands.add_command("ai-test-place", "Test place_entity action (places wooden chest 2 tiles east)", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "action/place_entity",
        params = {
            name = "wooden-chest",
            position = {x = player.position.x + 2, y = player.position.y}
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Place Entity Result ===")
    player.print(result)
end)

-- Test find_nearest_resource command
commands.add_command("ai-test-find-resource", "Test find_nearest_resource (finds iron ore)", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "query/find_nearest_resource",
        params = {
            resource_type = "iron-ore",
            max_distance = 200
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Find Resource Result ===")
    player.print(result)
end)

-- Test get_recipe command
commands.add_command("ai-test-recipe", "Test get_recipe knowledge tool", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "knowledge/get_recipe",
        params = {
            recipe_name = "iron-gear-wheel"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Get Recipe Result ===")
    player.print(result)
end)

-- Test insert_item command
commands.add_command("ai-test-insert", "Test insert_item action (inserts coal into nearest entity)", function(cmd)
    local player = game.players[cmd.player_index]

    -- Find nearest entity with inventory
    local entities = player.surface.find_entities_filtered{
        position = player.position,
        radius = player.reach_distance,
        force = player.force,
        limit = 5
    }

    local target = nil
    for _, e in pairs(entities) do
        if e.valid and e.unit_number and (e.type == "furnace" or e.type == "container" or e.type == "mining-drill") then
            target = e
            break
        end
    end

    if not target then
        player.print("No suitable entity in reach to insert into")
        return
    end

    player.print(string.format("Inserting coal into: %s (id: %d)", target.name, target.unit_number))

    local request = helpers.table_to_json({
        endpoint = "action/insert_item",
        params = {
            entity_id = target.unit_number,
            items = {{name = "coal", count = 5}},
            inventory_type = "fuel"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Insert Item Result ===")
    player.print(result)
end)

-- Test take_item command
commands.add_command("ai-test-take", "Test take_item action (takes from nearest entity)", function(cmd)
    local player = game.players[cmd.player_index]

    local entities = player.surface.find_entities_filtered{
        position = player.position,
        radius = player.reach_distance,
        force = player.force,
        limit = 5
    }

    local target = nil
    for _, e in pairs(entities) do
        if e.valid and e.unit_number and (e.type == "furnace" or e.type == "container") then
            target = e
            break
        end
    end

    if not target then
        player.print("No suitable entity in reach to take from")
        return
    end

    player.print(string.format("Taking from: %s (id: %d)", target.name, target.unit_number))

    local request = helpers.table_to_json({
        endpoint = "action/take_item",
        params = {
            entity_id = target.unit_number,
            items = {{name = "iron-plate", count = 50}},
            inventory_type = "output"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Take Item Result ===")
    player.print(result)
end)

-- Test get_inventory command
commands.add_command("ai-test-inventory", "Test get_inventory (shows nearest entity inventory)", function(cmd)
    local player = game.players[cmd.player_index]

    local entities = player.surface.find_entities_filtered{
        position = player.position,
        radius = player.reach_distance,
        force = player.force,
        limit = 5
    }

    local target = nil
    for _, e in pairs(entities) do
        if e.valid and e.unit_number then
            target = e
            break
        end
    end

    if not target then
        player.print("No entity in reach")
        return
    end

    local request = helpers.table_to_json({
        endpoint = "action/get_inventory",
        params = {
            entity_id = target.unit_number
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Get Inventory Result ===")
    player.print(result)
end)

-- Test get_production_stats command
commands.add_command("ai-test-production", "Test get_production_stats (iron-plate stats)", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "query/get_production_stats",
        params = {
            item_name = "iron-plate"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Production Stats Result ===")
    player.print(result)
end)

-- Test check_can_place command
commands.add_command("ai-test-can-place", "Test check_can_place validation tool", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "validation/check_can_place",
        params = {
            entity_name = "stone-furnace",
            position = {x = player.position.x + 3, y = player.position.y},
            direction = "north",
            check_inventory = true
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Check Can Place Result ===")
    player.print(result)
end)

-- Test set_recipe command
commands.add_command("ai-test-set-recipe", "Test set_recipe action (set nearest assembler to iron-gear-wheel)", function(cmd)
    local player = game.players[cmd.player_index]

    local entities = player.surface.find_entities_filtered{
        position = player.position,
        radius = player.reach_distance,
        force = player.force,
        type = {"assembling-machine", "furnace"}
    }

    local target = nil
    for _, e in pairs(entities) do
        if e.valid and e.unit_number then
            target = e
            break
        end
    end

    if not target then
        player.print("No assembler/furnace in reach")
        return
    end

    player.print(string.format("Setting recipe on: %s (id: %d)", target.name, target.unit_number))

    local request = helpers.table_to_json({
        endpoint = "action/set_recipe",
        params = {
            entity_id = target.unit_number,
            recipe = "iron-gear-wheel"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Set Recipe Result ===")
    player.print(result)
end)

-- Test rotate_entity command
commands.add_command("ai-test-rotate", "Test rotate_entity action (rotates nearest entity)", function(cmd)
    local player = game.players[cmd.player_index]

    local entities = player.surface.find_entities_filtered{
        position = player.position,
        radius = player.reach_distance,
        force = player.force,
        limit = 5
    }

    local target = nil
    for _, e in pairs(entities) do
        if e.valid and e.unit_number and e.supports_direction then
            target = e
            break
        end
    end

    if not target then
        player.print("No rotatable entity in reach")
        return
    end

    player.print(string.format("Rotating: %s (id: %d)", target.name, target.unit_number))

    local request = helpers.table_to_json({
        endpoint = "action/rotate_entity",
        params = {
            entity_id = target.unit_number,
            direction = "east"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Rotate Entity Result ===")
    player.print(result)
end)

-- Test start_research command
commands.add_command("ai-test-research", "Test start_research action", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "action/start_research",
        params = {
            technology = "automation"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Start Research Result ===")
    player.print(result)
end)

-- Test get_research_status command
commands.add_command("ai-test-research-status", "Test get_research_status query", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "query/get_research_status",
        params = {}
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Research Status Result ===")
    player.print(result)
end)

-- Test get_technology_info command
commands.add_command("ai-test-tech-info", "Test get_technology_info knowledge tool", function(cmd)
    local player = game.players[cmd.player_index]

    local request = helpers.table_to_json({
        endpoint = "knowledge/get_technology_info",
        params = {
            technology_name = "automation"
        }
    })

    local result = remote.call("ai_agent", "execute", request)
    player.print("=== Technology Info Result ===")
    player.print(result)
end)

-- ============================================================================
-- Phase 7: GUI Test Commands
-- ============================================================================

-- Test GUI creation
commands.add_command("ai-test-gui-create", "Test: Create AI GUI panel", function(cmd)
    local player = game.players[cmd.player_index]
    gui_state.ensure()
    local prefs = gui_state.get_player_prefs(player.index)
    prefs.visible = true
    prefs.minimized = false
    gui_main.destroy(player)
    gui_main.create(player)
    player.print("GUI panel created")
end)

-- Test GUI update with sample data
commands.add_command("ai-test-gui-update", "Test: Push sample data to GUI", function(cmd)
    local player = game.players[cmd.player_index]
    gui_state.ensure()

    -- Set sample status
    storage.ai_agent.gui_state.status = "running"
    storage.ai_agent.gui_state.current_action = "Placing stone-furnace at (10, -5)"
    storage.ai_agent.gui_state.current_goal = "Build automated iron smelting setup"
    storage.ai_agent.gui_state.last_decision_tick = game.tick
    storage.ai_agent.gui_state.api_connected = true
    storage.ai_agent.enabled = true

    -- Sample action queue
    storage.ai_agent.action_queue = {
        {action = "place_entity", summary = "Place stone-furnace", status = "executing", description = "Placing furnace at (10, -5)"},
        {action = "move_to", summary = "Move to iron ore", status = "queued", description = "Walk to iron patch"},
        {action = "place_entity", summary = "Place burner-mining-drill", status = "queued", description = "Place drill on iron ore"},
        {action = "insert_item", summary = "Fuel drill with coal", status = "blocked", description = "Waiting for drill placement"},
        {action = "craft_item", summary = "Craft transport-belt x10", status = "queued"},
    }

    -- Sample decision history
    gui_state.add_decision({
        action = "place_entity: stone-furnace",
        outcome = "success",
        reasoning = "Need furnace for iron smelting",
        category = "Build",
    })
    gui_state.add_decision({
        action = "move_to: (25, -10)",
        outcome = "success",
        reasoning = "Moving to iron ore patch for mining drill placement",
        category = "Logistics",
    })
    gui_state.add_decision({
        action = "craft_item: burner-mining-drill",
        outcome = "failure",
        reasoning = "Attempted to craft drill but missing iron plates",
        category = "Build",
    })

    -- Sample alerts
    gui_state.add_alert({
        severity = "info",
        message = "Agent started new goal",
        details = "Goal: Build automated iron smelting",
    })
    gui_state.add_alert({
        severity = "warning",
        message = "Low iron plate count (2 remaining)",
        details = "Consider mining more iron ore",
    })
    gui_state.add_alert({
        severity = "error",
        message = "Failed to place entity: collision",
        details = "stone-furnace at (5, 3) blocked by existing entity",
    })

    -- Rebuild GUI
    gui_main.rebuild(player)
    player.print("GUI updated with sample data")
end)

-- Test GUI destroy
commands.add_command("ai-test-gui-destroy", "Test: Destroy AI GUI panel", function(cmd)
    local player = game.players[cmd.player_index]
    gui_main.destroy(player)
    local prefs = gui_state.get_player_prefs(player.index)
    prefs.visible = false
    player.print("GUI panel destroyed")
end)
