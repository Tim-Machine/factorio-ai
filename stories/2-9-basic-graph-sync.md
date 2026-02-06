# Story 2-9: Implement Basic Graph Synchronization

## Overview
Implement basic synchronization between Factorio game state and Neo4j graph database for buildings and resources.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 6-8 hours
**Depends On**: 1-2 (Neo4j Setup), 2-4 (place_entity)
**Blocks**: 3-1 (Zone Management)

---

## Description

Implement the foundation for synchronizing Factorio game state with the Neo4j graph database. This includes creating nodes for buildings, resources, and items, and establishing basic relationships. This is critical for the AI to maintain a persistent memory of the factory structure.

### Why This Matters
- AI needs persistent memory of factory layout
- Enables graph queries for production chains
- Foundation for all graph-based tools
- Allows reasoning about factory structure
- Essential for zone management and optimization

---

## Tasks

### Rust (Agent Server)
- [ ] Design basic node types (Building, ResourcePatch, Item)
- [ ] Implement sync on entity placement
- [ ] Implement sync on entity removal/mining
- [ ] Create nodes in Neo4j when buildings placed
- [ ] Create PRODUCES/CONSUMES relationships
- [ ] Update node properties when state changes
- [ ] Handle entity lifecycle (create, update, delete)
- [ ] Add sync validation (verify graph matches game)

### Lua (Mod)
- [ ] Add hooks for entity placement events
- [ ] Add hooks for entity removal events
- [ ] Notify agent server of entity changes
- [ ] Include entity details in notifications

---

## Acceptance Criteria

### Must Have
- ✅ Building nodes created when entities placed
- ✅ Building nodes deleted when entities removed
- ✅ Node properties reflect entity state
- ✅ Basic relationships created (PRODUCES, CONSUMES)
- ✅ Sync works for furnaces and assemblers
- ✅ Graph can be queried after sync

### Should Have
- ✅ ResourcePatch nodes created for ore patches
- ✅ Item nodes created for produced/consumed items
- ✅ Node IDs match entity IDs
- ✅ Position information stored accurately
- ✅ Sync is idempotent (can re-sync safely)

### Nice to Have
- ✅ Batch sync for multiple entities
- ✅ Sync validation checks
- ✅ Sync metrics (time, entities synced)

---

## Success Criteria

**Functional**:
- Graph accurately reflects game state
- Nodes created for all buildings
- Relationships established correctly
- Sync works reliably

**Quality**:
- Clean Neo4j schema (following NEO4J_SCHEMA.md)
- No duplicate nodes
- No orphaned relationships
- Idempotent operations

**Performance**:
- Sync single entity < 50ms
- Batch sync 100 entities < 500ms
- No lag during gameplay
- Efficient Cypher queries

---

## Implementation Guide

### Neo4j Schema (Basic)

From `NEO4J_SCHEMA.md`:
```cypher
// Building Node
(:Building {
    id: INTEGER,           // Entity ID from game
    name: STRING,          // Entity name (e.g., "stone-furnace")
    type: STRING,          // Entity type (e.g., "furnace")
    position_x: FLOAT,
    position_y: FLOAT,
    surface: STRING,       // Usually "nauvis"
    direction: STRING,     // north/east/south/west
    status: STRING,        // working/no-fuel/no-power/etc
    recipe: STRING,        // Current recipe (if applicable)
    created_at: INTEGER,   // Game tick
    updated_at: INTEGER    // Game tick
})

// Item Node
(:Item {
    name: STRING,          // Item name (e.g., "iron-plate")
    type: STRING           // "item" or "fluid"
})

// ResourcePatch Node
(:ResourcePatch {
    id: STRING,            // Generated ID
    resource_type: STRING, // "iron-ore", "copper-ore", etc
    center_x: FLOAT,
    center_y: FLOAT,
    total_amount: INTEGER,
    tile_count: INTEGER,
    richness: STRING       // low/medium/high/very-high
})

// Relationships
(:Building)-[:PRODUCES]->(:Item)
(:Building)-[:CONSUMES]->(:Item)
(:Building)-[:MINES_FROM]->(:ResourcePatch)
```

### Rust Implementation

`agent_server/src/graph/sync.rs`:
```rust
use neo4rs::{Graph, Query};
use anyhow::Result;

pub struct GraphSync {
    graph: Graph,
}

impl GraphSync {
    pub fn new(graph: Graph) -> Self {
        Self { graph }
    }

    /// Sync a building entity to the graph
    pub async fn sync_building(&self, entity: &EntityDetails) -> Result<()> {
        // Create or update Building node
        let query = Query::new(
            r#"
            MERGE (b:Building {id: $id})
            SET b.name = $name,
                b.type = $type,
                b.position_x = $pos_x,
                b.position_y = $pos_y,
                b.surface = $surface,
                b.direction = $direction,
                b.status = $status,
                b.recipe = $recipe,
                b.updated_at = $updated_at
            WITH b
            WHERE b.created_at IS NULL
            SET b.created_at = $created_at
            RETURN b
            "#
        )
        .param("id", entity.id as i64)
        .param("name", &entity.name)
        .param("type", &entity.entity_type)
        .param("pos_x", entity.position.x)
        .param("pos_y", entity.position.y)
        .param("surface", "nauvis")
        .param("direction", &entity.direction)
        .param("status", &entity.status)
        .param("recipe", entity.recipe.as_ref().map(|r| r.name.as_str()).unwrap_or(""))
        .param("created_at", entity.created_at.unwrap_or(0) as i64)
        .param("updated_at", entity.updated_at.unwrap_or(0) as i64);

        self.graph.run(query).await?;

        // Sync PRODUCES relationships
        if let Some(recipe) = &entity.recipe {
            for product in &recipe.products {
                self.sync_produces_relationship(entity.id, &product.name).await?;
            }
        }

        // Sync CONSUMES relationships
        if let Some(recipe) = &entity.recipe {
            for ingredient in &recipe.ingredients {
                self.sync_consumes_relationship(entity.id, &ingredient.name).await?;
            }
        }

        Ok(())
    }

    /// Create PRODUCES relationship
    async fn sync_produces_relationship(&self, building_id: u64, item_name: &str) -> Result<()> {
        // Ensure Item node exists
        let query = Query::new(
            r#"
            MERGE (i:Item {name: $item_name})
            SET i.type = 'item'
            "#
        )
        .param("item_name", item_name);
        self.graph.run(query).await?;

        // Create PRODUCES relationship
        let query = Query::new(
            r#"
            MATCH (b:Building {id: $building_id})
            MATCH (i:Item {name: $item_name})
            MERGE (b)-[r:PRODUCES]->(i)
            RETURN r
            "#
        )
        .param("building_id", building_id as i64)
        .param("item_name", item_name);

        self.graph.run(query).await?;
        Ok(())
    }

    /// Create CONSUMES relationship
    async fn sync_consumes_relationship(&self, building_id: u64, item_name: &str) -> Result<()> {
        // Ensure Item node exists
        let query = Query::new(
            r#"
            MERGE (i:Item {name: $item_name})
            SET i.type = 'item'
            "#
        )
        .param("item_name", item_name);
        self.graph.run(query).await?;

        // Create CONSUMES relationship
        let query = Query::new(
            r#"
            MATCH (b:Building {id: $building_id})
            MATCH (i:Item {name: $item_name})
            MERGE (b)-[r:CONSUMES]->(i)
            RETURN r
            "#
        )
        .param("building_id", building_id as i64)
        .param("item_name", item_name);

        self.graph.run(query).await?;
        Ok(())
    }

    /// Remove a building from the graph
    pub async fn remove_building(&self, entity_id: u64) -> Result<()> {
        let query = Query::new(
            r#"
            MATCH (b:Building {id: $id})
            DETACH DELETE b
            "#
        )
        .param("id", entity_id as i64);

        self.graph.run(query).await?;
        Ok(())
    }

    /// Sync a resource patch to the graph
    pub async fn sync_resource_patch(&self, patch: &ResourcePatch) -> Result<()> {
        let query = Query::new(
            r#"
            MERGE (r:ResourcePatch {id: $id})
            SET r.resource_type = $resource_type,
                r.center_x = $center_x,
                r.center_y = $center_y,
                r.total_amount = $total_amount,
                r.tile_count = $tile_count,
                r.richness = $richness
            RETURN r
            "#
        )
        .param("id", &patch.id)
        .param("resource_type", &patch.resource_type)
        .param("center_x", patch.center.x)
        .param("center_y", patch.center.y)
        .param("total_amount", patch.total_amount as i64)
        .param("tile_count", patch.tile_count as i64)
        .param("richness", &patch.richness);

        self.graph.run(query).await?;
        Ok(())
    }

    /// Validate graph state matches game state
    pub async fn validate_sync(&self, entities: &[EntityDetails]) -> Result<SyncValidation> {
        let mut validation = SyncValidation {
            total_entities: entities.len(),
            synced_entities: 0,
            missing_in_graph: Vec::new(),
        };

        for entity in entities {
            // Check if entity exists in graph
            let query = Query::new(
                r#"
                MATCH (b:Building {id: $id})
                RETURN b
                "#
            )
            .param("id", entity.id as i64);

            let mut result = self.graph.execute(query).await?;
            if result.next().await?.is_some() {
                validation.synced_entities += 1;
            } else {
                validation.missing_in_graph.push(entity.id);
            }
        }

        Ok(validation)
    }
}

#[derive(Debug)]
pub struct SyncValidation {
    pub total_entities: usize,
    pub synced_entities: usize,
    pub missing_in_graph: Vec<u64>,
}
```

### Agent Integration

`agent_server/src/agent/mod.rs`:
```rust
impl Agent {
    /// Handle entity placed event
    pub async fn on_entity_placed(&mut self, entity_id: u64) -> Result<()> {
        // Get entity details from mod
        let entity = self.mod_client
            .get_entity_details(GetEntityDetailsParams {
                entity_id: Some(entity_id),
                position: None,
            })
            .await?;

        // Sync to graph
        self.graph_sync.sync_building(&entity).await?;

        Ok(())
    }

    /// Handle entity removed event
    pub async fn on_entity_removed(&mut self, entity_id: u64) -> Result<()> {
        // Remove from graph
        self.graph_sync.remove_building(entity_id).await?;

        Ok(())
    }
}
```

---

## Testing

### Manual Test

```
# In Factorio:
# Place a furnace
/c game.player.insert{name="stone-furnace", count=10}
/c local furnace = game.player.surface.create_entity{name="stone-furnace", position={10,10}, force="player"}
/c game.print("Placed furnace, ID: " .. furnace.unit_number)

# Check in Neo4j Browser (http://localhost:7474)
MATCH (b:Building)
RETURN b

# Expected: Building node exists with correct properties
# ✅ PASS: Node created

# Set recipe on furnace
/c furnace.set_recipe("iron-plate")

# Trigger sync (through agent)
# Check relationships
MATCH (b:Building)-[r:PRODUCES]->(i:Item)
WHERE b.id = <furnace_id>
RETURN b, r, i

# Expected: PRODUCES relationship to iron-plate
# ✅ PASS: Relationship created

# Mine the furnace
/c furnace.destroy()

# Check graph
MATCH (b:Building {id: <furnace_id>})
RETURN b

# Expected: Node deleted
# ✅ PASS: Node removed
```

### Integration Test

```rust
#[tokio::test]
async fn test_sync_building() {
    let graph = create_test_graph().await;
    let sync = GraphSync::new(graph.clone());

    // Create test entity
    let entity = EntityDetails {
        id: 12345,
        name: "stone-furnace".to_string(),
        entity_type: "furnace".to_string(),
        position: Position { x: 10.0, y: 10.0 },
        direction: "north".to_string(),
        status: "working".to_string(),
        recipe: Some(Recipe {
            name: "iron-plate".to_string(),
            ingredients: vec![
                RecipeIngredient {
                    name: "iron-ore".to_string(),
                    item_type: "item".to_string(),
                    amount: 1,
                }
            ],
            products: vec![
                RecipeProduct {
                    name: "iron-plate".to_string(),
                    item_type: "item".to_string(),
                    amount: 1,
                    probability: 1.0,
                    amount_min: None,
                    amount_max: None,
                }
            ],
            // ... other fields
        }),
        created_at: Some(1000),
        updated_at: Some(1000),
        // ... other fields
    };

    // Sync to graph
    sync.sync_building(&entity).await.unwrap();

    // Verify node exists
    let query = Query::new("MATCH (b:Building {id: $id}) RETURN b")
        .param("id", 12345i64);
    let mut result = graph.execute(query).await.unwrap();
    assert!(result.next().await.unwrap().is_some());

    // Verify PRODUCES relationship
    let query = Query::new(
        r#"
        MATCH (b:Building {id: $id})-[:PRODUCES]->(i:Item {name: "iron-plate"})
        RETURN i
        "#
    )
    .param("id", 12345i64);
    let mut result = graph.execute(query).await.unwrap();
    assert!(result.next().await.unwrap().is_some());
}
```

---

## Definition of Done

- [ ] Building nodes created on entity placement
- [ ] Building nodes deleted on entity removal
- [ ] PRODUCES relationships created
- [ ] CONSUMES relationships created
- [ ] Item nodes created automatically
- [ ] Node properties accurate
- [ ] Sync is idempotent
- [ ] Sync validation works
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance is acceptable
- [ ] Code follows guidelines
- [ ] Documentation updated

---

## Notes

### Sync Strategy
- **Immediate sync**: Sync on every entity change (simple, real-time)
- **Batch sync**: Queue changes and sync periodically (more efficient)
- **On-demand sync**: Sync before graph queries (lazy, minimal overhead)
- For Phase 2, use immediate sync for simplicity

### Entity Lifecycle
1. **Created**: Entity placed → Create Building node
2. **Updated**: Recipe set, status changed → Update node properties
3. **Deleted**: Entity removed/mined → Delete node

### Idempotency
- MERGE instead of CREATE (prevents duplicates)
- SET updates all properties (overwrites old values)
- DETACH DELETE removes relationships automatically

### Performance Considerations
- Single entity sync: One query per node, one per relationship
- Batch sync: Combine multiple operations into single transaction
- Use parameters to prevent Cypher injection
- Index on Building.id for fast lookups

### Edge Cases
- Entity destroyed before sync completes
- Multiple entities placed simultaneously
- Recipe changed multiple times quickly
- Network failure during sync
- Graph database unavailable

### Future Enhancements
- Zone assignment during sync
- Spatial relationships (NEAR, FEEDS_INTO via belts)
- Production rate tracking
- Efficiency calculations
- Belt/inserter connection detection

---

## References
- `NEO4J_SCHEMA.md` - Complete schema specification
- `ARCHITECTURE.md` - Graph synchronization design
- `.claude-rust.md` - Neo4j patterns
- Neo4j Docs: https://neo4j.com/docs/rust-manual/current/
