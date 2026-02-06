# Story 4-2: Implement Inserter Placement Logic

## Overview
Implement intelligent inserter placement to automatically connect buildings at correct input/output positions.

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 6-8 hours
**Depends On**: 4-1 (Belt Placement), 2-4 (place_entity)
**Blocks**: 4-3 (Multi-Zone Planning), 4-9 (Test Scenario: Green Science)

---

## Description

Implement logic to automatically place inserters at correct positions and orientations to transfer items between entities (belts, machines, chests). Uses entity_info data to determine input/output positions for each entity type. Critical for automating material flow in production chains.

### Why This Matters
- Essential for automated production chains
- Enables machine-to-machine item transfer
- Foundation for complex factory automation
- Required for green science (multi-stage assembly)
- Eliminates manual inserter positioning
- Critical for scaling production

---

## Tasks

### Entity Info Database
- [ ] Load entity_info data (from game or static file)
- [ ] Parse input/output positions for each entity type
- [ ] Store in queryable database
- [ ] Handle different entity sizes (1x1, 2x2, 3x3, etc.)
- [ ] Account for entity direction/rotation

### Rust (Agent Server)
- [ ] Create InserterPlacer struct
- [ ] Implement calculate_inserter_position function
- [ ] Implement determine_inserter_type function
- [ ] Implement validate_inserter_placement function
- [ ] Add integration tests

### Placement Logic
- [ ] Calculate pickup position (from source)
- [ ] Calculate drop position (to destination)
- [ ] Determine inserter type (burner, basic, fast, stack)
- [ ] Calculate inserter rotation
- [ ] Validate placement is possible
- [ ] Handle edge cases (corners, multiple inputs)

---

## Acceptance Criteria

### Must Have
- ✅ Calculates correct inserter position for entity pairs
- ✅ Determines correct inserter direction/rotation
- ✅ Uses entity_info for input/output positions
- ✅ Works with different entity types (assemblers, furnaces, chests, belts)
- ✅ Works with different entity sizes (1x1, 2x2, 3x3)
- ✅ Validates inserter placement is valid
- ✅ Selects appropriate inserter type

### Should Have
- ✅ Handles entity rotation (buildings can face different directions)
- ✅ Optimizes inserter position (prefer closest valid position)
- ✅ Handles multiple input/output points
- ✅ Accounts for inserter reach distance
- ✅ Suggests alternate positions if blocked
- ✅ Works with belts (pickup/drop from belt lanes)

### Nice to Have
- ✅ Stack inserter selection for high throughput
- ✅ Filter inserter configuration
- ✅ Inserter capacity bonus consideration
- ✅ Long-handed inserter for wider gaps
- ✅ Bulk inserter placement (multiple at once)

---

## Success Criteria

**Functional**:
- Inserters placed at correct positions
- Inserters have correct rotation
- Items transfer successfully
- Works with all entity combinations

**Quality**:
- Clean, modular code
- Comprehensive validation
- Clear error messages
- Handles edge cases

**Performance**:
- Position calculation < 10ms
- Works with complex layouts
- Efficient database queries
- No performance regression

---

## Implementation Guide

### Entity Info Structure

From game data or static file:
```json
{
  "stone-furnace": {
    "type": "furnace",
    "size": { "width": 2, "height": 2 },
    "input_positions": [
      { "x": 0, "y": 0, "side": "north" },
      { "x": 1, "y": 0, "side": "north" },
      { "x": 0, "y": 0, "side": "west" }
    ],
    "output_positions": [
      { "x": 0, "y": 1, "side": "south" },
      { "x": 1, "y": 1, "side": "south" },
      { "x": 1, "y": 0, "side": "east" }
    ]
  },
  "assembling-machine-1": {
    "type": "assembling-machine",
    "size": { "width": 3, "height": 3 },
    "input_positions": [
      { "x": 0, "y": 0, "side": "north" },
      { "x": 1, "y": 0, "side": "north" },
      { "x": 2, "y": 0, "side": "north" }
    ],
    "output_positions": [
      { "x": 0, "y": 2, "side": "south" },
      { "x": 1, "y": 2, "side": "south" },
      { "x": 2, "y": 2, "side": "south" }
    ]
  },
  "transport-belt": {
    "type": "transport-belt",
    "size": { "width": 1, "height": 1 },
    "input_positions": [
      { "x": 0, "y": 0, "side": "any" }
    ],
    "output_positions": [
      { "x": 0, "y": 0, "side": "any" }
    ]
  }
}
```

### Rust Implementation

`agent_server/src/logistics/inserter_placer.rs`:
```rust
use std::collections::HashMap;
use anyhow::{Result, bail};

pub struct InserterPlacer {
    entity_info: Arc<EntityInfoDatabase>,
    mod_client: Arc<ModClient>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EntityInfo {
    pub entity_type: String,
    pub size: EntitySize,
    pub input_positions: Vec<IOPosition>,
    pub output_positions: Vec<IOPosition>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EntitySize {
    pub width: u32,
    pub height: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IOPosition {
    pub x: f64,
    pub y: f64,
    pub side: String,  // "north", "south", "east", "west", "any"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InserterPlacement {
    pub inserter_type: String,
    pub position: Position,
    pub direction: u8,  // Game direction (0, 2, 4, 6)
    pub pickup_from: EntityReference,
    pub drop_to: EntityReference,
    pub pickup_position: Position,
    pub drop_position: Position,
    pub valid: bool,
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EntityReference {
    pub entity_id: Option<u64>,
    pub name: String,
    pub position: Position,
    pub direction: u8,
}

impl InserterPlacer {
    pub fn new(entity_info: Arc<EntityInfoDatabase>, mod_client: Arc<ModClient>) -> Self {
        Self { entity_info, mod_client }
    }

    /// Calculate inserter placement to connect two entities
    pub async fn calculate_inserter_placement(
        &self,
        source: &EntityReference,
        destination: &EntityReference,
        inserter_type: Option<&str>,
    ) -> Result<InserterPlacement> {
        // Get entity info for source and destination
        let source_info = self.entity_info.get_entity_info(&source.name)?;
        let destination_info = self.entity_info.get_entity_info(&destination.name)?;

        // Get output positions from source
        let source_outputs = self.get_world_positions(
            &source_info.output_positions,
            source.position,
            source.direction,
        );

        // Get input positions from destination
        let dest_inputs = self.get_world_positions(
            &destination_info.input_positions,
            destination.position,
            destination.direction,
        );

        // Find best inserter position (closest valid pair)
        let (pickup_pos, drop_pos) = self.find_best_inserter_pair(
            &source_outputs,
            &dest_inputs,
        )?;

        // Calculate inserter position (between pickup and drop)
        let inserter_pos = self.calculate_inserter_position(&pickup_pos, &drop_pos)?;

        // Calculate inserter direction (facing from pickup to drop)
        let inserter_direction = self.calculate_inserter_direction(&pickup_pos, &drop_pos)?;

        // Determine inserter type if not specified
        let selected_inserter_type = if let Some(t) = inserter_type {
            t.to_string()
        } else {
            self.select_inserter_type(&pickup_pos, &drop_pos, source, destination)?
        };

        // Validate placement
        let (valid, warnings) = self.validate_inserter_placement(
            &selected_inserter_type,
            &inserter_pos,
            inserter_direction,
            &pickup_pos,
            &drop_pos,
        ).await?;

        Ok(InserterPlacement {
            inserter_type: selected_inserter_type,
            position: inserter_pos,
            direction: inserter_direction,
            pickup_from: source.clone(),
            drop_to: destination.clone(),
            pickup_position: pickup_pos,
            drop_position: drop_pos,
            valid,
            warnings,
        })
    }

    /// Transform entity-relative positions to world positions
    fn get_world_positions(
        &self,
        relative_positions: &[IOPosition],
        entity_pos: Position,
        entity_direction: u8,
    ) -> Vec<Position> {
        let mut world_positions = Vec::new();

        for rel_pos in relative_positions {
            // Rotate relative position based on entity direction
            let rotated = self.rotate_position(rel_pos.x, rel_pos.y, entity_direction);

            world_positions.push(Position {
                x: entity_pos.x + rotated.0,
                y: entity_pos.y + rotated.1,
            });
        }

        world_positions
    }

    /// Rotate position based on direction (0=north, 2=east, 4=south, 6=west)
    fn rotate_position(&self, x: f64, y: f64, direction: u8) -> (f64, f64) {
        match direction {
            0 => (x, y),           // North (no rotation)
            2 => (-y, x),          // East (90° clockwise)
            4 => (-x, -y),         // South (180°)
            6 => (y, -x),          // West (270° clockwise)
            _ => (x, y),           // Default
        }
    }

    /// Find best pickup/drop position pair (closest valid)
    fn find_best_inserter_pair(
        &self,
        source_positions: &[Position],
        dest_positions: &[Position],
    ) -> Result<(Position, Position)> {
        let mut best_pair: Option<(Position, Position, f64)> = None;

        for source_pos in source_positions {
            for dest_pos in dest_positions {
                let distance = self.distance(source_pos, dest_pos);

                // Check if distance is valid for inserter (1-3 tiles)
                if distance >= 1.0 && distance <= 3.0 {
                    if let Some((_, _, best_dist)) = best_pair {
                        if distance < best_dist {
                            best_pair = Some((*source_pos, *dest_pos, distance));
                        }
                    } else {
                        best_pair = Some((*source_pos, *dest_pos, distance));
                    }
                }
            }
        }

        if let Some((pickup, drop, _)) = best_pair {
            Ok((pickup, drop))
        } else {
            bail!("No valid inserter position found (no pickup/drop pair within reach)")
        }
    }

    /// Calculate distance between two positions
    fn distance(&self, a: &Position, b: &Position) -> f64 {
        ((a.x - b.x).powi(2) + (a.y - b.y).powi(2)).sqrt()
    }

    /// Calculate inserter position (between pickup and drop)
    fn calculate_inserter_position(
        &self,
        pickup: &Position,
        drop: &Position,
    ) -> Result<Position> {
        // Inserter must be positioned such that:
        // - Pickup position is behind inserter
        // - Drop position is in front of inserter
        // - Usually between the two positions

        let dx = drop.x - pickup.x;
        let dy = drop.y - pickup.y;

        // Inserter position closer to pickup
        let inserter_pos = Position {
            x: pickup.x + dx * 0.4,  // 40% of the way
            y: pickup.y + dy * 0.4,
        };

        Ok(inserter_pos)
    }

    /// Calculate inserter direction (facing from pickup to drop)
    fn calculate_inserter_direction(
        &self,
        pickup: &Position,
        drop: &Position,
    ) -> Result<u8> {
        let dx = drop.x - pickup.x;
        let dy = drop.y - pickup.y;

        // Determine primary direction
        if dx.abs() > dy.abs() {
            // Horizontal
            if dx > 0.0 {
                Ok(2)  // East
            } else {
                Ok(6)  // West
            }
        } else {
            // Vertical
            if dy > 0.0 {
                Ok(4)  // South
            } else {
                Ok(0)  // North
            }
        }
    }

    /// Select appropriate inserter type
    fn select_inserter_type(
        &self,
        pickup: &Position,
        drop: &Position,
        source: &EntityReference,
        destination: &EntityReference,
    ) -> Result<String> {
        let distance = self.distance(pickup, drop);

        // Use long-handed inserter for distance > 2
        if distance > 2.0 {
            return Ok("long-handed-inserter".to_string());
        }

        // Use fast inserter for high-throughput (assemblers, advanced furnaces)
        if source.name.contains("assembling-machine-2") ||
           destination.name.contains("assembling-machine-2") {
            return Ok("fast-inserter".to_string());
        }

        // Default: burner inserter (early game)
        Ok("burner-inserter".to_string())
    }

    /// Validate inserter placement
    async fn validate_inserter_placement(
        &self,
        inserter_type: &str,
        position: &Position,
        direction: u8,
        pickup: &Position,
        drop: &Position,
    ) -> Result<(bool, Vec<String>)> {
        let mut warnings = Vec::new();
        let mut valid = true;

        // Check inserter reach
        let inserter_reach = self.get_inserter_reach(inserter_type);
        let pickup_dist = self.distance(position, pickup);
        let drop_dist = self.distance(position, drop);

        if pickup_dist > inserter_reach {
            warnings.push(format!("Pickup position out of reach ({:.1} > {:.1})",
                                pickup_dist, inserter_reach));
            valid = false;
        }

        if drop_dist > inserter_reach {
            warnings.push(format!("Drop position out of reach ({:.1} > {:.1})",
                                drop_dist, inserter_reach));
            valid = false;
        }

        // Check tile is not blocked
        let scan = self.mod_client.scan_area(ScanAreaParams {
            center: Some(*position),
            radius: Some(0.5),
            filters: None,
        }).await?;

        if !scan.entities.is_empty() {
            warnings.push("Position occupied by existing entity".to_string());
            valid = false;
        }

        Ok((valid, warnings))
    }

    /// Get inserter reach distance
    fn get_inserter_reach(&self, inserter_type: &str) -> f64 {
        match inserter_type {
            "burner-inserter" => 1.5,
            "inserter" => 1.5,
            "long-handed-inserter" => 2.5,
            "fast-inserter" => 1.5,
            "stack-inserter" => 1.5,
            _ => 1.5,
        }
    }

    /// Bulk placement: calculate inserters for multiple entity pairs
    pub async fn calculate_bulk_inserter_placements(
        &self,
        pairs: Vec<(EntityReference, EntityReference)>,
    ) -> Result<Vec<InserterPlacement>> {
        let mut placements = Vec::new();

        for (source, destination) in pairs {
            let placement = self.calculate_inserter_placement(
                &source,
                &destination,
                None,
            ).await?;

            placements.push(placement);
        }

        Ok(placements)
    }
}

/// Entity info database
pub struct EntityInfoDatabase {
    entities: HashMap<String, EntityInfo>,
}

impl EntityInfoDatabase {
    pub fn new() -> Self {
        let mut entities = HashMap::new();

        // Load entity info (would be from game data or JSON file)
        entities.insert("stone-furnace".to_string(), EntityInfo {
            entity_type: "furnace".to_string(),
            size: EntitySize { width: 2, height: 2 },
            input_positions: vec![
                IOPosition { x: 0.0, y: -1.0, side: "north".to_string() },
                IOPosition { x: 1.0, y: -1.0, side: "north".to_string() },
            ],
            output_positions: vec![
                IOPosition { x: 0.0, y: 2.0, side: "south".to_string() },
                IOPosition { x: 1.0, y: 2.0, side: "south".to_string() },
            ],
        });

        entities.insert("assembling-machine-1".to_string(), EntityInfo {
            entity_type: "assembling-machine".to_string(),
            size: EntitySize { width: 3, height: 3 },
            input_positions: vec![
                IOPosition { x: 0.0, y: -1.5, side: "north".to_string() },
                IOPosition { x: 1.5, y: -1.5, side: "north".to_string() },
            ],
            output_positions: vec![
                IOPosition { x: 0.0, y: 1.5, side: "south".to_string() },
                IOPosition { x: 1.5, y: 1.5, side: "south".to_string() },
            ],
        });

        // ... more entities

        Self { entities }
    }

    pub fn get_entity_info(&self, name: &str) -> Result<&EntityInfo> {
        self.entities.get(name)
            .ok_or_else(|| anyhow::anyhow!("Entity info not found: {}", name))
    }
}
```

---

## Testing

### Unit Tests

`agent_server/tests/inserter_placer_test.rs`:
```rust
#[tokio::test]
async fn test_calculate_furnace_to_chest() {
    let placer = create_test_placer().await;

    let furnace = EntityReference {
        entity_id: Some(1001),
        name: "stone-furnace".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: 0,  // North
    };

    let chest = EntityReference {
        entity_id: Some(1002),
        name: "wooden-chest".to_string(),
        position: Position { x: 5.0, y: 8.0 },
        direction: 0,
    };

    let placement = placer.calculate_inserter_placement(&furnace, &chest, None)
        .await
        .unwrap();

    assert!(placement.valid);
    assert_eq!(placement.inserter_type, "burner-inserter");
    assert_eq!(placement.direction, 4);  // South (toward chest)
    assert!(placement.position.y > furnace.position.y);
    assert!(placement.position.y < chest.position.y);
}

#[tokio::test]
async fn test_rotated_entity() {
    let placer = create_test_placer().await;

    // Furnace facing east (direction = 2)
    let furnace = EntityReference {
        entity_id: Some(1001),
        name: "stone-furnace".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: 2,  // East
    };

    let chest = EntityReference {
        entity_id: Some(1002),
        name: "wooden-chest".to_string(),
        position: Position { x: 8.0, y: 5.0 },
        direction: 0,
    };

    let placement = placer.calculate_inserter_placement(&furnace, &chest, None)
        .await
        .unwrap();

    assert!(placement.valid);
    // Output should be on east side (rotated from south)
    assert!(placement.position.x > furnace.position.x);
}

#[tokio::test]
async fn test_too_far_apart() {
    let placer = create_test_placer().await;

    let furnace = EntityReference {
        entity_id: Some(1001),
        name: "stone-furnace".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: 0,
    };

    let chest = EntityReference {
        entity_id: Some(1002),
        name: "wooden-chest".to_string(),
        position: Position { x: 15.0, y: 5.0 },  // 10 tiles away
        direction: 0,
    };

    let result = placer.calculate_inserter_placement(&furnace, &chest, None).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("No valid inserter position"));
}
```

### Integration Test

```rust
#[tokio::test]
async fn test_inserter_placement_execution() {
    let agent = create_test_agent().await;

    // Place furnace and chest
    let furnace_id = agent.place_entity("stone-furnace", Position { x: 5.0, y: 5.0 }, 0)
        .await
        .unwrap();
    let chest_id = agent.place_entity("wooden-chest", Position { x: 5.0, y: 8.0 }, 0)
        .await
        .unwrap();

    // Calculate inserter placement
    let placer = InserterPlacer::new(
        Arc::new(EntityInfoDatabase::new()),
        agent.mod_client.clone(),
    );

    let furnace_ref = EntityReference {
        entity_id: Some(furnace_id),
        name: "stone-furnace".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: 0,
    };

    let chest_ref = EntityReference {
        entity_id: Some(chest_id),
        name: "wooden-chest".to_string(),
        position: Position { x: 5.0, y: 8.0 },
        direction: 0,
    };

    let placement = placer.calculate_inserter_placement(&furnace_ref, &chest_ref, None)
        .await
        .unwrap();

    assert!(placement.valid);

    // Place inserter
    let inserter_id = agent.place_entity(
        &placement.inserter_type,
        placement.position,
        placement.direction,
    ).await.unwrap();

    assert!(inserter_id > 0);

    // Verify inserter is working (would need to add items and check transfer)
}
```

---

## Definition of Done

- [ ] InserterPlacer implementation complete
- [ ] Entity info database loaded
- [ ] Position calculation working correctly
- [ ] Direction calculation working correctly
- [ ] Entity rotation handled
- [ ] Inserter type selection working
- [ ] Validation implemented
- [ ] Unit tests passing
- [ ] Integration tests passing
- [ ] Works with all entity types
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Inserter Mechanics
- **Pickup**: Inserter picks up items from tile behind it
- **Drop**: Inserter drops items to tile in front of it
- **Reach**: Standard inserter = 1 tile, long-handed = 2 tiles
- **Rotation**: Direction determines which way inserter faces
- **Speed**: Burner (slowest) < Basic < Fast < Stack (fastest)

### Entity I/O Positions
- **Furnaces**: Input on two sides, output on opposite two
- **Assemblers**: Multiple input positions (all sides except output)
- **Chests**: All sides are I/O
- **Belts**: Items flow along belt direction
- **Miners**: Output side only

### Common Patterns
- **Machine to Belt**: Inserter picks from machine, drops on belt
- **Belt to Machine**: Inserter picks from belt, drops in machine
- **Machine to Machine**: Direct transfer (rare, usually via belt)
- **Machine to Chest**: Output buffering

### Edge Cases
- Entities too far apart (no valid inserter)
- Overlapping entity hitboxes
- Wrong entity rotation
- Blocked placement position
- Multiple I/O points (ambiguous connection)
- Belt direction vs. inserter direction mismatch

### Future Enhancements
- Filter inserter configuration (item filters)
- Stack size override
- Circuit network integration
- Inserter swinging optimization
- Multi-inserter patterns (parallel inserters)
- Smart inserter selection (based on throughput requirements)

---

## References
- `TOOL_SPECIFICATION.md` - place_entity action
- `4-1-belt-placement-logic.md` - Belt routing
- `NEO4J_SCHEMA.md` - Entity relationships
- Factorio Wiki: https://wiki.factorio.com/Inserters
- Factorio Wiki: https://wiki.factorio.com/Prototype/EntityWithOwner
