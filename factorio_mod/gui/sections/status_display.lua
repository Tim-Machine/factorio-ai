-- gui/sections/status_display.lua
-- Real-time status section showing what the AI is doing

local styles = require("gui.styles")
local gui_state = require("gui.state")

local status_display = {}

--- Build the status display section
function status_display.build(parent, player_index)
    local prefs = gui_state.get_player_prefs(player_index)
    local collapsed = prefs.collapsed.status_display

    -- Section header
    local header = parent.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_status_header",
    }
    header.style.horizontally_stretchable = true

    header.add{
        type = "label",
        caption = collapsed and "▶ Status" or "▼ Status",
        name = "ai_status_toggle",
        style = "bold_label",
    }
    header.add{type = "empty-widget", style = "filler_widget"}

    if collapsed then return end

    -- Content
    local content = parent.add{
        type = "frame",
        direction = "vertical",
        name = "ai_status_content",
        style = "inside_shallow_frame_with_padding",
    }
    content.style.horizontally_stretchable = true
    content.style.maximal_width = 340

    local gs = storage.ai_agent.gui_state or {}

    -- Current Action
    content.add{
        type = "label",
        caption = "Action: " .. (gs.current_action ~= "" and gs.current_action or "None"),
        name = "ai_current_action_label",
    }

    -- Current Goal
    content.add{
        type = "label",
        caption = "Goal: " .. (gs.current_goal ~= "" and gs.current_goal or "None"),
        name = "ai_current_goal_label",
    }
    content["ai_current_goal_label"].style.single_line = false
    content["ai_current_goal_label"].style.maximal_width = 320

    -- Last Decision
    local last_tick = gs.last_decision_tick or 0
    local ago = ""
    if last_tick > 0 and game then
        local seconds = math.floor((game.tick - last_tick) / 60)
        ago = string.format("%ds ago", seconds)
    else
        ago = "Never"
    end
    content.add{
        type = "label",
        caption = "Last decision: " .. ago,
        name = "ai_last_decision_label",
    }

    -- Connection status
    local connected = gs.api_connected or false
    local conn_text = connected
        and styles.colored_dot("green") .. " Connected"
        or styles.colored_dot("red") .. " Disconnected"
    content.add{
        type = "label",
        caption = "API: " .. conn_text,
        name = "ai_connection_label",
    }

    -- Stall warning
    if last_tick > 0 and game and (game.tick - last_tick) > 1800 then -- 30 seconds
        content.add{
            type = "label",
            caption = "[color=0.9,0.8,0.1]⚠ No decision received in >30s[/color]",
            name = "ai_stall_warning",
        }
    end
end

--- Update the status display
function status_display.update(parent, player_index)
    if not parent or not parent.ai_status_content then return end
    local content = parent.ai_status_content
    if not content.valid then return end

    local gs = storage.ai_agent.gui_state or {}

    -- Update current action
    local action_label = content.ai_current_action_label
    if action_label and action_label.valid then
        action_label.caption = "Action: " .. (gs.current_action ~= "" and gs.current_action or "None")
    end

    -- Update current goal
    local goal_label = content.ai_current_goal_label
    if goal_label and goal_label.valid then
        goal_label.caption = "Goal: " .. (gs.current_goal ~= "" and gs.current_goal or "None")
    end

    -- Update last decision
    local decision_label = content.ai_last_decision_label
    if decision_label and decision_label.valid then
        local last_tick = gs.last_decision_tick or 0
        local ago = "Never"
        if last_tick > 0 and game then
            local seconds = math.floor((game.tick - last_tick) / 60)
            ago = string.format("%ds ago", seconds)
        end
        decision_label.caption = "Last decision: " .. ago
    end

    -- Update connection
    local conn_label = content.ai_connection_label
    if conn_label and conn_label.valid then
        local connected = gs.api_connected or false
        local conn_text = connected
            and styles.colored_dot("green") .. " Connected"
            or styles.colored_dot("red") .. " Disconnected"
        conn_label.caption = "API: " .. conn_text
    end

    -- Handle stall warning
    local stall = content.ai_stall_warning
    local last_tick = gs.last_decision_tick or 0
    local is_stale = last_tick > 0 and game and (game.tick - last_tick) > 1800
    if is_stale and not stall then
        content.add{
            type = "label",
            caption = "[color=0.9,0.8,0.1]⚠ No decision received in >30s[/color]",
            name = "ai_stall_warning",
        }
    elseif not is_stale and stall and stall.valid then
        stall.destroy()
    end
end

return status_display
