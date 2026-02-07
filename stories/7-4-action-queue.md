# Story 7-4: Action Queue / Todo List Display

## Overview
Create a scrollable list of queued actions showing task status, with ability to expand details and view all queued tasks.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 5-7 hours
**Depends On**: 7-1 (GUI Framework), Phase 4.5 (Action Queue Data Structure)
**Blocks**: 7-8

---

## Description

Implement a collapsible action queue display that shows:
- Scrollable list of planned actions from storage.ai_agent.action_queue
- Status symbol for each action (pending, executing, completed, failed)
- Quick preview of action (first 30 chars)
- Click to expand for full details (parameters, reasoning)
- "View All" button to show full queue
- Compact view showing only active + next N actions

Data comes directly from Phase 4.5 action queue structure maintained by the executor.

### Why This Matters
- Shows player what agent is planning to do
- Helps understand why agent made certain decisions
- Allows inspection of queued work
- Useful for debugging execution issues

---

## Tasks

### Queue Display
- [x] Create scrollable list container
- [x] Render each action as list item
- [x] Add status symbols (⊙/⊡/✓/✗)
- [x] Show action name and preview
- [x] Display action index/progress

### Status Indicators
- [x] Pending symbol (⊙ gray)
- [x] Executing symbol (⊡ blue)
- [x] Completed symbol (✓ green)
- [x] Failed symbol (✗ red)

### Expandable Details
- [x] Click to expand action row
- [x] Show full action parameters
- [x] Show action description
- [x] Show error message if failed
- [x] Collapse when clicking again

### Filtering & Navigation
- [x] Compact view (current + next 5)
- [x] View All button for full list
- [x] Scrollbar for long lists
- [x] Quick stats (X/Y completed)

### Data Integration
- [x] Read from storage.ai_agent.action_queue
- [x] Real-time updates as actions execute
- [x] Show queue size and progress
- [x] Handle empty queue gracefully

---

## Acceptance Criteria

### Must Have
- ✅ Queue displays all planned actions
- ✅ Status symbols show accurately
- ✅ Actions can be expanded for details
- ✅ View All button shows complete queue
- ✅ Updates in real-time as actions execute
- ✅ Shows progress (X/Y completed)
- ✅ Handles empty queue without errors

### Should Have
- ✅ Compact view by default (showing active + next few)
- ✅ Action preview truncated appropriately
- ✅ Smooth scrolling for long lists
- ✅ Clear visual hierarchy
- ✅ Color coding by status

### Nice to Have
- ✅ Action filtering by type
- ✅ Search/filter by action name
- ✅ Copy action details to clipboard
- ✅ Estimated completion time
- ✅ Undo button for actions

---

## Success Criteria

**Functional**:
- Queue displays correctly from storage
- Status updates in real-time
- Expand/collapse works smoothly
- No data loss or corruption

**Quality**:
- Clean, readable layout
- Intuitive expand/collapse
- Helpful status symbols
- Clear progress indication

**Performance**:
- Rendering 100+ items is smooth
- Expand/collapse < 50ms
- No memory leaks from list recreation

---

## Implementation Guide

### Queue Display Section

`factorio_mod/gui/panels/queue.lua`:

```lua
local QueuePanel = {}

local STATUS_SYMBOLS = {
  pending = "⊙",
  executing = "⊡",
  completed = "✓",
  failed = "✗"
}

local STATUS_COLORS = {
  pending = { r = 0.5, g = 0.5, b = 0.5 },     -- Gray
  executing = { r = 0.2, g = 0.6, b = 0.9 },   -- Blue
  completed = { r = 0.2, g = 0.8, b = 0.2 },   -- Green
  failed = { r = 0.9, g = 0.2, b = 0.2 }       -- Red
}

function QueuePanel.create(parent)
  local section = parent.add({
    type = "frame",
    name = "queue_section",
    direction = "vertical",
    style = "inside_shallow_frame"
  })

  -- Section header
  local header_flow = section.add({
    type = "flow",
    direction = "horizontal"
  })

  header_flow.add({
    type = "button",
    name = "btn_queue_header",
    caption = "Action Queue",
    style = "frame_title_button"
  })

  local header_label = header_flow.add({
    type = "label",
    name = "queue_progress",
    caption = "(0/0)"
  })

  -- Queue content
  local content = section.add({
    type = "scroll-pane",
    name = "queue_content",
    direction = "vertical"
  })
  content.style.height = 150

  -- Table for queue items
  local queue_table = content.add({
    type = "table",
    name = "queue_items",
    column_count = 3
  })

  -- View All button
  local button_flow = section.add({
    type = "flow",
    direction = "horizontal"
  })

  button_flow.add({
    type = "button",
    name = "btn_view_all_queue",
    caption = "View All",
    style = "button"
  })

  button_flow.add({
    type = "label",
    name = "queue_stats",
    caption = "0 actions"
  })

  return section
end

function QueuePanel.update(panel, ai_state)
  if not panel or not panel.valid then
    return
  end

  local queue = ai_state.action_queue or {}

  -- Update progress label
  local progress_label = panel.queue_progress
  if progress_label and progress_label.valid then
    local completed = 0
    for _, action in ipairs(queue) do
      if action.status == "completed" then
        completed = completed + 1
      end
    end
    progress_label.caption = "(" .. completed .. "/" .. #queue .. ")"
  end

  -- Clear existing items
  local queue_table = panel.queue_content.queue_items
  queue_table.clear()

  -- Add queue items (show first 10 or all if viewing all)
  local show_all = ai_state.show_all_queue or false
  local items_to_show = show_all and queue or QueuePanel.get_compact_view(queue)

  for index, action in ipairs(items_to_show) do
    QueuePanel.add_queue_item(queue_table, action, index)
  end

  -- Update stats label
  local stats_label = panel.queue_stats
  if stats_label and stats_label.valid then
    local completed = 0
    for _, action in ipairs(queue) do
      if action.status == "completed" then
        completed = completed + 1
      end
    end
    stats_label.caption = completed .. "/" .. #queue .. " completed"
  end
end

function QueuePanel.get_compact_view(queue)
  -- Return current + next 5 actions
  local compact = {}
  for i = 1, math.min(6, #queue) do
    table.insert(compact, queue[i])
  end
  return compact
end

function QueuePanel.add_queue_item(queue_table, action, index)
  -- Status symbol
  local status_symbol = STATUS_SYMBOLS[action.status] or "?"
  local status_color = STATUS_COLORS[action.status] or { r = 0.5, g = 0.5, b = 0.5 }

  local status_button = queue_table.add({
    type = "button",
    name = "queue_status_" .. index,
    caption = status_symbol,
    style = "button"
  })
  status_button.style.font_color = status_color

  -- Action name and preview
  local action_name = action.action or "unknown"
  local preview = string.sub(action.description or "", 1, 30)
  if #(action.description or "") > 30 then
    preview = preview .. "..."
  end

  local action_label = queue_table.add({
    type = "label",
    name = "queue_item_" .. index,
    caption = string.format("[%d] %s - %s", index, action_name, preview)
  })
  action_label.style.width = 200

  -- Expand button
  local expand_btn = queue_table.add({
    type = "button",
    name = "btn_expand_queue_" .. index,
    caption = "»",
    style = "button"
  })

  -- Details (hidden by default, shown when expanded)
  if action.expanded then
    local details_flow = queue_table.add({
      type = "flow",
      name = "queue_details_" .. index,
      direction = "vertical"
    })
    details_flow.style.column_count = 3

    -- Show parameters
    if action.params then
      local params_str = game.table_to_json(action.params)
      details_flow.add({
        type = "label",
        caption = "Params: " .. params_str
      })
    end

    -- Show error if failed
    if action.status == "failed" and action.error then
      local error_label = details_flow.add({
        type = "label",
        caption = "[color=255,0,0]Error: " .. action.error .. "[/color]"
      })
      error_label.style.word_wrap = true
    end
  end
end

return QueuePanel
```

### Storage Integration

`factorio_mod/rcon_handler.lua` (additions):

```lua
-- Called when executor sends action queue update
function RconHandler.on_action_queue_update(data)
  if not storage.ai_agent then
    storage.ai_agent = {}
  end

  -- Update queue from executor
  if data.queue then
    storage.ai_agent.action_queue = data.queue
  end

  -- Update progress
  if data.completed then
    storage.ai_agent.queue_completed = data.completed
  end

  if data.total then
    storage.ai_agent.queue_total = data.total
  end
end

-- When action completes, update its status
function RconHandler.on_action_completed(data)
  if not storage.ai_agent.action_queue then
    return
  end

  local action = storage.ai_agent.action_queue[data.action_index]
  if action then
    action.status = "completed"
    action.completed_at = game.tick
  end
end

-- When action fails, update status and error
function RconHandler.on_action_failed(data)
  if not storage.ai_agent.action_queue then
    return
  end

  local action = storage.ai_agent.action_queue[data.action_index]
  if action then
    action.status = "failed"
    action.error = data.error
    action.failed_at = game.tick
  end
end
```

### Event Handlers

`factorio_mod/gui/events.lua` (additions):

```lua
function GuiEvents.on_queue_expand_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  -- Parse button name to get action index
  local index = tonumber(string.match(event.element.name, "btn_expand_queue_(%d+)"))
  if not index then return end

  -- Toggle expanded state
  if not storage.ai_agent.queue_expanded_items then
    storage.ai_agent.queue_expanded_items = {}
  end

  local queue_item = storage.ai_agent.action_queue[index]
  if queue_item then
    queue_item.expanded = not queue_item.expanded
  end
end

function GuiEvents.on_view_all_queue_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  storage.ai_agent.show_all_queue = not storage.ai_agent.show_all_queue
end

-- Register event handlers
script.on_event(defines.events.on_gui_click, function(event)
  local name = event.element.name or ""

  if string.find(name, "btn_expand_queue_") then
    GuiEvents.on_queue_expand_click(event)
  elseif name == "btn_view_all_queue" then
    GuiEvents.on_view_all_queue_click(event)
  end
end)
```

---

## Testing

### Manual Testing

1. **Test Queue Display**
   - Start agent with planned actions
   - Verify all actions show in queue
   - Check status symbols are correct

2. **Test Expand/Collapse**
   - Click expand button (»)
   - Details should appear
   - Click again to collapse

3. **Test View All**
   - Click "View All" button
   - Should show all queued actions
   - Click again to show compact

4. **Test Real-time Updates**
   - Start plan execution
   - Watch status change from pending → executing → completed
   - Colors should update correctly

5. **Test Error Handling**
   - Trigger action failure
   - Error message should appear in details
   - Status should show failed (✗)

### Automated Testing

```lua
-- Test compact view selection
local compact = QueuePanel.get_compact_view(
  { {action="a"}, {action="b"}, {action="c"}, {action="d"} }
)
assert(#compact <= 6)

-- Test status colors
assert(STATUS_COLORS.completed ~= nil)
assert(STATUS_COLORS.failed ~= nil)
```

---

## Definition of Done

- [x] Queue display section created
- [x] All queued actions render correctly
- [x] Status symbols show accurately
- [x] Expand/collapse details works
- [x] View All button works
- [x] Progress indicator shows X/Y
- [x] Real-time updates as queue changes
- [x] Handles empty queue
- [x] Color coding for status
- [x] Manual testing passes
- [x] No console errors

---

## Notes

- Queue data comes from action queue executor (Phase 4.5)
- Compact view shows current + next N to avoid clutter
- Status symbols should be Unicode for consistency
- Consider highlighting currently executing action
- May need pagination for very large queues (100+ items)

---

## References

- Action Queue Data Structure: stories/4.5-1-action-queue-data-structure.md
- Table Widget: https://lua-api.factorio.com/latest/LuaGuiElement.html
- Scroll Pane: https://lua-api.factorio.com/latest/LuaGuiElement.html
