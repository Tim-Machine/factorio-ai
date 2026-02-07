-- gui/sections/action_queue.lua
-- Displays the action queue / todo list

local styles = require("gui.styles")
local gui_state = require("gui.state")

local action_queue = {}

local MAX_DISPLAY_ITEMS = 10

--- Get status symbol for a queue item
local function get_status_symbol(status)
    if status == "executing" then return "[color=0.2,0.8,0.2]▶[/color]"
    elseif status == "queued" then return "☐"
    elseif status == "blocked" then return "[color=0.9,0.8,0.1]![/color]"
    elseif status == "failed" then return "[color=0.9,0.2,0.2]✗[/color]"
    elseif status == "completed" then return "[color=0.2,0.8,0.2]✓[/color]"
    else return "?"
    end
end

--- Build the action queue section
function action_queue.build(parent, player_index)
    local prefs = gui_state.get_player_prefs(player_index)
    local collapsed = prefs.collapsed.action_queue
    local queue = storage.ai_agent.action_queue or {}
    local count = #queue

    -- Section header
    local header = parent.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_queue_header",
    }
    header.style.horizontally_stretchable = true

    local header_text = collapsed and "▶ Action Queue" or "▼ Action Queue"
    if count > 0 then
        header_text = header_text .. " [" .. count .. "]"
    end
    header.add{
        type = "label",
        caption = header_text,
        name = "ai_queue_toggle",
        style = "bold_label",
    }
    header.add{type = "empty-widget", style = "filler_widget"}

    if collapsed then return end

    -- Content
    local content = parent.add{
        type = "frame",
        direction = "vertical",
        name = "ai_queue_content",
        style = "inside_shallow_frame_with_padding",
    }
    content.style.horizontally_stretchable = true
    content.style.maximal_width = 340

    if count == 0 then
        content.add{
            type = "label",
            caption = "[color=0.5,0.5,0.5]No queued actions[/color]",
        }
        return
    end

    -- Scrollable list
    local scroll = content.add{
        type = "scroll-pane",
        name = "ai_queue_scroll",
        direction = "vertical",
    }
    scroll.style.maximal_height = 200
    scroll.style.horizontally_stretchable = true

    local display_count = math.min(count, MAX_DISPLAY_ITEMS)
    for i = 1, display_count do
        local item = queue[i]
        if item then
            local row = scroll.add{
                type = "flow",
                direction = "horizontal",
                name = "ai_queue_item_" .. i,
            }
            row.style.vertical_align = "center"

            -- Status symbol + summary
            local symbol = get_status_symbol(item.status or "queued")
            row.add{
                type = "label",
                caption = symbol .. " " .. (item.summary or item.action or "Unknown"),
                name = "ai_queue_item_label_" .. i,
                tooltip = item.description or "",
            }
        end
    end

    -- "View All" button if more items
    if count > MAX_DISPLAY_ITEMS then
        content.add{
            type = "button",
            caption = "View All (" .. count .. " items)",
            name = "ai_btn_view_all_queue",
            style = "mini_button",
        }
    end
end

--- Update the action queue display
function action_queue.update(parent, player_index)
    -- For simplicity, we rebuild the queue section on update
    -- since the queue can change completely between updates
    if not parent then return end

    -- Destroy existing content
    if parent.ai_queue_header and parent.ai_queue_header.valid then
        parent.ai_queue_header.destroy()
    end
    if parent.ai_queue_content and parent.ai_queue_content.valid then
        parent.ai_queue_content.destroy()
    end

    -- Rebuild
    action_queue.build(parent, player_index)
end

return action_queue
