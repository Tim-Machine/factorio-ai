# Factorio AI Agent Mod

This mod provides an HTTP API that allows an external AI agent to play Factorio. It exposes game state information and allows the agent to perform actions like moving, mining, crafting, and building.

## Features

- **Query Tools**: Get player info, scan areas, check inventory, view recipes
- **Action Tools**: Move player, mine entities, place buildings, craft items
- **Knowledge Tools**: Get recipe details, tech tree, entity information
- **State Persistence**: Game state persists across saves
- **Debug Commands**: Test and monitor the AI agent

## Installation

1. Copy this folder to your Factorio mods directory:
   - **Windows**: `%appdata%\Factorio\mods\`
   - **Linux/Mac**: `~/.factorio/mods/`

2. Launch Factorio and enable the mod in the Mods menu

3. Start a new game or load an existing save

## Usage

### Starting with RCON

To enable external API access, start Factorio as a server with RCON:

```bash
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio
```

See `API_TESTING.md` for detailed testing instructions.

### Debug Commands

Open the console (`) and use these commands:

- `/ai-status` - Show AI agent status
- `/ai-enable` - Enable AI agent control
- `/ai-disable` - Disable AI agent control
- `/ai-health` - Check API health (returns JSON)

### In-Game API Testing

Test the API directly from the console:

```lua
-- Health check
/c rcon.print(remote.call("ai_agent", "health"))

-- Test request
/c rcon.print(remote.call("ai_agent", "execute", '{"endpoint":"query/test","params":{}}'))

-- Get player info
/c rcon.print(remote.call("ai_agent", "execute", '{"endpoint":"query/get_player_info","params":{}}'))
```

### Configuration

Edit `config.lua` to adjust settings:

- Scan radius limits
- Action timeouts
- Debug rendering options

## Development Status

**Version 0.1.0** - Foundation

- ✅ Basic mod structure
- ✅ Global state management
- ✅ Debug commands
- ✅ RCON-based API foundation
- ✅ Request routing and validation
- ✅ get_player_info tool
- ⏳ Additional tool implementations (coming in Stories 2+)

## Architecture

```
factorio_mod/
├── control.lua           # Main entry point, API handler, remote interface
├── config.lua            # Configuration settings
├── lib/
│   └── util.lua          # Utility functions
├── api/
│   ├── query.lua         # Read-only query handlers
│   ├── action.lua        # Game-modifying action handlers
│   └── knowledge.lua     # Game data/reference handlers
└── API_TESTING.md        # API testing guide
```

### API Communication Flow

```
Rust Agent ──[RCON]──> Factorio Server ──[remote.call]──> API Handler
                                                              │
                                                              ├─> query.lua
                                                              ├─> action.lua
                                                              └─> knowledge.lua
```

## Factorio API IntelliSense (LuaLS)

The mod includes generated Lua type definitions so editors (Cursor, VS Code with LuaLS) can provide completion and type information for the Factorio API (`game`, `defines`, `LuaEntity`, etc.).

- **Generated files**: `factorio_types/factorio_runtime.d.lua` and `factorio_types/factorio_prototype.d.lua` (created by the project script, not shipped in the mod zip).
- **Regenerate types**: From the repo root run:
  ```bash
  python scripts/generate_factorio_types.py
  ```
  Output is written to `factorio_mod/factorio_types/`. Use `--output-dir DIR` to change it, or `--offline RUNTIME_JSON PROTOTYPE_JSON` to use local API JSON files instead of fetching.
- **IDE setup**: The mod’s `.luarc.json` sets `workspace.library` to `["factorio_types"]`, so LuaLS loads these definitions when you open the mod folder. You get completion for `game.`, `defines.`, and all Factorio runtime/prototype types.

## Requirements

- Factorio 1.1 or higher
- No dependencies on other mods

## License

Part of the Factorio AI Agent project.

## Support

This mod is designed for AI agent integration. For issues or questions, refer to the main project documentation.
