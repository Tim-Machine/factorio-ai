# Data Collection System

## Overview

This document details the data collection infrastructure for the Factorio AI agent evaluation system.

---

## Table of Contents

1. [TimescaleDB Setup](#timescaledb-setup)
2. [Database Schema](#database-schema)
3. [Data Collection Points](#data-collection-points)
4. [TelemetryCollector Implementation](#telemetrycollector-implementation)
5. [Query Examples](#query-examples)
6. [Retention Policies](#retention-policies)

---

## TimescaleDB Setup

### Installation

**Using Docker** (Recommended for development):

```bash
docker run -d \
  --name factorio-timescale \
  -p 5432:5432 \
  -e POSTGRES_PASSWORD=factorio_dev \
  -e POSTGRES_USER=factorio_agent \
  -e POSTGRES_DB=factorio_evals \
  -v timescaledb_data:/var/lib/postgresql/data \
  timescale/timescaledb:latest-pg15
```

**Using Native Installation** (Production):

```bash
# Ubuntu/Debian
sudo apt install postgresql-15 timescaledb-2-postgresql-15

# Configure TimescaleDB
sudo timescaledb-tune

# Restart PostgreSQL
sudo systemctl restart postgresql
```

### Database Initialization

```sql
-- Connect to database
psql -U factorio_agent -d factorio_evals

-- Enable TimescaleDB extension
CREATE EXTENSION IF NOT EXISTS timescaledb;

-- Verify installation
SELECT default_version, installed_version
FROM pg_available_extensions
WHERE name = 'timescaledb';
```

---

## Database Schema

### 1. LLM Decisions Table

**Purpose**: Track every LLM decision with context and outcome

```sql
CREATE TABLE llm_decisions (
    -- Time dimension (required for hypertable)
    time TIMESTAMPTZ NOT NULL,

    -- Run identification
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,
    decision_number INT NOT NULL,

    -- Goal context
    goal_type TEXT,
    goal_description TEXT,
    goal_progress FLOAT,  -- 0.0 to 1.0
    goal_started_at TIMESTAMPTZ,

    -- LLM metadata
    model TEXT NOT NULL,
    prompt_tokens INT NOT NULL,
    completion_tokens INT NOT NULL,
    total_tokens INT NOT NULL,
    cost_usd DECIMAL(10, 6) NOT NULL,
    latency_ms INT NOT NULL,

    -- Decision content
    reasoning TEXT,  -- LLM's explanation
    tool_calls JSONB,  -- Array of tool calls: [{"tool": "place_entity", "params": {...}}]
    tool_results JSONB,  -- Results from each tool call

    -- Outcome
    success BOOLEAN NOT NULL,
    error_message TEXT,
    error_type TEXT,  -- 'tool_failure', 'llm_error', 'timeout', etc.

    -- Version tracking
    agent_version TEXT NOT NULL,
    prompt_version TEXT NOT NULL,

    -- Additional metadata
    metadata JSONB  -- Extensible for future needs
);

-- Create hypertable (partitions by time automatically)
SELECT create_hypertable('llm_decisions', 'time');

-- Create indexes for common queries
CREATE INDEX idx_llm_decisions_run_id ON llm_decisions(run_id, time DESC);
CREATE INDEX idx_llm_decisions_goal_type ON llm_decisions(goal_type, time DESC);
CREATE INDEX idx_llm_decisions_success ON llm_decisions(success, time DESC);
CREATE INDEX idx_llm_decisions_agent_version ON llm_decisions(agent_version, time DESC);

-- GIN index for JSONB queries
CREATE INDEX idx_llm_decisions_tool_calls ON llm_decisions USING GIN(tool_calls);
```

**Example Row**:

```json
{
  "time": "2026-02-06T10:35:45.123Z",
  "run_id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "game_tick": 108000,
  "decision_number": 247,
  "goal_type": "build_green_science",
  "goal_description": "Automate green science pack production at 1 per second",
  "goal_progress": 0.65,
  "goal_started_at": "2026-02-06T10:30:00.000Z",
  "model": "claude-sonnet-4.5",
  "prompt_tokens": 2340,
  "completion_tokens": 580,
  "total_tokens": 2920,
  "cost_usd": 0.00876,
  "latency_ms": 1250,
  "reasoning": "I need more gear production capacity. The current assembler is saturated. Let me place another assembler in the gear production zone.",
  "tool_calls": [
    {
      "tool": "find_zone",
      "params": {"name": "gear-production"},
      "sequence": 0
    },
    {
      "tool": "check_can_place",
      "params": {
        "name": "assembling-machine-1",
        "position": {"x": 110.5, "y": 55.5}
      },
      "sequence": 1
    },
    {
      "tool": "place_entity",
      "params": {
        "name": "assembling-machine-1",
        "position": {"x": 110.5, "y": 55.5},
        "recipe": "iron-gear-wheel"
      },
      "sequence": 2
    }
  ],
  "tool_results": [
    {"tool": "find_zone", "success": true, "result": {"zone_id": 42, "center": {"x": 110, "y": 55}}},
    {"tool": "check_can_place", "success": true, "result": {"can_place": true}},
    {"tool": "place_entity", "success": true, "result": {"entity_id": 12347}}
  ],
  "success": true,
  "error_message": null,
  "error_type": null,
  "agent_version": "v0.5.2",
  "prompt_version": "multi-agent-v3",
  "metadata": {
    "agent_type": "executor",
    "overseer_decision_id": 246
  }
}
```

### 2. Factory Snapshots Table

**Purpose**: Periodic snapshots of game state

```sql
CREATE TABLE factory_snapshots (
    -- Time dimension
    time TIMESTAMPTZ NOT NULL,

    -- Run identification
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,

    -- Building statistics
    building_count INT NOT NULL,
    building_types JSONB NOT NULL,  -- {"stone-furnace": 12, "assembling-machine-1": 5}

    -- Production metrics
    production_rates JSONB,  -- {"iron-plate": 45.2, "copper-plate": 32.1, ...}
    consumption_rates JSONB,  -- {"iron-ore": 50.0, "copper-ore": 35.0, ...}

    -- Inventory
    player_inventory JSONB,  -- {"iron-plate": 250, "copper-plate": 180, ...}
    storage_inventory JSONB,  -- Total items in chests

    -- Power network
    power_production_kw INT,
    power_consumption_kw INT,
    power_satisfaction FLOAT,  -- 0.0 to 1.0

    -- Research
    current_research TEXT,
    research_progress FLOAT,  -- 0.0 to 1.0

    -- Graph metrics
    graph_node_count INT,
    graph_relationship_count INT,
    graph_zone_count INT,

    -- Factory coverage
    factory_bounds JSONB,  -- {"min_x": -50, "max_x": 150, "min_y": -30, "max_y": 100}
    factory_area_tiles INT,

    -- Efficiency metrics
    avg_building_efficiency FLOAT,
    bottleneck_count INT
);

SELECT create_hypertable('factory_snapshots', 'time');

CREATE INDEX idx_factory_snapshots_run_id ON factory_snapshots(run_id, time DESC);
```

**Example Row**:

```json
{
  "time": "2026-02-06T10:36:00.000Z",
  "run_id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "game_tick": 108900,
  "building_count": 47,
  "building_types": {
    "burner-mining-drill": 8,
    "stone-furnace": 12,
    "assembling-machine-1": 6,
    "burner-inserter": 18,
    "wooden-chest": 3
  },
  "production_rates": {
    "iron-plate": 45.2,
    "copper-plate": 32.1,
    "iron-gear-wheel": 12.5
  },
  "consumption_rates": {
    "iron-ore": 50.0,
    "copper-ore": 35.0,
    "iron-plate": 25.0
  },
  "player_inventory": {
    "iron-plate": 250,
    "copper-plate": 180,
    "stone": 50,
    "coal": 120
  },
  "storage_inventory": {
    "iron-plate": 1250,
    "copper-plate": 850
  },
  "power_production_kw": 300,
  "power_consumption_kw": 180,
  "power_satisfaction": 1.0,
  "current_research": "oil-processing",
  "research_progress": 0.42,
  "graph_node_count": 1245,
  "graph_relationship_count": 3890,
  "graph_zone_count": 3,
  "factory_bounds": {
    "min_x": -50,
    "max_x": 150,
    "min_y": -30,
    "max_y": 100
  },
  "factory_area_tiles": 26000,
  "avg_building_efficiency": 0.82,
  "bottleneck_count": 2
}
```

### 3. Milestones Table

**Purpose**: Track significant events and achievements

```sql
CREATE TABLE milestones (
    -- Time dimension
    time TIMESTAMPTZ NOT NULL,

    -- Run identification
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,

    -- Milestone identification
    milestone_type TEXT NOT NULL,  -- 'research', 'production', 'building', 'goal'
    milestone_name TEXT NOT NULL,
    milestone_value BIGINT,  -- For production: quantity reached

    -- Duration tracking
    started_at TIMESTAMPTZ,
    duration_seconds INT,  -- Time from start to completion

    -- Context
    metadata JSONB
);

SELECT create_hypertable('milestones', 'time');

CREATE INDEX idx_milestones_run_id ON milestones(run_id, time DESC);
CREATE INDEX idx_milestones_type ON milestones(milestone_type, time DESC);
CREATE INDEX idx_milestones_name ON milestones(milestone_name, time DESC);
```

**Example Rows**:

```json
// Research milestone
{
  "time": "2026-02-06T10:45:00.000Z",
  "run_id": "a1b2c3d4-...",
  "game_tick": 113400,
  "milestone_type": "research",
  "milestone_name": "automation",
  "milestone_value": null,
  "started_at": "2026-02-06T10:42:00.000Z",
  "duration_seconds": 180,
  "metadata": {
    "research_cost": {"automation-science-pack": 10},
    "research_rate": 1.0
  }
}

// Production milestone
{
  "time": "2026-02-06T11:00:00.000Z",
  "run_id": "a1b2c3d4-...",
  "game_tick": 118800,
  "milestone_type": "production",
  "milestone_name": "iron-plate-100k",
  "milestone_value": 100000,
  "started_at": "2026-02-06T10:30:00.000Z",
  "duration_seconds": 1800,
  "metadata": {
    "production_rate_at_milestone": 55.6,
    "building_count": 47
  }
}

// Goal milestone
{
  "time": "2026-02-06T11:15:00.000Z",
  "run_id": "a1b2c3d4-...",
  "game_tick": 124200,
  "milestone_type": "goal",
  "milestone_name": "build_green_science_complete",
  "milestone_value": null,
  "started_at": "2026-02-06T10:30:00.000Z",
  "duration_seconds": 2700,
  "metadata": {
    "decisions_taken": 247,
    "buildings_placed": 35,
    "cost_usd": 2.45
  }
}
```

### 4. Milestone Tracking Table (Staging)

**Purpose**: Track in-progress milestones (research, goals)

```sql
CREATE TABLE milestone_tracking (
    id SERIAL PRIMARY KEY,
    run_id UUID NOT NULL,
    milestone_type TEXT NOT NULL,
    milestone_key TEXT NOT NULL,
    started_at BIGINT NOT NULL,  -- game_tick when started
    started_at_timestamp TIMESTAMPTZ NOT NULL,
    completed BOOLEAN DEFAULT FALSE,

    UNIQUE(run_id, milestone_type, milestone_key)
);

CREATE INDEX idx_milestone_tracking_active ON milestone_tracking(run_id, completed);
```

### 5. Agent Runs Table

**Purpose**: Metadata about each test run

```sql
CREATE TABLE agent_runs (
    run_id UUID PRIMARY KEY,
    started_at TIMESTAMPTZ NOT NULL,
    ended_at TIMESTAMPTZ,

    -- Agent configuration
    agent_version TEXT NOT NULL,
    prompt_version TEXT NOT NULL,
    model TEXT NOT NULL,

    -- Test scenario
    scenario_name TEXT,
    scenario_description TEXT,
    initial_goal TEXT,

    -- Outcome
    status TEXT,  -- 'running', 'completed', 'failed', 'timeout'
    completion_reason TEXT,

    -- Summary metrics (computed at end)
    total_decisions INT,
    total_cost_usd DECIMAL(10, 6),
    total_duration_seconds INT,
    success_rate FLOAT,

    -- Scores (computed at end)
    efficiency_score FLOAT,
    speed_score FLOAT,
    reliability_score FLOAT,
    cost_score FLOAT,
    autonomy_score FLOAT,
    overall_score FLOAT,

    -- Metadata
    metadata JSONB
);

CREATE INDEX idx_agent_runs_started_at ON agent_runs(started_at DESC);
CREATE INDEX idx_agent_runs_agent_version ON agent_runs(agent_version, started_at DESC);
```

---

## Data Collection Points

### 1. LLM Decision Recording

**Trigger**: After every LLM response

**Implementation**:

```rust
pub async fn record_llm_decision(
    db: &Database,
    run_id: Uuid,
    game_tick: i64,
    decision_number: i32,
    goal: &Goal,
    llm_response: &LLMResponse,
    tool_calls: Vec<ToolCall>,
    tool_results: Vec<ToolResult>,
    success: bool,
    error: Option<&str>,
) -> Result<()> {
    let cost = calculate_cost(&llm_response.model, llm_response.prompt_tokens, llm_response.completion_tokens);

    db.execute(
        "INSERT INTO llm_decisions (
            time, run_id, game_tick, decision_number,
            goal_type, goal_description, goal_progress, goal_started_at,
            model, prompt_tokens, completion_tokens, total_tokens, cost_usd, latency_ms,
            reasoning, tool_calls, tool_results,
            success, error_message, error_type,
            agent_version, prompt_version, metadata
        ) VALUES (
            NOW(), $1, $2, $3,
            $4, $5, $6, $7,
            $8, $9, $10, $11, $12, $13,
            $14, $15, $16,
            $17, $18, $19,
            $20, $21, $22
        )",
        &[
            &run_id,
            &game_tick,
            &decision_number,
            &goal.goal_type,
            &goal.description,
            &goal.progress,
            &goal.started_at,
            &llm_response.model,
            &(llm_response.prompt_tokens as i32),
            &(llm_response.completion_tokens as i32),
            &(llm_response.total_tokens as i32),
            &cost,
            &(llm_response.latency_ms as i32),
            &llm_response.reasoning,
            &serde_json::to_value(&tool_calls)?,
            &serde_json::to_value(&tool_results)?,
            &success,
            &error,
            &error.map(|_| "tool_failure"),  // Classify error type
            &env!("CARGO_PKG_VERSION"),
            &"multi-agent-v3",  // From config
            &serde_json::json!({}),  // Additional metadata
        ],
    )
    .await?;

    Ok(())
}

fn calculate_cost(model: &str, prompt_tokens: usize, completion_tokens: usize) -> f64 {
    match model {
        "claude-sonnet-4.5" => {
            let prompt_cost = (prompt_tokens as f64 / 1_000_000.0) * 3.0;  // $3/MTok
            let completion_cost = (completion_tokens as f64 / 1_000_000.0) * 15.0;  // $15/MTok
            prompt_cost + completion_cost
        }
        _ => 0.0,
    }
}
```

### 2. Factory Snapshot Recording

**Trigger**: Every 60 seconds (timer-based)

**Implementation**:

```rust
pub async fn record_factory_snapshot(
    db: &Database,
    run_id: Uuid,
    game_state: &GameState,
    graph_stats: &GraphStats,
) -> Result<()> {
    db.execute(
        "INSERT INTO factory_snapshots (
            time, run_id, game_tick,
            building_count, building_types,
            production_rates, consumption_rates,
            player_inventory, storage_inventory,
            power_production_kw, power_consumption_kw, power_satisfaction,
            current_research, research_progress,
            graph_node_count, graph_relationship_count, graph_zone_count,
            factory_bounds, factory_area_tiles,
            avg_building_efficiency, bottleneck_count
        ) VALUES (
            NOW(), $1, $2,
            $3, $4,
            $5, $6,
            $7, $8,
            $9, $10, $11,
            $12, $13,
            $14, $15, $16,
            $17, $18,
            $19, $20
        )",
        &[
            &run_id,
            &game_state.game_tick,
            &(game_state.buildings.len() as i32),
            &serde_json::to_value(&game_state.building_type_counts())?,
            &serde_json::to_value(&game_state.production_rates)?,
            &serde_json::to_value(&game_state.consumption_rates)?,
            &serde_json::to_value(&game_state.player_inventory)?,
            &serde_json::to_value(&game_state.storage_inventory)?,
            &(game_state.power_production as i32),
            &(game_state.power_consumption as i32),
            &game_state.power_satisfaction,
            &game_state.current_research,
            &game_state.research_progress,
            &(graph_stats.node_count as i32),
            &(graph_stats.relationship_count as i32),
            &(graph_stats.zone_count as i32),
            &serde_json::to_value(&game_state.factory_bounds)?,
            &(game_state.factory_area as i32),
            &game_state.avg_building_efficiency,
            &(game_state.bottleneck_count as i32),
        ],
    )
    .await?;

    Ok(())
}

// Background task for periodic snapshots
pub async fn start_snapshot_recorder(db: Database, run_id: Uuid, mod_client: Arc<ModClient>, graph: Arc<Graph>) {
    let mut interval = tokio::time::interval(Duration::from_secs(60));

    loop {
        interval.tick().await;

        // Fetch current game state
        let game_state = match mod_client.get_comprehensive_state().await {
            Ok(state) => state,
            Err(e) => {
                error!("Failed to fetch game state: {}", e);
                continue;
            }
        };

        // Fetch graph statistics
        let graph_stats = match fetch_graph_stats(&graph).await {
            Ok(stats) => stats,
            Err(e) => {
                error!("Failed to fetch graph stats: {}", e);
                continue;
            }
        };

        // Record snapshot
        if let Err(e) = record_factory_snapshot(&db, run_id, &game_state, &graph_stats).await {
            error!("Failed to record factory snapshot: {}", e);
        }
    }
}
```

### 3. Milestone Recording

See [MILESTONE_TRACKING.md](./MILESTONE_TRACKING.md) for detailed implementation.

---

## TelemetryCollector Implementation

### Core Structure

```rust
use tokio_postgres::{Client, NoTls};
use uuid::Uuid;
use std::sync::Arc;
use tokio::sync::Mutex;

pub struct TelemetryCollector {
    db: Arc<Client>,
    run_id: Uuid,
    decision_counter: Arc<Mutex<i32>>,
}

impl TelemetryCollector {
    pub async fn new(connection_string: &str) -> Result<Self> {
        let (client, connection) = tokio_postgres::connect(connection_string, NoTls).await?;

        // Spawn connection handler
        tokio::spawn(async move {
            if let Err(e) = connection.await {
                error!("Database connection error: {}", e);
            }
        });

        let run_id = Uuid::new_v4();

        Ok(Self {
            db: Arc::new(client),
            run_id,
            decision_counter: Arc::new(Mutex::new(0)),
        })
    }

    pub async fn start_run(&self, scenario_name: &str, initial_goal: &str) -> Result<()> {
        self.db.execute(
            "INSERT INTO agent_runs (
                run_id, started_at, agent_version, prompt_version, model,
                scenario_name, initial_goal, status
            ) VALUES ($1, NOW(), $2, $3, $4, $5, $6, 'running')",
            &[
                &self.run_id,
                &env!("CARGO_PKG_VERSION"),
                &"multi-agent-v3",
                &"claude-sonnet-4.5",
                &scenario_name,
                &initial_goal,
            ],
        ).await?;

        Ok(())
    }

    pub async fn end_run(&self, status: &str, reason: &str, summary: RunSummary) -> Result<()> {
        self.db.execute(
            "UPDATE agent_runs SET
                ended_at = NOW(),
                status = $2,
                completion_reason = $3,
                total_decisions = $4,
                total_cost_usd = $5,
                total_duration_seconds = $6,
                success_rate = $7,
                efficiency_score = $8,
                speed_score = $9,
                reliability_score = $10,
                cost_score = $11,
                autonomy_score = $12,
                overall_score = $13
             WHERE run_id = $1",
            &[
                &self.run_id,
                &status,
                &reason,
                &summary.total_decisions,
                &summary.total_cost_usd,
                &summary.total_duration_seconds,
                &summary.success_rate,
                &summary.efficiency_score,
                &summary.speed_score,
                &summary.reliability_score,
                &summary.cost_score,
                &summary.autonomy_score,
                &summary.overall_score,
            ],
        ).await?;

        Ok(())
    }

    pub async fn log_decision(
        &self,
        game_tick: i64,
        goal: &Goal,
        llm_response: &LLMResponse,
        tool_calls: Vec<ToolCall>,
        tool_results: Vec<ToolResult>,
        success: bool,
        error: Option<&str>,
    ) -> Result<()> {
        let mut counter = self.decision_counter.lock().await;
        *counter += 1;
        let decision_number = *counter;

        record_llm_decision(
            &self.db,
            self.run_id,
            game_tick,
            decision_number,
            goal,
            llm_response,
            tool_calls,
            tool_results,
            success,
            error,
        ).await
    }

    pub fn run_id(&self) -> Uuid {
        self.run_id
    }
}
```

---

## Query Examples

### 1. Get Recent Decisions

```sql
-- Last 10 decisions for a run
SELECT
    time,
    decision_number,
    goal_type,
    reasoning,
    tool_calls,
    success
FROM llm_decisions
WHERE run_id = 'a1b2c3d4-...'
ORDER BY time DESC
LIMIT 10;
```

### 2. Calculate Success Rate

```sql
-- Success rate over time (1-hour buckets)
SELECT
    time_bucket('1 hour', time) AS hour,
    COUNT(*) as total_decisions,
    SUM(CASE WHEN success THEN 1 ELSE 0 END) as successful,
    AVG(CASE WHEN success THEN 1.0 ELSE 0.0 END) as success_rate
FROM llm_decisions
WHERE run_id = 'a1b2c3d4-...'
GROUP BY hour
ORDER BY hour;
```

### 3. Tool Usage Statistics

```sql
-- Most frequently called tools
SELECT
    jsonb_array_elements(tool_calls)->>'tool' as tool_name,
    COUNT(*) as call_count,
    AVG(CASE WHEN success THEN 1.0 ELSE 0.0 END) as success_rate
FROM llm_decisions
WHERE run_id = 'a1b2c3d4-...'
GROUP BY tool_name
ORDER BY call_count DESC;
```

### 4. Production Rate Trends

```sql
-- Iron plate production over time
SELECT
    time,
    (production_rates->>'iron-plate')::FLOAT as iron_plate_rate
FROM factory_snapshots
WHERE run_id = 'a1b2c3d4-...'
ORDER BY time;
```

### 5. Compare Two Runs

```sql
-- Compare success rates between two agent versions
SELECT
    agent_version,
    AVG(CASE WHEN success THEN 1.0 ELSE 0.0 END) as avg_success_rate,
    AVG(latency_ms) as avg_latency_ms,
    SUM(cost_usd) as total_cost
FROM llm_decisions
WHERE agent_version IN ('v0.5.1', 'v0.5.2')
GROUP BY agent_version;
```

---

## Retention Policies

### Data Lifecycle

**Recent Data** (< 7 days): Full granularity
- Keep all llm_decisions
- Keep all factory_snapshots (60s intervals)

**Medium-Term Data** (7-30 days): Downsampled
- Downsample llm_decisions to successful decisions only
- Downsample factory_snapshots to 5-minute intervals

**Long-Term Data** (> 30 days): Aggregated
- Keep milestone data only
- Keep run-level summaries
- Drop individual decisions

### Implementation

```sql
-- Downsample factory snapshots to 5-minute intervals after 7 days
SELECT add_continuous_aggregate_policy('factory_snapshots_5min',
  start_offset => INTERVAL '7 days',
  end_offset => INTERVAL '1 hour',
  schedule_interval => INTERVAL '1 day');

-- Drop old raw decision data after 30 days
SELECT add_retention_policy('llm_decisions', INTERVAL '30 days');

-- Keep milestones forever
SELECT add_retention_policy('milestones', NULL);
```

---

## Next Steps

1. See [MILESTONE_TRACKING.md](./MILESTONE_TRACKING.md) for milestone implementation
2. See [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md) for score computation
3. See [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md) for visualization
