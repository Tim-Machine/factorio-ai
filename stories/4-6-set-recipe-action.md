# Story 4-6: Implement set_recipe Action

## Overview
Implement `set_recipe` action to set or change the recipe on crafting machines dynamically.

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 3-4 hours
**Depends On**: 2-4 (place_entity), 1-4 (HTTP API Foundation)
**Blocks**: 4-9 (Test Scenario: Green Science)

---

## Description

Implement `set_recipe` action that allows the AI to set or change the recipe on assembling machines, furnaces, chemical plants, and other crafting entities. Returns items from the previous recipe to player inventory. Critical for dynamic production reconfiguration.

### Why This Matters
- Essential for multi-purpose machines
- Enables production flexibility
- Required for complex recipes (green science)
- Allows reconfiguring existing machines
- Foundation for dynamic factory optimization
- Critical for recipe experimentation

---

## Tasks

### Lua (Mod)
- [ ] Implement set_recipe handler in `api/action.lua`
- [ ] Validate entity exists and is valid
- [ ] Validate recipe is unlocked
- [ ] Validate recipe is compatible with machine type
- [ ] Clear current crafting progress
- [ ] Return ingredients from current recipe
- [ ] Set new recipe
- [ ] Handle errors gracefully

### Rust (Agent Server)
- [ ] Create SetRecipeParams struct
- [ ] Create SetRecipeResult struct
- [ ] Implement wrapper function
- [ ] Add to action registry
- [ ] Add integration test

---

## Acceptance Criteria

### Must Have
- ✅ Successfully changes recipe on crafting machines
- ✅ Returns ingredients from previous recipe to player
- ✅ Fails if recipe not unlocked
- ✅ Fails if recipe incompatible with machine
- ✅ Clears crafting progress when recipe changed
- ✅ Works for all crafting machine types
- ✅ Response matches TOOL_SPECIFICATION.md format
- ✅ Performance < 20ms

### Should Have
- ✅ Validates entity is a crafting machine
- ✅ Handles empty recipe (clearing recipe)
- ✅ Returns old recipe name in response
- ✅ Updates Neo4j graph with new recipe

### Nice to Have
- ✅ Bulk recipe setting (multiple machines)
- ✅ Recipe validation before setting
- ✅ Dry-run mode (check without executing)

---

## Success Criteria

**Functional**:
- Recipe changes work correctly
- All crafting machine types supported
- Error handling is robust
- Items returned to inventory correctly

**Quality**:
- Clear error messages
- Handles edge cases
- Validates all parameters
- Clean code structure

**Performance**:
- < 20ms per TOOL_SPECIFICATION.md
- No game lag
- Efficient API calls

---

## Implementation Guide

### Lua Implementation

`factorio-ai-mod/api/action.lua`:
```lua
function action.set_recipe(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Get parameters
    local entity_id = params.entity_id
    local recipe_name = params.recipe

    if not entity_id then
        return {success = false, error = "InvalidParams", message = "entity_id is required"}
    end

    if not recipe_name then
        return {success = false, error = "InvalidParams", message = "recipe is required"}
    end

    -- Find entity
    local entity = find_entity_by_id(entity_id)
    if not entity or not entity.valid then
        return {
            success = false,
            error = "EntityNotFound",
            message = string.format("Entity %d not found or invalid", entity_id)
        }
    end

    -- Validate entity type (must be crafting machine)
    local valid_types = {
        ["assembling-machine"] = true,
        ["furnace"] = true,
        ["chemical-plant"] = true,
        ["oil-refinery"] = true,
        ["centrifuge"] = true,
        ["rocket-silo"] = true,
    }

    if not valid_types[entity.type] then
        return {
            success = false,
            error = "InvalidEntityType",
            message = string.format("Entity type '%s' cannot have recipes set", entity.type)
        }
    end

    -- Get old recipe
    local old_recipe = entity.get_recipe()
    local old_recipe_name = old_recipe and old_recipe.name or nil

    -- Check if recipe is unlocked
    local recipe = player.force.recipes[recipe_name]
    if not recipe then
        return {
            success = false,
            error = "RecipeNotFound",
            message = string.format("Recipe '%s' does not exist", recipe_name)
        }
    end

    if not recipe.enabled then
        return {
            success = false,
            error = "RecipeNotUnlocked",
            message = string.format("Recipe '%s' is not unlocked", recipe_name)
        }
    end

    -- Check if recipe is compatible with machine
    if not entity.supports_recipe(recipe_name) then
        return {
            success = false,
            error = "RecipeIncompatible",
            message = string.format("Recipe '%s' cannot be crafted in %s", recipe_name, entity.name)
        }
    end

    -- Collect items from current recipe (input inventory)
    local items_returned = {}
    if entity.type == "assembling-machine" or entity.type == "furnace" then
        local input_inv = entity.get_inventory(defines.inventory.assembling_machine_input)
        if input_inv then
            local contents = input_inv.get_contents()
            for item_name, count in pairs(contents) do
                if count > 0 then
                    table.insert(items_returned, {name = item_name, count = count})

                    -- Return items to player inventory
                    local inserted = player.insert({name = item_name, count = count})
                    if inserted < count then
                        -- Inventory full, drop on ground
                        entity.surface.spill_item_stack(
                            player.position,
                            {name = item_name, count = count - inserted},
                            true,
                            player.force,
                            false
                        )
                    end

                    -- Clear from machine inventory
                    input_inv.remove({name = item_name, count = count})
                end
            end
        end
    end

    -- Clear crafting progress
    entity.crafting_progress = 0

    -- Set new recipe
    local success = entity.set_recipe(recipe_name)

    if not success then
        return {
            success = false,
            error = "SetRecipeFailed",
            message = string.format("Failed to set recipe '%s' on entity", recipe_name)
        }
    end

    return {
        success = true,
        result = {
            entity_id = entity_id,
            old_recipe = old_recipe_name,
            new_recipe = recipe_name,
            items_returned = items_returned
        }
    }
end

-- Helper function to find entity by ID
function find_entity_by_id(entity_id)
    -- Search all surfaces
    for _, surface in pairs(game.surfaces) do
        local entities = surface.find_entities_filtered({force = "player"})
        for _, entity in pairs(entities) do
            if entity.valid and entity.unit_number == entity_id then
                return entity
            end
        end
    end
    return nil
end
```

### Rust Implementation

`agent_server/src/mod_client/action.rs`:
```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SetRecipeParams {
    pub entity_id: u64,
    pub recipe: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SetRecipeResult {
    pub entity_id: u64,
    pub old_recipe: Option<String>,
    pub new_recipe: String,
    pub items_returned: Vec<ItemStack>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ItemStack {
    pub name: String,
    pub count: u32,
}

impl ModClient {
    pub async fn set_recipe(
        &self,
        params: SetRecipeParams,
    ) -> Result<SetRecipeResult> {
        let response = self
            .action("set_recipe", serde_json::to_value(params)?)
            .await?;

        let result: SetRecipeResult = serde_json::from_value(response)?;

        Ok(result)
    }
}
```

### Tool Integration

`agent_server/src/tools/production.rs`:
```rust
/// Set recipe on crafting machine
pub async fn tool_set_recipe(params: serde_json::Value) -> Result<serde_json::Value> {
    let set_params: SetRecipeParams = serde_json::from_value(params)?;

    let mod_client = get_mod_client();
    let result = mod_client.set_recipe(set_params).await?;

    // Update graph with new recipe
    update_graph_recipe(result.entity_id, &result.new_recipe).await?;

    Ok(serde_json::to_value(result)?)
}
```

---

## Testing

### Manual Test (Lua)

```
# In Factorio console:
# Place assembler
/c local entity = game.player.surface.create_entity{name="assembling-machine-1", position={5,5}, force="player", recipe="iron-gear-wheel"}

# Test set_recipe
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"action/set_recipe","params":{"entity_id":' .. entity.unit_number .. ',"recipe":"iron-stick"}}')
/c rcon.print(result)

# Expected: Recipe changed from iron-gear-wheel to iron-stick
# ✅ PASS: Recipe changed, items returned
```

### Integration Test (Rust)

`agent_server/tests/set_recipe_test.rs`:
```rust
#[tokio::test]
async fn test_set_recipe_basic() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Place assembler with initial recipe
    let entity = mod_client.place_entity(PlaceEntityParams {
        name: "assembling-machine-1".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: Some(0),
    }).await.unwrap();

    // Set initial recipe
    let result1 = mod_client.set_recipe(SetRecipeParams {
        entity_id: entity.entity_id,
        recipe: "iron-gear-wheel".to_string(),
    }).await.unwrap();

    assert_eq!(result1.new_recipe, "iron-gear-wheel");
    assert!(result1.old_recipe.is_none());

    // Change recipe
    let result2 = mod_client.set_recipe(SetRecipeParams {
        entity_id: entity.entity_id,
        recipe: "iron-stick".to_string(),
    }).await.unwrap();

    assert_eq!(result2.new_recipe, "iron-stick");
    assert_eq!(result2.old_recipe, Some("iron-gear-wheel".to_string()));
}

#[tokio::test]
async fn test_set_recipe_returns_items() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Place assembler and set recipe
    let entity = mod_client.place_entity(PlaceEntityParams {
        name: "assembling-machine-1".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: Some(0),
    }).await.unwrap();

    mod_client.set_recipe(SetRecipeParams {
        entity_id: entity.entity_id,
        recipe: "iron-gear-wheel".to_string(),
    }).await.unwrap();

    // Insert ingredients
    mod_client.insert_item(InsertItemParams {
        entity_id: entity.entity_id,
        item: "iron-plate".to_string(),
        count: 10,
    }).await.unwrap();

    // Change recipe (should return ingredients)
    let result = mod_client.set_recipe(SetRecipeParams {
        entity_id: entity.entity_id,
        recipe: "iron-stick".to_string(),
    }).await.unwrap();

    assert_eq!(result.items_returned.len(), 1);
    assert_eq!(result.items_returned[0].name, "iron-plate");
    assert_eq!(result.items_returned[0].count, 10);
}

#[tokio::test]
async fn test_set_recipe_invalid_recipe() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let entity = mod_client.place_entity(PlaceEntityParams {
        name: "assembling-machine-1".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: Some(0),
    }).await.unwrap();

    // Try to set non-existent recipe
    let result = mod_client.set_recipe(SetRecipeParams {
        entity_id: entity.entity_id,
        recipe: "invalid-recipe-9999".to_string(),
    }).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("RecipeNotFound"));
}

#[tokio::test]
async fn test_set_recipe_incompatible() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Place furnace
    let entity = mod_client.place_entity(PlaceEntityParams {
        name: "stone-furnace".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: Some(0),
    }).await.unwrap();

    // Try to set assembler recipe on furnace
    let result = mod_client.set_recipe(SetRecipeParams {
        entity_id: entity.entity_id,
        recipe: "iron-gear-wheel".to_string(),  // Crafting recipe, not smelting
    }).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("RecipeIncompatible"));
}

#[tokio::test]
async fn test_set_recipe_on_non_crafting_entity() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Place chest (not a crafting machine)
    let entity = mod_client.place_entity(PlaceEntityParams {
        name: "wooden-chest".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: Some(0),
    }).await.unwrap();

    // Try to set recipe
    let result = mod_client.set_recipe(SetRecipeParams {
        entity_id: entity.entity_id,
        recipe: "iron-plate".to_string(),
    }).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("InvalidEntityType"));
}
```

---

## Definition of Done

- [ ] Lua handler implemented
- [ ] Recipe setting works
- [ ] Item return works
- [ ] Validation works (recipe unlocked, compatible)
- [ ] Error handling complete
- [ ] Rust data structures created
- [ ] Rust wrapper function works
- [ ] Tool registered
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance < 20ms
- [ ] Graph sync working
- [ ] Documentation complete

---

## Notes

### Recipe Categories
- **Smelting**: Furnaces (iron-plate, copper-plate, steel-plate)
- **Crafting**: Assemblers (gears, cables, circuits, science)
- **Chemistry**: Chemical plants (oil processing, sulfur, plastic)
- **Advanced**: Rocket silo, centrifuge

### Recipe Compatibility
- Assemblers: All crafting recipes (except special categories)
- Furnaces: Only smelting recipes
- Chemical plants: Only chemistry recipes
- Check with `entity.supports_recipe(recipe_name)`

### Edge Cases
- Entity doesn't exist
- Entity is not a crafting machine
- Recipe not unlocked (technology required)
- Recipe incompatible with machine type
- Clearing recipe (empty string)
- Recipe already set (no-op)

### Common Use Cases
- Set initial recipe after placing assembler
- Change recipe for multi-purpose machines
- Reconfigure production based on demand
- Experiment with different recipes
- Fix misconfigurations

### Future Enhancements
- Bulk recipe setting (multiple machines at once)
- Recipe presets (save/load configurations)
- Auto-recipe selection based on goal
- Recipe validation tool (check before setting)

---

## References
- `TOOL_SPECIFICATION.md` - set_recipe specification (offset 860-892)
- `2-4-place-entity-action.md` - Entity placement
- Factorio API: https://lua-api.factorio.com/latest/LuaEntity.html#LuaEntity.set_recipe
