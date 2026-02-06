# Story 2-3: Implement mine_entity Action

## Overview
Implement the `mine_entity` action tool to mine resources or deconstruct buildings.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 4-6 hours
**Depends On**: 2-2 (move_to)
**Blocks**: 3-1 (Zone Management)

---

## Description

Implement the `mine_entity` action that allows the AI to mine resources (iron ore, copper ore, trees, rocks) or deconstruct buildings. This is the first resource-gathering action and is essential for bootstrapping production.

### Why This Matters
- AI must gather resources to craft items
- Essential for bootstrapping (no items = no buildings)
- First destructive action (removes entities from game)
- Tests inventory management (items go into player inventory)
- Required for all future production chains

---

## Tasks

### Lua (Mod)
- [ ] Implement mine_entity handler in `api/action.lua`
- [ ] Use player.mining_state to start mining
- [ ] Track mining progress in global state
- [ ] Handle mining completion (entity destroyed or amount mined)
- [ ] Handle interrupted mining (damage, movement)
- [ ] Return mined items to inventory
- [ ] Handle full inventory (stop mining)
- [ ] Support mining by entity_id or position

### Rust (Agent Server)
- [ ] Create MineEntityParams struct
- [ ] Create MineEntityResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Handle async mining (poll for completion)
- [ ] Add integration tests

---

## Acceptance Criteria

### Must Have
- ✅ Successfully mines resources (ore, trees, rocks)
- ✅ Deconstructing buildings returns items to inventory
- ✅ Stops when count reached or patch depleted
- ✅ Handles insufficient inventory space (stops mining)
- ✅ Returns items received list
- ✅ Returns time taken and amount mined
- ✅ Can mine by entity_id or position
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Automatically moves to entity if not in range
- ✅ Handles interrupted mining gracefully
- ✅ Returns mining_progress for partial completion
- ✅ Works for all minable entities

### Nice to Have
- ✅ Returns estimated time before starting
- ✅ Can cancel mid-mining
- ✅ Returns reason if mining fails

---

## Success Criteria

**Functional**:
- Successfully mines ore, trees, rocks
- Deconstructing buildings works
- Items added to correct inventory slots
- Stops when inventory full

**Quality**:
- Mining time matches game speed (affected by tools)
- Doesn't get stuck if interrupted
- Handles edge cases gracefully

**Performance**:
- Mining completes in expected time (1-5 seconds typical)
- No lag or freezing
- Clean state management

---

## Implementation Guide

### Lua Implementation

`api/action.lua`:
```lua
function action.mine_entity(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Find entity by ID or position
    local entity
    if params.entity_id then
        -- Find by ID (stored in global tracking)
        entity = util.find_entity_by_id(params.entity_id)
    elseif params.position then
        -- Find closest minable entity at position
        local entities = player.surface.find_entities_filtered{
            position = params.position,
            radius = 0.5
        }
        for _, e in ipairs(entities) do
            if e.valid and e.minable then
                entity = e
                break
            end
        end
    end

    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound"}
    end

    if not entity.minable then
        return {success = false, error = "EntityNotMinable"}
    end

    -- Check if in reach
    local distance = util.calculate_distance(player.position, entity.position)
    if distance > player.reach_distance then
        return {
            success = false,
            error = "OutOfReach",
            distance = distance,
            reach_distance = player.reach_distance
        }
    end

    -- Check inventory space
    local mining_results = entity.prototype.mineable_properties.products
    for _, product in ipairs(mining_results) do
        if not player.can_insert({name = product.name, count = product.amount}) then
            return {
                success = false,
                error = "InventoryFull",
                message = "Not enough space for " .. product.name
            }
        end
    end

    -- Start mining
    local mining_id = global.ai_agent.next_mining_id or 1
    global.ai_agent.next_mining_id = mining_id + 1

    global.ai_agent.active_mining = global.ai_agent.active_mining or {}
    global.ai_agent.active_mining[mining_id] = {
        player_index = player_index,
        entity = entity,
        entity_name = entity.name,
        entity_position = {x = entity.position.x, y = entity.position.y},
        started_at = game.tick,
        mining_time = entity.prototype.mineable_properties.mining_time,
        status = "mining",
        target_count = params.count or 9999
    }

    -- Set player mining state
    player.mining_state = {
        mining = true,
        position = entity.position
    }

    local estimated_time = entity.prototype.mineable_properties.mining_time
    if player.character then
        estimated_time = estimated_time / player.character_mining_speed_modifier
    end

    return {
        success = true,
        result = {
            status = "mining",
            mining_id = mining_id,
            entity_name = entity.name,
            estimated_time = estimated_time
        }
    }
end

-- Check mining status
function action.get_mining_status(params)
    local mining_id = params.mining_id

    if not global.ai_agent.active_mining then
        return {success = false, error = "No active mining"}
    end

    local mining = global.ai_agent.active_mining[mining_id]
    if not mining then
        return {success = false, error = "Mining not found"}
    end

    return {success = true, result = mining}
end

-- Periodic update for mining (runs every 10 ticks)
script.on_nth_tick(10, function(event)
    if not global.ai_agent.active_mining then return end

    for mining_id, mining in pairs(global.ai_agent.active_mining) do
        local player = game.players[mining.player_index]

        if player and player.valid then
            local entity = mining.entity

            -- Check if entity still exists
            if not entity or not entity.valid then
                -- Mining completed (entity destroyed)
                mining.status = "completed"
                mining.entity_destroyed = true
                mining.time_taken = (game.tick - mining.started_at) / 60.0
                player.mining_state = {mining = false}
                global.ai_agent.active_mining[mining_id] = nil

            -- Check mining progress
            elseif player.mining_state and player.mining_state.mining then
                -- Still mining, update progress
                local elapsed = (game.tick - mining.started_at) / 60.0
                mining.mining_progress = math.min(1.0, elapsed / mining.mining_time)

            else
                -- Mining interrupted
                mining.status = "interrupted"
                mining.interrupted = true
                player.mining_state = {mining = false}
                global.ai_agent.active_mining[mining_id] = nil
            end
        end
    end
end)

return action
```

### Rust Implementation

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MineEntityParams {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub entity_id: Option<u64>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub position: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub count: Option<u32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MineEntityResult {
    pub success: bool,
    pub entity_mined: String,
    pub amount_mined: u32,
    pub items_received: Vec<ItemStack>,
    pub entity_destroyed: bool,
    pub time_taken: f32,
    pub mining_progress: f32,
    pub interrupted: bool,
}

impl ModClient {
    pub async fn mine_entity(&self, params: MineEntityParams) -> Result<MineEntityResult> {
        // Validate parameters
        if params.entity_id.is_none() && params.position.is_none() {
            bail!("Must provide either entity_id or position");
        }

        // Start mining
        let response = self
            .action("mine_entity", serde_json::to_value(params)?)
            .await?;

        let mining_id: u64 = response.get("mining_id")
            .and_then(|v| v.as_u64())
            .ok_or_else(|| anyhow!("Missing mining_id"))?;

        // Poll for completion
        loop {
            tokio::time::sleep(Duration::from_millis(500)).await;

            let status = self.query(
                "get_mining_status",
                serde_json::json!({"mining_id": mining_id})
            ).await?;

            let status_str = status.get("status")
                .and_then(|v| v.as_str())
                .ok_or_else(|| anyhow!("Missing status"))?;

            if status_str == "completed" || status_str == "interrupted" {
                let result: MineEntityResult = serde_json::from_value(status)?;
                return Ok(result);
            }

            // Still mining, keep polling
        }
    }
}
```

---

## Testing

### Manual Test

```
# In Factorio:
# Find an iron ore patch nearby
/c local player = game.player
/c local ore = player.surface.find_entities_filtered{name="iron-ore", position=player.position, radius=10}[1]
/c game.print("Ore at: " .. ore.position.x .. ", " .. ore.position.y)

# Mine the ore
/c remote.call("ai_agent", "execute", '{"endpoint":"action/mine_entity","params":{"position":{"x":10,"y":5},"count":50}}')

# Expected: Player starts mining
# ✅ PASS: Player mining animation plays

# Wait for completion
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/get_mining_status","params":{"mining_id":1}}')
/c rcon.print(result)

# Expected: Shows completed, items in inventory
# ✅ PASS: Mining completes, iron ore added to inventory
```

### Integration Test

```rust
#[tokio::test]
async fn test_mine_iron_ore() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Find nearest iron ore
    let resource = mod_client.find_nearest_resource(FindResourceParams {
        resource_type: "iron-ore".to_string(),
        ..Default::default()
    }).await.unwrap();

    assert!(resource.found);

    // Move to ore patch
    mod_client.move_to(MoveToParams {
        position: resource.patch.center,
        radius: Some(5.0),
        ..Default::default()
    }).await.unwrap();

    // Mine some ore
    let result = mod_client.mine_entity(MineEntityParams {
        position: Some(resource.patch.center),
        count: Some(50),
        ..Default::default()
    }).await;

    assert!(result.is_ok());
    let mine_result = result.unwrap();

    assert!(mine_result.success);
    assert_eq!(mine_result.entity_mined, "iron-ore");
    assert!(mine_result.amount_mined > 0);
    assert!(mine_result.items_received.len() > 0);
}
```

---

## Definition of Done

- [ ] Lua handler starts mining
- [ ] Mining progress tracking works
- [ ] Mining completes successfully
- [ ] Items added to player inventory
- [ ] Inventory full handling works
- [ ] Out of reach detection works
- [ ] Mining by entity_id works
- [ ] Mining by position works
- [ ] Status query works
- [ ] Rust wrapper polls for completion
- [ ] Manual test passes
- [ ] Integration test passes
- [ ] Performance is acceptable
- [ ] Code follows guidelines

---

## Notes

### Mining Speed
- Default mining speed: 1.0
- Affected by: Character level, tools, research
- Use player.character_mining_speed_modifier

### Minable Entities
- Resources: iron-ore, copper-ore, coal, stone, crude-oil
- Natural: trees, rocks
- Buildings: all player-placed entities
- Each has different mining time

### Edge Cases
- Entity destroyed before mining completes
- Inventory becomes full mid-mining
- Player takes damage during mining
- Entity not minable (water, enemy buildings)

### Resource Depletion
- Resource tiles have an amount value
- Mining reduces amount (not count)
- Tile destroyed when amount reaches 0

---

## References
- `TOOL_SPECIFICATION.md` - mine_entity specification
- `.claude-lua.md` - Mining state patterns
- `.claude-rust.md` - Async polling patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaPlayer.html#LuaPlayer.mining_state
