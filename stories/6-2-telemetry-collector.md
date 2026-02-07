# Story 6-2: TelemetryCollector Implementation

## Overview
Implement TelemetryCollector for logging LLM decisions and factory snapshots to TimescaleDB.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 6-8 hours
**Depends On**: 6-1 (TimescaleDB Setup)
**Blocks**: 6-3, 6-4, 6-5

---

## Description

Create TelemetryCollector component that captures agent decisions, factory state, and writes to TimescaleDB. Integrates into the agent decision loop to automatically log all relevant data without blocking agent execution.

### Why This Matters
- Core data collection infrastructure
- Enables all downstream analysis and scoring
- Must be low-overhead (< 10ms per log)
- Foundation for TensorBoard and Grafana

---

## Tasks

### Core Implementation
- [ ] Create `TelemetryCollector` struct
- [ ] Implement `log_decision()` method
- [ ] Implement `start_run()` / `end_run()` methods
- [ ] Add decision counter (atomic increment)
- [ ] Implement cost calculation for different models

### Factory Snapshots
- [ ] Implement `log_factory_snapshot()` method
- [ ] Create background task for periodic snapshots (60s)
- [ ] Fetch comprehensive game state from ModClient
- [ ] Fetch graph statistics from Neo4j
- [ ] Handle snapshot collection errors gracefully

### Integration
- [ ] Integrate into agent decision loop
- [ ] Add to agent initialization
- [ ] Pass TelemetryCollector to all agents (Overseer, Planner, etc.)
- [ ] Log decisions after each LLM response
- [ ] Flush periodically (every 10 decisions)

### Testing
- [ ] Unit tests for cost calculation
- [ ] Unit tests for decision logging
- [ ] Integration test with TimescaleDB
- [ ] Performance test (latency < 10ms)
- [ ] Test concurrent writes

---

## Acceptance Criteria

### Must Have
- ✅ TelemetryCollector logs decisions to database
- ✅ Factory snapshots recorded every 60 seconds
- ✅ Logging overhead < 10ms per decision
- ✅ Handles database connection errors gracefully
- ✅ Integrated into multi-agent decision loop

### Should Have
- ✅ Async logging (non-blocking)
- ✅ Buffered writes for performance
- ✅ Automatic flush on shutdown
- ✅ Cost calculation for all Claude models

### Nice to Have
- ✅ Configurable snapshot interval
- ✅ Debug logging for troubleshooting
- ✅ Metrics on telemetry overhead

---

## Success Criteria

**Functional**:
- Every LLM decision is logged
- Factory snapshots appear every 60s
- Run metadata correctly stored
- No data loss on agent crash

**Quality**:
- Clean separation of concerns
- Error handling for all failure modes
- Well-documented public API
- Easy to integrate into existing code

**Performance**:
- Logging latency < 10ms (p99)
- Minimal memory overhead
- No blocking of agent loop
- Efficient batch writes

---

## Implementation Guide

### TelemetryCollector Structure

`agent_server/src/telemetry/mod.rs`:

```rust
use tokio_postgres::Client;
use uuid::Uuid;
use std::sync::Arc;
use tokio::sync::Mutex;
use chrono::Utc;

pub mod models;
pub use models::*;

pub struct TelemetryCollector {
    db: Arc<Client>,
    run_id: Uuid,
    decision_counter: Arc<Mutex<i32>>,
}

impl TelemetryCollector {
    pub async fn new(db: Arc<Client>) -> Self {
        let run_id = Uuid::new_v4();

        Self {
            db,
            run_id,
            decision_counter: Arc::new(Mutex::new(0)),
        }
    }

    /// Start a new run
    pub async fn start_run(
        &self,
        agent_version: &str,
        prompt_version: &str,
        model: &str,
        scenario_name: Option<&str>,
        initial_goal: Option<&str>,
    ) -> Result<(), anyhow::Error> {
        self.db.execute(
            "INSERT INTO agent_runs (
                run_id, started_at, agent_version, prompt_version, model,
                scenario_name, initial_goal, status
            ) VALUES ($1, NOW(), $2, $3, $4, $5, $6, 'running')",
            &[
                &self.run_id,
                &agent_version,
                &prompt_version,
                &model,
                &scenario_name,
                &initial_goal,
            ],
        )
        .await?;

        tracing::info!(
            run_id = %self.run_id,
            agent_version,
            "Telemetry run started"
        );

        Ok(())
    }

    /// End the current run
    pub async fn end_run(
        &self,
        status: &str,
        completion_reason: Option<&str>,
        summary: RunSummary,
    ) -> Result<(), anyhow::Error> {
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
                &completion_reason,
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
        )
        .await?;

        tracing::info!(
            run_id = %self.run_id,
            status,
            "Telemetry run ended"
        );

        Ok(())
    }

    /// Log an LLM decision
    pub async fn log_decision(
        &self,
        game_tick: i64,
        goal: &Goal,
        llm_response: &LLMResponse,
        tool_calls: Vec<ToolCall>,
        tool_results: Vec<ToolResult>,
        success: bool,
        error: Option<&str>,
    ) -> Result<(), anyhow::Error> {
        // Increment decision counter
        let mut counter = self.decision_counter.lock().await;
        *counter += 1;
        let decision_number = *counter;
        drop(counter);

        // Calculate cost
        let cost = calculate_cost(
            &llm_response.model,
            llm_response.prompt_tokens,
            llm_response.completion_tokens,
        );

        // Determine error type
        let error_type = if error.is_some() {
            Some("tool_failure")  // TODO: Classify error types
        } else {
            None
        };

        // Insert into database
        self.db.execute(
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
                &self.run_id,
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
                &error_type,
                &env!("CARGO_PKG_VERSION"),
                &"multi-agent-v3",  // TODO: Get from config
                &serde_json::json!({}),
            ],
        )
        .await?;

        tracing::debug!(
            decision_number,
            game_tick,
            success,
            "Decision logged"
        );

        Ok(())
    }

    /// Log a factory snapshot
    pub async fn log_factory_snapshot(
        &self,
        game_tick: i64,
        game_state: &GameState,
        graph_stats: &GraphStats,
    ) -> Result<(), anyhow::Error> {
        self.db.execute(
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
                &self.run_id,
                &game_tick,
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

        tracing::debug!(game_tick, "Factory snapshot logged");

        Ok(())
    }

    pub fn run_id(&self) -> Uuid {
        self.run_id
    }

    pub async fn decision_count(&self) -> i32 {
        *self.decision_counter.lock().await
    }
}

/// Calculate LLM API cost
fn calculate_cost(model: &str, prompt_tokens: usize, completion_tokens: usize) -> f64 {
    match model {
        "claude-sonnet-4.5" => {
            let prompt_cost = (prompt_tokens as f64 / 1_000_000.0) * 3.0;  // $3/MTok
            let completion_cost = (completion_tokens as f64 / 1_000_000.0) * 15.0;  // $15/MTok
            prompt_cost + completion_cost
        }
        "claude-opus-4" => {
            let prompt_cost = (prompt_tokens as f64 / 1_000_000.0) * 15.0;  // $15/MTok
            let completion_cost = (completion_tokens as f64 / 1_000_000.0) * 75.0;  // $75/MTok
            prompt_cost + completion_cost
        }
        "claude-haiku-4" => {
            let prompt_cost = (prompt_tokens as f64 / 1_000_000.0) * 0.80;  // $0.80/MTok
            let completion_cost = (completion_tokens as f64 / 1_000_000.0) * 4.0;  // $4/MTok
            prompt_cost + completion_cost
        }
        _ => {
            tracing::warn!("Unknown model: {}, using Sonnet pricing", model);
            let prompt_cost = (prompt_tokens as f64 / 1_000_000.0) * 3.0;
            let completion_cost = (completion_tokens as f64 / 1_000_000.0) * 15.0;
            prompt_cost + completion_cost
        }
    }
}
```

### Data Models

`agent_server/src/telemetry/models.rs`:

```rust
use serde::{Deserialize, Serialize};
use chrono::{DateTime, Utc};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Goal {
    pub goal_type: String,
    pub description: String,
    pub progress: f32,  // 0.0 to 1.0
    pub started_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LLMResponse {
    pub model: String,
    pub prompt_tokens: usize,
    pub completion_tokens: usize,
    pub total_tokens: usize,
    pub latency_ms: u64,
    pub reasoning: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ToolCall {
    pub tool: String,
    pub params: serde_json::Value,
    pub sequence: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ToolResult {
    pub tool: String,
    pub success: bool,
    pub result: serde_json::Value,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GameState {
    pub buildings: Vec<Building>,
    pub production_rates: HashMap<String, f32>,
    pub consumption_rates: HashMap<String, f32>,
    pub player_inventory: HashMap<String, u64>,
    pub storage_inventory: HashMap<String, u64>,
    pub power_production: f32,
    pub power_consumption: f32,
    pub power_satisfaction: f32,
    pub current_research: Option<String>,
    pub research_progress: f32,
    pub factory_bounds: FactoryBounds,
    pub factory_area: usize,
    pub avg_building_efficiency: f32,
    pub bottleneck_count: usize,
}

impl GameState {
    pub fn building_type_counts(&self) -> HashMap<String, usize> {
        let mut counts = HashMap::new();
        for building in &self.buildings {
            *counts.entry(building.name.clone()).or_insert(0) += 1;
        }
        counts
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GraphStats {
    pub node_count: usize,
    pub relationship_count: usize,
    pub zone_count: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FactoryBounds {
    pub min_x: i32,
    pub max_x: i32,
    pub min_y: i32,
    pub max_y: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RunSummary {
    pub total_decisions: i32,
    pub total_cost_usd: f64,
    pub total_duration_seconds: i32,
    pub success_rate: f32,
    pub efficiency_score: f32,
    pub speed_score: f32,
    pub reliability_score: f32,
    pub cost_score: f32,
    pub autonomy_score: f32,
    pub overall_score: f32,
}
```

### Background Snapshot Task

`agent_server/src/telemetry/snapshot_task.rs`:

```rust
use super::TelemetryCollector;
use crate::mod_client::ModClient;
use crate::graph::Graph;
use std::sync::Arc;
use tokio::time::{interval, Duration};
use tracing::{error, info};

/// Start background task for periodic factory snapshots
pub async fn start_snapshot_task(
    telemetry: Arc<TelemetryCollector>,
    mod_client: Arc<ModClient>,
    graph: Arc<Graph>,
    interval_seconds: u64,
) {
    let mut ticker = interval(Duration::from_secs(interval_seconds));

    info!("Factory snapshot task started (interval: {}s)", interval_seconds);

    loop {
        ticker.tick().await;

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

        // Log snapshot
        if let Err(e) = telemetry
            .log_factory_snapshot(game_state.game_tick, &game_state, &graph_stats)
            .await
        {
            error!("Failed to log factory snapshot: {}", e);
        }
    }
}

async fn fetch_graph_stats(graph: &Graph) -> Result<GraphStats, anyhow::Error> {
    let node_count = graph.execute(
        neo4rs::query("MATCH (n) RETURN count(n) as count")
    ).await?.next().await?.unwrap().get::<i64>("count")? as usize;

    let relationship_count = graph.execute(
        neo4rs::query("MATCH ()-[r]->() RETURN count(r) as count")
    ).await?.next().await?.unwrap().get::<i64>("count")? as usize;

    let zone_count = graph.execute(
        neo4rs::query("MATCH (z:Zone) RETURN count(z) as count")
    ).await?.next().await?.unwrap().get::<i64>("count")? as usize;

    Ok(GraphStats {
        node_count,
        relationship_count,
        zone_count,
    })
}
```

### Integration into Agent Loop

`agent_server/src/main.rs`:

```rust
use telemetry::{TelemetryCollector, start_snapshot_task};

#[tokio::main]
async fn main() -> Result<(), anyhow::Error> {
    // ... existing setup ...

    // Initialize database
    let db = connect_database(&config.database.connection_string).await?;
    verify_schema(&db).await?;

    // Initialize telemetry
    let telemetry = Arc::new(TelemetryCollector::new(db).await);

    telemetry.start_run(
        env!("CARGO_PKG_VERSION"),
        "multi-agent-v3",
        "claude-sonnet-4.5",
        Some("test_scenario"),
        Some("Automate green science production"),
    ).await?;

    // Start factory snapshot background task
    tokio::spawn(start_snapshot_task(
        Arc::clone(&telemetry),
        Arc::clone(&mod_client),
        Arc::clone(&graph),
        config.evaluation.snapshot_interval_seconds,
    ));

    // Agent decision loop
    loop {
        // Agent makes decision
        let decision = overseer.decide(&game_state, &telemetry).await?;

        // Execute decision
        let result = executor.execute(&decision, &mod_client).await?;

        // Log to telemetry
        telemetry.log_decision(
            game_state.game_tick,
            &current_goal,
            &decision.llm_response,
            decision.tool_calls,
            result.tool_results,
            result.success,
            result.error.as_deref(),
        ).await?;
    }
}
```

---

## Testing

### Unit Tests

`agent_server/tests/test_telemetry.rs`:

```rust
#[test]
fn test_cost_calculation() {
    // Sonnet 4.5
    let cost = calculate_cost("claude-sonnet-4.5", 1_000_000, 1_000_000);
    assert_eq!(cost, 18.0);  // $3 + $15

    // Opus 4
    let cost = calculate_cost("claude-opus-4", 1_000_000, 1_000_000);
    assert_eq!(cost, 90.0);  // $15 + $75

    // Haiku 4
    let cost = calculate_cost("claude-haiku-4", 1_000_000, 1_000_000);
    assert_eq!(cost, 4.80);  // $0.80 + $4
}

#[tokio::test]
async fn test_decision_logging() {
    let db = connect_test_database().await;
    let telemetry = TelemetryCollector::new(db).await;

    telemetry.start_run("v0.1.0", "test", "claude-sonnet-4.5", None, None).await.unwrap();

    let goal = Goal {
        goal_type: "test_goal".to_string(),
        description: "Test description".to_string(),
        progress: 0.5,
        started_at: Utc::now(),
    };

    let llm_response = LLMResponse {
        model: "claude-sonnet-4.5".to_string(),
        prompt_tokens: 2340,
        completion_tokens: 580,
        total_tokens: 2920,
        latency_ms: 1250,
        reasoning: "Test reasoning".to_string(),
    };

    telemetry.log_decision(
        1000,
        &goal,
        &llm_response,
        vec![],
        vec![],
        true,
        None,
    ).await.unwrap();

    // Verify logged
    let count = telemetry.decision_count().await;
    assert_eq!(count, 1);
}
```

### Performance Test

```rust
#[tokio::test]
async fn test_logging_performance() {
    let db = connect_test_database().await;
    let telemetry = Arc::new(TelemetryCollector::new(db).await);

    let start = std::time::Instant::now();

    // Log 100 decisions
    for i in 0..100 {
        telemetry.log_decision(...).await.unwrap();
    }

    let duration = start.elapsed();
    let avg_latency = duration.as_millis() / 100;

    assert!(avg_latency < 10, "Average latency {}ms exceeds 10ms threshold", avg_latency);
}
```

---

## Definition of Done

- [ ] TelemetryCollector implemented
- [ ] Decision logging works
- [ ] Factory snapshot task works
- [ ] Cost calculation correct for all models
- [ ] Integrated into agent decision loop
- [ ] All unit tests pass
- [ ] Performance tests pass (< 10ms)
- [ ] Documentation complete
- [ ] Handles errors gracefully

---

## References

- [docs/evaluation/DATA_COLLECTION.md](../docs/evaluation/DATA_COLLECTION.md#telemetrycollector-implementation)
- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md)
