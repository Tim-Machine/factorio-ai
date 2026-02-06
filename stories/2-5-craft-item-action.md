# Story 2-5: Implement craft_item Action

## Overview
Implement the `craft_item` action tool to manually craft items using the player's crafting queue.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 3-4 hours
**Depends On**: 1-5 (get_player_info)
**Blocks**: 3-4 (Production Planning)

---

## Description

Implement the `craft_item` action that allows the AI to manually craft items using the player character's crafting interface. This is essential for bootstrapping (crafting initial buildings before automation exists).

### Why This Matters
- AI needs initial items to start building
- Manual crafting is fastest way to bootstrap
- Tests inventory ingredient management
- Required before any automation exists
- Enables early-game progression

---

## Tasks

### Lua (Mod)
- [ ] Implement craft_item handler in `api/action.lua`
- [ ] Validate recipe exists and is unlocked
- [ ] Check ingredient availability in inventory
- [ ] Queue recipe using player.begin_crafting
- [ ] Return success with crafting time
- [ ] Handle partial crafting (not enough ingredients for full count)
- [ ] Support crafting queue (multiple items)

### Rust (Agent Server)
- [ ] Create CraftItemParams struct
- [ ] Create CraftItemResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Add integration tests

---

## Acceptance Criteria

### Must Have
- ✅ Adds items to crafting queue
- ✅ Consumes ingredients from inventory
- ✅ Fails if ingredients missing
- ✅ Lists missing ingredients if can't craft
- ✅ Calculates crafting time correctly
- ✅ Returns count actually queued
- ✅ Works for all craftable recipes
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Handles partial crafting (craft 5 if only materials for 5 of 10)
- ✅ Respects player crafting speed bonuses
- ✅ Returns immediately (doesn't wait for completion)

### Nice to Have
- ✅ Can query crafting queue status
- ✅ Can cancel crafting if needed
- ✅ Shows progress of current craft

---

## Success Criteria

**Functional**:
- Successfully queues crafting
- Ingredients consumed correctly
- Items produced after crafting time
- Can craft multiple items in queue

**Quality**:
- Crafting time calculations accurate
- Error messages are clear
- Handles all edge cases

**Performance**:
- Queueing completes in < 20ms
- No lag when crafting starts
- Clean state management

---

## Implementation Guide

### Lua Implementation

`api/action.lua`:
```lua
function action.craft_item(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Validate parameters
    if not params.recipe then
        return {success = false, error = "InvalidParameters", message = "Missing recipe"}
    end

    local recipe_name = params.recipe
    local count = params.count or 1

    -- Check if recipe exists and is unlocked
    local recipe = player.force.recipes[recipe_name]
    if not recipe then
        return {
            success = false,
            error = "RecipeNotFound",
            message = "Recipe " .. recipe_name .. " does not exist"
        }
    end

    if not recipe.enabled then
        return {
            success = false,
            error = "RecipeNotUnlocked",
            message = "Recipe " .. recipe_name .. " is not unlocked",
            requires_technology = recipe.prototype.enabled == false and "unknown" or nil
        }
    end

    -- Check if recipe can be hand-crafted
    local can_hand_craft = false
    for _, category in ipairs(recipe.category) do
        if category == "crafting" or category == "basic-crafting" then
            can_hand_craft = true
            break
        end
    end

    if not can_hand_craft then
        return {
            success = false,
            error = "RecipeNotHandCraftable",
            message = "Recipe " .. recipe_name .. " cannot be hand-crafted"
        }
    end

    -- Check ingredient availability
    local ingredients = recipe.ingredients
    local missing_ingredients = {}
    local can_craft_count = count

    for _, ingredient in ipairs(ingredients) do
        local required_per_craft = ingredient.amount
        local required_total = required_per_craft * count
        local available = player.get_item_count(ingredient.name)

        if available < required_total then
            -- Calculate how many we can actually craft
            local possible = math.floor(available / required_per_craft)
            can_craft_count = math.min(can_craft_count, possible)

            table.insert(missing_ingredients, {
                name = ingredient.name,
                required = required_total,
                available = available,
                missing = required_total - available
            })
        end
    end

    if can_craft_count == 0 then
        return {
            success = false,
            error = "InsufficientIngredients",
            message = "Not enough ingredients to craft " .. recipe_name,
            can_craft = false,
            missing_ingredients = missing_ingredients
        }
    end

    -- Queue crafting
    local queued = player.begin_crafting{
        recipe = recipe_name,
        count = can_craft_count
    }

    if queued == 0 then
        return {
            success = false,
            error = "CraftingFailed",
            message = "Failed to queue crafting (unknown reason)"
        }
    end

    -- Calculate crafting time
    local energy_required = recipe.energy
    local crafting_speed = 1.0  -- Player base crafting speed

    if player.character then
        crafting_speed = player.character.character_crafting_speed_modifier
    end

    local time_per_craft = energy_required / crafting_speed
    local total_time = time_per_craft * queued

    -- Record ingredients that will be consumed
    local ingredients_consumed = {}
    for _, ingredient in ipairs(ingredients) do
        table.insert(ingredients_consumed, {
            name = ingredient.name,
            count = ingredient.amount * queued
        })
    end

    return {
        success = true,
        result = {
            recipe = recipe_name,
            count_queued = queued,
            count_requested = count,
            ingredients_consumed = ingredients_consumed,
            crafting_time = total_time,
            can_craft = true,
            missing_ingredients = {}
        }
    }
end

return action
```

### Rust Implementation

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CraftItemParams {
    pub recipe: String,
    pub count: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CraftItemResult {
    pub success: bool,
    pub recipe: String,
    pub count_queued: u32,
    pub ingredients_consumed: Vec<ItemStack>,
    pub crafting_time: f32,
    pub can_craft: bool,
    pub missing_ingredients: Vec<MissingIngredient>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MissingIngredient {
    pub name: String,
    pub required: u32,
    pub available: u32,
    pub missing: u32,
}

impl ModClient {
    pub async fn craft_item(&self, params: CraftItemParams) -> Result<CraftItemResult> {
        let response = self
            .action("craft_item", serde_json::to_value(params)?)
            .await?;

        let result: CraftItemResult = serde_json::from_value(response)?;
        Ok(result)
    }
}
```

---

## Testing

### Manual Test

```
# In Factorio:
# Give player some raw materials
/c game.player.insert{name="iron-plate", count=100}

# Craft iron gears
/c remote.call("ai_agent", "execute", '{"endpoint":"action/craft_item","params":{"recipe":"iron-gear-wheel","count":10}}')

# Expected: Crafting starts
# ✅ PASS: 10 iron gears queued

# Check crafting queue
/c game.print("Crafting queue: " .. #game.player.crafting_queue)

# Expected: Queue shows 10 items
# ✅ PASS: Queue has 10 items

# Try crafting without materials
/c game.player.clear_items_inside()
/c remote.call("ai_agent", "execute", '{"endpoint":"action/craft_item","params":{"recipe":"iron-gear-wheel","count":10}}')

# Expected: Error - insufficient ingredients
# ✅ PASS: Error lists missing iron-plate
```

### Integration Test

```rust
#[tokio::test]
async fn test_craft_iron_gears() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Craft 10 iron gears (requires 20 iron plates)
    let result = mod_client.craft_item(CraftItemParams {
        recipe: "iron-gear-wheel".to_string(),
        count: 10,
    }).await;

    assert!(result.is_ok());
    let craft_result = result.unwrap();

    assert!(craft_result.success);
    assert_eq!(craft_result.recipe, "iron-gear-wheel");
    assert_eq!(craft_result.count_queued, 10);
    assert!(craft_result.can_craft);
    assert!(craft_result.crafting_time > 0.0);

    // Check ingredients consumed
    assert_eq!(craft_result.ingredients_consumed.len(), 1);
    assert_eq!(craft_result.ingredients_consumed[0].name, "iron-plate");
    assert_eq!(craft_result.ingredients_consumed[0].count, 20);
}

#[tokio::test]
async fn test_craft_partial_when_insufficient_materials() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Try to craft 10 but only have materials for 5
    // (This test assumes we control the inventory)
    let result = mod_client.craft_item(CraftItemParams {
        recipe: "iron-gear-wheel".to_string(),
        count: 10,
    }).await;

    // Should succeed but only queue 5
    assert!(result.is_ok());
    let craft_result = result.unwrap();

    assert!(craft_result.success);
    assert!(craft_result.count_queued < 10);
}
```

---

## Definition of Done

- [ ] Lua handler validates recipe
- [ ] Recipe unlock check works
- [ ] Ingredient availability check works
- [ ] Partial crafting works
- [ ] Crafting queued successfully
- [ ] Crafting time calculated correctly
- [ ] Error handling is comprehensive
- [ ] Rust wrapper works correctly
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance is acceptable
- [ ] Code follows guidelines

---

## Notes

### Crafting Categories
- **crafting**: Basic hand-crafting (gears, belts, etc.)
- **basic-crafting**: Very basic (wood, stone furnace)
- **advanced-crafting**: Requires assemblers
- **smelting**: Requires furnaces
- Only "crafting" and "basic-crafting" can be hand-crafted

### Crafting Speed
- Base player crafting speed: 1.0
- Modified by character bonuses
- Use player.character_crafting_speed_modifier

### Energy Required
- Recipe energy_required is in seconds
- Base crafting speed divides this
- Time = energy_required / crafting_speed

### Crafting Queue
- Player can queue multiple recipes
- Crafts in order (FIFO)
- Can have multiple of same recipe
- Maximum queue size: unlimited (in vanilla)

### Edge Cases
- Recipe not unlocked yet (needs research)
- Recipe not hand-craftable (needs machine)
- Insufficient ingredients
- Partial ingredients (can craft 5 of 10 requested)
- Player already crafting

---

## References
- `TOOL_SPECIFICATION.md` - craft_item specification
- `.claude-lua.md` - Crafting patterns
- `.claude-rust.md` - Result handling patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaPlayer.html#LuaPlayer.begin_crafting
