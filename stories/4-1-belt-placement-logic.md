# Story 4-1: Implement Belt Placement Logic

## Overview
Implement intelligent belt placement algorithm to automatically connect buildings with transport belts.

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 8-10 hours
**Depends On**: 3-8 (Test Scenario: Iron Smelting), 2-4 (place_entity)
**Blocks**: 4-2 (Inserter Placement), 4-3 (Multi-Zone Planning)

---

## Description

Implement pathfinding and belt placement logic that allows the AI to automatically route transport belts between buildings to create material flow networks. This is critical for scaling beyond inserter-only connections and enables longer-distance material transport.

### Why This Matters
- Essential for connecting distant buildings
- Enables complex factory layouts (multi-zone production)
- Foundation for belt-based logistics
- Required for green science production (multi-stage chains)
- Unlocks scalable factory designs
- Critical for automated belt routing

---

## Tasks

### Algorithm Design
- [ ] Design pathfinding algorithm (A* or similar)
- [ ] Implement collision detection with existing entities
- [ ] Implement belt direction calculation
- [ ] Handle underground belt usage for crossing obstacles
- [ ] Optimize path length and efficiency

### Rust (Agent Server)
- [ ] Create BeltRouter struct
- [ ] Implement find_belt_path function
- [ ] Implement place_belt_path function
- [ ] Create BeltPath data structure
- [ ] Add belt placement validation
- [ ] Add integration tests

### Path Planning
- [ ] Calculate shortest valid path
- [ ] Avoid existing buildings
- [ ] Minimize turns (prefer straight lines)
- [ ] Use underground belts for crossings
- [ ] Calculate belt requirements (count, types)

---

## Acceptance Criteria

### Must Have
- ✅ Finds valid path between two points
- ✅ Avoids collisions with existing entities
- ✅ Places belts with correct direction
- ✅ Handles straight lines efficiently
- ✅ Handles corners and turns
- ✅ Calculates belt count accurately
- ✅ Returns placement steps for execution

### Should Have
- ✅ Uses underground belts to cross obstacles
- ✅ Optimizes path length (near-optimal)
- ✅ Minimizes turns (prefer straight sections)
- ✅ Handles multiple path options (finds best)
- ✅ Validates destination is reachable
- ✅ Works with different belt types (yellow, red, blue)

### Nice to Have
- ✅ Parallel belt routing (multiple lanes)
- ✅ Belt network optimization (merge/split)
- ✅ Balancer integration (load balancing)
- ✅ Visual path preview
- ✅ Cost estimation (materials needed)

---

## Success Criteria

**Functional**:
- Path finding works reliably
- Belts placed with correct orientation
- No collisions with existing entities
- Path connects start and end points

**Quality**:
- Paths are near-optimal length
- Reasonable number of turns
- Clean, organized code
- Comprehensive error handling

**Performance**:
- Pathfinding < 100ms for simple paths (< 50 tiles)
- Pathfinding < 500ms for complex paths (> 50 tiles)
- Handles large factories (1000+ entities)
- Memory efficient

---

## Implementation Guide

### Belt Routing Algorithm

**High-level approach**:
1. Validate start and end points (accessible, not blocked)
2. Run A* pathfinding on tile grid
3. Mark occupied tiles (buildings, existing belts)
4. Calculate path cost (distance + turns + underground sections)
5. Generate belt placement sequence with directions
6. Validate path (check each tile can place belt)
7. Return BeltPath with all placement steps

### Rust Implementation

`agent_server/src/logistics/belt_router.rs`:
```rust
use std::collections::{BinaryHeap, HashMap, HashSet};
use anyhow::{Result, bail};

pub struct BeltRouter {
    graph: Arc<Graph>,
    mod_client: Arc<ModClient>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BeltPath {
    pub start: Position,
    pub end: Position,
    pub waypoints: Vec<BeltSegment>,
    pub total_length: u32,
    pub turn_count: u32,
    pub underground_count: u32,
    pub estimated_cost: ResourceCost,
    pub valid: bool,
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BeltSegment {
    pub position: Position,
    pub direction: Direction,
    pub belt_type: String,  // "transport-belt", "underground-belt", "splitter"
    pub underground_mode: Option<String>,  // "input" or "output" for underground belts
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Direction {
    North,
    East,
    South,
    West,
}

impl Direction {
    pub fn to_game_direction(&self) -> u8 {
        match self {
            Direction::North => 0,
            Direction::East => 2,
            Direction::South => 4,
            Direction::West => 6,
        }
    }

    pub fn opposite(&self) -> Direction {
        match self {
            Direction::North => Direction::South,
            Direction::East => Direction::West,
            Direction::South => Direction::North,
            Direction::West => Direction::East,
        }
    }

    pub fn offset(&self) -> (i32, i32) {
        match self {
            Direction::North => (0, -1),
            Direction::East => (1, 0),
            Direction::South => (0, 1),
            Direction::West => (-1, 0),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
struct PathNode {
    position: (i32, i32),
    g_cost: u32,  // Cost from start
    h_cost: u32,  // Heuristic cost to end
    f_cost: u32,  // g + h
    parent: Option<(i32, i32)>,
    direction: Option<Direction>,
}

impl Ord for PathNode {
    fn cmp(&self, other: &Self) -> std::cmp::Ordering {
        // Reverse for min-heap
        other.f_cost.cmp(&self.f_cost)
    }
}

impl PartialOrd for PathNode {
    fn partial_cmp(&self, other: &Self) -> Option<std::cmp::Ordering> {
        Some(self.cmp(other))
    }
}

impl BeltRouter {
    pub fn new(graph: Arc<Graph>, mod_client: Arc<ModClient>) -> Self {
        Self { graph, mod_client }
    }

    /// Find and plan belt path between two points
    pub async fn route_belt_path(
        &self,
        start: Position,
        end: Position,
        belt_type: &str,
    ) -> Result<BeltPath> {
        // Validate start and end points
        self.validate_endpoint(&start).await?;
        self.validate_endpoint(&end).await?;

        // Get obstacle map
        let obstacles = self.get_obstacle_map(&start, &end).await?;

        // Run A* pathfinding
        let path = self.find_path(start, end, &obstacles)?;

        if path.is_empty() {
            bail!("No valid path found between {:?} and {:?}", start, end);
        }

        // Convert path to belt segments
        let waypoints = self.path_to_belt_segments(path, belt_type)?;

        // Calculate metrics
        let total_length = waypoints.len() as u32;
        let turn_count = self.count_turns(&waypoints);
        let underground_count = waypoints.iter()
            .filter(|s| s.belt_type == "underground-belt")
            .count() as u32;

        // Estimate material cost
        let estimated_cost = self.calculate_belt_cost(&waypoints);

        // Validate path can be built
        let (valid, warnings) = self.validate_belt_path(&waypoints).await?;

        Ok(BeltPath {
            start,
            end,
            waypoints,
            total_length,
            turn_count,
            underground_count,
            estimated_cost,
            valid,
            warnings,
        })
    }

    /// A* pathfinding algorithm
    fn find_path(
        &self,
        start: Position,
        end: Position,
        obstacles: &HashSet<(i32, i32)>,
    ) -> Result<Vec<(i32, i32)>> {
        let start_tile = (start.x.round() as i32, start.y.round() as i32);
        let end_tile = (end.x.round() as i32, end.y.round() as i32);

        let mut open_set = BinaryHeap::new();
        let mut closed_set = HashSet::new();
        let mut came_from: HashMap<(i32, i32), (i32, i32)> = HashMap::new();
        let mut g_score: HashMap<(i32, i32), u32> = HashMap::new();

        // Start node
        let h_cost = self.heuristic(start_tile, end_tile);
        open_set.push(PathNode {
            position: start_tile,
            g_cost: 0,
            h_cost,
            f_cost: h_cost,
            parent: None,
            direction: None,
        });
        g_score.insert(start_tile, 0);

        while let Some(current) = open_set.pop() {
            if current.position == end_tile {
                // Reconstruct path
                return Ok(self.reconstruct_path(came_from, current.position));
            }

            if closed_set.contains(&current.position) {
                continue;
            }
            closed_set.insert(current.position);

            // Check all neighbors
            for direction in &[Direction::North, Direction::East, Direction::South, Direction::West] {
                let offset = direction.offset();
                let neighbor = (
                    current.position.0 + offset.0,
                    current.position.1 + offset.1,
                );

                // Skip if obstacle
                if obstacles.contains(&neighbor) {
                    continue;
                }

                // Calculate cost
                let turn_cost = if let Some(current_dir) = current.direction {
                    if current_dir != *direction { 2 } else { 0 }
                } else {
                    0
                };

                let tentative_g = current.g_cost + 1 + turn_cost;

                if tentative_g < *g_score.get(&neighbor).unwrap_or(&u32::MAX) {
                    came_from.insert(neighbor, current.position);
                    g_score.insert(neighbor, tentative_g);

                    let h_cost = self.heuristic(neighbor, end_tile);
                    open_set.push(PathNode {
                        position: neighbor,
                        g_cost: tentative_g,
                        h_cost,
                        f_cost: tentative_g + h_cost,
                        parent: Some(current.position),
                        direction: Some(*direction),
                    });
                }
            }
        }

        bail!("No path found")
    }

    /// Manhattan distance heuristic
    fn heuristic(&self, a: (i32, i32), b: (i32, i32)) -> u32 {
        ((a.0 - b.0).abs() + (a.1 - b.1).abs()) as u32
    }

    /// Reconstruct path from came_from map
    fn reconstruct_path(
        &self,
        came_from: HashMap<(i32, i32), (i32, i32)>,
        end: (i32, i32),
    ) -> Vec<(i32, i32)> {
        let mut path = vec![end];
        let mut current = end;

        while let Some(&parent) = came_from.get(&current) {
            path.push(parent);
            current = parent;
        }

        path.reverse();
        path
    }

    /// Convert tile path to belt segments with directions
    fn path_to_belt_segments(
        &self,
        path: Vec<(i32, i32)>,
        belt_type: &str,
    ) -> Result<Vec<BeltSegment>> {
        let mut segments = Vec::new();

        for i in 0..path.len() {
            let current = path[i];

            // Determine belt direction (where it's going)
            let direction = if i < path.len() - 1 {
                let next = path[i + 1];
                let dx = next.0 - current.0;
                let dy = next.1 - current.1;

                if dx > 0 {
                    Direction::East
                } else if dx < 0 {
                    Direction::West
                } else if dy > 0 {
                    Direction::South
                } else {
                    Direction::North
                }
            } else {
                // Last segment, use same direction as previous
                if let Some(last) = segments.last() {
                    last.direction
                } else {
                    Direction::East  // Default
                }
            };

            segments.push(BeltSegment {
                position: Position {
                    x: current.0 as f64,
                    y: current.1 as f64,
                },
                direction,
                belt_type: belt_type.to_string(),
                underground_mode: None,
            });
        }

        Ok(segments)
    }

    /// Get obstacle map for pathfinding
    async fn get_obstacle_map(
        &self,
        start: &Position,
        end: &Position,
    ) -> Result<HashSet<(i32, i32)>> {
        let mut obstacles = HashSet::new();

        // Calculate search area (bounding box + margin)
        let min_x = start.x.min(end.x) - 10.0;
        let max_x = start.x.max(end.x) + 10.0;
        let min_y = start.y.min(end.y) - 10.0;
        let max_y = start.y.max(end.y) + 10.0;

        let center = Position {
            x: (min_x + max_x) / 2.0,
            y: (min_y + max_y) / 2.0,
        };
        let radius = ((max_x - min_x).powi(2) + (max_y - min_y).powi(2)).sqrt() / 2.0;

        // Scan for entities
        let scan = self.mod_client.scan_area(ScanAreaParams {
            center: Some(center),
            radius: Some(radius as f32),
            filters: None,
        }).await?;

        // Mark tiles occupied by buildings
        for entity in scan.entities {
            // Buildings block belts (except inserters and power poles)
            if entity.r#type != "inserter" && entity.r#type != "electric-pole" {
                let tile = (entity.position.x.round() as i32, entity.position.y.round() as i32);
                obstacles.insert(tile);
            }
        }

        Ok(obstacles)
    }

    /// Validate endpoint is accessible
    async fn validate_endpoint(&self, pos: &Position) -> Result<()> {
        // Check not on top of building
        let scan = self.mod_client.scan_area(ScanAreaParams {
            center: Some(*pos),
            radius: Some(1.0),
            filters: None,
        }).await?;

        for entity in scan.entities {
            if entity.r#type != "inserter" && entity.r#type != "electric-pole" {
                let dist = ((entity.position.x - pos.x).powi(2) +
                           (entity.position.y - pos.y).powi(2)).sqrt();
                if dist < 1.0 {
                    bail!("Endpoint blocked by entity: {} at {:?}", entity.name, entity.position);
                }
            }
        }

        Ok(())
    }

    /// Count direction changes in path
    fn count_turns(&self, segments: &[BeltSegment]) -> u32 {
        let mut turns = 0;
        for i in 1..segments.len() {
            if segments[i].direction != segments[i - 1].direction {
                turns += 1;
            }
        }
        turns
    }

    /// Calculate material cost for belt path
    fn calculate_belt_cost(&self, segments: &[BeltSegment]) -> ResourceCost {
        let mut items = HashMap::new();

        for segment in segments {
            *items.entry(segment.belt_type.clone()).or_insert(0) += 1;
        }

        ResourceCost {
            items,
            time: segments.len() as f64 * 0.5,  // Rough estimate
        }
    }

    /// Validate belt path can be placed
    async fn validate_belt_path(
        &self,
        segments: &[BeltSegment],
    ) -> Result<(bool, Vec<String>)> {
        let mut warnings = Vec::new();
        let mut valid = true;

        // Check each segment can be placed
        for (i, segment) in segments.iter().enumerate() {
            // Query can_place for this tile
            // (Would use check_can_place tool here)

            // Check player has materials
            // (Would check inventory here)
        }

        if segments.len() > 100 {
            warnings.push(format!("Very long belt path ({} segments)", segments.len()));
        }

        Ok((valid, warnings))
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResourceCost {
    pub items: HashMap<String, u32>,
    pub time: f64,
}
```

### Tool Integration

`agent_server/src/tools/logistics.rs`:
```rust
/// Route belt path between two points
pub async fn tool_route_belt_path(params: serde_json::Value) -> Result<serde_json::Value> {
    let start: Position = serde_json::from_value(params["start"].clone())?;
    let end: Position = serde_json::from_value(params["end"].clone())?;
    let belt_type = params["belt_type"].as_str().unwrap_or("transport-belt");

    let belt_router = get_belt_router();
    let path = belt_router.route_belt_path(start, end, belt_type).await?;

    Ok(serde_json::to_value(path)?)
}

/// Execute belt placement (place all segments)
pub async fn tool_place_belt_path(params: serde_json::Value) -> Result<serde_json::Value> {
    let path: BeltPath = serde_json::from_value(params["path"].clone())?;

    let mut placed = 0;
    let mut failed = Vec::new();

    for segment in &path.waypoints {
        let result = place_entity_with_direction(
            &segment.belt_type,
            segment.position,
            segment.direction.to_game_direction(),
        ).await;

        match result {
            Ok(_) => placed += 1,
            Err(e) => failed.push(format!("Failed at {:?}: {}", segment.position, e)),
        }
    }

    Ok(serde_json::json!({
        "success": failed.is_empty(),
        "placed": placed,
        "failed": failed.len(),
        "errors": failed,
    }))
}
```

---

## Testing

### Unit Tests

`agent_server/tests/belt_router_test.rs`:
```rust
#[tokio::test]
async fn test_find_straight_path() {
    let router = create_test_router().await;

    let start = Position { x: 0.0, y: 0.0 };
    let end = Position { x: 10.0, y: 0.0 };

    let path = router.route_belt_path(start, end, "transport-belt").await.unwrap();

    assert!(path.valid);
    assert_eq!(path.waypoints.len(), 11);  // 11 tiles
    assert_eq!(path.turn_count, 0);  // Straight line
    assert!(path.waypoints.iter().all(|s| s.direction == Direction::East));
}

#[tokio::test]
async fn test_path_with_obstacle() {
    let router = create_test_router().await;

    // Place obstacle at (5, 0)
    place_test_obstacle(Position { x: 5.0, y: 0.0 }).await;

    let start = Position { x: 0.0, y: 0.0 };
    let end = Position { x: 10.0, y: 0.0 };

    let path = router.route_belt_path(start, end, "transport-belt").await.unwrap();

    assert!(path.valid);
    assert!(path.waypoints.len() > 11);  // Longer path (detour)
    assert!(path.turn_count >= 2);  // Must turn around obstacle
}

#[tokio::test]
async fn test_no_path_possible() {
    let router = create_test_router().await;

    // Surround endpoint with obstacles
    block_area(Position { x: 10.0, y: 0.0 }, 2.0).await;

    let start = Position { x: 0.0, y: 0.0 };
    let end = Position { x: 10.0, y: 0.0 };

    let result = router.route_belt_path(start, end, "transport-belt").await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("No valid path"));
}

#[tokio::test]
async fn test_optimize_path_length() {
    let router = create_test_router().await;

    let start = Position { x: 0.0, y: 0.0 };
    let end = Position { x: 10.0, y: 10.0 };

    let path = router.route_belt_path(start, end, "transport-belt").await.unwrap();

    // Diagonal path should be ~20 tiles (Manhattan distance)
    assert!(path.waypoints.len() <= 22);  // Allow small overhead
}
```

### Integration Test

```rust
#[tokio::test]
async fn test_belt_path_execution() {
    let agent = create_test_agent().await;

    // Place furnace and chest
    let furnace_pos = Position { x: 5.0, y: 5.0 };
    let chest_pos = Position { x: 15.0, y: 5.0 };

    agent.mod_client.place_entity(PlaceEntityParams {
        name: "stone-furnace".to_string(),
        position: furnace_pos,
        direction: Some(0),
    }).await.unwrap();

    agent.mod_client.place_entity(PlaceEntityParams {
        name: "wooden-chest".to_string(),
        position: chest_pos,
        direction: Some(0),
    }).await.unwrap();

    // Route belt between them
    let belt_router = BeltRouter::new(agent.graph.clone(), agent.mod_client.clone());
    let path = belt_router.route_belt_path(
        Position { x: 6.0, y: 5.0 },  // Next to furnace
        Position { x: 14.0, y: 5.0 },  // Next to chest
        "transport-belt"
    ).await.unwrap();

    assert!(path.valid);
    assert_eq!(path.waypoints.len(), 9);  // 8 tiles between

    // Place belt path
    let result = execute_belt_placement(&path, &agent.mod_client).await;

    assert!(result.success);
    assert_eq!(result.placed, 9);
}
```

---

## Definition of Done

- [ ] BeltRouter implementation complete
- [ ] A* pathfinding working
- [ ] Obstacle detection working
- [ ] Belt direction calculation correct
- [ ] Path validation implemented
- [ ] Unit tests passing
- [ ] Integration tests passing
- [ ] Performance acceptable (< 100ms simple paths)
- [ ] Handles obstacles correctly
- [ ] Handles no-path case gracefully
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Belt Placement Rules
- **Direction**: Belt points toward next tile in path
- **Spacing**: One belt per tile
- **Turns**: Belts naturally curve at corners
- **Underground**: Max 4 tiles underground (yellow belts)
- **Collision**: Can't place on buildings (except inserters/poles)

### Pathfinding Optimizations
- **Heuristic**: Manhattan distance (admissible for grid)
- **Turn cost**: Add penalty for direction changes
- **Caching**: Cache obstacle maps for repeated queries
- **Early exit**: Stop when end reached
- **Pruning**: Ignore clearly suboptimal paths

### Edge Cases
- Start and end same location
- Start or end blocked
- No valid path exists
- Path crosses own trail
- Very long paths (> 100 tiles)
- Diagonal paths

### Future Enhancements
- Underground belt usage (crossing obstacles)
- Splitter integration (branching paths)
- Balancer insertion (lane balancing)
- Belt type selection (yellow/red/blue)
- Multiple parallel lanes
- Cost-based routing (prefer cheaper paths)

### Common Use Cases
- Connect furnace to chest
- Connect assemblers in chain
- Connect zones with main bus
- Route around obstacles
- Create belt networks

---

## References
- `TOOL_SPECIFICATION.md` - Belt and logistics tools
- `2-4-place-entity-action.md` - Entity placement
- `ARCHITECTURE.md` - Logistics system design
- Factorio Wiki: https://wiki.factorio.com/Transport_belts
- A* Algorithm: https://en.wikipedia.org/wiki/A*_search_algorithm
