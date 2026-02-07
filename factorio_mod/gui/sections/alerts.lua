-- gui/sections/alerts.lua
-- Error & Warning panel with severity levels

local styles = require("gui.styles")
local gui_state = require("gui.state")

local alerts = {}

--- Build the alerts section
function alerts.build(parent, player_index)
    local prefs = gui_state.get_player_prefs(player_index)
    local collapsed = prefs.collapsed.alerts
    local all_alerts = storage.ai_agent.alerts or {}
    local active_count = gui_state.count_active_alerts()
    local has_critical = gui_state.has_critical_alerts()

    -- Auto-expand on critical alerts
    if has_critical and collapsed then
        prefs.collapsed.alerts = false
        collapsed = false
    end

    -- Section header
    local header = parent.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_alerts_header",
    }
    header.style.horizontally_stretchable = true

    local header_text = collapsed and "▶ Alerts" or "▼ Alerts"
    if active_count > 0 then
        header_text = header_text .. " [color=0.9,0.2,0.2][" .. active_count .. "][/color]"
    end
    header.add{
        type = "label",
        caption = header_text,
        name = "ai_alerts_toggle",
        style = "bold_label",
    }
    header.add{type = "empty-widget", style = "filler_widget"}

    if collapsed then return end

    -- Content
    local content = parent.add{
        type = "frame",
        direction = "vertical",
        name = "ai_alerts_content",
        style = "inside_shallow_frame_with_padding",
    }
    content.style.horizontally_stretchable = true
    content.style.maximal_width = 340

    if active_count == 0 then
        content.add{
            type = "label",
            caption = "[color=0.5,0.5,0.5]No active alerts[/color]",
        }
        return
    end

    -- Scrollable list
    local scroll = content.add{
        type = "scroll-pane",
        name = "ai_alerts_scroll",
        direction = "vertical",
    }
    scroll.style.maximal_height = 200
    scroll.style.horizontally_stretchable = true

    -- Show most recent first, skip dismissed
    for i = #all_alerts, 1, -1 do
        local alert = all_alerts[i]
        if alert and not alert.dismissed then
            local row = scroll.add{
                type = "flow",
                direction = "horizontal",
                name = "ai_alert_row_" .. (alert.id or i),
            }
            row.style.vertical_align = "center"

            -- Severity + message
            local severity_text = styles.severity_text(alert.severity or "info")
            row.add{
                type = "label",
                caption = severity_text .. " " .. (alert.message or "Unknown alert"),
                tooltip = alert.details or "",
                name = "ai_alert_label_" .. (alert.id or i),
            }

            row.add{type = "empty-widget", style = "filler_widget"}

            -- Dismiss button
            row.add{
                type = "sprite-button",
                sprite = "utility/close",
                name = "ai_alert_dismiss_" .. (alert.id or i),
                style = "mini_button",
                tooltip = "Dismiss",
            }

            -- Timestamp
            if alert.tick and game then
                local seconds_ago = math.floor((game.tick - alert.tick) / 60)
                scroll.add{
                    type = "label",
                    caption = string.format("  [color=0.5,0.5,0.5]%ds ago[/color]", seconds_ago),
                }
            end
        end
    end
end

--- Update alerts (rebuild)
function alerts.update(parent, player_index)
    if not parent then return end

    if parent.ai_alerts_header and parent.ai_alerts_header.valid then
        parent.ai_alerts_header.destroy()
    end
    if parent.ai_alerts_content and parent.ai_alerts_content.valid then
        parent.ai_alerts_content.destroy()
    end

    alerts.build(parent, player_index)
end

return alerts
