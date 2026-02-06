# Story 2-1: Implement scan_area Tool

## Overview
Implement the `scan_area` tool to find entities within a radius, with filtering capabilities.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 4-5 hours
**Depends On**: 1-5 (get_player_info), 1-6 (RCON Client), 1-7 (Agent Loop)
**Blocks**: 2-4 (place_entity), 3-1 (First Production Chain)

---

## Description

Implement `scan_area` tool that allows the AI to discover entities (buildings, resources, items on ground) within a specified area. This is critical for spatial awareness and planning.

### Why This Matters
- Essential for spatial awareness
- AI needs to know what's around it
- Used before placing buildings
- Foundation for zone management
- Critical for resource discovery

---

## Tasks

### Lua (Mod)
- [ ] Implement scan_area handler in `api/query.lua`
- [ ] Handle center parameter (default to player position)
- [ ] Handle radius parameter (validate max)
- [ ] Implement filters (type, name, force)
- [ ] Serialize all entity types correctly
- [ ] Add performance optimization (limit entity count)
- [ ] Test with various filter combinations

### Rust (Agent Server)
- [ ] Create Entity data structures
- [ ] Create ScanAreaParams struct
- [ ] Create ScanAreaResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Add integration test

---

## Acceptance Criteria

### Must Have
- ✅ Returns all entities within radius
- ✅ Default center is player position
- ✅ Default radius is player reach distance
- ✅ Filters work (type, name, force)
- ✅ Returns position, health, status for each entity
- ✅ Response matches TOOL_SPECIFICATION.md exactly
- ✅ Validates radius (max 100)
- ✅ Works with resources (ore, trees, rocks)
- ✅ Works with buildings (miners, furnaces, etc.)
- ✅ Performance < 50ms for radius 32

### Should Have
- ✅ Includes entity inventory for containers
- ✅ Includes recipe for crafting machines
- ✅ Includes status for all buildings
- ✅ Performance < 200ms for radius 100

### Nice to Have
- ✅ Option to include/exclude items on ground
- ✅ Pagination for very large results
- ✅ Bounding box filter (rectangle instead of circle)

---

## Success Criteria

**Functional**:
- Finds all entities in radius
- Filters work correctly
- Returns accurate positions
- Entity data is complete

**Quality**:
- Handles edge cases (empty area, huge radius)
- Validates all parameters
- Error messages are clear

**Performance**:
- < 50ms for radius 32 (TOOL_SPECIFICATION.md target)
- < 200ms for radius 100
- Doesn't lag game even with 500+ entities

---

## Implementation Guide

### Lua Implementation

`api/query.lua` (add to existing file):
```lua
function query.scan_area(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Get parameters
    local center = params.center or player.position
    local radius = params.radius or player.reach_distance
    local filters = params.filters or {}

    -- Validate radius
    local MAX_RADIUS = 100
    if radius > MAX_RADIUS then
        return {
            success = false,
            error = "InvalidRadius",
            message = string.format("Radius %d exceeds maximum %d", radius, MAX_RADIUS)
        }
    end

    -- Build search parameters
    local search_params = {
        position = center,
        radius = radius
    }

    -- Apply filters
    if filters.type then
        search_params.type = filters.type
    end

    if filters.name then
        search_params.name = filters.name
    end

    if filters.force then
        search_params.force = filters.force
    end

    -- Find entities
    local surface = player.surface
    local entities = surface.find_entities_filtered(search_params)

    -- Serialize results
    local result = {
        entities = {},
        area_scanned = {
            center = center,
            radius = radius,
            entity_count = #entities
        }
    }

    for _, entity in pairs(entities) do
        if entity.valid then
            local serialized = serialize_entity_detailed(entity)
            if serialized then
                table.insert(result.entities, serialized)
            end
        end
    end

    return {success = true, result = result}
end

-- Detailed entity serialization
function serialize_entity_detailed(entity)
    local data = {
        id = entity.unit_number,
        name = entity.name,
        type = entity.type,
        position = {x = entity.position.x, y = entity.position.y},
        direction = entity.direction,
        health = entity.health,
        max_health = entity.prototype.max_health,
        force = entity.force.name
    }

    -- Type-specific fields
    if entity.type == "assembling-machine" or entity.type == "furnace" then
        local recipe = entity.get_recipe()
        data.recipe = recipe and recipe.name or nil
        data.status = get_entity_status(entity)
        data.crafting_progress = entity.crafting_progress
        data.crafting_speed = entity.prototype.crafting_speed

        -- Inventory
        data.inventory = {
            input = serialize_inventory(entity.get_inventory(defines.inventory.assembling_machine_input)),
            output = serialize_inventory(entity.get_inventory(defines.inventory.assembling_machine_output))
        }
    end

    if entity.type == "mining-drill" then
        data.status = get_entity_status(entity)
        local target = entity.mining_target
        if target and target.valid then
            data.mining_target = target.name
        end
    end

    if entity.type == "resource" then
        data.amount = entity.amount
    end

    if entity.type == "container" or entity.type == "logistic-container" then
        data.inventory = {
            main = serialize_inventory(entity.get_inventory(defines.inventory.chest))
        }
    end

    return data
end

-- Get entity working status
function get_entity_status(entity)
    if entity.status == defines.entity_status.working then
        return "working"
    elseif entity.status == defines.entity_status.no_power then
        return "no-power"
    elseif entity.status == defines.entity_status.no_fuel then
        return "no-fuel"
    elseif entity.status == defines.entity_status.no_ingredients then
        return "no-input"
    elseif entity.status == defines.entity_status.full_output then
        return "output-full"
    else
        return "idle"
    end
end
```

### Rust Implementation

`src/mod_client/query.rs` (add to existing):
```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanAreaParams {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub center: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub radius: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub filters: Option<ScanFilters>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanFilters {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub r#type: Option<Vec<String>>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub name: Option<Vec<String>>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub force: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Entity {
    pub id: u64,
    pub name: String,
    pub r#type: String,
    pub position: Position,
    pub direction: u8,
    pub health: f32,
    pub max_health: f32,
    pub force: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub status: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub recipe: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub crafting_progress: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub amount: Option<u32>, // For resources
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanAreaResult {
    pub entities: Vec<Entity>,
    pub area_scanned: AreaInfo,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AreaInfo {
    pub center: Position,
    pub radius: f32,
    pub entity_count: usize,
}

impl ModClient {
    pub async fn scan_area(&self, params: ScanAreaParams) -> Result<ScanAreaResult> {
        let response = self
            .query("scan_area", serde_json::to_value(params)?)
            .await?;

        let result: ScanAreaResult = serde_json::from_value(response)?;

        Ok(result)
    }
}
```

---

## Testing

### Manual Test (Lua)

```
# In Factorio console:
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/scan_area","params":{"radius":10}}')
/c rcon.print(result)

# Expected: JSON with nearby entities
# ✅ PASS: Returns entities

# Test with filters
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"query/scan_area","params":{"radius":20,"filters":{"type":["resource"]}}}')
/c rcon.print(result)

# Expected: Only resource entities
# ✅ PASS: Filters work
```

### Integration Test (Rust)

```rust
#[tokio::test]
async fn test_scan_area_default() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let result = mod_client.scan_area(ScanAreaParams {
        center: None,  // Default to player position
        radius: None,  // Default to reach distance
        filters: None,
    }).await;

    assert!(result.is_ok());
    let scan = result.unwrap();

    assert!(scan.area_scanned.radius > 0.0);
    // Might have 0 entities if empty area, that's ok
}

#[tokio::test]
async fn test_scan_area_with_filters() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let result = mod_client.scan_area(ScanAreaParams {
        center: Some(Position { x: 0.0, y: 0.0 }),
        radius: Some(50.0),
        filters: Some(ScanFilters {
            r#type: Some(vec!["resource".to_string()]),
            name: None,
            force: None,
        }),
    }).await.unwrap();

    // All entities should be resources
    for entity in result.entities {
        assert_eq!(entity.r#type, "resource");
    }
}
```

---

## Definition of Done

- [ ] Lua handler implemented
- [ ] Returns all fields from spec
- [ ] Filters implemented and tested
- [ ] Radius validation works
- [ ] Rust data structures created
- [ ] Rust wrapper function works
- [ ] Registered with tool registry
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance < 50ms for radius 32
- [ ] Performance < 200ms for radius 100
- [ ] Handles empty areas correctly
- [ ] Handles large result sets (100+ entities)

---

## Notes

### Performance Tips
- `find_entities_filtered` is O(n) where n = entities in area
- Larger radius = more entities = slower
- Filters help reduce result set
- Consider caching for static entities

### Common Use Cases
- Find nearby resources: `{filters: {type: ["resource"]}}`
- Find buildings: `{filters: {force: "player"}}`
- Find specific entity: `{filters: {name: ["stone-furnace"]}}`

---

## References
- `TOOL_SPECIFICATION.md` - scan_area specification
- `.claude-lua.md` - Serialization patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaSurface.html#LuaSurface.find_entities_filtered
