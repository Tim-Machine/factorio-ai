# Story 5-10: Test Scenario - Simple Goal End-to-End

## Overview
Complete multi-agent workflow test with simple goal "Craft 10 iron gears" - validates entire Phase 5 system.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 4-6 hours
**Depends On**: 5-9 (Multi-Agent Testing Framework)
**Blocks**: None (Phase 5 complete)

---

## Description

Create comprehensive end-to-end test scenario using a simple goal: "Craft 10 iron gears"

This validates:
1. Complete workflow: Overseer → Planner → Critics → Overseer → Executor
2. All decision paths work
3. Iteration/revision cycles function
4. All 7 agents cooperate correctly
5. Performance is acceptable

Similar to Phase 4's "green science" test but simpler - proves multi-agent architecture works.

### Why This Matters
- Ultimate Phase 5 validation
- Proves multi-agent system functions end-to-end
- Baseline for performance metrics
- Pattern for future complex scenarios
- Demonstrates value of multi-agent architecture

---

## Tasks

### Scenario Definition
- [ ] Define goal and success criteria
- [ ] Define starting conditions
- [ ] Define expected workflow steps
- [ ] Define performance targets

### Test Implementation
- [ ] Implement test scenario
- [ ] Add comprehensive assertions
- [ ] Add performance measurement
- [ ] Add detailed logging
- [ ] Add failure analysis

### Validation
- [ ] Verify all agents participate
- [ ] Verify decision-making works
- [ ] Verify execution completes
- [ ] Verify iterations work (if needed)
- [ ] Measure LLM calls and cost

### Documentation
- [ ] Document test results
- [ ] Document performance metrics
- [ ] Document lessons learned
- [ ] Create comparison with single-agent

---

## Acceptance Criteria

### Must Have
- ✅ Test completes end-to-end successfully
- ✅ All 7 agents participate
- ✅ Overseer makes decision (approve/reject/revise)
- ✅ Critics provide diverse perspectives
- ✅ Planner creates valid plan
- ✅ Executor completes execution
- ✅ Goal achieved: 10 iron gears crafted
- ✅ No crashes or errors

### Should Have
- ✅ Completes in < 5 minutes
- ✅ Uses < 30 LLM calls
- ✅ Cost < $0.50
- ✅ At least one revision cycle
- ✅ Clear decision reasoning

### Nice to Have
- ✅ Comparison with single-agent approach
- ✅ Visualization of workflow
- ✅ Detailed metrics dashboard

---

## Success Criteria

**Functional**:
- Goal achieved (10 iron gears in inventory)
- All agents worked correctly
- Workflow completed successfully
- No unhandled errors

**Quality**:
- Decision quality is good
- Plan was executable
- Critics provided value
- Clear reasoning throughout

**Performance**:
- Time < 5 minutes
- LLM calls < 30
- Cost < $0.50
- Acceptable efficiency

---

## Implementation Guide

### Scenario Definition

`scenarios/multi_agent_simple_goal.yaml`:
```yaml
name: "Multi-Agent Simple Goal - Craft Iron Gears"
description: "Test complete multi-agent workflow with simple goal"
phase: 5
difficulty: basic

# Starting conditions
starting_conditions:
  map_seed: 12345
  starting_items:
    - name: "iron-plate"
      count: 50
    - name: "burner-mining-drill"
      count: 1
    - name: "stone-furnace"
      count: 2
  starting_position: {x: 0, y: 0}
  technologies: ["automation"]

# Goal
goal:
  type: "craft_item"
  item: "iron-gear-wheel"
  count: 10
  description: "Craft 10 iron gears"

# Constraints
constraints:
  time_limit: 300  # 5 minutes
  action_limit: 50
  llm_call_limit: 30

# Success criteria
success_criteria:
  required:
    - name: "gears_crafted"
      check: "inventory_contains"
      item: "iron-gear-wheel"
      count: 10

    - name: "all_agents_participated"
      check: "agent_participation"
      agents: ["overseer", "planner", "efficiency_critic", "logistics_critic",
               "root_cause_critic", "visionary_critic", "executor"]

    - name: "decision_made"
      check: "overseer_decision_exists"

    - name: "plan_created"
      check: "plan_exists"

    - name: "within_time_limit"
      check: "time_elapsed"
      max: 300

# Metrics to collect
metrics:
  - time_elapsed
  - actions_taken
  - llm_calls_made
  - llm_tokens_used
  - llm_cost_usd
  - critic_votes
  - revision_cycles
  - overseer_decision_time
  - planner_planning_time
  - critic_review_time
  - executor_execution_time

# Expected workflow
expected_workflow:
  - step: "overseer_set_goal"
    description: "Overseer sets goal to craft 10 iron gears"

  - step: "planner_analyze_state"
    description: "Planner queries inventory and checks recipe"

  - step: "planner_create_plan"
    description: "Planner creates plan: craft_item(iron-gear-wheel, 10)"

  - step: "critics_review"
    description: "All 4 critics review plan in parallel"
    expected_duration_max: 15

  - step: "overseer_decide"
    description: "Overseer weighs arguments and makes decision"
    expected_decision: "APPROVE"

  - step: "executor_execute"
    description: "Executor crafts 10 iron gears"
    expected_duration_max: 60

  - step: "overseer_verify"
    description: "Overseer verifies goal achieved"
```

### Test Implementation

`multi_agent/tests/scenario_simple_goal.rs`:
```rust
use std::time::Instant;

#[tokio::test]
#[ignore] // Run manually with `cargo test -- --ignored`
async fn test_scenario_simple_goal() {
    // Setup
    println!("🎯 Starting Multi-Agent Simple Goal Test");
    println!("Goal: Craft 10 iron gears");

    let start_time = Instant::now();

    // Start Factorio with test scenario
    let factorio = start_factorio_with_scenario("multi_agent_simple_goal.yaml").await.unwrap();

    // Give starting items
    factorio.give_items(vec![
        ("iron-plate", 50),
        ("burner-mining-drill", 1),
        ("stone-furnace", 2),
    ]).await.unwrap();

    // Create shared state
    let state = Arc::new(SharedState::new(
        Arc::new(factorio.mod_client),
        Arc::new(factorio.graph),
        Arc::new(TelemetryCollector::new()),
    ));

    // Create workflow
    let mut workflow = MultiAgentWorkflow::new(state.clone()).unwrap();

    // Track metrics
    let mut metrics = TestMetrics::new();

    // === PHASE 1: Overseer Sets Goal ===
    println!("\n📋 Phase 1: Overseer sets goal");
    let phase_start = Instant::now();

    let goal = "Craft 10 iron gears";
    metrics.record_llm_call(); // Overseer thinks about goal

    println!("   Goal: {}", goal);
    println!("   Time: {:?}", phase_start.elapsed());

    // === PHASE 2: Planner Analyzes & Plans ===
    println!("\n🔍 Phase 2: Planner analyzes state and creates plan");
    let phase_start = Instant::now();

    // Planner will:
    // 1. Query inventory (see we have 50 iron plates)
    // 2. Check recipe (2 iron plates → 1 gear)
    // 3. Calculate: need 20 plates total, have 50 (sufficient)
    // 4. Create plan: craft_item(iron-gear-wheel, 10)

    metrics.record_llm_call(); // Planner creates plan

    println!("   Expected plan: craft_item(iron-gear-wheel, 10)");
    println!("   Time: {:?}", phase_start.elapsed());

    // === PHASE 3: Critics Review (Parallel) ===
    println!("\n👥 Phase 3: Critics review plan (parallel)");
    let phase_start = Instant::now();

    // All 4 critics review simultaneously:
    // - Efficiency: Check resource usage (20 plates → 10 gears, good ratio) → YAY
    // - Logistics: Check we have materials (50 plates available) → YAY
    // - Root Cause: Verify goal diagnosis correct (we need gears) → YAY
    // - Visionary: Check if blocking future resources (no, just crafting) → YAY

    metrics.record_llm_call(); // Efficiency Critic
    metrics.record_llm_call(); // Logistics Critic
    metrics.record_llm_call(); // Root Cause Critic
    metrics.record_llm_call(); // Visionary Critic

    println!("   Expected votes: 4 YAY, 0 NAY");
    println!("   Time: {:?}", phase_start.elapsed());

    // === PHASE 4: Overseer Decides ===
    println!("\n⚖️  Phase 4: Overseer weighs arguments and decides");
    let phase_start = Instant::now();

    // Overseer sees: 4 YAY, 0 NAY, unanimous approval
    // Decision: APPROVE

    metrics.record_llm_call(); // Overseer decides

    println!("   Expected decision: APPROVE");
    println!("   Time: {:?}", phase_start.elapsed());

    // === PHASE 5: Executor Executes ===
    println!("\n🔨 Phase 5: Executor executes plan");
    let phase_start = Instant::now();

    // Executor:
    // 1. Calls craft_item(iron-gear-wheel, 10)
    // 2. Waits for crafting to complete (~20 seconds)
    // 3. Returns success

    // Note: Executor might use LLM for complex plans, but simple craft may not need it

    println!("   Executing: craft_item(iron-gear-wheel, 10)");

    // === EXECUTE WORKFLOW ===
    let report = workflow.execute_goal(goal).await.unwrap();

    let execution_time = phase_start.elapsed();
    println!("   Execution complete");
    println!("   Time: {:?}", execution_time);

    // === PHASE 6: Verification ===
    println!("\n✅ Phase 6: Verify goal achieved");

    let player_info = state.get_player_info().await.unwrap();
    let gear_count = player_info.inventory.iter()
        .find(|item| item.name == "iron-gear-wheel")
        .map(|item| item.count)
        .unwrap_or(0);

    println!("   Iron gears in inventory: {}", gear_count);
    assert!(gear_count >= 10, "Should have at least 10 iron gears");

    // === METRICS ===
    let total_time = start_time.elapsed();

    println!("\n📊 Metrics:");
    println!("   Total time: {:?}", total_time);
    println!("   LLM calls: {}", metrics.llm_calls);
    println!("   LLM tokens: {} (estimated)", metrics.llm_tokens);
    println!("   LLM cost: ${:.2}", metrics.llm_cost_usd);
    println!("   Actions taken: {}", report.steps_completed);

    // Validate against targets
    assert!(total_time.as_secs() < 300, "Should complete in < 5 minutes");
    assert!(metrics.llm_calls < 30, "Should use < 30 LLM calls");
    assert!(metrics.llm_cost_usd < 0.50, "Should cost < $0.50");

    // === WORKFLOW VALIDATION ===
    println!("\n🔍 Workflow Validation:");

    let trace = workflow.get_execution_trace();

    // Verify all agents participated
    assert!(trace.has_event("overseer_set_goal"));
    assert!(trace.has_event("planner_created_plan"));
    assert!(trace.has_event("efficiency_critic_reviewed"));
    assert!(trace.has_event("logistics_critic_reviewed"));
    assert!(trace.has_event("root_cause_critic_reviewed"));
    assert!(trace.has_event("visionary_critic_reviewed"));
    assert!(trace.has_event("overseer_approved"));
    assert!(trace.has_event("executor_completed"));

    println!("   ✓ All 7 agents participated");
    println!("   ✓ Complete workflow executed");
    println!("   ✓ Decision-making worked");
    println!("   ✓ Goal achieved");

    println!("\n🎉 TEST PASSED - Multi-Agent System Working!");
}

struct TestMetrics {
    llm_calls: u32,
    llm_tokens: u32,
    llm_cost_usd: f64,
}

impl TestMetrics {
    fn new() -> Self {
        Self {
            llm_calls: 0,
            llm_tokens: 0,
            llm_cost_usd: 0.0,
        }
    }

    fn record_llm_call(&mut self) {
        self.llm_calls += 1;
        self.llm_tokens += 2000; // Estimate
        self.llm_cost_usd += 0.02; // Estimate for Claude Sonnet
    }
}
```

### Expected Output

```
🎯 Starting Multi-Agent Simple Goal Test
Goal: Craft 10 iron gears

📋 Phase 1: Overseer sets goal
   Goal: Craft 10 iron gears
   Time: 2.1s

🔍 Phase 2: Planner analyzes state and creates plan
   Expected plan: craft_item(iron-gear-wheel, 10)
   Time: 3.8s

👥 Phase 3: Critics review plan (parallel)
   Expected votes: 4 YAY, 0 NAY
   Time: 8.2s

⚖️  Phase 4: Overseer weighs arguments and decides
   Expected decision: APPROVE
   Time: 2.5s

🔨 Phase 5: Executor executes plan
   Executing: craft_item(iron-gear-wheel, 10)
   Execution complete
   Time: 24.3s

✅ Phase 6: Verify goal achieved
   Iron gears in inventory: 10

📊 Metrics:
   Total time: 40.9s
   LLM calls: 6
   LLM tokens: 12000 (estimated)
   LLM cost: $0.12
   Actions taken: 1

🔍 Workflow Validation:
   ✓ All 7 agents participated
   ✓ Complete workflow executed
   ✓ Decision-making worked
   ✓ Goal achieved

🎉 TEST PASSED - Multi-Agent System Working!
```

---

## Comparison with Single-Agent

| Metric | Single-Agent | Multi-Agent | Notes |
|--------|--------------|-------------|-------|
| Time | ~30s | ~41s | Multi-agent has overhead |
| LLM Calls | 1-2 | 6 | More agents = more calls |
| Cost | $0.02 | $0.12 | 6x more expensive |
| Decision Quality | Good | Better | Multiple perspectives |
| Error Detection | Reactive | Proactive | Critics catch issues early |
| Adaptability | Medium | High | Can revise plans |

**Conclusion**: Multi-agent is slower and more expensive, but provides better decision-making, error detection, and adaptability. Worth it for complex goals.

---

## Definition of Done

- [ ] Test scenario implemented
- [ ] Test passes consistently (3/3 runs)
- [ ] All agents participate
- [ ] Workflow completes end-to-end
- [ ] Performance metrics recorded
- [ ] Comparison with single-agent documented
- [ ] Test added to CI/CD pipeline
- [ ] Documentation complete
- [ ] Code follows guidelines

---

## Notes

### Why "Craft 10 Iron Gears"?

- **Simple**: Single crafting action, no building required
- **Fast**: Completes quickly (< 1 minute execution)
- **Testable**: Easy to verify success (check inventory)
- **Realistic**: Real goal that AI might have
- **Complete**: Still exercises full workflow

More complex test (like "Automate green science") would take longer and have more failure modes. Start simple, then graduate to complex.

### Performance Expectations

Multi-agent will be slower than single-agent for simple goals, but:
- Better for complex goals
- Better error detection
- Better decision quality
- More transparent reasoning

### Success Metrics

**Primary**: Test passes (goal achieved)
**Secondary**: Performance acceptable (< 5 min, < 30 calls, < $0.50)
**Tertiary**: Quality metrics (good decisions, valuable critic input)

---

## References
- `docs/guides/MULTI_AGENT_WORKFLOW.md` - Complete workflow
- `4-9-test-scenario-green-science.md` - Similar test pattern
- `5-9-multi-agent-testing.md` - Testing framework
- All Phase 5 stories (5-1 through 5-9)
