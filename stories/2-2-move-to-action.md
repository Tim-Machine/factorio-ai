# Story 2-2: Implement move_to Action

## Overview
Implement the `move_to` action tool to move the player character to a specified position using pathfinding.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 5-7 hours
**Depends On**: 1-5 (get_player_info), 1-7 (Agent Loop)
**Blocks**: 2-3 (mine_entity), 2-4 (place_entity)

---

## Description

Implement the `move_to` action that navigates the player character to a target position using Factorio's built-in pathfinding. This is the first action tool and establishes the pattern for all movement-based operations.

### Why This Matters
- AI must move to locations before acting
- Tests action execution (not just queries)
- First stateful operation (movement takes time)
- Establishes async action pattern
- Essential for all future actions

---

## Tasks

### Lua (Mod)
- [ ] Implement move_to handler in `api/action.lua`
- [ ] Use Factorio pathfinding (player.walking_state)
- [ ] Track movement progress (stored in global state)
- [ ] Handle timeout (give up after X seconds)
- [ ] Handle obstacles (trees, water, etc.)
- [ ] Return success/failure with details
- [ ] Add movement status query

### Rust (Agent Server)
- [ ] Create MoveToParams struct
- [ ] Create MoveToResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Handle async movement (poll for completion)
- [ ] Add integration test

---

## Acceptance Criteria

### Must Have
- ✅ Player moves toward target position
- ✅ Stops when within radius of target
- ✅ Returns final position
- ✅ Returns distance traveled
- ✅ Handles timeout (doesn't move forever)
- ✅ Returns failure if path blocked (water, walls)
- ✅ Works across long distances (100+ tiles)
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Uses Factorio pathfinding (navigates around obstacles)
- ✅ Returns path preview (waypoints)
- ✅ Handles moving target (if entity moved)
- ✅ Configurable timeout

### Nice to Have
- ✅ Returns estimated time before starting
- ✅ Can cancel mid-movement
- ✅ Returns obstacles encountered

---

## Success Criteria

**Functional**:
- Successfully navigates to target
- Avoids obstacles (trees, rocks, water)
- Stops at correct distance
- Timeout works

**Quality**:
- Pathfinding is reasonable (not random walk)
- Doesn't get stuck in loops
- Handles unreachable targets gracefully

**Performance**:
- Pathfinding calculation < 100ms
- Movement speed matches player speed
- No unnecessary stops/starts

---

## Implementation Guide

### Lua Implementation

`api/action.lua`:
```lua
local action = {}
local util = require("lib.util")

function action.move_to(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Validate parameters
    local valid, error_msg = util.validate_position(params.position)
    if not valid then
        return {success = false, error = "InvalidPosition", message = error_msg}
    end

    local target = params.position
    local radius = params.radius or 0.5
    local timeout = params.timeout or 30  -- seconds

    -- Check if already at target
    local distance = util.calculate_distance(player.position, target)
    if distance <= radius then
        return {
            success = true,
            result = {
                final_position = {x = player.position.x, y = player.position.y},
                distance_traveled = 0,
                time_taken = 0,
                path_blocked = false
            }
        }
    end

    -- Check if target is reachable (rough check)
    local surface = player.surface
    local tiles = surface.find_tiles_filtered{
        position = target,
        radius = 1,
        name = {"water", "deepwater"}
    }

    if #tiles > 0 then
        return {
            success = false,
            error = "PathBlocked",
            message = "Target position is in water"
        }
    end

    -- Start movement
    local movement_id = global.ai_agent.next_movement_id or 1
    global.ai_agent.next_movement_id = movement_id + 1

    global.ai_agent.active_movements = global.ai_agent.active_movements or {}
    global.ai_agent.active_movements[movement_id] = {
        player_index = player_index,
        target = target,
        radius = radius,
        started_at = game.tick,
        start_position = {x = player.position.x, y = player.position.y},
        timeout_ticks = timeout * 60,
        status = "moving"
    }

    -- Set player walking state
    local direction = util.calculate_direction(player.position, target)
    player.walking_state = {
        walking = true,
        direction = direction
    }

    return {
        success = true,
        result = {
            status = "moving",
            movement_id = movement_id,
            estimated_time = distance / 5.5  -- Player speed ~5.5 tiles/s
        }
    }
end

-- Check movement status (called periodically)
function action.get_movement_status(params)
    local movement_id = params.movement_id

    if not global.ai_agent.active_movements then
        return {success = false, error = "No active movements"}
    end

    local movement = global.ai_agent.active_movements[movement_id]
    if not movement then
        return {success = false, error = "Movement not found"}
    end

    return {success = true, result = movement}
end

-- Periodic update (runs every 10 ticks)
script.on_nth_tick(10, function(event)
    if not global.ai_agent.active_movements then return end

    for movement_id, movement in pairs(global.ai_agent.active_movements) do
        local player = game.players[movement.player_index]

        if player and player.valid then
            local distance = util.calculate_distance(player.position, movement.target)
            local ticks_elapsed = game.tick - movement.started_at

            -- Check if reached target
            if distance <= movement.radius then
                movement.status = "completed"
                movement.final_position = {x = player.position.x, y = player.position.y}
                movement.distance_traveled = util.calculate_distance(
                    movement.start_position,
                    movement.final_position
                )
                movement.time_taken = ticks_elapsed / 60.0
                player.walking_state = {walking = false}

            -- Check if timeout
            elseif ticks_elapsed > movement.timeout_ticks then
                movement.status = "timeout"
                movement.final_position = {x = player.position.x, y = player.position.y}
                player.walking_state = {walking = false}

            else
                -- Still moving, update direction
                local direction = util.calculate_direction(player.position, movement.target)
                player.walking_state = {
                    walking = true,
                    direction = direction
                }
            end
        end
    end

    -- Clean up completed movements
    for movement_id, movement in pairs(global.ai_agent.active_movements) do
        if movement.status ~= "moving" then
            global.ai_agent.active_movements[movement_id] = nil
        end
    end
end)

return action
```

### Rust Implementation

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MoveToParams {
    pub position: Position,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub radius: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub timeout: Option<f32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MoveToResult {
    pub success: bool,
    pub final_position: Position,
    pub distance_traveled: f32,
    pub time_taken: f32,
    pub path_blocked: bool,
}

impl ModClient {
    pub async fn move_to(&self, params: MoveToParams) -> Result<MoveToResult> {
        // Start movement
        let response = self
            .action("move_to", serde_json::to_value(params)?)
            .await?;

        let movement_id: u64 = response.get("movement_id")
            .and_then(|v| v.as_u64())
            .ok_or_else(|| anyhow!("Missing movement_id"))?;

        // Poll for completion
        loop {
            tokio::time::sleep(Duration::from_millis(500)).await;

            let status = self.query(
                "get_movement_status",
                serde_json::json!({"movement_id": movement_id})
            ).await?;

            let status_str = status.get("status")
                .and_then(|v| v.as_str())
                .ok_or_else(|| anyhow!("Missing status"))?;

            if status_str == "completed" {
                let result: MoveToResult = serde_json::from_value(status)?;
                return Ok(result);
            } else if status_str == "timeout" {
                bail!("Movement timed out");
            }

            // Still moving, keep polling
        }
    }
}
```

---

## Testing

### Manual Test

```
# In Factorio:
/c remote.call("ai_agent", "execute", '{"endpoint":"action/move_to","params":{"position":{"x":10,"y":10},"radius":1}}')

# Expected: Player starts walking toward (10, 10)
# ✅ PASS: Player is moving

# Wait a few seconds, check status
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/get_movement_status","params":{"movement_id":1}}')
/c rcon.print(result)

# Expected: Shows "completed" when arrived
# ✅ PASS: Movement completes successfully
```

### Integration Test

```rust
#[tokio::test]
async fn test_move_to_short_distance() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Get current position
    let player = mod_client.get_player_info().await.unwrap();
    let start = player.position;

    // Move 5 tiles east
    let target = Position {
        x: start.x + 5.0,
        y: start.y,
    };

    let result = mod_client.move_to(MoveToParams {
        position: target,
        radius: Some(1.0),
        timeout: Some(10.0),
    }).await;

    assert!(result.is_ok());
    let move_result = result.unwrap();

    assert!(move_result.success);
    assert!(move_result.distance_traveled > 4.0);
    assert!(move_result.distance_traveled < 6.0);
}
```

---

## Definition of Done

- [ ] Lua handler starts movement
- [ ] Movement tracking works
- [ ] Periodic update adjusts direction
- [ ] Stops when target reached
- [ ] Timeout handling works
- [ ] Status query works
- [ ] Rust wrapper polls for completion
- [ ] Manual test passes
- [ ] Integration test passes
- [ ] Handles unreachable targets
- [ ] Performance is acceptable
- [ ] Code follows guidelines

---

## Notes

### Pathfinding
- Factorio handles basic obstacle avoidance
- Player walking_state sets direction
- Path recalculates automatically around obstacles
- Water and cliffs are impassable without landfill

### Player Speed
- Default: ~5.5 tiles per second
- Affected by: Exoskeleton, terrain, tiles

### Edge Cases
- Target in water (unreachable)
- Target blocked by building
- Very long distances (might timeout)
- Player takes damage during movement

---

## References
- `TOOL_SPECIFICATION.md` - move_to specification
- `.claude-lua.md` - State machine patterns
- `.claude-rust.md` - Async polling patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaPlayer.html#LuaPlayer.walking_state
