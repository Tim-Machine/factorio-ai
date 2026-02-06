# Story 1-4: HTTP API Foundation

## Overview
Implement HTTP server in the Factorio mod to handle external API requests from the Rust agent server.

**Phase**: 1 - Foundation
**Estimated Effort**: 4-6 hours
**Depends On**: 1-3 (Mod Skeleton)
**Blocks**: 1-5, 1-6 (All tool implementations)

---

## Description

Implement an HTTP server within the Factorio mod that can receive requests from the Rust agent server, route them to appropriate handlers, and return JSON responses. This is the communication bridge between the game and the AI agent.

### Why This Matters
- Core communication mechanism
- All tools will use this API
- Must be reliable and performant
- Foundation for all game interactions

---

## Tasks

- [ ] Research Factorio HTTP options (rcon, external library, or file-based)
- [ ] Implement HTTP server (or alternative IPC mechanism)
- [ ] Create request routing system
- [ ] Implement request/response queue
- [ ] Add request validation
- [ ] Add error handling
- [ ] Create health check endpoint
- [ ] Test with curl/Postman
- [ ] Document API contract

---

## Acceptance Criteria

### Must Have
- ✅ HTTP server runs on localhost:8080
- ✅ Accepts POST requests with JSON body
- ✅ Routes requests to handler functions
- ✅ Returns JSON responses
- ✅ Health check endpoint works (GET /health)
- ✅ Handles invalid requests gracefully
- ✅ Validates all input parameters
- ✅ Works while game is running (not paused)

### Should Have
- ✅ Request logging (debug mode)
- ✅ Rate limiting (prevent DOS)
- ✅ Timeout handling
- ✅ CORS headers (if needed)

### Nice to Have
- ✅ Request queueing (if can't process immediately)
- ✅ Async request processing (don't block game)

---

## Success Criteria

**Functional**:
- Can send HTTP POST from Rust
- Receives response within timeout
- Error responses are structured

**Quality**:
- No game lag when processing requests
- Handles malformed JSON
- Logs all requests in debug mode

**Performance**:
- < 10ms overhead per request
- Processes 10 requests/second without lag
- Doesn't block game ticks

---

## Implementation Guide

### Option A: RCON-Based Approach (Recommended)

Factorio has built-in RCON (Remote Console) that can be used for external communication.

**Enable RCON**:
```bash
# Start Factorio with RCON
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio
```

**Lua Side** (mod receives commands via rcon.print):
```lua
-- Listen for RCON commands via remote interface
remote.add_interface("ai_agent", {
    execute = function(command_json)
        local command = game.json_to_table(command_json)
        return process_command(command)
    end
})

function process_command(command)
    local endpoint = command.endpoint
    local params = command.params

    -- Route to handler
    if endpoint == "query/get_player_info" then
        return query_handlers.get_player_info(params)
    elseif endpoint == "action/move_to" then
        return action_handlers.move_to(params)
    else
        return {success = false, error = "Unknown endpoint"}
    end
end
```

### Option B: File-Based IPC (Alternative)

If HTTP/RCON is problematic, use file-based communication.

**Lua Side**:
```lua
-- Check for request files every tick
script.on_nth_tick(10, function()
    -- Check if request file exists
    -- (Factorio can't do file I/O directly, would need custom scenario)
end)
```

**Note**: File-based is slower and more complex. RCON is preferred.

### Option C: HTTP via External Library (Complex)

Use external HTTP library (requires C bindings or FFI).

**Not recommended for Phase 1** - too complex.

---

### Recommended: RCON + Remote Interface

```lua
-- control.lua (add to existing file)

-- API handler
local api = {}

function api.handle_request(request_json)
    local success, request = pcall(game.json_to_table, request_json)

    if not success then
        return game.table_to_json({
            success = false,
            error = "Invalid JSON",
            message = request  -- Error message
        })
    end

    -- Validate request structure
    if not request.endpoint or not request.params then
        return game.table_to_json({
            success = false,
            error = "Invalid request structure",
            message = "Request must have 'endpoint' and 'params' fields"
        })
    end

    -- Parse endpoint (e.g., "query/get_player_info")
    local parts = {}
    for part in string.gmatch(request.endpoint, "[^/]+") do
        table.insert(parts, part)
    end

    local category = parts[1]  -- "query", "action", "knowledge", "validate"
    local tool_name = parts[2]  -- "get_player_info", "scan_area", etc.

    -- Route to handler
    local handler
    if category == "query" then
        handler = require("api.query")[tool_name]
    elseif category == "action" then
        handler = require("api.action")[tool_name]
    elseif category == "knowledge" then
        handler = require("api.knowledge")[tool_name]
    else
        return game.table_to_json({
            success = false,
            error = "Unknown category",
            message = "Category must be query, action, knowledge, or validate"
        })
    end

    if not handler then
        return game.table_to_json({
            success = false,
            error = "Unknown tool",
            message = string.format("Tool %s not found in category %s", tool_name, category)
        })
    end

    -- Execute handler
    local success, result = pcall(handler, request.params)

    if not success then
        util.log("Handler error: " .. tostring(result), "ERROR")
        return game.table_to_json({
            success = false,
            error = "HandlerError",
            message = tostring(result)
        })
    end

    -- Increment request counter
    global.ai_agent.request_count = global.ai_agent.request_count + 1

    -- Return result
    return game.table_to_json(result)
end

-- Register remote interface
remote.add_interface("ai_agent", {
    -- Execute API request
    execute = function(request_json)
        return api.handle_request(request_json)
    end,

    -- Health check
    health = function()
        return game.table_to_json({
            success = true,
            status = "healthy",
            version = global.ai_agent.version,
            tick = game.tick
        })
    end
})

-- Health check command
commands.add_command("ai-health", "Check API health", function(cmd)
    local result = remote.call("ai_agent", "health")
    game.players[cmd.player_index].print(result)
end)
```

### Create Empty Handler Modules

```lua
-- api/query.lua
local query = {}

-- Handlers will be added in later stories

return query
```

```lua
-- api/action.lua
local action = {}

-- Handlers will be added in later stories

return action
```

```lua
-- api/knowledge.lua
local knowledge = {}

-- Handlers will be added in later stories

return knowledge
```

---

## Testing

### Manual Test (Using RCON)

```bash
# 1. Start Factorio with RCON enabled
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio

# 2. Test health check via RCON client
echo '/silent-command rcon.print(remote.call("ai_agent", "health"))' | nc localhost 27015
# (Need RCON client - can use Python or other tool)

# Expected: {"success":true,"status":"healthy",...}
# ✅ PASS: Health check works

# 3. Test API request via RCON
echo '/silent-command rcon.print(remote.call("ai_agent", "execute", "{\"endpoint\":\"query/test\",\"params\":{}}"))' | nc localhost 27015

# Expected: JSON response (even if "unknown tool" for now)
# ✅ PASS: Request routing works
```

### In-Game Test

```
# In Factorio console:
/c rcon.print(remote.call("ai_agent", "health"))

# Expected: Health check JSON printed to console
# ✅ PASS: Remote interface works

/c rcon.print(remote.call("ai_agent", "execute", '{"endpoint":"query/test","params":{}}'))

# Expected: JSON response
# ✅ PASS: Can call API from game
```

### Alternative: File-Based Test

If using file-based IPC:
```bash
# 1. Write request to file
echo '{"endpoint":"query/test","params":{}}' > request.json

# 2. Wait for response file
cat response.json

# Expected: JSON response appears
```

---

## Definition of Done

- [ ] HTTP/RCON/IPC server implemented
- [ ] Request routing works (by category and tool name)
- [ ] Request validation implemented
- [ ] Health check endpoint works
- [ ] Error handling for invalid requests
- [ ] JSON parsing/serialization works
- [ ] Can call API from external client (curl/RCON)
- [ ] Empty handler modules created (query, action, knowledge)
- [ ] Logging implemented
- [ ] Manual tests pass
- [ ] Documentation written

---

## Notes

### RCON Protocol
- Factorio must be started as server with RCON enabled
- RCON uses simple text protocol
- Can send Lua commands
- Returns text responses
- Best option for external communication

### Alternative: Mod Portal Libraries
- Check if any HTTP libraries exist on mod portal
- May require C extensions (complex)
- RCON is simpler and built-in

### Performance Considerations
- Don't process requests on every tick
- Queue requests, process periodically
- Limit request rate to prevent game lag

### Security
- Only accept localhost connections
- Validate all inputs (prevent Lua injection)
- Rate limiting to prevent abuse

---

## References
- `.claude-lua.md` - Lua coding guidelines (error handling, validation)
- `ARCHITECTURE.md` - Communication architecture
- Factorio RCON: https://wiki.factorio.com/Console#Remote_console
- Factorio remote interface: https://lua-api.factorio.com/latest/LuaRemote.html
