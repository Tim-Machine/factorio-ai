# Story 2-7: Implement get_recipe Knowledge Tool

## Overview
Implement the `get_recipe` knowledge tool to retrieve detailed recipe information (ingredients, products, crafting time, machines).

**Phase**: 2 - Basic Actions
**Estimated Effort**: 2-3 hours
**Depends On**: 1-4 (HTTP API Foundation)
**Blocks**: 3-4 (Production Planning)

---

## Description

Implement the `get_recipe` knowledge tool that provides complete recipe information including ingredients, products, crafting time, compatible machines, and unlock requirements. This is essential for the AI to understand how to produce items.

### Why This Matters
- AI must understand recipes to plan production
- Foundation for all production planning
- Enables intelligent crafting decisions
- Required for production chain analysis
- Static data (fast, cacheable)

---

## Tasks

### Lua (Mod)
- [ ] Implement get_recipe handler in `api/knowledge.lua`
- [ ] Retrieve recipe from game.recipe_prototypes
- [ ] Extract ingredients list
- [ ] Extract products list (handle probabilistic outputs)
- [ ] Get crafting time (energy_required)
- [ ] List compatible crafting machines
- [ ] Check if recipe is enabled/unlocked
- [ ] Get technology requirement

### Rust (Agent Server)
- [ ] Create GetRecipeParams struct
- [ ] Create GetRecipeResult struct (Recipe struct)
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Add caching for recipe data
- [ ] Add integration tests

---

## Acceptance Criteria

### Must Have
- ✅ Returns complete recipe information
- ✅ Lists all ingredients with exact amounts
- ✅ Lists all products (handles probabilistic outputs)
- ✅ Shows crafting time (energy_required)
- ✅ Lists compatible crafting machines
- ✅ Shows if recipe is enabled/unlocked
- ✅ Returns null if recipe doesn't exist
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Shows technology requirement to unlock
- ✅ Handles recipes with multiple products
- ✅ Handles fluid inputs/outputs
- ✅ Shows recipe category

### Nice to Have
- ✅ Shows recipe icon/sprite info
- ✅ Caches results for performance
- ✅ Handles modded recipes

---

## Success Criteria

**Functional**:
- Returns accurate recipe data
- Handles all recipe types
- Null for non-existent recipes
- Works with modded content

**Quality**:
- Data structure is clean and usable
- All edge cases handled
- Clear error messages

**Performance**:
- Response time < 10ms
- Caching works correctly
- No memory leaks

---

## Implementation Guide

### Lua Implementation

`api/knowledge.lua`:
```lua
local knowledge = {}

function knowledge.get_recipe(params)
    -- Validate parameters
    if not params.recipe_name then
        return {success = false, error = "InvalidParameters", message = "Missing recipe_name"}
    end

    local recipe_name = params.recipe_name

    -- Get recipe prototype (static data)
    local recipe_proto = game.recipe_prototypes[recipe_name]
    if not recipe_proto then
        return {
            success = true,
            result = nil  -- Recipe doesn't exist
        }
    end

    -- Extract ingredients
    local ingredients = {}
    for _, ingredient in pairs(recipe_proto.ingredients) do
        table.insert(ingredients, {
            name = ingredient.name,
            type = ingredient.type,  -- "item" or "fluid"
            amount = ingredient.amount
        })
    end

    -- Extract products
    local products = {}
    for _, product in pairs(recipe_proto.products) do
        local prod = {
            name = product.name,
            type = product.type,  -- "item" or "fluid"
            amount = product.amount,
            probability = product.probability or 1.0
        }

        -- Handle variable amounts (e.g., uranium processing)
        if product.amount_min and product.amount_max then
            prod.amount_min = product.amount_min
            prod.amount_max = product.amount_max
            prod.amount = (product.amount_min + product.amount_max) / 2  -- Average
        end

        table.insert(products, prod)
    end

    -- Get compatible crafting machines
    local crafting_machines = {}
    for name, entity_proto in pairs(game.entity_prototypes) do
        if entity_proto.type == "assembling-machine" or
           entity_proto.type == "furnace" or
           entity_proto.type == "rocket-silo" then
            if entity_proto.crafting_categories[recipe_proto.category] then
                table.insert(crafting_machines, name)
            end
        end
    end

    -- Check if hand-craftable
    if recipe_proto.category == "crafting" or recipe_proto.category == "basic-crafting" then
        table.insert(crafting_machines, "player")
    end

    -- Find unlocking technology
    local unlocked_by = nil
    for _, tech_proto in pairs(game.technology_prototypes) do
        for _, effect in pairs(tech_proto.effects) do
            if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
                unlocked_by = tech_proto.name
                break
            end
        end
        if unlocked_by then break end
    end

    -- Check if recipe is currently enabled (for the player force)
    local player = game.players[global.ai_agent.player_index]
    local enabled = false
    if player and player.valid then
        local recipe = player.force.recipes[recipe_name]
        enabled = recipe and recipe.enabled or false
    else
        enabled = recipe_proto.enabled  -- Default state
    end

    return {
        success = true,
        result = {
            name = recipe_proto.name,
            enabled = enabled,
            category = recipe_proto.category,
            ingredients = ingredients,
            products = products,
            energy_required = recipe_proto.energy,
            crafting_machines = crafting_machines,
            unlocked_by = unlocked_by,
            crafting_speed_modifier = 1.0,
            emissions_multiplier = recipe_proto.emissions_multiplier or 1.0,
            localised_name = recipe_proto.localised_name[1] == "" and
                           recipe_proto.localised_name[2] or
                           recipe_proto.name
        }
    }
end

return knowledge
```

### Rust Implementation

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GetRecipeParams {
    pub recipe_name: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Recipe {
    pub name: String,
    pub enabled: bool,
    pub category: String,
    pub ingredients: Vec<RecipeIngredient>,
    pub products: Vec<RecipeProduct>,
    pub energy_required: f32,
    pub crafting_machines: Vec<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub unlocked_by: Option<String>,

    pub crafting_speed_modifier: f32,
    pub emissions_multiplier: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RecipeIngredient {
    pub name: String,
    #[serde(rename = "type")]
    pub item_type: String,  // "item" or "fluid"
    pub amount: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RecipeProduct {
    pub name: String,
    #[serde(rename = "type")]
    pub item_type: String,  // "item" or "fluid"
    pub amount: u32,
    pub probability: f32,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub amount_min: Option<u32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub amount_max: Option<u32>,
}

impl ModClient {
    pub async fn get_recipe(&self, recipe_name: &str) -> Result<Option<Recipe>> {
        // Check cache first
        if let Some(cached) = self.recipe_cache.get(recipe_name) {
            return Ok(Some(cached.clone()));
        }

        let response = self
            .query("get_recipe", serde_json::json!({"recipe_name": recipe_name}))
            .await?;

        // Handle null result (recipe doesn't exist)
        if response.is_null() {
            return Ok(None);
        }

        let recipe: Recipe = serde_json::from_value(response)?;

        // Cache the result
        self.recipe_cache.insert(recipe_name.to_string(), recipe.clone());

        Ok(Some(recipe))
    }
}
```

---

## Testing

### Manual Test

```
# In Factorio:
# Get iron gear wheel recipe
/c remote.call("ai_agent", "execute", '{"endpoint":"query/get_recipe","params":{"recipe_name":"iron-gear-wheel"}}')

# Expected: Shows ingredients (2x iron-plate), products (1x iron-gear-wheel), time 0.5s
# ✅ PASS: Recipe data complete and accurate

# Get automation science pack recipe
/c remote.call("ai_agent", "execute", '{"endpoint":"query/get_recipe","params":{"recipe_name":"automation-science-pack"}}')

# Expected: Shows multiple ingredients, machine compatibility
# ✅ PASS: Complex recipe handled correctly

# Get non-existent recipe
/c remote.call("ai_agent", "execute", '{"endpoint":"query/get_recipe","params":{"recipe_name":"fake-recipe"}}')

# Expected: Returns null/not found
# ✅ PASS: Null returned for non-existent recipe
```

### Integration Test

```rust
#[tokio::test]
async fn test_get_iron_gear_recipe() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let recipe = mod_client.get_recipe("iron-gear-wheel").await.unwrap();

    assert!(recipe.is_some());
    let recipe = recipe.unwrap();

    assert_eq!(recipe.name, "iron-gear-wheel");
    assert_eq!(recipe.category, "crafting");
    assert_eq!(recipe.ingredients.len(), 1);
    assert_eq!(recipe.ingredients[0].name, "iron-plate");
    assert_eq!(recipe.ingredients[0].amount, 2);
    assert_eq!(recipe.products.len(), 1);
    assert_eq!(recipe.products[0].name, "iron-gear-wheel");
    assert_eq!(recipe.products[0].amount, 1);
    assert_eq!(recipe.energy_required, 0.5);
    assert!(recipe.crafting_machines.contains(&"player".to_string()));
}

#[tokio::test]
async fn test_get_nonexistent_recipe() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let recipe = mod_client.get_recipe("nonexistent-recipe").await.unwrap();

    assert!(recipe.is_none());
}

#[tokio::test]
async fn test_recipe_caching() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // First call - from game
    let start = std::time::Instant::now();
    let recipe1 = mod_client.get_recipe("iron-gear-wheel").await.unwrap();
    let duration1 = start.elapsed();

    // Second call - from cache
    let start = std::time::Instant::now();
    let recipe2 = mod_client.get_recipe("iron-gear-wheel").await.unwrap();
    let duration2 = start.elapsed();

    // Cache should be much faster
    assert!(duration2 < duration1);
    assert_eq!(recipe1, recipe2);
}
```

---

## Definition of Done

- [ ] Lua handler retrieves recipe data
- [ ] Ingredients extracted correctly
- [ ] Products extracted correctly (including probabilistic)
- [ ] Crafting time accurate
- [ ] Compatible machines list correct
- [ ] Enabled/unlocked status correct
- [ ] Technology requirement found
- [ ] Null returned for non-existent recipes
- [ ] Rust wrapper works correctly
- [ ] Caching implemented and works
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance is acceptable (< 10ms)
- [ ] Code follows guidelines

---

## Notes

### Recipe Categories
- **crafting**: Basic hand-crafting
- **basic-crafting**: Stone furnace, etc.
- **advanced-crafting**: Most assembler recipes
- **smelting**: Furnace recipes (ore → plate)
- **chemistry**: Chemical plant recipes
- **oil-processing**: Refinery recipes
- **crafting-with-fluid**: Assemblers with fluid inputs

### Probabilistic Outputs
- Some recipes have probabilistic products
- Example: Uranium processing (varies by amount)
- Example: Coal liquefaction
- Use probability field (0.0 to 1.0)

### Fluid Recipes
- Some recipes use fluids as inputs
- Some produce fluids as outputs
- Type field distinguishes "item" vs "fluid"

### Enabled vs Unlocked
- **enabled**: Recipe can currently be used
- **unlocked_by**: Technology that unlocks it
- Some recipes start enabled, others need research

### Edge Cases
- Recipe doesn't exist
- Recipe with no products (shouldn't happen)
- Recipe with fluid inputs/outputs
- Recipe with probabilistic outputs
- Modded recipes with custom categories

---

## References
- `TOOL_SPECIFICATION.md` - get_recipe specification
- `.claude-lua.md` - Data extraction patterns
- `.claude-rust.md` - Caching patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaRecipePrototype.html
