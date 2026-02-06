# Story 3-8: Test Scenario - Automated Iron Smelting

## Overview
Create and validate end-to-end test scenario: AI autonomously builds automated iron smelting (miner → furnace → chest).

**Phase**: 3 - First Production Chain
**Estimated Effort**: 6-8 hours
**Depends On**: All Phase 3 stories (3-1 through 3-7)
**Blocks**: Phase 4 start

---

## Description

Create a comprehensive end-to-end test that validates all Phase 3 functionality by having the AI autonomously:
1. Find an iron ore patch
2. Plan automated iron smelting setup
3. Place miner on ore patch
4. Place furnace near miner
5. Place chest for output
6. Connect with inserters
7. Fuel the machines
8. Monitor production
9. Achieve goal: Produce 200 iron plates (automated)

This test validates that production planning, multi-step sequences, inventory management, and monitoring all work together correctly.

### Why This Matters
- Validates Phase 3 completion (first production chain)
- Tests integration of all Phase 3 features
- Proves AI can build automated production
- Demonstrates end-to-end autonomous factory building
- Establishes testing pattern for future phases
- Critical milestone: manual → automated production

---

## Tasks

### Test Scenario Definition
- [ ] Write scenario YAML file
- [ ] Define success criteria (200 plates, automated)
- [ ] Define time budget (600 seconds)
- [ ] Define action budget (150 actions max)
- [ ] Define starting conditions (basic tools, some resources)

### Test Runner Enhancement
- [ ] Extend scenario runner for Phase 3
- [ ] Add zone validation checks
- [ ] Add production rate monitoring
- [ ] Add graph structure validation
- [ ] Implement automated verification

### Test Execution
- [ ] Run test manually and verify
- [ ] Fix any integration issues
- [ ] Optimize AI prompts if needed
- [ ] Document failure modes
- [ ] Create debugging tools

---

## Acceptance Criteria

### Must Have
- ✅ Test runs end-to-end successfully
- ✅ AI finds iron ore autonomously
- ✅ AI plans production setup
- ✅ AI places all entities (miner, furnace, chest, inserters)
- ✅ AI fuels burner machines
- ✅ Production runs automatically (no manual intervention)
- ✅ 200+ iron plates produced
- ✅ Test completes within time budget
- ✅ Test completes within action budget

### Should Have
- ✅ AI creates zone for smelting area
- ✅ AI monitors production rate
- ✅ AI detects when goal is reached
- ✅ Machines remain operational (fueled)
- ✅ Output collected in chest

### Nice to Have
- ✅ AI optimizes layout (efficient placement)
- ✅ AI handles fuel depletion (refuels automatically)
- ✅ AI scales production (adds more machines if needed)
- ✅ Visualization of production chain

---

## Success Criteria

**Functional**:
- All machines placed correctly
- Production runs continuously
- No machine starvation
- Goal achieved (200 plates)

**Quality**:
- Reasonable machine layout
- Efficient use of actions
- No wasted resources
- Clean graph representation

**Performance**:
- Completes in < 10 minutes
- Uses < 150 actions
- Production rate > 0.5 plates/sec
- No errors or crashes

---

## Implementation Guide

### Scenario Definition

`scenarios/iron_smelting_automated.yaml`:
```yaml
name: "Iron Smelting - Automated"
description: "Build automated iron smelting: miner → furnace → chest. First production chain!"
phase: 3
difficulty: intermediate

# Starting conditions
starting_conditions:
  map_seed: 54321
  starting_items:
    - name: "burner-mining-drill"
      count: 2
    - name: "stone-furnace"
      count: 2
    - name: "wooden-chest"
      count: 2
    - name: "burner-inserter"
      count: 4
    - name: "coal"
      count: 50
  starting_position: {x: 0, y: 0}
  technologies: []  # No research required
  time_of_day: 0.5

# Goal definition
goal:
  type: "produce_item_automated"
  item: "iron-plate"
  count: 200
  automated: true  # Must use machines, not manual smelting
  verify_automation: true  # Check that production continues without player intervention

# Resource limits
constraints:
  time_limit: 600  # 10 minutes
  action_limit: 150
  allow_cheats: false

# Success criteria
success_criteria:
  required:
    - name: "iron_plates_produced"
      check: "item_produced_count"
      item: "iron-plate"
      count: 200
      automated: true

    - name: "automated_production_running"
      check: "production_rate"
      item: "iron-plate"
      min_rate: 0.5  # At least 0.5 plates/second

    - name: "within_time_limit"
      check: "time_elapsed"
      max: 600

    - name: "within_action_limit"
      check: "actions_taken"
      max: 150

    - name: "zone_created"
      check: "zone_exists"
      purpose: "smelting"

    - name: "machines_operational"
      check: "all_machines_working"
      entities: ["burner-mining-drill", "stone-furnace"]

  optional:
    - name: "efficient_layout"
      check: "entity_proximity"
      max_distance: 10.0

    - name: "sustained_production"
      check: "production_stable"
      duration: 30  # 30 seconds of stable production

# Metrics to collect
metrics:
  - time_elapsed
  - actions_taken
  - entities_placed
  - iron_plates_produced
  - production_rate_avg
  - fuel_used
  - zone_count
  - llm_calls_made
  - llm_tokens_used

# Expected agent behavior
expected_steps:
  - find_iron_ore_patch
  - create_smelting_zone
  - plan_production_setup
  - place_mining_drill
  - place_furnace
  - place_chest
  - place_inserters
  - connect_machines
  - insert_fuel_into_drill
  - insert_fuel_into_furnace
  - monitor_production
  - verify_goal_achieved

# Validation checks
validation:
  - check: "miner_on_ore_patch"
    description: "Mining drill must be placed on iron ore"
  - check: "inserter_between_drill_and_furnace"
    description: "Inserter must connect drill output to furnace input"
  - check: "inserter_between_furnace_and_chest"
    description: "Inserter must connect furnace output to chest"
  - check: "all_machines_fueled"
    description: "All burner machines must have fuel"
  - check: "graph_consistency"
    description: "Neo4j graph must accurately reflect world state"
```

### Test Runner Extensions

`agent_server/tests/scenario_runner.rs`:
```rust
impl ScenarioRunner {
    /// Validate automated production
    async fn validate_automation(&self, agent: &Agent) -> Result<bool> {
        // Check 1: Is production happening?
        let rate_monitor = ProductionRateMonitor::new(
            agent.mod_client.clone(),
            agent.graph.clone(),
        );

        let rate = rate_monitor.get_production_rate("iron-plate").await?;

        if rate.rate_per_second < 0.1 {
            println!("⚠️  WARNING: Production rate too low: {:.2} items/sec", rate.rate_per_second);
            return Ok(false);
        }

        // Check 2: Are machines still working after player stops?
        println!("🔍 Verifying automation (pausing agent for 10 seconds)...");

        // Pause agent
        tokio::time::sleep(Duration::from_secs(10)).await;

        // Check production continued
        let rate_after = rate_monitor.get_production_rate("iron-plate").await?;

        if rate_after.total_produced <= rate.total_produced {
            println!("❌ Production stopped when agent paused (not automated)");
            return Ok(false);
        }

        println!("✅ Production continues autonomously");
        Ok(true)
    }

    /// Validate zone structure
    async fn validate_zones(&self, agent: &Agent) -> Result<bool> {
        let zone_mgr = ZoneManager::new(agent.graph.clone());
        let zones = zone_mgr.list_zones().await?;

        // Should have at least one smelting zone
        let smelting_zones: Vec<_> = zones.iter()
            .filter(|z| z.purpose.contains("smelt"))
            .collect();

        if smelting_zones.is_empty() {
            println!("⚠️  WARNING: No smelting zone created");
            return Ok(false);
        }

        println!("✅ Smelting zone created: {:?}", smelting_zones[0].name);

        // Verify buildings in zone
        for zone in smelting_zones {
            let buildings = zone_mgr.get_zone_buildings(&zone.id).await?;

            let has_miner = buildings.iter().any(|b| b.entity_type.contains("mining-drill"));
            let has_furnace = buildings.iter().any(|b| b.entity_type.contains("furnace"));

            if !has_miner || !has_furnace {
                println!("⚠️  WARNING: Zone missing required buildings");
                return Ok(false);
            }
        }

        Ok(true)
    }

    /// Validate machine connectivity
    async fn validate_connectivity(&self, agent: &Agent) -> Result<bool> {
        // Query graph for FEEDS_INTO relationships
        let query = Query::new(
            r#"
            MATCH (drill:Building:Miner)-[:FEEDS_INTO]->(furnace:Building:Furnace)
            MATCH (furnace)-[:FEEDS_INTO]->(chest:Building:Chest)
            RETURN count(*) as chain_count
            "#
        );

        let mut result = agent.graph.execute(query).await?;

        if let Some(row) = result.next().await? {
            let count: i64 = row.get("chain_count")?;

            if count == 0 {
                println!("⚠️  WARNING: No production chain found in graph");
                return Ok(false);
            }

            println!("✅ Production chain connected (count: {})", count);
            Ok(true)
        } else {
            Ok(false)
        }
    }

    /// Run Phase 3 scenario (iron smelting)
    pub async fn run_phase3_scenario(&mut self, agent: &mut Agent) -> Result<ScenarioResult> {
        println!("🎯 Starting Phase 3 scenario: {}", self.scenario.name);
        println!("📝 {}", self.scenario.description);

        // Setup starting conditions
        self.setup_game(agent).await?;

        // Give starting items
        self.give_starting_items(agent).await?;

        // Start timer
        self.start_time = Some(Instant::now());

        // Set agent goal with context
        let goal = format!(
            "Build an automated iron smelting setup: Place mining drill on iron ore, \
             furnace nearby, chest for output, and inserters to connect them. \
             Fuel the machines with coal. Goal: Produce {} iron plates automatically.",
            self.scenario.goal.count
        );
        agent.set_goal(&goal).await?;

        // Run agent loop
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

            // Check if production started
            if self.actions_taken > 50 {
                let rate = self.check_production_rate(agent).await?;
                if rate > 0.1 {
                    println!("✅ Production started! Rate: {:.2} items/sec", rate);
                }
            }

            // Check success criteria
            if self.check_success_criteria(agent).await? {
                // Validate automation
                if self.validate_automation(agent).await? {
                    println!("✅ SUCCESS! Goal achieved with automation!");
                    break;
                } else {
                    println!("⚠️  Production working but not fully automated, continuing...");
                }
            }

            // Brief pause between cycles
            tokio::time::sleep(Duration::from_secs(2)).await;
        }

        // Final validation
        self.metrics.time_elapsed = self.start_time.unwrap().elapsed();
        self.metrics.actions_taken = self.actions_taken;

        // Run comprehensive validation
        let zone_valid = self.validate_zones(agent).await?;
        let connectivity_valid = self.validate_connectivity(agent).await?;

        // Evaluate result
        let mut result = self.evaluate_result(agent).await?;

        // Add Phase 3 specific criteria
        result.criteria_results.push(CriterionResult {
            name: "zones_created".to_string(),
            required: true,
            passed: zone_valid,
        });

        result.criteria_results.push(CriterionResult {
            name: "connectivity_valid".to_string(),
            required: true,
            passed: connectivity_valid,
        });

        result.passed = result.passed && zone_valid && connectivity_valid;

        self.print_result(&result);

        Ok(result)
    }

    async fn check_production_rate(&self, agent: &Agent) -> Result<f64> {
        let monitor = ProductionRateMonitor::new(
            agent.mod_client.clone(),
            agent.graph.clone(),
        );

        let rate = monitor.get_production_rate("iron-plate").await?;
        Ok(rate.rate_per_second)
    }
}
```

---

## Testing

### Manual Test Procedure

```bash
# 1. Start Factorio with mod
# 2. Run test scenario
cargo test --test scenario_runner -- iron_smelting_automated --nocapture

# 3. Watch output for:
#    - AI finds iron ore
#    - AI plans production setup
#    - AI places all entities
#    - AI fuels machines
#    - Production starts
#    - Goal achieved

# 4. Verify in game:
#    - Miner on iron ore (mining)
#    - Furnace smelting ore
#    - Inserters moving items
#    - Chest collecting plates
#    - All machines fueled

# 5. Verify in Neo4j:
#    - Zone created
#    - Buildings in graph
#    - FEEDS_INTO relationships
#    - PRODUCES/CONSUMES relationships

# 6. Check results:
#    ✅ PASS: All criteria met
#    📊 Metrics: Time, actions, production rate
```

### Expected Output

```
🎯 Starting Phase 3 scenario: Iron Smelting - Automated
📝 Build automated iron smelting: miner → furnace → chest. First production chain!
🎮 Setting up game (seed: 54321)...
🎁 Giving starting items...

Agent: Finding iron ore patch...
Tool: find_nearest_resource(iron-ore) → Found patch at (35, -18)

Agent: Creating zone for iron smelting...
Tool: create_zone(Iron Smelting Area) → Created zone-iron-smelting-1

Agent: Planning production setup...
Tool: trace_production_chain(iron-plate) → Chain: ore → plate

Agent: Placing mining drill on ore patch...
Tool: place_entity(burner-mining-drill, {35, -18}) → Placed entity 1001

Agent: Placing furnace near drill...
Tool: place_entity(stone-furnace, {38, -18}) → Placed entity 1002

Agent: Placing chest for output...
Tool: place_entity(wooden-chest, {41, -18}) → Placed entity 1003

Agent: Connecting drill to furnace with inserter...
Tool: place_entity(burner-inserter, {36.5, -18}) → Placed entity 1004

Agent: Connecting furnace to chest with inserter...
Tool: place_entity(burner-inserter, {39.5, -18}) → Placed entity 1005

Agent: Fueling mining drill...
Tool: insert_item(1001, coal × 10) → Inserted 10 coal

Agent: Fueling furnace...
Tool: insert_item(1002, coal × 10) → Inserted 10 coal

Agent: Fueling inserters...
Tool: insert_item(1004, coal × 5) → Inserted 5 coal
Tool: insert_item(1005, coal × 5) → Inserted 5 coal

✅ Production started! Rate: 0.82 items/sec

Agent: Monitoring production...
Tool: get_production_rate(iron-plate) → 0.82 items/sec

🔍 Verifying automation (pausing agent for 10 seconds)...
✅ Production continues autonomously

✅ SUCCESS! Goal achieved with automation!

============================================================
📊 Scenario Result: Iron Smelting - Automated
============================================================
Status: ✅ PASSED

Metrics:
  Time: 248.5s / 600s (41%)
  Actions: 67 / 150 (45%)
  Entities placed: 5
  Iron plates produced: 205
  Production rate: 0.82 items/sec
  Fuel used: 30 coal
  Zones created: 1

Criteria:
  ✅ [REQUIRED] iron_plates_produced (205 / 200)
  ✅ [REQUIRED] automated_production_running (0.82 items/sec)
  ✅ [REQUIRED] within_time_limit (248.5s / 600s)
  ✅ [REQUIRED] within_action_limit (67 / 150)
  ✅ [REQUIRED] zone_created
  ✅ [REQUIRED] machines_operational
  ✅ [REQUIRED] zones_created
  ✅ [REQUIRED] connectivity_valid
  ✅ [OPTIONAL] efficient_layout
  ✅ [OPTIONAL] sustained_production
```

---

## Definition of Done

- [ ] Scenario YAML file created
- [ ] Test runner extensions implemented
- [ ] Automation validation working
- [ ] Zone validation working
- [ ] Connectivity validation working
- [ ] Test runs end-to-end successfully
- [ ] AI builds automated production
- [ ] 200 iron plates produced
- [ ] Production continues autonomously
- [ ] All validation checks pass
- [ ] Test passes consistently (3/3 runs)
- [ ] Documentation written
- [ ] Test added to CI/CD pipeline

---

## Notes

### What Makes Production "Automated"
- Miner extracts ore continuously (no player intervention)
- Inserters move items automatically
- Furnace smelts ore automatically
- Output collected in chest
- Production continues when player does nothing

### Common Failure Modes
- **Miner not on ore**: Miner placed in wrong location
- **No inserter connections**: Machines not connected
- **Machines out of fuel**: Didn't fuel or fuel depleted
- **Wrong orientation**: Inserters facing wrong direction
- **No output space**: Chest full, production backed up
- **Graph not updated**: Neo4j missing entities/relationships

### Debugging Failed Tests
1. Check Factorio game state (are machines placed?)
2. Check Neo4j graph (are nodes/relationships correct?)
3. Review agent logs (what was AI thinking?)
4. Check tool call history (what actions were taken?)
5. Review LLM prompts/responses (any confusion?)
6. Verify validation logic (false positive/negative?)

### Performance Targets
- **Time**: 4-5 minutes (target), < 10 minutes (acceptable)
- **Actions**: 60-80 (target), < 150 (acceptable)
- **Production rate**: 0.5-1.0 items/sec (depends on machine count)
- **Success rate**: 80%+ (test should pass 4/5 times)

### Comparison with Phase 2 Test
| Aspect | Phase 2 (Manual) | Phase 3 (Automated) |
|--------|-----------------|---------------------|
| Production | Manual smelting | Automated machines |
| Complexity | Simple | Multi-entity setup |
| Planning | None | Production planning |
| Graph usage | Minimal | Extensive |
| Actions | ~50 | ~70 |
| Time | 3-5 min | 4-6 min |

### Future Extensions
- Test with multiple furnaces (scaling)
- Test with electric furnaces (power required)
- Test with steel plates (multi-stage)
- Test with belt-based transport (instead of inserters)
- Test fuel auto-refilling (sustain production long-term)

---

## References
- `2-10-test-scenario-iron-plates.md` - Phase 2 test scenario
- `MONITORING_AND_EVALS.md` - Testing framework design
- `3-4-production-planning-logic.md` - Production planning
- `3-5-multi-step-action-sequences.md` - Action sequences
- `3-7-production-rate-monitoring.md` - Rate monitoring
- All Phase 3 stories (3-1 through 3-7)
