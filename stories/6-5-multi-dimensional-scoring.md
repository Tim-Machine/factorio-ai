# Story 6-5: Multi-Dimensional Scoring Algorithm

## Overview
Implement the 5-dimensional scoring algorithm for comprehensive agent quality measurement.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 8 hours
**Depends On**: 6-2 (TelemetryCollector), 6-3 (Research Tracking), 6-4 (Production Tracking)
**Blocks**: 6-6 (TensorBoard Integration)

---

## Description

Calculate agent quality across 5 dimensions: Efficiency, Speed, Reliability, Cost, and Autonomy. Compute scores periodically and store in database for tracking improvement over time. Enable comparative analysis across agent versions.

### Why This Matters
- Provides comprehensive quality measurement
- Enables tracking improvement across versions
- Identifies strengths and weaknesses
- Guides optimization priorities
- Foundation for automated regression detection

---

## Tasks

### Core Implementation
- [ ] Create `scoring` module structure
- [ ] Implement efficiency score calculation
- [ ] Implement speed score calculation
- [ ] Implement reliability score calculation
- [ ] Implement cost score calculation
- [ ] Implement autonomy score calculation
- [ ] Implement weighted composite score

### Data Aggregation
- [ ] Create `MetricsAggregator` to collect data from database
- [ ] Query LLM decisions for analysis
- [ ] Query factory snapshots for metrics
- [ ] Query milestones for timing data
- [ ] Compute rolling averages and statistics

### Baseline Management
- [ ] Create baseline storage system
- [ ] Compute baseline from historical runs
- [ ] Update baselines periodically
- [ ] Handle missing baseline data gracefully

### Integration
- [ ] Add score computation to background task
- [ ] Compute scores every 5 minutes
- [ ] Store scores in agent_runs table
- [ ] Update scores on run completion

### Testing
- [ ] Unit tests for each dimension calculation
- [ ] Integration test with full scoring pipeline
- [ ] Test baseline computation
- [ ] Test edge cases (division by zero, missing data)

---

## Acceptance Criteria

### Must Have
- ✅ All 5 dimensions calculated correctly
- ✅ Composite score computed with correct weights
- ✅ Scores stored in database
- ✅ Baseline comparison working
- ✅ Handles missing data gracefully

### Should Have
- ✅ Configurable dimension weights
- ✅ Historical baseline tracking
- ✅ Score computation efficient (< 1s)
- ✅ Detailed score breakdown available

### Nice to Have
- ✅ Per-dimension sub-score tracking
- ✅ Score prediction (estimated final score)
- ✅ Anomaly detection (unusual score patterns)

---

## Success Criteria

**Functional**:
- Scores accurately reflect agent performance
- Baseline comparison shows improvement/regression
- All edge cases handled
- Scores consistent across runs

**Quality**:
- Well-documented score formulas
- Clear separation of concerns
- Easy to add new dimensions
- Comprehensive error handling

**Performance**:
- Score computation < 1 second
- Minimal database load
- Efficient data aggregation

---

## Implementation Guide

### Module Structure

`agent_server/src/scoring/mod.rs`:

```rust
pub mod efficiency;
pub mod speed;
pub mod reliability;
pub mod cost;
pub mod autonomy;
pub mod metrics;
pub mod baseline;

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AgentQualityScore {
    pub efficiency_score: f32,      // 0-100
    pub speed_score: f32,           // 0-150 (bonus possible)
    pub reliability_score: f32,     // 0-100
    pub cost_score: f32,            // 0-150 (bonus possible)
    pub autonomy_score: f32,        // 0-100
    pub overall_score: f32,         // Weighted composite

    // Detailed breakdowns (optional)
    pub efficiency_breakdown: Option<EfficiencyBreakdown>,
    pub speed_breakdown: Option<SpeedBreakdown>,
    pub reliability_breakdown: Option<ReliabilityBreakdown>,
    pub cost_breakdown: Option<CostBreakdown>,
    pub autonomy_breakdown: Option<AutonomyBreakdown>,
}

impl AgentQualityScore {
    pub fn calculate(metrics: &AgentMetrics, baseline: &Baseline) -> Self {
        let efficiency_score = efficiency::calculate(metrics);
        let speed_score = speed::calculate(metrics, baseline);
        let reliability_score = reliability::calculate(metrics);
        let cost_score = cost::calculate(metrics, baseline);
        let autonomy_score = autonomy::calculate(metrics);

        // Weighted composite
        // Reliability: 30%, Efficiency: 25%, Speed: 20%, Cost: 15%, Autonomy: 10%
        let overall_score =
            efficiency_score * 0.25 +
            speed_score * 0.20 +
            reliability_score * 0.30 +
            cost_score * 0.15 +
            autonomy_score * 0.10;

        Self {
            efficiency_score,
            speed_score,
            reliability_score,
            cost_score,
            autonomy_score,
            overall_score,
            efficiency_breakdown: None,
            speed_breakdown: None,
            reliability_breakdown: None,
            cost_breakdown: None,
            autonomy_breakdown: None,
        }
    }
}
```

### Efficiency Score

`agent_server/src/scoring/efficiency.rs`:

```rust
use super::metrics::AgentMetrics;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EfficiencyBreakdown {
    pub waste_score: f32,               // 30% weight
    pub production_efficiency: f32,     // 40% weight
    pub power_efficiency: f32,          // 20% weight
    pub inventory_efficiency: f32,      // 10% weight
}

pub fn calculate(metrics: &AgentMetrics) -> f32 {
    let waste_score = calculate_waste_score(metrics);
    let production_score = calculate_production_efficiency(metrics);
    let power_score = calculate_power_efficiency(metrics);
    let inventory_score = calculate_inventory_efficiency(metrics);

    // Weighted average
    waste_score * 0.30 +
    production_score * 0.40 +
    power_score * 0.20 +
    inventory_score * 0.10
}

fn calculate_waste_score(metrics: &AgentMetrics) -> f32 {
    if metrics.buildings_placed == 0 {
        return 100.0;
    }

    let waste_ratio = metrics.buildings_deconstructed as f32 / metrics.buildings_placed as f32;
    ((1.0 - waste_ratio) * 100.0).clamp(0.0, 100.0)
}

fn calculate_production_efficiency(metrics: &AgentMetrics) -> f32 {
    // Calculate value-weighted production efficiency
    // For now, simplified: just check if production is happening
    if metrics.production_rates.is_empty() {
        return 50.0; // Neutral score if no production data
    }

    // Average efficiency across all production lines
    let avg_efficiency = metrics.production_rates.values()
        .map(|&rate| if rate > 0.0 { 100.0 } else { 0.0 })
        .sum::<f32>() / metrics.production_rates.len() as f32;

    avg_efficiency.clamp(0.0, 100.0)
}

fn calculate_power_efficiency(metrics: &AgentMetrics) -> f32 {
    if metrics.power_production == 0.0 {
        return 50.0; // No power yet, neutral score
    }

    let utilization = metrics.power_consumption / metrics.power_production;

    // Ideal utilization: 0.7-0.9
    let efficiency = if utilization < 0.7 {
        // Over-built power (wasteful)
        utilization / 0.7
    } else if utilization > 0.95 {
        // Under-built power (brownout risk)
        (1.0 - utilization) * 20.0
    } else {
        // Good range
        1.0
    };

    (efficiency * 100.0).clamp(0.0, 100.0)
}

fn calculate_inventory_efficiency(metrics: &AgentMetrics) -> f32 {
    // Check if inventory is reasonable (not hoarding)
    let total_inventory: u64 = metrics.inventory.values().sum();

    // If very low inventory, that's good (not over-producing)
    if total_inventory < 1000 {
        return 100.0;
    }

    // Penalize large inventories (sign of overproduction)
    let penalty = (total_inventory as f32 / 10000.0).min(1.0);
    ((1.0 - penalty) * 100.0).clamp(0.0, 100.0)
}
```

### Speed Score

`agent_server/src/scoring/speed.rs`:

```rust
use super::metrics::AgentMetrics;
use super::baseline::Baseline;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SpeedBreakdown {
    pub goal_time_score: f32,       // 40% weight
    pub research_time_score: f32,   // 30% weight
    pub milestone_time_score: f32,  // 20% weight
    pub decision_latency_score: f32, // 10% weight
}

pub fn calculate(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    let goal_score = calculate_goal_time_score(metrics, baseline);
    let research_score = calculate_research_time_score(metrics, baseline);
    let milestone_score = calculate_milestone_time_score(metrics, baseline);
    let latency_score = calculate_decision_latency_score(metrics);

    // Weighted average
    goal_score * 0.40 +
    research_score * 0.30 +
    milestone_score * 0.20 +
    latency_score * 0.10
}

fn calculate_goal_time_score(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    if metrics.goal_completion_times.is_empty() {
        return 50.0; // No goals completed yet
    }

    let avg_time = metrics.goal_completion_times.iter().sum::<f32>()
        / metrics.goal_completion_times.len() as f32;

    if baseline.goal_completion_time == 0.0 {
        return 50.0; // No baseline yet
    }

    let ratio = avg_time / baseline.goal_completion_time;

    // Score based on improvement
    let score = if ratio <= 1.0 {
        // Faster than baseline (bonus!)
        100.0 + (1.0 - ratio) * 100.0
    } else {
        // Slower than baseline
        100.0 / ratio
    };

    score.clamp(0.0, 150.0)
}

fn calculate_research_time_score(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    if metrics.research_times.is_empty() {
        return 50.0;
    }

    // Calculate average score across all researches
    let scores: Vec<f32> = metrics.research_times.iter()
        .filter_map(|(tech, &time)| {
            baseline.research_times.get(tech).map(|&baseline_time| {
                if baseline_time == 0.0 {
                    return 50.0;
                }

                let ratio = time / baseline_time;
                if ratio <= 1.0 {
                    100.0 + (1.0 - ratio) * 100.0
                } else {
                    100.0 / ratio
                }
            })
        })
        .collect();

    if scores.is_empty() {
        return 50.0;
    }

    let avg = scores.iter().sum::<f32>() / scores.len() as f32;
    avg.clamp(0.0, 150.0)
}

fn calculate_milestone_time_score(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    // Similar to research time score but for production milestones
    if metrics.milestone_times.is_empty() {
        return 50.0;
    }

    // For now, simplified scoring
    50.0  // TODO: Implement milestone time comparison
}

fn calculate_decision_latency_score(metrics: &AgentMetrics) -> f32 {
    if metrics.avg_decision_latency == 0.0 {
        return 100.0;
    }

    // Ideal latency: 1-3 seconds
    let latency_ratio = if metrics.avg_decision_latency < 1.0 {
        metrics.avg_decision_latency / 1.0  // Too fast
    } else if metrics.avg_decision_latency > 5.0 {
        5.0 / metrics.avg_decision_latency  // Too slow
    } else {
        1.0  // Good
    };

    (latency_ratio * 100.0).clamp(0.0, 100.0)
}
```

### Reliability Score

`agent_server/src/scoring/reliability.rs`:

```rust
use super::metrics::AgentMetrics;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ReliabilityBreakdown {
    pub action_success_score: f32,   // 50% weight
    pub error_recovery_score: f32,   // 30% weight
    pub stuck_score: f32,            // 20% weight
}

pub fn calculate(metrics: &AgentMetrics) -> f32 {
    let success_score = calculate_action_success_score(metrics);
    let recovery_score = calculate_error_recovery_score(metrics);
    let stuck_score = calculate_stuck_score(metrics);

    // Weighted average
    success_score * 0.50 +
    recovery_score * 0.30 +
    stuck_score * 0.20
}

fn calculate_action_success_score(metrics: &AgentMetrics) -> f32 {
    if metrics.tool_calls_total == 0 {
        return 100.0; // No actions yet
    }

    let success_rate = metrics.tool_calls_successful as f32 / metrics.tool_calls_total as f32;
    (success_rate * 100.0).clamp(0.0, 100.0)
}

fn calculate_error_recovery_score(metrics: &AgentMetrics) -> f32 {
    if metrics.error_recovery_times.is_empty() {
        return 100.0; // No errors, perfect!
    }

    let avg_recovery = metrics.error_recovery_times.iter().sum::<f32>()
        / metrics.error_recovery_times.len() as f32;

    // Ideal: < 10 seconds, Acceptable: < 30 seconds
    let score = if avg_recovery < 10.0 {
        100.0
    } else if avg_recovery < 30.0 {
        100.0 - (avg_recovery - 10.0) * 3.0
    } else {
        40.0  // Floor
    };

    score.clamp(0.0, 100.0)
}

fn calculate_stuck_score(metrics: &AgentMetrics) -> f32 {
    if metrics.run_duration_seconds == 0.0 {
        return 100.0;
    }

    let total_stuck_time: f32 = metrics.stuck_periods.iter()
        .map(|(start, end)| end - start)
        .sum();

    let stuck_ratio = total_stuck_time / metrics.run_duration_seconds;
    ((1.0 - stuck_ratio) * 100.0).clamp(0.0, 100.0)
}
```

### Cost Score

`agent_server/src/scoring/cost.rs`:

```rust
use super::metrics::AgentMetrics;
use super::baseline::Baseline;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CostBreakdown {
    pub cost_per_goal: f32,          // 40% weight
    pub token_efficiency: f32,       // 30% weight
    pub context_utilization: f32,    // 20% weight
    pub cost_effectiveness: f32,     // 10% weight
}

pub fn calculate(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    let cost_per_goal = calculate_cost_per_goal_score(metrics, baseline);
    let token_efficiency = calculate_token_efficiency_score(metrics, baseline);
    let context = calculate_context_utilization_score(metrics);
    let effectiveness = calculate_cost_effectiveness_score(metrics, baseline);

    // Weighted average
    cost_per_goal * 0.40 +
    token_efficiency * 0.30 +
    context * 0.20 +
    effectiveness * 0.10
}

fn calculate_cost_per_goal_score(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    if metrics.goals_completed == 0 {
        return 50.0;
    }

    let cost_per_goal = metrics.total_cost_usd / metrics.goals_completed as f32;

    if baseline.cost_per_goal == 0.0 {
        return 50.0;
    }

    let ratio = cost_per_goal / baseline.cost_per_goal;

    let score = if ratio <= 1.0 {
        100.0 + (1.0 - ratio) * 100.0  // Cheaper is better
    } else {
        100.0 / ratio
    };

    score.clamp(0.0, 150.0)
}

fn calculate_token_efficiency_score(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    if metrics.decisions_made == 0 {
        return 50.0;
    }

    let tokens_per_decision = metrics.total_tokens as f32 / metrics.decisions_made as f32;

    if baseline.tokens_per_decision == 0.0 {
        return 50.0;
    }

    let ratio = tokens_per_decision / baseline.tokens_per_decision;

    let score = if ratio <= 1.0 {
        100.0 + (1.0 - ratio) * 100.0
    } else {
        100.0 / ratio
    };

    score.clamp(0.0, 150.0)
}

fn calculate_context_utilization_score(metrics: &AgentMetrics) -> f32 {
    if metrics.decisions_made == 0 {
        return 100.0;
    }

    // Claude Sonnet 4.5 has 200k context
    const MAX_CONTEXT: f32 = 200_000.0;
    let avg_prompt_tokens = metrics.total_tokens as f32 / metrics.decisions_made as f32 * 0.8; // Assume 80% prompt
    let utilization = avg_prompt_tokens / MAX_CONTEXT;

    // Ideal: < 50%, Acceptable: < 80%, Bad: > 80%
    let score = if utilization < 0.5 {
        100.0
    } else if utilization < 0.8 {
        100.0 - (utilization - 0.5) * 100.0
    } else {
        20.0  // Floor
    };

    score.clamp(0.0, 100.0)
}

fn calculate_cost_effectiveness_score(metrics: &AgentMetrics, baseline: &Baseline) -> f32 {
    if metrics.tool_calls_successful == 0 {
        return 50.0;
    }

    let cost_per_success = metrics.total_cost_usd / metrics.tool_calls_successful as f32;

    if baseline.cost_per_success == 0.0 {
        return 50.0;
    }

    let ratio = cost_per_success / baseline.cost_per_success;

    let score = if ratio <= 1.0 {
        100.0 + (1.0 - ratio) * 100.0
    } else {
        100.0 / ratio
    };

    score.clamp(0.0, 150.0)
}
```

### Autonomy Score

`agent_server/src/scoring/autonomy.rs`:

```rust
use super::metrics::AgentMetrics;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AutonomyBreakdown {
    pub progress_ratio: f32,         // 40% weight
    pub exploration_score: f32,      // 20% weight
    pub error_handling: f32,         // 20% weight
    pub adaptation_score: f32,       // 20% weight
}

pub fn calculate(metrics: &AgentMetrics) -> f32 {
    let progress = calculate_progress_ratio(metrics);
    let exploration = calculate_exploration_score(metrics);
    let error_handling = calculate_error_handling_score(metrics);
    let adaptation = calculate_adaptation_score(metrics);

    // Weighted average
    progress * 0.40 +
    exploration * 0.20 +
    error_handling * 0.20 +
    adaptation * 0.20
}

fn calculate_progress_ratio(metrics: &AgentMetrics) -> f32 {
    if metrics.run_duration_seconds == 0.0 {
        return 100.0;
    }

    let total_progress_time: f32 = metrics.progress_periods.iter()
        .map(|(start, end)| end - start)
        .sum();

    let ratio = total_progress_time / metrics.run_duration_seconds;
    (ratio * 100.0).clamp(0.0, 100.0)
}

fn calculate_exploration_score(metrics: &AgentMetrics) -> f32 {
    if metrics.tool_sequences.is_empty() {
        return 50.0;
    }

    // Count unique tool sequences
    let unique_sequences: std::collections::HashSet<_> = metrics.tool_sequences.iter().collect();
    let exploration_ratio = unique_sequences.len() as f32 / metrics.tool_sequences.len() as f32;

    (exploration_ratio * 100.0).clamp(0.0, 100.0)
}

fn calculate_error_handling_score(metrics: &AgentMetrics) -> f32 {
    if metrics.error_recovery_times.is_empty() {
        return 100.0; // No errors!
    }

    // Count how many errors led to successful recovery (< 30s)
    let successful_recoveries = metrics.error_recovery_times.iter()
        .filter(|&&time| time < 30.0)
        .count();

    let ratio = successful_recoveries as f32 / metrics.error_recovery_times.len() as f32;
    (ratio * 100.0).clamp(0.0, 100.0)
}

fn calculate_adaptation_score(metrics: &AgentMetrics) -> f32 {
    if metrics.run_duration_seconds == 0.0 {
        return 50.0;
    }

    // Ideal: 5-10 adaptations per hour
    let adaptations_per_hour = metrics.adaptation_events as f32 / (metrics.run_duration_seconds / 3600.0);

    let score = if adaptations_per_hour > 10.0 {
        100.0 - (adaptations_per_hour - 10.0) * 5.0  // Too reactive
    } else if adaptations_per_hour < 2.0 {
        adaptations_per_hour * 20.0  // Too rigid
    } else {
        100.0  // Good range
    };

    score.clamp(0.0, 100.0)
}
```

### Metrics Aggregator

`agent_server/src/scoring/metrics.rs`:

```rust
use tokio_postgres::Client;
use uuid::Uuid;
use std::collections::HashMap;
use std::sync::Arc;

#[derive(Debug, Clone)]
pub struct AgentMetrics {
    // Run metadata
    pub run_id: Uuid,
    pub run_duration_seconds: f32,

    // Efficiency metrics
    pub buildings_placed: usize,
    pub buildings_deconstructed: usize,
    pub production_rates: HashMap<String, f32>,
    pub power_production: f32,
    pub power_consumption: f32,
    pub inventory: HashMap<String, u64>,

    // Speed metrics
    pub goal_completion_times: Vec<f32>,
    pub research_times: HashMap<String, f32>,
    pub milestone_times: HashMap<String, f32>,
    pub avg_decision_latency: f32,

    // Reliability metrics
    pub tool_calls_total: usize,
    pub tool_calls_successful: usize,
    pub error_recovery_times: Vec<f32>,
    pub stuck_periods: Vec<(f32, f32)>,

    // Cost metrics
    pub total_cost_usd: f32,
    pub total_tokens: usize,
    pub decisions_made: usize,
    pub goals_completed: usize,

    // Autonomy metrics
    pub progress_periods: Vec<(f32, f32)>,
    pub tool_sequences: Vec<Vec<String>>,
    pub adaptation_events: usize,
}

pub async fn aggregate_metrics(
    db: &Arc<Client>,
    run_id: Uuid,
) -> Result<AgentMetrics, anyhow::Error> {
    // Query run metadata
    let run_row = db.query_one(
        "SELECT started_at, EXTRACT(EPOCH FROM (NOW() - started_at)) as duration
         FROM agent_runs WHERE run_id = $1",
        &[&run_id]
    ).await?;

    let run_duration_seconds = run_row.get::<_, f64>("duration") as f32;

    // Query LLM decisions
    let decisions = db.query(
        "SELECT success, cost_usd, total_tokens, latency_ms, tool_calls
         FROM llm_decisions WHERE run_id = $1",
        &[&run_id]
    ).await?;

    let decisions_made = decisions.len();
    let tool_calls_total = decisions.len();
    let tool_calls_successful = decisions.iter().filter(|row| row.get::<_, bool>("success")).count();
    let total_cost_usd: f32 = decisions.iter().map(|row| row.get::<_, f64>("cost_usd") as f32).sum();
    let total_tokens: usize = decisions.iter().map(|row| row.get::<_, i32>("total_tokens") as usize).sum();
    let avg_decision_latency: f32 = decisions.iter().map(|row| row.get::<_, i32>("latency_ms") as f32).sum::<f32>() / decisions.len() as f32 / 1000.0;

    // Query milestones
    let milestones = db.query(
        "SELECT milestone_type, milestone_name, duration_seconds
         FROM milestones WHERE run_id = $1",
        &[&run_id]
    ).await?;

    let mut research_times = HashMap::new();
    for row in milestones {
        let milestone_type: String = row.get("milestone_type");
        if milestone_type == "research" {
            let name: String = row.get("milestone_name");
            let duration: i32 = row.get("duration_seconds");
            research_times.insert(name, duration as f32);
        }
    }

    // Query latest factory snapshot
    let snapshot = db.query_opt(
        "SELECT building_types, production_rates, power_production_kw, power_consumption_kw, player_inventory
         FROM factory_snapshots WHERE run_id = $1 ORDER BY time DESC LIMIT 1",
        &[&run_id]
    ).await?;

    let (production_rates, power_production, power_consumption, inventory) = if let Some(row) = snapshot {
        let prod: serde_json::Value = row.get("production_rates");
        let production_rates: HashMap<String, f32> = serde_json::from_value(prod).unwrap_or_default();

        let power_prod: i32 = row.get("power_production_kw");
        let power_cons: i32 = row.get("power_consumption_kw");

        let inv: serde_json::Value = row.get("player_inventory");
        let inventory: HashMap<String, u64> = serde_json::from_value(inv).unwrap_or_default();

        (production_rates, power_prod as f32, power_cons as f32, inventory)
    } else {
        (HashMap::new(), 0.0, 0.0, HashMap::new())
    };

    Ok(AgentMetrics {
        run_id,
        run_duration_seconds,
        buildings_placed: 0,  // TODO: Track this
        buildings_deconstructed: 0,  // TODO: Track this
        production_rates,
        power_production,
        power_consumption,
        inventory,
        goal_completion_times: vec![],  // TODO: Track this
        research_times,
        milestone_times: HashMap::new(),
        avg_decision_latency,
        tool_calls_total,
        tool_calls_successful,
        error_recovery_times: vec![],  // TODO: Analyze from decisions
        stuck_periods: vec![],  // TODO: Detect from decision timeline
        total_cost_usd,
        total_tokens,
        decisions_made,
        goals_completed: 0,  // TODO: Track this
        progress_periods: vec![],  // TODO: Analyze from decisions
        tool_sequences: vec![],  // TODO: Extract from decisions
        adaptation_events: 0,  // TODO: Detect from decision patterns
    })
}
```

### Baseline Management

`agent_server/src/scoring/baseline.rs`:

```rust
use tokio_postgres::Client;
use std::collections::HashMap;
use std::sync::Arc;

#[derive(Debug, Clone)]
pub struct Baseline {
    pub goal_completion_time: f32,
    pub research_times: HashMap<String, f32>,
    pub cost_per_goal: f32,
    pub tokens_per_decision: f32,
    pub cost_per_success: f32,
}

impl Default for Baseline {
    fn default() -> Self {
        Self {
            goal_completion_time: 0.0,
            research_times: HashMap::new(),
            cost_per_goal: 0.0,
            tokens_per_decision: 0.0,
            cost_per_success: 0.0,
        }
    }
}

pub async fn compute_baseline(
    db: &Arc<Client>,
    agent_version: &str,
) -> Result<Baseline, anyhow::Error> {
    // Compute baseline from last 5 successful runs of this agent version
    let runs = db.query(
        "SELECT run_id FROM agent_runs
         WHERE agent_version = $1 AND status = 'completed'
         ORDER BY started_at DESC LIMIT 5",
        &[&agent_version]
    ).await?;

    if runs.is_empty() {
        return Ok(Baseline::default());
    }

    // Aggregate metrics across runs
    let mut total_cost: f32 = 0.0;
    let mut total_goals: usize = 0;
    let mut total_tokens: usize = 0;
    let mut total_decisions: usize = 0;

    for run in runs {
        let run_id: Uuid = run.get("run_id");

        let metrics_row = db.query_one(
            "SELECT
                 COALESCE(SUM(cost_usd), 0) as total_cost,
                 COALESCE(SUM(total_tokens), 0) as total_tokens,
                 COUNT(*) as decisions
             FROM llm_decisions WHERE run_id = $1",
            &[&run_id]
        ).await?;

        total_cost += metrics_row.get::<_, f64>("total_cost") as f32;
        total_tokens += metrics_row.get::<_, i64>("total_tokens") as usize;
        total_decisions += metrics_row.get::<_, i64>("decisions") as usize;
        total_goals += 1;  // TODO: Get actual goal count
    }

    let baseline = Baseline {
        goal_completion_time: 600.0,  // Default 10 minutes
        research_times: HashMap::new(),  // TODO: Compute from milestones
        cost_per_goal: if total_goals > 0 { total_cost / total_goals as f32 } else { 0.0 },
        tokens_per_decision: if total_decisions > 0 { total_tokens as f32 / total_decisions as f32 } else { 0.0 },
        cost_per_success: if total_decisions > 0 { total_cost / total_decisions as f32 } else { 0.0 },
    };

    Ok(baseline)
}
```

### Score Computation Task

`agent_server/src/scoring/task.rs`:

```rust
use super::*;
use tokio_postgres::Client;
use uuid::Uuid;
use std::sync::Arc;
use tokio::time::{interval, Duration};
use tracing::{error, info};

pub async fn start_score_computation_task(
    db: Arc<Client>,
    run_id: Uuid,
    agent_version: String,
) {
    let mut ticker = interval(Duration::from_secs(300)); // Every 5 minutes

    info!("Score computation task started");

    loop {
        ticker.tick().await;

        // Compute scores
        match compute_and_store_scores(&db, run_id, &agent_version).await {
            Ok(scores) => {
                info!(
                    overall = scores.overall_score,
                    efficiency = scores.efficiency_score,
                    speed = scores.speed_score,
                    reliability = scores.reliability_score,
                    cost = scores.cost_score,
                    autonomy = scores.autonomy_score,
                    "Scores computed"
                );
            }
            Err(e) => {
                error!("Failed to compute scores: {}", e);
            }
        }
    }
}

async fn compute_and_store_scores(
    db: &Arc<Client>,
    run_id: Uuid,
    agent_version: &str,
) -> Result<AgentQualityScore, anyhow::Error> {
    // Aggregate metrics
    let metrics = metrics::aggregate_metrics(db, run_id).await?;

    // Compute baseline
    let baseline = baseline::compute_baseline(db, agent_version).await?;

    // Calculate scores
    let scores = AgentQualityScore::calculate(&metrics, &baseline);

    // Store in database
    db.execute(
        "UPDATE agent_runs SET
            efficiency_score = $2,
            speed_score = $3,
            reliability_score = $4,
            cost_score = $5,
            autonomy_score = $6,
            overall_score = $7
         WHERE run_id = $1",
        &[
            &run_id,
            &scores.efficiency_score,
            &scores.speed_score,
            &scores.reliability_score,
            &scores.cost_score,
            &scores.autonomy_score,
            &scores.overall_score,
        ],
    )
    .await?;

    Ok(scores)
}
```

---

## Testing

### Unit Tests

`agent_server/tests/test_scoring.rs`:

```rust
use scoring::*;

#[test]
fn test_efficiency_score_calculation() {
    let metrics = AgentMetrics {
        buildings_placed: 100,
        buildings_deconstructed: 5,
        production_rates: [("iron-plate".to_string(), 10.0)].iter().cloned().collect(),
        power_production: 100.0,
        power_consumption: 80.0,
        inventory: [("iron-plate".to_string(), 500)].iter().cloned().collect(),
        ..Default::default()
    };

    let score = efficiency::calculate(&metrics);
    assert!(score >= 0.0 && score <= 100.0);
    assert!(score > 80.0, "Expected high efficiency score");
}

#[test]
fn test_speed_score_with_baseline() {
    let metrics = AgentMetrics {
        goal_completion_times: vec![540.0, 600.0, 570.0],  // Average 570s
        research_times: [("automation".to_string(), 150.0)].iter().cloned().collect(),
        avg_decision_latency: 2.5,
        ..Default::default()
    };

    let baseline = Baseline {
        goal_completion_time: 600.0,  // Baseline is slower
        research_times: [("automation".to_string(), 180.0)].iter().cloned().collect(),
        ..Default::default()
    };

    let score = speed::calculate(&metrics, &baseline);
    assert!(score >= 0.0 && score <= 150.0);
    assert!(score > 100.0, "Expected bonus for being faster than baseline");
}

#[test]
fn test_reliability_score() {
    let metrics = AgentMetrics {
        tool_calls_total: 1000,
        tool_calls_successful: 950,
        error_recovery_times: vec![5.0, 8.0, 12.0],
        stuck_periods: vec![(100.0, 110.0)],  // 10s stuck
        run_duration_seconds: 3600.0,  // 1 hour run
        ..Default::default()
    };

    let score = reliability::calculate(&metrics);
    assert!(score >= 0.0 && score <= 100.0);
    assert!(score > 90.0, "Expected high reliability score");
}

#[test]
fn test_cost_score() {
    let metrics = AgentMetrics {
        total_cost_usd: 1.50,
        total_tokens: 100_000,
        decisions_made: 50,
        goals_completed: 3,
        tool_calls_successful: 45,
        ..Default::default()
    };

    let baseline = Baseline {
        cost_per_goal: 0.60,  // More expensive baseline
        tokens_per_decision: 2500.0,  // More tokens baseline
        cost_per_success: 0.04,
        ..Default::default()
    };

    let score = cost::calculate(&metrics, &baseline);
    assert!(score >= 0.0 && score <= 150.0);
}

#[test]
fn test_autonomy_score() {
    let metrics = AgentMetrics {
        run_duration_seconds: 3600.0,
        progress_periods: vec![(0.0, 3400.0)],  // 3400s of progress
        tool_sequences: vec![
            vec!["place".to_string(), "scan".to_string()],
            vec!["place".to_string(), "move".to_string()],
            vec!["scan".to_string(), "place".to_string()],
        ],
        error_recovery_times: vec![8.0, 12.0],
        adaptation_events: 7,
        ..Default::default()
    };

    let score = autonomy::calculate(&metrics);
    assert!(score >= 0.0 && score <= 100.0);
    assert!(score > 85.0, "Expected high autonomy score");
}

#[test]
fn test_composite_score() {
    let metrics = AgentMetrics {
        // Set up complete metrics
        tool_calls_total: 100,
        tool_calls_successful: 95,
        run_duration_seconds: 600.0,
        ..Default::default()
    };

    let baseline = Baseline::default();
    let scores = AgentQualityScore::calculate(&metrics, &baseline);

    assert!(scores.overall_score >= 0.0 && scores.overall_score <= 110.0);
    assert_eq!(
        scores.overall_score,
        scores.efficiency_score * 0.25 +
        scores.speed_score * 0.20 +
        scores.reliability_score * 0.30 +
        scores.cost_score * 0.15 +
        scores.autonomy_score * 0.10
    );
}
```

---

## Definition of Done

- [ ] All 5 dimension calculators implemented
- [ ] Composite score calculation working
- [ ] Metrics aggregation from database
- [ ] Baseline computation from historical runs
- [ ] Score computation task running every 5 minutes
- [ ] Scores stored in agent_runs table
- [ ] All unit tests pass
- [ ] Integration test with full pipeline
- [ ] Documentation complete
- [ ] Handles edge cases gracefully

---

## References

- [docs/evaluation/SCORING_ALGORITHM.md](../docs/evaluation/SCORING_ALGORITHM.md)
- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md#multi-dimensional-scoring)
