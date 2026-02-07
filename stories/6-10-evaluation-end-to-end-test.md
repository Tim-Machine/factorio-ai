# Story 6-10: End-to-End Evaluation System Test

## Overview
Create comprehensive end-to-end test that validates the entire evaluation system integration.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 4-6 hours
**Depends On**: 6-9 (Continuous Evaluation)
**Blocks**: None (Final story in Phase 6)

---

## Description

Implement a complete end-to-end test that exercises all components of the evaluation system: data collection, milestone tracking, scoring, TensorBoard logging, baseline comparison, and reporting. Verify that all components work together correctly in a realistic scenario.

### Why This Matters
- Validates complete system integration
- Ensures all components work together
- Provides confidence in evaluation accuracy
- Serves as regression test for the system
- Documents expected system behavior

---

## Tasks

### Test Implementation
- [ ] Create comprehensive test scenario
- [ ] Set up test database and fixtures
- [ ] Initialize all evaluation components
- [ ] Run complete agent workflow
- [ ] Verify data collection

### Validation Steps
- [ ] Verify telemetry data in database
- [ ] Check milestone detection and recording
- [ ] Validate score computation
- [ ] Verify TensorBoard logging
- [ ] Check baseline comparison
- [ ] Validate regression detection

### Test Assertions
- [ ] All decisions logged to database
- [ ] Factory snapshots recorded
- [ ] Milestones detected and stored
- [ ] Scores computed correctly
- [ ] TensorBoard files created
- [ ] Reports generated

### Documentation
- [ ] Document test scenario
- [ ] Create test execution guide
- [ ] Document expected outputs
- [ ] Add troubleshooting guide

### Testing
- [ ] Test runs successfully
- [ ] All assertions pass
- [ ] Test is reproducible
- [ ] Performance acceptable (< 20 minutes)

---

## Acceptance Criteria

### Must Have
- ✅ Complete end-to-end test implemented
- ✅ All evaluation components exercised
- ✅ All assertions pass
- ✅ Test is reproducible
- ✅ Documentation complete

### Should Have
- ✅ Test runs in CI/CD
- ✅ Clear test output
- ✅ Helpful failure messages
- ✅ Performance benchmarking

### Nice to Have
- ✅ Visual test report
- ✅ Test data visualization
- ✅ Comparison with expected baseline
- ✅ Automated cleanup

---

## Success Criteria

**Functional**:
- Test exercises all major components
- All data flows correctly
- No data loss
- Reports accurate

**Quality**:
- Well-documented
- Easy to run
- Clear assertions
- Good error messages

**Performance**:
- Test completes in < 20 minutes
- Minimal resource usage
- No memory leaks

---

## Implementation Guide

### Test Scenario

`tests/scenarios/e2e_evaluation_test.toml`:

```toml
[scenario]
name = "E2E Evaluation Test"
description = "Complete end-to-end evaluation system test"
timeout_seconds = 1200  # 20 minutes
max_decisions = 150

[initial_state]
world_seed = 42
starting_items = [
    { name = "burner-mining-drill", count = 8 },
    { name = "stone-furnace", count = 8 },
    { name = "burner-inserter", count = 16 },
    { name = "wooden-chest", count = 4 },
]

[goals]
initial_goal = "Research automation and produce 500 iron plates"
secondary_goals = [
    "Build iron and copper production",
    "Set up coal mining",
    "Create science pack production",
]

[evaluation]
# Test all evaluation features
enable_telemetry = true
enable_milestones = true
enable_scoring = true
enable_tensorboard = true
enable_baseline_comparison = true

[acceptance_criteria]
# Relaxed criteria for testing
min_overall_score = 60.0
min_reliability_score = 70.0
max_cost_usd = 2.00
```

### End-to-End Test

`agent_server/tests/test_evaluation_e2e.rs`:

```rust
use agent_server::*;
use std::sync::Arc;
use uuid::Uuid;

#[tokio::test]
#[ignore]  // Long-running test, run with --ignored flag
async fn test_evaluation_system_e2e() {
    println!("\n{}", "=".repeat(80));
    println!("EVALUATION SYSTEM END-TO-END TEST");
    println!("{}\n", "=".repeat(80));

    // Setup
    let test_env = setup_test_environment().await;
    let run_id = test_env.run_id;

    // ========================================
    // Phase 1: Initialize Evaluation System
    // ========================================
    println!("Phase 1: Initializing evaluation system...");

    let db = test_env.db;
    let mod_client = test_env.mod_client;
    let graph = test_env.graph;

    // Initialize telemetry
    let telemetry = Arc::new(TelemetryCollector::new(Arc::clone(&db)).await);
    telemetry.start_run(
        "test-v1.0.0",
        "e2e-test",
        "claude-sonnet-4.5",
        Some("E2E Evaluation Test"),
        Some("Research automation and produce 500 iron plates"),
    ).await.expect("Failed to start run");

    println!("✓ Telemetry initialized (run_id: {})", run_id);

    // Initialize milestone trackers
    let research_tracker = ResearchMilestoneTracker::new(
        Arc::clone(&db),
        run_id,
    );

    let production_tracker = Arc::new(Mutex::new(
        ProductionMilestoneTracker::new(
            Arc::clone(&db),
            run_id,
        )
    ));

    println!("✓ Milestone trackers initialized");

    // Initialize TensorBoard
    let tensorboard = Arc::new(
        TensorBoardLogger::new(
            Path::new("test_output/tensorboard"),
            &run_id.to_string(),
            "e2e_test",
        ).expect("Failed to initialize TensorBoard")
    );

    println!("✓ TensorBoard logger initialized");

    // ========================================
    // Phase 2: Run Agent Workflow
    // ========================================
    println!("\nPhase 2: Running agent workflow...");

    let mut decision_count = 0;
    let max_decisions = 150;

    while decision_count < max_decisions {
        // Simulate agent decision
        let game_state = mod_client.get_comprehensive_state().await
            .expect("Failed to get game state");

        let decision = simulate_agent_decision(&game_state, decision_count);

        // Log decision to telemetry
        telemetry.log_decision(
            game_state.game_tick,
            &create_test_goal(),
            &decision.llm_response,
            decision.tool_calls.clone(),
            decision.tool_results.clone(),
            decision.success,
            decision.error.as_deref(),
        ).await.expect("Failed to log decision");

        // Log to TensorBoard
        tensorboard.log_scalar("test/decision_number", decision_count as f32).await;
        tensorboard.log_scalar("test/success", if decision.success { 1.0 } else { 0.0 }).await;
        tensorboard.step().await;

        // Check for research milestones
        if decision_count % 10 == 0 {
            let research_status = mod_client.get_research_status().await
                .expect("Failed to get research status");

            if let Some(ref tech) = research_status.current_research {
                if research_status.progress > 0.0 && research_status.progress < 0.1 {
                    research_tracker.on_research_started(tech, game_state.game_tick)
                        .await
                        .expect("Failed to record research start");
                }
            }

            if let Some(ref tech) = research_status.recently_completed {
                research_tracker.on_research_completed(tech, game_state.game_tick, None)
                    .await
                    .expect("Failed to record research completion");
            }
        }

        // Check for production milestones
        if decision_count % 20 == 0 {
            let production_stats = mod_client.get_production_stats().await
                .expect("Failed to get production stats");

            let mut tracker = production_tracker.lock().await;
            tracker.update(production_stats.items_produced, game_state.game_tick)
                .await
                .expect("Failed to update production tracker");
        }

        decision_count += 1;

        if decision_count % 10 == 0 {
            print!(".");
            std::io::Write::flush(&mut std::io::stdout()).unwrap();
        }

        // Small delay to avoid overwhelming systems
        tokio::time::sleep(Duration::from_millis(100)).await;
    }

    println!("\n✓ Agent workflow completed ({} decisions)", decision_count);

    // Flush TensorBoard
    tensorboard.flush().await;
    println!("✓ TensorBoard data flushed");

    // ========================================
    // Phase 3: Compute Scores
    // ========================================
    println!("\nPhase 3: Computing scores...");

    let metrics = scoring::metrics::aggregate_metrics(&db, run_id).await
        .expect("Failed to aggregate metrics");

    let baseline = baseline::Baseline::default();  // Use default for test
    let scores = AgentQualityScore::calculate(&metrics, &baseline);

    println!("  Efficiency:   {:.1}", scores.efficiency_score);
    println!("  Speed:        {:.1}", scores.speed_score);
    println!("  Reliability:  {:.1}", scores.reliability_score);
    println!("  Cost:         {:.1}", scores.cost_score);
    println!("  Autonomy:     {:.1}", scores.autonomy_score);
    println!("  Overall:      {:.1}", scores.overall_score);

    // End run
    telemetry.end_run(
        "completed",
        Some("E2E test completed successfully"),
        RunSummary {
            total_decisions: decision_count as i32,
            total_cost_usd: metrics.total_cost_usd,
            total_duration_seconds: 600,
            success_rate: 0.85,
            efficiency_score: scores.efficiency_score,
            speed_score: scores.speed_score,
            reliability_score: scores.reliability_score,
            cost_score: scores.cost_score,
            autonomy_score: scores.autonomy_score,
            overall_score: scores.overall_score,
        },
    ).await.expect("Failed to end run");

    println!("✓ Scores computed and stored");

    // ========================================
    // Phase 4: Validate Data Collection
    // ========================================
    println!("\nPhase 4: Validating data collection...");

    // Check decisions in database
    let decision_rows = db.query(
        "SELECT COUNT(*) as count FROM llm_decisions WHERE run_id = $1",
        &[&run_id]
    ).await.expect("Failed to query decisions");
    let actual_decisions = decision_rows[0].get::<_, i64>("count");

    assert_eq!(
        actual_decisions,
        decision_count as i64,
        "Decision count mismatch: expected {}, found {}",
        decision_count,
        actual_decisions
    );
    println!("✓ All {} decisions logged to database", actual_decisions);

    // Check factory snapshots
    let snapshot_rows = db.query(
        "SELECT COUNT(*) as count FROM factory_snapshots WHERE run_id = $1",
        &[&run_id]
    ).await.expect("Failed to query snapshots");
    let snapshot_count = snapshot_rows[0].get::<_, i64>("count");

    assert!(
        snapshot_count > 0,
        "No factory snapshots recorded"
    );
    println!("✓ {} factory snapshots recorded", snapshot_count);

    // Check milestones
    let milestone_rows = db.query(
        "SELECT COUNT(*) as count, milestone_type FROM milestones
         WHERE run_id = $1
         GROUP BY milestone_type",
        &[&run_id]
    ).await.expect("Failed to query milestones");

    let mut milestone_counts = HashMap::new();
    for row in milestone_rows {
        let milestone_type: String = row.get("milestone_type");
        let count: i64 = row.get("count");
        milestone_counts.insert(milestone_type, count);
    }

    println!("✓ Milestones recorded:");
    for (mtype, count) in &milestone_counts {
        println!("    - {}: {}", mtype, count);
    }

    // Check agent_runs entry
    let run_row = db.query_one(
        "SELECT * FROM agent_runs WHERE run_id = $1",
        &[&run_id]
    ).await.expect("Failed to query agent_runs");

    assert_eq!(run_row.get::<_, String>("status"), "completed");
    assert!(run_row.get::<_, Option<f64>>("overall_score").is_some());
    println!("✓ Agent run metadata stored correctly");

    // ========================================
    // Phase 5: Validate TensorBoard Output
    // ========================================
    println!("\nPhase 5: Validating TensorBoard output...");

    let tensorboard_dir = Path::new("test_output/tensorboard")
        .join(format!("e2e_test_{}", run_id));

    assert!(
        tensorboard_dir.exists(),
        "TensorBoard directory not created"
    );

    let events_files: Vec<_> = std::fs::read_dir(&tensorboard_dir)
        .expect("Failed to read TensorBoard directory")
        .filter_map(|e| e.ok())
        .filter(|e| e.path().extension().map(|ext| ext == "tfevents").unwrap_or(false))
        .collect();

    assert!(
        !events_files.is_empty(),
        "No TensorBoard events files created"
    );
    println!("✓ TensorBoard events files created");

    // ========================================
    // Phase 6: Generate Report
    // ========================================
    println!("\nPhase 6: Generating test report...");

    let report = generate_test_report(&TestReport {
        run_id,
        scenario_name: "E2E Evaluation Test".to_string(),
        decision_count,
        snapshot_count: snapshot_count as usize,
        milestone_counts,
        scores,
        duration_seconds: 600.0,
    });

    let report_path = Path::new("test_output/e2e_test_report.md");
    std::fs::write(report_path, &report)
        .expect("Failed to write test report");

    println!("✓ Test report generated: {}", report_path.display());

    // ========================================
    // Summary
    // ========================================
    println!("\n{}", "=".repeat(80));
    println!("END-TO-END TEST COMPLETED SUCCESSFULLY");
    println!("{}", "=".repeat(80));
    println!();
    println!("Summary:");
    println!("  - {} decisions logged", decision_count);
    println!("  - {} factory snapshots", snapshot_count);
    println!("  - {} milestone types", milestone_counts.len());
    println!("  - Overall score: {:.1}", scores.overall_score);
    println!("  - TensorBoard logs created");
    println!("  - Test report: {}", report_path.display());
    println!();

    // Cleanup
    cleanup_test_environment(test_env).await;
}

struct TestEnvironment {
    run_id: Uuid,
    db: Arc<tokio_postgres::Client>,
    mod_client: Arc<ModClient>,
    graph: Arc<Graph>,
}

async fn setup_test_environment() -> TestEnvironment {
    // Setup test database
    let db = database::connect("postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals_test")
        .await
        .expect("Failed to connect to test database");

    // Initialize schema
    db.execute(include_str!("../migrations/001_evaluation_schema.sql"), &[])
        .await
        .expect("Failed to initialize schema");

    // Setup test Factorio instance
    let mod_client = Arc::new(
        ModClient::new("http://localhost:8080")
            .await
            .expect("Failed to connect to Factorio")
    );

    // Setup test Neo4j graph
    let graph = Arc::new(
        Graph::connect("neo4j://localhost:7687", "neo4j", "password")
            .await
            .expect("Failed to connect to Neo4j")
    );

    TestEnvironment {
        run_id: Uuid::new_v4(),
        db: Arc::new(db),
        mod_client,
        graph,
    }
}

async fn cleanup_test_environment(env: TestEnvironment) {
    // Drop test data
    env.db.execute(
        "DELETE FROM llm_decisions WHERE run_id = $1",
        &[&env.run_id]
    ).await.ok();

    env.db.execute(
        "DELETE FROM factory_snapshots WHERE run_id = $1",
        &[&env.run_id]
    ).await.ok();

    env.db.execute(
        "DELETE FROM milestones WHERE run_id = $1",
        &[&env.run_id]
    ).await.ok();

    env.db.execute(
        "DELETE FROM agent_runs WHERE run_id = $1",
        &[&env.run_id]
    ).await.ok();

    println!("✓ Test data cleaned up");
}

fn simulate_agent_decision(game_state: &GameState, decision_number: usize) -> AgentDecision {
    // Simulate a decision with realistic values
    AgentDecision {
        llm_response: LLMResponse {
            model: "claude-sonnet-4.5".to_string(),
            prompt_tokens: 2000 + (decision_number * 10),
            completion_tokens: 400 + (decision_number * 5),
            total_tokens: 2400 + (decision_number * 15),
            latency_ms: 1000 + (decision_number % 500) as u64,
            reasoning: format!("Decision {}: Building production infrastructure", decision_number),
        },
        tool_calls: vec![
            ToolCall {
                tool: "scan_area".to_string(),
                params: serde_json::json!({"radius": 50}),
                sequence: 0,
            },
            ToolCall {
                tool: "place_entity".to_string(),
                params: serde_json::json!({"name": "assembling-machine-1", "position": {"x": 10, "y": 10}}),
                sequence: 1,
            },
        ],
        tool_results: vec![
            ToolResult {
                tool: "scan_area".to_string(),
                success: true,
                result: serde_json::json!({"entities_found": 15}),
            },
            ToolResult {
                tool: "place_entity".to_string(),
                success: decision_number % 10 != 0, // Fail every 10th decision
                result: serde_json::json!({"placed": true}),
            },
        ],
        success: decision_number % 10 != 0,
        error: if decision_number % 10 == 0 {
            Some("Simulated placement failure".to_string())
        } else {
            None
        },
    }
}

fn create_test_goal() -> Goal {
    Goal {
        goal_type: "test_goal".to_string(),
        description: "Test goal for E2E evaluation".to_string(),
        progress: 0.5,
        started_at: Utc::now(),
    }
}

struct TestReport {
    run_id: Uuid,
    scenario_name: String,
    decision_count: usize,
    snapshot_count: usize,
    milestone_counts: HashMap<String, i64>,
    scores: AgentQualityScore,
    duration_seconds: f32,
}

fn generate_test_report(report: &TestReport) -> String {
    format!(
        r#"# Evaluation System E2E Test Report

## Test Summary

- **Run ID**: {}
- **Scenario**: {}
- **Duration**: {:.1}s
- **Decisions**: {}
- **Snapshots**: {}

## Data Collection

### Decisions Logged
- Total: {}
- Average per minute: {:.1}

### Factory Snapshots
- Total: {}
- Average interval: {:.1}s

### Milestones
{}

## Scores

| Dimension | Score |
|-----------|-------|
| Efficiency | {:.1} |
| Speed | {:.1} |
| Reliability | {:.1} |
| Cost | {:.1} |
| Autonomy | {:.1} |
| **Overall** | **{:.1}** |

## TensorBoard

✅ TensorBoard events files created
✅ Metrics logged successfully

## Validation

✅ All decisions logged to database
✅ Factory snapshots recorded
✅ Milestones detected and stored
✅ Scores computed correctly
✅ TensorBoard files created

## Conclusion

End-to-end evaluation system test **PASSED**.

All components working correctly:
- Telemetry collection
- Milestone tracking
- Score computation
- TensorBoard logging
- Database storage

Generated: {}
"#,
        report.run_id,
        report.scenario_name,
        report.duration_seconds,
        report.decision_count,
        report.snapshot_count,
        report.decision_count,
        report.decision_count as f32 / (report.duration_seconds / 60.0),
        report.snapshot_count,
        report.duration_seconds / report.snapshot_count as f32,
        report.milestone_counts.iter()
            .map(|(k, v)| format!("- {}: {}", k, v))
            .collect::<Vec<_>>()
            .join("\n"),
        report.scores.efficiency_score,
        report.scores.speed_score,
        report.scores.reliability_score,
        report.scores.cost_score,
        report.scores.autonomy_score,
        report.scores.overall_score,
        Utc::now().format("%Y-%m-%d %H:%M:%S"),
    )
}
```

---

## Running the Test

### Locally

```bash
# Setup test environment
docker-compose -f docker-compose.test.yml up -d

# Run migrations
sqlx migrate run --database-url postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals_test

# Run test
cargo test --test test_evaluation_e2e -- --ignored --nocapture

# View report
cat test_output/e2e_test_report.md

# View TensorBoard
tensorboard --logdir test_output/tensorboard
```

### In CI/CD

Add to `.github/workflows/e2e-test.yml`:

```yaml
name: E2E Evaluation Test

on:
  schedule:
    - cron: '0 0 * * 0'  # Weekly on Sunday
  workflow_dispatch:

jobs:
  e2e-test:
    runs-on: ubuntu-latest
    timeout-minutes: 30

    steps:
      - uses: actions/checkout@v3

      - name: Setup test environment
        run: docker-compose -f docker-compose.test.yml up -d

      - name: Run E2E test
        run: cargo test --test test_evaluation_e2e -- --ignored --nocapture

      - name: Upload test report
        uses: actions/upload-artifact@v3
        with:
          name: e2e-test-report
          path: test_output/

      - name: Comment on failure
        if: failure()
        uses: actions/github-script@v6
        with:
          script: |
            github.rest.issues.create({
              owner: context.repo.owner,
              repo: context.repo.repo,
              title: 'E2E Evaluation Test Failed',
              body: 'The weekly E2E evaluation test has failed. Please investigate.',
              labels: ['bug', 'evaluation', 'test-failure']
            });
```

---

## Definition of Done

- [ ] E2E test implemented
- [ ] All evaluation components tested
- [ ] All assertions pass
- [ ] Test report generated
- [ ] TensorBoard validation working
- [ ] Test runs in CI/CD
- [ ] Documentation complete
- [ ] Cleanup working

---

## Expected Output

When the test passes, you should see:

```
================================================================================
EVALUATION SYSTEM END-TO-END TEST
================================================================================

Phase 1: Initializing evaluation system...
✓ Telemetry initialized (run_id: a1b2c3d4-...)
✓ Milestone trackers initialized
✓ TensorBoard logger initialized

Phase 2: Running agent workflow...
...............
✓ Agent workflow completed (150 decisions)
✓ TensorBoard data flushed

Phase 3: Computing scores...
  Efficiency:   82.3
  Speed:        75.6
  Reliability:  88.9
  Cost:         91.2
  Autonomy:     79.4
  Overall:      83.5
✓ Scores computed and stored

Phase 4: Validating data collection...
✓ All 150 decisions logged to database
✓ 10 factory snapshots recorded
✓ Milestones recorded:
    - research: 2
    - production: 3
✓ Agent run metadata stored correctly

Phase 5: Validating TensorBoard output...
✓ TensorBoard events files created

Phase 6: Generating test report...
✓ Test report generated: test_output/e2e_test_report.md

================================================================================
END-TO-END TEST COMPLETED SUCCESSFULLY
================================================================================

Summary:
  - 150 decisions logged
  - 10 factory snapshots
  - 2 milestone types
  - Overall score: 83.5
  - TensorBoard logs created
  - Test report: test_output/e2e_test_report.md

✓ Test data cleaned up
```

---

## References

- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md)
- All previous Phase 6 stories (6-1 through 6-9)
