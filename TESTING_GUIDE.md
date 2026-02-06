# Testing Guide

## Quick Start

### 1. Start Factorio with RCON
```bash
# Windows
factorio.exe --start-server-load-scenario freeplay --rcon-port 27015 --rcon-password your_password

# Linux/Mac
./factorio --start-server-load-scenario freeplay --rcon-port 27015 --rcon-password your_password
```

### 2. Enable AI Agent (in-game)
```
/ai-enable
```

### 3. Test Commands

#### Test Player Info
```
/ai-test-player-info
```

#### Test Movement (Story 2-2)
```
/ai-test-move
```
This will move the player 10 tiles north.

### 4. Direct API Testing

#### Get Player Info
```lua
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/get_player_info","params":{}}')
/c rcon.print(result)
```

#### Move To Position
```lua
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"action/move_to","params":{"position":{"x":0,"y":0},"radius":1,"timeout":30}}')
/c rcon.print(result)
```

#### Check Movement Status
```lua
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"action/get_movement_status","params":{"movement_id":1}}')
/c rcon.print(result)
```

#### Scan Area (Story 2-1)
```lua
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/scan_area","params":{"radius":50}}')
/c rcon.print(result)
```

### 5. Rust Integration Tests

#### Setup Environment
```bash
# Set environment variables
export FACTORIO_RCON_HOST=localhost
export FACTORIO_RCON_PORT=27015
export FACTORIO_RCON_PASSWORD=your_password

# Or create .env file
echo "FACTORIO_RCON_HOST=localhost" > .env
echo "FACTORIO_RCON_PORT=27015" >> .env
echo "FACTORIO_RCON_PASSWORD=your_password" >> .env
```

#### Run Tests
```bash
# Run all tests
cargo test

# Run specific test
cargo test test_move_to

# Run with output
cargo test -- --nocapture
```

## Testing Scenarios

### Scenario 1: Short Distance Movement
**Goal**: Move 10 tiles in cardinal direction

```lua
/c local player = game.players[1]
/c local target = {x = player.position.x + 10, y = player.position.y}
/c local result = remote.call("ai_agent", "execute", game.table_to_json({endpoint="action/move_to", params={position=target, radius=1, timeout=10}}))
/c rcon.print(result)
```

**Expected**:
- Movement completes in ~2 seconds
- Distance traveled ~10 tiles
- Final position within 1 tile of target

### Scenario 2: Long Distance Movement
**Goal**: Move 100 tiles

```lua
/c local player = game.players[1]
/c local target = {x = player.position.x, y = player.position.y + 100}
/c local result = remote.call("ai_agent", "execute", game.table_to_json({endpoint="action/move_to", params={position=target, radius=2, timeout=30}}))
/c rcon.print(result)
```

**Expected**:
- Movement completes in ~18 seconds
- Distance traveled ~100 tiles
- No timeout

### Scenario 3: Obstacle Avoidance
**Goal**: Move through forest/around obstacles

```lua
-- Place some trees/rocks in the path first
/c local player = game.players[1]
/c local target = {x = player.position.x + 20, y = player.position.y}
-- Place obstacles manually or:
/c for i = 1, 10 do
    game.surfaces[1].create_entity{name="tree-01", position={player.position.x + i*2, player.position.y}}
end
/c local result = remote.call("ai_agent", "execute", game.table_to_json({endpoint="action/move_to", params={position=target, radius=1, timeout=20}}))
/c rcon.print(result)
```

**Expected**:
- Player navigates around obstacles
- Movement completes successfully
- Distance may be > 20 tiles due to pathfinding

### Scenario 4: Unreachable Target (Water)
**Goal**: Try to move to position in water

```lua
/c local player = game.players[1]
-- Find water position (or manually specify one you see)
/c local water_pos = {x = player.position.x + 50, y = player.position.y + 50}
/c local result = remote.call("ai_agent", "execute", game.table_to_json({endpoint="action/move_to", params={position=water_pos, radius=1, timeout=10}}))
/c rcon.print(result)
```

**Expected**:
- Returns error "PathBlocked"
- Does not start movement

### Scenario 5: Timeout
**Goal**: Movement times out before reaching target

```lua
/c local player = game.players[1]
/c local target = {x = player.position.x + 100, y = player.position.y}
/c local result = remote.call("ai_agent", "execute", game.table_to_json({endpoint="action/move_to", params={position=target, radius=1, timeout=5}}))
/c rcon.print(result)
```

**Expected**:
- Movement starts but times out after 5 seconds
- Status returns "timeout"
- Final position shows partial progress

### Scenario 6: Already at Target
**Goal**: Move to current position

```lua
/c local player = game.players[1]
/c local result = remote.call("ai_agent", "execute", game.table_to_json({endpoint="action/move_to", params={position=player.position, radius=1, timeout=10}}))
/c rcon.print(result)
```

**Expected**:
- Immediate success
- Distance traveled = 0
- Time taken = 0

## Debugging

### Check AI Agent Status
```
/ai-status
```

### View Active Movements
```lua
/c rcon.print(game.table_to_json(global.ai_agent.active_movements))
```

### Clear Active Movements (if stuck)
```lua
/c global.ai_agent.active_movements = {}
```

### View Player Walking State
```lua
/c local player = game.players[1]
/c rcon.print(game.table_to_json(player.walking_state))
```

### Stop Player Movement
```lua
/c game.players[1].walking_state = {walking = false}
```

## Performance Benchmarks

### Expected Performance
- Pathfinding calculation: < 100ms (handled by Factorio)
- Movement speed: ~5.5 tiles/second (default player speed)
- Direction update frequency: Every 10 ticks (~6 times per second)
- Status poll interval: 500ms (Rust side)

### Performance Test
```lua
/c local player = game.players[1]
/c local start_tick = game.tick
/c local target = {x = player.position.x + 50, y = player.position.y}
/c local result = remote.call("ai_agent", "execute", game.table_to_json({endpoint="action/move_to", params={position=target, radius=1, timeout=30}}))
-- Wait for completion...
/c rcon.print("Ticks elapsed: " .. (game.tick - start_tick))
```

## Common Issues

### Issue: Player not moving
**Symptoms**: move_to returns success but player doesn't move

**Solutions**:
1. Check AI agent is enabled: `/ai-enable`
2. Check player is valid: `/c rcon.print(game.players[1].valid)`
3. Check player has character: `/c rcon.print(game.players[1].character ~= nil)`
4. Check no other movement active: `/c rcon.print(game.table_to_json(global.ai_agent.active_movements))`

### Issue: Movement gets stuck
**Symptoms**: Player stops before reaching target, status stays "moving"

**Solutions**:
1. Check for obstacles: `/c game.players[1].print("Position: " .. serpent.line(game.players[1].position))`
2. Wait for timeout
3. Manually clear: `/c global.ai_agent.active_movements = {}`

### Issue: Direction calculation wrong
**Symptoms**: Player moves in wrong direction

**Solutions**:
1. Check direction calculation: `/c local util = require("lib.util"); local dir = util.calculate_direction({x=0,y=0}, {x=10,y=0}); rcon.print(dir)`
2. Verify Factorio direction enum: 0=N, 2=E, 4=S, 6=W

### Issue: Timeout too short
**Symptoms**: Long distance movements always timeout

**Solutions**:
1. Increase timeout parameter
2. Calculate required timeout: distance / 5.5 (seconds)
3. Add buffer for obstacles: distance / 5.5 * 1.5

## Integration with Rust

### Example: Complete Movement Flow
```rust
use factorio_agent::ModClient;

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    // Connect to Factorio
    let client = ModClient::connect("localhost", 27015, "password").await?;

    // Get current position
    let player = client.get_player_info().await?;
    println!("Player at: ({}, {})", player.position.x, player.position.y);

    // Scan for resources
    let scan = client.scan_area(ScanAreaParams {
        center: None,  // Use player position
        radius: Some(50.0),
        filters: Some(ScanFilters {
            type_filter: Some(vec!["resource".to_string()]),
            ..Default::default()
        }),
    }).await?;

    // Find nearest iron ore
    let iron = scan.entities.iter()
        .find(|e| e.name == "iron-ore")
        .expect("No iron ore found");

    println!("Found iron ore at: ({}, {})", iron.position.x, iron.position.y);

    // Move to iron ore
    let result = client.move_to(MoveToParams {
        position: iron.position.clone(),
        radius: Some(2.0),
        timeout: Some(30.0),
    }).await?;

    println!("Movement complete!");
    println!("  Status: {}", result.status);
    println!("  Distance: {:.2} tiles", result.distance_traveled);
    println!("  Time: {:.2} seconds", result.time_taken);
    println!("  Final position: ({:.2}, {:.2})",
        result.final_position.x, result.final_position.y);

    Ok(())
}
```

## Next Steps

After verifying move_to works:

1. ✅ Test basic movement (short distance)
2. ✅ Test long distance movement
3. ✅ Test obstacle avoidance
4. ✅ Test error cases (water, timeout)
5. 🔜 Implement mine_entity (Story 2-3)
6. 🔜 Implement place_entity (Story 2-4)
7. 🔜 Build complete production chain

## Resources

- [Factorio Lua API - Walking State](https://lua-api.factorio.com/latest/LuaPlayer.html#LuaPlayer.walking_state)
- [TOOL_SPECIFICATION.md](./TOOL_SPECIFICATION.md) - move_to specification
- [IMPLEMENTATION_NOTES.md](./IMPLEMENTATION_NOTES.md) - Implementation details
