-- gui/sections/control_panel.lua
-- AI Control Panel: status indicator + enable/disable/pause/stop controls

local styles = require("gui.styles")
local gui_state = require("gui.state")

local control_panel = {}

--- Build the control panel section inside a parent flow
function control_panel.build(parent, player_index)
    local prefs = gui_state.get_player_prefs(player_index)
    local collapsed = prefs.collapsed.control_panel

    -- Section header
    local header = parent.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_control_header",
    }
    header.style.horizontally_stretchable = true

    header.add{
        type = "label",
        caption = collapsed and "▶ Controls" or "▼ Controls",
        name = "ai_control_toggle",
        style = "bold_label",
    }
    header.add{type = "empty-widget", style = "filler_widget"}

    if collapsed then return end

    -- Content frame
    local content = parent.add{
        type = "frame",
        direction = "vertical",
        name = "ai_control_content",
        style = "inside_shallow_frame_with_padding",
    }
    content.style.horizontally_stretchable = true
    content.style.maximal_width = 340

    -- Status row
    local status_row = content.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_control_status_row",
    }
    status_row.style.vertical_align = "center"

    local color = gui_state.get_status_color()
    status_row.add{
        type = "label",
        caption = styles.colored_dot(color) .. " " .. gui_state.get_status_text(),
        name = "ai_status_label",
    }

    -- Control buttons row
    local buttons = content.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_control_buttons",
    }
    buttons.style.top_margin = 4

    local enabled = storage.ai_agent.enabled
    buttons.add{
        type = "button",
        caption = enabled and "Disable" or "Enable",
        name = "ai_btn_enable_toggle",
        style = "button",
        tooltip = enabled and "Disable AI agent" or "Enable AI agent",
    }

    local paused = storage.ai_agent.paused or false
    buttons.add{
        type = "button",
        caption = paused and "Resume" or "Pause",
        name = "ai_btn_pause_toggle",
        style = "button",
        tooltip = paused and "Resume AI agent" or "Pause AI agent",
    }

    buttons.add{
        type = "button",
        caption = "STOP",
        name = "ai_btn_emergency_stop",
        style = "red_button",
        tooltip = "Emergency stop - cancel all actions immediately",
    }

    -- Speed control
    local speed_row = content.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_speed_row",
    }
    speed_row.style.top_margin = 4
    speed_row.style.vertical_align = "center"

    speed_row.add{
        type = "label",
        caption = "Decision interval:",
    }

    local interval = (storage.ai_agent.gui_state and storage.ai_agent.gui_state.decision_interval) or 5
    local speed_dropdown = speed_row.add{
        type = "drop-down",
        name = "ai_speed_dropdown",
        items = {"2s", "5s", "10s"},
    }
    if interval == 2 then speed_dropdown.selected_index = 1
    elseif interval == 10 then speed_dropdown.selected_index = 3
    else speed_dropdown.selected_index = 2
    end
    speed_dropdown.style.width = 60
end

--- Update the control panel display (called on tick)
function control_panel.update(parent, player_index)
    if not parent then return end

    -- Update status label
    local status_label = parent.ai_control_content
        and parent.ai_control_content.ai_control_status_row
        and parent.ai_control_content.ai_control_status_row.ai_status_label

    if status_label and status_label.valid then
        local color = gui_state.get_status_color()
        status_label.caption = styles.colored_dot(color) .. " " .. gui_state.get_status_text()
    end

    -- Update button captions
    local buttons = parent.ai_control_content
        and parent.ai_control_content.ai_control_buttons
    if buttons and buttons.valid then
        local enable_btn = buttons.ai_btn_enable_toggle
        if enable_btn and enable_btn.valid then
            local enabled = storage.ai_agent.enabled
            enable_btn.caption = enabled and "Disable" or "Enable"
            enable_btn.tooltip = enabled and "Disable AI agent" or "Enable AI agent"
        end
        local pause_btn = buttons.ai_btn_pause_toggle
        if pause_btn and pause_btn.valid then
            local paused = storage.ai_agent.paused or false
            pause_btn.caption = paused and "Resume" or "Pause"
            pause_btn.tooltip = paused and "Resume AI agent" or "Pause AI agent"
        end
    end
end

return control_panel
