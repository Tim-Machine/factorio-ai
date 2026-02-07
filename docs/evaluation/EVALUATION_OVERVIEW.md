# Factorio AI - Evaluation & Observation System

## Overview

This document outlines the comprehensive evaluation and observation system for measuring, analyzing, and improving the Factorio AI agent's performance over time.

## Table of Contents

1. [System Architecture](#system-architecture)
2. [Core Principles](#core-principles)
3. [Data Collection Strategy](#data-collection-strategy)
4. [Milestone Tracking](#milestone-tracking)
5. [Multi-Dimensional Scoring](#multi-dimensional-scoring)
6. [Visualization & Analysis](#visualization--analysis)
7. [Implementation Roadmap](#implementation-roadmap)

---

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Factorio AI Agent                        │
│                                                             │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐ │
│  │  LLM Engine  │───▶│  Tool Layer  │───▶│ ModClient    │ │
│  │  (Claude)    │    │              │    │  (Factorio)  │ │
│  └──────┬───────┘    └──────┬───────┘    └──────────────┘ │
│         │                   │                              │
│         │ Decisions         │ Actions                      │
│         ▼                   ▼                              │
│  ┌─────────────────────────────────────┐                  │
│  │     Telemetry Collector             │                  │
│  │  (Captures LLM decisions & actions) │                  │
│  └─────────────┬───────────────────────┘                  │
└────────────────┼──────────────────────────────────────────┘
                 │
                 ▼
    ┌────────────────────────────────────────┐
    │         TimescaleDB                    │
    │  (Time-series data storage)            │
    │                                        │
    │  ┌──────────────────┐                 │
    │  │ llm_decisions    │  LLM actions    │
    │  ├──────────────────┤                 │
    │  │ factory_snapshots│  Game state     │
    │  ├──────────────────┤                 │
    │  │ milestones       │  Key events     │
    │  └──────────────────┘                 │
    └─────────┬──────────────────────────────┘
              │
              ├──────────────┬────────────────┐
              ▼              ▼                ▼
    ┌─────────────┐  ┌──────────────┐  ┌────────────┐
    │ TensorBoard │  │   Grafana    │  │  Analysis  │
    │   (ML viz)  │  │  (Real-time) │  │   Tools    │
    └─────────────┘  └──────────────┘  └────────────┘
```

---

## Core Principles

### 1. LLM Actions Only, Not Game Events

**Rationale**: We care about agent decisions, not every in-game event.

- ✅ **Capture**: LLM reasoning, tool calls, decisions, goal changes
- ❌ **Don't Capture**: Entity updates, belt movements, production ticks, player position changes

**Example**:
```rust
// ✅ CAPTURE THIS
telemetry.log_llm_decision(LLMDecision {
    timestamp: Utc::now(),
    goal_type: "build_green_science",
    reasoning: "Need to expand gear production capacity",
    tool_calls: vec!["place_entity(assembling-machine-1)"],
    success: true,
});

// ❌ DON'T CAPTURE THIS (too granular)
// game_event.on_entity_moved(entity_id, old_pos, new_pos);
// game_event.on_belt_item_moved(item, belt_id);
```

### 2. Time-Series Data Model

**Rationale**: Agent performance evolves over time. We need to track trends, not just point-in-time snapshots.

- Use **TimescaleDB** (PostgreSQL + time-series optimization)
- Hypertables automatically partition by time
- Built-in downsampling and retention policies
- Excellent query performance for time-range queries

### 3. Milestone-Based Tracking

**Rationale**: Certain events are critical milestones that define agent progress.

**Milestone Types**:
- **Research milestones**: Track duration from research start → completion
- **Production milestones**: Track when agent hits 1k, 100k, 1M, 10M, 100M items produced
- **Goal milestones**: Track goal start → completion
- **Building milestones**: Track factory size growth

### 4. Self-Comparative Analysis

**Rationale**: Compare agent against its past self, not external benchmarks.

- Track improvement across agent versions/iterations
- Compare prompts, parameters, strategies
- No "ground truth" — Factorio is too open-ended
- Focus: "Is version N+1 better than version N?"

### 5. Multi-Dimensional Scoring

**Rationale**: Agent quality cannot be captured by a single metric.

Five core dimensions:
1. **Efficiency** - Resource usage, waste minimization
2. **Speed** - Time to complete goals
3. **Reliability** - Success rate, error recovery
4. **Cost** - LLM API costs, token usage
5. **Autonomy** - Progress without getting stuck

Weighted composite score for overall quality.

---

## Data Collection Strategy

### What Data to Collect

#### 1. LLM Decisions (Every decision, ~2-5 seconds)

```sql
CREATE TABLE llm_decisions (
    time TIMESTAMPTZ NOT NULL,
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,

    -- Goal context
    goal_type TEXT,
    goal_description TEXT,
    goal_progress FLOAT,  -- 0.0 to 1.0

    -- LLM metadata
    model TEXT,
    prompt_tokens INT,
    completion_tokens INT,
    cost_usd DECIMAL(10, 6),
    latency_ms INT,

    -- Decision content
    reasoning TEXT,
    tool_calls JSONB,  -- Array of tool calls made
    success BOOLEAN,
    error_message TEXT,

    -- Version tracking
    agent_version TEXT,
    prompt_version TEXT
);

SELECT create_hypertable('llm_decisions', 'time');
```

**Example Row**:
```json
{
  "time": "2026-02-06T10:35:45.123Z",
  "run_id": "a1b2c3d4-...",
  "game_tick": 108000,
  "goal_type": "build_green_science",
  "goal_description": "Automate green science pack production",
  "goal_progress": 0.65,
  "model": "claude-sonnet-4.5",
  "prompt_tokens": 2340,
  "completion_tokens": 580,
  "cost_usd": 0.0089,
  "latency_ms": 1250,
  "reasoning": "I need more gear production capacity. Let me place another assembler.",
  "tool_calls": [
    {"tool": "find_zone", "params": {"name": "gear-production"}},
    {"tool": "place_entity", "params": {"name": "assembling-machine-1", "position": {"x": 110, "y": 55}}}
  ],
  "success": true,
  "error_message": null,
  "agent_version": "v0.5.2",
  "prompt_version": "multi-agent-v3"
}
```

#### 2. Factory Snapshots (Every 60 seconds)

```sql
CREATE TABLE factory_snapshots (
    time TIMESTAMPTZ NOT NULL,
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,

    -- Building counts
    building_count INT,
    building_types JSONB,  -- {"stone-furnace": 12, "assembling-machine-1": 5}

    -- Production metrics
    production_rates JSONB,  -- {"iron-plate": 45.2, "copper-plate": 32.1}

    -- Inventory
    inventory JSONB,  -- {"iron-plate": 250, "copper-plate": 180}

    -- Power
    power_production_kw INT,
    power_consumption_kw INT,

    -- Graph metrics
    graph_node_count INT,
    graph_relationship_count INT
);

SELECT create_hypertable('factory_snapshots', 'time');
```

#### 3. Milestones (Event-driven)

```sql
CREATE TABLE milestones (
    time TIMESTAMPTZ NOT NULL,
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,

    milestone_type TEXT,  -- 'research', 'production', 'building', 'goal'
    milestone_name TEXT,
    milestone_value BIGINT,  -- For production: quantity reached

    duration_seconds INT,  -- How long it took (if applicable)
    metadata JSONB
);

SELECT create_hypertable('milestones', 'time');
```

**Example Milestones**:
```json
// Research milestone
{
  "time": "2026-02-06T10:45:00Z",
  "milestone_type": "research",
  "milestone_name": "automation",
  "duration_seconds": 180,
  "metadata": {
    "research_cost": {"automation-science-pack": 10},
    "started_at_tick": 90000
  }
}

// Production milestone
{
  "time": "2026-02-06T11:00:00Z",
  "milestone_type": "production",
  "milestone_name": "iron-plate-100k",
  "milestone_value": 100000,
  "duration_seconds": 1800,
  "metadata": {
    "production_rate_at_milestone": 55.6
  }
}
```

### When to Collect

| Data Type | Frequency | Trigger |
|-----------|-----------|---------|
| LLM Decisions | Every decision | After LLM responds |
| Factory Snapshots | Every 60s | Timer-based |
| Milestones | Event-driven | On milestone reached |

### Why This Granularity?

**LLM Decisions (frequent)**:
- Critical for understanding agent behavior
- Relatively low volume (~20-30 per minute)
- Enables detailed decision analysis

**Factory Snapshots (moderate)**:
- Game state changes slowly (minutes, not seconds)
- 60s captures trends without overwhelming storage
- Can downsample to 5-minute averages later

**Milestones (rare)**:
- Only capture significant events
- Low volume, high importance
- Enables long-term progress tracking

---

## Milestone Tracking

See [MILESTONE_TRACKING.md](./MILESTONE_TRACKING.md) for detailed implementation.

### Research Milestones

Track agent's progression through Factorio tech tree.

**Key Technologies as Milestones**:
- **automation** - Marks transition to Early Game
- **oil-processing** - Marks transition to Mid Game
- **production-science-pack** - Marks transition to Late Game
- **rocket-silo** - Marks transition to End Game

**Tracking**:
```rust
pub async fn on_research_started(tech: &str, tick: GameTick) {
    db.execute(
        "INSERT INTO milestone_tracking (run_id, milestone_type, milestone_key, started_at)
         VALUES ($1, 'research', $2, $3)",
        &[&run_id, &tech, &tick]
    ).await?;
}

pub async fn on_research_completed(tech: &str, tick: GameTick) {
    let started_at = db.query_one(
        "SELECT started_at FROM milestone_tracking
         WHERE run_id = $1 AND milestone_type = 'research' AND milestone_key = $2",
        &[&run_id, &tech]
    ).await?.get("started_at");

    let duration_seconds = (tick - started_at) as f32 / 60.0;

    db.execute(
        "INSERT INTO milestones (time, run_id, game_tick, milestone_type, milestone_name, duration_seconds)
         VALUES (NOW(), $1, $2, 'research', $3, $4)",
        &[&run_id, &tick, &tech, &duration_seconds]
    ).await?;
}
```

### Production Milestones

Track when agent reaches production thresholds.

**Thresholds**: 1k, 100k, 1M, 10M, 100M

**Tracking**:
```rust
pub struct ProductionMilestoneTracker {
    pub thresholds: HashMap<String, Vec<u64>>,  // item_name -> [1000, 100000, ...]
}

impl ProductionMilestoneTracker {
    pub fn new() -> Self {
        let mut thresholds = HashMap::new();
        let standard_thresholds = vec![1_000, 100_000, 1_000_000, 10_000_000, 100_000_000];

        // Track key items
        for item in ["iron-plate", "copper-plate", "stone", "coal",
                     "automation-science-pack", "logistic-science-pack"] {
            thresholds.insert(item.to_string(), standard_thresholds.clone());
        }

        Self { thresholds }
    }

    pub async fn check_and_record(&mut self, item: &str, current_total: u64, tick: GameTick, db: &Database) -> Result<()> {
        if let Some(item_thresholds) = self.thresholds.get_mut(item) {
            // Check if we've crossed any threshold
            if let Some(&threshold) = item_thresholds.iter().find(|&&t| current_total >= t) {
                // Record milestone
                db.execute(
                    "INSERT INTO milestones (time, run_id, game_tick, milestone_type, milestone_name, milestone_value)
                     VALUES (NOW(), $1, $2, 'production', $3, $4)",
                    &[&run_id, &tick, &format!("{}-{}", item, threshold), &(threshold as i64)]
                ).await?;

                // Remove this threshold (don't record it twice)
                item_thresholds.retain(|&t| t != threshold);
            }
        }
        Ok(())
    }
}
```

---

## Multi-Dimensional Scoring

See [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md) for detailed implementation.

### Five Core Dimensions

#### 1. Efficiency Score (0-100)

**Measures**: Resource usage, waste minimization, production ratios

**Factors**:
- Buildings placed vs buildings deconstructed (waste)
- Production rate vs resource consumption
- Power efficiency (production vs consumption)
- Inventory management (avoid overproduction)

**Formula**:
```rust
efficiency_score = (
    (1.0 - waste_ratio) * 0.3 +
    production_efficiency * 0.4 +
    power_efficiency * 0.2 +
    inventory_efficiency * 0.1
) * 100.0
```

#### 2. Speed Score (0-100)

**Measures**: Time to complete goals, research duration, milestone achievement

**Factors**:
- Goal completion time vs baseline
- Research duration
- Time to reach production milestones
- Decision latency

**Formula**:
```rust
speed_score = (
    goal_time_score * 0.4 +
    research_time_score * 0.3 +
    milestone_time_score * 0.2 +
    (1.0 - decision_latency_ratio) * 0.1
) * 100.0
```

#### 3. Reliability Score (0-100)

**Measures**: Success rate, error recovery, uptime

**Factors**:
- Tool call success rate
- Error recovery time
- Stuck detection (no progress for N seconds)
- Action retry count

**Formula**:
```rust
reliability_score = (
    action_success_rate * 0.5 +
    error_recovery_score * 0.3 +
    (1.0 - stuck_time_ratio) * 0.2
) * 100.0
```

#### 4. Cost Score (0-100)

**Measures**: LLM API costs, token efficiency

**Factors**:
- Total cost per goal
- Tokens per decision
- Cost per successful action
- Context window utilization

**Formula**:
```rust
cost_score = (
    (1.0 - cost_per_goal_ratio) * 0.4 +
    token_efficiency * 0.3 +
    (1.0 - context_utilization) * 0.2 +
    cost_effectiveness * 0.1
) * 100.0
```

#### 5. Autonomy Score (0-100)

**Measures**: Progress without intervention, self-sufficiency

**Factors**:
- Time spent making progress vs stuck
- Tool exploration (trying different approaches)
- Error handling (graceful failure recovery)
- Goal adaptation (adjusting to constraints)

**Formula**:
```rust
autonomy_score = (
    progress_ratio * 0.4 +
    exploration_score * 0.2 +
    error_handling_score * 0.2 +
    adaptation_score * 0.2
) * 100.0
```

### Composite Score

**Weighted average** of five dimensions:

```rust
pub struct AgentQualityScore {
    pub efficiency_score: f32,      // 0-100
    pub speed_score: f32,           // 0-100
    pub reliability_score: f32,     // 0-100
    pub cost_score: f32,            // 0-100
    pub autonomy_score: f32,        // 0-100
    pub overall_score: f32,         // Weighted composite
}

impl AgentQualityScore {
    pub fn calculate(metrics: &AgentMetrics) -> Self {
        let efficiency_score = calculate_efficiency_score(metrics);
        let speed_score = calculate_speed_score(metrics);
        let reliability_score = calculate_reliability_score(metrics);
        let cost_score = calculate_cost_score(metrics);
        let autonomy_score = calculate_autonomy_score(metrics);

        // Weighted composite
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
        }
    }
}
```

**Weights Rationale**:
- **Reliability (30%)**: Most important — agent must work consistently
- **Efficiency (25%)**: Critical for long-term scalability
- **Speed (20%)**: Important but not primary goal
- **Cost (15%)**: Relevant but less critical than functionality
- **Autonomy (10%)**: Nice-to-have, indicates maturity

---

## Visualization & Analysis

See [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md) for detailed implementation.

### TensorBoard Integration

**Why TensorBoard?**
- Designed for ML/AI training visualization
- Excellent time-series plotting
- Built-in comparison tools
- Supports scalars, histograms, images, text

**Dashboard Structure**:

#### 1. Overview Dashboard

**Scalars**:
- `overview/success_rate` - Tool call success rate over time
- `overview/completion_time` - Goal completion time (seconds)
- `overview/cost_per_goal` - LLM API cost per goal ($USD)
- `overview/actions_per_goal` - Actions taken per goal
- `overview/resource_waste` - Buildings placed then deconstructed

#### 2. Decision Analysis Dashboard

**Scalars**:
- `decisions/tool_usage/place_entity` - Frequency of place_entity calls
- `decisions/tool_usage/scan_area` - Frequency of scan_area calls
- (one per tool)

**Histograms**:
- `decisions/tool_latency` - Distribution of tool call latencies
- `decisions/llm_latency` - Distribution of LLM response times

**Text**:
- `decisions/recent_reasoning` - Last 10 LLM reasoning strings

#### 3. Factory Performance Dashboard

**Scalars**:
- `factory/iron_plate_rate` - Iron plates per second
- `factory/copper_plate_rate` - Copper plates per second
- `factory/building_count` - Total buildings
- `factory/zone_count` - Total zones created
- `factory/power_consumption` - Power usage (kW)

**Images**:
- `factory/building_heatmap` - 2D heatmap of building density

#### 4. LLM Performance Dashboard

**Scalars**:
- `llm/tokens_per_decision` - Tokens used per decision
- `llm/cost_over_time` - Cumulative API cost ($USD)
- `llm/context_utilization` - Context window fill percentage

**Histograms**:
- `llm/token_distribution` - Distribution of prompt+completion tokens

#### 5. Multi-Dimensional Score Dashboard

**Scalars**:
- `score/efficiency` - Efficiency score (0-100)
- `score/speed` - Speed score (0-100)
- `score/reliability` - Reliability score (0-100)
- `score/cost` - Cost score (0-100)
- `score/autonomy` - Autonomy score (0-100)
- `score/overall` - Composite score (0-100)

### Grafana Integration (Alternative/Complement)

**Why Grafana?**
- Excellent for real-time monitoring
- Native TimescaleDB support
- More flexible dashboards
- Better for production monitoring

**Use Case**: Run Grafana for **real-time monitoring** during development, TensorBoard for **post-run analysis**.

---

## Implementation Roadmap

### Phase 1: Foundation (Week 1-2)

**Goals**: Basic data collection and storage

- [ ] Set up TimescaleDB
- [ ] Create hypertables (llm_decisions, factory_snapshots, milestones)
- [ ] Implement TelemetryCollector in Rust
- [ ] Log LLM decisions to TimescaleDB
- [ ] Log factory snapshots (every 60s)
- [ ] Basic queries to verify data collection

**Success Criteria**:
- TimescaleDB ingesting data
- Can query decisions from last hour
- Factory snapshots being recorded

### Phase 2: Milestone Tracking (Week 3)

**Goals**: Track research and production milestones

- [ ] Implement research milestone tracking
- [ ] Implement production milestone tracking (1k, 100k, etc.)
- [ ] Add milestone queries to ModClient
- [ ] Test milestone recording end-to-end

**Success Criteria**:
- Research start/completion tracked
- Production thresholds recorded
- Can query milestone history

### Phase 3: Scoring Algorithm (Week 4)

**Goals**: Compute multi-dimensional scores

- [ ] Implement efficiency score calculation
- [ ] Implement speed score calculation
- [ ] Implement reliability score calculation
- [ ] Implement cost score calculation
- [ ] Implement autonomy score calculation
- [ ] Implement composite score
- [ ] Create scores table in TimescaleDB
- [ ] Compute scores every 5 minutes

**Success Criteria**:
- All 5 dimension scores computed
- Composite score calculated
- Scores stored in database

### Phase 4: TensorBoard Integration (Week 5)

**Goals**: Visualize data in TensorBoard

- [ ] Add Rust TensorBoard writer (tensorboard-rs crate)
- [ ] Log scalars to TensorBoard
- [ ] Log histograms (token distribution, latencies)
- [ ] Log text (LLM reasoning)
- [ ] Create 5 dashboard views
- [ ] Test with sample run

**Success Criteria**:
- TensorBoard displays live data
- All 5 dashboards populated
- Can compare multiple runs

### Phase 5: Analysis Tools (Week 6)

**Goals**: Build tools for comparative analysis

- [ ] CLI tool for querying metrics
- [ ] Run comparison tool (compare two agent versions)
- [ ] Export metrics to CSV/JSON
- [ ] Generate summary reports

**Success Criteria**:
- Can compare agent V1 vs V2
- Reports show improvement/regression
- Easy to extract data for analysis

### Phase 6: Continuous Evaluation (Week 7+)

**Goals**: Integrate with development workflow

- [ ] Automated test scenarios
- [ ] Baseline recording
- [ ] Regression detection
- [ ] CI/CD integration
- [ ] Alerting for performance degradation

**Success Criteria**:
- Tests run automatically on commits
- Regressions detected quickly
- Performance trends visible

---

## Related Documents

- [DATA_COLLECTION.md](./DATA_COLLECTION.md) - Detailed data collection implementation
- [MILESTONE_TRACKING.md](./MILESTONE_TRACKING.md) - Milestone tracking system
- [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md) - Multi-dimensional scoring details
- [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md) - TensorBoard setup and usage
- [../operations/MONITORING_AND_EVALS.md](../operations/MONITORING_AND_EVALS.md) - In-game monitoring and debugging

---

## Summary

This evaluation system provides:

1. **Comprehensive Data**: Capture LLM decisions, factory state, milestones
2. **Time-Series Storage**: TimescaleDB for efficient time-based queries
3. **Milestone Tracking**: Track key events (research, production thresholds)
4. **Multi-Dimensional Scoring**: 5-dimension agent quality measurement
5. **Visualization**: TensorBoard for analysis, Grafana for real-time monitoring
6. **Comparative Analysis**: Track agent improvement over iterations

**Next Steps**: See [Implementation Roadmap](#implementation-roadmap) for phased rollout.
