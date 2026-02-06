# Story 1-5: Implement get_player_info Tool

## Overview
Implement the first query tool `get_player_info` in both the Factorio mod (Lua) and Rust client wrapper.

**Phase**: 1 - Foundation
**Estimated Effort**: 3-4 hours
**Depends On**: 1-3 (Mod Skeleton), 1-4 (HTTP API)
**Blocks**: 1-7 (Agent Loop)

---

## Description

Implement the `get_player_info` tool that returns comprehensive information about the player character including position, inventory, health, and crafting queue. This is the first complete tool implementation and establishes the pattern for all future tools.

### Why This Matters
- First end-to-end tool implementation
- Establishes pattern for all future tools
- Tests the entire communication pipeline (Rust → HTTP → Lua → Game)
- Validates architecture choices

---

## Tasks

### Lua (Factorio Mod)
- [ ] Implement `get_player_info` handler in `api/query.lua`
- [ ] Serialize player position
- [ ] Serialize inventory (main, quickbar, armor)
- [ ] Serialize crafting queue
- [ ] Handle errors (player not found, invalid state)
- [ ] Add tests via debug command

### Rust (Agent Server)
- [ ] Create data structures for player info response
- [ ] Implement wrapper function in mod_client
- [ ] Add deserialization
- [ ] Add error handling
- [ ] Add integration test

---

## Acceptance Criteria

### Must Have
- ✅ Lua handler returns player position (x, y)
- ✅ Lua handler returns inventory contents
- ✅ Lua handler returns health and max_health
- ✅ Lua handler returns crafting queue
- ✅ Response matches TOOL_SPECIFICATION.md format exactly
- ✅ Rust can call tool and deserialize response
- ✅ Error handling works (player not found)
- ✅ Integration test passes

### Should Have
- ✅ Includes walking state
- ✅ Includes reach distances
- ✅ Includes armor and equipment
- ✅ Response validation in Rust

### Nice to Have
- ✅ Benchmark performance (< 20ms target)
- ✅ Cache static values (max_health, reach distance)

---

## Success Criteria

**Functional**:
- Tool returns accurate data
- All fields match specification
- Works in all game states (running, paused, etc.)

**Quality**:
- Follows `.claude-lua.md` patterns
- Proper error handling
- Input validation (even though no params)

**Performance**:
- < 20ms execution time (see TOOL_SPECIFICATION.md)
- No game lag when called repeatedly

---

## Implementation Guide

### Lua Implementation

`api/query.lua`:
```lua
local query = {}
local util = require("lib.util")

function query.get_player_info(params)
    -- Get player (default to player 1)
    local player_index = global.ai_agent.player_index or 1
    local player = game.players[player_index]

    -- Validate player exists
    if not player or not player.valid then
        return {
            success = false,
            error = "PlayerNotFound",
            message = "Player " .. player_index .. " not found or invalid"
        }
    end

    -- Build response
    local response = {
        position = {
            x = player.position.x,
            y = player.position.y
        },
        surface = player.surface.name,
        health = 0,
        max_health = 0,
        walking_state = "standing",
        build_distance = player.build_distance,
        reach_distance = player.reach_distance,
        inventory = {
            main = {},
            quickbar = {}
        },
        crafting_queue = {}
    }

    -- Get character stats (might not exist early game)
    if player.character and player.character.valid then
        response.health = player.character.health
        response.max_health = player.character.prototype.max_health

        -- Walking state
        if player.walking_state and player.walking_state.walking then
            response.walking_state = "walking"
        end
    end

    -- Serialize inventories
    local main_inv = player.get_main_inventory()
    if main_inv then
        response.inventory.main = util.serialize_inventory(main_inv)
    end

    local quickbar_inv = player.get_quickbar()
    if quickbar_inv then
        response.inventory.quickbar = util.serialize_inventory(quickbar_inv)
    end

    -- Serialize crafting queue
    if player.crafting_queue then
        for _, queue_item in pairs(player.crafting_queue) do
            table.insert(response.crafting_queue, {
                recipe = queue_item.recipe,
                count = queue_item.count,
                progress = queue_item.progress or 0
            })
        end
    end

    -- Armor
    local armor_inv = player.get_inventory(defines.inventory.character_armor)
    if armor_inv and not armor_inv.is_empty() then
        response.armor = armor_inv[1].name
    end

    -- Mining target
    if player.mining_state and player.mining_state.mining then
        local target = player.mining_state.target
        if target and target.valid then
            response.mining_target = target.unit_number
        end
    end

    return {success = true, result = response}
end

return query
```

### Rust Implementation

`src/mod_client/query.rs`:
```rust
use anyhow::Result;
use serde::{Deserialize, Serialize};
use crate::mod_client::ModClient;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Position {
    pub x: f32,
    pub y: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InventoryItem {
    pub name: String,
    pub count: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Inventory {
    pub main: Vec<InventoryItem>,
    pub quickbar: Vec<InventoryItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CraftingQueueItem {
    pub recipe: String,
    pub count: u32,
    pub progress: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlayerInfo {
    pub position: Position,
    pub surface: String,
    pub health: f32,
    pub max_health: f32,
    pub inventory: Inventory,
    pub walking_state: String,
    pub build_distance: f32,
    pub reach_distance: f32,
    pub crafting_queue: Vec<CraftingQueueItem>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub armor: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub mining_target: Option<u64>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub selected_entity: Option<u64>,
}

impl ModClient {
    pub async fn get_player_info(&self) -> Result<PlayerInfo> {
        let response = self
            .query("get_player_info", serde_json::json!({}))
            .await?;

        let player_info: PlayerInfo = serde_json::from_value(response)?;

        Ok(player_info)
    }
}
```

`src/mod_client/mod.rs`:
```rust
use anyhow::{Result, Context};
use serde_json::Value;

pub mod query;

pub struct ModClient {
    base_url: String,
    client: reqwest::Client,
}

impl ModClient {
    pub fn new(base_url: &str) -> Self {
        Self {
            base_url: base_url.to_string(),
            client: reqwest::Client::new(),
        }
    }

    pub async fn query(&self, tool_name: &str, params: Value) -> Result<Value> {
        let endpoint = format!("query/{}", tool_name);
        self.call_api(&endpoint, params).await
    }

    async fn call_api(&self, endpoint: &str, params: Value) -> Result<Value> {
        // For RCON approach, this would call remote.call via RCON protocol
        // For now, placeholder:

        let request = serde_json::json!({
            "endpoint": endpoint,
            "params": params
        });

        // TODO: Implement actual RCON call
        // For now, return mock data
        unimplemented!("RCON implementation needed")
    }

    pub async fn health_check(&self) -> Result<Value> {
        // Call health endpoint via RCON
        // remote.call("ai_agent", "health")
        unimplemented!("RCON implementation needed")
    }
}
```

---

## Testing

### Manual Test (Lua)

```
# In Factorio console:
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/get_player_info","params":{}}')
/c rcon.print(result)

# Expected: JSON with player position, inventory, etc.
# ✅ PASS: Returns complete player info

# Check specific fields
/c local result = game.json_to_table(remote.call("ai_agent", "execute", '{"endpoint":"query/get_player_info","params":{}}'))
/c rcon.print(result.result.position.x)

# Expected: Player's X coordinate
# ✅ PASS: Position is accurate
```

### Integration Test (Rust)

```rust
#[tokio::test]
async fn test_get_player_info() {
    dotenv::dotenv().ok();

    let mod_client = ModClient::new("http://localhost:8080");

    let player_info = mod_client.get_player_info().await;

    assert!(player_info.is_ok(), "Failed to get player info");

    let info = player_info.unwrap();
    assert!(info.position.x >= -1000.0 && info.position.x <= 1000.0);
    assert!(info.max_health > 0.0);
    assert!(!info.surface.is_empty());
}

#[tokio::test]
async fn test_player_info_inventory() {
    let mod_client = ModClient::new("http://localhost:8080");
    let info = mod_client.get_player_info().await.unwrap();

    // Verify inventory structure
    assert!(info.inventory.main.len() >= 0);
    for item in &info.inventory.main {
        assert!(!item.name.is_empty());
        assert!(item.count > 0);
    }
}
```

---

## Definition of Done

- [ ] Lua handler implemented in `api/query.lua`
- [ ] Returns all fields from TOOL_SPECIFICATION.md
- [ ] Rust data structures created
- [ ] Rust wrapper function implemented
- [ ] Can call from Rust and get response
- [ ] Manual tests pass (in-game console)
- [ ] Integration test passes
- [ ] Performance < 20ms (measure with logging)
- [ ] Error handling tested
- [ ] Code follows `.claude-lua.md` and `.claude-rust.md`
- [ ] Documentation updated if behavior differs from spec

---

## Notes

### Field Notes

**position**: Player position in world coordinates
**surface**: Name of surface (usually "nauvis")
**health**: Current health (0 if no character)
**inventory.main**: Main inventory slots (0-99)
**inventory.quickbar**: Quickbar slots (0-9)
**crafting_queue**: Items being hand-crafted
**armor**: Name of equipped armor (if any)

### Edge Cases
- Player might not have character (early game, died)
- Inventory might be empty
- Crafting queue might be empty
- Mining target might not exist

### Next Steps
After this story:
1. Story 1-6: Implement Rust RCON client
2. Story 2-1: Implement scan_area tool (more complex)
3. Story 2-2: Implement move_to action

---

## References
- `TOOL_SPECIFICATION.md` - Complete get_player_info specification
- `.claude-lua.md` - Serialization patterns
- `.claude-rust.md` - Data structure patterns
- Factorio Lua API: https://lua-api.factorio.com/latest/LuaPlayer.html
