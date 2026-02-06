# API Testing Guide

This document explains how to test the HTTP API foundation implemented in Story 1-4.

## Overview

The mod uses Factorio's RCON (Remote Console) and remote interface system for external communication. This allows the Rust agent server to send commands and receive responses from the game.

## Architecture

```
Rust Agent ──[RCON]──> Factorio Server ──[remote.call]──> Mod API Handler
                                                              │
                                                              ├─> query.lua
                                                              ├─> action.lua
                                                              └─> knowledge.lua
```

## Starting Factorio with RCON

To enable RCON, start Factorio as a server:

```bash
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio
```

Parameters:
- `--start-server save.zip` - Load and run as dedicated server
- `--rcon-port 27015` - Port for RCON connections (default: 27015)
- `--rcon-password factorio` - Password for RCON authentication

## In-Game Testing

You can test the API directly from the Factorio console without RCON:

### Health Check

```lua
/c rcon.print(remote.call("ai_agent", "health"))
```

Expected output:
```json
{"success":true,"status":"healthy","version":"0.1.0","tick":12345,"enabled":false,"request_count":0}
```

### Test API Request

```lua
/c rcon.print(remote.call("ai_agent", "execute", '{"endpoint":"query/test","params":{"foo":"bar"}}'))
```

Expected output:
```json
{"success":true,"message":"API is working correctly","echo":{"foo":"bar"}}
```

### Invalid Endpoint Test

```lua
/c rcon.print(remote.call("ai_agent", "execute", '{"endpoint":"invalid/tool","params":{}}'))
```

Expected output:
```json
{"success":false,"error":"Unknown tool","message":"Tool tool not found in category invalid"}
```

### Invalid JSON Test

```lua
/c rcon.print(remote.call("ai_agent", "execute", 'not valid json'))
```

Expected output:
```json
{"success":false,"error":"Invalid JSON","message":"...error details..."}
```

### Get Player Info (Story 1-5)

```lua
/c rcon.print(remote.call("ai_agent", "execute", '{"endpoint":"query/get_player_info","params":{}}'))
```

Expected output:
```json
{
  "success": true,
  "result": {
    "position": {"x": 0.5, "y": 0.5},
    "surface": "nauvis",
    "health": 250,
    "max_health": 250,
    "walking_state": "standing",
    "build_distance": 10,
    "reach_distance": 10,
    "inventory": {
      "main": [
        {"name": "iron-plate", "count": 50}
      ],
      "quickbar": []
    },
    "crafting_queue": [],
    "armor": "light-armor",
    "mining_target": null,
    "selected_entity": null
  }
}
```

Or use the convenience command:
```lua
/ai-test-player-info
```

## RCON Testing

### Using Python RCON Client

Install Python RCON client:
```bash
pip install factorio-rcon-py
```

Create test script `test_api.py`:
```python
from factorio_rcon import RCONClient

client = RCONClient("localhost", 27015, "factorio")

# Health check
response = client.execute('/silent-command rcon.print(remote.call("ai_agent", "health"))')
print("Health:", response)

# Test request
request = '{"endpoint":"query/test","params":{"test":"data"}}'
response = client.execute(f'/silent-command rcon.print(remote.call("ai_agent", "execute", \\'{request}\\'))')
print("API Response:", response)

client.close()
```

### Using netcat (Linux/Mac)

```bash
# Health check
echo '/silent-command rcon.print(remote.call("ai_agent", "health"))' | nc localhost 27015

# API request
echo '/silent-command rcon.print(remote.call("ai_agent", "execute", "{\"endpoint\":\"query/test\",\"params\":{}}"))' | nc localhost 27015
```

### Using RCON CLI Tool

There are various RCON CLI tools available:
- [mcrcon](https://github.com/Tiiffi/mcrcon) - Simple RCON client
- [factorio-rcon](https://github.com/fgardt/factorio-rcon) - Factorio-specific RCON client

## API Request Format

All API requests must follow this structure:

```json
{
  "endpoint": "category/tool_name",
  "params": {
    "param1": "value1",
    "param2": 123
  }
}
```

### Endpoint Format

Format: `category/tool_name`

Categories:
- `query` - Read-only queries (e.g., `query/get_player_info`)
- `action` - Commands that modify game state (e.g., `action/move_to`)
- `knowledge` - Game information/reference data (e.g., `knowledge/get_recipes`)

### Response Format

Success response:
```json
{
  "success": true,
  "data": {...}
}
```

Error response:
```json
{
  "success": false,
  "error": "ErrorType",
  "message": "Human-readable error message"
}
```

## Custom Commands

The mod also provides custom commands for debugging:

### Check Status
```
/ai-status
```

Shows:
- Enabled status
- Version
- Request count
- Uptime

### Health Check
```
/ai-health
```

Returns JSON health check response.

### Enable/Disable AI
```
/ai-enable
/ai-disable
```

Enable or disable AI agent control.

## Validation

The API performs the following validation:

1. **JSON Parsing** - Request must be valid JSON
2. **Structure** - Must have `endpoint` and `params` fields
3. **Endpoint Format** - Must be `category/tool_name`
4. **Category** - Must be `query`, `action`, or `knowledge`
5. **Handler Exists** - Tool must be implemented
6. **Handler Execution** - Handler must not throw errors

## Error Handling

The API handles errors at multiple levels:

1. **JSON Parse Error** - Returns `Invalid JSON` error
2. **Structure Error** - Returns `Invalid request structure` error
3. **Routing Error** - Returns `Unknown category` or `Unknown tool` error
4. **Handler Error** - Returns `HandlerError` with exception details

## Performance

The API is designed to:
- Process requests synchronously (blocking)
- Not interfere with game ticks
- Log requests in debug mode only
- Track request count for monitoring

## Next Steps

After validating the API foundation works:

1. Story 1-5: Implement `get_player_info` query tool
2. Story 1-6: Implement Rust RCON client
3. Story 1-7: Create basic agent loop
4. Story 2-1: Implement `scan_area` query tool
5. Story 2-2: Implement `move_to` action tool

## Troubleshooting

### "Remote interface ai_agent not found"

The mod is not loaded. Check:
- Mod is in correct directory
- Mod is enabled in game
- Game was restarted after installing mod

### "Handler error"

Check factorio-current.log for detailed error message.

### RCON connection refused

Check:
- Factorio is running as server
- RCON is enabled with correct port
- Password is correct
- Firewall allows connection

## References

- [Factorio RCON Documentation](https://wiki.factorio.com/Console#Remote_console)
- [Factorio Remote Interface API](https://lua-api.factorio.com/latest/LuaRemote.html)
- [Factorio Console Commands](https://wiki.factorio.com/Console)
