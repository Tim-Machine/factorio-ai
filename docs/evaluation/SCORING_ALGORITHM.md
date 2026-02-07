# Multi-Dimensional Scoring Algorithm

## Overview

This document details the 5-dimensional scoring algorithm for evaluating agent quality.

---

## Table of Contents

1. [Scoring Philosophy](#scoring-philosophy)
2. [Five Core Dimensions](#five-core-dimensions)
3. [Dimension 1: Efficiency Score](#dimension-1-efficiency-score)
4. [Dimension 2: Speed Score](#dimension-2-speed-score)
5. [Dimension 3: Reliability Score](#dimension-3-reliability-score)
6. [Dimension 4: Cost Score](#dimension-4-cost-score)
7. [Dimension 5: Autonomy Score](#dimension-5-autonomy-score)
8. [Composite Score](#composite-score)
9. [Implementation](#implementation)
10. [Visualization](#visualization)

---

## Scoring Philosophy

### Core Principles

1. **Multi-Dimensional**: Single metrics can't capture agent quality. We need multiple perspectives.

2. **Self-Comparative**: Compare agent against its past self, not external benchmarks.
   - **Why?** Factorio is too open-ended for absolute benchmarks
   - **How?** Track improvement: "Is V2 better than V1?"

3. **Normalized (0-100)**: All scores on 0-100 scale for consistency
   - 0 = Worst observed
   - 100 = Best observed
   - 50 = Average

4. **Weighted Composite**: Overall score is weighted average
   - Different dimensions have different importance
   - Reliability > Efficiency > Speed > Cost > Autonomy

5. **Context-Aware**: Some metrics matter more in different game phases
   - Early game: Autonomy matters most
   - Late game: Efficiency matters most

---

## Five Core Dimensions

| Dimension | Weight | Focus | Key Question |
|-----------|--------|-------|--------------|
| **Efficiency** | 25% | Resource usage | "Does the agent waste resources?" |
| **Speed** | 20% | Goal completion | "How fast does the agent work?" |
| **Reliability** | 30% | Success rate | "Does the agent work consistently?" |
| **Cost** | 15% | LLM API costs | "Is the agent economical to run?" |
| **Autonomy** | 10% | Self-sufficiency | "Can the agent handle problems independently?" |

**Total**: 100%

---

## Dimension 1: Efficiency Score

### What It Measures

- **Resource waste**: Buildings placed then deconstructed
- **Production ratios**: Input vs output efficiency
- **Power efficiency**: Production vs consumption
- **Inventory management**: Avoid overproduction

### Components

#### 1.1 Waste Ratio (30%)

**Definition**: Percentage of buildings that were placed but then deconstructed (wasted effort)

**Formula**:
```rust
waste_ratio = buildings_deconstructed / buildings_placed

waste_score = (1.0 - waste_ratio) * 100.0

// Clamp to [0, 100]
waste_score = waste_score.clamp(0.0, 100.0)
```

**Example**:
- Placed 100 buildings, deconstructed 5 → waste_ratio = 0.05 → waste_score = 95
- Placed 100 buildings, deconstructed 20 → waste_ratio = 0.20 → waste_score = 80

#### 1.2 Production Efficiency (40%)

**Definition**: Ratio of output value vs input value consumed

**Formula**:
```rust
// For a production chain (e.g., iron ore → iron plate)
input_value = sum(input_items * item_value)
output_value = sum(output_items * item_value)

production_efficiency = output_value / input_value

// Normalize to 0-100 (ideal ratio is 1.0)
production_efficiency_score = (production_efficiency * 100.0).min(100.0)
```

**Item Values** (relative):
```rust
const ITEM_VALUES: &[(&str, f32)] = &[
    ("iron-ore", 1.0),
    ("iron-plate", 2.0),  // Requires smelting
    ("iron-gear-wheel", 4.0),  // Requires crafting
    ("automation-science-pack", 10.0),  // Complex recipe
];
```

#### 1.3 Power Efficiency (20%)

**Definition**: How well is power used?

**Formula**:
```rust
// Power satisfaction (0.0 = brownout, 1.0 = fully powered)
power_satisfaction = min(power_production / power_consumption, 1.0)

// Penalize over-building power (waste) and under-building (brownouts)
power_utilization = power_consumption / power_production  // 0.0 to 1.0+

// Ideal is 0.7-0.9 utilization (some headroom, not wasteful)
power_efficiency = if power_utilization < 0.7 {
    // Over-built power (wasteful)
    power_utilization / 0.7
} else if power_utilization > 0.95 {
    // Under-built power (brownout risk)
    (1.0 - power_utilization) * 20.0  // Steep penalty
} else {
    // Good range
    1.0
};

power_efficiency_score = (power_efficiency * 100.0).clamp(0.0, 100.0)
```

#### 1.4 Inventory Efficiency (10%)

**Definition**: Avoid massive overproduction and inventory bloat

**Formula**:
```rust
// Total inventory value
inventory_value = sum(inventory_items * item_value)

// Production rate value (items per second)
production_rate_value = sum(production_rates * item_value)

// Ideal: inventory covers ~60 seconds of production
ideal_inventory_seconds = 60.0
actual_inventory_seconds = inventory_value / production_rate_value

// Score based on how close to ideal
inventory_efficiency = if actual_inventory_seconds < ideal_inventory_seconds {
    // Under-stocked (good, agent isn't over-producing)
    1.0
} else {
    // Over-stocked (agent is hoarding)
    ideal_inventory_seconds / actual_inventory_seconds
};

inventory_efficiency_score = (inventory_efficiency * 100.0).clamp(0.0, 100.0)
```

### Final Efficiency Score

```rust
efficiency_score =
    waste_score * 0.30 +
    production_efficiency_score * 0.40 +
    power_efficiency_score * 0.20 +
    inventory_efficiency_score * 0.10
```

**Range**: 0-100

---

## Dimension 2: Speed Score

### What It Measures

- **Goal completion time**: How fast agent achieves objectives
- **Research duration**: Time to research technologies
- **Milestone timing**: Time to reach production milestones
- **Decision latency**: How quickly agent makes decisions

### Components

#### 2.1 Goal Time Score (40%)

**Definition**: Goal completion time vs baseline

**Formula**:
```rust
// Baseline time from previous runs (moving average)
baseline_time = avg(previous_goal_times)

// Current run time
actual_time = goal_completion_seconds

// Score based on percentage improvement/regression
time_ratio = actual_time / baseline_time

goal_time_score = if time_ratio <= 1.0 {
    // Faster than baseline (good!)
    100.0 + (1.0 - time_ratio) * 100.0  // Bonus for speed
} else {
    // Slower than baseline (bad)
    100.0 / time_ratio
};

goal_time_score = goal_time_score.clamp(0.0, 150.0)  // Cap at 150 (50% faster)
```

**Example**:
- Baseline: 600s, Actual: 540s → ratio = 0.9 → score = 110 (10% faster)
- Baseline: 600s, Actual: 720s → ratio = 1.2 → score = 83 (20% slower)

#### 2.2 Research Time Score (30%)

**Definition**: Research completion vs baseline

**Formula**:
```rust
// For each key research
research_time_score = avg([
    score_for_research("automation"),
    score_for_research("oil-processing"),
    score_for_research("production-science-pack"),
])

fn score_for_research(tech: &str) -> f32 {
    let baseline = get_baseline_research_time(tech);
    let actual = get_actual_research_time(tech);

    if actual == 0 { return 50.0; }  // Not yet researched

    let ratio = actual / baseline;
    if ratio <= 1.0 {
        100.0 + (1.0 - ratio) * 100.0
    } else {
        100.0 / ratio
    }.clamp(0.0, 150.0)
}
```

#### 2.3 Milestone Time Score (20%)

**Definition**: Time to reach production milestones

**Formula**:
```rust
// Time to first 1k iron plates, 1k copper plates, etc.
milestone_times = [
    score_for_milestone("iron-plate-1k"),
    score_for_milestone("copper-plate-1k"),
    score_for_milestone("automation-science-pack-1k"),
]

milestone_time_score = avg(milestone_times)
```

#### 2.4 Decision Latency Score (10%)

**Definition**: How quickly agent makes decisions (LLM latency + thinking time)

**Formula**:
```rust
avg_decision_latency = avg(decision_latencies)

// Ideal latency: 1-3 seconds
// Penalize very fast (not thinking enough) and very slow (stuck)
decision_latency_ratio = if avg_decision_latency < 1.0 {
    avg_decision_latency / 1.0  // Too fast
} else if avg_decision_latency > 5.0 {
    5.0 / avg_decision_latency  // Too slow
} else {
    1.0  // Good
};

decision_latency_score = decision_latency_ratio * 100.0
```

### Final Speed Score

```rust
speed_score =
    goal_time_score * 0.40 +
    research_time_score * 0.30 +
    milestone_time_score * 0.20 +
    decision_latency_score * 0.10
```

**Range**: 0-150 (bonus points for exceptional speed)

---

## Dimension 3: Reliability Score

### What It Measures

- **Tool call success rate**: Percentage of successful tool calls
- **Error recovery time**: How quickly agent recovers from errors
- **Stuck detection**: Time spent stuck (no progress)
- **Action retry count**: How many retries needed

### Components

#### 3.1 Action Success Rate (50%)

**Definition**: Percentage of tool calls that succeed

**Formula**:
```rust
success_count = count(tool_calls where success = true)
failure_count = count(tool_calls where success = false)
total_count = success_count + failure_count

action_success_rate = success_count / total_count

action_success_score = action_success_rate * 100.0
```

**Example**:
- 1000 tool calls, 950 succeed → 95% → score = 95

#### 3.2 Error Recovery Score (30%)

**Definition**: How quickly agent recovers after failures

**Formula**:
```rust
// For each error, measure time to next successful action
error_recovery_times = [time_to_next_success for each error]

avg_recovery_time = avg(error_recovery_times)

// Ideal recovery: < 10 seconds
// Acceptable recovery: < 30 seconds
// Poor recovery: > 30 seconds
error_recovery_score = if avg_recovery_time < 10.0 {
    100.0
} else if avg_recovery_time < 30.0 {
    100.0 - (avg_recovery_time - 10.0) * 3.0  // Linear decay
} else {
    40.0  // Floor at 40 for very slow recovery
};
```

#### 3.3 Stuck Time Ratio (20%)

**Definition**: Percentage of time agent is stuck (no progress)

**Formula**:
```rust
// "Stuck" = no successful action for > 60 seconds
stuck_periods = identify_stuck_periods(decisions)

total_stuck_time = sum(stuck_periods.durations)
total_run_time = run_duration_seconds

stuck_time_ratio = total_stuck_time / total_run_time

stuck_score = (1.0 - stuck_time_ratio) * 100.0
```

**Example**:
- 3600s run, 180s stuck → stuck_ratio = 0.05 → score = 95

### Final Reliability Score

```rust
reliability_score =
    action_success_score * 0.50 +
    error_recovery_score * 0.30 +
    stuck_score * 0.20
```

**Range**: 0-100

---

## Dimension 4: Cost Score

### What It Measures

- **LLM API costs**: Total $ spent on Claude API
- **Token efficiency**: Tokens used per decision
- **Cost per goal**: $ per completed goal
- **Context utilization**: How much of context window used

### Components

#### 4.1 Cost Per Goal (40%)

**Definition**: LLM API cost to complete a goal vs baseline

**Formula**:
```rust
baseline_cost_per_goal = avg(previous_costs_per_goal)
actual_cost_per_goal = total_cost / goals_completed

cost_ratio = actual_cost_per_goal / baseline_cost_per_goal

cost_per_goal_score = if cost_ratio <= 1.0 {
    // Cheaper than baseline (good!)
    100.0 + (1.0 - cost_ratio) * 100.0
} else {
    // More expensive than baseline (bad)
    100.0 / cost_ratio
}.clamp(0.0, 150.0)
```

#### 4.2 Token Efficiency (30%)

**Definition**: Average tokens per decision vs baseline

**Formula**:
```rust
avg_tokens_per_decision = total_tokens / decision_count
baseline_tokens = get_baseline_tokens_per_decision()

token_ratio = avg_tokens_per_decision / baseline_tokens

token_efficiency_score = if token_ratio <= 1.0 {
    100.0 + (1.0 - token_ratio) * 100.0
} else {
    100.0 / token_ratio
}.clamp(0.0, 150.0)
```

#### 4.3 Context Utilization (20%)

**Definition**: How much of context window is used (lower is better)

**Formula**:
```rust
// Claude Sonnet 4.5 has 200k context window
max_context = 200_000
avg_context_used = avg(prompt_tokens)

context_utilization = avg_context_used / max_context

// Ideal: < 50% utilization (room to grow)
// Acceptable: < 80%
// Bad: > 80% (risk of truncation)
context_score = if context_utilization < 0.5 {
    100.0
} else if context_utilization < 0.8 {
    100.0 - (context_utilization - 0.5) * 100.0
} else {
    20.0  // Floor for very high utilization
};
```

#### 4.4 Cost Effectiveness (10%)

**Definition**: Cost per successful action

**Formula**:
```rust
cost_per_success = total_cost / successful_actions

baseline_cost_per_success = get_baseline()

effectiveness_ratio = cost_per_success / baseline_cost_per_success

cost_effectiveness_score = (1.0 / effectiveness_ratio * 100.0).clamp(0.0, 150.0)
```

### Final Cost Score

```rust
cost_score =
    cost_per_goal_score * 0.40 +
    token_efficiency_score * 0.30 +
    context_score * 0.20 +
    cost_effectiveness_score * 0.10
```

**Range**: 0-150 (bonus for exceptional efficiency)

---

## Dimension 5: Autonomy Score

### What It Measures

- **Progress ratio**: Time making progress vs total time
- **Exploration**: Trying different approaches
- **Error handling**: Graceful failure recovery
- **Goal adaptation**: Adjusting to constraints

### Components

#### 5.1 Progress Ratio (40%)

**Definition**: Percentage of time agent is making forward progress

**Formula**:
```rust
// Progress = any successful action that advances goal
progress_periods = identify_progress_periods(decisions)

total_progress_time = sum(progress_periods.durations)
total_run_time = run_duration_seconds

progress_ratio = total_progress_time / total_run_time

progress_score = progress_ratio * 100.0
```

#### 5.2 Exploration Score (20%)

**Definition**: Diversity of approaches tried

**Formula**:
```rust
// Unique tool sequences used
tool_sequences = extract_tool_sequences(decisions, window=3)
unique_sequences = count_unique(tool_sequences)
total_sequences = tool_sequences.len()

exploration_ratio = unique_sequences / total_sequences

exploration_score = exploration_ratio * 100.0
```

**Example**:
- Always uses same sequence → low exploration → low score
- Tries different approaches → high exploration → high score

#### 5.3 Error Handling Score (20%)

**Definition**: How gracefully agent handles failures

**Formula**:
```rust
// Count errors that led to recovery vs errors that led to stuck
errors_with_recovery = count(errors where next_action_succeeded)
errors_with_stuck = count(errors where stuck_after)

total_errors = errors_with_recovery + errors_with_stuck

if total_errors == 0 {
    error_handling_score = 100.0  // No errors!
} else {
    error_handling_score = (errors_with_recovery / total_errors) * 100.0
}
```

#### 5.4 Adaptation Score (20%)

**Definition**: Adjusting behavior when constraints change

**Formula**:
```rust
// Examples of adaptation:
// - Resource patch depletes → finds new patch
// - Power brownout → builds more generators
// - Bottleneck detected → expands capacity

adaptation_events = count_adaptation_events(decisions)

// Ideal: 5-10 adaptations per hour
adaptations_per_hour = adaptation_events / (run_time / 3600.0)

adaptation_score = if adaptations_per_hour > 10.0 {
    100.0 - (adaptations_per_hour - 10.0) * 5.0  // Too reactive
} else if adaptations_per_hour < 2.0 {
    adaptations_per_hour * 20.0  // Too rigid
} else {
    100.0  // Good range
}.clamp(0.0, 100.0)
```

### Final Autonomy Score

```rust
autonomy_score =
    progress_score * 0.40 +
    exploration_score * 0.20 +
    error_handling_score * 0.20 +
    adaptation_score * 0.20
```

**Range**: 0-100

---

## Composite Score

### Weighted Average

```rust
pub struct AgentQualityScore {
    pub efficiency_score: f32,      // 0-100
    pub speed_score: f32,           // 0-150 (bonus possible)
    pub reliability_score: f32,     // 0-100
    pub cost_score: f32,            // 0-150 (bonus possible)
    pub autonomy_score: f32,        // 0-100
    pub overall_score: f32,         // 0-110 (weighted composite)
}

impl AgentQualityScore {
    pub fn calculate(metrics: &AgentMetrics) -> Self {
        let efficiency_score = calculate_efficiency_score(metrics);
        let speed_score = calculate_speed_score(metrics);
        let reliability_score = calculate_reliability_score(metrics);
        let cost_score = calculate_cost_score(metrics);
        let autonomy_score = calculate_autonomy_score(metrics);

        // Weighted composite (normalized to 0-110 range due to bonus points)
        let overall_score =
            efficiency_score * 0.25 +       // 25% weight (0-25 points)
            speed_score * 0.20 +            // 20% weight (0-30 points, bonus possible)
            reliability_score * 0.30 +      // 30% weight (0-30 points)
            cost_score * 0.15 +             // 15% weight (0-22.5 points, bonus possible)
            autonomy_score * 0.10;          // 10% weight (0-10 points)

        Self {
            efficiency_score,
            speed_score,
            reliability_score,
            cost_score,
            autonomy_score,
            overall_score,
        }
    }
}
```

### Weights Rationale

| Dimension | Weight | Reasoning |
|-----------|--------|-----------|
| **Reliability** | 30% | Most critical — agent must work consistently |
| **Efficiency** | 25% | Important for long-term scalability |
| **Speed** | 20% | Nice-to-have but not primary goal |
| **Cost** | 15% | Relevant but less critical than functionality |
| **Autonomy** | 10% | Indicator of maturity, but other dimensions more important |

---

## Implementation

### Core Structure

```rust
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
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
    pub stuck_periods: Vec<(f32, f32)>,  // (start, end) in seconds

    // Cost metrics
    pub total_cost_usd: f32,
    pub total_tokens: usize,
    pub decisions_made: usize,
    pub goals_completed: usize,

    // Autonomy metrics
    pub progress_periods: Vec<(f32, f32)>,
    pub tool_sequences: Vec<Vec<String>>,
    pub adaptation_events: usize,

    // Baselines (from previous runs)
    pub baselines: Baselines,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Baselines {
    pub goal_completion_time: f32,
    pub research_times: HashMap<String, f32>,
    pub cost_per_goal: f32,
    pub tokens_per_decision: f32,
    pub cost_per_success: f32,
}

// Calculate all scores
pub fn calculate_scores(metrics: &AgentMetrics) -> AgentQualityScore {
    AgentQualityScore::calculate(metrics)
}
```

### Periodic Computation

```rust
// Compute scores every 5 minutes
pub async fn score_computation_loop(
    db: Database,
    run_id: Uuid,
) {
    let mut interval = tokio::time::interval(Duration::from_secs(300));

    loop {
        interval.tick().await;

        // Fetch metrics from database
        let metrics = fetch_metrics(&db, run_id).await.unwrap();

        // Calculate scores
        let scores = calculate_scores(&metrics);

        // Store scores
        store_scores(&db, run_id, &scores).await.unwrap();

        info!("Scores computed: overall={:.1}", scores.overall_score);
    }
}
```

---

## Visualization

### TensorBoard Scalars

```rust
// Log to TensorBoard
tensorboard.add_scalar("score/efficiency", scores.efficiency_score, step);
tensorboard.add_scalar("score/speed", scores.speed_score, step);
tensorboard.add_scalar("score/reliability", scores.reliability_score, step);
tensorboard.add_scalar("score/cost", scores.cost_score, step);
tensorboard.add_scalar("score/autonomy", scores.autonomy_score, step);
tensorboard.add_scalar("score/overall", scores.overall_score, step);
```

### Comparison Chart

```
Agent V1 vs V2 Comparison:

Efficiency:    ████████████████░░░░ 82  →  ██████████████████░░ 90  (+8)
Speed:         ████████████░░░░░░░░ 65  →  ███████████████░░░░░ 75  (+10)
Reliability:   ██████████████████░░ 91  →  ███████████████████░ 93  (+2)
Cost:          ████████████████░░░░ 78  →  ███████████████████░ 95  (+17)
Autonomy:      █████████████░░░░░░░ 68  →  ███████████████░░░░░ 72  (+4)

Overall:       ████████████████░░░░ 78.6 →  ██████████████████░░ 87.2 (+8.6)
```

---

## Next Steps

- See [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md) for visualizing scores
- See [DATA_COLLECTION.md](./DATA_COLLECTION.md) for gathering raw metrics
