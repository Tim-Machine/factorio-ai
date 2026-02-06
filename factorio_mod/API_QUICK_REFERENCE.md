# API Quick Reference

## Remote Interface Calls

### Health Check
```lua
remote.call("ai_agent", "health")
```

Returns:
```json
{
  "success": true,
  "status": "healthy",
  "version": "0.1.0",
  "tick": 12345,
  "enabled": false,
  "request_count": 0
}
```

### Execute API Request
```lua
remote.call("ai_agent", "execute", request_json)
```

Request format:
```json
{
  "endpoint": "category/tool_name",
  "params": {...}
}
```

## Available Endpoints

### Query Category (Read-only)

#### query/test
Test endpoint for validation.

Request:
```json
{
  "endpoint": "query/test",
  "params": {"foo": "bar"}
}
```

Response:
```json
{
  "success": true,
  "message": "API is working correctly",
  "echo": {"foo": "bar"}
}
```

#### query/get_player_info
Get comprehensive player information.

Request:
```json
{
  "endpoint": "query/get_player_info",
  "params": {}
}
```

Response:
```json
{
  "success": true,
  "result": {
    "position": {"x": 0, "y": 0},
    "surface": "nauvis",
    "health": 250,
    "max_health": 250,
    "walking_state": "standing",
    "build_distance": 10,
    "reach_distance": 10,
    "inventory": {
      "main": [...],
      "quickbar": [...]
    },
    "crafting_queue": [...]
  }
}
```

### Action Category (Game-modifying)

(To be implemented in later stories)

### Knowledge Category (Game reference data)

(To be implemented in later stories)

## Error Responses

### Invalid JSON
```json
{
  "success": false,
  "error": "Invalid JSON",
  "message": "Error message from JSON parser"
}
```

### Invalid Request Structure
```json
{
  "success": false,
  "error": "Invalid request structure",
  "message": "Request must have 'endpoint' and 'params' fields"
}
```

### Invalid Endpoint Format
```json
{
  "success": false,
  "error": "Invalid endpoint format",
  "message": "Endpoint must be in format 'category/tool_name'"
}
```

### Unknown Category
```json
{
  "success": false,
  "error": "Unknown category",
  "message": "Category must be query, action, or knowledge"
}
```

### Unknown Tool
```json
{
  "success": false,
  "error": "Unknown tool",
  "message": "Tool tool_name not found in category category"
}
```

### Handler Error
```json
{
  "success": false,
  "error": "HandlerError",
  "message": "Error details from handler"
}
```

## Console Commands

### /ai-status
Show AI agent status including uptime, request count, and enabled state.

### /ai-enable
Enable AI agent control.

### /ai-disable
Disable AI agent control.

### /ai-health
Check API health (returns JSON).

## RCON Setup

Start Factorio with RCON:
```bash
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio
```

## Adding New Handlers

### 1. Choose Category
- `query` - Read-only operations
- `action` - Game-modifying operations
- `knowledge` - Reference data

### 2. Add Handler Function

Edit `api/query.lua`, `api/action.lua`, or `api/knowledge.lua`:

```lua
-- api/query.lua
function query.my_new_tool(params)
    -- Validate params
    if not params.required_field then
        return {
            success = false,
            error = "ValidationError",
            message = "Missing required_field"
        }
    end

    -- Perform operation
    local result = do_something(params)

    -- Return success
    return {
        success = true,
        result = result
    }
end
```

### 3. Call via API

```lua
/c rcon.print(remote.call("ai_agent", "execute", '{"endpoint":"query/my_new_tool","params":{"required_field":"value"}}'))
```

## Best Practices

1. **Always validate params** - Check required fields and types
2. **Return consistent format** - Always include `success` field
3. **Handle errors gracefully** - Use pcall for risky operations
4. **Log errors** - Use `util.log()` for debugging
5. **Keep handlers focused** - One tool, one responsibility
6. **Document params** - Comment expected parameters
7. **Test thoroughly** - Test success and error cases

## Validation Helpers

Available in `lib/util.lua`:

```lua
-- Validate position parameter
local valid, error_msg = util.validate_position(params.position)
if not valid then
    return {success = false, error = "ValidationError", message = error_msg}
end

-- Get table size
local count = util.table_size(params)

-- Serialize entity
local entity_data = util.serialize_entity(entity)

-- Serialize inventory
local items = util.serialize_inventory(inventory)
```

## Debugging

### Enable Debug Logging

Edit `config.lua`:
```lua
debug_mode = true
```

### Check Logs

Logs are written to:
- Factorio console (visible in game)
- `factorio-current.log` file

### Test Incrementally

1. Test JSON parsing
2. Test request validation
3. Test routing
4. Test handler logic
5. Test error cases

### Use pcall for Safety

```lua
local success, result = pcall(function()
    -- Risky code here
    return do_something()
end)

if not success then
    util.log("Error: " .. tostring(result), "ERROR")
    return {success = false, error = "HandlerError", message = tostring(result)}
end
```
