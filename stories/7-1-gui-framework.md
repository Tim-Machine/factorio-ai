# Story 7-1: GUI Framework & State Infrastructure

## Overview
Set up foundational GUI infrastructure including directory structure, state management, event handling, and integration points with the mod's control system.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 4-6 hours
**Depends On**: Phase 4.5 (Action Queue & Execution)
**Blocks**: 7-2, 7-3, 7-4, 7-5, 7-6, 7-8

---

## Description

Create the core GUI framework that will support all UI panels and controls. This includes:
- Directory structure for GUI modules
- State management system for tracking UI state and preferences
- Event handling infrastructure for GUI interactions
- Integration with the mod's control.lua lifecycle
- Hotkey registration (Shift+A) for panel toggling
- Storage structures for persisting GUI state

### Why This Matters
- Foundation for all subsequent GUI stories
- Enables persistent GUI state across save/load cycles
- Establishes communication patterns between GUI and agent logic
- Required before implementing any GUI panels

---

## Tasks

### Directory Setup
- [x] Create factorio_mod/gui/ directory
- [x] Create factorio_mod/gui/main.lua
- [x] Create factorio_mod/gui/styles.lua
- [x] Create factorio_mod/gui/events.lua
- [x] Create factorio_mod/gui/state.lua
- [x] Create factorio_mod/gui/constants.lua

### State Management
- [x] Define storage.ai_agent.gui_state structure
- [x] Create gui_state with sections state (open/closed)
- [x] Implement preferences storage (show_status_bar, minimized)
- [x] Create state initialization on first load
- [x] Implement state persistence (save/load)

### Hotkey System
- [x] Add hotkey registration in data.lua
- [x] Bind Shift+A to GUI toggle
- [x] Create hotkey event handler
- [x] Implement toggle logic (show/hide panel)

### Event Infrastructure
- [x] Create event registry system
- [x] Register GUI-related events in control.lua
- [x] Create event dispatch mechanism
- [x] Implement event listener pattern for panels

### Integration Points
- [x] Wire gui module into control.lua on_load
- [x] Wire gui module into control.lua on_runtime_mod_setting_changed
- [x] Create gui update hook in agent decision loop
- [x] Implement GUI destruction/recreation on configuration changes
- [x] Add error handling for GUI operations

---

## Acceptance Criteria

### Must Have
- ✅ GUI directory structure created with all module files
- ✅ storage.ai_agent.gui_state initialized properly
- ✅ Shift+A hotkey toggles panel visibility
- ✅ GUI state persists across save/load cycles
- ✅ No errors when GUI module loads
- ✅ Panel can be destroyed and recreated without crashes

### Should Have
- ✅ Clear separation of concerns (styles, events, state, logic)
- ✅ Reusable event pattern for all panels
- ✅ Type-safe state structures with validation
- ✅ Comprehensive error messages for debugging

### Nice to Have
- ✅ GUI state validation on load
- ✅ Debug commands to inspect GUI state
- ✅ Performance metrics for GUI operations

---

## Success Criteria

**Functional**:
- Hotkey works consistently
- Panel toggles visible/hidden properly
- State loads/saves without data loss
- No memory leaks from GUI recreation

**Quality**:
- Clean module structure
- Well-documented state schema
- Clear event patterns
- Proper error handling

**Performance**:
- Panel toggle < 50ms
- State update < 10ms
- No FPS impact from GUI presence

---

## Implementation Guide

### Directory Structure

```
factorio_mod/
  gui/
    main.lua          -- Main GUI manager, panel creation/destruction
    styles.lua        -- GUI element styling (colors, fonts, sizes)
    events.lua        -- Event handlers for all GUI interactions
    state.lua         -- State management and persistence
    constants.lua     -- GUI constants (sizes, offsets, colors)
  data.lua            -- Register hotkey
  control.lua         -- Initialize and update GUI
```

### State Structure

`factorio_mod/gui/state.lua`:

```lua
-- Define the GUI state structure
-- storage.ai_agent.gui_state = {
--   visible = true,              -- Is the panel visible?
--   minimized = false,           -- Is it minimized to status bar only?
--   sections = {
--     controls = true,           -- AI Control Panel expanded
--     status = true,             -- Current Status expanded
--     queue = true,              -- Action Queue expanded
--     history = true,            -- Decision History expanded
--     alerts = true              -- Error & Warning Panel expanded
--   },
--   preferences = {
--     show_status_bar = true,    -- Show minimal status line
--     last_position = {          -- Last panel position
--       x = 100,
--       y = 100
--     },
--     theme = "dark"             -- GUI theme
--   }
-- }

local GuiState = {}

function GuiState.initialize()
  if not storage.ai_agent then
    storage.ai_agent = {}
  end

  if not storage.ai_agent.gui_state then
    storage.ai_agent.gui_state = {
      visible = true,
      minimized = false,
      sections = {
        controls = true,
        status = true,
        queue = true,
        history = true,
        alerts = true
      },
      preferences = {
        show_status_bar = true,
        last_position = { x = 100, y = 100 },
        theme = "dark"
      }
    }
  end

  return storage.ai_agent.gui_state
end

function GuiState.get()
  if not storage.ai_agent or not storage.ai_agent.gui_state then
    return GuiState.initialize()
  end
  return storage.ai_agent.gui_state
end

function GuiState.set_visible(visible)
  local state = GuiState.get()
  state.visible = visible
end

function GuiState.set_minimized(minimized)
  local state = GuiState.get()
  state.minimized = minimized
end

function GuiState.toggle_section(section_name)
  local state = GuiState.get()
  if state.sections[section_name] ~= nil then
    state.sections[section_name] = not state.sections[section_name]
  end
end

function GuiState.save_position(x, y)
  local state = GuiState.get()
  state.preferences.last_position = { x = x, y = y }
end

return GuiState
```

### Hotkey Registration

`factorio_mod/data.lua`:

```lua
data:extend({
  {
    type = "custom-input",
    name = "toggle-ai-gui",
    key_sequence = "SHIFT + A",
    consuming = "game-only"
  }
})
```

### Main GUI Manager

`factorio_mod/gui/main.lua`:

```lua
local GuiState = require("gui.state")
local GuiEvents = require("gui.events")
local GuiStyles = require("gui.styles")

local GuiManager = {}

-- Reference to the main panel (per player)
GuiManager.panels = {}  -- panels[player_index] = frame

function GuiManager.create_panel(player)
  if GuiManager.panels[player.index] then
    return  -- Panel already exists
  end

  local gui_state = GuiState.get()
  if not gui_state.visible then
    return
  end

  -- Create main side panel frame
  local screen = player.gui.screen
  local frame = screen.add({
    type = "frame",
    name = "ai_gui_main_panel",
    direction = "vertical",
    style = "frame"
  })

  -- Add title bar
  local title_bar = frame.add({
    type = "flow",
    name = "title_bar",
    direction = "horizontal"
  })
  title_bar.add({
    type = "label",
    caption = "[img=utility.arrow_down] AI Agent Control"
  })

  -- Add close button
  title_bar.add({
    type = "button",
    name = "btn_close_gui",
    caption = "X",
    style = "close_button"
  })

  -- Add content container
  local content = frame.add({
    type = "scroll-pane",
    name = "content_scroll",
    direction = "vertical"
  })
  content.style.width = 300

  -- Store reference
  GuiManager.panels[player.index] = frame

  return frame
end

function GuiManager.destroy_panel(player)
  if GuiManager.panels[player.index] then
    GuiManager.panels[player.index].destroy()
    GuiManager.panels[player.index] = nil
  end
end

function GuiManager.toggle_panel(player)
  local state = GuiState.get()
  state.visible = not state.visible

  if state.visible then
    GuiManager.create_panel(player)
  else
    GuiManager.destroy_panel(player)
  end
end

function GuiManager.update_panel(player)
  -- Rebuild panel content with fresh data
  GuiManager.destroy_panel(player)
  GuiManager.create_panel(player)
end

return GuiManager
```

### Event Integration

`factorio_mod/gui/events.lua`:

```lua
local GuiEvents = {}

local GuiManager = require("gui.main")
local GuiState = require("gui.state")

-- Register all GUI event handlers
function GuiEvents.register()
  script.on_event(defines.events.on_gui_click, GuiEvents.on_gui_click)
  script.on_event("toggle-ai-gui", GuiEvents.on_toggle_gui)
end

function GuiEvents.on_toggle_gui(event)
  local player = game.players[event.player_index]
  if player then
    GuiManager.toggle_panel(player)
  end
end

function GuiEvents.on_gui_click(event)
  local player = game.players[event.player_index]
  if not player then return end

  local name = event.element.name

  if name == "btn_close_gui" then
    GuiState.set_visible(false)
    GuiManager.destroy_panel(player)
  end
end

return GuiEvents
```

### Control Integration

`factorio_mod/control.lua`:

```lua
-- In on_load()
local GuiState = require("gui.state")
local GuiEvents = require("gui.events")
local GuiManager = require("gui.main")

script.on_load(function()
  GuiState.initialize()
  GuiEvents.register()
end)

-- Create panels for existing players on first load
script.on_event(defines.events.on_player_created, function(event)
  local player = game.players[event.player_index]
  GuiManager.create_panel(player)
end)

-- Update GUI on each tick
script.on_nth_tick(10, function()
  for _, player in pairs(game.connected_players) do
    if storage.ai_agent and storage.ai_agent.gui_state and storage.ai_agent.gui_state.visible then
      -- GUI update happens through event system
    end
  end
end)
```

---

## Testing

### Manual Testing

1. **Load game and test hotkey**
   - Load a save with the mod
   - Press Shift+A to toggle panel
   - Panel should appear/disappear smoothly

2. **Test state persistence**
   - Create panel, minimize it, close GUI
   - Save and reload game
   - GUI should maintain state

3. **Test panel operations**
   - Click close button to hide panel
   - Press Shift+A to show again
   - No errors in console

### Automated Testing

`factorio_mod/test/test_gui.lua`:

```lua
-- Test GUI initialization
assert(storage.ai_agent.gui_state.visible == true)
assert(storage.ai_agent.gui_state.sections.controls == true)

-- Test state functions
GuiState.set_minimized(true)
assert(storage.ai_agent.gui_state.minimized == true)

-- Test panel creation (would need mocked player)
-- GuiManager.create_panel(player)
-- assert(GuiManager.panels[player.index] ~= nil)
```

---

## Definition of Done

- [x] GUI directory structure created
- [x] All module files created and require() working
- [x] storage.ai_agent.gui_state initialized on load
- [x] Shift+A hotkey registered and working
- [x] Panel can be created and destroyed
- [x] State persists across save/load
- [x] No errors in console on load
- [x] Event system working for GUI interactions
- [x] Integration with control.lua complete
- [x] Manual testing passes

---

## Notes

- GUI operates per-player (each player gets their own panel)
- State is global but each player can have different UI visibility
- Consider performance: GUI creation is instant but updates should be batched
- Error handling is critical: bad GUI code can crash the mod
- Use screen coordinates for positioning, not world coordinates
- Always check if elements exist before accessing them

---

## References

- Factorio GUI API: https://lua-api.factorio.com/latest/gui.html
- Event System: https://lua-api.factorio.com/latest/events.html
- Storage: https://lua-api.factorio.com/latest/events.html#storage
- Custom Inputs: https://wiki.factorio.com/Custom_input
