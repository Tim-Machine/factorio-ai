# Story 4-3: Implement Multi-Zone Planning

## Overview
Implement advanced production planning across multiple interconnected zones with material flow optimization.

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 10-12 hours
**Depends On**: 4-1 (Belt Placement), 4-2 (Inserter Placement), 3-1 (Zone Management)
**Blocks**: 4-5 (Bottleneck Resolution), 4-9 (Test Scenario: Green Science)

---

## Description

Implement multi-zone production planning that coordinates production across multiple specialized zones (mining, smelting, assembly, science). Handles inter-zone material flow, dependency resolution, and spatial layout optimization. Critical for complex multi-stage production chains like green science.

### Why This Matters
- Essential for complex production chains (green science = 3+ stages)
- Enables factory organization and scaling
- Coordinates production across zones
- Optimizes material flow between zones
- Foundation for large-scale factory automation
- Required for green science (iron/copper → gears/cables → science packs)

---

## Tasks

### Planning Algorithm
- [ ] Design multi-zone planning algorithm
- [ ] Implement zone dependency resolution
- [ ] Implement inter-zone material flow planning
- [ ] Calculate zone placement (spatial layout)
- [ ] Optimize zone connectivity (minimize distance)
- [ ] Handle recursive dependencies

### Rust (Agent Server)
- [ ] Create MultiZonePlanner struct
- [ ] Implement plan_multi_zone_production function
- [ ] Implement calculate_zone_dependencies function
- [ ] Implement optimize_zone_layout function
- [ ] Implement generate_inter_zone_logistics function
- [ ] Add integration tests

### Zone Coordination
- [ ] Determine optimal zone count and size
- [ ] Calculate material flow rates between zones
- [ ] Plan belt connections between zones
- [ ] Balance production rates across zones
- [ ] Handle shared resources (power, materials)

---

## Acceptance Criteria

### Must Have
- ✅ Plans production across multiple zones
- ✅ Identifies zone dependencies correctly
- ✅ Calculates inter-zone material flow
- ✅ Generates zone placement layout
- ✅ Plans belt connections between zones
- ✅ Handles 3+ tier production chains
- ✅ Validates plan completeness

### Should Have
- ✅ Optimizes zone placement (minimize transport distance)
- ✅ Balances production rates across zones
- ✅ Handles multiple consumers per producer zone
- ✅ Suggests zone sizes based on production needs
- ✅ Plans main bus architecture (optional)
- ✅ Accounts for existing zones (incremental planning)

### Nice to Have
- ✅ Visual zone layout preview
- ✅ Alternative layout options
- ✅ Zone placement constraints (keep zones separate)
- ✅ Parallel production paths
- ✅ Redundancy planning (backup production)

---

## Success Criteria

**Functional**:
- Multi-zone plans are complete and valid
- Zone dependencies resolved correctly
- Material flow balanced
- All zones properly connected

**Quality**:
- Reasonable zone layout (not chaotic)
- Efficient material routing
- Clean, maintainable code
- Comprehensive validation

**Performance**:
- Planning completes < 2 seconds for simple chains
- Planning completes < 5 seconds for complex chains
- Handles up to 10 zones
- Memory efficient

---

## Implementation Guide

### Multi-Zone Planning Algorithm

**High-level flow**:
1. Parse goal ("produce 60 green science/min")
2. Trace full production chain (all dependencies)
3. Identify zone boundaries (group by production stage)
4. Create zones: Mining → Smelting → Intermediate → Assembly
5. Calculate material flow rates between zones
6. Determine optimal zone placement (spatial layout)
7. Plan inter-zone logistics (belts, inserters)
8. Generate complete build plan for all zones
9. Validate plan completeness and feasibility

### Rust Implementation

`agent_server/src/planner/multi_zone_planner.rs`:
```rust
use std::collections::{HashMap, HashSet, VecDeque};
use anyhow::{Result, bail};

pub struct MultiZonePlanner {
    chain_tracer: Arc<ProductionChainTracer>,
    production_planner: Arc<ProductionPlanner>,
    zone_manager: Arc<ZoneManager>,
    belt_router: Arc<BeltRouter>,
    inserter_placer: Arc<InserterPlacer>,
    graph: Arc<Graph>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MultiZonePlan {
    pub goal: ProductionNeed,
    pub zones: Vec<PlannedZone>,
    pub inter_zone_flows: Vec<MaterialFlow>,
    pub zone_layout: ZoneLayout,
    pub build_plan: Vec<ZoneBuildStep>,
    pub total_zones: usize,
    pub total_machines: usize,
    pub estimated_cost: ResourceCost,
    pub estimated_time: f64,
    pub feasible: bool,
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlannedZone {
    pub zone_id: String,
    pub name: String,
    pub purpose: String,  // "mining", "smelting", "assembly", "science"
    pub location: Position,
    pub bounds: BoundingBox,
    pub machines: Vec<PlannedMachine>,
    pub inputs: Vec<ZoneInput>,
    pub outputs: Vec<ZoneOutput>,
    pub production_rate: HashMap<String, f64>,  // item -> rate
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlannedMachine {
    pub machine_type: String,
    pub recipe: Option<String>,
    pub position: Position,
    pub count: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ZoneInput {
    pub item: String,
    pub rate: f64,  // items/sec
    pub from_zone: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ZoneOutput {
    pub item: String,
    pub rate: f64,  // items/sec
    pub to_zones: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MaterialFlow {
    pub from_zone: String,
    pub to_zone: String,
    pub item: String,
    pub rate: f64,  // items/sec
    pub belt_path: Option<BeltPath>,
    pub connection_type: String,  // "belt", "inserter", "direct"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ZoneLayout {
    pub zones: Vec<ZonePlacement>,
    pub total_area: BoundingBox,
    pub layout_type: String,  // "linear", "grid", "hub", "main-bus"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ZonePlacement {
    pub zone_id: String,
    pub position: Position,
    pub bounds: BoundingBox,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ZoneBuildStep {
    pub step_id: usize,
    pub zone_id: String,
    pub action: String,  // "create_zone", "place_machines", "connect_zones"
    pub details: serde_json::Value,
    pub priority: usize,
    pub depends_on: Vec<usize>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BoundingBox {
    pub min_x: f64,
    pub min_y: f64,
    pub max_x: f64,
    pub max_y: f64,
}

impl MultiZonePlanner {
    pub fn new(
        chain_tracer: Arc<ProductionChainTracer>,
        production_planner: Arc<ProductionPlanner>,
        zone_manager: Arc<ZoneManager>,
        belt_router: Arc<BeltRouter>,
        inserter_placer: Arc<InserterPlacer>,
        graph: Arc<Graph>,
    ) -> Self {
        Self {
            chain_tracer,
            production_planner,
            zone_manager,
            belt_router,
            inserter_placer,
            graph,
        }
    }

    /// Plan multi-zone production for complex goal
    pub async fn plan_multi_zone_production(
        &self,
        goal: ProductionNeed,
    ) -> Result<MultiZonePlan> {
        println!("Planning multi-zone production for: {} @ {}/sec",
                 goal.item, goal.rate);

        // Step 1: Trace full production chain
        let chain = self.chain_tracer.trace_production_chain(&goal.item, Some(20)).await?;

        // Step 2: Identify zone boundaries (group production stages)
        let zone_groups = self.identify_zone_groups(&chain)?;

        // Step 3: Create planned zones
        let mut planned_zones = Vec::new();
        for (purpose, items) in zone_groups {
            let zone = self.plan_zone(&purpose, &items, &goal, &chain).await?;
            planned_zones.push(zone);
        }

        // Step 4: Calculate inter-zone material flows
        let flows = self.calculate_inter_zone_flows(&planned_zones)?;

        // Step 5: Optimize zone layout (spatial placement)
        let layout = self.optimize_zone_layout(&planned_zones, &flows).await?;

        // Step 6: Plan inter-zone logistics (belts, inserters)
        let flows_with_paths = self.plan_inter_zone_logistics(&layout, flows).await?;

        // Step 7: Generate build steps
        let build_plan = self.generate_multi_zone_build_plan(
            &planned_zones,
            &layout,
            &flows_with_paths,
        )?;

        // Step 8: Calculate costs and validate
        let total_machines = planned_zones.iter()
            .map(|z| z.machines.iter().map(|m| m.count).sum::<usize>())
            .sum();

        let estimated_cost = self.calculate_multi_zone_cost(&build_plan).await?;
        let (feasible, warnings) = self.validate_multi_zone_plan(&planned_zones, &layout)?;

        Ok(MultiZonePlan {
            goal,
            zones: planned_zones,
            inter_zone_flows: flows_with_paths,
            zone_layout: layout,
            build_plan,
            total_zones: planned_zones.len(),
            total_machines,
            estimated_cost,
            estimated_time: 0.0,  // TODO: Calculate
            feasible,
            warnings,
        })
    }

    /// Identify zone groups from production chain
    fn identify_zone_groups(
        &self,
        chain: &ProductionChain,
    ) -> Result<Vec<(String, Vec<String>)>> {
        let mut groups = Vec::new();

        // Group 1: Mining (raw resources)
        let mining_items: Vec<String> = chain.chain.iter()
            .filter(|level| level.category == "resource")
            .map(|level| level.item.clone())
            .collect();

        if !mining_items.is_empty() {
            groups.push(("mining".to_string(), mining_items));
        }

        // Group 2: Smelting (ore → plates)
        let smelting_items: Vec<String> = chain.chain.iter()
            .filter(|level| level.category == "smelting")
            .map(|level| level.item.clone())
            .collect();

        if !smelting_items.is_empty() {
            groups.push(("smelting".to_string(), smelting_items));
        }

        // Group 3: Intermediate crafting (gears, cables, circuits)
        let intermediate_items: Vec<String> = chain.chain.iter()
            .filter(|level| {
                level.category == "crafting" &&
                level.tier < chain.chain.len() - 1  // Not final product
            })
            .map(|level| level.item.clone())
            .collect();

        if !intermediate_items.is_empty() {
            groups.push(("assembly".to_string(), intermediate_items));
        }

        // Group 4: Final production (science packs, etc.)
        let final_items: Vec<String> = chain.chain.iter()
            .filter(|level| level.tier == chain.chain.len() - 1)
            .map(|level| level.item.clone())
            .collect();

        if !final_items.is_empty() {
            groups.push(("science".to_string(), final_items));
        }

        Ok(groups)
    }

    /// Plan single zone
    async fn plan_zone(
        &self,
        purpose: &str,
        items: &[String],
        goal: &ProductionNeed,
        chain: &ProductionChain,
    ) -> Result<PlannedZone> {
        let zone_id = format!("zone-{}-{}", purpose, uuid::Uuid::new_v4());
        let zone_name = format!("{} Production", purpose.to_uppercase());

        let mut machines = Vec::new();
        let mut production_rate = HashMap::new();

        // Calculate production needs for each item in this zone
        for item in items {
            // Use production planner to determine machine requirements
            let need = ProductionNeed {
                item: item.clone(),
                rate: self.calculate_required_rate(item, goal, chain)?,
                purpose: format!("For {} production", goal.item),
            };

            let plan = self.production_planner.plan_production(need.clone()).await?;

            // Aggregate machines
            for gap in &plan.gaps {
                machines.push(PlannedMachine {
                    machine_type: gap.machine_type.clone(),
                    recipe: Some(gap.recipe.clone()),
                    position: Position { x: 0.0, y: 0.0 },  // Will be set during layout
                    count: gap.machines_needed,
                });
            }

            production_rate.insert(item.clone(), need.rate);
        }

        // Calculate zone inputs/outputs
        let inputs = self.calculate_zone_inputs(items, chain)?;
        let outputs = self.calculate_zone_outputs(items, chain)?;

        // Estimate zone size based on machine count
        let total_machines: usize = machines.iter().map(|m| m.count).sum();
        let zone_size = self.estimate_zone_size(total_machines);

        Ok(PlannedZone {
            zone_id,
            name: zone_name,
            purpose: purpose.to_string(),
            location: Position { x: 0.0, y: 0.0 },  // Set during layout
            bounds: zone_size,
            machines,
            inputs,
            outputs,
            production_rate,
        })
    }

    /// Calculate required production rate for item
    fn calculate_required_rate(
        &self,
        item: &str,
        goal: &ProductionNeed,
        chain: &ProductionChain,
    ) -> Result<f64> {
        // Find item in chain and calculate consumption ratio
        // (Simplified - would use recipe data for accurate calculation)
        Ok(goal.rate * 2.0)  // Rough estimate: 2x for intermediates
    }

    /// Calculate zone input requirements
    fn calculate_zone_inputs(
        &self,
        items: &[String],
        chain: &ProductionChain,
    ) -> Result<Vec<ZoneInput>> {
        let mut inputs = Vec::new();

        for item in items {
            // Find item's ingredients in chain
            if let Some(level) = chain.chain.iter().find(|l| l.item == *item) {
                for ingredient in &level.ingredients {
                    inputs.push(ZoneInput {
                        item: ingredient.name.clone(),
                        rate: 1.0,  // TODO: Calculate from recipe
                        from_zone: "upstream".to_string(),  // Determined later
                    });
                }
            }
        }

        Ok(inputs)
    }

    /// Calculate zone output products
    fn calculate_zone_outputs(
        &self,
        items: &[String],
        chain: &ProductionChain,
    ) -> Result<Vec<ZoneOutput>> {
        let mut outputs = Vec::new();

        for item in items {
            outputs.push(ZoneOutput {
                item: item.clone(),
                rate: 1.0,  // TODO: Calculate
                to_zones: vec!["downstream".to_string()],  // Determined later
            });
        }

        Ok(outputs)
    }

    /// Estimate zone size based on machine count
    fn estimate_zone_size(&self, machine_count: usize) -> BoundingBox {
        // Rough estimate: 5x5 tiles per machine + buffer
        let side_length = ((machine_count as f64).sqrt() * 5.0 + 10.0).ceil();

        BoundingBox {
            min_x: 0.0,
            min_y: 0.0,
            max_x: side_length,
            max_y: side_length,
        }
    }

    /// Calculate material flows between zones
    fn calculate_inter_zone_flows(
        &self,
        zones: &[PlannedZone],
    ) -> Result<Vec<MaterialFlow>> {
        let mut flows = Vec::new();

        // For each zone, check its outputs
        for from_zone in zones {
            for output in &from_zone.outputs {
                // Find consuming zones
                for to_zone in zones {
                    if to_zone.zone_id == from_zone.zone_id {
                        continue;
                    }

                    // Check if this zone consumes the output
                    if to_zone.inputs.iter().any(|input| input.item == output.item) {
                        flows.push(MaterialFlow {
                            from_zone: from_zone.zone_id.clone(),
                            to_zone: to_zone.zone_id.clone(),
                            item: output.item.clone(),
                            rate: output.rate,
                            belt_path: None,  // Calculated later
                            connection_type: "belt".to_string(),
                        });
                    }
                }
            }
        }

        Ok(flows)
    }

    /// Optimize zone layout (spatial placement)
    async fn optimize_zone_layout(
        &self,
        zones: &[PlannedZone],
        flows: &[MaterialFlow],
    ) -> Result<ZoneLayout> {
        // Simple linear layout: zones in production order
        // TODO: More sophisticated layout algorithms (grid, hub-and-spoke, main bus)

        let mut placements = Vec::new();
        let mut current_x = 0.0;

        for zone in zones {
            let zone_width = zone.bounds.max_x - zone.bounds.min_x;
            let zone_height = zone.bounds.max_y - zone.bounds.min_y;

            placements.push(ZonePlacement {
                zone_id: zone.zone_id.clone(),
                position: Position { x: current_x, y: 0.0 },
                bounds: BoundingBox {
                    min_x: current_x,
                    min_y: 0.0,
                    max_x: current_x + zone_width,
                    max_y: zone_height,
                },
            });

            current_x += zone_width + 10.0;  // 10 tile spacing
        }

        let total_bounds = BoundingBox {
            min_x: 0.0,
            min_y: 0.0,
            max_x: current_x,
            max_y: placements.iter()
                .map(|p| p.bounds.max_y)
                .max_by(|a, b| a.partial_cmp(b).unwrap())
                .unwrap_or(0.0),
        };

        Ok(ZoneLayout {
            zones: placements,
            total_area: total_bounds,
            layout_type: "linear".to_string(),
        })
    }

    /// Plan inter-zone logistics (belt routing)
    async fn plan_inter_zone_logistics(
        &self,
        layout: &ZoneLayout,
        mut flows: Vec<MaterialFlow>,
    ) -> Result<Vec<MaterialFlow>> {
        for flow in &mut flows {
            // Find zone positions
            let from_pos = layout.zones.iter()
                .find(|z| z.zone_id == flow.from_zone)
                .map(|z| z.position)
                .unwrap_or(Position { x: 0.0, y: 0.0 });

            let to_pos = layout.zones.iter()
                .find(|z| z.zone_id == flow.to_zone)
                .map(|z| z.position)
                .unwrap_or(Position { x: 0.0, y: 0.0 });

            // Calculate belt path between zones
            let path = self.belt_router.route_belt_path(
                from_pos,
                to_pos,
                "transport-belt",
            ).await?;

            flow.belt_path = Some(path);
        }

        Ok(flows)
    }

    /// Generate complete build plan for all zones
    fn generate_multi_zone_build_plan(
        &self,
        zones: &[PlannedZone],
        layout: &ZoneLayout,
        flows: &[MaterialFlow],
    ) -> Result<Vec<ZoneBuildStep>> {
        let mut steps = Vec::new();
        let mut step_id = 0;

        // Step 1: Create all zones
        for zone in zones {
            steps.push(ZoneBuildStep {
                step_id,
                zone_id: zone.zone_id.clone(),
                action: "create_zone".to_string(),
                details: serde_json::to_value(zone)?,
                priority: 0,
                depends_on: Vec::new(),
            });
            step_id += 1;
        }

        // Step 2: Place machines in each zone (depends on zone creation)
        for zone in zones {
            steps.push(ZoneBuildStep {
                step_id,
                zone_id: zone.zone_id.clone(),
                action: "place_machines".to_string(),
                details: serde_json::to_value(&zone.machines)?,
                priority: 1,
                depends_on: vec![step_id - zones.len()],  // Depends on zone creation
            });
            step_id += 1;
        }

        // Step 3: Connect zones with belts
        for flow in flows {
            steps.push(ZoneBuildStep {
                step_id,
                zone_id: flow.from_zone.clone(),
                action: "connect_zones".to_string(),
                details: serde_json::to_value(flow)?,
                priority: 2,
                depends_on: vec![step_id - flows.len()],  // Depends on machines
            });
            step_id += 1;
        }

        Ok(steps)
    }

    /// Calculate cost for entire multi-zone plan
    async fn calculate_multi_zone_cost(
        &self,
        build_plan: &[ZoneBuildStep],
    ) -> Result<ResourceCost> {
        let mut items = HashMap::new();

        // Aggregate costs from all build steps
        // (Would query recipe costs for each entity type)

        Ok(ResourceCost {
            items,
            time: build_plan.len() as f64 * 2.0,  // Rough estimate
        })
    }

    /// Validate multi-zone plan
    fn validate_multi_zone_plan(
        &self,
        zones: &[PlannedZone],
        layout: &ZoneLayout,
    ) -> Result<(bool, Vec<String>)> {
        let mut warnings = Vec::new();
        let mut valid = true;

        if zones.is_empty() {
            warnings.push("No zones in plan".to_string());
            valid = false;
        }

        // Check zone overlaps
        for i in 0..zones.len() {
            for j in (i + 1)..zones.len() {
                // TODO: Check if zones overlap
            }
        }

        Ok((valid, warnings))
    }
}
```

---

## Testing

### Integration Test

`agent_server/tests/multi_zone_test.rs`:
```rust
#[tokio::test]
async fn test_plan_green_science_multi_zone() {
    let planner = create_test_multi_zone_planner().await;

    // Goal: Produce 1 green science pack per second
    let goal = ProductionNeed {
        item: "automation-science-pack".to_string(),
        rate: 1.0,
        purpose: "Test green science production".to_string(),
    };

    let plan = planner.plan_multi_zone_production(goal).await.unwrap();

    // Should create multiple zones
    assert!(plan.total_zones >= 3);  // Mining, Smelting, Assembly

    // Should have iron and copper zones
    assert!(plan.zones.iter().any(|z| z.name.contains("MINING")));
    assert!(plan.zones.iter().any(|z| z.name.contains("SMELTING")));
    assert!(plan.zones.iter().any(|z| z.name.contains("ASSEMBLY")));

    // Should have inter-zone flows
    assert!(plan.inter_zone_flows.len() > 0);

    // Should have valid layout
    assert!(plan.zone_layout.zones.len() == plan.total_zones);

    // Should have complete build plan
    assert!(plan.build_plan.len() > 0);
}
```

---

## Definition of Done

- [ ] MultiZonePlanner implementation complete
- [ ] Zone grouping algorithm working
- [ ] Inter-zone flow calculation working
- [ ] Zone layout optimization implemented
- [ ] Inter-zone logistics planning working
- [ ] Build plan generation complete
- [ ] Integration tests passing
- [ ] Handles complex chains (3+ tiers)
- [ ] Performance acceptable (< 5s)
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Zone Organization Strategies
- **Linear**: Zones in production order (simple, easy to understand)
- **Grid**: Zones in 2D grid (compact, scalable)
- **Hub**: Central hub with zones radiating out (efficient transport)
- **Main Bus**: Zones along main belt bus (Factorio standard pattern)

### Material Flow Patterns
- **Sequential**: A → B → C (linear chain)
- **Branching**: A → (B, C) (one producer, multiple consumers)
- **Merging**: (A, B) → C (multiple producers, one consumer)
- **Parallel**: Multiple independent chains

### Zone Sizing Guidelines
- **Small zone**: 1-5 machines (20x20 tiles)
- **Medium zone**: 5-15 machines (40x40 tiles)
- **Large zone**: 15+ machines (60x60 tiles)
- Add spacing: 10 tiles between zones

### Common Multi-Zone Patterns
- **Green Science**: Mining → Smelting → Gears/Cables → Assembly
- **Red Circuits**: Copper → Cables + Green Circuits → Red Circuits
- **Blue Science**: Multiple chains merge into final assembly

---

## References
- `3-1-zone-management.md` - Zone basics
- `3-4-production-planning-logic.md` - Single-zone planning
- `4-1-belt-placement-logic.md` - Belt routing
- `GOAL_LIFECYCLE.md` - Multi-stage planning
- Factorio Wiki: https://wiki.factorio.com/Tutorial:Main_bus
