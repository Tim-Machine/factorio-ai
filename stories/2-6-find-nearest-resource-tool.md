# Story 2-6: Implement find_nearest_resource Tool

## Overview
Implement the `find_nearest_resource` query tool to locate the nearest resource patch of a specific type.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 4-5 hours
**Depends On**: 2-1 (scan_area)
**Blocks**: 3-1 (Zone Management)

---

## Description

Implement the `find_nearest_resource` query tool that allows the AI to locate resource patches (iron ore, copper ore, coal, stone, crude oil) for mining operations. This is essential for resource discovery and planning mining operations.

### Why This Matters
- AI must find resources to mine them
- Critical for bootstrapping (no resources = no progress)
- Tests search algorithms across large areas
- Foundation for resource management
- Enables autonomous expansion

---

## Tasks

### Lua (Mod)
- [ ] Implement find_nearest_resource handler in `api/query.lua`
- [ ] Search for resource patches in expanding radius
- [ ] Calculate patch properties (size, amount, richness)
- [ ] Check if patch is explored
- [ ] Check if patch is occupied by buildings
- [ ] Return patch center and bounding box
- [ ] Support filtering by minimum amount

### Rust (Agent Server)
- [ ] Create FindNearestResourceParams struct
- [ ] Create FindNearestResourceResult struct
- [ ] Implement wrapper function
- [ ] Add to tool registry
- [ ] Add integration tests

---

## Acceptance Criteria

### Must Have
- ✅ Returns nearest patch matching criteria
- ✅ Returns `found: false` if no patches within max_distance
- ✅ Distance calculation is accurate
- ✅ Total amount is sum of all resource tiles
- ✅ Bounding box correctly encompasses patch
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Richness categorization (low/medium/high/very-high)
- ✅ Explored flag indicates if area revealed
- ✅ Occupied flag true if buildings overlap
- ✅ Can search unexplored areas if requested

### Nice to Have
- ✅ Returns multiple nearby patches
- ✅ Estimates mining time
- ✅ Returns patch "quality score"

---

## Success Criteria

**Functional**:
- Finds nearest patches correctly
- Distance calculations accurate
- Patch properties calculated correctly
- Explored/occupied detection works

**Quality**:
- Search algorithm is efficient
- No infinite loops
- Handles edge cases gracefully

**Performance**:
- Search completes in < 100ms for max_distance 500
- Expanding radius search is efficient
- No lag spikes

---

## Implementation Guide

### Lua Implementation

`api/query.lua`:
```lua
local query = {}
local util = require("lib.util")

function query.find_nearest_resource(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Validate parameters
    if not params.resource_type then
        return {success = false, error = "InvalidParameters", message = "Missing resource_type"}
    end

    local resource_type = params.resource_type
    local origin = params.origin or {x = player.position.x, y = player.position.y}
    local max_distance = params.max_distance or 500
    local min_amount = params.min_amount or 1000
    local unexplored_ok = params.unexplored_ok or false

    local surface = player.surface

    -- Search in expanding circles
    local search_radius = 10
    local best_patch = nil
    local best_distance = math.huge

    while search_radius <= max_distance do
        -- Find resource entities in this ring
        local resources = surface.find_entities_filtered{
            position = origin,
            radius = search_radius,
            name = resource_type,
            type = "resource"
        }

        -- Group resources into patches (connected tiles)
        local patches = util.group_resources_into_patches(resources)

        for _, patch in ipairs(patches) do
            -- Calculate patch properties
            local total_amount = 0
            local tile_count = #patch.tiles
            local center = {x = 0, y = 0}
            local min_x, max_x = math.huge, -math.huge
            local min_y, max_y = math.huge, -math.huge

            for _, resource in ipairs(patch.tiles) do
                total_amount = total_amount + resource.amount
                center.x = center.x + resource.position.x
                center.y = center.y + resource.position.y

                min_x = math.min(min_x, resource.position.x)
                max_x = math.max(max_x, resource.position.x)
                min_y = math.min(min_y, resource.position.y)
                max_y = math.max(max_y, resource.position.y)
            end

            center.x = center.x / tile_count
            center.y = center.y / tile_count

            -- Check if meets minimum amount
            if total_amount >= min_amount then
                -- Check if explored
                local is_explored = surface.is_chunk_charted(
                    player.force,
                    {math.floor(center.x / 32), math.floor(center.y / 32)}
                )

                if is_explored or unexplored_ok then
                    -- Check if occupied by buildings
                    local buildings = surface.find_entities_filtered{
                        area = {
                            {min_x, min_y},
                            {max_x, max_y}
                        },
                        type = {"mining-drill", "furnace", "assembling-machine"}
                    }
                    local is_occupied = #buildings > 0

                    -- Calculate distance from origin
                    local distance = util.calculate_distance(origin, center)

                    if distance < best_distance then
                        best_distance = distance
                        best_patch = {
                            center = center,
                            distance = distance,
                            total_amount = total_amount,
                            tile_count = tile_count,
                            richness = util.calculate_richness(total_amount / tile_count),
                            bounding_box = {
                                left_top = {x = min_x, y = min_y},
                                right_bottom = {x = max_x, y = max_y}
                            },
                            explored = is_explored,
                            occupied = is_occupied
                        }
                    end
                end
            end
        end

        -- If we found a patch in this ring, return it
        if best_patch then
            break
        end

        -- Expand search radius
        search_radius = search_radius + 50
    end

    if not best_patch then
        return {
            success = true,
            result = {
                found = false,
                resource_type = resource_type,
                max_distance_searched = search_radius
            }
        }
    end

    return {
        success = true,
        result = {
            found = true,
            resource_type = resource_type,
            patch = best_patch
        }
    }
end

return query
```

### Utility Functions

`lib/util.lua`:
```lua
-- Group nearby resources into patches using flood fill
function util.group_resources_into_patches(resources)
    local patches = {}
    local visited = {}

    local function get_key(pos)
        return pos.x .. "," .. pos.y
    end

    for _, resource in ipairs(resources) do
        local key = get_key(resource.position)
        if not visited[key] then
            -- Start new patch with flood fill
            local patch = {tiles = {}}
            local queue = {resource}
            visited[key] = true

            while #queue > 0 do
                local current = table.remove(queue, 1)
                table.insert(patch.tiles, current)

                -- Find adjacent resource tiles
                for _, neighbor in ipairs(resources) do
                    local nkey = get_key(neighbor.position)
                    if not visited[nkey] then
                        local dist = util.calculate_distance(current.position, neighbor.position)
                        if dist < 2.0 then  -- Adjacent tiles
                            visited[nkey] = true
                            table.insert(queue, neighbor)
                        end
                    end
                end
            end

            table.insert(patches, patch)
        end
    end

    return patches
end

-- Calculate richness category
function util.calculate_richness(amount_per_tile)
    if amount_per_tile < 500 then
        return "low"
    elseif amount_per_tile < 2000 then
        return "medium"
    elseif amount_per_tile < 5000 then
        return "high"
    else
        return "very-high"
    end
end

return util
```

### Rust Implementation

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindNearestResourceParams {
    pub resource_type: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub origin: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub max_distance: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub min_amount: Option<u32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub unexplored_ok: Option<bool>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindNearestResourceResult {
    pub found: bool,
    pub resource_type: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub patch: Option<ResourcePatch>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResourcePatch {
    pub center: Position,
    pub distance: f32,
    pub total_amount: u32,
    pub tile_count: u32,
    pub richness: String,
    pub bounding_box: BoundingBox,
    pub explored: bool,
    pub occupied: bool,
}

impl ModClient {
    pub async fn find_nearest_resource(&self, params: FindNearestResourceParams) -> Result<FindNearestResourceResult> {
        let response = self
            .query("find_nearest_resource", serde_json::to_value(params)?)
            .await?;

        let result: FindNearestResourceResult = serde_json::from_value(response)?;
        Ok(result)
    }
}
```

---

## Testing

### Manual Test

```
# In Factorio:
# Find nearest iron ore
/c remote.call("ai_agent", "execute", '{"endpoint":"query/find_nearest_resource","params":{"resource_type":"iron-ore"}}')

# Expected: Returns nearest iron ore patch
# ✅ PASS: Patch found with center, distance, amount

# Find copper ore with minimum amount
/c remote.call("ai_agent", "execute", '{"endpoint":"query/find_nearest_resource","params":{"resource_type":"copper-ore","min_amount":5000}}')

# Expected: Returns only patches with 5000+ ore
# ✅ PASS: Finds large patch or returns not found

# Find coal far from spawn
/c remote.call("ai_agent", "execute", '{"endpoint":"query/find_nearest_resource","params":{"resource_type":"coal","max_distance":1000}}')

# Expected: Searches up to 1000 tiles
# ✅ PASS: Finds coal or returns not found
```

### Integration Test

```rust
#[tokio::test]
async fn test_find_iron_ore() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    let result = mod_client.find_nearest_resource(FindNearestResourceParams {
        resource_type: "iron-ore".to_string(),
        origin: None,
        max_distance: Some(500.0),
        min_amount: Some(1000),
        unexplored_ok: Some(false),
    }).await;

    assert!(result.is_ok());
    let find_result = result.unwrap();

    // In a normal game, should find iron ore near spawn
    if find_result.found {
        let patch = find_result.patch.unwrap();
        assert!(patch.distance < 500.0);
        assert!(patch.total_amount >= 1000);
        assert!(patch.tile_count > 0);
        assert!(patch.explored);
    }
}
```

---

## Definition of Done

- [ ] Lua handler validates parameters
- [ ] Search algorithm works efficiently
- [ ] Patch grouping (flood fill) works
- [ ] Patch properties calculated correctly
- [ ] Distance calculations accurate
- [ ] Explored/occupied detection works
- [ ] Richness categorization works
- [ ] Error handling is comprehensive
- [ ] Rust wrapper works correctly
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance is acceptable (< 100ms)
- [ ] Code follows guidelines

---

## Notes

### Resource Types
- **iron-ore**: Orange patches, essential for most items
- **copper-ore**: Red patches, needed for circuits/cables
- **coal**: Black patches, fuel and plastic
- **stone**: Grey patches, needed for rails/concrete
- **crude-oil**: Blue wells, requires pumpjacks
- **uranium-ore**: Green patches, late game, radioactive

### Patch Detection
- Resources are individual tile entities
- Need to group adjacent tiles into "patches"
- Use flood fill algorithm
- Tiles within 2 tile distance = same patch

### Richness Calculation
- Amount per tile varies (spawner settings)
- Default starter patches: 200-400k total
- Far patches can have 1M+ ore
- Richness affects mining time

### Explored vs Unexplored
- Chunks are 32x32 tiles
- Use surface.is_chunk_charted()
- Unexplored areas have no vision
- Setting unexplored_ok=true searches fog of war

### Edge Cases
- No patches within max_distance
- All patches below min_amount
- All patches occupied by buildings
- Searching in water (no land patches)

---

## References
- `TOOL_SPECIFICATION.md` - find_nearest_resource specification
- `.claude-lua.md` - Search algorithm patterns
- `.claude-rust.md` - Result handling patterns
- Factorio API: https://lua-api.factorio.com/latest/LuaSurface.html#LuaSurface.find_entities_filtered
