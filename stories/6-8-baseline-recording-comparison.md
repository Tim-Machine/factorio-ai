# Story 6-8: Baseline Recording and Comparison

## Overview
Implement baseline recording system to track agent improvement across versions and detect regressions.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 5-6 hours
**Depends On**: 6-7 (Analysis CLI Tools)
**Blocks**: 6-9 (Continuous Evaluation)

---

## Description

Create a baseline management system that records performance baselines for each agent version, computes statistical aggregates from multiple runs, and compares new runs against established baselines to detect improvement or regression. Enable automated performance tracking over time.

### Why This Matters
- Track improvement across agent versions
- Detect performance regressions early
- Establish performance targets
- Enable data-driven optimization
- Foundation for CI/CD integration

---

## Tasks

### Baseline Storage
- [ ] Create `baselines` table in database
- [ ] Store baseline per agent version
- [ ] Include all 5 dimension scores
- [ ] Store sample size and confidence intervals
- [ ] Track baseline creation date

### Baseline Computation
- [ ] Aggregate metrics from N successful runs
- [ ] Compute mean, median, std dev for each metric
- [ ] Calculate confidence intervals
- [ ] Handle outlier detection and filtering
- [ ] Require minimum sample size (5 runs)

### Baseline Management
- [ ] `baseline record <version>` - Create baseline from recent runs
- [ ] `baseline show <version>` - Display baseline metrics
- [ ] `baseline compare <version1> <version2>` - Compare baselines
- [ ] `baseline list` - List all baselines
- [ ] `baseline delete <version>` - Remove baseline

### Comparison Logic
- [ ] Compare run against version baseline
- [ ] Detect significant differences (t-test)
- [ ] Flag improvements and regressions
- [ ] Generate comparison report
- [ ] Compute confidence in assessment

### Auto-Baseline
- [ ] Automatically update baseline after N runs
- [ ] Configurable auto-update threshold
- [ ] Require manual approval for major changes
- [ ] Version baseline history tracking

### Testing
- [ ] Unit tests for baseline computation
- [ ] Test statistical significance detection
- [ ] Test outlier handling
- [ ] Integration test with database
- [ ] Test auto-update logic

---

## Acceptance Criteria

### Must Have
- ✅ Baselines stored in database
- ✅ Baseline computation from multiple runs
- ✅ Statistical significance testing
- ✅ Comparison against baseline
- ✅ CLI commands for baseline management

### Should Have
- ✅ Outlier detection and filtering
- ✅ Confidence intervals
- ✅ Minimum sample size enforcement
- ✅ Baseline versioning/history

### Nice to Have
- ✅ Auto-baseline updates
- ✅ Visualization of baseline trends
- ✅ Alerting on significant regressions
- ✅ Export baseline data

---

## Success Criteria

**Functional**:
- Baselines accurately represent agent performance
- Comparisons detect real changes
- Outliers handled appropriately
- Statistical tests valid

**Quality**:
- Clean baseline management API
- Good documentation
- Clear error messages
- Easy to interpret results

**Performance**:
- Baseline computation < 5 seconds
- Comparisons run quickly
- Minimal database overhead

---

## Implementation Guide

### Database Schema

Add to `agent_server/migrations/002_baselines.sql`:

```sql
-- Baselines table
CREATE TABLE baselines (
    id SERIAL PRIMARY KEY,
    agent_version TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Sample statistics
    sample_size INT NOT NULL,
    runs_analyzed UUID[],  -- Array of run IDs used

    -- Score baselines (mean ± std dev)
    efficiency_mean FLOAT,
    efficiency_std FLOAT,
    speed_mean FLOAT,
    speed_std FLOAT,
    reliability_mean FLOAT,
    reliability_std FLOAT,
    cost_mean FLOAT,
    cost_std FLOAT,
    autonomy_mean FLOAT,
    autonomy_std FLOAT,
    overall_mean FLOAT,
    overall_std FLOAT,

    -- Metric baselines
    goal_completion_time_mean FLOAT,
    goal_completion_time_std FLOAT,
    cost_per_goal_mean FLOAT,
    cost_per_goal_std FLOAT,
    tokens_per_decision_mean FLOAT,
    tokens_per_decision_std FLOAT,
    success_rate_mean FLOAT,
    success_rate_std FLOAT,

    -- Research time baselines (JSONB for flexibility)
    research_times JSONB,  -- {"automation": {"mean": 150, "std": 20}, ...}

    -- Metadata
    metadata JSONB
);

CREATE INDEX idx_baselines_version ON baselines(agent_version);

-- Baseline history (for tracking changes over time)
CREATE TABLE baseline_history (
    id SERIAL PRIMARY KEY,
    agent_version TEXT NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    baseline_snapshot JSONB NOT NULL,  -- Full baseline data

    FOREIGN KEY (agent_version) REFERENCES baselines(agent_version)
);

CREATE INDEX idx_baseline_history_version ON baseline_history(agent_version, recorded_at DESC);
```

### Baseline Module

`agent_server/src/baseline/mod.rs`:

```rust
use tokio_postgres::Client;
use std::sync::Arc;
use uuid::Uuid;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Baseline {
    pub agent_version: String,
    pub sample_size: usize,
    pub runs_analyzed: Vec<Uuid>,

    // Score statistics
    pub efficiency: Statistics,
    pub speed: Statistics,
    pub reliability: Statistics,
    pub cost: Statistics,
    pub autonomy: Statistics,
    pub overall: Statistics,

    // Metric statistics
    pub goal_completion_time: Statistics,
    pub cost_per_goal: Statistics,
    pub tokens_per_decision: Statistics,
    pub success_rate: Statistics,

    // Research times
    pub research_times: HashMap<String, Statistics>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Statistics {
    pub mean: f64,
    pub std_dev: f64,
    pub median: f64,
    pub min: f64,
    pub max: f64,
    pub confidence_interval_95: (f64, f64),
}

impl Statistics {
    pub fn from_samples(samples: &[f64]) -> Self {
        if samples.is_empty() {
            return Self::default();
        }

        let mean = samples.iter().sum::<f64>() / samples.len() as f64;

        let variance = samples.iter()
            .map(|x| (x - mean).powi(2))
            .sum::<f64>() / samples.len() as f64;
        let std_dev = variance.sqrt();

        let mut sorted = samples.to_vec();
        sorted.sort_by(|a, b| a.partial_cmp(b).unwrap());
        let median = sorted[sorted.len() / 2];

        let min = sorted[0];
        let max = sorted[sorted.len() - 1];

        // 95% confidence interval (z = 1.96 for 95%)
        let margin = 1.96 * std_dev / (samples.len() as f64).sqrt();
        let confidence_interval_95 = (mean - margin, mean + margin);

        Self {
            mean,
            std_dev,
            median,
            min,
            max,
            confidence_interval_95,
        }
    }

    pub fn is_significantly_different(&self, value: f64, threshold: f64) -> bool {
        // Check if value is more than threshold standard deviations from mean
        let z_score = (value - self.mean).abs() / self.std_dev;
        z_score > threshold
    }
}

impl Default for Statistics {
    fn default() -> Self {
        Self {
            mean: 0.0,
            std_dev: 0.0,
            median: 0.0,
            min: 0.0,
            max: 0.0,
            confidence_interval_95: (0.0, 0.0),
        }
    }
}

pub async fn compute_baseline(
    db: &Arc<Client>,
    agent_version: &str,
    min_runs: usize,
) -> Result<Baseline, anyhow::Error> {
    // Get recent successful runs for this version
    let runs = db.query(
        "SELECT run_id FROM agent_runs
         WHERE agent_version = $1 AND status = 'completed'
         ORDER BY started_at DESC
         LIMIT 10",
        &[&agent_version]
    ).await?;

    if runs.len() < min_runs {
        anyhow::bail!(
            "Insufficient runs for baseline (found {}, need {})",
            runs.len(),
            min_runs
        );
    }

    let run_ids: Vec<Uuid> = runs.iter().map(|r| r.get("run_id")).collect();

    // Collect scores from all runs
    let mut efficiency_scores = vec![];
    let mut speed_scores = vec![];
    let mut reliability_scores = vec![];
    let mut cost_scores = vec![];
    let mut autonomy_scores = vec![];
    let mut overall_scores = vec![];
    let mut goal_times = vec![];
    let mut costs_per_goal = vec![];
    let mut tokens_per_decision = vec![];
    let mut success_rates = vec![];

    for run_id in &run_ids {
        let row = db.query_one(
            "SELECT * FROM agent_runs WHERE run_id = $1",
            &[run_id]
        ).await?;

        if let Some(score) = row.get::<_, Option<f64>>("efficiency_score") {
            efficiency_scores.push(score);
        }
        if let Some(score) = row.get::<_, Option<f64>>("speed_score") {
            speed_scores.push(score);
        }
        if let Some(score) = row.get::<_, Option<f64>>("reliability_score") {
            reliability_scores.push(score);
        }
        if let Some(score) = row.get::<_, Option<f64>>("cost_score") {
            cost_scores.push(score);
        }
        if let Some(score) = row.get::<_, Option<f64>>("autonomy_score") {
            autonomy_scores.push(score);
        }
        if let Some(score) = row.get::<_, Option<f64>>("overall_score") {
            overall_scores.push(score);
        }

        // Get metrics
        let metrics_row = db.query_one(
            "SELECT
                 AVG(cost_usd) as avg_cost,
                 AVG(total_tokens) as avg_tokens,
                 COUNT(*) as decisions,
                 SUM(CASE WHEN success THEN 1 ELSE 0 END)::float / COUNT(*) as success_rate
             FROM llm_decisions WHERE run_id = $1",
            &[run_id]
        ).await?;

        tokens_per_decision.push(
            metrics_row.get::<_, Option<f64>>("avg_tokens").unwrap_or(0.0)
        );
        success_rates.push(
            metrics_row.get::<_, Option<f64>>("success_rate").unwrap_or(0.0)
        );

        // TODO: Collect goal completion times, cost per goal
    }

    Ok(Baseline {
        agent_version: agent_version.to_string(),
        sample_size: run_ids.len(),
        runs_analyzed: run_ids,
        efficiency: Statistics::from_samples(&efficiency_scores),
        speed: Statistics::from_samples(&speed_scores),
        reliability: Statistics::from_samples(&reliability_scores),
        cost: Statistics::from_samples(&cost_scores),
        autonomy: Statistics::from_samples(&autonomy_scores),
        overall: Statistics::from_samples(&overall_scores),
        goal_completion_time: Statistics::from_samples(&goal_times),
        cost_per_goal: Statistics::from_samples(&costs_per_goal),
        tokens_per_decision: Statistics::from_samples(&tokens_per_decision),
        success_rate: Statistics::from_samples(&success_rates),
        research_times: HashMap::new(),  // TODO: Aggregate research times
    })
}

pub async fn store_baseline(
    db: &Arc<Client>,
    baseline: &Baseline,
) -> Result<(), anyhow::Error> {
    // Store in baselines table
    db.execute(
        "INSERT INTO baselines (
            agent_version, sample_size, runs_analyzed,
            efficiency_mean, efficiency_std,
            speed_mean, speed_std,
            reliability_mean, reliability_std,
            cost_mean, cost_std,
            autonomy_mean, autonomy_std,
            overall_mean, overall_std,
            goal_completion_time_mean, goal_completion_time_std,
            cost_per_goal_mean, cost_per_goal_std,
            tokens_per_decision_mean, tokens_per_decision_std,
            success_rate_mean, success_rate_std,
            research_times
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21, $22, $23, $24)
        ON CONFLICT (agent_version)
        DO UPDATE SET
            updated_at = NOW(),
            sample_size = EXCLUDED.sample_size,
            runs_analyzed = EXCLUDED.runs_analyzed,
            efficiency_mean = EXCLUDED.efficiency_mean,
            efficiency_std = EXCLUDED.efficiency_std,
            speed_mean = EXCLUDED.speed_mean,
            speed_std = EXCLUDED.speed_std,
            reliability_mean = EXCLUDED.reliability_mean,
            reliability_std = EXCLUDED.reliability_std,
            cost_mean = EXCLUDED.cost_mean,
            cost_std = EXCLUDED.cost_std,
            autonomy_mean = EXCLUDED.autonomy_mean,
            autonomy_std = EXCLUDED.autonomy_std,
            overall_mean = EXCLUDED.overall_mean,
            overall_std = EXCLUDED.overall_std,
            goal_completion_time_mean = EXCLUDED.goal_completion_time_mean,
            goal_completion_time_std = EXCLUDED.goal_completion_time_std,
            cost_per_goal_mean = EXCLUDED.cost_per_goal_mean,
            cost_per_goal_std = EXCLUDED.cost_per_goal_std,
            tokens_per_decision_mean = EXCLUDED.tokens_per_decision_mean,
            tokens_per_decision_std = EXCLUDED.tokens_per_decision_std,
            success_rate_mean = EXCLUDED.success_rate_mean,
            success_rate_std = EXCLUDED.success_rate_std,
            research_times = EXCLUDED.research_times",
        &[
            &baseline.agent_version,
            &(baseline.sample_size as i32),
            &baseline.runs_analyzed,
            &baseline.efficiency.mean,
            &baseline.efficiency.std_dev,
            &baseline.speed.mean,
            &baseline.speed.std_dev,
            &baseline.reliability.mean,
            &baseline.reliability.std_dev,
            &baseline.cost.mean,
            &baseline.cost.std_dev,
            &baseline.autonomy.mean,
            &baseline.autonomy.std_dev,
            &baseline.overall.mean,
            &baseline.overall.std_dev,
            &baseline.goal_completion_time.mean,
            &baseline.goal_completion_time.std_dev,
            &baseline.cost_per_goal.mean,
            &baseline.cost_per_goal.std_dev,
            &baseline.tokens_per_decision.mean,
            &baseline.tokens_per_decision.std_dev,
            &baseline.success_rate.mean,
            &baseline.success_rate.std_dev,
            &serde_json::to_value(&baseline.research_times)?,
        ],
    ).await?;

    // Store in history
    db.execute(
        "INSERT INTO baseline_history (agent_version, baseline_snapshot)
         VALUES ($1, $2)",
        &[
            &baseline.agent_version,
            &serde_json::to_value(baseline)?,
        ],
    ).await?;

    tracing::info!(
        version = baseline.agent_version,
        sample_size = baseline.sample_size,
        "Baseline recorded"
    );

    Ok(())
}

pub async fn load_baseline(
    db: &Arc<Client>,
    agent_version: &str,
) -> Result<Option<Baseline>, anyhow::Error> {
    let row = db.query_opt(
        "SELECT * FROM baselines WHERE agent_version = $1",
        &[&agent_version]
    ).await?;

    if let Some(row) = row {
        let baseline = Baseline {
            agent_version: row.get("agent_version"),
            sample_size: row.get::<_, i32>("sample_size") as usize,
            runs_analyzed: row.get("runs_analyzed"),
            efficiency: Statistics {
                mean: row.get("efficiency_mean"),
                std_dev: row.get("efficiency_std"),
                ..Default::default()
            },
            speed: Statistics {
                mean: row.get("speed_mean"),
                std_dev: row.get("speed_std"),
                ..Default::default()
            },
            reliability: Statistics {
                mean: row.get("reliability_mean"),
                std_dev: row.get("reliability_std"),
                ..Default::default()
            },
            cost: Statistics {
                mean: row.get("cost_mean"),
                std_dev: row.get("cost_std"),
                ..Default::default()
            },
            autonomy: Statistics {
                mean: row.get("autonomy_mean"),
                std_dev: row.get("autonomy_std"),
                ..Default::default()
            },
            overall: Statistics {
                mean: row.get("overall_mean"),
                std_dev: row.get("overall_std"),
                ..Default::default()
            },
            goal_completion_time: Statistics {
                mean: row.get("goal_completion_time_mean"),
                std_dev: row.get("goal_completion_time_std"),
                ..Default::default()
            },
            cost_per_goal: Statistics {
                mean: row.get("cost_per_goal_mean"),
                std_dev: row.get("cost_per_goal_std"),
                ..Default::default()
            },
            tokens_per_decision: Statistics {
                mean: row.get("tokens_per_decision_mean"),
                std_dev: row.get("tokens_per_decision_std"),
                ..Default::default()
            },
            success_rate: Statistics {
                mean: row.get("success_rate_mean"),
                std_dev: row.get("success_rate_std"),
                ..Default::default()
            },
            research_times: serde_json::from_value(row.get("research_times"))?,
        };

        Ok(Some(baseline))
    } else {
        Ok(None)
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ComparisonResult {
    pub dimension: String,
    pub baseline_mean: f64,
    pub current_value: f64,
    pub delta: f64,
    pub delta_percent: f64,
    pub z_score: f64,
    pub is_significant: bool,
    pub is_improvement: bool,
}

pub fn compare_against_baseline(
    baseline: &Baseline,
    current_scores: &AgentQualityScore,
) -> Vec<ComparisonResult> {
    let mut results = vec![];

    let dimensions = vec![
        ("Efficiency", baseline.efficiency.clone(), current_scores.efficiency_score as f64),
        ("Speed", baseline.speed.clone(), current_scores.speed_score as f64),
        ("Reliability", baseline.reliability.clone(), current_scores.reliability_score as f64),
        ("Cost", baseline.cost.clone(), current_scores.cost_score as f64),
        ("Autonomy", baseline.autonomy.clone(), current_scores.autonomy_score as f64),
        ("Overall", baseline.overall.clone(), current_scores.overall_score as f64),
    ];

    for (name, baseline_stats, current) in dimensions {
        let delta = current - baseline_stats.mean;
        let delta_percent = (delta / baseline_stats.mean) * 100.0;
        let z_score = delta / baseline_stats.std_dev;

        // Significant if |z_score| > 2 (roughly 95% confidence)
        let is_significant = z_score.abs() > 2.0;
        let is_improvement = delta > 0.0;

        results.push(ComparisonResult {
            dimension: name.to_string(),
            baseline_mean: baseline_stats.mean,
            current_value: current,
            delta,
            delta_percent,
            z_score,
            is_significant,
            is_improvement,
        });
    }

    results
}
```

### CLI Commands

Add to `eval-cli/src/commands/baseline.rs`:

```rust
use crate::database::Database;
use clap::Subcommand;

#[derive(Subcommand)]
pub enum BaselineCommands {
    /// Record baseline from recent runs
    Record {
        version: String,
        #[arg(long, default_value = "5")]
        min_runs: usize,
    },
    /// Show baseline metrics
    Show {
        version: String,
    },
    /// Compare two baselines
    Compare {
        version1: String,
        version2: String,
    },
    /// List all baselines
    List,
    /// Delete a baseline
    Delete {
        version: String,
    },
}

pub async fn execute(command: BaselineCommands, db: &Database) -> Result<(), anyhow::Error> {
    match command {
        BaselineCommands::Record { version, min_runs } => {
            record_baseline(&version, min_runs, db).await?
        }
        BaselineCommands::Show { version } => {
            show_baseline(&version, db).await?
        }
        BaselineCommands::Compare { version1, version2 } => {
            compare_baselines(&version1, &version2, db).await?
        }
        BaselineCommands::List => {
            list_baselines(db).await?
        }
        BaselineCommands::Delete { version } => {
            delete_baseline(&version, db).await?
        }
    }
    Ok(())
}

async fn record_baseline(
    version: &str,
    min_runs: usize,
    db: &Database,
) -> Result<(), anyhow::Error> {
    println!("Computing baseline for version {}...", version);

    let baseline = baseline::compute_baseline(db, version, min_runs).await?;
    baseline::store_baseline(db, &baseline).await?;

    println!("✓ Baseline recorded from {} runs", baseline.sample_size);
    println!("\nOverall Score: {:.1} ± {:.1}", baseline.overall.mean, baseline.overall.std_dev);

    Ok(())
}

async fn show_baseline(version: &str, db: &Database) -> Result<(), anyhow::Error> {
    let baseline = baseline::load_baseline(db, version).await?
        .ok_or_else(|| anyhow::anyhow!("No baseline found for version {}", version))?;

    println!("\n{}", format!("Baseline for {}", version).bold());
    println!("{}", "=".repeat(80));
    println!("Sample Size: {} runs", baseline.sample_size);
    println!();

    let mut table = comfy_table::Table::new();
    table.set_header(vec!["Dimension", "Mean", "Std Dev", "95% CI"]);

    let dimensions = vec![
        ("Overall", &baseline.overall),
        ("Efficiency", &baseline.efficiency),
        ("Speed", &baseline.speed),
        ("Reliability", &baseline.reliability),
        ("Cost", &baseline.cost),
        ("Autonomy", &baseline.autonomy),
    ];

    for (name, stats) in dimensions {
        table.add_row(vec![
            name.to_string(),
            format!("{:.1}", stats.mean),
            format!("{:.1}", stats.std_dev),
            format!("[{:.1}, {:.1}]", stats.confidence_interval_95.0, stats.confidence_interval_95.1),
        ]);
    }

    println!("{table}\n");

    Ok(())
}
```

---

## Testing

```rust
#[tokio::test]
async fn test_baseline_computation() {
    let db = setup_test_database().await;

    // Insert test runs
    for i in 0..5 {
        insert_test_run_with_scores(&db, "v0.5.2", 80.0 + i as f64).await;
    }

    // Compute baseline
    let baseline = baseline::compute_baseline(&db, "v0.5.2", 5).await.unwrap();

    assert_eq!(baseline.sample_size, 5);
    assert!(baseline.overall.mean > 0.0);
    assert!(baseline.overall.std_dev > 0.0);
}

#[tokio::test]
async fn test_significance_detection() {
    let stats = Statistics {
        mean: 80.0,
        std_dev: 5.0,
        ..Default::default()
    };

    // Within 2 std devs - not significant
    assert!(!stats.is_significantly_different(85.0, 2.0));

    // Beyond 2 std devs - significant
    assert!(stats.is_significantly_different(95.0, 2.0));
}
```

---

## Definition of Done

- [ ] Baselines table schema created
- [ ] Baseline computation implemented
- [ ] Statistical significance testing working
- [ ] Baseline storage and loading functional
- [ ] CLI commands implemented
- [ ] Comparison logic correct
- [ ] All unit tests pass
- [ ] Integration tests pass
- [ ] Documentation complete

---

## References

- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md#baseline-recording)
- [Statistical Testing](https://en.wikipedia.org/wiki/Student%27s_t-test)
