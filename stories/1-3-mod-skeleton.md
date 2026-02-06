# Story 1-3: Factorio Mod Skeleton

## Overview
Create the basic Factorio mod structure with metadata, control script, and module organization.

**Phase**: 1 - Foundation
**Estimated Effort**: 2-3 hours
**Depends On**: None (can do in parallel with 1-1)
**Blocks**: 1-4 (HTTP API), 1-5 (First tool)

---

## Description

Create a minimal Factorio mod that loads successfully in the game. This includes the mod info file, basic control script, and module structure for future API implementation.

### Why This Matters
- Establishes mod structure early
- Verifies we can load and run Lua in Factorio
- Sets up module organization for all future tools
- Creates foundation for HTTP API

---

## Tasks

- [ ] Create mod directory structure
- [ ] Write info.json with mod metadata
- [ ] Create control.lua (main entry point)
- [ ] Set up module organization (api/, lib/)
- [ ] Add basic event handlers
- [ ] Create config.lua for settings
- [ ] Add debug commands for testing
- [ ] Test mod loads in Factorio

---

## Acceptance Criteria

### Must Have
- ✅ Mod appears in Factorio mod list
- ✅ Mod loads without errors
- ✅ Basic event handlers work (on_init, on_tick)
- ✅ Module structure follows `.claude-lua.md`
- ✅ Global state initializes correctly
- ✅ Debug command works (/ai-status)

### Should Have
- ✅ Config file for mod settings
- ✅ Utility module with helper functions
- ✅ Logging to Factorio console
- ✅ Version number follows semver

### Nice to Have
- ✅ Thumbnail image for mod
- ✅ Changelog file
- ✅ License file

---

## Success Criteria

**Functional**:
- Mod loads in Factorio without errors
- Can start new game with mod active
- Debug command responds
- Global state persists across saves

**Quality**:
- Code follows `.claude-lua.md` guidelines
- Proper module organization
- No global variables (except `global` table)
- All variables are `local`

**Documentation**:
- info.json has clear description
- README.md explains what mod does
- Comments explain non-obvious code

---

## Implementation Guide

### Directory Structure
```
factorio_mod/
├── info.json              # Mod metadata
├── control.lua            # Main entry point
├── config.lua             # Configuration
├── README.md              # Mod documentation
├── changelog.txt          # Version history
├── thumbnail.png          # Mod icon (optional)
├── api/                   # API handlers (empty for now)
│   └── .gitkeep
└── lib/                   # Utility modules
    └── util.lua           # Helper functions
```

### info.json
```json
{
  "name": "factorio-ai-agent",
  "version": "0.1.0",
  "title": "Factorio AI Agent",
  "author": "Your Name",
  "factorio_version": "1.1",
  "dependencies": [],
  "description": "Provides HTTP API for external AI agent to play Factorio. Part of the Factorio AI Agent project.",
  "homepage": ""
}
```

### control.lua
```lua
-- control.lua
-- Main entry point for Factorio AI Agent mod

-- Load modules
local util = require("lib.util")
local config = require("config")

-- Initialize global state (persists across saves)
script.on_init(function()
    util.log("Factorio AI Agent mod initializing...")

    global.ai_agent = {
        enabled = false,
        player_index = 1,
        version = "0.1.0",
        initialized_at = game.tick,
        request_count = 0
    }

    util.log("Initialization complete")
end)

-- Load existing state
script.on_load(function()
    util.log("Factorio AI Agent mod loaded")
end)

-- Configuration changes
script.on_configuration_changed(function(data)
    util.log("Configuration changed, mod version: " .. global.ai_agent.version)

    -- Handle version migrations if needed
    if data.mod_changes and data.mod_changes["factorio-ai-agent"] then
        local old_version = data.mod_changes["factorio-ai-agent"].old_version
        local new_version = data.mod_changes["factorio-ai-agent"].new_version
        util.log(string.format("Migrating from %s to %s", old_version or "none", new_version))
    end
end)

-- Periodic tick (every second)
script.on_nth_tick(60, function(event)
    if global.ai_agent.enabled then
        -- TODO: Process API requests (Story 1-4)
    end
end)

-- Debug commands
commands.add_command("ai-status", "Show AI agent status", function(cmd)
    local player = game.players[cmd.player_index]

    if not global.ai_agent then
        player.print("AI Agent: Not initialized")
        return
    end

    player.print(string.format(
        "=== AI Agent Status ===\n" ..
        "Enabled: %s\n" ..
        "Version: %s\n" ..
        "Requests Processed: %d\n" ..
        "Uptime: %d ticks",
        tostring(global.ai_agent.enabled),
        global.ai_agent.version,
        global.ai_agent.request_count,
        game.tick - global.ai_agent.initialized_at
    ))
end)

commands.add_command("ai-enable", "Enable AI agent control", function(cmd)
    global.ai_agent.enabled = true
    game.players[cmd.player_index].print("AI Agent: Enabled")
end)

commands.add_command("ai-disable", "Disable AI agent control", function(cmd)
    global.ai_agent.enabled = false
    game.players[cmd.player_index].print("AI Agent: Disabled")
end)
```

### config.lua
```lua
-- config.lua
-- Configuration for Factorio AI Agent mod

local config = {
    -- HTTP API settings
    http_port = 8080,
    http_host = "localhost",
    max_requests_per_second = 10,

    -- Scan limits
    max_scan_radius = 100,
    default_scan_radius = 32,

    -- Action timeouts
    default_action_timeout = 30, -- seconds
    movement_timeout = 60,

    -- Debug settings
    enable_debug_rendering = true,
    log_all_requests = false,

    -- Performance
    entity_update_interval = 60, -- ticks (1 second)
}

return config
```

### lib/util.lua
```lua
-- lib/util.lua
-- Utility functions for Factorio AI Agent mod

local util = {}

-- Logging function
function util.log(message, level)
    level = level or "INFO"
    game.print(string.format("[AI Agent] [%s] %s", level, message))
    log(string.format("[AI Agent] [%s] %s", level, message))
end

-- Calculate distance between two positions
function util.calculate_distance(p1, p2)
    local dx = p2.x - p1.x
    local dy = p2.y - p1.y
    return math.sqrt(dx * dx + dy * dy)
end

-- Serialize entity to JSON-compatible table
function util.serialize_entity(entity)
    if not entity or not entity.valid then
        return nil
    end

    return {
        id = entity.unit_number,
        name = entity.name,
        type = entity.type,
        position = {x = entity.position.x, y = entity.position.y},
        direction = entity.direction,
        health = entity.health,
        force = entity.force.name
    }
end

-- Serialize inventory
function util.serialize_inventory(inventory)
    if not inventory or not inventory.valid then
        return {}
    end

    local items = {}
    local contents = inventory.get_contents()

    for name, count in pairs(contents) do
        table.insert(items, {name = name, count = count})
    end

    return items
end

-- Validate position parameter
function util.validate_position(position)
    if not position then
        return false, "Missing position parameter"
    end

    if type(position) ~= "table" then
        return false, "Position must be a table"
    end

    if not position.x or not position.y then
        return false, "Position must have x and y fields"
    end

    if type(position.x) ~= "number" or type(position.y) ~= "number" then
        return false, "Position x and y must be numbers"
    end

    return true
end

return util
```

---

## Testing

### Manual Test

```bash
# 1. Copy mod to Factorio mods directory
cp -r factorio_mod ~/factorio/mods/factorio-ai-agent
# Windows: %appdata%\Factorio\mods\

# 2. Launch Factorio

# 3. Check mods menu
# Expected: "Factorio AI Agent" appears in list
# ✅ PASS: Mod is detected

# 4. Enable mod, restart Factorio

# 5. Start new game

# Expected: Game loads without errors
# Check factorio-current.log for errors
# ✅ PASS: No errors in log

# 6. Open console (~), run command
/ai-status

# Expected: Shows status output
# ✅ PASS: Command works, shows initialized state

# 7. Test enable/disable
/ai-enable
/ai-status

# Expected: Shows "Enabled: true"
# ✅ PASS: State changes correctly

# 8. Save and load game
# Save game, then load it

/ai-status

# Expected: State persists (shows same data)
# ✅ PASS: Global state survives save/load
```

---

## Definition of Done

- [ ] Mod directory structure created
- [ ] info.json has correct metadata
- [ ] control.lua loads without errors
- [ ] Module organization follows spec
- [ ] Global state initializes on_init
- [ ] Debug commands work (/ai-status, /ai-enable, /ai-disable)
- [ ] Utility functions implemented
- [ ] Config module exists
- [ ] Mod loads in Factorio
- [ ] No errors in factorio-current.log
- [ ] State persists across save/load
- [ ] Code follows `.claude-lua.md` guidelines

---

## Notes

### Factorio Mod Directory
- **Linux/Mac**: `~/.factorio/mods/`
- **Windows**: `%appdata%\Factorio\mods\`

### Mod Development Tips
- Factorio must be restarted when Lua code changes
- Check `factorio-current.log` for errors (in Factorio directory)
- Use `log()` function for debugging (outputs to log file)
- Use `game.print()` for in-game messages
- Test with fresh saves (old saves might have cached state)

### Factorio Version
Target Factorio 1.1+ (stable version). The mod should work with latest stable release.

### Next Steps
After this story:
1. Story 1-4: Implement HTTP API foundation
2. Story 1-5: Implement get_player_info tool
3. Later: Add all other tools

---

## References
- `.claude-lua.md` - Lua coding guidelines
- Factorio Lua API: https://lua-api.factorio.com/latest/
- Mod portal: https://mods.factorio.com/
- Modding tutorial: https://wiki.factorio.com/Tutorial:Modding_tutorial
