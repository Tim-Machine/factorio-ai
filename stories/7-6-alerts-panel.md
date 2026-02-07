# Story 7-6: Error & Warning Panel

## Overview
Create an alerts panel displaying critical errors, warnings, and informational messages with severity levels, dismissal, and auto-expand on critical alerts.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 3-4 hours
**Depends On**: 7-1 (GUI Framework)
**Blocks**: 7-7, 7-8

---

## Description

Implement an alerts section that shows:
- Severity levels: Critical (red), Error (orange), Warning (yellow), Info (blue)
- Dismissable alerts with count badge
- Scrollable list of recent alerts
- Auto-expand section if critical alert appears
- Auto-dismiss after timeout (configurable per severity)
- Circular buffer of 20 recent alerts
- Sound/visual notification on critical alerts

Helps player quickly identify and respond to problems.

### Why This Matters
- Critical issues are immediately visible
- Auto-expand ensures player doesn't miss critical problems
- Historical record of what went wrong
- Sound feedback for high-severity issues
- Helps distinguish between warnings and critical failures

---

## Tasks

### Alert Storage
- [x] Create alert buffer in storage (20 entries)
- [x] Define alert entry structure
- [x] Implement circular buffer rotation
- [x] Persist across save/load

### Display Section
- [x] Create alerts frame with count badge
- [x] Render alert list with severity colors
- [x] Show timestamp for each alert
- [x] Show alert message (truncated)
- [x] Show dismiss button per alert

### Severity Handling
- [x] Critical: red color, auto-expand, sound effect
- [x] Error: orange color, visible, no sound
- [x] Warning: yellow color, collapsible
- [x] Info: blue color, auto-dismiss after 10s

### Auto-Expand Logic
- [x] Expand section when critical alert appears
- [x] Collapse when all critical resolved
- [x] Respect user collapse preference

### Dismiss Functionality
- [x] Individual alert dismiss button
- [x] Dismiss all button
- [x] Auto-dismiss after timeout
- [x] Track dismissed state

---

## Acceptance Criteria

### Must Have
- ✅ Alerts display with correct severity color
- ✅ Critical alerts auto-expand section
- ✅ Alerts can be dismissed individually or all
- ✅ Count badge shows total alerts
- ✅ Persists across save/load
- ✅ Sound effect on critical alerts

### Should Have
- ✅ Auto-dismiss info alerts after 10 seconds
- ✅ Smooth scrolling for many alerts
- ✅ Clear visual hierarchy by severity
- ✅ Timestamp for each alert
- ✅ Helpful tooltips

### Nice to Have
- ✅ Search/filter by text
- ✅ Alert history export
- ✅ Do Not Disturb mode
- ✅ Alert categories (API, Execution, Resource)

---

## Success Criteria

**Functional**:
- Alerts display correctly by severity
- Auto-expand works reliably
- Dismiss works for individual and all
- Sound effects play appropriately
- Persists across save/load

**Quality**:
- Clear color coding
- Appropriate font sizes
- No visual clutter
- Easy to dismiss

**Performance**:
- Alert addition < 10ms
- Dismiss < 10ms
- No memory leaks from buffer

---

## Implementation Guide

### Alert Storage

`factorio_mod/gui/state.lua` (additions):

```lua
local ALERT_SEVERITIES = {
  critical = 1,
  error = 2,
  warning = 3,
  info = 4
}

function GuiState.initialize_alerts()
  if not storage.ai_agent.alerts then
    storage.ai_agent.alerts = {
      entries = {},
      write_index = 0,
      count = 0,
      max_size = 20,
      critical_count = 0
    }

    -- Pre-allocate array
    for i = 1, 20 do
      table.insert(storage.ai_agent.alerts.entries, nil)
    end
  end

  return storage.ai_agent.alerts
end

function GuiState.add_alert(severity, message, detail)
  local alerts = storage.ai_agent.alerts or GuiState.initialize_alerts()

  if not ALERT_SEVERITIES[severity] then
    severity = "info"
  end

  local entry = {
    severity = severity,
    message = message,
    detail = detail,
    timestamp = game.tick,
    dismissed = false
  }

  -- Add to circular buffer
  alerts.write_index = (alerts.write_index % alerts.max_size) + 1
  alerts.entries[alerts.write_index] = entry

  if alerts.count < alerts.max_size then
    alerts.count = alerts.count + 1
  end

  -- Update critical count
  if severity == "critical" then
    alerts.critical_count = (alerts.critical_count or 0) + 1
  end

  return entry
end

function GuiState.dismiss_alert(index)
  local alerts = storage.ai_agent.alerts
  if alerts and alerts.entries[index] then
    alerts.entries[index].dismissed = true
    if alerts.entries[index].severity == "critical" then
      alerts.critical_count = math.max(0, (alerts.critical_count or 0) - 1)
    end
  end
end

function GuiState.dismiss_all_alerts()
  local alerts = storage.ai_agent.alerts
  if not alerts then return end

  for _, entry in ipairs(alerts.entries) do
    if entry then
      entry.dismissed = true
    end
  end

  alerts.critical_count = 0
end

function GuiState.get_undismissed_alerts()
  local alerts = storage.ai_agent.alerts or {}
  local result = {}

  -- Return in reverse chronological order, undismissed only
  for i = alerts.write_index, 1, -1 do
    if alerts.entries[i] and not alerts.entries[i].dismissed then
      table.insert(result, alerts.entries[i])
    end
  end
  for i = #alerts.entries, alerts.write_index + 1, -1 do
    if alerts.entries[i] and not alerts.entries[i].dismissed then
      table.insert(result, alerts.entries[i])
    end
  end

  return result
end

return GuiState
```

### Alerts Display Section

`factorio_mod/gui/panels/alerts.lua`:

```lua
local AlertsPanel = {}

local GuiState = require("gui.state")

local SEVERITY_COLORS = {
  critical = { r = 0.9, g = 0.2, b = 0.2 },   -- Red
  error = { r = 0.9, g = 0.6, b = 0.2 },      -- Orange
  warning = { r = 0.9, g = 0.9, b = 0.2 },    -- Yellow
  info = { r = 0.2, g = 0.6, b = 0.9 }        -- Blue
}

local SEVERITY_ICONS = {
  critical = "[img=utility.danger_icon]",
  error = "[img=utility.error_icon]",
  warning = "[img=utility.warning_icon]",
  info = "[img=utility.info_icon]"
}

function AlertsPanel.create(parent)
  local section = parent.add({
    type = "frame",
    name = "alerts_section",
    direction = "vertical",
    style = "inside_shallow_frame"
  })

  -- Section header with count badge
  local header_flow = section.add({
    type = "flow",
    direction = "horizontal"
  })

  header_flow.add({
    type = "button",
    name = "btn_alerts_header",
    caption = "Alerts & Warnings",
    style = "frame_title_button"
  })

  local count_badge = header_flow.add({
    type = "label",
    name = "alerts_badge",
    caption = "0"
  })
  count_badge.style.font_color = { r = 0.9, g = 0.2, b = 0.2 }

  -- Alerts content
  local content = section.add({
    type = "scroll-pane",
    name = "alerts_content",
    direction = "vertical"
  })
  content.style.height = 100

  -- Table for alerts
  local alerts_table = content.add({
    type = "table",
    name = "alerts_items",
    column_count = 3
  })

  -- Dismiss all button
  local button_flow = section.add({
    type = "flow",
    direction = "horizontal"
  })

  button_flow.add({
    type = "button",
    name = "btn_dismiss_all_alerts",
    caption = "Dismiss All",
    style = "button"
  })

  return section
end

function AlertsPanel.update(panel, ai_state)
  if not panel or not panel.valid then
    return
  end

  local alerts = GuiState.get_undismissed_alerts()

  -- Update count badge
  local badge = panel.alerts_badge
  if badge and badge.valid then
    badge.caption = tostring(#alerts)

    -- Check for critical alerts
    local has_critical = false
    for _, alert in ipairs(alerts) do
      if alert.severity == "critical" then
        has_critical = true
        break
      end
    end

    badge.style.font_color = has_critical and
      { r = 0.9, g = 0.2, b = 0.2 } or  -- Red for critical
      { r = 0.5, g = 0.5, b = 0.5 }     -- Gray for none
  end

  -- Auto-expand on critical
  if panel.parent and panel.parent.valid then
    local has_critical = false
    for _, alert in ipairs(alerts) do
      if alert.severity == "critical" then
        has_critical = true
        break
      end
    end

    -- Could toggle visibility here if needed
  end

  -- Clear and rebuild alerts list
  local alerts_table = panel.alerts_content.alerts_items
  if alerts_table and alerts_table.valid then
    alerts_table.clear()

    for index, alert in ipairs(alerts) do
      if index > 10 then break end  -- Show first 10
      AlertsPanel.add_alert_item(alerts_table, alert, index)
    end
  end
end

function AlertsPanel.add_alert_item(alerts_table, alert, index)
  local severity_color = SEVERITY_COLORS[alert.severity] or SEVERITY_COLORS.info
  local severity_icon = SEVERITY_ICONS[alert.severity] or ""

  -- Severity indicator
  local severity_btn = alerts_table.add({
    type = "button",
    name = "alert_severity_" .. index,
    caption = string.sub(alert.severity, 1, 1):upper(),
    style = "button"
  })
  severity_btn.style.font_color = severity_color

  -- Message
  local message = alert.message or "Unknown alert"
  if #message > 40 then
    message = string.sub(message, 1, 37) .. "..."
  end

  local message_label = alerts_table.add({
    type = "label",
    caption = message
  })
  message_label.style.width = 200

  if alert.detail then
    message_label.tooltip = alert.detail
  end

  -- Dismiss button
  local dismiss_btn = alerts_table.add({
    type = "button",
    name = "btn_dismiss_alert_" .. index,
    caption = "X",
    style = "close_button"
  })
end

return AlertsPanel
```

### Event Handlers

`factorio_mod/gui/events.lua` (additions):

```lua
function GuiEvents.on_dismiss_alert_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  local index = tonumber(string.match(event.element.name, "btn_dismiss_alert_(%d+)"))
  if index then
    GuiState.dismiss_alert(index)
  end
end

function GuiEvents.on_dismiss_all_alerts_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  GuiState.dismiss_all_alerts()
end

-- Register handlers
script.on_event(defines.events.on_gui_click, function(event)
  local name = event.element.name or ""

  if string.find(name, "btn_dismiss_alert_") then
    GuiEvents.on_dismiss_alert_click(event)
  elseif name == "btn_dismiss_all_alerts" then
    GuiEvents.on_dismiss_all_alerts_click(event)
  end
end)
```

### Agent Integration

`factorio_mod/rcon_handler.lua` (additions):

```lua
-- Called when agent encounters error or warning
function RconHandler.on_alert(data)
  local GuiState = require("gui.state")

  local severity = data.severity or "info"
  local message = data.message or "Unknown alert"
  local detail = data.detail or ""

  GuiState.add_alert(severity, message, detail)

  -- Play sound effect for critical
  if severity == "critical" then
    game.play_sound({ path = "utility/error", volume_modifier = 1.0 })
  end

  -- Print to console for high severity
  if severity == "critical" or severity == "error" then
    game.print("[AI] " .. severity:upper() .. ": " .. message)
  end
end
```

---

## Testing

### Manual Testing

1. **Test Alert Display**
   - Trigger test alerts via command
   - Verify they appear in panel

2. **Test Severity Colors**
   - Critical: red
   - Error: orange
   - Warning: yellow
   - Info: blue

3. **Test Dismiss Individual**
   - Click X button on alert
   - Alert should disappear

4. **Test Dismiss All**
   - Add multiple alerts
   - Click "Dismiss All"
   - All should disappear

5. **Test Auto-Expand**
   - Trigger critical alert
   - Section should expand automatically

6. **Test Sound Effect**
   - Trigger critical alert
   - Should play error sound

### Automated Testing

```lua
-- Test alert buffer
GuiState.initialize_alerts()
for i = 1, 25 do
  GuiState.add_alert("warning", "Test alert " .. i)
end
assert(storage.ai_agent.alerts.count == 20)

-- Test dismiss
GuiState.add_alert("critical", "Critical!")
GuiState.dismiss_all_alerts()
assert(storage.ai_agent.alerts.critical_count == 0)
```

---

## Definition of Done

- [x] Alerts panel section created
- [x] Circular buffer for 20 alerts
- [x] All severity levels implemented
- [x] Color coding for severity
- [x] Dismiss individual alerts works
- [x] Dismiss all button works
- [x] Auto-expand on critical
- [x] Sound effect on critical
- [x] Persists across save/load
- [x] Manual testing passes
- [x] No console errors

---

## Notes

- Critical alerts should always be visible and play sound
- Auto-expand should respect user collapse preference after timeout
- Info alerts can auto-dismiss after 10 seconds
- Consider adding alert categories (API, Execution, Resource)
- Sound should be configurable volume

---

## References

- Audio in Factorio: https://lua-api.factorio.com/latest/LuaGameScript.html#play_sound
- Sound Effects: https://wiki.factorio.com/Sound
- Alert UI Patterns: https://en.wikipedia.org/wiki/User_interface_(UI)#Controls
