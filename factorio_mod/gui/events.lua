-- gui/events.lua
-- GUI event handlers (clicks, toggles, dropdown changes)

local gui_state = require("gui.state")
local gui_main = require("gui.main")

local events = {}

--- Handle GUI click events
function events.on_gui_click(event)
    local element = event.element
    if not element or not element.valid then return end

    local player = game.players[event.player_index]
    if not player then return end

    local name = element.name

    -- Section collapse/expand toggles
    if name == "ai_control_toggle" then
        gui_state.toggle_section(player.index, "control_panel")
        gui_main.rebuild(player)
        return
    elseif name == "ai_status_toggle" then
        gui_state.toggle_section(player.index, "status_display")
        gui_main.rebuild(player)
        return
    elseif name == "ai_queue_toggle" then
        gui_state.toggle_section(player.index, "action_queue")
        gui_main.rebuild(player)
        return
    elseif name == "ai_history_toggle" then
        gui_state.toggle_section(player.index, "decision_history")
        gui_main.rebuild(player)
        return
    elseif name == "ai_alerts_toggle" then
        gui_state.toggle_section(player.index, "alerts")
        gui_main.rebuild(player)
        return
    end

    -- Control panel buttons
    if name == "ai_btn_enable_toggle" then
        storage.ai_agent.enabled = not storage.ai_agent.enabled
        -- Update GUI state to reflect
        if storage.ai_agent.enabled then
            if storage.ai_agent.gui_state.status == "stopped" or
               storage.ai_agent.gui_state.status == "disconnected" then
                storage.ai_agent.gui_state.status = "idle"
            end
        else
            storage.ai_agent.gui_state.status = "stopped"
        end
        gui_main.rebuild(player)
        return
    end

    if name == "ai_btn_pause_toggle" then
        storage.ai_agent.paused = not (storage.ai_agent.paused or false)
        if storage.ai_agent.paused then
            storage.ai_agent.gui_state.status = "paused"
        else
            if storage.ai_agent.enabled then
                storage.ai_agent.gui_state.status = "running"
            end
        end
        gui_main.rebuild(player)
        return
    end

    if name == "ai_btn_emergency_stop" then
        storage.ai_agent.enabled = false
        storage.ai_agent.paused = false
        storage.ai_agent.gui_state.status = "stopped"
        storage.ai_agent.gui_state.current_action = ""
        -- Clear action queue on emergency stop
        storage.ai_agent.action_queue = {}
        gui_state.add_alert({
            severity = "warning",
            message = "Emergency stop activated",
            tick = game.tick,
            details = "All actions cancelled, agent disabled",
        })
        gui_main.rebuild(player)
        return
    end

    -- Minimize/expand
    if name == "ai_btn_minimize" then
        gui_main.set_minimized(player, true)
        return
    end

    if name == "ai_btn_expand" then
        gui_main.set_minimized(player, false)
        return
    end

    -- Close panel
    if name == "ai_btn_close_panel" then
        local prefs = gui_state.get_player_prefs(player.index)
        prefs.visible = false
        gui_main.destroy(player)
        return
    end

    -- Alert dismiss buttons
    if name:find("^ai_alert_dismiss_") then
        local alert_id = tonumber(name:match("ai_alert_dismiss_(%d+)"))
        if alert_id then
            gui_state.dismiss_alert(alert_id)
            gui_main.rebuild(player)
        end
        return
    end

    -- History filter buttons (for now just rebuild - filtering logic can be added later)
    if name:find("^ai_history_filter_") then
        -- TODO: implement category filtering in a future iteration
        return
    end
end

--- Handle dropdown selection changes
function events.on_gui_selection_state_changed(event)
    local element = event.element
    if not element or not element.valid then return end

    if element.name == "ai_speed_dropdown" then
        local selected = element.selected_index
        local interval_map = {2, 5, 10}
        local interval = interval_map[selected] or 5
        if storage.ai_agent.gui_state then
            storage.ai_agent.gui_state.decision_interval = interval
        end
    end
end

--- Handle hotkey press (Shift+A)
function events.on_toggle_gui(event)
    local player = game.players[event.player_index]
    if player and player.valid then
        gui_main.toggle(player)
    end
end

return events
