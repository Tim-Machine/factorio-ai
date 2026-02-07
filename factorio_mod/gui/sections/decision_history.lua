-- gui/sections/decision_history.lua
-- Scrollable feed of recent AI decisions and outcomes

local styles = require("gui.styles")
local gui_state = require("gui.state")

local decision_history = {}

local MAX_DISPLAY_ITEMS = 15

--- Categorize an action for filtering
local function get_category(action)
    if not action then return "All" end
    action = string.lower(action)
    if action:find("place") or action:find("craft") or action:find("mine") or action:find("build") then
        return "Build"
    elseif action:find("research") then
        return "Research"
    elseif action:find("move") or action:find("insert") or action:find("take") or action:find("belt") then
        return "Logistics"
    end
    return "All"
end

--- Build the decision history section
function decision_history.build(parent, player_index)
    local prefs = gui_state.get_player_prefs(player_index)
    local collapsed = prefs.collapsed.decision_history
    local history = storage.ai_agent.decision_history or {}

    -- Section header
    local header = parent.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_history_header",
    }
    header.style.horizontally_stretchable = true

    local header_text = collapsed and "▶ Decision History" or "▼ Decision History"
    if #history > 0 then
        header_text = header_text .. " [" .. #history .. "]"
    end
    header.add{
        type = "label",
        caption = header_text,
        name = "ai_history_toggle",
        style = "bold_label",
    }
    header.add{type = "empty-widget", style = "filler_widget"}

    if collapsed then return end

    -- Content
    local content = parent.add{
        type = "frame",
        direction = "vertical",
        name = "ai_history_content",
        style = "inside_shallow_frame_with_padding",
    }
    content.style.horizontally_stretchable = true
    content.style.maximal_width = 340

    -- Category filters
    local filter_row = content.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_history_filters",
    }
    for _, cat in pairs(styles.decision_categories) do
        filter_row.add{
            type = "button",
            caption = cat,
            name = "ai_history_filter_" .. cat,
            style = "mini_button",
            tooltip = "Filter: " .. cat,
        }
    end

    if #history == 0 then
        content.add{
            type = "label",
            caption = "[color=0.5,0.5,0.5]No decisions yet[/color]",
        }
        return
    end

    -- Scrollable list (most recent first)
    local scroll = content.add{
        type = "scroll-pane",
        name = "ai_history_scroll",
        direction = "vertical",
    }
    scroll.style.maximal_height = 250
    scroll.style.horizontally_stretchable = true

    local display_count = math.min(#history, MAX_DISPLAY_ITEMS)
    for i = #history, math.max(1, #history - display_count + 1), -1 do
        local entry = history[i]
        if entry then
            local row = scroll.add{
                type = "flow",
                direction = "vertical",
                name = "ai_history_entry_" .. i,
            }

            -- Timestamp + action summary + outcome
            local summary_line = ""
            if entry.tick and game then
                local seconds_ago = math.floor((game.tick - entry.tick) / 60)
                summary_line = string.format("[%ds ago] ", seconds_ago)
            end
            summary_line = summary_line .. (entry.action or "Unknown")

            local outcome_text = styles.outcome_text(entry.outcome or "pending")

            row.add{
                type = "label",
                caption = summary_line .. " - " .. outcome_text,
                tooltip = entry.reasoning or "No reasoning provided",
                name = "ai_history_label_" .. i,
            }

            -- Add a thin separator between entries
            row.add{
                type = "line",
                direction = "horizontal",
            }
        end
    end

    -- View All button
    if #history > MAX_DISPLAY_ITEMS then
        content.add{
            type = "button",
            caption = "View All History (" .. #history .. " entries)",
            name = "ai_btn_view_all_history",
            style = "mini_button",
        }
    end
end

--- Update decision history (rebuild)
function decision_history.update(parent, player_index)
    if not parent then return end

    if parent.ai_history_header and parent.ai_history_header.valid then
        parent.ai_history_header.destroy()
    end
    if parent.ai_history_content and parent.ai_history_content.valid then
        parent.ai_history_content.destroy()
    end

    decision_history.build(parent, player_index)
end

return decision_history
