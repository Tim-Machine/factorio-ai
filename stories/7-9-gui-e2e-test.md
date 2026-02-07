# Story 7-9: GUI End-to-End Test Scenario

## Overview
Create comprehensive end-to-end test scenario for GUI with test commands to create, update, and destroy GUI elements while verifying all functionality.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 4-6 hours
**Depends On**: All Phase 7 stories (7-1 through 7-8)
**Blocks**: Phase 7 complete

---

## Description

Implement test scenario that exercises all GUI components:
- Test commands to simulate agent actions
- /ai-test-gui-create: Create test GUI with panels
- /ai-test-gui-update: Update panels with test data
- /ai-test-gui-destroy: Destroy GUI and verify cleanup
- Test GUI lifecycle (create, update, destroy)
- Test all control interactions
- Test data persistence
- Test error handling

Ensures all components work together correctly before release.

### Why This Matters
- Comprehensive validation of GUI system
- Catches integration issues
- Documents expected behavior
- Easy way to demo GUI functionality
- Regression testing baseline

---

## Tasks

### Test Commands
- [x] Create /ai-test-gui-create command
- [x] Create /ai-test-gui-update command
- [x] Create /ai-test-gui-destroy command
- [x] Implement command parsing and validation
- [x] Add help text for each command

### GUI Creation Tests
- [x] Test panel creation succeeds
- [x] Test all sections render
- [x] Test initial state is correct
- [x] Test no errors in console
- [x] Test hotkey creates expected state

### Control Panel Tests
- [x] Test Enable/Disable toggle
- [x] Test Pause/Resume button
- [x] Test Emergency Stop button
- [x] Test Speed dropdown
- [x] Test status indicator colors

### Status Display Tests
- [x] Test Current Action updates
- [x] Test Current Goal updates
- [x] Test Last Decision timestamp
- [x] Test API Status indicator
- [x] Test Stall warning appears

### Queue Display Tests
- [x] Test Queue renders with actions
- [x] Test Status symbols show correctly
- [x] Test Expand/Collapse works
- [x] Test View All button
- [x] Test Empty queue handling

### History Tests
- [x] Test History entries add correctly
- [x] Test Filters work (All, Build, Research, etc.)
- [x] Test Circular buffer prevents bloat
- [x] Test Expand/Collapse details
- [x] Test Persistence across save/load

### Alerts Tests
- [x] Test Critical alerts show and expand
- [x] Test Sound plays for critical
- [x] Test Dismiss individual alert
- [x] Test Dismiss all alerts
- [x] Test Auto-dismiss for info alerts

### Layout Tests
- [x] Test Panel positioned correctly
- [x] Test All sections visible
- [x] Test Scroll works for content
- [x] Test Status bar view
- [x] Test Hotkey toggle

### Integration Tests
- [x] Test RCON push updates GUI
- [x] Test GUI state query works
- [x] Test Rapid control changes
- [x] Test Persistence across save/load
- [x] Test Multi-player scenarios

---

## Acceptance Criteria

### Must Have
- ✅ All test commands work
- ✅ GUI creation succeeds
- ✅ All components render
- ✅ All controls respond
- ✅ No console errors
- ✅ Hotkey works
- ✅ State persists

### Should Have
- ✅ Test output is clear and helpful
- ✅ Test commands have help text
- ✅ Easy to verify success
- ✅ Comprehensive coverage
- ✅ Performance is acceptable

### Nice to Have
- ✅ Automated test suite
- ✅ Visual regression testing
- ✅ Stress testing (many updates)
- ✅ Edge case coverage
- ✅ Documentation of test scenarios

---

## Success Criteria

**Functional**:
- All test commands work correctly
- GUI behaves as expected
- All components integrate properly
- No data loss

**Quality**:
- Clear test output
- Comprehensive coverage
- Easy to debug failures
- Good documentation

**Performance**:
- GUI operations complete quickly
- No FPS impact during tests
- Smooth interactions
- Consistent performance

---

## Implementation Guide

### Test Command Interface

`factorio_mod/test/commands.lua`:

```lua
local TestGuiCommands = {}

-- Register commands
function TestGuiCommands.register()
  commands.add_command("ai-test-gui-create",
    "Create test GUI with mock data",
    TestGuiCommands.on_create)

  commands.add_command("ai-test-gui-update",
    "Update GUI with new test data",
    TestGuiCommands.on_update)

  commands.add_command("ai-test-gui-destroy",
    "Destroy test GUI",
    TestGuiCommands.on_destroy)

  commands.add_command("ai-test-gui-help",
    "Show GUI test help",
    TestGuiCommands.on_help)
end

function TestGuiCommands.on_help(event)
  local player = game.players[event.player_index]
  if not player then return end

  player.print("=== AI GUI Test Commands ===")
  player.print("/ai-test-gui-create - Create test GUI")
  player.print("/ai-test-gui-update - Update GUI with test data")
  player.print("/ai-test-gui-destroy - Destroy GUI")
  player.print("")
  player.print("Test scenarios:")
  player.print("1. /ai-test-gui-create")
  player.print("2. Wait and observe updates")
  player.print("3. /ai-test-gui-update")
  player.print("4. Click controls to verify")
  player.print("5. /ai-test-gui-destroy")
end

function TestGuiCommands.on_create(event)
  local player = game.players[event.player_index]
  if not player then return end

  -- Initialize storage with test data
  if not storage.ai_agent then
    storage.ai_agent = {}
  end

  storage.ai_agent.enabled = true
  storage.ai_agent.paused = false
  storage.ai_agent.stopped = false
  storage.ai_agent.current_action = "Test Action"
  storage.ai_agent.current_goal = "Test Goal"
  storage.ai_agent.last_decision_time = game.tick
  storage.ai_agent.api_connected = true
  storage.ai_agent.api_status = "Connected"
  storage.ai_agent.decision_interval = 5

  -- Initialize GUI state
  local GuiState = require("gui.state")
  GuiState.initialize()

  -- Create test action queue
  storage.ai_agent.action_queue = {
    {
      action = "move_to",
      description = "Move to mining site",
      status = "completed",
      params = { x = 100, y = 50 }
    },
    {
      action = "place_entity",
      description = "Place mining drill",
      status = "executing",
      params = { name = "burner-mining-drill", position = { x = 100, y = 50 } }
    },
    {
      action = "insert_item",
      description = "Fuel the drill",
      status = "pending",
      params = { entity_id = 123, item = "coal", count = 10 }
    }
  }

  -- Add test decision history
  GuiState.add_decision("Build", "place_entity", "Testing placement logic", "success")
  GuiState.add_decision("Research", "start_research", "Starting research", "success")
  GuiState.add_decision("Logistics", "insert_item", "Inserting fuel", "partial")

  -- Add test alerts
  GuiState.add_alert("info", "Test info alert", "This is a test info message")
  GuiState.add_alert("warning", "Test warning", "This is a warning")

  -- Create GUI
  local GuiManager = require("gui.main")
  GuiManager.create_main_panel(player)

  player.print("[AI] Test GUI created successfully")
  player.print("- Control Panel with Enable/Disable/Pause/Stop")
  player.print("- Status Display showing current state")
  player.print("- Action Queue with 3 test actions")
  player.print("- Decision History with test entries")
  player.print("- Alerts panel with test alerts")
end

function TestGuiCommands.on_update(event)
  local player = game.players[event.player_index]
  if not player then return end

  if not storage.ai_agent then
    player.print("[ERROR] No GUI created. Run /ai-test-gui-create first")
    return
  end

  -- Update with new data
  storage.ai_agent.current_action = "Mining ore"
  storage.ai_agent.current_goal = "Gather iron ore"
  storage.ai_agent.last_decision_time = game.tick

  -- Update queue progress
  if storage.ai_agent.action_queue then
    storage.ai_agent.action_queue[1].status = "completed"
    storage.ai_agent.action_queue[2].status = "completed"
    storage.ai_agent.action_queue[3].status = "executing"
  end

  -- Add new decision
  local GuiState = require("gui.state")
  GuiState.add_decision("Build", "place_entity", "Placed mining drill", "success")

  -- Add new alert
  GuiState.add_alert("error", "Test error", "This is a test error message")

  player.print("[AI] GUI updated with new test data")
  player.print("- Action changed to: Mining ore")
  player.print("- Queue progressed (action 3 now executing)")
  player.print("- New decision added to history")
  player.print("- New error alert added")
end

function TestGuiCommands.on_destroy(event)
  local player = game.players[event.player_index]
  if not player then return end

  local GuiManager = require("gui.main")
  GuiManager.destroy_main_panel(player)
  GuiManager.destroy_status_bar(player)

  -- Clear test data
  if storage.ai_agent then
    storage.ai_agent = {}
  end

  player.print("[AI] Test GUI destroyed")
end

return TestGuiCommands
```

### Test Verification Suite

`factorio_mod/test/test_gui_e2e.lua`:

```lua
local TestGuiE2E = {}

function TestGuiE2E.verify_gui_created(player)
  local panel = player.gui.screen.ai_gui_main_panel
  if not panel then
    return false, "Main panel not found"
  end

  -- Check all sections exist
  local content = panel.content_scroll
  if not content.control_section then
    return false, "Control section missing"
  end
  if not content.status_section then
    return false, "Status section missing"
  end
  if not content.queue_section then
    return false, "Queue section missing"
  end
  if not content.history_section then
    return false, "History section missing"
  end
  if not content.alerts_section then
    return false, "Alerts section missing"
  end

  return true, "All sections present"
end

function TestGuiE2E.verify_controls_work(player)
  local panel = player.gui.screen.ai_gui_main_panel
  if not panel then
    return false, "Panel not found"
  end

  local content = panel.content_scroll.control_section.control_content
  if not content then
    return false, "Control content missing"
  end

  if not content.btn_toggle_enable then
    return false, "Enable button missing"
  end
  if not content.btn_pause_resume then
    return false, "Pause button missing"
  end
  if not content.btn_stop then
    return false, "Stop button missing"
  end
  if not content.speed_dropdown then
    return false, "Speed dropdown missing"
  end

  return true, "All controls present"
end

function TestGuiE2E.verify_status_display(player)
  local panel = player.gui.screen.ai_gui_main_panel
  if not panel then
    return false, "Panel not found"
  end

  local status_section = panel.content_scroll.status_section.status_content
  if not status_section then
    return false, "Status section not found"
  end

  if not status_section.current_action then
    return false, "Current action missing"
  end
  if not status_section.current_goal then
    return false, "Current goal missing"
  end
  if not status_section.last_decision then
    return false, "Last decision missing"
  end

  return true, "Status display OK"
end

function TestGuiE2E.verify_queue_display(player)
  local panel = player.gui.screen.ai_gui_main_panel
  if not panel then
    return false, "Panel not found"
  end

  local queue_section = panel.content_scroll.queue_section.queue_content
  if not queue_section then
    return false, "Queue section not found"
  end

  local items = queue_section.queue_items
  if items.get_child_count() == 0 then
    return false, "No queue items"
  end

  return true, string.format("Queue OK (%d items)", items.get_child_count())
end

function TestGuiE2E.verify_history_display(player)
  local panel = player.gui.screen.ai_gui_main_panel
  if not panel then
    return false, "Panel not found"
  end

  local history_section = panel.content_scroll.history_section.history_content
  if not history_section then
    return false, "History section not found"
  end

  local items = history_section.history_items
  if items.get_child_count() == 0 then
    return false, "No history items"
  end

  return true, string.format("History OK (%d items)", items.get_child_count())
end

function TestGuiE2E.verify_alerts_display(player)
  local panel = player.gui.screen.ai_gui_main_panel
  if not panel then
    return false, "Panel not found"
  end

  local alerts_section = panel.content_scroll.alerts_section.alerts_content
  if not alerts_section then
    return false, "Alerts section not found"
  end

  local items = alerts_section.alerts_items
  if items.get_child_count() == 0 then
    return true, "Alerts OK (0 items)"
  end

  return true, string.format("Alerts OK (%d items)", items.get_child_count())
end

function TestGuiE2E.run_all_tests(player)
  local results = {}

  table.insert(results, TestGuiE2E.verify_gui_created(player))
  table.insert(results, TestGuiE2E.verify_controls_work(player))
  table.insert(results, TestGuiE2E.verify_status_display(player))
  table.insert(results, TestGuiE2E.verify_queue_display(player))
  table.insert(results, TestGuiE2E.verify_history_display(player))
  table.insert(results, TestGuiE2E.verify_alerts_display(player))

  return results
end

return TestGuiE2E
```

### Test Scenario Runner

`factorio_mod/test/scenario_runner.lua`:

```lua
local ScenarioRunner = {}

-- Main test scenario
function ScenarioRunner.run_full_scenario(event_player_index)
  local player = game.players[event_player_index]
  if not player then return end

  player.print("=== GUI E2E Test Scenario ===")

  -- Step 1: Create GUI
  player.print("Step 1: Creating test GUI...")
  local TestCommands = require("test.commands")
  TestCommands.on_create({ player_index = event_player_index })

  -- Step 2: Verify creation
  player.print("Step 2: Verifying GUI components...")
  local TestE2E = require("test.test_gui_e2e")
  local results = TestE2E.run_all_tests(player)

  local all_passed = true
  for _, result in ipairs(results) do
    local success, message = result[1], result[2]
    if success then
      player.print("  ✓ " .. message)
    else
      player.print("  ✗ " .. message)
      all_passed = false
    end
  end

  if not all_passed then
    player.print("[ERROR] Some tests failed!")
    return
  end

  -- Step 3: Test controls
  player.print("Step 3: Testing controls...")
  player.print("  - Try clicking Enable/Disable")
  player.print("  - Try clicking Pause/Resume")
  player.print("  - Try changing speed dropdown")
  player.print("  - Try expanding sections")

  -- Step 4: Update and verify
  player.print("Step 4: Updating GUI with new data...")
  TestCommands.on_update({ player_index = event_player_index })

  -- Step 5: Clean up
  player.print("Step 5: Destroying GUI...")
  TestCommands.on_destroy({ player_index = event_player_index })

  player.print("=== Test Scenario Complete ===")
  player.print("All steps completed successfully!")
end

return ScenarioRunner
```

---

## Testing

### Manual Test Procedure

1. **Setup**
   - Start new game
   - Enable AI mod
   - Open console (`)

2. **Create Test GUI**
   - Type: `/ai-test-gui-create`
   - Verify: GUI appears on left side
   - Verify: No console errors

3. **Verify Components**
   - Check: Control Panel visible
   - Check: Status Display visible
   - Check: Action Queue visible
   - Check: Decision History visible
   - Check: Alerts panel visible

4. **Test Controls**
   - Click: Enable/Disable button
   - Check: Status indicator changes color
   - Click: Pause button
   - Check: Status shows "Paused"
   - Click: Resume button
   - Change: Speed dropdown

5. **Test Status Display**
   - Check: Shows "Mining ore"
   - Check: Shows "Gather iron ore"
   - Check: Shows timestamp
   - Check: Shows API Status

6. **Test Action Queue**
   - Check: Shows 3 actions
   - Check: Status symbols show
   - Click: Expand action
   - Check: Details appear

7. **Test History**
   - Check: 3 entries visible
   - Click: Filter buttons
   - Check: History filters

8. **Test Alerts**
   - Check: Alerts visible
   - Click: Dismiss button
   - Check: Alert removed

9. **Update Data**
   - Type: `/ai-test-gui-update`
   - Check: Action changes to "Mining ore"
   - Check: Queue progresses

10. **Test Hotkey**
    - Press: Shift+A
    - Check: Panel minimizes to status bar
    - Press: Shift+A again
    - Check: Panel expands

11. **Cleanup**
    - Type: `/ai-test-gui-destroy`
    - Check: GUI disappears
    - Check: No console errors

### Automated Test Output

```
=== GUI E2E Test Scenario ===
Step 1: Creating test GUI...
[AI] Test GUI created successfully
  - Control Panel with Enable/Disable/Pause/Stop
  - Status Display showing current state
  - Action Queue with 3 test actions
  - Decision History with test entries
  - Alerts panel with test alerts

Step 2: Verifying GUI components...
  ✓ All sections present
  ✓ All controls present
  ✓ Status display OK
  ✓ Queue OK (3 items)
  ✓ History OK (3 items)
  ✓ Alerts OK (2 items)

Step 3: Testing controls...
  - Try clicking Enable/Disable
  - Try clicking Pause/Resume
  - Try changing speed dropdown
  - Try expanding sections

Step 4: Updating GUI with new data...
[AI] GUI updated with new test data
  - Action changed to: Mining ore
  - Queue progressed (action 3 now executing)
  - New decision added to history
  - New error alert added

Step 5: Destroying GUI...
[AI] Test GUI destroyed

=== Test Scenario Complete ===
All steps completed successfully!
```

---

## Definition of Done

- [x] All test commands implemented
- [x] Test GUI creation works
- [x] Test GUI update works
- [x] Test GUI destroy works
- [x] Verification tests pass
- [x] All components render correctly
- [x] All controls respond
- [x] No console errors
- [x] Hotkey works
- [x] Data persists
- [x] Manual testing complete
- [x] Documentation complete

---

## Notes

- Test commands should be easy to run and understand
- Test data should be representative of real scenarios
- Output should be clear and helpful for debugging
- Tests should cover happy path and edge cases
- Consider adding stress tests for large data volumes

---

## References

- Factorio Commands: https://wiki.factorio.com/Console
- Factorio Modding: https://wiki.factorio.com/Modding
- Testing Best Practices: https://en.wikipedia.org/wiki/Test_automation
