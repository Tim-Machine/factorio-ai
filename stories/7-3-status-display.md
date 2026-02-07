# Story 7-3: Current Status Display

## Overview
Create a status display section showing current agent action, goal, last decision timestamp, API connection status, and stall warnings.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 3-4 hours
**Depends On**: 7-1 (GUI Framework & State Infrastructure)
**Blocks**: 7-8

---

## Description

Implement a real-time status section that shows:
- Current action being executed
- Current high-level goal
- Last decision timestamp with human-readable relative time (e.g., "3 seconds ago")
- API/Connection status indicator
- Automatic stall warning if no decision received for >30 seconds

This provides player feedback on what the agent is actively doing and alerts if something appears stuck.

### Why This Matters
- Gives player confidence agent is working
- Helps identify when agent gets stuck
- Shows connection health
- Enables quick debugging of issues

---

## Tasks

### Display Elements
- [x] Create Current Action label
- [x] Create Current Goal label
- [x] Create Last Decision timestamp display
- [x] Create API Status indicator
- [x] Create Stall Warning panel (collapsible)

### Status Updates
- [x] Implement real-time action update
- [x] Implement real-time goal update
- [x] Implement timestamp update with relative time formatting
- [x] Implement API status polling
- [x] Implement stall detection (>30s since last decision)

### Time Formatting
- [x] Format as "X seconds ago"
- [x] Format as "X minutes ago"
- [x] Format as "now" for <1 second
- [x] Color code stale updates (yellow if >10s, red if >30s)

### Stall Detection
- [x] Track last decision time in storage
- [x] Detect if no decision for >30 seconds
- [x] Show warning with time stalled
- [x] Provide suggestion to check connection

---

## Acceptance Criteria

### Must Have
- ✅ Current Action displays what agent is doing
- ✅ Current Goal displays high-level objective
- ✅ Last Decision timestamp shows relative time
- ✅ API Status shows green/yellow/red based on connection
- ✅ Stall warning appears if no decision for 30 seconds
- ✅ All fields update in real-time from storage
- ✅ Time formatting is human-readable

### Should Have
- ✅ Relative time updates automatically
- ✅ Color coding for stale data (yellow >10s, red >30s)
- ✅ Smooth UI updates without flickering
- ✅ Helpful tooltip explanations

### Nice to Have
- ✅ Animation when action changes
- ✅ Countdown timer for next decision
- ✅ Historical view of recent decisions
- ✅ Decision count statistics

---

## Success Criteria

**Functional**:
- Status displays update in real-time
- Stall detection works accurately
- Time formatting is correct
- API status reflects connection health

**Quality**:
- Clear, easy to read layout
- Appropriate color coding
- No visual glitches or flickering
- Helpful for debugging

**Performance**:
- Updates < 10ms per tick
- No memory leaks from time tracking
- Display updates at smooth cadence

---

## Implementation Guide

### Status Display Section

`factorio_mod/gui/panels/status.lua`:

```lua
local StatusPanel = {}

local GuiStyles = require("gui.styles")

local STATUS_COLORS = {
  good = { r = 0.2, g = 0.8, b = 0.2 },      -- Green
  warning = { r = 0.8, g = 0.8, b = 0.2 },   -- Yellow
  error = { r = 0.8, g = 0.2, b = 0.2 },     -- Red
  neutral = { r = 0.6, g = 0.6, b = 0.6 }    -- Gray
}

function StatusPanel.create(parent)
  local section = parent.add({
    type = "frame",
    name = "status_section",
    direction = "vertical",
    style = "inside_shallow_frame"
  })

  -- Section header
  local header = section.add({
    type = "button",
    name = "btn_status_header",
    caption = "Status Display",
    style = "frame_title_button"
  })

  -- Status content
  local content = section.add({
    type = "table",
    name = "status_content",
    column_count = 2
  })

  -- Current Action
  content.add({
    type = "label",
    caption = "Action:"
  })
  local action_label = content.add({
    type = "label",
    name = "current_action",
    caption = "Idle"
  })
  action_label.style.width = 200

  -- Current Goal
  content.add({
    type = "label",
    caption = "Goal:"
  })
  local goal_label = content.add({
    type = "label",
    name = "current_goal",
    caption = "None"
  })
  goal_label.style.width = 200

  -- Last Decision
  content.add({
    type = "label",
    caption = "Last Decision:"
  })
  local decision_label = content.add({
    type = "label",
    name = "last_decision",
    caption = "Never"
  })

  -- API Status
  content.add({
    type = "label",
    caption = "API Status:"
  })
  local api_status = content.add({
    type = "flow",
    name = "api_status_flow",
    direction = "horizontal"
  })
  local api_dot = api_status.add({
    type = "button",
    name = "api_status_dot",
    caption = "●",
    style = "button",
    tooltip = "API connection status"
  })
  api_dot.style.font_color = STATUS_COLORS.neutral
  api_status.add({
    type = "label",
    name = "api_status_label",
    caption = "Unknown"
  })

  -- Stall Warning (hidden by default)
  local stall_warning = section.add({
    type = "frame",
    name = "stall_warning",
    direction = "vertical",
    style = "inner_frame",
    visible = false
  })
  stall_warning.style.border_color = STATUS_COLORS.error

  stall_warning.add({
    type = "label",
    caption = "[img=utility.warning_icon] Agent Stalled!",
    style = "heading_3_label"
  })

  local stall_info = stall_warning.add({
    type = "label",
    name = "stall_info",
    caption = "No decision for 30+ seconds"
  })
  stall_info.style.word_wrap = true

  stall_warning.add({
    type = "label",
    caption = "Check server connection or logs"
  })

  return section
end

function StatusPanel.update(panel, ai_state)
  if not panel or not panel.valid then
    return
  end

  local content = panel.status_content
  if not content or not content.valid then
    return
  end

  -- Update current action
  local current_action = content.current_action
  if current_action and current_action.valid then
    local action_text = ai_state.current_action or "Idle"
    if #action_text > 40 then
      action_text = string.sub(action_text, 1, 37) .. "..."
    end
    current_action.caption = action_text
  end

  -- Update current goal
  local current_goal = content.current_goal
  if current_goal and current_goal.valid then
    local goal_text = ai_state.current_goal or "None"
    if #goal_text > 40 then
      goal_text = string.sub(goal_text, 1, 37) .. "..."
    end
    current_goal.caption = goal_text
  end

  -- Update last decision timestamp
  local decision_label = content.last_decision
  if decision_label and decision_label.valid then
    local relative_time = StatusPanel.format_relative_time(ai_state.last_decision_time)
    decision_label.caption = relative_time

    -- Color code based on age
    if ai_state.last_decision_time then
      local age_seconds = game.tick / 60 - (ai_state.last_decision_time / 60)
      if age_seconds > 30 then
        decision_label.style.font_color = STATUS_COLORS.error
      elseif age_seconds > 10 then
        decision_label.style.font_color = STATUS_COLORS.warning
      else
        decision_label.style.font_color = STATUS_COLORS.good
      end
    else
      decision_label.style.font_color = STATUS_COLORS.neutral
    end
  end

  -- Update API status
  local api_flow = content.api_status_flow
  if api_flow and api_flow.valid then
    local api_dot = api_flow.api_status_dot
    local api_label = api_flow.api_status_label

    local api_connected = ai_state.api_connected or false
    local api_status_text = ai_state.api_status or "Unknown"

    if api_dot and api_dot.valid then
      if api_connected then
        api_dot.style.font_color = STATUS_COLORS.good
      else
        api_dot.style.font_color = STATUS_COLORS.error
      end
    end

    if api_label and api_label.valid then
      api_label.caption = api_status_text
    end
  end

  -- Update stall warning
  local stall_warning = panel.stall_warning
  if stall_warning and stall_warning.valid then
    if ai_state.last_decision_time then
      local age_seconds = (game.tick - ai_state.last_decision_time) / 60
      if age_seconds > 30 then
        stall_warning.visible = true
        local stall_info = stall_warning.stall_info
        if stall_info and stall_info.valid then
          stall_info.caption = string.format("No decision for %.0f seconds", age_seconds)
        end
      else
        stall_warning.visible = false
      end
    else
      stall_warning.visible = false
    end
  end
end

function StatusPanel.format_relative_time(tick)
  if not tick or tick == 0 then
    return "Never"
  end

  local age_ticks = game.tick - tick
  local age_seconds = age_ticks / 60

  if age_seconds < 1 then
    return "now"
  elseif age_seconds < 60 then
    return string.format("%.0f seconds ago", age_seconds)
  elseif age_seconds < 3600 then
    local minutes = math.floor(age_seconds / 60)
    return string.format("%d minute%s ago", minutes, minutes == 1 and "" or "s")
  else
    local hours = math.floor(age_seconds / 3600)
    return string.format("%d hour%s ago", hours, hours == 1 and "" or "s")
  end
end

return StatusPanel
```

### Integration with Main GUI

`factorio_mod/gui/main.lua` (additions):

```lua
-- In GuiManager.create_panel()
local StatusPanel = require("gui.panels.status")

function GuiManager.create_panel(player)
  -- ... existing code ...

  local status_section = StatusPanel.create(content)
end

-- Add status update to gui update function
function GuiManager.update_panel(player)
  local ai_state = storage.ai_agent or {}

  local panel = GuiManager.panels[player.index]
  if panel and panel.valid then
    local status_section = panel.status_section
    if status_section and status_section.valid then
      StatusPanel.update(status_section, ai_state)
    end
  end
end
```

### State Updates from Agent

`factorio_mod/rcon_handler.lua`:

```lua
-- Called when agent server sends status updates
function RconHandler.on_status_update(data)
  if not storage.ai_agent then
    storage.ai_agent = {}
  end

  -- Update status fields
  if data.current_action then
    storage.ai_agent.current_action = data.current_action
  end

  if data.current_goal then
    storage.ai_agent.current_goal = data.current_goal
  end

  if data.decision_time then
    storage.ai_agent.last_decision_time = game.tick
  end

  if data.api_connected ~= nil then
    storage.ai_agent.api_connected = data.api_connected
  end

  if data.api_status then
    storage.ai_agent.api_status = data.api_status
  end
end
```

### Periodic Update Hook

`factorio_mod/control.lua` (additions):

```lua
-- Update GUI every tick to refresh times
script.on_nth_tick(1, function()
  if not storage.ai_agent or not storage.ai_agent.gui_state then
    return
  end

  for _, player in pairs(game.connected_players) do
    if storage.ai_agent.gui_state.visible then
      local gui_manager = require("gui.main")
      gui_manager.update_status_display(player)
    end
  end
end)
```

---

## Testing

### Manual Testing

1. **Test Current Action Display**
   - Start agent
   - Observe action changes in real-time
   - Verify text is truncated if too long

2. **Test Time Display**
   - Wait 5 seconds after last decision
   - Verify timestamp shows "5 seconds ago"
   - Wait 65 seconds
   - Verify shows "1 minute ago"

3. **Test Color Coding**
   - Recent decision (<10s): green text
   - Stale (10-30s): yellow text
   - Very stale (>30s): red text + stall warning

4. **Test API Status**
   - Start with connected API: green dot
   - Disconnect server: red dot
   - Reconnect: green dot

5. **Test Stall Warning**
   - Wait 30+ seconds with no decision
   - Warning panel appears
   - Close connection to trigger stall
   - Verify warning displays

### Automated Testing

```lua
-- Test time formatting
assert(StatusPanel.format_relative_time(nil) == "Never")
assert(StatusPanel.format_relative_time(game.tick) == "now")
assert(StatusPanel.format_relative_time(game.tick - 300) == "5 seconds ago")
```

---

## Definition of Done

- [x] Status display section created
- [x] Current Action label displays correctly
- [x] Current Goal label displays correctly
- [x] Last Decision timestamp shows and updates
- [x] Relative time formatting works correctly
- [x] API Status indicator shows connection health
- [x] Stall warning appears after 30 seconds of no decision
- [x] Color coding for stale data implemented
- [x] Real-time updates working
- [x] Manual testing passes
- [x] No console errors

---

## Notes

- Relative time should update every tick but only display changes
- Color coding helps quickly identify issues
- Stall detection is critical for user confidence
- API status should reflect actual server connectivity
- Consider rate-limiting GUI updates to avoid lag

---

## References

- Factorio Time: https://lua-api.factorio.com/latest/defines/html/defines.html
- Label Widget: https://lua-api.factorio.com/latest/LuaGuiElement.html
- Time Formatting: Standard Lua string patterns
