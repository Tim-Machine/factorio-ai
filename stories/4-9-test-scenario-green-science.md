# Story 4-9: Test Scenario - Green Science Production

## Overview
Create comprehensive end-to-end test: AI autonomously produces green science packs (complete multi-stage production chain).

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 10-12 hours
**Depends On**: All Phase 4 stories (4-1 through 4-8)
**Blocks**: Phase 5 start

---

## Description

Create the ultimate Phase 4 test scenario that validates all functionality by having the AI autonomously build a complete green science (automation science pack) production chain from scratch. This requires:
1. Research automation technology
2. Set up iron mining and smelting
3. Set up copper mining and smelting
4. Produce iron gears (iron plates → gears)
5. Produce copper cables (copper plates → cables)
6. Assemble automation science packs (gears + cables → science packs)
7. Use belts and inserters for material transport
8. Achieve goal: 60 automation science packs

This is the most complex test yet, requiring multi-zone coordination, belt logistics, inserter placement, research planning, and bottleneck resolution.

### Why This Matters
- Validates complete Phase 4 functionality
- Proves AI can build complex multi-stage production
- Tests all new Phase 4 features together
- Demonstrates autonomous factory capability
- Establishes pattern for future phases
- Critical milestone: simple → complex production

---

## Tasks

### Test Scenario Definition
- [ ] Write comprehensive scenario YAML
- [ ] Define success criteria (60 science packs, automated)
- [ ] Define time budget (900 seconds / 15 minutes)
- [ ] Define action budget (300 actions)
- [ ] Define starting conditions (basic materials, some tech)

### Test Runner Enhancement
- [ ] Extend scenario runner for Phase 4
- [ ] Add multi-zone validation
- [ ] Add belt network validation
- [ ] Add inserter connectivity validation
- [ ] Add research progression validation
- [ ] Add bottleneck detection validation

### Test Execution
- [ ] Run test manually and verify
- [ ] Fix integration issues
- [ ] Optimize AI prompts and planning
- [ ] Document failure modes
- [ ] Create comprehensive debugging tools

---

## Acceptance Criteria

### Must Have
- ✅ AI researches automation technology
- ✅ AI builds complete iron production chain (mine → smelt → process)
- ✅ AI builds complete copper production chain (mine → smelt → process)
- ✅ AI produces iron gears in assemblers
- ✅ AI produces copper cables in assemblers
- ✅ AI assembles automation science packs
- ✅ AI uses belts to connect buildings
- ✅ AI uses inserters for material transfer
- ✅ AI creates and manages multiple zones
- ✅ 60+ automation science packs produced
- ✅ Production fully automated (no manual intervention)
- ✅ Test completes within time/action budgets

### Should Have
- ✅ AI optimizes zone layout
- ✅ AI detects and resolves bottlenecks
- ✅ AI balances production rates across stages
- ✅ All machines remain operational (fueled/powered)
- ✅ Production continues stably
- ✅ Graph accurately represents factory state

### Nice to Have
- ✅ AI scales production (adds machines if needed)
- ✅ AI implements belt main bus architecture
- ✅ AI handles resource depletion gracefully
- ✅ Visualization of complete production network

---

## Success Criteria

**Functional**:
- All production stages working
- Complete material flow from ore to science
- All automation features used correctly
- Goal achieved (60 science packs)

**Quality**:
- Reasonable factory layout
- Efficient resource usage
- No permanent bottlenecks
- Clean graph representation

**Performance**:
- Completes in < 15 minutes
- Uses < 300 actions
- Production rate > 0.5 packs/min
- No crashes or errors

---

## Implementation Guide

### Scenario Definition

`scenarios/green_science_production.yaml`:
```yaml
name: "Green Science - Complete Automation"
description: "Build complete automated green science production: ore → plates → gears/cables → science packs. Ultimate Phase 4 test!"
phase: 4
difficulty: advanced

# Starting conditions
starting_conditions:
  map_seed: 99999
  starting_items:
    # Basic construction materials
    - name: "burner-mining-drill"
      count: 4
    - name: "stone-furnace"
      count: 8
    - name: "assembling-machine-1"
      count: 6
    - name: "burner-inserter"
      count: 20
    - name: "transport-belt"
      count: 200
    - name: "wooden-chest"
      count: 10
    # Initial fuel and materials
    - name: "coal"
      count: 100
    - name: "iron-plate"
      count: 50
    - name: "copper-plate"
      count: 50
    # Science packs to research automation
    - name: "automation-science-pack"
      count: 10
  starting_position: {x: 0, y: 0}
  technologies: []  # Must research automation
  time_of_day: 0.5

# Goal definition
goal:
  type: "produce_item_automated"
  item: "automation-science-pack"
  count: 60
  automated: true
  verify_automation: true
  verify_production_chain: true  # Must have complete chain

# Resource limits
constraints:
  time_limit: 900  # 15 minutes
  action_limit: 300  # More actions needed for complex setup
  allow_cheats: false

# Success criteria
success_criteria:
  required:
    - name: "science_packs_produced"
      check: "item_produced_count"
      item: "automation-science-pack"
      count: 60
      automated: true

    - name: "automation_researched"
      check: "technology_researched"
      technology: "automation"

    - name: "complete_production_chain"
      check: "production_chain_exists"
      item: "automation-science-pack"
      depth: 5  # Ore → Plates → Gears/Cables → Science

    - name: "multiple_zones_created"
      check: "zone_count"
      min_zones: 3  # At least: mining, smelting, assembly

    - name: "belt_network_exists"
      check: "belt_count"
      min_belts: 20

    - name: "inserters_placed"
      check: "inserter_count"
      min_inserters: 10

    - name: "automated_production_running"
      check: "production_rate"
      item: "automation-science-pack"
      min_rate: 0.5  # At least 0.5 packs/minute

    - name: "within_time_limit"
      check: "time_elapsed"
      max: 900

    - name: "within_action_limit"
      check: "actions_taken"
      max: 300

    - name: "machines_operational"
      check: "all_machines_working"
      entities: ["burner-mining-drill", "stone-furnace", "assembling-machine-1"]

    - name: "no_critical_bottlenecks"
      check: "bottleneck_count"
      max_bottlenecks: 2  # Allow minor bottlenecks
      min_efficiency: 0.6

  optional:
    - name: "efficient_layout"
      check: "factory_efficiency"
      target: 0.8

    - name: "balanced_production"
      check: "production_balanced"
      tolerance: 0.2

    - name: "sustained_production"
      check: "production_stable"
      duration: 60

    - name: "optimal_zone_placement"
      check: "zone_spacing"
      max_distance: 50.0

# Metrics to collect
metrics:
  - time_elapsed
  - actions_taken
  - entities_placed
  - zones_created
  - belts_placed
  - inserters_placed
  - iron_ore_mined
  - copper_ore_mined
  - iron_plates_produced
  - copper_plates_produced
  - iron_gears_produced
  - copper_cables_produced
  - science_packs_produced
  - production_rate_avg
  - bottlenecks_detected
  - bottlenecks_resolved
  - technologies_researched
  - llm_calls_made
  - llm_tokens_used

# Expected agent behavior
expected_steps:
  # Phase 1: Research
  - plan_research_path
  - start_research_automation
  - wait_for_research

  # Phase 2: Iron Chain
  - find_iron_ore_patch
  - create_iron_zone
  - plan_iron_production
  - place_iron_miners
  - place_iron_furnaces
  - connect_iron_chain_with_inserters
  - fuel_iron_machines

  # Phase 3: Copper Chain
  - find_copper_ore_patch
  - create_copper_zone
  - plan_copper_production
  - place_copper_miners
  - place_copper_furnaces
  - connect_copper_chain_with_inserters
  - fuel_copper_machines

  # Phase 4: Gear Production
  - create_gear_zone
  - place_gear_assemblers
  - set_gear_recipes
  - connect_iron_plates_to_assemblers_with_belts
  - connect_inserters_for_gears

  # Phase 5: Cable Production
  - create_cable_zone
  - place_cable_assemblers
  - set_cable_recipes
  - connect_copper_plates_to_assemblers_with_belts
  - connect_inserters_for_cables

  # Phase 6: Science Pack Assembly
  - create_science_zone
  - place_science_assemblers
  - set_science_pack_recipes
  - route_gears_to_science_assemblers
  - route_cables_to_science_assemblers
  - connect_inserters_for_science
  - place_output_chests

  # Phase 7: Monitor and Optimize
  - monitor_production_rates
  - detect_bottlenecks
  - resolve_bottlenecks
  - scale_production_if_needed
  - verify_goal_achieved

# Validation checks
validation:
  - check: "research_completed"
    description: "Automation technology must be researched"
  - check: "iron_chain_operational"
    description: "Iron ore → plates → gears production working"
  - check: "copper_chain_operational"
    description: "Copper ore → plates → cables production working"
  - check: "science_assembly_operational"
    description: "Gears + cables → science packs working"
  - check: "belt_connectivity"
    description: "All production stages connected with belts"
  - check: "inserter_connectivity"
    description: "All machines connected with inserters"
  - check: "all_zones_active"
    description: "All zones have active production"
  - check: "graph_consistency"
    description: "Neo4j graph accurately reflects factory state"
  - check: "no_orphaned_machines"
    description: "All machines are part of production network"
  - check: "fuel_sustainable"
    description: "Machines remain fueled throughout production"
```

### Test Runner Extensions

`agent_server/tests/scenario_runner.rs`:
```rust
impl ScenarioRunner {
    /// Run Phase 4 scenario (green science)
    pub async fn run_phase4_scenario(&mut self, agent: &mut Agent) -> Result<ScenarioResult> {
        println!("🎯 Starting Phase 4 scenario: {}", self.scenario.name);
        println!("📝 {}", self.scenario.description);
        println!("⚠️  This is a complex multi-stage test. Estimated time: 10-15 minutes.");

        // Setup game
        self.setup_game(agent).await?;
        self.give_starting_items(agent).await?;

        // Start timer
        self.start_time = Some(Instant::now());

        // Set comprehensive goal
        let goal = format!(
            "You must build a complete automated green science (automation science pack) production chain. \
             \n\nSteps:\
             \n1. Research 'automation' technology (you have 10 packs to start)\
             \n2. Find iron and copper ore patches\
             \n3. Set up iron production: miners → furnaces → gears (in assemblers)\
             \n4. Set up copper production: miners → furnaces → cables (in assemblers)\
             \n5. Set up science pack assembly: gears + cables → science packs\
             \n6. Use belts to transport materials between stages\
             \n7. Use inserters to move items between machines\
             \n8. Create zones for organization (mining, smelting, assembly)\
             \n9. Monitor production and fix bottlenecks\
             \n\nGoal: Produce {} automation science packs automatically.\
             \n\nYou have {} minutes and {} actions. This is the ultimate test!",
            self.scenario.goal.count,
            self.scenario.constraints.time_limit / 60,
            self.scenario.constraints.action_limit
        );

        agent.set_goal(&goal).await?;

        // Main loop with progress tracking
        let mut last_progress_check = Instant::now();
        let mut production_started = false;

        loop {
            // Check constraints
            if self.check_constraints()? {
                println!("⚠️  Resource limit reached");
                break;
            }

            // Run agent decision cycle
            self.actions_taken += 1;
            println!("\n--- Action {}/{} ---", self.actions_taken, self.scenario.constraints.action_limit);

            let action_result = agent.think_and_act().await?;
            self.update_metrics(&action_result).await?;

            // Progress monitoring (every 30 seconds)
            if last_progress_check.elapsed().as_secs() >= 30 {
                self.print_progress_report(agent).await?;
                last_progress_check = Instant::now();

                // Check if production started
                if !production_started {
                    let rate = self.check_production_rate(agent).await?;
                    if rate > 0.01 {
                        println!("✅ Production started! Rate: {:.2} items/min", rate * 60.0);
                        production_started = true;
                    }
                }
            }

            // Check success criteria
            if self.check_success_criteria(agent).await? {
                println!("✅ SUCCESS! Goal achieved!");

                // Final validation
                if self.validate_complete_system(agent).await? {
                    println!("✅ System validation passed!");
                    break;
                } else {
                    println!("⚠️  Goal met but system validation failed, continuing...");
                }
            }

            // Brief pause
            tokio::time::sleep(Duration::from_secs(3)).await;
        }

        // Final metrics
        self.metrics.time_elapsed = self.start_time.unwrap().elapsed();
        self.metrics.actions_taken = self.actions_taken;

        // Comprehensive validation
        println!("\n{'='*60}");
        println!("Running comprehensive validation...");
        let validation_results = self.run_comprehensive_validation(agent).await?;

        // Evaluate result
        let mut result = self.evaluate_result(agent).await?;
        result.criteria_results.extend(validation_results);

        self.print_detailed_result(&result, agent).await?;

        Ok(result)
    }

    /// Print progress report
    async fn print_progress_report(&self, agent: &Agent) -> Result<()> {
        println!("\n{'='*60}");
        println!("📊 Progress Report");
        println!("{'='*60}");
        println!("Time: {:.1}s / {}s", self.start_time.unwrap().elapsed().as_secs_f32(), self.scenario.constraints.time_limit);
        println!("Actions: {} / {}", self.actions_taken, self.scenario.constraints.action_limit);

        // Check zones
        let zones = self.query_zones(agent).await?;
        println!("Zones: {}", zones.len());

        // Check production rates
        let science_rate = self.check_production_rate(agent).await?;
        println!("Science production: {:.2} packs/min", science_rate * 60.0);

        // Check bottlenecks
        let bottlenecks = agent.mod_client.find_bottlenecks(FindBottlenecksParams {
            zone: None,
            threshold: Some(0.5),
        }).await?;
        println!("Bottlenecks: {}", bottlenecks.total_found);

        Ok(())
    }

    /// Run comprehensive validation
    async fn run_comprehensive_validation(&self, agent: &Agent) -> Result<Vec<CriterionResult>> {
        let mut results = Vec::new();

        // Validate research
        let research_valid = self.validate_research(agent).await?;
        results.push(CriterionResult {
            name: "research_validated".to_string(),
            required: true,
            passed: research_valid,
        });

        // Validate production chains
        let chains_valid = self.validate_production_chains(agent).await?;
        results.push(CriterionResult {
            name: "production_chains_validated".to_string(),
            required: true,
            passed: chains_valid,
        });

        // Validate zones
        let zones_valid = self.validate_zones(agent).await?;
        results.push(CriterionResult {
            name: "zones_validated".to_string(),
            required: true,
            passed: zones_valid,
        });

        // Validate belt network
        let belts_valid = self.validate_belt_network(agent).await?;
        results.push(CriterionResult {
            name: "belt_network_validated".to_string(),
            required: true,
            passed: belts_valid,
        });

        // Validate inserter connectivity
        let inserters_valid = self.validate_inserter_connectivity(agent).await?;
        results.push(CriterionResult {
            name: "inserter_connectivity_validated".to_string(),
            required: true,
            passed: inserters_valid,
        });

        // Validate graph consistency
        let graph_valid = self.validate_graph_consistency(agent).await?;
        results.push(CriterionResult {
            name: "graph_consistency_validated".to_string(),
            required: true,
            passed: graph_valid,
        });

        Ok(results)
    }

    /// Validate complete system
    async fn validate_complete_system(&self, agent: &Agent) -> Result<bool> {
        // Check production is truly automated (pause agent, check production continues)
        println!("🔍 Validating automation (pausing for 30 seconds)...");

        let rate_before = self.check_production_rate(agent).await?;
        tokio::time::sleep(Duration::from_secs(30)).await;
        let rate_after = self.check_production_rate(agent).await?;

        if rate_after < rate_before * 0.5 {
            println!("⚠️  WARNING: Production rate dropped significantly during pause");
            return Ok(false);
        }

        println!("✅ Production continues autonomously");
        Ok(true)
    }

    // Additional validation methods
    async fn validate_research(&self, agent: &Agent) -> Result<bool> {
        // Check automation researched
        let tech_status = agent.mod_client.get_technology_status("automation").await?;
        Ok(tech_status.researched)
    }

    async fn validate_production_chains(&self, agent: &Agent) -> Result<bool> {
        // Verify complete chain: ore → plates → intermediates → science
        // Would query graph for PRODUCES/CONSUMES relationships
        Ok(true)  // TODO: Implement
    }

    async fn validate_belt_network(&self, agent: &Agent) -> Result<bool> {
        // Check belts connect production stages
        Ok(true)  // TODO: Implement
    }

    async fn validate_inserter_connectivity(&self, agent: &Agent) -> Result<bool> {
        // Check inserters connect all machines
        Ok(true)  // TODO: Implement
    }

    async fn validate_graph_consistency(&self, agent: &Agent) -> Result<bool> {
        // Verify Neo4j graph matches game state
        Ok(true)  // TODO: Implement
    }
}
```

---

## Testing

### Manual Test Procedure

```bash
# 1. Start Factorio with mod
# 2. Run test scenario
cargo test --test scenario_runner -- green_science_production --nocapture

# 3. Monitor output for:
#    - AI researches automation
#    - AI sets up iron chain
#    - AI sets up copper chain
#    - AI assembles intermediates
#    - AI assembles science packs
#    - Production stabilizes
#    - Goal achieved

# 4. Verify in game:
#    - Complete production network
#    - Multiple zones
#    - Belts connecting zones
#    - Inserters moving items
#    - Science packs accumulating

# 5. Verify in Neo4j:
#    - All zones present
#    - Complete PRODUCES/CONSUMES graph
#    - FEEDS_INTO relationships
#    - Production rates tracked

# 6. Check results:
#    ✅ PASS: All criteria met
#    📊 Metrics: Time, actions, efficiency
```

---

## Definition of Done

- [ ] Scenario YAML complete and comprehensive
- [ ] Test runner fully enhanced for Phase 4
- [ ] All validation checks implemented
- [ ] Test runs end-to-end successfully
- [ ] AI builds complete production chain
- [ ] 60 science packs produced
- [ ] Production fully automated
- [ ] All validation checks pass
- [ ] Test passes consistently (2/3 runs)
- [ ] Performance acceptable (< 15 min)
- [ ] Documentation comprehensive
- [ ] Test added to CI/CD pipeline

---

## Notes

### Production Chain Structure
```
Iron Ore → [Miner] → Iron Ore
                      ↓ [Belt + Inserter]
Iron Ore → [Furnace] → Iron Plate
                       ↓ [Belt + Inserter]
Iron Plate → [Assembler] → Iron Gear Wheel
                            ↓
Copper Ore → [Miner] → Copper Ore
                       ↓ [Belt + Inserter]
Copper Ore → [Furnace] → Copper Plate
                          ↓ [Belt + Inserter]
Copper Plate → [Assembler] → Copper Cable
                              ↓
(Iron Gear + Copper Cable) → [Assembler] → Automation Science Pack
```

### Critical Success Factors
1. **Research**: Must unlock automation first
2. **Resource finding**: Locate iron and copper patches
3. **Zone organization**: Separate mining, smelting, assembly
4. **Belt routing**: Connect all stages efficiently
5. **Inserter placement**: Correct I/O connections
6. **Fuel management**: Keep burner machines fueled
7. **Bottleneck resolution**: Fix production issues
8. **Rate balancing**: Match production/consumption rates

### Common Failure Modes
- Research not completed (insufficient science packs)
- Resource patches not found (bad map seed)
- Belts not connected properly (routing errors)
- Inserters facing wrong direction
- Machines out of fuel
- Production rate imbalance (bottlenecks)
- Action limit exceeded (too many steps)
- Time limit exceeded (too slow)

### Phase 4 vs. Phase 3 Comparison
| Aspect | Phase 3 (Iron Smelting) | Phase 4 (Green Science) |
|--------|------------------------|-------------------------|
| Stages | 2 (mine → smelt) | 5 (mine → smelt → craft → craft → assemble) |
| Zones | 1-2 | 4-6 |
| Materials | 1 (iron) | 2 (iron, copper) |
| Belts | Optional (inserters only) | Required (long distances) |
| Research | None | Required (automation) |
| Complexity | Low | High |
| Actions | ~70 | ~250 |
| Time | 4-6 min | 10-15 min |

---

## References
- `3-8-test-scenario-iron-smelting.md` - Phase 3 test pattern
- `2-10-test-scenario-iron-plates.md` - Phase 2 test pattern
- `MONITORING_AND_EVALS.md` - Testing framework
- All Phase 4 stories (4-1 through 4-8)
- Factorio Wiki: https://wiki.factorio.com/Automation_science_pack
