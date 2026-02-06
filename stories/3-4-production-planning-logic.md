# Story 3-4: Implement Production Planning Logic

## Overview
Implement high-level production planning logic to analyze chains and generate build plans.

**Phase**: 3 - First Production Chain
**Estimated Effort**: 10-12 hours
**Depends On**: 3-2 (trace_production_chain), 3-3 (find_producers/consumers)
**Blocks**: 3-5 (Multi-Step Action Sequences), 3-8 (Test Scenario)

---

## Description

Implement production planning logic that uses the production chain and producer/consumer tools to analyze current production, identify gaps, calculate required capacity, and generate actionable build plans. This is the "brains" of production management - converting high-level goals ("produce 10 science packs/min") into specific actions ("build 5 more furnaces at location X").

### Why This Matters
- AI needs to plan multi-stage production chains
- Converts goals into concrete build steps
- Identifies missing production links
- Calculates optimal machine counts
- Foundation for autonomous factory expansion
- Critical for achieving complex goals

---

## Tasks

### Planning Algorithm
- [ ] Design production planning algorithm
- [ ] Implement gap detection (missing producers)
- [ ] Implement capacity calculation (how many machines needed)
- [ ] Implement build order generation (dependencies first)
- [ ] Handle recursive planning (ingredients need ingredients)

### Rust (Agent Server)
- [ ] Create ProductionPlanner struct
- [ ] Implement analyze_production_needs function
- [ ] Implement calculate_machine_requirements function
- [ ] Implement generate_build_plan function
- [ ] Implement validate_plan function
- [ ] Add integration tests

### Data Structures
- [ ] ProductionNeed struct (item, quantity, timeframe)
- [ ] BuildPlanStep struct (action, entity, location, priority)
- [ ] ProductionGap struct (missing items, shortfalls)
- [ ] MachineRequirement struct (type, count, recipe)

---

## Acceptance Criteria

### Must Have
- ✅ Analyzes production chains to identify gaps
- ✅ Calculates required machines for target production rate
- ✅ Generates ordered build plan (dependencies first)
- ✅ Handles missing ingredients recursively
- ✅ Accounts for existing production capacity
- ✅ Validates plan feasibility (resources, space, tech)

### Should Have
- ✅ Optimizes machine counts (balances production/consumption)
- ✅ Considers production efficiency (idle machines, bottlenecks)
- ✅ Suggests belt/inserter layouts
- ✅ Prioritizes build steps (critical path first)
- ✅ Handles multiple recipes for same item

### Nice to Have
- ✅ Estimates build time and resource cost
- ✅ Suggests zone locations for new production
- ✅ Identifies upgrade opportunities (better machines)
- ✅ Parallel planning (multiple goals simultaneously)

---

## Success Criteria

**Functional**:
- Plans are complete (all dependencies satisfied)
- Plans are correct (produce target quantity)
- Plans are ordered properly (no circular deps)
- Plans are feasible (available tech, resources)

**Quality**:
- Clear, actionable build steps
- Reasonable machine counts (not over/under)
- Handles edge cases gracefully
- Fails fast with clear errors

**Performance**:
- Planning completes < 500ms for simple chains
- Planning completes < 2s for complex chains
- Memory efficient for recursive planning
- Caches intermediate results

---

## Implementation Guide

### Planning Algorithm

**High-level flow**:
1. Parse goal ("produce 10 automation-science-pack/min")
2. Trace production chain (identify all dependencies)
3. For each level (bottom-up):
   - Check existing production capacity
   - Calculate shortfall (needed - existing)
   - Determine machine count to fill gap
   - Add build steps to plan
4. Order build steps (dependencies first)
5. Validate plan (check resources, tech, space)
6. Return plan to AI for execution

### Rust Implementation

`agent_server/src/planner/production_planner.rs`:
```rust
use anyhow::{Result, bail};
use std::collections::{HashMap, VecDeque};

pub struct ProductionPlanner {
    chain_tracer: Arc<ProductionChainTracer>,
    producer_query: Arc<ProducerConsumerQuery>,
    recipe_db: Arc<RecipeDatabase>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionNeed {
    pub item: String,
    pub rate: f64,  // Items per second
    pub purpose: String,  // "for automation-science-pack production"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionPlan {
    pub goal: ProductionNeed,
    pub chain: ProductionChain,
    pub gaps: Vec<ProductionGap>,
    pub build_steps: Vec<BuildPlanStep>,
    pub total_machines: usize,
    pub estimated_cost: ResourceCost,
    pub estimated_time: f64,  // Seconds
    pub feasible: bool,
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionGap {
    pub item: String,
    pub current_rate: f64,
    pub required_rate: f64,
    pub shortfall: f64,
    pub machines_needed: usize,
    pub machine_type: String,
    pub recipe: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BuildPlanStep {
    pub step_id: usize,
    pub action: String,  // "place_entity", "insert_item", "set_recipe"
    pub entity_type: Option<String>,
    pub recipe: Option<String>,
    pub location: Option<Position>,
    pub items: Option<Vec<ItemStack>>,
    pub priority: usize,  // Lower = higher priority (do first)
    pub depends_on: Vec<usize>,  // Step IDs that must complete first
    pub reason: String,  // Human-readable explanation
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResourceCost {
    pub items: HashMap<String, u32>,
    pub time: f64,  // Seconds
}

impl ProductionPlanner {
    pub fn new(
        chain_tracer: Arc<ProductionChainTracer>,
        producer_query: Arc<ProducerConsumerQuery>,
        recipe_db: Arc<RecipeDatabase>,
    ) -> Self {
        Self {
            chain_tracer,
            producer_query,
            recipe_db,
        }
    }

    /// Analyze production needs and generate build plan
    pub async fn plan_production(
        &self,
        need: ProductionNeed,
    ) -> Result<ProductionPlan> {
        // Step 1: Trace production chain
        let chain = self.chain_tracer
            .trace_production_chain(&need.item, Some(10))
            .await?;

        // Step 2: Analyze current production vs requirements
        let gaps = self.identify_production_gaps(&chain, &need).await?;

        // Step 3: Generate build steps for each gap
        let mut build_steps = Vec::new();
        let mut step_id = 0;

        for gap in &gaps {
            let steps = self.generate_build_steps_for_gap(gap, &mut step_id).await?;
            build_steps.extend(steps);
        }

        // Step 4: Order steps by dependencies
        self.order_build_steps(&mut build_steps);

        // Step 5: Calculate costs
        let estimated_cost = self.calculate_build_cost(&build_steps).await?;

        // Step 6: Validate plan feasibility
        let (feasible, warnings) = self.validate_plan(&build_steps, &estimated_cost).await?;

        Ok(ProductionPlan {
            goal: need,
            chain,
            gaps,
            total_machines: build_steps.iter()
                .filter(|s| s.action == "place_entity")
                .count(),
            build_steps,
            estimated_cost,
            estimated_time: 0.0,  // TODO: Calculate
            feasible,
            warnings,
        })
    }

    /// Identify production gaps at each chain level
    async fn identify_production_gaps(
        &self,
        chain: &ProductionChain,
        need: &ProductionNeed,
    ) -> Result<Vec<ProductionGap>> {
        let mut gaps = Vec::new();
        let mut requirements: HashMap<String, f64> = HashMap::new();

        // Start with target item
        requirements.insert(need.item.clone(), need.rate);

        // Work through chain from target to resources
        for level in &chain.chain {
            if let Some(&required_rate) = requirements.get(&level.item) {
                // Get current production rate
                let producers = self.producer_query
                    .find_producers(&level.item, None)
                    .await?;

                let current_rate = producers.total_rate;
                let shortfall = required_rate - current_rate;

                // If we need more production
                if shortfall > 0.01 {  // Threshold: 0.01 items/sec
                    // Determine best recipe and machine type
                    let (recipe, machine_type) = self.select_recipe_and_machine(&level.item).await?;

                    // Calculate how many machines needed
                    let machine_rate = self.calculate_machine_rate(&recipe, &machine_type).await?;
                    let machines_needed = (shortfall / machine_rate).ceil() as usize;

                    gaps.push(ProductionGap {
                        item: level.item.clone(),
                        current_rate,
                        required_rate,
                        shortfall,
                        machines_needed,
                        machine_type,
                        recipe,
                    });

                    // Calculate ingredient requirements
                    let recipe_data = self.recipe_db.get_recipe(&recipe)?;
                    for ingredient in &recipe_data.ingredients {
                        let ingredient_rate = required_rate * ingredient.amount as f64 / recipe_data.output_amount as f64;
                        *requirements.entry(ingredient.name.clone()).or_insert(0.0) += ingredient_rate;
                    }
                }
            }
        }

        Ok(gaps)
    }

    /// Generate build steps to fill a production gap
    async fn generate_build_steps_for_gap(
        &self,
        gap: &ProductionGap,
        step_id: &mut usize,
    ) -> Result<Vec<BuildPlanStep>> {
        let mut steps = Vec::new();

        for i in 0..gap.machines_needed {
            // Step: Place machine
            let place_step_id = *step_id;
            *step_id += 1;

            steps.push(BuildPlanStep {
                step_id: place_step_id,
                action: "place_entity".to_string(),
                entity_type: Some(gap.machine_type.clone()),
                recipe: None,
                location: None,  // Will be determined during execution
                items: None,
                priority: self.calculate_priority(&gap.item),
                depends_on: Vec::new(),
                reason: format!("Build {} #{} for {} production", gap.machine_type, i + 1, gap.item),
            });

            // Step: Set recipe (if applicable)
            if gap.machine_type.contains("assembling-machine") {
                let recipe_step_id = *step_id;
                *step_id += 1;

                steps.push(BuildPlanStep {
                    step_id: recipe_step_id,
                    action: "set_recipe".to_string(),
                    entity_type: None,
                    recipe: Some(gap.recipe.clone()),
                    location: None,
                    items: None,
                    priority: self.calculate_priority(&gap.item),
                    depends_on: vec![place_step_id],
                    reason: format!("Set recipe to {}", gap.recipe),
                });
            }

            // TODO: Add steps for fuel, initial inputs, power connection
        }

        Ok(steps)
    }

    /// Order build steps by dependencies (topological sort)
    fn order_build_steps(&self, steps: &mut Vec<BuildPlanStep>) {
        // Sort by priority first, then by dependencies
        steps.sort_by(|a, b| {
            a.priority.cmp(&b.priority)
                .then_with(|| a.step_id.cmp(&b.step_id))
        });
    }

    /// Calculate priority (lower = higher priority)
    fn calculate_priority(&self, item: &str) -> usize {
        // Raw resources have highest priority (lowest number)
        // Intermediate products have medium priority
        // Final products have lowest priority
        match item {
            "iron-ore" | "copper-ore" | "coal" | "stone" => 0,
            "iron-plate" | "copper-plate" | "steel-plate" => 1,
            "iron-gear-wheel" | "copper-cable" => 2,
            _ => 3,
        }
    }

    /// Select best recipe and machine for producing an item
    async fn select_recipe_and_machine(&self, item: &str) -> Result<(String, String)> {
        // Get all recipes that produce this item
        let recipes = self.chain_tracer.get_alternative_recipes(item).await?;

        if recipes.is_empty() {
            bail!("No recipe found for item: {}", item);
        }

        // For now, just pick the first recipe
        // TODO: Consider production rate, ingredients availability, tech level
        let recipe = recipes[0].clone();

        // Determine machine type from recipe category
        let recipe_data = self.recipe_db.get_recipe(&recipe)?;
        let machine_type = match recipe_data.category.as_str() {
            "smelting" => "stone-furnace",
            "crafting" => "assembling-machine-1",
            "chemistry" => "chemical-plant",
            _ => "assembling-machine-1",
        };

        Ok((recipe, machine_type.to_string()))
    }

    /// Calculate production rate for a single machine
    async fn calculate_machine_rate(&self, recipe: &str, machine_type: &str) -> Result<f64> {
        let recipe_data = self.recipe_db.get_recipe(recipe)?;
        let machine_speed = self.get_machine_speed(machine_type);

        // Items per second = output_amount / (energy_required / crafting_speed)
        let rate = recipe_data.output_amount as f64 / (recipe_data.energy_required / machine_speed);

        Ok(rate)
    }

    /// Get crafting speed for machine type
    fn get_machine_speed(&self, machine_type: &str) -> f64 {
        match machine_type {
            "stone-furnace" => 1.0,
            "steel-furnace" => 2.0,
            "electric-furnace" => 2.0,
            "assembling-machine-1" => 0.5,
            "assembling-machine-2" => 0.75,
            "assembling-machine-3" => 1.25,
            "chemical-plant" => 1.0,
            _ => 1.0,
        }
    }

    /// Calculate total resource cost for build plan
    async fn calculate_build_cost(&self, steps: &[BuildPlanStep]) -> Result<ResourceCost> {
        let mut items: HashMap<String, u32> = HashMap::new();

        for step in steps {
            if step.action == "place_entity" {
                if let Some(entity_type) = &step.entity_type {
                    // Get crafting recipe for this entity
                    let recipe = self.recipe_db.get_recipe(entity_type)?;
                    for ingredient in &recipe.ingredients {
                        *items.entry(ingredient.name.clone()).or_insert(0) += ingredient.amount;
                    }
                }
            }
        }

        Ok(ResourceCost {
            items,
            time: 0.0,  // TODO: Calculate
        })
    }

    /// Validate plan feasibility
    async fn validate_plan(
        &self,
        steps: &[BuildPlanStep],
        cost: &ResourceCost,
    ) -> Result<(bool, Vec<String>)> {
        let mut warnings = Vec::new();
        let mut feasible = true;

        // Check if player has required items
        // TODO: Query player inventory

        // Check if recipes are unlocked
        // TODO: Query technology state

        // Check if there's space to build
        // TODO: Query available build area

        if steps.is_empty() {
            warnings.push("No build steps generated".to_string());
            feasible = false;
        }

        Ok((feasible, warnings))
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlanProductionParams {
    pub item: String,
    pub rate: f64,  // Items per second
    #[serde(skip_serializing_if = "Option::is_none")]
    pub zone: Option<String>,
}
```

### Recipe Database

`agent_server/src/planner/recipe_db.rs`:
```rust
use std::collections::HashMap;
use anyhow::{Result, bail};

pub struct RecipeDatabase {
    recipes: HashMap<String, RecipeData>,
}

#[derive(Debug, Clone)]
pub struct RecipeData {
    pub name: String,
    pub category: String,
    pub energy_required: f64,
    pub ingredients: Vec<ItemStack>,
    pub output_item: String,
    pub output_amount: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ItemStack {
    pub name: String,
    pub amount: u32,
}

impl RecipeDatabase {
    pub fn new() -> Self {
        let mut recipes = HashMap::new();

        // Add core recipes (would be loaded from game data)
        recipes.insert("iron-plate".to_string(), RecipeData {
            name: "iron-plate".to_string(),
            category: "smelting".to_string(),
            energy_required: 3.2,
            ingredients: vec![ItemStack { name: "iron-ore".to_string(), amount: 1 }],
            output_item: "iron-plate".to_string(),
            output_amount: 1,
        });

        recipes.insert("iron-gear-wheel".to_string(), RecipeData {
            name: "iron-gear-wheel".to_string(),
            category: "crafting".to_string(),
            energy_required: 0.5,
            ingredients: vec![ItemStack { name: "iron-plate".to_string(), amount: 2 }],
            output_item: "iron-gear-wheel".to_string(),
            output_amount: 1,
        });

        // ... more recipes

        Self { recipes }
    }

    pub fn get_recipe(&self, name: &str) -> Result<&RecipeData> {
        self.recipes.get(name)
            .ok_or_else(|| anyhow::anyhow!("Recipe not found: {}", name))
    }
}
```

---

## Testing

### Integration Test

`agent_server/tests/production_planning_test.rs`:
```rust
#[tokio::test]
async fn test_plan_iron_gear_production() {
    let graph = create_test_graph().await;
    let chain_tracer = Arc::new(ProductionChainTracer::new(graph.clone()));
    let producer_query = Arc::new(ProducerConsumerQuery::new(graph.clone()));
    let recipe_db = Arc::new(RecipeDatabase::new());

    let planner = ProductionPlanner::new(chain_tracer, producer_query, recipe_db);

    // Plan to produce 2 iron gears per second
    let need = ProductionNeed {
        item: "iron-gear-wheel".to_string(),
        rate: 2.0,
        purpose: "For automation science production".to_string(),
    };

    let plan = planner.plan_production(need).await.unwrap();

    // Verify plan structure
    assert_eq!(plan.goal.item, "iron-gear-wheel");
    assert!(plan.feasible);
    assert!(plan.build_steps.len() > 0);

    // Should have gaps for iron-gear-wheel and iron-plate
    assert!(plan.gaps.len() >= 2);

    // Should include build steps for assemblers and furnaces
    let assembler_steps: Vec<_> = plan.build_steps.iter()
        .filter(|s| s.entity_type.as_ref().map(|t| t.contains("assembling")).unwrap_or(false))
        .collect();
    assert!(assembler_steps.len() > 0);

    let furnace_steps: Vec<_> = plan.build_steps.iter()
        .filter(|s| s.entity_type.as_ref().map(|t| t.contains("furnace")).unwrap_or(false))
        .collect();
    assert!(furnace_steps.len() > 0);
}

#[tokio::test]
async fn test_plan_with_existing_production() {
    let graph = create_test_graph().await;
    setup_existing_iron_plate_production(&graph).await;

    let planner = create_test_planner(graph).await;

    let need = ProductionNeed {
        item: "iron-gear-wheel".to_string(),
        rate: 1.0,
        purpose: "Test".to_string(),
    };

    let plan = planner.plan_production(need).await.unwrap();

    // Should only need assemblers (iron plates already produced)
    let furnace_steps: Vec<_> = plan.build_steps.iter()
        .filter(|s| s.entity_type.as_ref().map(|t| t.contains("furnace")).unwrap_or(false))
        .collect();
    assert_eq!(furnace_steps.len(), 0);
}
```

---

## Definition of Done

- [ ] Production planning algorithm implemented
- [ ] Gap detection works correctly
- [ ] Machine count calculations accurate
- [ ] Build steps generated in correct order
- [ ] Cost estimation working
- [ ] Plan validation implemented
- [ ] Handles recursive dependencies
- [ ] Integration tests pass
- [ ] Performance acceptable (< 2s for complex plans)
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Production Rate Calculations
- **Items per second** = output_amount / (energy_required / crafting_speed)
- Example: Iron plate in stone furnace = 1 / (3.2 / 1.0) = 0.3125 items/sec
- Must account for machine speed (assembler-1 = 0.5x, assembler-2 = 0.75x)

### Build Order Priorities
1. **Raw resource extraction** (miners on ore patches)
2. **Smelting** (furnaces for plates)
3. **Intermediate crafting** (gears, circuits, cables)
4. **Final products** (science packs, military)

### Gap Detection Edge Cases
- No existing production (cold start)
- Partial production (some machines exist)
- Over-production (more than needed)
- Mixed machine types (old + new furnaces)
- Idle machines (count towards capacity but not producing)

### Machine Count Calculations
- Round up (always build enough, never under)
- Add buffer (10-20% extra for safety)
- Consider efficiency losses (startup time, idle periods)
- Account for belt throughput limits

### Recursive Planning
- Ingredients need ingredients (recursive)
- Use visited set to prevent infinite loops
- Work bottom-up (resources → intermediates → final)
- Cache intermediate results

### Feasibility Validation
- **Resources**: Player has materials to build
- **Technology**: Recipes/entities unlocked
- **Space**: Area available for building
- **Power**: Sufficient power generation
- **Transport**: Belts/inserters capacity

---

## References
- `3-2-trace-production-chain-tool.md` - Production chain analysis
- `3-3-find-producers-consumers-tools.md` - Current capacity queries
- `GOAL_LIFECYCLE.md` - Planning workflows
- `.claude-rust.md` - Planning patterns
- Factorio Wiki: https://wiki.factorio.com/Tutorial:Main_bus#Calculating_belt_throughtput
