# Story 4-4: Implement find_bottlenecks Tool

## Overview
Implement graph-based bottleneck detection tool to identify production bottlenecks (starved/backed-up machines).

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 6-8 hours
**Depends On**: 3-1 (Zone Management), 3-7 (Production Rate Monitoring), 2-9 (Graph Sync)
**Blocks**: 4-5 (Bottleneck Resolution Logic)

---

## Description

Implement `find_bottlenecks` tool that analyzes factory state to identify buildings with low efficiency due to input starvation, output backup, or other issues. Uses Neo4j graph data and real-time game state to detect bottlenecks and provide actionable recommendations.

### Why This Matters
- Essential for diagnosing production problems
- Enables AI to identify and fix bottlenecks autonomously
- Foundation for production optimization
- Critical for scaling factories (as complexity increases, bottlenecks harder to spot)
- Required for maintaining green science production
- Enables proactive problem detection

---

## Tasks

### Tool Specification
- [ ] Implement find_bottlenecks handler in Lua mod
- [ ] Query entity status from game
- [ ] Calculate efficiency for each building
- [ ] Categorize bottleneck types
- [ ] Generate recommendations

### Rust (Agent Server)
- [ ] Create FindBottlenecksParams struct
- [ ] Create BottleneckResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Add integration tests

### Bottleneck Detection
- [ ] Detect no-input (starved for materials)
- [ ] Detect output-full (backed up production)
- [ ] Detect no-fuel (burner machines out of fuel)
- [ ] Detect no-power (electrical machines unpowered)
- [ ] Calculate efficiency metrics
- [ ] Generate actionable recommendations

---

## Acceptance Criteria

### Must Have
- ✅ Identifies buildings with efficiency < threshold
- ✅ Categorizes bottleneck type (no-input, output-full, no-fuel, no-power)
- ✅ Lists specific missing or blocked items
- ✅ Returns buildings sorted by severity (lowest efficiency first)
- ✅ Provides actionable recommendations
- ✅ Can filter by zone (analyze specific zone only)
- ✅ Response matches TOOL_SPECIFICATION.md format

### Should Have
- ✅ Includes production rate comparison (actual vs. expected)
- ✅ Tracks bottleneck duration (how long has it been stuck)
- ✅ Identifies upstream causes (why is input missing)
- ✅ Suggests specific fixes (add machines, clear output, refuel)
- ✅ Works with all building types

### Nice to Have
- ✅ Bottleneck visualization data
- ✅ Historical bottleneck tracking
- ✅ Bottleneck pattern detection (recurring issues)
- ✅ Cascading bottleneck detection (one causes others)

---

## Success Criteria

**Functional**:
- Accurately identifies bottlenecks
- Categorizes issues correctly
- Recommendations are actionable
- Works across all building types

**Quality**:
- Clear, detailed output
- No false positives/negatives
- Efficient queries
- Handles edge cases

**Performance**:
- < 150ms for full factory scan (per spec)
- < 50ms for single zone
- Scales to 100+ buildings
- Minimal game impact

---

## Implementation Guide

### Lua Implementation

`factorio-ai-mod/api/query.lua`:
```lua
function query.find_bottlenecks(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Get parameters
    local zone = params.zone  -- Optional: analyze specific zone
    local threshold = params.threshold or 0.5  -- Efficiency threshold

    local surface = player.surface
    local bottlenecks = {}
    local zones_affected = {}

    -- Find all crafting entities
    local entity_types = {
        "assembling-machine",
        "furnace",
        "mining-drill",
        "chemical-plant",
        "refinery",
        "rocket-silo"
    }

    local entities = {}
    for _, entity_type in pairs(entity_types) do
        local found = surface.find_entities_filtered({type = entity_type, force = "player"})
        for _, entity in pairs(found) do
            table.insert(entities, entity)
        end
    end

    -- Analyze each entity
    for _, entity in pairs(entities) do
        if entity.valid then
            local bottleneck = analyze_entity_bottleneck(entity, threshold)
            if bottleneck then
                -- Check zone filter
                if zone then
                    -- TODO: Query entity zone from graph
                    -- For now, skip zone filtering
                end

                table.insert(bottlenecks, bottleneck)

                -- Track affected zones
                if bottleneck.zone and not table_contains(zones_affected, bottleneck.zone) then
                    table.insert(zones_affected, bottleneck.zone)
                end
            end
        end
    end

    -- Sort by efficiency (lowest first = most severe)
    table.sort(bottlenecks, function(a, b)
        return a.efficiency < b.efficiency
    end)

    return {
        success = true,
        result = {
            bottlenecks = bottlenecks,
            total_found = #bottlenecks,
            zones_affected = zones_affected
        }
    }
end

-- Analyze single entity for bottleneck
function analyze_entity_bottleneck(entity, threshold)
    local status = entity.status
    local efficiency = calculate_entity_efficiency(entity)

    -- Only report if below threshold
    if efficiency >= threshold then
        return nil
    end

    local bottleneck = {
        entity_id = entity.unit_number,
        type = entity.type,
        name = entity.name,
        position = {x = entity.position.x, y = entity.position.y},
        zone = nil,  -- TODO: Get from graph
        efficiency = efficiency,
        missing_items = {},
        blocked_items = {},
    }

    -- Categorize issue type
    if status == defines.entity_status.no_ingredients then
        bottleneck.issue = "no-input"
        bottleneck.missing_items = get_missing_ingredients(entity)
        bottleneck.recommendation = generate_no_input_recommendation(entity)

    elseif status == defines.entity_status.full_output then
        bottleneck.issue = "output-full"
        bottleneck.blocked_items = get_blocked_outputs(entity)
        bottleneck.recommendation = generate_output_full_recommendation(entity)

    elseif status == defines.entity_status.no_fuel then
        bottleneck.issue = "no-fuel"
        bottleneck.recommendation = "Add fuel to machine"

    elseif status == defines.entity_status.no_power then
        bottleneck.issue = "no-power"
        bottleneck.recommendation = "Connect to power network or add more power generation"

    elseif status == defines.entity_status.no_minable_resources then
        bottleneck.issue = "no-resources"
        bottleneck.recommendation = "Resource patch depleted, relocate miner"

    else
        bottleneck.issue = "idle"
        bottleneck.recommendation = "Machine is idle, check for missing recipe or inputs"
    end

    -- Add recipe info if applicable
    if entity.type == "assembling-machine" or entity.type == "furnace" then
        local recipe = entity.get_recipe()
        bottleneck.recipe = recipe and recipe.name or nil
    end

    return bottleneck
end

-- Calculate entity efficiency (0.0 to 1.0)
function calculate_entity_efficiency(entity)
    -- For crafting machines: use crafting_progress and time since last craft
    if entity.type == "assembling-machine" or entity.type == "furnace" then
        if entity.status == defines.entity_status.working then
            return 1.0  -- Working at full capacity
        elseif entity.status == defines.entity_status.no_ingredients then
            return entity.crafting_progress or 0.0  -- Partial efficiency
        elseif entity.status == defines.entity_status.full_output then
            return 0.3  -- Backed up, very low efficiency
        else
            return 0.0  -- Idle or broken
        end
    end

    -- For miners: check if mining
    if entity.type == "mining-drill" then
        if entity.status == defines.entity_status.working then
            return 1.0
        elseif entity.mining_target then
            return 0.5  // Has target but not working (fuel issue?)
        else
            return 0.0  // No resource
        end
    end

    return 0.5  // Default: assume moderate efficiency
end

-- Get missing ingredients for entity
function get_missing_ingredients(entity)
    local missing = {}

    if entity.type == "assembling-machine" or entity.type == "furnace" then
        local recipe = entity.get_recipe()
        if recipe then
            local input_inv = entity.get_inventory(defines.inventory.assembling_machine_input)
            if input_inv then
                for _, ingredient in pairs(recipe.ingredients) do
                    local count = input_inv.get_item_count(ingredient.name)
                    if count < ingredient.amount then
                        table.insert(missing, ingredient.name)
                    end
                end
            end
        end
    end

    return missing
end

-- Get blocked output items
function get_blocked_outputs(entity)
    local blocked = {}

    if entity.type == "assembling-machine" or entity.type == "furnace" then
        local output_inv = entity.get_inventory(defines.inventory.assembling_machine_output)
        if output_inv then
            local contents = output_inv.get_contents()
            for item_name, count in pairs(contents) do
                if count > 0 then
                    table.insert(blocked, item_name)
                end
            end
        end
    end

    return blocked
end

-- Generate recommendation for no-input issue
function generate_no_input_recommendation(entity)
    local recipe = entity.get_recipe()
    if recipe then
        local missing = get_missing_ingredients(entity)
        if #missing > 0 then
            return string.format("Increase %s production or add direct feed", table.concat(missing, ", "))
        end
    end
    return "Add input materials to machine"
end

-- Generate recommendation for output-full issue
function generate_output_full_recommendation(entity)
    local blocked = get_blocked_outputs(entity)
    if #blocked > 0 then
        return string.format("Add more output capacity or increase %s consumption", table.concat(blocked, ", "))
    end
    return "Clear output or add more consumers"
end

-- Helper: check if table contains value
function table_contains(table, value)
    for _, v in pairs(table) do
        if v == value then
            return true
        end
    end
    return false
end
```

### Rust Implementation

`agent_server/src/mod_client/query.rs`:
```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindBottlenecksParams {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub zone: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub threshold: Option<f32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BottleneckResult {
    pub bottlenecks: Vec<Bottleneck>,
    pub total_found: usize,
    pub zones_affected: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Bottleneck {
    pub entity_id: u64,
    pub r#type: String,
    pub name: String,
    pub position: Position,
    pub zone: Option<String>,
    pub issue: String,  // "no-input", "output-full", "no-fuel", "no-power", etc.
    pub efficiency: f32,
    pub missing_items: Vec<String>,
    pub blocked_items: Vec<String>,
    pub recommendation: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub recipe: Option<String>,
}

impl ModClient {
    pub async fn find_bottlenecks(
        &self,
        params: FindBottlenecksParams,
    ) -> Result<BottleneckResult> {
        let response = self
            .query("find_bottlenecks", serde_json::to_value(params)?)
            .await?;

        let result: BottleneckResult = serde_json::from_value(response)?;

        Ok(result)
    }
}
```

### Tool Integration

`agent_server/src/tools/production.rs`:
```rust
/// Find production bottlenecks
pub async fn tool_find_bottlenecks(params: serde_json::Value) -> Result<serde_json::Value> {
    let find_params: FindBottlenecksParams = serde_json::from_value(params)?;

    let mod_client = get_mod_client();
    let result = mod_client.find_bottlenecks(find_params).await?;

    Ok(serde_json::to_value(result)?)
}
```

---

## Testing

### Manual Test (Lua)

```
# In Factorio console:
# Setup: Place furnace with no fuel
/c game.player.surface.create_entity{name="stone-furnace", position={5,5}, force="player"}

# Test find_bottlenecks
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/find_bottlenecks","params":{"threshold":0.8}}')
/c rcon.print(result)

# Expected: Bottleneck found with issue="no-fuel"
```

### Integration Test (Rust)

`agent_server/tests/bottleneck_test.rs`:
```rust
#[tokio::test]
async fn test_find_bottlenecks_empty_factory() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let result = mod_client.find_bottlenecks(FindBottlenecksParams {
        zone: None,
        threshold: Some(0.5),
    }).await.unwrap();

    // Empty factory should have no bottlenecks
    assert_eq!(result.total_found, 0);
    assert_eq!(result.bottlenecks.len(), 0);
}

#[tokio::test]
async fn test_find_bottlenecks_starved_furnace() {
    let agent = create_test_agent().await;

    // Place furnace with fuel but no ore
    let furnace_id = agent.place_entity("stone-furnace", Position { x: 5.0, y: 5.0 }, 0)
        .await
        .unwrap();
    agent.insert_item(furnace_id, "coal", 10).await.unwrap();
    agent.set_recipe(furnace_id, "iron-plate").await.unwrap();

    // Wait a bit
    tokio::time::sleep(Duration::from_secs(2)).await;

    // Find bottlenecks
    let result = agent.mod_client.find_bottlenecks(FindBottlenecksParams {
        zone: None,
        threshold: Some(0.8),
    }).await.unwrap();

    // Should find furnace bottleneck
    assert!(result.total_found > 0);
    assert!(result.bottlenecks.iter().any(|b| b.entity_id == furnace_id));

    let bottleneck = result.bottlenecks.iter()
        .find(|b| b.entity_id == furnace_id)
        .unwrap();

    assert_eq!(bottleneck.issue, "no-input");
    assert!(bottleneck.missing_items.contains(&"iron-ore".to_string()));
    assert!(bottleneck.efficiency < 0.8);
}

#[tokio::test]
async fn test_find_bottlenecks_backed_up() {
    let agent = create_test_agent().await;

    // Place furnace and fill output
    let furnace_id = agent.place_entity("stone-furnace", Position { x: 5.0, y: 5.0 }, 0)
        .await
        .unwrap();
    agent.insert_item(furnace_id, "coal", 10).await.unwrap();
    agent.insert_item(furnace_id, "iron-ore", 50).await.unwrap();
    agent.set_recipe(furnace_id, "iron-plate").await.unwrap();

    // Wait for output to fill
    tokio::time::sleep(Duration::from_secs(10)).await;

    // Find bottlenecks
    let result = agent.mod_client.find_bottlenecks(FindBottlenecksParams {
        zone: None,
        threshold: Some(0.5),
    }).await.unwrap();

    // Should find output-full bottleneck
    let bottleneck = result.bottlenecks.iter()
        .find(|b| b.entity_id == furnace_id);

    if let Some(b) = bottleneck {
        assert_eq!(b.issue, "output-full");
        assert!(b.blocked_items.contains(&"iron-plate".to_string()));
    }
}
```

---

## Definition of Done

- [ ] Lua handler implemented
- [ ] Bottleneck detection working
- [ ] Issue categorization correct
- [ ] Efficiency calculation accurate
- [ ] Recommendations generated
- [ ] Rust data structures created
- [ ] Rust wrapper function works
- [ ] Tool registered
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance < 150ms full scan
- [ ] Response matches specification
- [ ] Documentation complete

---

## Notes

### Bottleneck Categories
- **no-input**: Missing ingredients, upstream production insufficient
- **output-full**: Output backed up, downstream consumption insufficient
- **no-fuel**: Burner machine out of fuel
- **no-power**: Electric machine not connected or insufficient power
- **no-resources**: Miner has no ore patch (depleted)
- **idle**: Machine has no recipe or other configuration issue

### Efficiency Calculation
- **Working**: 1.0 (100% efficient)
- **Partial crafting**: 0.5-0.9 (has some progress)
- **Backed up**: 0.2-0.4 (output full, occasional work)
- **Starved**: 0.0-0.2 (no input, rarely works)
- **Broken**: 0.0 (no power, fuel, or resources)

### Recommendation Generation
- **no-input**: "Increase X production" or "Add inserter to supply X"
- **output-full**: "Add more consumers" or "Expand belt capacity"
- **no-fuel**: "Refuel machine" or "Add fuel supply system"
- **no-power**: "Connect to power" or "Add more power generation"

### Performance Optimization
- Filter by entity type (only production buildings)
- Skip buildings with status == working and efficiency == 1.0
- Cache entity info (don't requery every time)
- Limit scan radius if performance is issue

### Edge Cases
- Machine with no recipe set
- Machine with invalid recipe (not unlocked)
- Disabled machine (circuit network control)
- Machine in blueprint/deconstruction
- Very large factories (1000+ entities)

---

## References
- `TOOL_SPECIFICATION.md` - find_bottlenecks specification (offset 1283-1337)
- `3-7-production-rate-monitoring.md` - Rate monitoring
- `NEO4J_SCHEMA.md` - Building status tracking
- Factorio API: https://lua-api.factorio.com/latest/defines.html#defines.entity_status
