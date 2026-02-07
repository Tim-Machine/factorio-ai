-- gui/state.lua
-- GUI state management & data structures

local state = {}

--- Initialize GUI state in storage (called from on_init)
function state.initialize()
    if not storage.ai_agent then
        storage.ai_agent = {}
    end

    storage.ai_agent.gui_state = {
        status = "disconnected",  -- disconnected, idle, running, paused, stopped, error
        current_action = "",
        current_goal = "",
        last_decision_tick = 0,
        api_connected = false,
        decision_interval = 5,    -- seconds between decisions (2, 5, or 10)
    }

    storage.ai_agent.gui_preferences = {}

    storage.ai_agent.action_queue = {}

    storage.ai_agent.decision_history = {}

    storage.ai_agent.alerts = {}
end

--- Ensure GUI state exists (called from on_load / on_configuration_changed)
function state.ensure()
    if not storage.ai_agent then
        storage.ai_agent = {
            enabled = false,
            player_index = 1,
            version = "0.1.0",
            initialized_at = 0,
            request_count = 0,
        }
    end

    if not storage.ai_agent.gui_state then
        storage.ai_agent.gui_state = {
            status = "disconnected",
            current_action = "",
            current_goal = "",
            last_decision_tick = 0,
            api_connected = false,
            decision_interval = 5,
        }
    end

    if not storage.ai_agent.gui_preferences then
        storage.ai_agent.gui_preferences = {}
    end

    if not storage.ai_agent.action_queue then
        storage.ai_agent.action_queue = {}
    end

    if not storage.ai_agent.decision_history then
        storage.ai_agent.decision_history = {}
    end

    if not storage.ai_agent.alerts then
        storage.ai_agent.alerts = {}
    end

    -- Ensure paused flag exists
    if storage.ai_agent.paused == nil then
        storage.ai_agent.paused = false
    end
end

--- Get per-player GUI preferences (collapsed sections, minimized state, etc.)
function state.get_player_prefs(player_index)
    if not storage.ai_agent.gui_preferences[player_index] then
        storage.ai_agent.gui_preferences[player_index] = {
            visible = false,
            minimized = false,
            collapsed = {
                control_panel = false,
                status_display = false,
                action_queue = false,
                decision_history = true,  -- collapsed by default
                alerts = false,
            },
        }
    end
    return storage.ai_agent.gui_preferences[player_index]
end

--- Toggle section collapsed state
function state.toggle_section(player_index, section_name)
    local prefs = state.get_player_prefs(player_index)
    prefs.collapsed[section_name] = not prefs.collapsed[section_name]
    return prefs.collapsed[section_name]
end

--- Get status color name based on current state
function state.get_status_color()
    local gui_state = storage.ai_agent.gui_state
    if not gui_state then return "gray" end

    local status = gui_state.status
    if status == "running" then return "green"
    elseif status == "paused" then return "yellow"
    elseif status == "error" then return "red"
    elseif status == "idle" then return "blue"
    elseif status == "stopped" then return "gray"
    else return "gray"
    end
end

--- Get status display text
function state.get_status_text()
    local gui_state = storage.ai_agent.gui_state
    if not gui_state then return "Unknown" end

    local status = gui_state.status
    if status == "running" then return "Running"
    elseif status == "paused" then return "Paused"
    elseif status == "error" then return "Error"
    elseif status == "idle" then return "Idle"
    elseif status == "stopped" then return "Stopped"
    elseif status == "disconnected" then return "Disconnected"
    else return "Unknown"
    end
end

--- Add a decision to history (circular buffer, max 50)
function state.add_decision(entry)
    local history = storage.ai_agent.decision_history
    table.insert(history, entry)
    -- Keep max 50 entries
    while #history > 50 do
        table.remove(history, 1)
    end
end

--- Add an alert (circular buffer, max 50)
function state.add_alert(alert)
    local alerts = storage.ai_agent.alerts
    alert.id = (storage.ai_agent._next_alert_id or 1)
    storage.ai_agent._next_alert_id = (storage.ai_agent._next_alert_id or 1) + 1
    alert.dismissed = false
    table.insert(alerts, alert)
    -- Keep max 50 entries
    while #alerts > 50 do
        table.remove(alerts, 1)
    end
end

--- Dismiss an alert by id
function state.dismiss_alert(alert_id)
    for _, alert in pairs(storage.ai_agent.alerts) do
        if alert.id == alert_id then
            alert.dismissed = true
            return true
        end
    end
    return false
end

--- Count non-dismissed alerts
function state.count_active_alerts()
    local count = 0
    for _, alert in pairs(storage.ai_agent.alerts or {}) do
        if not alert.dismissed then
            count = count + 1
        end
    end
    return count
end

--- Count non-dismissed alerts by severity
function state.has_critical_alerts()
    for _, alert in pairs(storage.ai_agent.alerts or {}) do
        if not alert.dismissed and alert.severity == "critical" then
            return true
        end
    end
    return false
end

return state
