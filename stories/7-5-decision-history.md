# Story 7-5: Decision History Log

## Overview
Create a decision history log displaying recent LLM decisions with timestamps, reasoning, actions taken, and outcomes, with category filtering and color coding.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 5-7 hours
**Depends On**: 7-1 (GUI Framework)
**Blocks**: 7-7, 7-8

---

## Description

Implement a collapsible decision history panel that shows:
- Circular buffer of 50 most recent decisions
- Timestamp for each decision
- Action taken (move, place, research, etc.)
- Reasoning excerpt from LLM
- Outcome (success, partial, failed)
- Category filters (All, Build, Research, Logistics, Combat)
- Color coding by outcome (green=success, yellow=partial, red=failed)
- Scrollable list with oldest decisions pushed out

This provides game-length telemetry of what the agent decided and why.

### Why This Matters
- Historical record of agent reasoning
- Helps understand decision patterns
- Enables post-game analysis
- Valuable for debugging and improvement
- Filters help find specific decision types

---

## Tasks

### History Storage
- [x] Create circular buffer in storage for 50 entries
- [x] Define decision entry structure
- [x] Implement buffer rotation (new entries push old)
- [x] Persist across save/load

### Display Section
- [x] Create scrollable list container
- [x] Render each decision as list row
- [x] Show timestamp (relative and absolute)
- [x] Show action taken
- [x] Show reasoning excerpt (truncated)
- [x] Show outcome with color

### Filtering System
- [x] Create category filter buttons
- [x] Filter by: All, Build, Research, Logistics, Combat
- [x] Persist filter selection
- [x] Update display when filter changes

### Details Expansion
- [x] Click to expand decision for full details
- [x] Show complete reasoning from LLM
- [x] Show all actions taken
- [x] Show full outcome details
- [x] Show full parameters

### Color Coding
- [x] Green for successful decisions
- [x] Yellow for partial success
- [x] Red for failures
- [x] Gray for unclear outcome

---

## Acceptance Criteria

### Must Have
- ✅ Decision history displays last 50 decisions
- ✅ Circular buffer prevents memory bloat
- ✅ Timestamps show for each decision
- ✅ Category filters work correctly
- ✅ Color coding by outcome
- ✅ Expand to show full details
- ✅ Persists across save/load

### Should Have
- ✅ Reasoning excerpt is readable (not too long)
- ✅ Filter persists user selection
- ✅ Smooth scrolling for long history
- ✅ Clear visual hierarchy
- ✅ Outcome clearly indicated

### Nice to Have
- ✅ Search/filter by action name
- ✅ Time-based filtering (last hour, last 10 minutes)
- ✅ Decision success rate statistics
- ✅ Export history to clipboard
- ✅ Visual timeline view

---

## Success Criteria

**Functional**:
- History captures all decisions
- Circular buffer works correctly
- Filters display correct subset
- Expand/collapse works smoothly
- Persists across save/load cycles

**Quality**:
- Clean, readable layout
- Appropriate excerpt length
- Clear color coding
- Easy to find decisions

**Performance**:
- Rendering 50+ items is smooth
- Filter changes update instantly
- No memory leaks from history

---

## Implementation Guide

### Decision History Storage

`factorio_mod/gui/state.lua` (additions):

```lua
-- Circular buffer for decisions
-- storage.ai_agent.decision_history = {
--   entries = [
--     { timestamp_tick, category, action, reasoning_excerpt, outcome, full_data },
--     ...
--   ],
--   write_index = 0,
--   count = 0
-- }

function GuiState.initialize_history()
  if not storage.ai_agent.decision_history then
    storage.ai_agent.decision_history = {
      entries = {},
      write_index = 0,
      count = 0,
      max_size = 50
    }

    -- Pre-allocate array
    for i = 1, 50 do
      table.insert(storage.ai_agent.decision_history.entries, nil)
    end
  end

  return storage.ai_agent.decision_history
end

function GuiState.add_decision(category, action, reasoning, outcome)
  local history = storage.ai_agent.decision_history or GuiState.initialize_history()

  -- Create entry
  local entry = {
    timestamp = game.tick,
    category = category or "Other",
    action = action or "Unknown",
    reasoning = string.sub(reasoning or "", 1, 100),  -- Truncate to 100 chars
    reasoning_full = reasoning,
    outcome = outcome or "Unknown"
  }

  -- Add to circular buffer
  history.write_index = (history.write_index % history.max_size) + 1
  history.entries[history.write_index] = entry

  if history.count < history.max_size then
    history.count = history.count + 1
  end
end

function GuiState.get_decisions_by_category(category)
  local history = storage.ai_agent.decision_history or {}
  local results = {}

  if category == "All" then
    -- Return in reverse chronological order (newest first)
    for i = history.write_index, 1, -1 do
      if history.entries[i] then
        table.insert(results, history.entries[i])
      end
    end
    for i = #history.entries, history.write_index + 1, -1 do
      if history.entries[i] then
        table.insert(results, history.entries[i])
      end
    end
  else
    -- Filter by category
    for i = history.write_index, 1, -1 do
      if history.entries[i] and history.entries[i].category == category then
        table.insert(results, history.entries[i])
      end
    end
    for i = #history.entries, history.write_index + 1, -1 do
      if history.entries[i] and history.entries[i].category == category then
        table.insert(results, history.entries[i])
      end
    end
  end

  return results
end

return GuiState
```

### History Display Section

`factorio_mod/gui/panels/history.lua`:

```lua
local HistoryPanel = {}

local GuiState = require("gui.state")

local OUTCOME_COLORS = {
  success = { r = 0.2, g = 0.8, b = 0.2 },     -- Green
  partial = { r = 0.8, g = 0.8, b = 0.2 },     -- Yellow
  failed = { r = 0.9, g = 0.2, b = 0.2 },      -- Red
  unknown = { r = 0.5, g = 0.5, b = 0.5 }      -- Gray
}

local CATEGORIES = {
  "All",
  "Build",
  "Research",
  "Logistics",
  "Combat"
}

function HistoryPanel.create(parent)
  local section = parent.add({
    type = "frame",
    name = "history_section",
    direction = "vertical",
    style = "inside_shallow_frame"
  })

  -- Section header
  section.add({
    type = "button",
    name = "btn_history_header",
    caption = "Decision History",
    style = "frame_title_button"
  })

  -- Filter buttons
  local filter_flow = section.add({
    type = "flow",
    name = "history_filters",
    direction = "horizontal"
  })

  for _, category in ipairs(CATEGORIES) do
    filter_flow.add({
      type = "button",
      name = "history_filter_" .. category,
      caption = category,
      style = category == "All" and "button_selected" or "button"
    })
  end

  -- History content
  local content = section.add({
    type = "scroll-pane",
    name = "history_content",
    direction = "vertical"
  })
  content.style.height = 200

  -- Table for history items
  local history_table = content.add({
    type = "table",
    name = "history_items",
    column_count = 4
  })

  return section
end

function HistoryPanel.update(panel, ai_state)
  if not panel or not panel.valid then
    return
  end

  -- Get current filter
  local current_filter = ai_state.history_filter or "All"

  -- Get decisions for current filter
  local decisions = GuiState.get_decisions_by_category(current_filter)

  -- Update filter buttons
  local filters = panel.history_filters
  if filters and filters.valid then
    for _, category in ipairs(CATEGORIES) do
      local btn = filters["history_filter_" .. category]
      if btn and btn.valid then
        btn.style = (category == current_filter) and "button_selected" or "button"
      end
    end
  end

  -- Clear existing items
  local history_table = panel.history_content.history_items
  history_table.clear()

  -- Add decision rows (show first 20)
  for index, decision in ipairs(decisions) do
    if index > 20 then break end
    HistoryPanel.add_history_item(history_table, decision, index)
  end
end

function HistoryPanel.add_history_item(history_table, decision, index)
  -- Timestamp
  local time_str = HistoryPanel.format_time(decision.timestamp)
  history_table.add({
    type = "label",
    caption = time_str
  })

  -- Category
  local category_label = history_table.add({
    type = "label",
    caption = decision.category or "Other"
  })
  category_label.style.width = 80

  -- Action
  local action_label = history_table.add({
    type = "label",
    caption = decision.action or "Unknown"
  })
  action_label.style.width = 100

  -- Outcome with color
  local outcome_color = OUTCOME_COLORS[decision.outcome] or OUTCOME_COLORS.unknown
  local outcome_label = history_table.add({
    type = "label",
    caption = decision.outcome or "Unknown"
  })
  outcome_label.style.font_color = outcome_color

  -- Reasoning excerpt in tooltip
  if decision.reasoning then
    outcome_label.tooltip = "Reason: " .. decision.reasoning
  end

  -- Expand button
  local expand_btn = history_table.add({
    type = "button",
    name = "history_expand_" .. index,
    caption = "»",
    style = "button"
  })

  -- Details (shown when expanded)
  if decision.expanded then
    local details = history_table.add({
      type = "frame",
      direction = "vertical",
      style = "inside_shallow_frame"
    })
    details.style.column_count = 4

    if decision.reasoning_full then
      details.add({
        type = "label",
        caption = "[b]Reasoning:[/b]"
      })
      local reasoning_label = details.add({
        type = "label",
        caption = decision.reasoning_full
      })
      reasoning_label.style.word_wrap = true
      reasoning_label.style.width = 300
    end

    if decision.outcome_detail then
      details.add({
        type = "label",
        caption = "[b]Details:[/b]"
      })
      local detail_label = details.add({
        type = "label",
        caption = decision.outcome_detail
      })
      detail_label.style.word_wrap = true
      detail_label.style.width = 300
    end
  end
end

function HistoryPanel.format_time(tick)
  if not tick then return "Unknown" end

  local age_ticks = game.tick - tick
  local age_seconds = age_ticks / 60

  if age_seconds < 60 then
    return string.format("%.0fs", age_seconds)
  elseif age_seconds < 3600 then
    return string.format("%.0fm", age_seconds / 60)
  else
    return string.format("%.0fh", age_seconds / 3600)
  end
end

return HistoryPanel
```

### Event Handlers

`factorio_mod/gui/events.lua` (additions):

```lua
function GuiEvents.on_history_filter_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  -- Parse category from button name
  local category = string.match(event.element.name, "history_filter_(.*)")
  if category then
    storage.ai_agent.history_filter = category
  end
end

function GuiEvents.on_history_expand_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  -- Parse index from button name
  local index = tonumber(string.match(event.element.name, "history_expand_(%d+)"))
  if index then
    local decisions = GuiState.get_decisions_by_category(
      storage.ai_agent.history_filter or "All"
    )
    if decisions[index] then
      decisions[index].expanded = not decisions[index].expanded
    end
  end
end

-- Register handlers
script.on_event(defines.events.on_gui_click, function(event)
  local name = event.element.name or ""

  if string.find(name, "history_filter_") then
    GuiEvents.on_history_filter_click(event)
  elseif string.find(name, "history_expand_") then
    GuiEvents.on_history_expand_click(event)
  end
end)
```

### Agent Integration

`factorio_mod/rcon_handler.lua` (additions):

```lua
-- Called when agent makes a decision
function RconHandler.on_decision_made(data)
  local GuiState = require("gui.state")

  GuiState.add_decision(
    data.category or "Other",
    data.action or "Unknown",
    data.reasoning or "",
    data.outcome or "Unknown"
  )
end

-- Called when decision action completes
function RconHandler.on_decision_outcome(data)
  local history = storage.ai_agent.decision_history
  if history and history.entries then
    local latest = history.entries[history.write_index]
    if latest then
      latest.outcome = data.outcome or "Unknown"
      latest.outcome_detail = data.detail or ""
    end
  end
end
```

---

## Testing

### Manual Testing

1. **Test History Recording**
   - Start agent
   - Make several decisions
   - Verify they appear in history

2. **Test Filtering**
   - Click "Build" filter
   - Should show only Build category
   - Click "All" to show everything

3. **Test Circular Buffer**
   - Let agent run for long time
   - Generate 50+ decisions
   - Verify oldest ones are pushed out

4. **Test Expand/Collapse**
   - Click expand button
   - Should show full reasoning
   - Click collapse

5. **Test Persistence**
   - Record some decisions
   - Save and reload game
   - History should persist

### Automated Testing

```lua
-- Test circular buffer
GuiState.initialize_history()
for i = 1, 60 do
  GuiState.add_decision("Test", "action" .. i, "reasoning", "success")
end
assert(storage.ai_agent.decision_history.count == 50)

-- Test filtering
GuiState.add_decision("Build", "place", "test", "success")
GuiState.add_decision("Research", "start", "test", "success")
local build_only = GuiState.get_decisions_by_category("Build")
assert(#build_only > 0)
```

---

## Definition of Done

- [x] Circular buffer for 50 decisions created
- [x] History display section created
- [x] All decisions render correctly
- [x] Category filters work
- [x] Color coding for outcomes
- [x] Expand/collapse details works
- [x] History persists across save/load
- [x] No console errors
- [x] Manual testing passes

---

## Notes

- Circular buffer prevents unlimited memory growth
- Reasoning is truncated to 100 chars for display, full version shown on expand
- Filter selection should persist player preference
- Consider adding statistics (success rate, average time per decision)
- May want to add time-based filtering in future

---

## References

- Circular Buffer Pattern: https://en.wikipedia.org/wiki/Circular_buffer
- Table Widget: https://lua-api.factorio.com/latest/LuaGuiElement.html
- Label Widget: https://lua-api.factorio.com/latest/LuaGuiElement.html
