# Story 2-4: Implement place_entity Action

## Overview
Implement the `place_entity` action tool to place buildings, belts, inserters, and other entities in the game world.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 6-8 hours
**Depends On**: 2-1 (scan_area), 2-2 (move_to)
**Blocks**: 2-9 (Graph Sync), 3-1 (Zone Management)

---

## Description

Implement the `place_entity` action that allows the AI to place any placeable entity (furnaces, assemblers, belts, inserters, chests, etc.) at specified positions. This is the core building action and enables all factory construction.

### Why This Matters
- AI must place buildings to create production chains
- Most complex action tool (many parameters and edge cases)
- Tests collision detection and validation
- First action that modifies factory structure
- Foundation for all automation

---

## Tasks

### Lua (Mod)
- [ ] Implement place_entity handler in `api/action.lua`
- [ ] Validate position and direction
- [ ] Check collisions with existing entities
- [ ] Remove trees/rocks if necessary
- [ ] Place entity using surface.create_entity
- [ ] Consume item from player inventory
- [ ] Set recipe for crafting machines if provided
- [ ] Handle placement failures gracefully
- [ ] Return entity_id for newly placed entity
- [ ] Support snap-to-grid entities

### Rust (Agent Server)
- [ ] Create PlaceEntityParams struct
- [ ] Create PlaceEntityResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Add integration tests
- [ ] Handle placement errors

---

## Acceptance Criteria

### Must Have
- ✅ Successfully places entity at position
- ✅ Consumes item from player inventory
- ✅ Fails if not enough items in inventory
- ✅ Fails if location blocked (unless override)
- ✅ Removes trees/rocks if necessary
- ✅ Direction correctly applied
- ✅ Returns entity_id for new entity
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Recipe automatically set for crafting machines
- ✅ Snap-to-grid for entities that require it
- ✅ Automatically moves player if not in reach
- ✅ Returns warnings for removed obstacles

### Nice to Have
- ✅ Supports filter settings for inserters/chests
- ✅ Can override collision checks if requested
- ✅ Returns estimated power consumption

---

## Success Criteria

**Functional**:
- Places all entity types correctly
- Collision detection works
- Trees/rocks removed automatically
- Recipe setting works
- Direction handling works

**Quality**:
- Placement is precise (correct positions)
- Snap-to-grid works for rails, etc.
- Error messages are clear
- Inventory management is correct

**Performance**:
- Placement completes in < 30ms
- No lag or stuttering
- Clean state management

---

## Implementation Guide

### Lua Implementation

`api/action.lua`:
```lua
function action.place_entity(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Validate parameters
    if not params.name or not params.position then
        return {success = false, error = "InvalidParameters", message = "Missing name or position"}
    end

    local entity_name = params.name
    local position = params.position
    local direction = util.parse_direction(params.direction or "north")
    local recipe = params.recipe
    local override_check = params.override_check or false

    -- Check if player has the item
    local item_count = player.get_item_count(entity_name)
    if item_count == 0 then
        return {
            success = false,
            error = "ItemNotInInventory",
            message = "Player does not have " .. entity_name,
            inventory_count = 0
        }
    end

    -- Check if in reach
    local distance = util.calculate_distance(player.position, position)
    if distance > player.build_distance then
        return {
            success = false,
            error = "OutOfReach",
            distance = distance,
            build_distance = player.build_distance
        }
    end

    -- Get entity prototype for collision checking
    local prototype = game.entity_prototypes[entity_name]
    if not prototype then
        return {success = false, error = "InvalidEntityName"}
    end

    -- Check if can place (collision detection)
    local surface = player.surface
    local can_place = surface.can_place_entity{
        name = entity_name,
        position = position,
        direction = direction,
        force = player.force
    }

    if not can_place and not override_check then
        -- Find what's blocking
        local collisions = surface.find_entities_filtered{
            area = util.expand_bounding_box(prototype.collision_box, position),
            collision_mask = prototype.collision_mask
        }

        return {
            success = false,
            error = "PositionBlocked",
            message = "Cannot place entity, position is blocked",
            collisions = util.serialize_entities(collisions)
        }
    end

    -- Remove trees/rocks if player can mine them
    local warnings = {}
    local obstacles = surface.find_entities_filtered{
        area = util.expand_bounding_box(prototype.collision_box, position),
        type = {"tree", "simple-entity"},  -- trees and rocks
        force = "neutral"
    }

    for _, obstacle in ipairs(obstacles) do
        if obstacle.valid and obstacle.minable then
            -- Mine the obstacle
            local products = obstacle.prototype.mineable_properties.products
            for _, product in ipairs(products) do
                player.insert(product)
            end
            obstacle.destroy()
            table.insert(warnings, "Removed " .. obstacle.name .. " at " ..
                         util.format_position(obstacle.position))
        end
    end

    -- Place the entity
    local entity = surface.create_entity{
        name = entity_name,
        position = position,
        direction = direction,
        force = player.force,
        player = player
    }

    if not entity then
        return {
            success = false,
            error = "PlacementFailed",
            message = "Failed to create entity (unknown reason)"
        }
    end

    -- Remove item from inventory
    player.remove_item{name = entity_name, count = 1}

    -- Set recipe if provided and entity is a crafting machine
    if recipe and entity.set_recipe then
        local recipe_prototype = player.force.recipes[recipe]
        if recipe_prototype and recipe_prototype.enabled then
            entity.set_recipe(recipe)
        else
            table.insert(warnings, "Recipe " .. recipe .. " not available or not unlocked")
        end
    end

    -- Store entity ID for tracking
    local entity_id = util.register_entity(entity)

    return {
        success = true,
        result = {
            entity_id = entity_id,
            name = entity.name,
            position = {x = entity.position.x, y = entity.position.y},
            direction = util.direction_to_string(entity.direction),
            item_consumed = true,
            collisions_removed = warnings,
            warnings = warnings
        }
    }
end

return action
```

### Rust Implementation

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlaceEntityParams {
    pub name: String,
    pub position: Position,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub direction: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub recipe: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub filters: Option<Vec<String>>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub override_check: Option<bool>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlaceEntityResult {
    pub success: bool,
    pub entity_id: u64,
    pub name: String,
    pub position: Position,
    pub direction: String,
    pub item_consumed: bool,
    pub collisions_removed: Vec<String>,
    pub warnings: Vec<String>,
}

impl ModClient {
    pub async fn place_entity(&self, params: PlaceEntityParams) -> Result<PlaceEntityResult> {
        let response = self
            .action("place_entity", serde_json::to_value(params)?)
            .await?;

        let result: PlaceEntityResult = serde_json::from_value(response)?;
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

# Place a furnace
/c remote.call("ai_agent", "execute", '{"endpoint":"action/place_entity","params":{"name":"stone-furnace","position":{"x":10,"y":10},"direction":"north"}}')

# Expected: Furnace appears at (10, 10)
# ✅ PASS: Furnace placed successfully

# Check inventory
/c game.print("Furnaces left: " .. game.player.get_item_count("stone-furnace"))

# Expected: Count reduced by 1
# ✅ PASS: Inventory updated correctly

# Try placing in blocked location
/c remote.call("ai_agent", "execute", '{"endpoint":"action/place_entity","params":{"name":"stone-furnace","position":{"x":10,"y":10}}}')

# Expected: Error - position blocked
# ✅ PASS: Placement fails with clear error
```

### Integration Test

```rust
#[tokio::test]
async fn test_place_furnace() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Get player position
    let player = mod_client.get_player_info().await.unwrap();

    // Calculate placement position (5 tiles east)
    let place_pos = Position {
        x: player.position.x + 5.0,
        y: player.position.y,
    };

    // Place a furnace
    let result = mod_client.place_entity(PlaceEntityParams {
        name: "stone-furnace".to_string(),
        position: place_pos,
        direction: Some("north".to_string()),
        recipe: None,
        filters: None,
        override_check: None,
    }).await;

    assert!(result.is_ok());
    let place_result = result.unwrap();

    assert!(place_result.success);
    assert_eq!(place_result.name, "stone-furnace");
    assert!(place_result.entity_id > 0);
    assert!(place_result.item_consumed);
}

#[tokio::test]
async fn test_place_assembler_with_recipe() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let player = mod_client.get_player_info().await.unwrap();

    let place_pos = Position {
        x: player.position.x + 10.0,
        y: player.position.y,
    };

    // Place assembler with recipe set
    let result = mod_client.place_entity(PlaceEntityParams {
        name: "assembling-machine-1".to_string(),
        position: place_pos,
        direction: Some("north".to_string()),
        recipe: Some("iron-gear-wheel".to_string()),
        filters: None,
        override_check: None,
    }).await;

    assert!(result.is_ok());
    let place_result = result.unwrap();

    assert!(place_result.success);

    // Verify recipe is set
    let entity_details = mod_client.get_entity_details(GetEntityDetailsParams {
        entity_id: Some(place_result.entity_id),
        position: None,
    }).await.unwrap();

    assert_eq!(entity_details.recipe.unwrap().name, "iron-gear-wheel");
}
```

---

## Definition of Done

- [ ] Lua handler validates parameters
- [ ] Collision detection works
- [ ] Tree/rock removal works
- [ ] Entity placement succeeds
- [ ] Inventory consumption works
- [ ] Recipe setting works
- [ ] Direction handling works
- [ ] Out of reach detection works
- [ ] Entity ID registration works
- [ ] Error handling is comprehensive
- [ ] Rust wrapper handles all cases
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance is acceptable
- [ ] Code follows guidelines

---

## Notes

### Entity Types
- **Buildings**: furnaces, assemblers, inserters, chests
- **Belts**: transport-belt, underground-belt, splitter
- **Infrastructure**: pipes, power poles, lights
- **Special**: rails (require snap-to-grid)

### Collision Masks
- Different entities have different collision masks
- Some entities can overlap (power poles + belts)
- Use surface.can_place_entity for accurate checking

### Snap-to-Grid
- Rails require snap-to-2-tile-grid
- Most entities can be placed anywhere
- Some entities have rotation restrictions

### Direction Values
- north = 0
- east = 2
- south = 4
- west = 6
- Use defines.direction enum

### Edge Cases
- Placing on water (requires landfill)
- Placing in unexplored areas (fails)
- Placing outside reach distance
- Not enough items in inventory
- Invalid entity name
- Recipe not unlocked

---

## References
- `TOOL_SPECIFICATION.md` - place_entity specification
- `.claude-lua.md` - Entity creation patterns
- `.claude-rust.md` - Error handling patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaSurface.html#LuaSurface.create_entity
