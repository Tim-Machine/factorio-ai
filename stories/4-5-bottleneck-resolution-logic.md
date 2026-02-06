# Story 4-5: Implement Bottleneck Resolution Logic

## Overview
Implement AI logic to automatically resolve detected bottlenecks by expanding capacity, adding production, or fixing issues.

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 8-10 hours
**Depends On**: 4-4 (find_bottlenecks Tool), 3-4 (Production Planning Logic)
**Blocks**: 4-9 (Test Scenario: Green Science)

---

## Description

Implement intelligent bottleneck resolution logic that analyzes detected bottlenecks and generates plans to fix them. Uses production planning, capacity analysis, and spatial reasoning to determine optimal solutions (add machines, expand belts, refuel, clear outputs).

### Why This Matters
- Enables autonomous production optimization
- AI can self-heal production issues
- Critical for maintaining complex production chains
- Required for long-term factory operation
- Foundation for fully autonomous factories
- Essential for green science stability

---

## Tasks

### Resolution Algorithm
- [ ] Design bottleneck resolution algorithm
- [ ] Implement issue type → solution mapping
- [ ] Calculate capacity expansion requirements
- [ ] Generate fix action plans
- [ ] Prioritize multiple bottlenecks
- [ ] Validate solutions are feasible

### Rust (Agent Server)
- [ ] Create BottleneckResolver struct
- [ ] Implement resolve_bottlenecks function
- [ ] Implement generate_resolution_plan function
- [ ] Implement execute_resolution function
- [ ] Add integration tests

### Resolution Strategies
- [ ] No-input: Add upstream production capacity
- [ ] Output-full: Add downstream consumption or storage
- [ ] No-fuel: Refuel machines or add fuel supply
- [ ] No-power: Connect power or expand generation
- [ ] No-resources: Relocate miner or find new patch

---

## Acceptance Criteria

### Must Have
- ✅ Detects bottleneck root causes
- ✅ Generates appropriate resolution plans
- ✅ Handles all bottleneck types
- ✅ Prioritizes multiple bottlenecks correctly
- ✅ Validates solutions before execution
- ✅ Executes resolution actions
- ✅ Verifies resolution was successful

### Should Have
- ✅ Chooses optimal solution (best ROI)
- ✅ Handles cascading bottlenecks
- ✅ Considers resource availability
- ✅ Respects spatial constraints
- ✅ Integrates with production planning
- ✅ Tracks resolution history

### Nice to Have
- ✅ Predictive bottleneck prevention
- ✅ Cost-benefit analysis for solutions
- ✅ Alternative solution generation
- ✅ Learning from past resolutions

---

## Success Criteria

**Functional**:
- Bottlenecks are resolved correctly
- Production improves after resolution
- No new bottlenecks introduced
- Works for all bottleneck types

**Quality**:
- Solutions are optimal (or near-optimal)
- Handles complex scenarios
- Robust error handling
- Clear logging and feedback

**Performance**:
- Resolution planning < 1 second
- Execution time reasonable
- Doesn't overload system
- Scales to multiple bottlenecks

---

## Implementation Guide

### Resolution Algorithm

**High-level flow**:
1. Call find_bottlenecks to get list of issues
2. For each bottleneck:
   - Analyze root cause
   - Determine solution type
   - Calculate capacity requirements
   - Generate action plan
3. Prioritize solutions (impact, cost, complexity)
4. Validate solutions are feasible
5. Execute highest priority resolutions
6. Monitor results and adjust if needed

### Rust Implementation

`agent_server/src/optimization/bottleneck_resolver.rs`:
```rust
use std::collections::HashMap;
use anyhow::{Result, bail};

pub struct BottleneckResolver {
    mod_client: Arc<ModClient>,
    production_planner: Arc<ProductionPlanner>,
    belt_router: Arc<BeltRouter>,
    inserter_placer: Arc<InserterPlacer>,
    graph: Arc<Graph>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResolutionPlan {
    pub bottleneck: Bottleneck,
    pub root_cause: String,
    pub solution_type: String,  // "expand_production", "add_storage", "refuel", etc.
    pub actions: Vec<ResolutionAction>,
    pub estimated_cost: ResourceCost,
    pub estimated_time: f64,
    pub priority: usize,  // Lower = higher priority
    pub impact_score: f64,  // Expected improvement (0.0 to 1.0)
    pub feasible: bool,
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResolutionAction {
    pub action_type: String,  // "place_entity", "insert_item", "move_to", etc.
    pub target: Option<u64>,  // Entity ID if applicable
    pub entity_type: Option<String>,
    pub position: Option<Position>,
    pub items: Option<Vec<ItemStack>>,
    pub params: serde_json::Value,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResolutionResult {
    pub bottleneck_id: u64,
    pub success: bool,
    pub actions_taken: usize,
    pub actions_failed: usize,
    pub efficiency_before: f32,
    pub efficiency_after: f32,
    pub improvement: f32,
    pub errors: Vec<String>,
}

impl BottleneckResolver {
    pub fn new(
        mod_client: Arc<ModClient>,
        production_planner: Arc<ProductionPlanner>,
        belt_router: Arc<BeltRouter>,
        inserter_placer: Arc<InserterPlacer>,
        graph: Arc<Graph>,
    ) -> Self {
        Self {
            mod_client,
            production_planner,
            belt_router,
            inserter_placer,
            graph,
        }
    }

    /// Find and resolve all bottlenecks
    pub async fn resolve_all_bottlenecks(
        &self,
        threshold: Option<f32>,
    ) -> Result<Vec<ResolutionResult>> {
        // Find bottlenecks
        let bottlenecks = self.mod_client.find_bottlenecks(FindBottlenecksParams {
            zone: None,
            threshold,
        }).await?;

        if bottlenecks.total_found == 0 {
            println!("No bottlenecks found");
            return Ok(Vec::new());
        }

        println!("Found {} bottlenecks, generating resolution plans...",
                 bottlenecks.total_found);

        // Generate resolution plans
        let mut plans = Vec::new();
        for bottleneck in &bottlenecks.bottlenecks {
            match self.generate_resolution_plan(bottleneck).await {
                Ok(plan) => plans.push(plan),
                Err(e) => {
                    eprintln!("Failed to generate plan for bottleneck {}: {}",
                             bottleneck.entity_id, e);
                }
            }
        }

        // Sort by priority (highest impact first)
        plans.sort_by(|a, b| {
            a.priority.cmp(&b.priority)
                .then_with(|| b.impact_score.partial_cmp(&a.impact_score).unwrap())
        });

        // Execute resolutions
        let mut results = Vec::new();
        for plan in plans {
            if !plan.feasible {
                println!("Skipping infeasible plan for bottleneck {}",
                        plan.bottleneck.entity_id);
                continue;
            }

            println!("Executing resolution for bottleneck {} (type: {})",
                    plan.bottleneck.entity_id, plan.solution_type);

            let result = self.execute_resolution(&plan).await?;
            results.push(result);

            // Brief pause between resolutions
            tokio::time::sleep(Duration::from_millis(500)).await;
        }

        Ok(results)
    }

    /// Generate resolution plan for specific bottleneck
    async fn generate_resolution_plan(
        &self,
        bottleneck: &Bottleneck,
    ) -> Result<ResolutionPlan> {
        let root_cause = self.analyze_root_cause(bottleneck).await?;

        // Generate solution based on issue type
        let (solution_type, actions) = match bottleneck.issue.as_str() {
            "no-input" => self.resolve_no_input(bottleneck).await?,
            "output-full" => self.resolve_output_full(bottleneck).await?,
            "no-fuel" => self.resolve_no_fuel(bottleneck).await?,
            "no-power" => self.resolve_no_power(bottleneck).await?,
            "no-resources" => self.resolve_no_resources(bottleneck).await?,
            _ => bail!("Unknown bottleneck type: {}", bottleneck.issue),
        };

        // Calculate costs and priority
        let estimated_cost = self.calculate_resolution_cost(&actions);
        let priority = self.calculate_priority(bottleneck);
        let impact_score = self.estimate_impact(bottleneck, &solution_type);

        // Validate solution
        let (feasible, warnings) = self.validate_resolution_plan(&actions).await?;

        Ok(ResolutionPlan {
            bottleneck: bottleneck.clone(),
            root_cause,
            solution_type,
            actions,
            estimated_cost,
            estimated_time: 0.0,  // TODO
            priority,
            impact_score,
            feasible,
            warnings,
        })
    }

    /// Analyze root cause of bottleneck
    async fn analyze_root_cause(&self, bottleneck: &Bottleneck) -> Result<String> {
        match bottleneck.issue.as_str() {
            "no-input" => {
                // Check if upstream production exists
                if let Some(missing) = bottleneck.missing_items.first() {
                    let producers = self.find_producers_for_item(missing).await?;
                    if producers.is_empty() {
                        Ok(format!("No production of {} exists", missing))
                    } else {
                        Ok(format!("Insufficient {} production ({} producers found)",
                                 missing, producers.len()))
                    }
                } else {
                    Ok("Missing input materials".to_string())
                }
            }
            "output-full" => {
                if let Some(blocked) = bottleneck.blocked_items.first() {
                    let consumers = self.find_consumers_for_item(blocked).await?;
                    if consumers.is_empty() {
                        Ok(format!("No consumption of {} exists", blocked))
                    } else {
                        Ok(format!("Insufficient {} consumption", blocked))
                    }
                } else {
                    Ok("Output backed up".to_string())
                }
            }
            "no-fuel" => Ok("Machine out of fuel".to_string()),
            "no-power" => Ok("Machine not powered".to_string()),
            "no-resources" => Ok("Resource patch depleted".to_string()),
            _ => Ok(format!("Unknown issue: {}", bottleneck.issue)),
        }
    }

    /// Resolve no-input bottleneck (add upstream production)
    async fn resolve_no_input(
        &self,
        bottleneck: &Bottleneck,
    ) -> Result<(String, Vec<ResolutionAction>)> {
        let mut actions = Vec::new();

        if let Some(missing_item) = bottleneck.missing_items.first() {
            // Calculate how much production we need to add
            let current_rate = self.get_current_production_rate(missing_item).await?;
            let required_rate = self.estimate_required_rate(missing_item, bottleneck).await?;
            let shortfall = required_rate - current_rate;

            if shortfall > 0.01 {
                // Use production planner to determine what to build
                let need = ProductionNeed {
                    item: missing_item.clone(),
                    rate: shortfall,
                    purpose: format!("Fix bottleneck at entity {}", bottleneck.entity_id),
                };

                let plan = self.production_planner.plan_production(need).await?;

                // Convert build steps to resolution actions
                for step in plan.build_steps {
                    actions.push(ResolutionAction {
                        action_type: step.action,
                        target: None,
                        entity_type: step.entity_type,
                        position: step.location,
                        items: step.items,
                        params: serde_json::to_value(&step)?,
                    });
                }

                Ok(("expand_production".to_string(), actions))
            } else {
                // Production exists but not reaching this machine - add logistics
                actions.push(ResolutionAction {
                    action_type: "add_logistics".to_string(),
                    target: Some(bottleneck.entity_id),
                    entity_type: None,
                    position: None,
                    items: None,
                    params: serde_json::json!({
                        "item": missing_item,
                        "from": "nearest_producer",
                        "to": bottleneck.entity_id,
                    }),
                });

                Ok(("add_logistics".to_string(), actions))
            }
        } else {
            bail!("No missing items identified for no-input bottleneck")
        }
    }

    /// Resolve output-full bottleneck (add storage or consumption)
    async fn resolve_output_full(
        &self,
        bottleneck: &Bottleneck,
    ) -> Result<(String, Vec<ResolutionAction>)> {
        let mut actions = Vec::new();

        if let Some(blocked_item) = bottleneck.blocked_items.first() {
            // Check if there are consumers
            let consumers = self.find_consumers_for_item(blocked_item).await?;

            if consumers.is_empty() {
                // No consumers exist - this is terminal output, add storage
                actions.push(ResolutionAction {
                    action_type: "place_entity".to_string(),
                    target: None,
                    entity_type: Some("steel-chest".to_string()),
                    position: Some(self.find_placement_near(bottleneck.position).await?),
                    items: None,
                    params: serde_json::json!({}),
                });

                // Add inserter to chest
                actions.push(ResolutionAction {
                    action_type: "connect_with_inserter".to_string(),
                    target: Some(bottleneck.entity_id),
                    entity_type: None,
                    position: None,
                    items: None,
                    params: serde_json::json!({
                        "from": bottleneck.entity_id,
                        "to": "placed_chest",
                    }),
                });

                Ok(("add_storage".to_string(), actions))
            } else {
                // Consumers exist but insufficient - expand consumption
                let current_rate = self.get_current_consumption_rate(blocked_item).await?;
                let production_rate = self.get_current_production_rate(blocked_item).await?;
                let shortfall = production_rate - current_rate;

                // Add more consumers
                actions.push(ResolutionAction {
                    action_type: "expand_consumption".to_string(),
                    target: None,
                    entity_type: None,
                    position: None,
                    items: None,
                    params: serde_json::json!({
                        "item": blocked_item,
                        "additional_rate": shortfall,
                    }),
                });

                Ok(("expand_consumption".to_string(), actions))
            }
        } else {
            bail!("No blocked items identified for output-full bottleneck")
        }
    }

    /// Resolve no-fuel bottleneck (refuel machine)
    async fn resolve_no_fuel(
        &self,
        bottleneck: &Bottleneck,
    ) -> Result<(String, Vec<ResolutionAction>)> {
        let mut actions = Vec::new();

        // Simple solution: insert coal
        actions.push(ResolutionAction {
            action_type: "insert_item".to_string(),
            target: Some(bottleneck.entity_id),
            entity_type: None,
            position: None,
            items: Some(vec![ItemStack {
                name: "coal".to_string(),
                count: 50,
            }]),
            params: serde_json::json!({
                "entity_id": bottleneck.entity_id,
                "item": "coal",
                "count": 50,
            }),
        });

        Ok(("refuel".to_string(), actions))
    }

    /// Resolve no-power bottleneck
    async fn resolve_no_power(
        &self,
        bottleneck: &Bottleneck,
    ) -> Result<(String, Vec<ResolutionAction>)> {
        // TODO: Implement power network analysis and connection
        bail!("Power resolution not yet implemented")
    }

    /// Resolve no-resources bottleneck (depleted patch)
    async fn resolve_no_resources(
        &self,
        bottleneck: &Bottleneck,
    ) -> Result<(String, Vec<ResolutionAction>)> {
        // TODO: Implement resource patch finding and miner relocation
        bail!("Resource relocation not yet implemented")
    }

    /// Execute resolution plan
    async fn execute_resolution(
        &self,
        plan: &ResolutionPlan,
    ) -> Result<ResolutionResult> {
        let efficiency_before = plan.bottleneck.efficiency;
        let mut actions_taken = 0;
        let mut actions_failed = 0;
        let mut errors = Vec::new();

        // Execute each action
        for action in &plan.actions {
            match self.execute_action(action).await {
                Ok(_) => actions_taken += 1,
                Err(e) => {
                    actions_failed += 1;
                    errors.push(format!("Action failed: {}", e));
                    eprintln!("Resolution action failed: {}", e);
                }
            }
        }

        // Wait a bit for changes to take effect
        tokio::time::sleep(Duration::from_secs(2)).await;

        // Re-check bottleneck
        let bottlenecks = self.mod_client.find_bottlenecks(FindBottlenecksParams {
            zone: None,
            threshold: Some(0.8),
        }).await?;

        let efficiency_after = bottlenecks.bottlenecks
            .iter()
            .find(|b| b.entity_id == plan.bottleneck.entity_id)
            .map(|b| b.efficiency)
            .unwrap_or(1.0);  // If not in bottleneck list, assume fixed

        let improvement = efficiency_after - efficiency_before;
        let success = improvement > 0.1 || efficiency_after > 0.8;

        Ok(ResolutionResult {
            bottleneck_id: plan.bottleneck.entity_id,
            success,
            actions_taken,
            actions_failed,
            efficiency_before,
            efficiency_after,
            improvement,
            errors,
        })
    }

    /// Execute single resolution action
    async fn execute_action(&self, action: &ResolutionAction) -> Result<()> {
        match action.action_type.as_str() {
            "place_entity" => {
                let entity_type = action.entity_type.as_ref()
                    .ok_or_else(|| anyhow::anyhow!("Missing entity_type"))?;
                let position = action.position
                    .ok_or_else(|| anyhow::anyhow!("Missing position"))?;

                self.mod_client.place_entity(PlaceEntityParams {
                    name: entity_type.clone(),
                    position,
                    direction: Some(0),
                }).await?;
            }
            "insert_item" => {
                let entity_id = action.target
                    .ok_or_else(|| anyhow::anyhow!("Missing target"))?;
                let items = action.items.as_ref()
                    .ok_or_else(|| anyhow::anyhow!("Missing items"))?;

                for item in items {
                    self.mod_client.insert_item(InsertItemParams {
                        entity_id,
                        item: item.name.clone(),
                        count: item.count,
                    }).await?;
                }
            }
            _ => {
                bail!("Unknown action type: {}", action.action_type);
            }
        }

        Ok(())
    }

    /// Calculate priority (lower = higher priority)
    fn calculate_priority(&self, bottleneck: &Bottleneck) -> usize {
        // Lower efficiency = higher priority
        if bottleneck.efficiency < 0.2 {
            0  // Critical
        } else if bottleneck.efficiency < 0.5 {
            1  // High
        } else {
            2  // Medium
        }
    }

    /// Estimate impact of resolution
    fn estimate_impact(&self, bottleneck: &Bottleneck, solution: &str) -> f64 {
        // Estimate improvement in efficiency
        match solution.as_ref() {
            "expand_production" => 0.8,  // High impact
            "add_logistics" => 0.6,  // Medium-high impact
            "refuel" => 0.9,  // Immediate high impact
            "add_storage" => 0.5,  // Medium impact
            _ => 0.5,
        }
    }

    // Helper methods
    async fn find_producers_for_item(&self, item: &str) -> Result<Vec<u64>> {
        // Query graph for producers
        Ok(Vec::new())  // TODO
    }

    async fn find_consumers_for_item(&self, item: &str) -> Result<Vec<u64>> {
        // Query graph for consumers
        Ok(Vec::new())  // TODO
    }

    async fn get_current_production_rate(&self, item: &str) -> Result<f64> {
        Ok(0.0)  // TODO
    }

    async fn get_current_consumption_rate(&self, item: &str) -> Result<f64> {
        Ok(0.0)  // TODO
    }

    async fn estimate_required_rate(
        &self,
        item: &str,
        bottleneck: &Bottleneck,
    ) -> Result<f64> {
        Ok(1.0)  // TODO
    }

    async fn find_placement_near(&self, position: Position) -> Result<Position> {
        // Find valid placement near position
        Ok(Position {
            x: position.x + 2.0,
            y: position.y,
        })
    }

    fn calculate_resolution_cost(&self, actions: &[ResolutionAction]) -> ResourceCost {
        ResourceCost {
            items: HashMap::new(),  // TODO
            time: actions.len() as f64,
        }
    }

    async fn validate_resolution_plan(
        &self,
        actions: &[ResolutionAction],
    ) -> Result<(bool, Vec<String>)> {
        Ok((true, Vec::new()))  // TODO
    }
}
```

---

## Testing

### Integration Test

```rust
#[tokio::test]
async fn test_resolve_starved_furnace() {
    let agent = create_test_agent().await;

    // Create bottleneck: furnace with fuel but no ore
    let furnace_id = agent.place_entity("stone-furnace", Position { x: 5.0, y: 5.0 }, 0)
        .await
        .unwrap();
    agent.insert_item(furnace_id, "coal", 10).await.unwrap();
    agent.set_recipe(furnace_id, "iron-plate").await.unwrap();

    // Wait for bottleneck to appear
    tokio::time::sleep(Duration::from_secs(2)).await;

    // Resolve bottlenecks
    let resolver = create_test_resolver(&agent).await;
    let results = resolver.resolve_all_bottlenecks(Some(0.8)).await.unwrap();

    // Should have resolved bottleneck
    assert!(results.len() > 0);
    let result = &results[0];
    assert_eq!(result.bottleneck_id, furnace_id);
    assert!(result.improvement > 0.0);
}
```

---

## Definition of Done

- [ ] BottleneckResolver implementation complete
- [ ] All resolution strategies implemented
- [ ] Root cause analysis working
- [ ] Plan generation working
- [ ] Execution working
- [ ] Validation working
- [ ] Integration tests passing
- [ ] Handles all bottleneck types
- [ ] Performance acceptable
- [ ] Documentation complete

---

## Notes

### Resolution Strategies
- **Expand production**: Add more machines upstream
- **Add logistics**: Connect existing production
- **Add storage**: Buffer excess output
- **Expand consumption**: Add more consumers downstream
- **Refuel**: Add fuel to burner machines
- **Connect power**: Add power poles and generation

### Priority Calculation
- **Critical** (efficiency < 0.2): Immediate action needed
- **High** (efficiency < 0.5): Should fix soon
- **Medium** (efficiency < 0.8): Fix when convenient

### Cascading Bottlenecks
- Fixing one bottleneck may reveal another
- Re-scan after each resolution
- Iterative improvement approach

---

## References
- `4-4-find-bottlenecks-tool.md` - Bottleneck detection
- `3-4-production-planning-logic.md` - Production planning
- `GOAL_LIFECYCLE.md` - Optimization strategies
