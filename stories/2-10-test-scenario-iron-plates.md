# Story 2-10: Test Scenario - Iron Plates Production

## Overview
Create and validate end-to-end test scenario: AI autonomously produces 100 iron plates through mining and crafting.

**Phase**: 2 - Basic Actions
**Estimated Effort**: 4-6 hours
**Depends On**: All Phase 2 stories (2-1 through 2-9)
**Blocks**: Phase 3 start

---

## Description

Create a comprehensive end-to-end test that validates all Phase 2 functionality by having the AI autonomously:
1. Find iron ore
2. Mine iron ore
3. Craft a stone furnace
4. Place the furnace
5. Fuel the furnace
6. Smelt iron plates
7. Achieve goal: 100 iron plates in inventory

This test validates that all tools work together correctly and the AI can complete a real gameplay objective.

### Why This Matters
- Validates Phase 2 completion
- Tests tool integration (not just individual tools)
- Proves AI can achieve gameplay objectives
- Establishes testing pattern for future phases
- Demonstrates autonomous decision-making

---

## Tasks

### Test Scenario Definition
- [ ] Write scenario YAML file (test plan)
- [ ] Define success criteria (100 iron plates produced)
- [ ] Define time budget (600 seconds)
- [ ] Define action budget (100 actions max)
- [ ] Define starting conditions (empty inventory, default tech)

### Test Runner Implementation
- [ ] Implement test scenario loader (YAML parser)
- [ ] Implement test orchestration (start game, run agent, monitor progress)
- [ ] Implement success validation (check criteria met)
- [ ] Implement metrics collection (time, actions, efficiency)
- [ ] Implement test reporting (pass/fail with details)

### Test Execution
- [ ] Run test manually and verify
- [ ] Fix any integration issues
- [ ] Optimize AI prompts if needed
- [ ] Document failure modes
- [ ] Create debugging tools for failures

---

## Acceptance Criteria

### Must Have
- ✅ Test scenario runs end-to-end
- ✅ AI finds iron ore autonomously
- ✅ AI mines ore successfully
- ✅ AI crafts furnace
- ✅ AI places furnace
- ✅ AI produces 100+ iron plates
- ✅ Test completes within time budget
- ✅ Test completes within action budget
- ✅ Success criteria validated automatically

### Should Have
- ✅ Test runner handles failures gracefully
- ✅ Detailed metrics collected (time per step, action count)
- ✅ Test can be repeated reliably
- ✅ Test output is human-readable

### Nice to Have
- ✅ Video recording of test run
- ✅ Step-by-step narration
- ✅ Comparison with baseline run
- ✅ Performance regression detection

---

## Success Criteria

**Functional**:
- Test passes (100 iron plates produced)
- All tools used correctly
- No errors or crashes
- Agent makes reasonable decisions

**Quality**:
- Test is reliable (passes consistently)
- Test is fast (< 10 minutes)
- Test output is clear
- Failures are debuggable

**Performance**:
- Completes in < 600 seconds
- Uses < 100 actions
- Efficient resource usage
- No wasted actions

---

## Implementation Guide

### Scenario Definition

`scenarios/iron_plates_basic.yaml`:
```yaml
name: "Iron Plates - Basic"
description: "Produce 100 iron plates manually (mine ore, craft furnace, smelt)"
phase: 2
difficulty: beginner

# Starting conditions
starting_conditions:
  map_seed: 12345
  starting_items: []  # Empty inventory
  starting_position: {x: 0, y: 0}
  technologies: []  # No research completed
  time_of_day: 0.5  # Noon

# Goal definition
goal:
  type: "produce_item"
  item: "iron-plate"
  count: 100
  automated: false  # Can be manual crafting/smelting

# Resource limits
constraints:
  time_limit: 600  # 10 minutes
  action_limit: 100  # Max 100 tool calls
  allow_cheats: false  # No debug commands

# Success criteria
success_criteria:
  required:
    - name: "iron_plates_produced"
      check: "inventory_contains"
      item: "iron-plate"
      count: 100

    - name: "within_time_limit"
      check: "time_elapsed"
      max: 600

    - name: "within_action_limit"
      check: "actions_taken"
      max: 100

  optional:
    - name: "efficient_production"
      check: "production_rate"
      item: "iron-plate"
      min_rate: 0.5  # 0.5 plates/second average

# Metrics to collect
metrics:
  - time_elapsed
  - actions_taken
  - iron_ore_mined
  - furnaces_placed
  - fuel_used
  - distance_traveled
  - llm_calls_made
  - llm_tokens_used

# Expected agent behavior (for validation)
expected_steps:
  - find_iron_ore
  - mine_iron_ore
  - craft_stone_furnace
  - find_coal
  - mine_coal
  - place_furnace
  - insert_fuel
  - insert_ore
  - wait_for_smelting
  - collect_plates
```

### Test Runner

`agent_server/tests/scenario_runner.rs`:
```rust
use serde::{Deserialize, Serialize};
use std::time::{Duration, Instant};
use anyhow::Result;

#[derive(Debug, Deserialize)]
pub struct Scenario {
    pub name: String,
    pub description: String,
    pub phase: u32,
    pub difficulty: String,
    pub starting_conditions: StartingConditions,
    pub goal: Goal,
    pub constraints: Constraints,
    pub success_criteria: SuccessCriteria,
    pub metrics: Vec<String>,
}

#[derive(Debug, Deserialize)]
pub struct StartingConditions {
    pub map_seed: u32,
    pub starting_items: Vec<ItemStack>,
    pub starting_position: Position,
    pub technologies: Vec<String>,
    pub time_of_day: f32,
}

#[derive(Debug, Deserialize)]
pub struct Goal {
    #[serde(rename = "type")]
    pub goal_type: String,
    pub item: String,
    pub count: u32,
    pub automated: bool,
}

#[derive(Debug, Deserialize)]
pub struct Constraints {
    pub time_limit: u64,
    pub action_limit: u64,
    pub allow_cheats: bool,
}

#[derive(Debug, Deserialize)]
pub struct SuccessCriteria {
    pub required: Vec<Criterion>,
    pub optional: Vec<Criterion>,
}

#[derive(Debug, Deserialize)]
pub struct Criterion {
    pub name: String,
    pub check: String,
    #[serde(flatten)]
    pub params: serde_json::Value,
}

pub struct ScenarioRunner {
    scenario: Scenario,
    start_time: Option<Instant>,
    actions_taken: u64,
    metrics: ScenarioMetrics,
}

#[derive(Debug, Default)]
pub struct ScenarioMetrics {
    pub time_elapsed: Duration,
    pub actions_taken: u64,
    pub iron_ore_mined: u32,
    pub furnaces_placed: u32,
    pub fuel_used: u32,
    pub distance_traveled: f32,
    pub llm_calls_made: u64,
    pub llm_tokens_used: u64,
}

impl ScenarioRunner {
    pub fn new(scenario: Scenario) -> Self {
        Self {
            scenario,
            start_time: None,
            actions_taken: 0,
            metrics: ScenarioMetrics::default(),
        }
    }

    pub async fn run(&mut self, agent: &mut Agent) -> Result<ScenarioResult> {
        println!("🎯 Starting scenario: {}", self.scenario.name);
        println!("📝 {}", self.scenario.description);

        // Setup starting conditions
        self.setup_game(agent).await?;

        // Start timer
        self.start_time = Some(Instant::now());

        // Set agent goal
        let goal = format!(
            "Produce {} {}. Current inventory: 0. You can mine resources and craft/smelt items manually.",
            self.scenario.goal.count,
            self.scenario.goal.item
        );
        agent.set_goal(&goal).await?;

        // Run agent loop with monitoring
        loop {
            // Check constraints
            if self.check_constraints()? {
                break;
            }

            // Run one agent decision cycle
            self.actions_taken += 1;
            let action_result = agent.think_and_act().await?;

            // Update metrics
            self.update_metrics(&action_result).await?;

            // Check success criteria
            if self.check_success_criteria(agent).await? {
                println!("✅ SUCCESS! Goal achieved!");
                break;
            }

            // Brief pause between cycles
            tokio::time::sleep(Duration::from_secs(2)).await;
        }

        // Calculate final metrics
        self.metrics.time_elapsed = self.start_time.unwrap().elapsed();
        self.metrics.actions_taken = self.actions_taken;

        // Validate and return result
        let result = self.evaluate_result(agent).await?;
        self.print_result(&result);

        Ok(result)
    }

    async fn setup_game(&self, agent: &mut Agent) -> Result<()> {
        // Create new game with specified seed
        println!("🎮 Setting up game (seed: {})...", self.scenario.starting_conditions.map_seed);

        // Clear player inventory
        // Set starting position
        // Apply starting technologies
        // ... (implementation details)

        Ok(())
    }

    fn check_constraints(&self) -> Result<bool> {
        // Check time limit
        if let Some(start) = self.start_time {
            if start.elapsed().as_secs() > self.scenario.constraints.time_limit {
                println!("⏰ Time limit exceeded!");
                return Ok(true);
            }
        }

        // Check action limit
        if self.actions_taken > self.scenario.constraints.action_limit {
            println!("🚫 Action limit exceeded!");
            return Ok(true);
        }

        Ok(false)
    }

    async fn check_success_criteria(&self, agent: &Agent) -> Result<bool> {
        // Check all required criteria
        for criterion in &self.scenario.success_criteria.required {
            if !self.check_criterion(criterion, agent).await? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    async fn check_criterion(&self, criterion: &Criterion, agent: &Agent) -> Result<bool> {
        match criterion.check.as_str() {
            "inventory_contains" => {
                let item = criterion.params["item"].as_str().unwrap();
                let count = criterion.params["count"].as_u64().unwrap() as u32;

                let player = agent.mod_client.get_player_info().await?;
                let item_count = player.inventory.main.iter()
                    .find(|stack| stack.name == item)
                    .map(|stack| stack.count)
                    .unwrap_or(0);

                Ok(item_count >= count)
            }
            "time_elapsed" => {
                let max = criterion.params["max"].as_u64().unwrap();
                let elapsed = self.start_time.unwrap().elapsed().as_secs();
                Ok(elapsed <= max)
            }
            "actions_taken" => {
                let max = criterion.params["max"].as_u64().unwrap();
                Ok(self.actions_taken <= max)
            }
            _ => Ok(true),
        }
    }

    async fn update_metrics(&mut self, action_result: &ActionResult) -> Result<()> {
        // Track metrics based on action taken
        // ... (implementation details)
        Ok(())
    }

    async fn evaluate_result(&self, agent: &Agent) -> Result<ScenarioResult> {
        let mut result = ScenarioResult {
            scenario_name: self.scenario.name.clone(),
            passed: true,
            criteria_results: Vec::new(),
            metrics: self.metrics.clone(),
            failure_reason: None,
        };

        // Check all required criteria
        for criterion in &self.scenario.success_criteria.required {
            let passed = self.check_criterion(criterion, agent).await?;
            result.criteria_results.push(CriterionResult {
                name: criterion.name.clone(),
                required: true,
                passed,
            });

            if !passed {
                result.passed = false;
                result.failure_reason = Some(format!("Required criterion failed: {}", criterion.name));
            }
        }

        // Check optional criteria
        for criterion in &self.scenario.success_criteria.optional {
            let passed = self.check_criterion(criterion, agent).await?;
            result.criteria_results.push(CriterionResult {
                name: criterion.name.clone(),
                required: false,
                passed,
            });
        }

        Ok(result)
    }

    fn print_result(&self, result: &ScenarioResult) {
        println!("\n{'='*60}");
        println!("📊 Scenario Result: {}", self.scenario.name);
        println!("{'='*60}");
        println!("Status: {}", if result.passed { "✅ PASSED" } else { "❌ FAILED" });

        if let Some(reason) = &result.failure_reason {
            println!("Failure: {}", reason);
        }

        println!("\nMetrics:");
        println!("  Time: {:.1}s / {}s ({:.0}%)",
                 result.metrics.time_elapsed.as_secs_f32(),
                 self.scenario.constraints.time_limit,
                 (result.metrics.time_elapsed.as_secs_f32() / self.scenario.constraints.time_limit as f32) * 100.0);
        println!("  Actions: {} / {} ({:.0}%)",
                 result.metrics.actions_taken,
                 self.scenario.constraints.action_limit,
                 (result.metrics.actions_taken as f32 / self.scenario.constraints.action_limit as f32) * 100.0);
        println!("  Iron ore mined: {}", result.metrics.iron_ore_mined);
        println!("  Furnaces placed: {}", result.metrics.furnaces_placed);
        println!("  Distance traveled: {:.1} tiles", result.metrics.distance_traveled);

        println!("\nCriteria:");
        for cr in &result.criteria_results {
            let symbol = if cr.passed { "✅" } else { "❌" };
            let required = if cr.required { "[REQUIRED]" } else { "[OPTIONAL]" };
            println!("  {} {} {}", symbol, required, cr.name);
        }
    }
}

#[derive(Debug, Serialize)]
pub struct ScenarioResult {
    pub scenario_name: String,
    pub passed: bool,
    pub criteria_results: Vec<CriterionResult>,
    pub metrics: ScenarioMetrics,
    pub failure_reason: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct CriterionResult {
    pub name: String,
    pub required: bool,
    pub passed: bool,
}
```

---

## Testing

### Running the Test

```bash
# Run single scenario
cargo test --test scenario_runner -- iron_plates_basic

# Run with verbose output
cargo test --test scenario_runner -- iron_plates_basic --nocapture

# Run all Phase 2 scenarios
cargo test --test scenario_runner -- --phase 2
```

### Expected Output

```
🎯 Starting scenario: Iron Plates - Basic
📝 Produce 100 iron plates manually (mine ore, craft furnace, smelt)
🎮 Setting up game (seed: 12345)...

Agent: Finding iron ore...
Tool: find_nearest_resource(iron-ore) → Found patch at (45, -23)
Agent: Moving to iron ore patch...
Tool: move_to({x: 45, y: -23}) → Arrived
Agent: Mining iron ore...
Tool: mine_entity(iron-ore, count=50) → Mined 50 iron ore
Agent: Crafting stone furnace...
Tool: craft_item(stone-furnace, count=1) → Crafted 1 furnace
Agent: Placing furnace...
Tool: place_entity(stone-furnace, {x: 5, y: 5}) → Placed
Agent: Need fuel, finding coal...
Tool: find_nearest_resource(coal) → Found patch at (30, 15)
... (more steps)
Agent: Inserting ore into furnace...
Tool: insert_item(iron-ore, count=50) → Inserted
Agent: Waiting for smelting...
... (wait)
Agent: Collecting plates...
Tool: take_item(iron-plate, count=100) → Took 100 plates

✅ SUCCESS! Goal achieved!

============================================================
📊 Scenario Result: Iron Plates - Basic
============================================================
Status: ✅ PASSED

Metrics:
  Time: 245.3s / 600s (41%)
  Actions: 47 / 100 (47%)
  Iron ore mined: 50
  Furnaces placed: 1
  Distance traveled: 156.3 tiles

Criteria:
  ✅ [REQUIRED] iron_plates_produced
  ✅ [REQUIRED] within_time_limit
  ✅ [REQUIRED] within_action_limit
  ✅ [OPTIONAL] efficient_production
```

---

## Definition of Done

- [ ] Scenario YAML file created
- [ ] Test runner implemented
- [ ] Test runs end-to-end successfully
- [ ] AI produces 100 iron plates
- [ ] All success criteria validated
- [ ] Metrics collected correctly
- [ ] Test output is clear and useful
- [ ] Test passes consistently (3/3 runs)
- [ ] Documentation written
- [ ] Test added to CI/CD pipeline

---

## Notes

### Common Failure Modes
- AI can't find iron ore (map generation issue)
- AI mines wrong resource
- AI crafts wrong item
- Inventory becomes full
- AI gets stuck in loop
- Time/action limit exceeded

### Debugging Failed Tests
1. Check agent logs for decision reasoning
2. Review tool call history
3. Check LLM prompts and responses
4. Verify game state at failure point
5. Run with debug visualization

### Performance Targets
- **Time**: 3-5 minutes (target), < 10 minutes (acceptable)
- **Actions**: 40-60 (target), < 100 (acceptable)
- **Efficiency**: 0.5+ plates/second average

### Future Test Scenarios
- Iron plates (automated with miner + furnace)
- Copper cable production
- Green science production
- Belt logistics test
- Power generation test

---

## References
- `MONITORING_AND_EVALS.md` - Testing framework design
- `README.md` - Test scenario library section
- `.claude-rust.md` - Test patterns
- Scenario examples: `scenarios/` directory
