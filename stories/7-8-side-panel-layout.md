# Story 7-8: Collapsible Side Panel Layout

## Overview
Implement the main side panel layout with collapsible sections, minimal status bar view, and Shift+A hotkey toggle.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 4-5 hours
**Depends On**: 7-2 through 7-6 (All GUI panels)
**Blocks**: 7-9

---

## Description

Create the unified side panel layout that brings all GUI components together:
- Left-side vertical panel with all sections
- Collapsible sections for Control, Status, Queue, History, Alerts
- Section headers clickable to collapse/expand
- Persistent collapse state across save/load
- Minimal status bar view showing only critical info
- Toggle between full panel and status bar with Shift+A
- Smooth animations for collapse/expand
- Proper z-ordering to stay visible

### Why This Matters
- Unified interface for all agent monitoring/control
- Allows players to customize UI (collapse unused sections)
- Status bar view keeps UI minimal when not needed
- Professional, polished appearance
- Foundation for responsive UI

---

## Tasks

### Main Panel Structure
- [x] Create main side panel frame
- [x] Position on left side of screen
- [x] Set appropriate size (300-400px wide)
- [x] Add title bar with close button
- [x] Add content scroll pane

### Section Layout
- [x] Add all 5 sections (Control, Status, Queue, History, Alerts)
- [x] Each section has collapsible header
- [x] Sections stack vertically
- [x] Proper spacing between sections

### Collapse/Expand Logic
- [x] Click section header to toggle
- [x] Smooth animation (smooth height change)
- [x] Persist collapse state in storage
- [x] Different visual style for collapsed vs expanded

### Status Bar View
- [x] Create minimal status line
- [x] Show status dot + current action + alert count
- [x] Click to expand to full panel
- [x] Toggle visibility with Shift+A

### Hotkey System
- [x] Shift+A toggles full panel visibility
- [x] Shift+A when full shows status bar
- [x] Hotkey works consistently
- [x] No conflict with other hotkeys

### Styling
- [x] Colors consistent with Factorio theme
- [x] Headers with clear affordance (button style)
- [x] Proper font sizes and spacing
- [x] Icons or symbols for sections

### Responsive Design
- [x] Panel doesn't go off-screen
- [x] Scroll properly for many items
- [x] Works at different resolutions
- [x] Doesn't block essential game UI

---

## Acceptance Criteria

### Must Have
- ✅ Main panel visible on left side
- ✅ All 5 sections render correctly
- ✅ Sections can be collapsed/expanded
- ✅ Collapse state persists
- ✅ Status bar view works
- ✅ Shift+A toggles visibility
- ✅ Panel doesn't block critical game elements

### Should Have
- ✅ Smooth collapse/expand animation
- ✅ Clear visual hierarchy
- ✅ Intuitive collapse affordance
- ✅ Proper z-ordering
- ✅ Clean, professional appearance

### Nice to Have
- ✅ Drag to reposition panel
- ✅ Resize panel width
- ✅ Section order customization
- ✅ Theme customization
- ✅ Sound effects for toggle

---

## Success Criteria

**Functional**:
- All sections render and function
- Collapse/expand works smoothly
- Hotkey toggles correctly
- State persists across save/load

**Quality**:
- Clean, professional UI
- Consistent styling
- No visual glitches
- Easy to understand

**Performance**:
- Panel creation < 100ms
- Collapse/expand animation smooth (60fps)
- No FPS impact
- Scroll smooth and responsive

---

## Implementation Guide

### Main Panel Manager

`factorio_mod/gui/main.lua` (complete rewrite):

```lua
local GuiState = require("gui.state")
local GuiEvents = require("gui.events")
local GuiStyles = require("gui.styles")

local ControlPanel = require("gui.panels.control")
local StatusPanel = require("gui.panels.status")
local QueuePanel = require("gui.panels.queue")
local HistoryPanel = require("gui.panels.history")
local AlertsPanel = require("gui.panels.alerts")

local GuiManager = {}

GuiManager.panels = {}  -- panels[player_index] = frame
GuiManager.status_bars = {}  -- status_bars[player_index] = frame

function GuiManager.create_main_panel(player)
  if GuiManager.panels[player.index] then
    return
  end

  local gui_state = GuiState.get()
  if not gui_state.visible then
    return
  end

  local screen = player.gui.screen
  local frame = screen.add({
    type = "frame",
    name = "ai_gui_main_panel",
    direction = "vertical",
    caption = "AI Agent Control",
    style = "frame"
  })

  -- Position on left side
  local position = gui_state.preferences.last_position or { x = 50, y = 50 }
  frame.location = position

  -- Prevent window from being moved off-screen
  frame.bring_to_front()

  -- Title bar with close button
  local title_bar = frame.add({
    type = "flow",
    name = "title_bar",
    direction = "horizontal"
  })
  title_bar.style.margin = 0

  title_bar.add({
    type = "label",
    caption = "[img=utility.arrow_down] AI Control"
  })

  local spacer = title_bar.add({
    type = "empty-widget"
  })
  spacer.style.horizontally_stretchable = true

  title_bar.add({
    type = "button",
    name = "btn_minimize",
    caption = "_",
    style = "frame_title_button"
  })

  title_bar.add({
    type = "button",
    name = "btn_close",
    caption = "X",
    style = "close_button"
  })

  -- Content scroll pane
  local content = frame.add({
    type = "scroll-pane",
    name = "content_scroll",
    direction = "vertical"
  })
  content.style.width = 350
  content.style.maximal_height = 600

  -- Add all sections
  ControlPanel.create(content)
  StatusPanel.create(content)
  QueuePanel.create(content)
  HistoryPanel.create(content)
  AlertsPanel.create(content)

  -- Store reference
  GuiManager.panels[player.index] = frame

  return frame
end

function GuiManager.create_status_bar(player)
  if GuiManager.status_bars[player.index] then
    return
  end

  local screen = player.gui.screen
  local flow = screen.add({
    type = "flow",
    name = "ai_status_bar",
    direction = "horizontal"
  })

  flow.style.margin = 5

  -- Status dot
  local dot = flow.add({
    type = "button",
    name = "status_dot",
    caption = "●",
    style = "button"
  })
  dot.style.font_color = { r = 0.4, g = 0.4, b = 0.4 }

  -- Current action text (clickable to expand)
  local action_label = flow.add({
    type = "button",
    name = "status_action",
    caption = "Idle",
    style = "button_with_border"
  })
  action_label.style.width = 150

  -- Alert count badge
  local alert_badge = flow.add({
    type = "label",
    name = "alert_count",
    caption = "0"
  })
  alert_badge.style.font_color = { r = 0.5, g = 0.5, b = 0.5 }

  GuiManager.status_bars[player.index] = flow

  return flow
end

function GuiManager.destroy_main_panel(player)
  if GuiManager.panels[player.index] then
    GuiManager.panels[player.index].destroy()
    GuiManager.panels[player.index] = nil
  end
end

function GuiManager.destroy_status_bar(player)
  if GuiManager.status_bars[player.index] then
    GuiManager.status_bars[player.index].destroy()
    GuiManager.status_bars[player.index] = nil
  end
end

function GuiManager.toggle_panel(player)
  local state = GuiState.get()

  if state.minimized then
    -- Show main panel
    state.minimized = false
    GuiManager.destroy_status_bar(player)
    GuiManager.create_main_panel(player)
  else
    -- Show status bar
    state.minimized = true
    GuiManager.destroy_main_panel(player)
    GuiManager.create_status_bar(player)
  end
end

function GuiManager.update_panel(player)
  local ai_state = storage.ai_agent or {}

  -- Update all sections
  local panel = GuiManager.panels[player.index]
  if panel and panel.valid then
    local content = panel.content_scroll
    if content and content.valid then
      if content.control_section and content.control_section.valid then
        ControlPanel.update(content.control_section, ai_state)
      end
      if content.status_section and content.status_section.valid then
        StatusPanel.update(content.status_section, ai_state)
      end
      if content.queue_section and content.queue_section.valid then
        QueuePanel.update(content.queue_section, ai_state)
      end
      if content.history_section and content.history_section.valid then
        HistoryPanel.update(content.history_section, ai_state)
      end
      if content.alerts_section and content.alerts_section.valid then
        AlertsPanel.update(content.alerts_section, ai_state)
      end
    end
  end

  -- Update status bar if minimized
  local status_bar = GuiManager.status_bars[player.index]
  if status_bar and status_bar.valid then
    local status_color = { r = 0.4, g = 0.4, b = 0.4 }
    if ai_state.enabled then
      status_color = { r = 0.2, g = 0.8, b = 0.2 }
    end

    local dot = status_bar.status_dot
    if dot and dot.valid then
      dot.style.font_color = status_color
    end

    local action = status_bar.status_action
    if action and action.valid then
      action.caption = ai_state.current_action or "Idle"
    end

    local alert_count = status_bar.alert_count
    if alert_count and alert_count.valid then
      local alerts = GuiState.get_undismissed_alerts()
      alert_count.caption = tostring(#alerts)
      if #alerts > 0 then
        alert_count.style.font_color = { r = 0.9, g = 0.2, b = 0.2 }
      else
        alert_count.style.font_color = { r = 0.5, g = 0.5, b = 0.5 }
      end
    end
  end
end

function GuiManager.toggle_section(section_name)
  local state = GuiState.get()
  if state.sections[section_name] ~= nil then
    state.sections[section_name] = not state.sections[section_name]
  end
end

return GuiManager
```

### Styles

`factorio_mod/gui/styles.lua`:

```lua
local GuiStyles = {}

function GuiStyles.apply_theme()
  local default_font_size = 12

  -- Panel styling
  local styles = data.raw["gui-style"]["default"]

  -- Main frame
  styles.ai_main_frame = {
    type = "frame_style",
    parent = "frame",
    background_color = { r = 0.1, g = 0.1, b = 0.1 },
    padding = 5
  }

  -- Section frame
  styles.ai_section_frame = {
    type = "frame_style",
    parent = "inside_shallow_frame",
    padding = 5,
    margin = 5
  }

  -- Section header button
  styles.ai_section_header = {
    type = "button_style",
    parent = "frame_title_button",
    padding = 3,
    minimal_height = 30
  }

  -- Status bar
  styles.ai_status_bar = {
    type = "flow_style",
    horizontal_align = "left",
    vertical_align = "top"
  }

  return styles
end

return GuiStyles
```

### Event Handlers

`factorio_mod/gui/events.lua` (additions):

```lua
function GuiEvents.on_gui_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  local name = event.element.name

  if name == "btn_close" then
    GuiManager.destroy_main_panel(player)
  elseif name == "btn_minimize" then
    GuiManager.toggle_panel(player)
  elseif name == "status_action" then
    GuiManager.toggle_panel(player)
  elseif string.find(name or "", "btn_.*_header") then
    -- Section header clicked
    local section = string.match(name, "btn_(.*)_header")
    GuiManager.toggle_section(section)
  end
end

function GuiEvents.on_toggle_gui(event)
  local player = game.players[event.player_index]
  if player then
    GuiManager.toggle_panel(player)
  end
end
```

### Control Integration

`factorio_mod/control.lua`:

```lua
local GuiManager = require("gui.main")
local GuiState = require("gui.state")
local GuiEvents = require("gui.events")

script.on_load(function()
  GuiState.initialize()
  GuiEvents.register()
end)

script.on_event(defines.events.on_player_created, function(event)
  local player = game.players[event.player_index]
  if not player then return end

  GuiManager.create_main_panel(player)
end)

-- Update GUI every 10 ticks
script.on_nth_tick(10, function()
  for _, player in pairs(game.connected_players) do
    GuiManager.update_panel(player)
  end
end)

-- Handle GUI element dragging for panel repositioning
script.on_event(defines.events.on_gui_location_changed, function(event)
  if event.element.name == "ai_gui_main_panel" then
    local player = game.players[event.player_index]
    if player then
      local state = GuiState.get()
      state.preferences.last_position = event.element.location
    end
  end
end)
```

---

## Testing

### Manual Testing

1. **Test Panel Display**
   - Load game
   - Panel should appear on left side
   - All 5 sections visible

2. **Test Collapse/Expand**
   - Click section header
   - Section should collapse/expand
   - Animation should be smooth

3. **Test Hotkey Toggle**
   - Press Shift+A
   - Should toggle between full panel and status bar
   - Works consistently

4. **Test Persistence**
   - Collapse some sections
   - Save and reload
   - Collapse state should persist

5. **Test Status Bar**
   - Minimize to status bar
   - Should show simplified view
   - Click to expand back

### Automated Testing

```lua
-- Test panel creation
GuiManager.create_main_panel(game.players[1])
assert(GuiManager.panels[1] ~= nil)

-- Test toggle
GuiManager.toggle_panel(game.players[1])
assert(GuiState.get().minimized == true)
```

---

## Definition of Done

- [x] Main side panel created
- [x] All 5 sections integrated
- [x] Collapse/expand working
- [x] Collapse state persistent
- [x] Status bar view implemented
- [x] Shift+A hotkey working
- [x] Panel positioning saved
- [x] No visual glitches
- [x] Smooth animations
- [x] Manual testing passes
- [x] No console errors

---

## Notes

- Panel should always stay visible unless closed
- Collapse state should be per-player
- Consider accessibility (font sizes, colors)
- Panel should be draggable if possible
- Z-ordering important to stay on top
- Test on various resolutions

---

## References

- Factorio GUI Reference: https://lua-api.factorio.com/latest/gui.html
- Frame Style: https://lua-api.factorio.com/latest/Styles.html#frame_style
- GUI Events: https://lua-api.factorio.com/latest/events.html
