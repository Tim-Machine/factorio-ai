# Story 3-6: Implement insert_item and take_item Actions

## Overview
Implement actions to insert items into and remove items from entity inventories.

**Phase**: 3 - First Production Chain
**Estimated Effort**: 4-6 hours
**Depends On**: 2-2 (move_to), 2-4 (place_entity)
**Blocks**: 3-5 (Multi-Step Action Sequences), 3-8 (Test Scenario)

---

## Description

Implement `insert_item` and `take_item` actions that allow the AI to transfer items between the player inventory and entity inventories (chests, machines, cars, etc.). These are essential for manually starting production chains by fueling machines, loading initial ingredients, and collecting outputs.

### Why This Matters
- AI needs to fuel machines (coal for burners)
- AI needs to manually start production (insert initial ore)
- AI needs to collect outputs (take plates from furnaces)
- Essential for manual production chains (Phase 3)
- Foundation for inventory management
- Required for all non-automated production

---

## Tasks

### Lua (Mod)
- [ ] Implement insert_item handler in `api/action.lua`
- [ ] Handle different inventory types (input, fuel, output, main)
- [ ] Check inventory space before inserting
- [ ] Consume items from player inventory
- [ ] Return actual items inserted (may be partial)
- [ ] Implement take_item handler
- [ ] Remove items from entity inventory
- [ ] Add items to player inventory
- [ ] Handle player inventory full

### Rust (Agent Server)
- [ ] Create InsertItemParams struct
- [ ] Create InsertItemResult struct
- [ ] Create TakeItemParams struct
- [ ] Create TakeItemResult struct
- [ ] Implement wrapper functions
- [ ] Add to tool registry
- [ ] Add integration tests

---

## Acceptance Criteria

### Must Have
- ✅ insert_item transfers items from player to entity
- ✅ take_item transfers items from entity to player
- ✅ Handles partial transfers (inventory limits)
- ✅ Works with all inventory types (input, fuel, output, main)
- ✅ Validates entity exists and is accessible
- ✅ Checks player has items before inserting
- ✅ Returns items actually transferred
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Automatically moves to entity if out of range
- ✅ Handles full inventories gracefully
- ✅ Works for all entity types (chests, machines, vehicles)
- ✅ Returns remaining items not transferred

### Nice to Have
- ✅ Batch operations (multiple items at once)
- ✅ Smart inventory selection (auto-choose input vs fuel)
- ✅ Transfer all matching items
- ✅ Swap items between inventories

---

## Success Criteria

**Functional**:
- Items transferred correctly
- Inventory limits respected
- Player inventory updated
- Entity inventory updated

**Quality**:
- Handles edge cases (full inventories)
- Clear error messages
- Idempotent where possible
- Consistent with game behavior

**Performance**:
- Insert/take completes < 20ms
- No lag or stuttering
- Efficient inventory updates
- Handles large stacks (200 items)

---

## Implementation Guide

### Lua Implementation

`api/action.lua`:
```lua
function action.insert_item(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Find entity by ID
    local entity = util.find_entity_by_id(params.entity_id)
    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound"}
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

    -- Determine inventory type
    local inventory_type = params.inventory_type or "input"
    local inventory_define = util.get_inventory_define(inventory_type)

    local entity_inventory = entity.get_inventory(inventory_define)
    if not entity_inventory then
        return {
            success = false,
            error = "EntityHasNoInventory",
            message = "Entity " .. entity.name .. " has no " .. inventory_type .. " inventory"
        }
    end

    local items_inserted = {}
    local items_remaining = {}
    local inventory_full = false

    -- Insert each item
    for _, item_stack in ipairs(params.items) do
        local item_name = item_stack.name
        local item_count = item_stack.count

        -- Check if player has items
        local player_count = player.get_item_count(item_name)
        if player_count < item_count then
            table.insert(items_remaining, {name = item_name, count = item_count})
            return {
                success = false,
                error = "InsufficientItems",
                message = "Player has only " .. player_count .. " " .. item_name .. ", needs " .. item_count,
                items_inserted = items_inserted,
                items_remaining = items_remaining
            }
        end

        -- Try to insert into entity
        local inserted = entity_inventory.insert({name = item_name, count = item_count})

        if inserted > 0 then
            -- Remove from player inventory
            local removed = player.remove_item({name = item_name, count = inserted})

            if removed == inserted then
                table.insert(items_inserted, {name = item_name, count = inserted})

                -- Check if partially inserted
                if inserted < item_count then
                    table.insert(items_remaining, {name = item_name, count = item_count - inserted})
                    inventory_full = true
                end
            else
                -- Shouldn't happen, but handle inconsistency
                return {success = false, error = "InventoryInconsistency"}
            end
        else
            -- Nothing inserted (inventory full or item not accepted)
            table.insert(items_remaining, {name = item_name, count = item_count})
            inventory_full = true
        end
    end

    return {
        success = true,
        entity_id = params.entity_id,
        items_inserted = items_inserted,
        items_remaining = items_remaining,
        inventory_full = inventory_full
    }
end

function action.take_item(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Find entity by ID
    local entity = util.find_entity_by_id(params.entity_id)
    if not entity or not entity.valid then
        return {success = false, error = "EntityNotFound"}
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

    -- Determine inventory type
    local inventory_type = params.inventory_type or "output"
    local inventory_define = util.get_inventory_define(inventory_type)

    local entity_inventory = entity.get_inventory(inventory_define)
    if not entity_inventory then
        return {
            success = false,
            error = "EntityHasNoInventory",
            message = "Entity " .. entity.name .. " has no " .. inventory_type .. " inventory"
        }
    end

    local items_taken = {}
    local items_remaining_in_entity = {}
    local player_inventory_full = false

    -- Take each item
    for _, item_stack in ipairs(params.items) do
        local item_name = item_stack.name
        local item_count = item_stack.count

        -- Check if entity has items
        local entity_count = entity_inventory.get_item_count(item_name)
        local take_count = math.min(item_count, entity_count)

        if take_count > 0 then
            -- Check if player can accept items
            local can_insert = player.can_insert({name = item_name, count = take_count})

            if can_insert then
                -- Remove from entity
                local removed = entity_inventory.remove({name = item_name, count = take_count})

                if removed > 0 then
                    -- Insert into player
                    local inserted = player.insert({name = item_name, count = removed})

                    if inserted == removed then
                        table.insert(items_taken, {name = item_name, count = inserted})
                    else
                        -- Player inventory became full mid-transfer
                        table.insert(items_taken, {name = item_name, count = inserted})
                        -- Return excess to entity
                        entity_inventory.insert({name = item_name, count = removed - inserted})
                        player_inventory_full = true
                    end
                end

                -- Check if more items remain in entity
                local remaining = entity_inventory.get_item_count(item_name)
                if remaining > 0 then
                    table.insert(items_remaining_in_entity, {name = item_name, count = remaining})
                end
            else
                -- Player inventory full
                player_inventory_full = true
                table.insert(items_remaining_in_entity, {name = item_name, count = entity_count})
            end
        else
            -- Entity doesn't have this item
            -- Not an error, just skip
        end
    end

    return {
        success = true,
        entity_id = params.entity_id,
        items_taken = items_taken,
        items_remaining_in_entity = items_remaining_in_entity,
        player_inventory_full = player_inventory_full
    }
end

-- Utility: Get inventory define from type string
function util.get_inventory_define(inventory_type)
    local defines = {
        ["input"] = defines.inventory.assembling_machine_input,
        ["output"] = defines.inventory.assembling_machine_output,
        ["fuel"] = defines.inventory.fuel,
        ["main"] = defines.inventory.chest,
        ["cargo"] = defines.inventory.cargo_wagon,
        ["burnt_result"] = defines.inventory.burnt_result,
    }

    return defines[inventory_type] or defines.inventory.chest
end

return action
```

### Rust Implementation

`agent_server/src/actions/inventory.rs`:
```rust
use anyhow::Result;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InsertItemParams {
    pub entity_id: u64,
    pub items: Vec<ItemStack>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub inventory_type: Option<String>,  // "input", "fuel", "main"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InsertItemResult {
    pub success: bool,
    pub entity_id: u64,
    pub items_inserted: Vec<ItemStack>,
    pub items_remaining: Vec<ItemStack>,
    pub inventory_full: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TakeItemParams {
    pub entity_id: u64,
    pub items: Vec<ItemStack>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub inventory_type: Option<String>,  // "output", "main"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TakeItemResult {
    pub success: bool,
    pub entity_id: u64,
    pub items_taken: Vec<ItemStack>,
    pub items_remaining_in_entity: Vec<ItemStack>,
    pub player_inventory_full: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ItemStack {
    pub name: String,
    pub count: u32,
}

impl ModClient {
    /// Insert items into an entity's inventory
    pub async fn insert_item(&self, params: InsertItemParams) -> Result<InsertItemResult> {
        let response = self
            .action("insert_item", serde_json::to_value(params)?)
            .await?;

        let result: InsertItemResult = serde_json::from_value(response)?;
        Ok(result)
    }

    /// Take items from an entity's inventory
    pub async fn take_item(&self, params: TakeItemParams) -> Result<TakeItemResult> {
        let response = self
            .action("take_item", serde_json::to_value(params)?)
            .await?;

        let result: TakeItemResult = serde_json::from_value(response)?;
        Ok(result)
    }
}
```

---

## Testing

### Manual Test

```lua
-- In Factorio console
-- Place a chest
/c local player = game.player
/c local chest = player.surface.create_entity{name="wooden-chest", position=player.position, force=player.force}
/c game.print("Chest ID: " .. chest.unit_number)

-- Insert items
/c remote.call("ai_agent", "execute", '{"endpoint":"action/insert_item","params":{"entity_id":123,"items":[{"name":"iron-plate","count":50}],"inventory_type":"main"}}')

-- Expected: 50 iron plates transferred to chest
-- ✅ PASS: Items appear in chest, removed from player

-- Take items back
/c remote.call("ai_agent", "execute", '{"endpoint":"action/take_item","params":{"entity_id":123,"items":[{"name":"iron-plate","count":50}],"inventory_type":"main"}}')

-- Expected: 50 iron plates back in player inventory
-- ✅ PASS: Items returned to player
```

### Integration Test

`agent_server/tests/inventory_test.rs`:
```rust
#[tokio::test]
async fn test_insert_item() {
    let mod_client = create_test_mod_client().await;

    // Place a chest
    let chest = mod_client.place_entity(PlaceEntityParams {
        entity_name: "wooden-chest".to_string(),
        position: Position { x: 10.0, y: 10.0 },
        ..Default::default()
    }).await.unwrap();

    // Insert iron plates
    let result = mod_client.insert_item(InsertItemParams {
        entity_id: chest.entity_id,
        items: vec![
            ItemStack { name: "iron-plate".to_string(), count: 50 }
        ],
        inventory_type: Some("main".to_string()),
    }).await.unwrap();

    assert!(result.success);
    assert_eq!(result.items_inserted.len(), 1);
    assert_eq!(result.items_inserted[0].name, "iron-plate");
    assert_eq!(result.items_inserted[0].count, 50);
    assert_eq!(result.items_remaining.len(), 0);
    assert!(!result.inventory_full);
}

#[tokio::test]
async fn test_take_item() {
    let mod_client = create_test_mod_client().await;

    // Create chest with items
    let chest_id = setup_chest_with_items(&mod_client, vec![
        ItemStack { name: "iron-plate".to_string(), count: 100 }
    ]).await;

    // Take some items
    let result = mod_client.take_item(TakeItemParams {
        entity_id: chest_id,
        items: vec![
            ItemStack { name: "iron-plate".to_string(), count: 50 }
        ],
        inventory_type: Some("main".to_string()),
    }).await.unwrap();

    assert!(result.success);
    assert_eq!(result.items_taken.len(), 1);
    assert_eq!(result.items_taken[0].count, 50);
    assert_eq!(result.items_remaining_in_entity[0].count, 50);
}

#[tokio::test]
async fn test_insert_with_full_inventory() {
    let mod_client = create_test_mod_client().await;

    // Create chest and fill it almost completely
    let chest_id = setup_almost_full_chest(&mod_client).await;

    // Try to insert more than fits
    let result = mod_client.insert_item(InsertItemParams {
        entity_id: chest_id,
        items: vec![
            ItemStack { name: "iron-plate".to_string(), count: 1000 }
        ],
        inventory_type: Some("main".to_string()),
    }).await.unwrap();

    // Should partially insert
    assert!(result.success);
    assert!(result.items_inserted[0].count < 1000);
    assert!(result.items_remaining.len() > 0);
    assert!(result.inventory_full);
}

#[tokio::test]
async fn test_insert_fuel_into_furnace() {
    let mod_client = create_test_mod_client().await;

    // Place furnace
    let furnace = mod_client.place_entity(PlaceEntityParams {
        entity_name: "stone-furnace".to_string(),
        position: Position { x: 10.0, y: 10.0 },
        ..Default::default()
    }).await.unwrap();

    // Insert coal as fuel
    let result = mod_client.insert_item(InsertItemParams {
        entity_id: furnace.entity_id,
        items: vec![
            ItemStack { name: "coal".to_string(), count: 10 }
        ],
        inventory_type: Some("fuel".to_string()),
    }).await.unwrap();

    assert!(result.success);
    assert_eq!(result.items_inserted[0].name, "coal");
    assert_eq!(result.items_inserted[0].count, 10);
}
```

---

## Definition of Done

- [ ] Lua insert_item handler works
- [ ] Lua take_item handler works
- [ ] Handles all inventory types
- [ ] Partial transfers handled correctly
- [ ] Player inventory updated correctly
- [ ] Entity inventory updated correctly
- [ ] Out of reach detection works
- [ ] Rust wrappers implemented
- [ ] Both tools registered
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance acceptable
- [ ] Code follows guidelines

---

## Notes

### Inventory Types
- **input**: Assembling machine input slots
- **output**: Assembling machine output slots
- **fuel**: Fuel slots (burners, vehicles, furnaces)
- **main**: Main inventory (chests, cargo wagons)
- **cargo**: Cargo wagon inventory
- **burnt_result**: Burnt fuel results (e.g., used up fuel cells)

### Entity Inventory Compatibility
| Entity Type | Input | Output | Fuel | Main |
|-------------|-------|--------|------|------|
| Furnace | ✅ | ✅ | ✅ | ❌ |
| Assembler | ✅ | ✅ | ❌ | ❌ |
| Chest | ❌ | ❌ | ❌ | ✅ |
| Mining Drill | ❌ | ✅ | ✅ | ❌ |
| Car | ❌ | ❌ | ✅ | ✅ |
| Lab | ✅ | ❌ | ❌ | ❌ |

### Stack Size Limits
- Different items have different stack sizes
- Iron plates: 100 per stack
- Assemblers: 50 per stack
- Most intermediates: 100-200 per stack
- Respect entity inventory limits (furnace has 1 input slot)

### Partial Transfers
- Insert may partially succeed if inventory becomes full
- Take may partially succeed if player inventory becomes full
- Always return actual amounts transferred
- Return remaining amounts not transferred

### Edge Cases
- Entity destroyed mid-transfer (rare)
- Inventory type not supported by entity
- Player inventory full (for take_item)
- Entity inventory full (for insert_item)
- Player doesn't have items (for insert_item)
- Entity doesn't have items (for take_item, not an error)
- Out of reach (move closer first)

### Performance Considerations
- Batch multiple items in single call
- Use appropriate inventory type (faster lookup)
- Avoid unnecessary checks (already validated)
- Cache entity references where possible

---

## References
- `TOOL_SPECIFICATION.md` - insert_item/take_item specification (offset 783-857)
- `.claude-lua.md` - Inventory patterns
- `.claude-rust.md` - Item transfer patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaInventory.html
- Factorio Inventory Defines: https://lua-api.factorio.com/latest/defines.html#defines.inventory
