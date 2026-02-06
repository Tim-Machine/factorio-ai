# Story 3-1: Implement Zone Management (Graph)

## Overview
Implement zone management system in Neo4j for organizing buildings into logical production areas.

**Phase**: 3 - First Production Chain
**Estimated Effort**: 8-10 hours
**Depends On**: 2-9 (Basic Graph Sync)
**Blocks**: 3-2 (trace_production_chain)

---

## Description

Implement a zone management system that allows the AI to organize buildings into logical zones (e.g., "Iron Smelting", "Copper Production", "Green Science"). Zones are graph nodes that contain buildings and enable spatial and logical organization of the factory.

### Why This Matters
- AI needs to organize factory into manageable sections
- Enables spatial reasoning (where is X produced?)
- Foundation for production chain analysis
- Allows zone-specific optimization
- Critical for scaling to large factories

---

## Tasks

### Neo4j Schema
- [ ] Design Zone node structure
- [ ] Design LOCATED_IN relationship
- [ ] Design SUPPLIES relationship between zones
- [ ] Create indexes for zone queries

### Rust (Agent Server)
- [ ] Implement Zone creation
- [ ] Implement Zone assignment for buildings
- [ ] Implement Zone queries (get all buildings in zone)
- [ ] Implement Zone relationship tracking
- [ ] Add zone tools to tool registry

### Graph Tools
- [ ] create_zone tool
- [ ] assign_building_to_zone tool
- [ ] get_zone_buildings tool
- [ ] list_zones tool
- [ ] get_zone_info tool

---

## Acceptance Criteria

### Must Have
- ✅ Zone nodes can be created
- ✅ Buildings can be assigned to zones
- ✅ LOCATED_IN relationships established
- ✅ Can query all buildings in a zone
- ✅ Can list all zones
- ✅ Zone has bounding box (spatial extent)
- ✅ Response matches NEO4J_SCHEMA.md

### Should Have
- ✅ Zones have purpose/type (smelting, assembly, science)
- ✅ Inter-zone relationships (Zone A supplies Zone B)
- ✅ Zone statistics (building count, production rate)
- ✅ Buildings can change zones

### Nice to Have
- ✅ Auto-suggest zone assignments based on proximity
- ✅ Zone visualization data (color, icon)
- ✅ Zone efficiency metrics

---

## Success Criteria

**Functional**:
- Zones accurately represent factory organization
- Building assignments work correctly
- Zone queries are fast and accurate
- Relationships maintained correctly

**Quality**:
- Clean schema design
- No orphaned relationships
- Idempotent operations
- Clear error messages

**Performance**:
- Create zone < 30ms
- Assign building < 20ms
- Query zone buildings < 50ms
- List zones < 40ms

---

## Implementation Guide

### Neo4j Schema

From `NEO4J_SCHEMA.md`:
```cypher
// Zone Node
(:Zone {
    id: STRING,              // Generated ID (e.g., "zone-iron-smelting-1")
    name: STRING,            // Human-readable name (e.g., "Iron Smelting")
    purpose: STRING,         // Zone type (smelting, assembly, science, logistics)
    created_at: INTEGER,     // Game tick
    updated_at: INTEGER,     // Game tick
    bounds_min_x: FLOAT,     // Bounding box
    bounds_min_y: FLOAT,
    bounds_max_x: FLOAT,
    bounds_max_y: FLOAT,
    building_count: INTEGER, // Cached count
    active: BOOLEAN          // Whether zone is active
})

// Building belongs to Zone
(:Building)-[:LOCATED_IN]->(:Zone)

// Zone supplies another Zone
(:Zone)-[:SUPPLIES {
    item: STRING,            // What item flows between zones
    rate: FLOAT              // Items per second
}]->(:Zone)

// Create indexes
CREATE INDEX zone_id IF NOT EXISTS FOR (z:Zone) ON (z.id);
CREATE INDEX zone_name IF NOT EXISTS FOR (z:Zone) ON (z.name);
CREATE INDEX zone_purpose IF NOT EXISTS FOR (z:Zone) ON (z.purpose);
```

### Rust Implementation

`agent_server/src/graph/zones.rs`:
```rust
use neo4rs::{Graph, Query};
use anyhow::Result;
use uuid::Uuid;

pub struct ZoneManager {
    graph: Graph,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Zone {
    pub id: String,
    pub name: String,
    pub purpose: String,
    pub created_at: i64,
    pub updated_at: i64,
    pub bounds: BoundingBox,
    pub building_count: i64,
    pub active: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BoundingBox {
    pub min_x: f64,
    pub min_y: f64,
    pub max_x: f64,
    pub max_y: f64,
}

impl ZoneManager {
    pub fn new(graph: Graph) -> Self {
        Self { graph }
    }

    /// Create a new zone
    pub async fn create_zone(&self, params: CreateZoneParams) -> Result<Zone> {
        let zone_id = format!("zone-{}", Uuid::new_v4());
        let now = chrono::Utc::now().timestamp();

        let query = Query::new(
            r#"
            CREATE (z:Zone {
                id: $id,
                name: $name,
                purpose: $purpose,
                created_at: $created_at,
                updated_at: $updated_at,
                bounds_min_x: $bounds_min_x,
                bounds_min_y: $bounds_min_y,
                bounds_max_x: $bounds_max_x,
                bounds_max_y: $bounds_max_y,
                building_count: 0,
                active: true
            })
            RETURN z
            "#
        )
        .param("id", zone_id.clone())
        .param("name", params.name.clone())
        .param("purpose", params.purpose.clone())
        .param("created_at", now)
        .param("updated_at", now)
        .param("bounds_min_x", params.bounds.min_x)
        .param("bounds_min_y", params.bounds.min_y)
        .param("bounds_max_x", params.bounds.max_x)
        .param("bounds_max_y", params.bounds.max_y);

        self.graph.run(query).await?;

        Ok(Zone {
            id: zone_id,
            name: params.name,
            purpose: params.purpose,
            created_at: now,
            updated_at: now,
            bounds: params.bounds,
            building_count: 0,
            active: true,
        })
    }

    /// Assign a building to a zone
    pub async fn assign_building_to_zone(&self, building_id: u64, zone_id: &str) -> Result<()> {
        // Remove existing LOCATED_IN relationships
        let query = Query::new(
            r#"
            MATCH (b:Building {id: $building_id})-[r:LOCATED_IN]->()
            DELETE r
            "#
        )
        .param("building_id", building_id as i64);
        self.graph.run(query).await?;

        // Create new LOCATED_IN relationship
        let query = Query::new(
            r#"
            MATCH (b:Building {id: $building_id})
            MATCH (z:Zone {id: $zone_id})
            CREATE (b)-[:LOCATED_IN]->(z)
            WITH z
            MATCH (z)<-[:LOCATED_IN]-(buildings:Building)
            SET z.building_count = count(buildings),
                z.updated_at = $now
            RETURN z
            "#
        )
        .param("building_id", building_id as i64)
        .param("zone_id", zone_id)
        .param("now", chrono::Utc::now().timestamp());

        self.graph.run(query).await?;
        Ok(())
    }

    /// Get all buildings in a zone
    pub async fn get_zone_buildings(&self, zone_id: &str) -> Result<Vec<BuildingInZone>> {
        let query = Query::new(
            r#"
            MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {id: $zone_id})
            RETURN b.id AS id,
                   b.name AS name,
                   b.type AS type,
                   b.position_x AS position_x,
                   b.position_y AS position_y,
                   b.status AS status,
                   b.recipe AS recipe
            ORDER BY b.position_x, b.position_y
            "#
        )
        .param("zone_id", zone_id);

        let mut result = self.graph.execute(query).await?;
        let mut buildings = Vec::new();

        while let Some(row) = result.next().await? {
            buildings.push(BuildingInZone {
                id: row.get::<i64>("id")? as u64,
                name: row.get("name")?,
                entity_type: row.get("type")?,
                position: Position {
                    x: row.get("position_x")?,
                    y: row.get("position_y")?,
                },
                status: row.get("status")?,
                recipe: row.get::<Option<String>>("recipe")?,
            });
        }

        Ok(buildings)
    }

    /// List all zones
    pub async fn list_zones(&self) -> Result<Vec<Zone>> {
        let query = Query::new(
            r#"
            MATCH (z:Zone)
            WHERE z.active = true
            RETURN z
            ORDER BY z.name
            "#
        );

        let mut result = self.graph.execute(query).await?;
        let mut zones = Vec::new();

        while let Some(row) = result.next().await? {
            let z: Zone = row.get("z")?;
            zones.push(z);
        }

        Ok(zones)
    }

    /// Get zone information
    pub async fn get_zone_info(&self, zone_id: &str) -> Result<Option<ZoneInfo>> {
        let query = Query::new(
            r#"
            MATCH (z:Zone {id: $zone_id})
            OPTIONAL MATCH (z)<-[:LOCATED_IN]-(b:Building)
            WITH z, count(b) AS building_count,
                 collect({type: b.type, status: b.status}) AS buildings
            RETURN z,
                   building_count,
                   buildings
            "#
        )
        .param("zone_id", zone_id);

        let mut result = self.graph.execute(query).await?;

        if let Some(row) = result.next().await? {
            let zone: Zone = row.get("z")?;
            let building_count: i64 = row.get("building_count")?;

            Ok(Some(ZoneInfo {
                zone,
                building_count: building_count as u32,
                // ... more fields
            }))
        } else {
            Ok(None)
        }
    }

    /// Update zone bounds based on buildings
    pub async fn update_zone_bounds(&self, zone_id: &str) -> Result<()> {
        let query = Query::new(
            r#"
            MATCH (z:Zone {id: $zone_id})<-[:LOCATED_IN]-(b:Building)
            WITH z,
                 min(b.position_x) AS min_x,
                 min(b.position_y) AS min_y,
                 max(b.position_x) AS max_x,
                 max(b.position_y) AS max_y
            SET z.bounds_min_x = min_x,
                z.bounds_min_y = min_y,
                z.bounds_max_x = max_x,
                z.bounds_max_y = max_y,
                z.updated_at = $now
            RETURN z
            "#
        )
        .param("zone_id", zone_id)
        .param("now", chrono::Utc::now().timestamp());

        self.graph.run(query).await?;
        Ok(())
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CreateZoneParams {
    pub name: String,
    pub purpose: String,  // smelting, assembly, science, logistics, power
    pub bounds: BoundingBox,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BuildingInZone {
    pub id: u64,
    pub name: String,
    pub entity_type: String,
    pub position: Position,
    pub status: String,
    pub recipe: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ZoneInfo {
    pub zone: Zone,
    pub building_count: u32,
    // Can add more aggregated stats
}
```

---

## Testing

### Manual Test

```cypher
// In Neo4j Browser (http://localhost:7474)

// Create a zone
CREATE (z:Zone {
    id: 'zone-iron-smelting-1',
    name: 'Iron Smelting',
    purpose: 'smelting',
    created_at: timestamp(),
    updated_at: timestamp(),
    bounds_min_x: 90.0,
    bounds_min_y: 45.0,
    bounds_max_x: 110.0,
    bounds_max_y: 55.0,
    building_count: 0,
    active: true
})
RETURN z

// Assign building to zone (assume building ID 12345 exists)
MATCH (b:Building {id: 12345})
MATCH (z:Zone {id: 'zone-iron-smelting-1'})
CREATE (b)-[:LOCATED_IN]->(z)
RETURN b, z

// Query all buildings in zone
MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {id: 'zone-iron-smelting-1'})
RETURN b

// List all zones
MATCH (z:Zone)
WHERE z.active = true
RETURN z
ORDER BY z.name
```

### Integration Test

```rust
#[tokio::test]
async fn test_create_and_assign_zone() {
    let graph = create_test_graph().await;
    let zone_mgr = ZoneManager::new(graph.clone());

    // Create zone
    let zone = zone_mgr.create_zone(CreateZoneParams {
        name: "Iron Smelting".to_string(),
        purpose: "smelting".to_string(),
        bounds: BoundingBox {
            min_x: 90.0,
            min_y: 45.0,
            max_x: 110.0,
            max_y: 55.0,
        },
    }).await.unwrap();

    assert_eq!(zone.name, "Iron Smelting");
    assert_eq!(zone.purpose, "smelting");

    // Create test building
    // ... (create building in graph)

    // Assign building to zone
    zone_mgr.assign_building_to_zone(12345, &zone.id).await.unwrap();

    // Query buildings in zone
    let buildings = zone_mgr.get_zone_buildings(&zone.id).await.unwrap();
    assert_eq!(buildings.len(), 1);
    assert_eq!(buildings[0].id, 12345);
}
```

---

## Definition of Done

- [ ] Zone schema defined in Neo4j
- [ ] Zone creation works
- [ ] Building assignment works
- [ ] Zone queries work
- [ ] Zone listing works
- [ ] Zone bounds calculated correctly
- [ ] Indexes created
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance is acceptable
- [ ] Code follows guidelines
- [ ] Documentation updated

---

## Notes

### Zone Purposes
- **smelting**: Ore → plates (furnaces + miners)
- **assembly**: Intermediate crafting (assemblers)
- **science**: Science pack production (assemblers + labs)
- **logistics**: Belt routing, storage (belts, chests)
- **power**: Power generation (boilers, steam engines)
- **mining**: Resource extraction (miners)

### Zone Assignment Strategies
- **Manual**: AI explicitly creates zones and assigns buildings
- **Automatic**: Buildings auto-assigned based on proximity
- **Hybrid**: AI creates zones, auto-assignment fills them

### Bounding Box Updates
- Initially set when zone created
- Can be updated as buildings added/removed
- Should encompass all buildings in zone
- Used for spatial queries

### Inter-Zone Relationships
- SUPPLIES relationship tracks item flow between zones
- Example: Iron Smelting SUPPLIES Iron Plates → Green Science
- Can be inferred from building connections (future)

### Edge Cases
- Zone with no buildings
- Building assigned to non-existent zone
- Building changes zones
- Overlapping zone boundaries
- Zone deletion (soft delete with active=false)

---

## References
- `NEO4J_SCHEMA.md` - Complete zone schema
- `GOAL_LIFECYCLE.md` - Zone planning strategies
- `.claude-rust.md` - Neo4j patterns
- Neo4j Docs: https://neo4j.com/docs/
