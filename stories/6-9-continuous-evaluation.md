# Story 6-9: Continuous Evaluation Integration

## Overview
Integrate evaluation system into CI/CD pipeline with automated test scenarios and regression detection.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 6-8 hours
**Depends On**: 6-8 (Baseline Recording)
**Blocks**: 6-10 (End-to-End Test)

---

## Description

Create automated test scenarios that run in CI/CD, compare results against baselines, detect regressions automatically, and fail builds on significant performance degradation. Enable continuous performance monitoring throughout development.

### Why This Matters
- Catch regressions early in development
- Automate performance testing
- Prevent performance degradation from merging
- Track performance trends over time
- Enable data-driven development workflow

---

## Tasks

### Test Scenarios
- [ ] Create test scenario definitions (YAML/TOML)
- [ ] Define success criteria per scenario
- [ ] Implement scenario runner
- [ ] Support timeout and resource limits
- [ ] Generate reproducible test environments

### Automated Testing
- [ ] Create test runner script
- [ ] Run agent in headless mode
- [ ] Capture evaluation data
- [ ] Compare against baseline
- [ ] Generate test report

### Regression Detection
- [ ] Implement regression detection logic
- [ ] Define significance thresholds
- [ ] Check all 5 dimensions
- [ ] Flag critical vs minor regressions
- [ ] Generate detailed regression report

### CI/CD Integration
- [ ] Create GitHub Actions workflow
- [ ] Docker container for testing
- [ ] Automated test execution
- [ ] Comment PR with results
- [ ] Block merge on critical regressions

### Reporting
- [ ] Generate HTML test report
- [ ] Include charts and visualizations
- [ ] Show baseline comparison
- [ ] Highlight regressions
- [ ] Export test artifacts

### Testing
- [ ] Unit tests for regression detection
- [ ] Test scenario execution
- [ ] Test CI pipeline locally
- [ ] End-to-end CI test

---

## Acceptance Criteria

### Must Have
- ✅ Automated test scenarios run successfully
- ✅ Regression detection working
- ✅ CI/CD pipeline integrated
- ✅ Test reports generated
- ✅ PR comments with results

### Should Have
- ✅ Multiple test scenarios
- ✅ Configurable thresholds
- ✅ Test artifact storage
- ✅ Trend visualization

### Nice to Have
- ✅ Slack/Discord notifications
- ✅ Performance dashboard
- ✅ Historical comparison
- ✅ Automatic issue creation on regression

---

## Success Criteria

**Functional**:
- Tests run automatically on commits
- Regressions detected correctly
- False positives minimized
- Reports accurate and useful

**Quality**:
- Clear documentation
- Easy to add new scenarios
- Good error messages
- Reproducible tests

**Performance**:
- Tests complete in < 30 minutes
- Minimal CI resource usage
- Efficient data collection

---

## Implementation Guide

### Test Scenario Definition

`tests/scenarios/quick_test.toml`:

```toml
[scenario]
name = "Quick Test"
description = "Fast test scenario for CI (15 minutes)"
timeout_seconds = 900
max_decisions = 200

[initial_state]
world_seed = 12345
starting_items = [
    { name = "burner-mining-drill", count = 10 },
    { name = "stone-furnace", count = 10 },
    { name = "burner-inserter", count = 20 },
]

[goals]
initial_goal = "Produce 1000 iron plates"
secondary_goals = [
    "Research automation",
    "Build 10 assembling machines",
]

[acceptance_criteria]
min_overall_score = 70.0
min_efficiency_score = 65.0
min_reliability_score = 80.0
max_cost_usd = 1.00
max_duration_seconds = 900
```

### Scenario Runner

`agent_server/src/testing/scenario_runner.rs`:

```rust
use tokio::time::{timeout, Duration};
use std::path::Path;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Deserialize)]
pub struct TestScenario {
    pub scenario: ScenarioConfig,
    pub initial_state: InitialState,
    pub goals: Goals,
    pub acceptance_criteria: AcceptanceCriteria,
}

#[derive(Debug, Clone, Deserialize)]
pub struct ScenarioConfig {
    pub name: String,
    pub description: String,
    pub timeout_seconds: u64,
    pub max_decisions: Option<usize>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct InitialState {
    pub world_seed: u64,
    pub starting_items: Vec<Item>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct Item {
    pub name: String,
    pub count: u32,
}

#[derive(Debug, Clone, Deserialize)]
pub struct Goals {
    pub initial_goal: String,
    pub secondary_goals: Vec<String>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct AcceptanceCriteria {
    pub min_overall_score: Option<f32>,
    pub min_efficiency_score: Option<f32>,
    pub min_speed_score: Option<f32>,
    pub min_reliability_score: Option<f32>,
    pub min_cost_score: Option<f32>,
    pub min_autonomy_score: Option<f32>,
    pub max_cost_usd: Option<f32>,
    pub max_duration_seconds: Option<u64>,
}

#[derive(Debug, Clone, Serialize)]
pub struct TestResult {
    pub scenario_name: String,
    pub passed: bool,
    pub run_id: Uuid,
    pub duration_seconds: f32,
    pub scores: AgentQualityScore,
    pub baseline_comparison: Option<Vec<ComparisonResult>>,
    pub failures: Vec<String>,
}

pub async fn run_scenario(
    scenario_path: &Path,
    agent_version: &str,
    db: Arc<Client>,
) -> Result<TestResult, anyhow::Error> {
    // Load scenario
    let scenario_content = std::fs::read_to_string(scenario_path)?;
    let scenario: TestScenario = toml::from_str(&scenario_content)?;

    info!(
        scenario = scenario.scenario.name,
        "Running test scenario"
    );

    // Initialize agent and game
    let run_id = Uuid::new_v4();
    let telemetry = Arc::new(TelemetryCollector::new(Arc::clone(&db)).await);
    telemetry.start_run(
        agent_version,
        "test",
        "claude-sonnet-4.5",
        Some(&scenario.scenario.name),
        Some(&scenario.goals.initial_goal),
    ).await?;

    // Run with timeout
    let start = std::time::Instant::now();
    let run_result = timeout(
        Duration::from_secs(scenario.scenario.timeout_seconds),
        run_agent_test(
            &scenario,
            Arc::clone(&telemetry),
            Arc::clone(&db),
        ),
    ).await;

    let duration = start.elapsed().as_secs_f32();

    // Handle timeout
    if run_result.is_err() {
        telemetry.end_run(
            "timeout",
            Some("Test scenario timed out"),
            RunSummary::default(),
        ).await?;

        return Ok(TestResult {
            scenario_name: scenario.scenario.name.clone(),
            passed: false,
            run_id: telemetry.run_id(),
            duration_seconds: duration,
            scores: AgentQualityScore::default(),
            baseline_comparison: None,
            failures: vec!["Test timed out".to_string()],
        });
    }

    // Compute final scores
    let metrics = scoring::metrics::aggregate_metrics(&db, run_id).await?;
    let baseline = baseline::load_baseline(&db, agent_version).await?;
    let scores = if let Some(ref baseline) = baseline {
        AgentQualityScore::calculate(&metrics, baseline)
    } else {
        // No baseline yet, use default
        AgentQualityScore::calculate(&metrics, &Baseline::default())
    };

    // Compare against baseline
    let baseline_comparison = baseline.as_ref().map(|b| {
        baseline::compare_against_baseline(b, &scores)
    });

    // Check acceptance criteria
    let failures = check_acceptance_criteria(&scenario.acceptance_criteria, &scores, duration);

    let passed = failures.is_empty();

    // End run
    telemetry.end_run(
        if passed { "completed" } else { "failed" },
        if !passed { Some("Acceptance criteria not met") } else { None },
        RunSummary {
            total_decisions: metrics.decisions_made as i32,
            total_cost_usd: metrics.total_cost_usd,
            total_duration_seconds: duration as i32,
            success_rate: metrics.tool_calls_successful as f32 / metrics.tool_calls_total as f32,
            efficiency_score: scores.efficiency_score,
            speed_score: scores.speed_score,
            reliability_score: scores.reliability_score,
            cost_score: scores.cost_score,
            autonomy_score: scores.autonomy_score,
            overall_score: scores.overall_score,
        },
    ).await?;

    Ok(TestResult {
        scenario_name: scenario.scenario.name,
        passed,
        run_id,
        duration_seconds: duration,
        scores,
        baseline_comparison,
        failures,
    })
}

fn check_acceptance_criteria(
    criteria: &AcceptanceCriteria,
    scores: &AgentQualityScore,
    duration: f32,
) -> Vec<String> {
    let mut failures = vec![];

    if let Some(min) = criteria.min_overall_score {
        if scores.overall_score < min {
            failures.push(format!(
                "Overall score {:.1} below minimum {:.1}",
                scores.overall_score, min
            ));
        }
    }

    if let Some(min) = criteria.min_efficiency_score {
        if scores.efficiency_score < min {
            failures.push(format!(
                "Efficiency score {:.1} below minimum {:.1}",
                scores.efficiency_score, min
            ));
        }
    }

    if let Some(min) = criteria.min_reliability_score {
        if scores.reliability_score < min {
            failures.push(format!(
                "Reliability score {:.1} below minimum {:.1}",
                scores.reliability_score, min
            ));
        }
    }

    if let Some(max) = criteria.max_duration_seconds {
        if duration > max as f32 {
            failures.push(format!(
                "Duration {:.1}s exceeded maximum {}s",
                duration, max
            ));
        }
    }

    failures
}
```

### Regression Detection

`agent_server/src/testing/regression.rs`:

```rust
use crate::baseline::{Baseline, ComparisonResult};
use crate::scoring::AgentQualityScore;

#[derive(Debug, Clone)]
pub struct RegressionReport {
    pub has_critical_regression: bool,
    pub has_minor_regression: bool,
    pub regressions: Vec<RegressionItem>,
    pub improvements: Vec<RegressionItem>,
}

#[derive(Debug, Clone)]
pub struct RegressionItem {
    pub dimension: String,
    pub baseline_mean: f64,
    pub current_value: f64,
    pub delta_percent: f64,
    pub severity: RegressionSeverity,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RegressionSeverity {
    Critical,  // > 10% degradation
    Major,     // 5-10% degradation
    Minor,     // 2-5% degradation
    Negligible, // < 2% degradation
}

pub fn detect_regressions(
    baseline: &Baseline,
    scores: &AgentQualityScore,
    threshold_critical: f64,  // Default: 10%
    threshold_major: f64,     // Default: 5%
    threshold_minor: f64,     // Default: 2%
) -> RegressionReport {
    let comparisons = baseline::compare_against_baseline(baseline, scores);

    let mut regressions = vec![];
    let mut improvements = vec![];
    let mut has_critical = false;
    let mut has_minor = false;

    for comp in comparisons {
        let abs_delta_pct = comp.delta_percent.abs();

        if comp.is_significant {
            let severity = if abs_delta_pct > threshold_critical {
                RegressionSeverity::Critical
            } else if abs_delta_pct > threshold_major {
                RegressionSeverity::Major
            } else if abs_delta_pct > threshold_minor {
                RegressionSeverity::Minor
            } else {
                RegressionSeverity::Negligible
            };

            let item = RegressionItem {
                dimension: comp.dimension.clone(),
                baseline_mean: comp.baseline_mean,
                current_value: comp.current_value,
                delta_percent: comp.delta_percent,
                severity,
            };

            if comp.is_improvement {
                improvements.push(item);
            } else {
                // Regression
                if severity == RegressionSeverity::Critical {
                    has_critical = true;
                }
                if severity != RegressionSeverity::Negligible {
                    has_minor = true;
                }
                regressions.push(item);
            }
        }
    }

    RegressionReport {
        has_critical_regression: has_critical,
        has_minor_regression: has_minor,
        regressions,
        improvements,
    }
}

pub fn format_regression_report(report: &RegressionReport) -> String {
    let mut output = String::new();

    output.push_str("## Regression Report\n\n");

    if report.has_critical_regression {
        output.push_str("⛔ **CRITICAL REGRESSIONS DETECTED**\n\n");
    } else if report.has_minor_regression {
        output.push_str("⚠️ **Minor regressions detected**\n\n");
    } else if report.regressions.is_empty() && report.improvements.is_empty() {
        output.push_str("✅ **No significant changes**\n\n");
    } else {
        output.push_str("✅ **No regressions detected**\n\n");
    }

    if !report.regressions.is_empty() {
        output.push_str("### Regressions\n\n");
        output.push_str("| Dimension | Baseline | Current | Change | Severity |\n");
        output.push_str("|-----------|----------|---------|--------|----------|\n");

        for item in &report.regressions {
            let severity_icon = match item.severity {
                RegressionSeverity::Critical => "🔴",
                RegressionSeverity::Major => "🟠",
                RegressionSeverity::Minor => "🟡",
                RegressionSeverity::Negligible => "⚪",
            };

            output.push_str(&format!(
                "| {} | {:.1} | {:.1} | {:.1}% | {} {:?} |\n",
                item.dimension,
                item.baseline_mean,
                item.current_value,
                item.delta_percent,
                severity_icon,
                item.severity
            ));
        }
        output.push_str("\n");
    }

    if !report.improvements.is_empty() {
        output.push_str("### Improvements\n\n");
        output.push_str("| Dimension | Baseline | Current | Change |\n");
        output.push_str("|-----------|----------|---------|--------|\n");

        for item in &report.improvements {
            output.push_str(&format!(
                "| {} | {:.1} | {:.1} | +{:.1}% |\n",
                item.dimension,
                item.baseline_mean,
                item.current_value,
                item.delta_percent
            ));
        }
        output.push_str("\n");
    }

    output
}
```

### GitHub Actions Workflow

`.github/workflows/evaluation.yml`:

```yaml
name: Evaluation Tests

on:
  pull_request:
    branches: [main, develop]
  push:
    branches: [main, develop]

jobs:
  evaluation-test:
    runs-on: ubuntu-latest
    timeout-minutes: 45

    services:
      postgres:
        image: timescale/timescaledb:latest-pg15
        env:
          POSTGRES_PASSWORD: factorio_dev
          POSTGRES_USER: factorio_agent
          POSTGRES_DB: factorio_evals
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
        ports:
          - 5432:5432

    steps:
      - uses: actions/checkout@v3

      - name: Setup Rust
        uses: actions-rs/toolchain@v1
        with:
          toolchain: stable
          override: true

      - name: Cache Cargo
        uses: actions/cache@v3
        with:
          path: |
            ~/.cargo/bin/
            ~/.cargo/registry/index/
            ~/.cargo/registry/cache/
            ~/.cargo/git/db/
            target/
          key: ${{ runner.os }}-cargo-${{ hashFiles('**/Cargo.lock') }}

      - name: Install Factorio (headless)
        run: |
          wget https://factorio.com/get-download/stable/headless/linux64 -O factorio.tar.xz
          tar -xf factorio.tar.xz
          mv factorio /opt/factorio

      - name: Setup database
        env:
          DATABASE_URL: postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals
        run: |
          cargo install sqlx-cli --no-default-features --features postgres
          sqlx migrate run --source agent_server/migrations

      - name: Build agent
        run: |
          cd agent_server
          cargo build --release

      - name: Run evaluation test
        env:
          DATABASE_URL: postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals
          ANTHROPIC_API_KEY: ${{ secrets.ANTHROPIC_API_KEY }}
        run: |
          cargo run --release --bin test-runner -- \
            --scenario tests/scenarios/quick_test.toml \
            --version ${{ github.sha }} \
            --output test-results.json

      - name: Check for regressions
        id: regression-check
        run: |
          cargo run --release --bin eval-cli -- baseline compare \
            --current test-results.json \
            --version main \
            --output regression-report.md

          # Set output for PR comment
          echo "report<<EOF" >> $GITHUB_OUTPUT
          cat regression-report.md >> $GITHUB_OUTPUT
          echo "EOF" >> $GITHUB_OUTPUT

          # Check if critical regressions detected
          if grep -q "CRITICAL REGRESSIONS" regression-report.md; then
            echo "has_critical_regression=true" >> $GITHUB_OUTPUT
            exit 1
          fi

      - name: Comment PR
        if: github.event_name == 'pull_request'
        uses: actions/github-script@v6
        with:
          script: |
            const report = `${{ steps.regression-check.outputs.report }}`;
            github.rest.issues.createComment({
              issue_number: context.issue.number,
              owner: context.repo.owner,
              repo: context.repo.repo,
              body: report
            });

      - name: Upload test results
        uses: actions/upload-artifact@v3
        with:
          name: test-results
          path: |
            test-results.json
            regression-report.md
            tensorboard_logs/

      - name: Fail on critical regression
        if: steps.regression-check.outputs.has_critical_regression == 'true'
        run: exit 1
```

### Test Runner Binary

`agent_server/src/bin/test_runner.rs`:

```rust
use clap::Parser;
use std::path::PathBuf;

#[derive(Parser)]
struct Args {
    #[arg(long)]
    scenario: PathBuf,

    #[arg(long)]
    version: String,

    #[arg(long)]
    output: PathBuf,

    #[arg(long, default_value = "postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals")]
    database_url: String,
}

#[tokio::main]
async fn main() -> Result<(), anyhow::Error> {
    let args = Args::parse();

    // Connect to database
    let db = database::connect(&args.database_url).await?;

    // Run scenario
    let result = scenario_runner::run_scenario(
        &args.scenario,
        &args.version,
        Arc::new(db),
    ).await?;

    // Write results
    let output_json = serde_json::to_string_pretty(&result)?;
    std::fs::write(&args.output, output_json)?;

    // Print summary
    println!("\n{}", "=".repeat(80));
    println!("Test Scenario: {}", result.scenario_name);
    println!("Result: {}", if result.passed { "✅ PASSED" } else { "❌ FAILED" });
    println!("Duration: {:.1}s", result.duration_seconds);
    println!("Overall Score: {:.1}", result.scores.overall_score);

    if !result.failures.is_empty() {
        println!("\nFailures:");
        for failure in &result.failures {
            println!("  - {}", failure);
        }
    }

    // Exit with appropriate code
    if result.passed {
        Ok(())
    } else {
        std::process::exit(1);
    }
}
```

---

## Testing

```rust
#[tokio::test]
async fn test_scenario_execution() {
    let db = setup_test_database().await;
    let scenario_path = Path::new("tests/scenarios/quick_test.toml");

    let result = scenario_runner::run_scenario(
        scenario_path,
        "test",
        Arc::new(db),
    ).await.unwrap();

    assert!(result.duration_seconds > 0.0);
    assert!(result.scores.overall_score >= 0.0);
}

#[test]
fn test_regression_detection() {
    let baseline = create_test_baseline(80.0);
    let scores = create_test_scores(70.0); // 12.5% drop

    let report = regression::detect_regressions(
        &baseline,
        &scores,
        10.0, // critical threshold
        5.0,  // major threshold
        2.0,  // minor threshold
    );

    assert!(report.has_critical_regression);
    assert!(!report.regressions.is_empty());
}
```

---

## Definition of Done

- [ ] Test scenario format defined
- [ ] Scenario runner implemented
- [ ] Regression detection working
- [ ] GitHub Actions workflow configured
- [ ] PR comments with results
- [ ] Test reports generated
- [ ] Critical regressions block merge
- [ ] All tests pass
- [ ] Documentation complete

---

## References

- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md#continuous-evaluation)
- [GitHub Actions Documentation](https://docs.github.com/en/actions)
