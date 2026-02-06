# Story 2-8: Implement check_can_place Validation Tool

## Overview
Implement the `check_can_place` validation tool to verify if an entity can be placed at a specific location before attempting placement.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 3-4 hours
**Depends On**: 2-1 (scan_area)
**Blocks**: 2-4 (place_entity - optional validation)

---

## Description

Implement the `check_can_place` validation tool that allows the AI to validate entity placement before actually placing it. This prevents wasted actions and helps the AI make informed decisions about where to build.

### Why This Matters
- Prevents failed placement attempts
- Saves time and player actions
- Enables intelligent building placement
- Provides feedback on why placement would fail
- Foundation for automated layout planning

---

## Tasks

### Lua (Mod)
- [ ] Implement check_can_place handler in `api/validation.lua`
- [ ] Use surface.can_place_entity for collision detection
- [ ] Check if player has item in inventory
- [ ] Check if position is within player reach
- [ ] Detect specific collisions (buildings, water, etc.)
- [ ] Check for obstacles that can be removed (trees, rocks)
- [ ] Return detailed validation results

### Rust (Agent Server)
- [ ] Create CheckCanPlaceParams struct
- [ ] Create CheckCanPlaceResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Add integration tests

---

## Acceptance Criteria

### Must Have
- ✅ Accurately detects collisions with other entities
- ✅ Checks if position is valid for entity type
- ✅ Verifies player has item if check_inventory true
- ✅ Checks if position is within player reach
- ✅ Lists entities that would be removed (trees, rocks)
- ✅ Returns reasons if can_place is false
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Handles all entity types correctly
- ✅ Distinguishes removable vs non-removable obstacles
- ✅ Provides actionable warnings

### Nice to Have
- ✅ Suggests alternative nearby positions
- ✅ Estimates placement success probability
- ✅ Checks power network connectivity

---

## Success Criteria

**Functional**:
- Validation is accurate (matches actual placement)
- All collision types detected
- Reach distance calculated correctly
- Inventory checks work

**Quality**:
- Results match actual placement behavior
- Clear, actionable error messages
- All edge cases handled

**Performance**:
- Validation completes in < 20ms
- No lag or stuttering
- Clean state management

---

## Implementation Guide

### Lua Implementation

`api/validation.lua`:
```lua
local validation = {}
local util = require("lib.util")

function validation.check_can_place(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Validate parameters
    if not params.entity_name or not params.position then
        return {
            success = false,
            error = "InvalidParameters",
            message = "Missing entity_name or position"
        }
    end

    local entity_name = params.entity_name
    local position = params.position
    local direction = util.parse_direction(params.direction or "north")
    local check_inventory = params.check_inventory ~= false  -- Default true

    -- Get entity prototype
    local prototype = game.entity_prototypes[entity_name]
    if not prototype then
        return {
            success = true,
            result = {
                can_place = false,
                position = position,
                error = "InvalidEntityName",
                message = "Entity " .. entity_name .. " does not exist"
            }
        }
    end

    local surface = player.surface
    local warnings = {}
    local collisions = {}

    -- Check inventory
    local in_inventory = false
    local inventory_count = 0
    if check_inventory then
        inventory_count = player.get_item_count(entity_name)
        in_inventory = inventory_count > 0

        if not in_inventory then
            return {
                success = true,
                result = {
                    can_place = false,
                    position = position,
                    direction = util.direction_to_string(direction),
                    error = "ItemNotInInventory",
                    in_inventory = false,
                    inventory_count = 0
                }
            }
        end
    end

    -- Check reach distance
    local distance = util.calculate_distance(player.position, position)
    local in_reach = distance <= player.build_distance

    if not in_reach then
        return {
            success = true,
            result = {
                can_place = false,
                position = position,
                direction = util.direction_to_string(direction),
                error = "OutOfReach",
                in_reach = false,
                distance = distance,
                build_distance = player.build_distance,
                in_inventory = in_inventory,
                inventory_count = inventory_count
            }
        }
    end

    -- Check if can place (collision detection)
    local can_place = surface.can_place_entity{
        name = entity_name,
        position = position,
        direction = direction,
        force = player.force
    }

    -- Find collisions if can't place
    if not can_place then
        local bbox = util.expand_bounding_box(prototype.collision_box, position)
        local collision_entities = surface.find_entities_filtered{
            area = bbox
        }

        for _, entity in ipairs(collision_entities) do
            if entity.valid and entity ~= player.character then
                -- Check if entity blocks placement
                if util.entities_collide(prototype, position, entity) then
                    table.insert(collisions, {
                        name = entity.name,
                        type = entity.type,
                        position = {x = entity.position.x, y = entity.position.y},
                        minable = entity.minable or false
                    })
                end
            end
        end
    end

    -- Check for removable obstacles (trees, rocks)
    local removable_obstacles = {}
    if not can_place then
        local obstacles = surface.find_entities_filtered{
            area = util.expand_bounding_box(prototype.collision_box, position),
            type = {"tree", "simple-entity"},
            force = "neutral"
        }

        for _, obstacle in ipairs(obstacles) do
            if obstacle.valid and obstacle.minable then
                table.insert(removable_obstacles, {
                    name = obstacle.name,
                    position = {x = obstacle.position.x, y = obstacle.position.y}
                })
                table.insert(warnings, "Will remove " .. obstacle.name ..
                           " at " .. util.format_position(obstacle.position))
            end
        end
    end

    -- If only obstacles are removable, placement can succeed
    local can_place_after_clearing = false
    if not can_place and #removable_obstacles > 0 then
        -- Check if placement would succeed after removing obstacles
        local non_removable_collisions = 0
        for _, coll in ipairs(collisions) do
            if not coll.minable then
                non_removable_collisions = non_removable_collisions + 1
            end
        end
        can_place_after_clearing = non_removable_collisions == 0
    end

    -- Build result
    local result = {
        can_place = can_place or can_place_after_clearing,
        position = position,
        direction = util.direction_to_string(direction),
        collisions = collisions,
        removable_obstacles = removable_obstacles,
        in_inventory = in_inventory,
        inventory_count = inventory_count,
        in_reach = in_reach,
        warnings = warnings
    }

    -- Add error details if can't place
    if not result.can_place then
        if #collisions > 0 then
            result.error = "PositionBlocked"
            result.message = "Position is blocked by " .. collisions[1].name
        else
            result.error = "CannotPlace"
            result.message = "Cannot place entity at this location"
        end
    end

    return {
        success = true,
        result = result
    }
end

return validation
```

### Rust Implementation

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CheckCanPlaceParams {
    pub entity_name: String,
    pub position: Position,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub direction: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub check_inventory: Option<bool>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CheckCanPlaceResult {
    pub can_place: bool,
    pub position: Position,
    pub direction: String,
    pub collisions: Vec<Collision>,
    pub in_inventory: bool,
    pub inventory_count: u32,
    pub in_reach: bool,
    pub warnings: Vec<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub message: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Collision {
    pub name: String,
    #[serde(rename = "type")]
    pub entity_type: String,
    pub position: Position,
    pub minable: bool,
}

impl ModClient {
    pub async fn check_can_place(&self, params: CheckCanPlaceParams) -> Result<CheckCanPlaceResult> {
        let response = self
            .query("check_can_place", serde_json::to_value(params)?)
            .await?;

        let result: CheckCanPlaceResult = serde_json::from_value(response)?;
        Ok(result)
    }
}
```

---

## Testing

### Manual Test

```
# In Factorio:
# Give player some furnaces
/c game.player.insert{name="stone-furnace", count=10}

# Check if can place at empty location
/c remote.call("ai_agent", "execute", '{"endpoint":"query/check_can_place","params":{"entity_name":"stone-furnace","position":{"x":10,"y":10}}}')

# Expected: can_place = true
# ✅ PASS: Validation passes

# Place a furnace there
/c game.player.surface.create_entity{name="stone-furnace", position={10,10}, force="player"}

# Check same location again
/c remote.call("ai_agent", "execute", '{"endpoint":"query/check_can_place","params":{"entity_name":"stone-furnace","position":{"x":10,"y":10}}}')

# Expected: can_place = false, collision detected
# ✅ PASS: Collision detected correctly

# Check location with tree
/c local tree = game.player.surface.create_entity{name="tree-01", position={15,10}}
/c remote.call("ai_agent", "execute", '{"endpoint":"query/check_can_place","params":{"entity_name":"stone-furnace","position":{"x":15,"y":10}}}')

# Expected: can_place = false, but warning about removable tree
# ✅ PASS: Tree detected as removable obstacle

# Check out of reach
/c remote.call("ai_agent", "execute", '{"endpoint":"query/check_can_place","params":{"entity_name":"stone-furnace","position":{"x":100,"y":100}}}')

# Expected: can_place = false, out of reach
# ✅ PASS: Out of reach detected
```

### Integration Test

```rust
#[tokio::test]
async fn test_check_can_place_empty_location() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let player = mod_client.get_player_info().await.unwrap();

    let check_pos = Position {
        x: player.position.x + 5.0,
        y: player.position.y,
    };

    let result = mod_client.check_can_place(CheckCanPlaceParams {
        entity_name: "stone-furnace".to_string(),
        position: check_pos,
        direction: Some("north".to_string()),
        check_inventory: Some(true),
    }).await;

    assert!(result.is_ok());
    let check_result = result.unwrap();

    // Should be able to place (assuming empty location and item in inventory)
    assert!(check_result.can_place);
    assert!(check_result.in_reach);
}

#[tokio::test]
async fn test_check_can_place_blocked() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let player = mod_client.get_player_info().await.unwrap();

    let place_pos = Position {
        x: player.position.x + 5.0,
        y: player.position.y,
    };

    // Place a furnace
    mod_client.place_entity(PlaceEntityParams {
        name: "stone-furnace".to_string(),
        position: place_pos,
        direction: None,
        recipe: None,
        filters: None,
        override_check: None,
    }).await.unwrap();

    // Try to check same location
    let result = mod_client.check_can_place(CheckCanPlaceParams {
        entity_name: "stone-furnace".to_string(),
        position: place_pos,
        direction: Some("north".to_string()),
        check_inventory: Some(true),
    }).await;

    assert!(result.is_ok());
    let check_result = result.unwrap();

    // Should NOT be able to place (blocked)
    assert!(!check_result.can_place);
    assert!(check_result.collisions.len() > 0);
}
```

---

## Definition of Done

- [ ] Lua handler validates parameters
- [ ] Collision detection works correctly
- [ ] Inventory check works
- [ ] Reach distance check works
- [ ] Removable obstacles detected
- [ ] Non-removable collisions detected
- [ ] Error messages are clear
- [ ] Warnings are actionable
- [ ] Rust wrapper works correctly
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance is acceptable (< 20ms)
- [ ] Code follows guidelines

---

## Notes

### Collision Detection
- Use surface.can_place_entity() for basic check
- Use find_entities_filtered() to find specific collisions
- Check collision_box overlap for accuracy

### Removable Obstacles
- Trees: type = "tree", minable = true
- Rocks: type = "simple-entity", minable = true
- Can be automatically removed during placement
- Player needs mining capability

### Non-Removable Obstacles
- Buildings: type = "assembling-machine", "furnace", etc.
- Water: Cannot be placed on water (needs landfill)
- Cliffs: Cannot be placed on cliffs
- These block placement permanently

### Reach Distance
- Default build_distance = 10 tiles
- Can be increased with research/equipment
- Use player.build_distance for accurate check

### Edge Cases
- Invalid entity name
- Position on water
- Position outside map bounds
- Multiple overlapping collisions
- Removable + non-removable collisions mixed

### Future Enhancements
- Suggest alternative nearby positions
- Check power network connectivity
- Validate belt/inserter connections
- Check resource availability at location

---

## References
- `TOOL_SPECIFICATION.md` - check_can_place specification
- `.claude-lua.md` - Validation patterns
- `.claude-rust.md` - Result handling patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaSurface.html#LuaSurface.can_place_entity
