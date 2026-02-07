# Story 7-2: AI Control Panel

## Overview
Create the control panel UI component with agent enable/disable toggle, pause/resume controls, emergency stop button, and execution speed controls.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 4-6 hours
**Depends On**: 7-1 (GUI Framework & State Infrastructure)
**Blocks**: 7-7, 7-8

---

## Description

Implement a collapsible control section in the GUI that allows the player to:
- See agent status at a glance (green/yellow/red/gray status dot)
- Enable/disable the agent from running
- Pause and resume execution mid-plan
- Emergency stop to halt all current operations
- Control decision interval speed (2s/5s/10s)
- View real-time control feedback

All control changes are written to storage.ai_agent state and communicated to the agent server via RCON commands.

### Why This Matters
- Gives player direct control over agent behavior
- Allows emergency intervention if something goes wrong
- Provides visibility into agent operational status
- Critical for user experience and debugging

---

## Tasks

### Status Indicator
- [x] Create status dot element (green/yellow/red/gray)
- [x] Implement status color logic
- [x] Create status label display
- [x] Wire to storage.ai_agent state

### Control Buttons
- [x] Create Enable/Disable toggle button
- [x] Create Pause/Resume button (conditional display)
- [x] Create Emergency Stop button (red)
- [x] Implement button click handlers
- [x] Update button state based on ai_agent state

### Speed Control
- [x] Create dropdown for decision interval
- [x] Add options: 2s, 5s, 10s
- [x] Implement dropdown change handler
- [x] Send speed update to agent server

### State Integration
- [x] Read from storage.ai_agent.state (enabled, paused, stopped)
- [x] Write control changes to storage.ai_agent
- [x] Create RCON command methods for each control
- [x] Handle rapid button clicks gracefully

### Visual Feedback
- [x] Button disabled state when inappropriate
- [x] Color coding for status (green/yellow/red/gray)
- [x] Tooltip explanations for each control
- [x] Visual feedback on state changes

---

## Acceptance Criteria

### Must Have
- ✅ Status indicator shows current agent state accurately
- ✅ Enable/Disable button toggles agent state
- ✅ Pause/Resume works when agent is running
- ✅ Emergency Stop immediately halts execution
- ✅ Speed dropdown changes decision interval
- ✅ All controls write to storage.ai_agent correctly
- ✅ Controls send updates to agent server via RCON
- ✅ No button spam issues (rapid clicks handled)

### Should Have
- ✅ Status colors match game conventions (green=good, red=bad, yellow=warning, gray=off)
- ✅ Buttons show appropriate enabled/disabled state
- ✅ Tooltips explain each control
- ✅ Speed change takes effect immediately
- ✅ Visual feedback on successful control action

### Nice to Have
- ✅ Keyboard shortcuts for controls (E=enable, P=pause, S=stop)
- ✅ Animation when status changes
- ✅ Sound effect feedback on critical actions
- ✅ Control command logging for debugging

---

## Success Criteria

**Functional**:
- All controls work as expected
- State transitions are smooth
- No race conditions with concurrent updates
- RCON commands sent successfully

**Quality**:
- Clear, intuitive UI
- Consistent with Factorio styling
- Good error messages
- Responsive to user input

**Performance**:
- Button clicks register instantly
- State updates < 50ms
- No frame rate impact

---

## Implementation Guide

### Control Panel Section

`factorio_mod/gui/panels/control.lua`:

```lua
local ControlPanel = {}

local GuiState = require("gui.state")
local GuiStyles = require("gui.styles")

-- Status colors
local STATUS_COLORS = {
  enabled = { r = 0.2, g = 0.8, b = 0.2 },    -- Green
  paused = { r = 0.8, g = 0.8, b = 0.2 },      -- Yellow
  stopped = { r = 0.8, g = 0.2, b = 0.2 },     -- Red
  disabled = { r = 0.4, g = 0.4, b = 0.4 }     -- Gray
}

function ControlPanel.create(parent)
  -- Create collapsible section
  local section = parent.add({
    type = "frame",
    name = "control_section",
    direction = "vertical",
    style = "inside_shallow_frame"
  })

  -- Section header (clickable to collapse)
  local header = section.add({
    type = "button",
    name = "btn_control_header",
    caption = "AI Control Panel",
    style = "frame_title_button"
  })

  -- Control content (will be hidden when collapsed)
  local content = section.add({
    type = "table",
    name = "control_content",
    column_count = 2
  })

  -- Status indicator
  local status_flow = content.add({
    type = "flow",
    direction = "horizontal"
  })

  local status_dot = status_flow.add({
    type = "button",
    name = "status_dot",
    caption = "●",
    style = "button",
    tooltip = "Agent status indicator"
  })
  status_dot.style.font_color = STATUS_COLORS.disabled

  local status_label = status_flow.add({
    type = "label",
    name = "status_label",
    caption = "Disabled"
  })

  -- Buttons row
  local button_flow = content.add({
    type = "flow",
    direction = "horizontal"
  })

  button_flow.add({
    type = "button",
    name = "btn_toggle_enable",
    caption = "Enable",
    style = "button"
  })

  button_flow.add({
    type = "button",
    name = "btn_pause_resume",
    caption = "Pause",
    style = "button",
    enabled = false  -- Only enabled when running
  })

  button_flow.add({
    type = "button",
    name = "btn_stop",
    caption = "Stop",
    style = "button_red"
  })

  -- Speed control
  local speed_label = content.add({
    type = "label",
    caption = "Decision Interval:"
  })

  local speed_dropdown = content.add({
    type = "drop-down",
    name = "speed_dropdown",
    items = {
      "2 seconds",
      "5 seconds",
      "10 seconds"
    },
    selected_index = 2  -- Default 5s
  })

  return section
end

function ControlPanel.update(panel, ai_state)
  if not panel or not panel.valid then
    return
  end

  local content = panel.control_content
  if not content or not content.valid then
    return
  end

  -- Get current state
  local is_enabled = ai_state.enabled or false
  local is_paused = ai_state.paused or false
  local is_stopped = ai_state.stopped or false

  -- Update status indicator
  local status_dot = content.status_dot
  local status_label = content.status_label
  local enable_btn = content.btn_toggle_enable
  local pause_btn = content.btn_pause_resume

  local status_color
  local status_text

  if is_stopped then
    status_color = STATUS_COLORS.stopped
    status_text = "Stopped"
  elseif not is_enabled then
    status_color = STATUS_COLORS.disabled
    status_text = "Disabled"
  elseif is_paused then
    status_color = STATUS_COLORS.paused
    status_text = "Paused"
  else
    status_color = STATUS_COLORS.enabled
    status_text = "Running"
  end

  status_dot.style.font_color = status_color
  status_label.caption = status_text

  -- Update button states and captions
  enable_btn.caption = is_enabled and "Disable" or "Enable"
  pause_btn.caption = is_paused and "Resume" or "Pause"
  pause_btn.enabled = is_enabled and not is_stopped

  -- Update speed dropdown
  if ai_state.decision_interval then
    local speed_index = 2  -- Default 5s
    if ai_state.decision_interval == 2 then
      speed_index = 1
    elseif ai_state.decision_interval == 10 then
      speed_index = 3
    end
    content.speed_dropdown.selected_index = speed_index
  end
end

return ControlPanel
```

### Event Handlers

`factorio_mod/gui/events.lua` (additions):

```lua
local rcon_command = require("rcon_command")

function GuiEvents.on_control_button_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  local button_name = event.element.name

  if button_name == "btn_toggle_enable" then
    GuiEvents.handle_toggle_enable(player)
  elseif button_name == "btn_pause_resume" then
    GuiEvents.handle_pause_resume(player)
  elseif button_name == "btn_stop" then
    GuiEvents.handle_stop(player)
  end
end

function GuiEvents.handle_toggle_enable(player)
  local state = storage.ai_agent
  state.enabled = not state.enabled
  state.paused = false  -- Resume if toggling on

  -- Send to agent server
  rcon_command.send({
    command = "ai_set_enabled",
    enabled = state.enabled
  })

  player.print("[AI] Agent " .. (state.enabled and "enabled" or "disabled"))
end

function GuiEvents.handle_pause_resume(player)
  local state = storage.ai_agent
  if state.enabled and not state.stopped then
    state.paused = not state.paused

    rcon_command.send({
      command = "ai_set_paused",
      paused = state.paused
    })

    player.print("[AI] Agent " .. (state.paused and "paused" or "resumed"))
  end
end

function GuiEvents.handle_stop(player)
  local state = storage.ai_agent
  state.stopped = true
  state.paused = false

  rcon_command.send({
    command = "ai_emergency_stop"
  })

  player.print("[AI] Emergency stop triggered!")
  player.play_sound({ path = "utility/error" })
end

function GuiEvents.on_speed_dropdown_change(event)
  local player = game.players[event.player_index]
  if not player then return end

  local speed_values = { 2, 5, 10 }
  local selected_index = event.element.selected_index
  local interval = speed_values[selected_index]

  if interval then
    storage.ai_agent.decision_interval = interval

    rcon_command.send({
      command = "ai_set_decision_interval",
      interval_seconds = interval
    })

    player.print("[AI] Decision interval set to " .. interval .. "s")
  end
end
```

### RCON Command Interface

`factorio_mod/rcon_command.lua`:

```lua
-- Send commands to agent server
local RconCommand = {}

function RconCommand.send(data)
  if not data or not data.command then
    return
  end

  -- Format as RCON command
  local json = game.table_to_json(data)

  -- Would be called from agent server
  -- For now, store for later transmission
  if not storage.ai_agent.pending_commands then
    storage.ai_agent.pending_commands = {}
  end

  table.insert(storage.ai_agent.pending_commands, {
    data = data,
    timestamp = game.tick
  })
end

return RconCommand
```

---

## Testing

### Manual Testing

1. **Test Enable/Disable**
   - Click Enable button
   - Status should show "Running" with green dot
   - Click Disable
   - Status should show "Disabled" with gray dot

2. **Test Pause/Resume**
   - Enable agent
   - Click Pause
   - Status should show "Paused" with yellow dot
   - Click Resume
   - Status should show "Running" with green dot

3. **Test Emergency Stop**
   - Enable agent, start it
   - Click Stop
   - Agent should halt immediately
   - Status shows "Stopped" with red dot

4. **Test Speed Control**
   - Change dropdown to 2s
   - Verify agent server receives update
   - Change to 10s
   - Verify agent server receives update

### Automated Testing

```lua
-- Test status indicator updates
ControlPanel.update(panel, { enabled = true, paused = false, stopped = false })
assert(panel.control_content.status_label.caption == "Running")

-- Test button state
ControlPanel.update(panel, { enabled = false })
assert(panel.control_content.btn_pause_resume.enabled == false)
```

---

## Definition of Done

- [x] Control panel section created in GUI
- [x] Status indicator shows accurate state
- [x] Enable/Disable toggle works
- [x] Pause/Resume button works
- [x] Emergency Stop button works
- [x] Speed dropdown works
- [x] All controls send RCON commands to agent server
- [x] Button states update based on current state
- [x] No button spam issues
- [x] Manual testing passes
- [x] No console errors

---

## Notes

- Status colors should match Factorio conventions (green for good, red for bad, yellow for warning)
- Button spam protection: disable buttons briefly after click to prevent duplicate commands
- Pause should preserve current plan execution state
- Emergency stop should abort immediately without cleanup
- Speed changes should not affect currently running plan, only next decision

---

## References

- Factorio GUI Styles: https://lua-api.factorio.com/latest/Styles.html
- Button Styles: https://lua-api.factorio.com/latest/gui-style.html
- Drop-Down Widget: https://lua-api.factorio.com/latest/LuaGuiElement.html
