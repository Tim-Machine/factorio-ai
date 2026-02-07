# Story 6-6: TensorBoard Integration

## Overview
Integrate TensorBoard for visualizing agent performance, metrics, and comparative analysis.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 6-8 hours
**Depends On**: 6-5 (Multi-Dimensional Scoring)
**Blocks**: 6-7 (Analysis CLI Tools)

---

## Description

Implement TensorBoard logging infrastructure with 5 dashboards: Overview, Decision Analysis, Factory Performance, LLM Performance, and Multi-Dimensional Scores. Enable real-time metric visualization and multi-run comparison for tracking agent improvement over time.

### Why This Matters
- Visual feedback on agent performance
- Compare multiple runs side-by-side
- Track improvement trends over time
- Identify performance regressions quickly
- Standard ML/AI visualization tool

---

## Tasks

### Setup
- [ ] Add tensorboard-rs dependency
- [ ] Create logging directory structure
- [ ] Implement TensorBoard writer wrapper
- [ ] Configure flush frequency and buffering

### Dashboard 1: Overview
- [ ] Log success rate scalar
- [ ] Log goal completion time
- [ ] Log cost per goal
- [ ] Log actions per goal
- [ ] Log resource waste ratio

### Dashboard 2: Decision Analysis
- [ ] Log tool usage frequency (per tool)
- [ ] Log tool success rates
- [ ] Log tool latency histograms
- [ ] Log recent LLM reasoning (text)
- [ ] Log decision patterns

### Dashboard 3: Factory Performance
- [ ] Log production rates (per item)
- [ ] Log building counts (per type)
- [ ] Log efficiency metrics
- [ ] Log power metrics
- [ ] Generate factory heatmap images

### Dashboard 4: LLM Performance
- [ ] Log token usage scalars
- [ ] Log cost tracking
- [ ] Log context utilization
- [ ] Log token distribution histogram
- [ ] Log latency metrics

### Dashboard 5: Multi-Dimensional Scores
- [ ] Log 5 dimension scores
- [ ] Log composite score
- [ ] Log score breakdowns
- [ ] Generate radar chart images

### Integration
- [ ] Integrate into agent decision loop
- [ ] Add to background tasks
- [ ] Implement step counter
- [ ] Handle flush on shutdown

### Testing
- [ ] Test logging to TensorBoard
- [ ] Verify all dashboards populate
- [ ] Test multi-run comparison
- [ ] Performance test (logging overhead < 5ms)

---

## Acceptance Criteria

### Must Have
- ✅ TensorBoard logging infrastructure working
- ✅ All 5 dashboards implemented
- ✅ Metrics logged every decision
- ✅ Can compare multiple runs
- ✅ Logging overhead < 5ms

### Should Have
- ✅ Hierarchical tag structure
- ✅ Smooth noisy signals
- ✅ Add run metadata
- ✅ Descriptive run names

### Nice to Have
- ✅ Custom visualization plugins
- ✅ Embedded links to Grafana
- ✅ Automated screenshot capture
- ✅ Export to CSV/JSON

---

## Success Criteria

**Functional**:
- TensorBoard displays all metrics
- Dashboards update in real-time
- Multi-run comparison works
- Data persists across restarts

**Quality**:
- Clean tag hierarchy
- Well-organized dashboards
- Good documentation
- Easy to add new metrics

**Performance**:
- Logging overhead < 5ms per decision
- No blocking of agent loop
- Efficient disk usage
- Fast dashboard loading

---

## Implementation Guide

### Dependencies

`agent_server/Cargo.toml`:

```toml
[dependencies]
tensorboard-rs = "0.7"
image = "0.24"  # For generating heatmaps
plotters = "0.3"  # For generating charts
```

### TensorBoard Logger

`agent_server/src/tensorboard/mod.rs`:

```rust
use tensorboard_rs::summary_writer::SummaryWriter;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use tokio::sync::Mutex;
use chrono::Utc;

pub struct TensorBoardLogger {
    writer: Arc<Mutex<SummaryWriter>>,
    run_id: String,
    global_step: Arc<Mutex<u64>>,
    log_dir: PathBuf,
}

impl TensorBoardLogger {
    pub fn new(log_dir: &Path, run_id: &str, run_name: &str) -> Result<Self, anyhow::Error> {
        // Create run directory with descriptive name
        let run_path = log_dir.join(format!("{}_{}", run_name, run_id));
        std::fs::create_dir_all(&run_path)?;

        let writer = SummaryWriter::new(&run_path)?;

        Ok(Self {
            writer: Arc::new(Mutex::new(writer)),
            run_id: run_id.to_string(),
            global_step: Arc::new(Mutex::new(0)),
            log_dir: run_path,
        })
    }

    /// Log a scalar value
    pub async fn log_scalar(&self, tag: &str, value: f32) {
        let step = *self.global_step.lock().await;
        let mut writer = self.writer.lock().await;
        writer.add_scalar(tag, value, step);
    }

    /// Log multiple scalars at once
    pub async fn log_scalars(&self, scalars: Vec<(&str, f32)>) {
        let step = *self.global_step.lock().await;
        let mut writer = self.writer.lock().await;
        for (tag, value) in scalars {
            writer.add_scalar(tag, value, step);
        }
    }

    /// Log a histogram
    pub async fn log_histogram(&self, tag: &str, values: Vec<f32>) {
        let step = *self.global_step.lock().await;
        let mut writer = self.writer.lock().await;
        writer.add_histogram(tag, values, step);
    }

    /// Log text
    pub async fn log_text(&self, tag: &str, text: &str) {
        let step = *self.global_step.lock().await;
        let mut writer = self.writer.lock().await;
        writer.add_text(tag, text, step);
    }

    /// Log an image
    pub async fn log_image(&self, tag: &str, image: Vec<u8>, width: u32, height: u32) {
        let step = *self.global_step.lock().await;
        let mut writer = self.writer.lock().await;
        writer.add_image(tag, image, width, height, step);
    }

    /// Increment step counter
    pub async fn step(&self) {
        let mut step = self.global_step.lock().await;
        *step += 1;
    }

    /// Get current step
    pub async fn current_step(&self) -> u64 {
        *self.global_step.lock().await
    }

    /// Flush to disk
    pub async fn flush(&self) {
        let mut writer = self.writer.lock().await;
        writer.flush();
    }
}
```

### Dashboard 1: Overview

`agent_server/src/tensorboard/overview.rs`:

```rust
use super::TensorBoardLogger;
use crate::scoring::AgentMetrics;

pub async fn log_overview_metrics(
    tensorboard: &TensorBoardLogger,
    metrics: &AgentMetrics,
) {
    // Success rate
    let success_rate = if metrics.tool_calls_total > 0 {
        metrics.tool_calls_successful as f32 / metrics.tool_calls_total as f32 * 100.0
    } else {
        100.0
    };

    // Cost per goal
    let cost_per_goal = if metrics.goals_completed > 0 {
        metrics.total_cost_usd / metrics.goals_completed as f32
    } else {
        0.0
    };

    // Actions per goal
    let actions_per_goal = if metrics.goals_completed > 0 {
        metrics.decisions_made as f32 / metrics.goals_completed as f32
    } else {
        0.0
    };

    // Resource waste
    let waste_ratio = if metrics.buildings_placed > 0 {
        metrics.buildings_deconstructed as f32 / metrics.buildings_placed as f32
    } else {
        0.0
    };

    // Goal completion time (average)
    let avg_goal_time = if !metrics.goal_completion_times.is_empty() {
        metrics.goal_completion_times.iter().sum::<f32>() / metrics.goal_completion_times.len() as f32
    } else {
        0.0
    };

    tensorboard.log_scalars(vec![
        ("overview/success_rate", success_rate),
        ("overview/goal_completion_seconds", avg_goal_time),
        ("overview/cost_per_goal_usd", cost_per_goal),
        ("overview/actions_per_goal", actions_per_goal),
        ("overview/resource_waste_ratio", waste_ratio),
    ]).await;
}
```

### Dashboard 2: Decision Analysis

`agent_server/src/tensorboard/decisions.rs`:

```rust
use super::TensorBoardLogger;
use std::collections::HashMap;

pub async fn log_decision_metrics(
    tensorboard: &TensorBoardLogger,
    tool_usage: &HashMap<String, usize>,
    tool_success_rates: &HashMap<String, f32>,
    tool_latencies: &HashMap<String, Vec<f32>>,
    recent_reasoning: &[String],
) {
    // Tool usage frequency
    for (tool, count) in tool_usage {
        tensorboard.log_scalar(
            &format!("decisions/tool_usage/{}", tool),
            *count as f32,
        ).await;
    }

    // Tool success rates
    for (tool, rate) in tool_success_rates {
        tensorboard.log_scalar(
            &format!("decisions/tool_success_rate/{}", tool),
            *rate,
        ).await;
    }

    // Tool latency histograms
    for (tool, latencies) in tool_latencies {
        if !latencies.is_empty() {
            tensorboard.log_histogram(
                &format!("decisions/latency/{}", tool),
                latencies.clone(),
            ).await;
        }
    }

    // Recent reasoning (last 5)
    let reasoning_text = recent_reasoning.join("\n\n---\n\n");
    tensorboard.log_text("decisions/recent_reasoning", &reasoning_text).await;
}
```

### Dashboard 3: Factory Performance

`agent_server/src/tensorboard/factory.rs`:

```rust
use super::TensorBoardLogger;
use crate::mod_client::GameState;
use std::collections::HashMap;

pub async fn log_factory_metrics(
    tensorboard: &TensorBoardLogger,
    game_state: &GameState,
) {
    // Production rates
    for (item, rate) in &game_state.production_rates {
        tensorboard.log_scalar(
            &format!("factory/production/{}", item),
            *rate,
        ).await;
    }

    // Building counts
    let building_counts = count_buildings_by_type(&game_state.buildings);
    for (building_type, count) in building_counts {
        tensorboard.log_scalar(
            &format!("factory/buildings/{}", building_type),
            count as f32,
        ).await;
    }

    // Efficiency metrics
    tensorboard.log_scalars(vec![
        ("factory/efficiency/avg_building", game_state.avg_building_efficiency),
        ("factory/efficiency/power_satisfaction", game_state.power_satisfaction),
        ("factory/efficiency/bottleneck_count", game_state.bottleneck_count as f32),
    ]).await;

    // Power metrics
    tensorboard.log_scalars(vec![
        ("factory/power/production_kw", game_state.power_production),
        ("factory/power/consumption_kw", game_state.power_consumption),
    ]).await;
}

fn count_buildings_by_type(buildings: &[Building]) -> HashMap<String, usize> {
    let mut counts = HashMap::new();
    for building in buildings {
        *counts.entry(building.name.clone()).or_insert(0) += 1;
    }
    counts
}

// Generate and log factory heatmap
pub async fn log_factory_heatmap(
    tensorboard: &TensorBoardLogger,
    game_state: &GameState,
) {
    if let Ok(heatmap) = generate_building_heatmap(game_state) {
        tensorboard.log_image(
            "factory/building_heatmap",
            heatmap.data,
            heatmap.width,
            heatmap.height,
        ).await;
    }
}

struct HeatmapImage {
    data: Vec<u8>,
    width: u32,
    height: u32,
}

fn generate_building_heatmap(game_state: &GameState) -> Result<HeatmapImage, anyhow::Error> {
    // TODO: Implement heatmap generation
    // For now, placeholder
    Ok(HeatmapImage {
        data: vec![],
        width: 256,
        height: 256,
    })
}
```

### Dashboard 4: LLM Performance

`agent_server/src/tensorboard/llm.rs`:

```rust
use super::TensorBoardLogger;

pub async fn log_llm_metrics(
    tensorboard: &TensorBoardLogger,
    total_tokens: usize,
    decisions_made: usize,
    total_cost: f32,
    run_duration_hours: f32,
    token_distribution: Vec<f32>,
    latencies: Vec<f32>,
) {
    // Token usage
    let tokens_per_decision = if decisions_made > 0 {
        total_tokens as f32 / decisions_made as f32
    } else {
        0.0
    };

    let avg_prompt_tokens = tokens_per_decision * 0.8; // Assume 80% prompt
    let avg_completion_tokens = tokens_per_decision * 0.2; // 20% completion

    tensorboard.log_scalars(vec![
        ("llm/tokens_per_decision", tokens_per_decision),
        ("llm/prompt_tokens", avg_prompt_tokens),
        ("llm/completion_tokens", avg_completion_tokens),
    ]).await;

    // Cost tracking
    let cost_per_decision = if decisions_made > 0 {
        total_cost / decisions_made as f32
    } else {
        0.0
    };

    let cost_per_hour = if run_duration_hours > 0.0 {
        total_cost / run_duration_hours
    } else {
        0.0
    };

    tensorboard.log_scalars(vec![
        ("llm/cost_per_decision_usd", cost_per_decision),
        ("llm/cumulative_cost_usd", total_cost),
        ("llm/cost_per_hour_usd", cost_per_hour),
    ]).await;

    // Context utilization
    const MAX_CONTEXT: f32 = 200_000.0; // Claude Sonnet 4.5
    let utilization = avg_prompt_tokens / MAX_CONTEXT;
    tensorboard.log_scalar("llm/context_utilization", utilization).await;

    // Token distribution histogram
    if !token_distribution.is_empty() {
        tensorboard.log_histogram("llm/token_distribution", token_distribution).await;
    }

    // Latency metrics
    if !latencies.is_empty() {
        let avg_latency = latencies.iter().sum::<f32>() / latencies.len() as f32;
        let mut sorted = latencies.clone();
        sorted.sort_by(|a, b| a.partial_cmp(b).unwrap());
        let p95 = sorted[(sorted.len() as f32 * 0.95) as usize];
        let p99 = sorted[(sorted.len() as f32 * 0.99) as usize];

        tensorboard.log_scalars(vec![
            ("llm/latency_ms", avg_latency),
            ("llm/latency_p95_ms", p95),
            ("llm/latency_p99_ms", p99),
        ]).await;
    }
}
```

### Dashboard 5: Multi-Dimensional Scores

`agent_server/src/tensorboard/scores.rs`:

```rust
use super::TensorBoardLogger;
use crate::scoring::AgentQualityScore;

pub async fn log_scores(
    tensorboard: &TensorBoardLogger,
    scores: &AgentQualityScore,
) {
    // Individual dimension scores
    tensorboard.log_scalars(vec![
        ("score/efficiency", scores.efficiency_score),
        ("score/speed", scores.speed_score),
        ("score/reliability", scores.reliability_score),
        ("score/cost", scores.cost_score),
        ("score/autonomy", scores.autonomy_score),
    ]).await;

    // Overall composite score
    tensorboard.log_scalar("score/overall", scores.overall_score).await;
}

// Generate radar chart for scores
pub async fn log_score_radar_chart(
    tensorboard: &TensorBoardLogger,
    scores: &AgentQualityScore,
) {
    if let Ok(radar_image) = generate_radar_chart(scores) {
        tensorboard.log_image(
            "score/radar_chart",
            radar_image.data,
            radar_image.width,
            radar_image.height,
        ).await;
    }
}

struct RadarImage {
    data: Vec<u8>,
    width: u32,
    height: u32,
}

fn generate_radar_chart(scores: &AgentQualityScore) -> Result<RadarImage, anyhow::Error> {
    // TODO: Implement radar chart generation using plotters crate
    // For now, placeholder
    Ok(RadarImage {
        data: vec![],
        width: 512,
        height: 512,
    })
}
```

### Integration into Agent Loop

`agent_server/src/main.rs`:

```rust
use tensorboard::TensorBoardLogger;

#[tokio::main]
async fn main() -> Result<(), anyhow::Error> {
    // ... existing setup ...

    // Initialize TensorBoard logger
    let run_name = format!(
        "v{}_{}_{}",
        env!("CARGO_PKG_VERSION"),
        "multi_agent",
        Utc::now().format("%Y%m%d_%H%M")
    );

    let tensorboard = Arc::new(
        TensorBoardLogger::new(
            Path::new("tensorboard_logs"),
            &telemetry.run_id().to_string(),
            &run_name,
        )?
    );

    // Start background task for periodic logging
    tokio::spawn(periodic_tensorboard_logging(
        Arc::clone(&tensorboard),
        Arc::clone(&db),
        telemetry.run_id(),
    ));

    // Agent decision loop
    loop {
        // Agent makes decision
        let decision = agent.decide(&game_state).await?;

        // Execute decision
        let result = execute_decision(&mod_client, &decision).await?;

        // Log to telemetry
        telemetry.log_decision(...).await?;

        // Increment TensorBoard step
        tensorboard.step().await;

        // Flush every 10 decisions
        let step = tensorboard.current_step().await;
        if step % 10 == 0 {
            tensorboard.flush().await;
        }
    }
}

async fn periodic_tensorboard_logging(
    tensorboard: Arc<TensorBoardLogger>,
    db: Arc<Client>,
    run_id: Uuid,
) {
    let mut interval = tokio::time::interval(Duration::from_secs(60));

    loop {
        interval.tick().await;

        // Aggregate metrics
        match scoring::metrics::aggregate_metrics(&db, run_id).await {
            Ok(metrics) => {
                // Log to all dashboards
                tensorboard::overview::log_overview_metrics(&tensorboard, &metrics).await;
                // ... log to other dashboards ...

                tensorboard.flush().await;
            }
            Err(e) => {
                error!("Failed to aggregate metrics for TensorBoard: {}", e);
            }
        }
    }
}
```

### Run Naming Convention

```rust
fn generate_run_name(agent_version: &str, description: &str) -> String {
    format!(
        "v{}_{}_{}",
        agent_version,
        description.replace(' ', "_"),
        Utc::now().format("%Y%m%d_%H%M")
    )
}

// Examples:
// "v0.5.2_baseline_20260206_1030"
// "v0.5.3_optimized_prompts_20260206_1400"
// "v0.6.0_multi_agent_20260207_0915"
```

---

## Testing

### Unit Tests

`agent_server/tests/test_tensorboard.rs`:

```rust
#[tokio::test]
async fn test_tensorboard_logging() {
    let temp_dir = tempfile::tempdir().unwrap();
    let tensorboard = TensorBoardLogger::new(
        temp_dir.path(),
        "test_run_id",
        "test_run",
    ).unwrap();

    // Log some scalars
    tensorboard.log_scalar("test/metric1", 42.0).await;
    tensorboard.log_scalar("test/metric2", 3.14).await;
    tensorboard.step().await;

    tensorboard.log_scalar("test/metric1", 43.0).await;
    tensorboard.step().await;

    tensorboard.flush().await;

    // Verify log directory exists
    let log_dir = temp_dir.path().join("test_run_test_run_id");
    assert!(log_dir.exists());

    // Verify events file exists
    let files: Vec<_> = std::fs::read_dir(&log_dir)
        .unwrap()
        .filter_map(|e| e.ok())
        .collect();
    assert!(!files.is_empty(), "Should have created events file");
}

#[tokio::test]
async fn test_logging_overhead() {
    let temp_dir = tempfile::tempdir().unwrap();
    let tensorboard = TensorBoardLogger::new(
        temp_dir.path(),
        "perf_test",
        "performance",
    ).unwrap();

    let start = std::time::Instant::now();

    // Log 100 scalars
    for i in 0..100 {
        tensorboard.log_scalar("test/value", i as f32).await;
        tensorboard.step().await;
    }

    let elapsed = start.elapsed();
    let avg_latency = elapsed.as_millis() / 100;

    assert!(avg_latency < 5, "Logging overhead too high: {}ms", avg_latency);
}

#[tokio::test]
async fn test_multiple_dashboards() {
    let temp_dir = tempfile::tempdir().unwrap();
    let tensorboard = TensorBoardLogger::new(
        temp_dir.path(),
        "dashboard_test",
        "dashboards",
    ).unwrap();

    // Log to different dashboards
    tensorboard.log_scalar("overview/success_rate", 95.0).await;
    tensorboard.log_scalar("decisions/tool_usage/place_entity", 10.0).await;
    tensorboard.log_scalar("factory/production/iron_plate", 25.5).await;
    tensorboard.log_scalar("llm/tokens_per_decision", 2500.0).await;
    tensorboard.log_scalar("score/overall", 87.3).await;

    tensorboard.flush().await;

    // Verify all tags were logged
    // (In real implementation, would parse events file)
}
```

### Integration Test

```rust
#[tokio::test]
async fn test_full_logging_pipeline() {
    let db = connect_test_database().await;
    let temp_dir = tempfile::tempdir().unwrap();

    let tensorboard = Arc::new(TensorBoardLogger::new(
        temp_dir.path(),
        "integration_test",
        "pipeline",
    ).unwrap());

    let run_id = Uuid::new_v4();

    // Simulate some agent activity
    for i in 0..10 {
        // Insert test data
        db.execute(
            "INSERT INTO llm_decisions (
                time, run_id, game_tick, decision_number,
                model, prompt_tokens, completion_tokens, total_tokens, cost_usd, latency_ms,
                success, agent_version, prompt_version
            ) VALUES (NOW(), $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)",
            &[
                &run_id,
                &(i * 100i64),
                &(i as i32),
                &"claude-sonnet-4.5",
                &2000i32,
                &500i32,
                &2500i32,
                &0.0075,
                &1200i32,
                &true,
                &"v0.1.0",
                &"test",
            ],
        ).await.unwrap();

        tensorboard.step().await;
    }

    // Aggregate and log metrics
    let metrics = scoring::metrics::aggregate_metrics(&db, run_id).await.unwrap();
    tensorboard::overview::log_overview_metrics(&tensorboard, &metrics).await;

    tensorboard.flush().await;

    // Verify data was logged
    let log_dir = temp_dir.path().join("pipeline_integration_test");
    assert!(log_dir.exists());
}
```

---

## Definition of Done

- [ ] TensorBoard logging infrastructure implemented
- [ ] All 5 dashboards working
- [ ] Metrics logged on every decision
- [ ] Background task for periodic aggregation
- [ ] Multi-run comparison tested
- [ ] Logging overhead < 5ms per decision
- [ ] All unit tests pass
- [ ] Integration test passes
- [ ] Documentation complete
- [ ] Can launch TensorBoard and view data

---

## Usage

### Launching TensorBoard

```bash
# Start TensorBoard server
tensorboard --logdir=tensorboard_logs --port=6006

# Open in browser
http://localhost:6006
```

### Comparing Runs

In TensorBoard UI:
1. Left sidebar → Select multiple runs
2. Charts automatically overlay
3. Use smoothing slider to reduce noise

### Example Run Names

```
tensorboard_logs/
├── v0.5.2_baseline_20260206_1030_a1b2c3d4-...
├── v0.5.3_optimized_prompts_20260206_1400_e5f6g7h8-...
└── v0.6.0_multi_agent_20260207_0915_i9j0k1l2-...
```

---

## Notes

### Storage Estimates

Per run (8-hour test):
- Events file: ~50MB (with all dashboards)
- Heatmap images: ~5MB
- Total: ~55MB per run

With 100 test runs: ~5.5GB

### Tag Hierarchy

Good tag structure:
```
overview/
  success_rate
  goal_completion_seconds
  cost_per_goal_usd

decisions/
  tool_usage/
    place_entity
    scan_area
  tool_success_rate/
    place_entity

factory/
  production/
    iron_plate
  buildings/
    assembler

llm/
  tokens_per_decision
  cost_per_decision_usd

score/
  efficiency
  speed
  overall
```

### Performance Tips

1. Batch scalar writes using `log_scalars()`
2. Flush every 10 decisions, not every decision
3. Use async logging (non-blocking)
4. Downsample high-frequency metrics

---

## References

- [docs/evaluation/TENSORBOARD_INTEGRATION.md](../docs/evaluation/TENSORBOARD_INTEGRATION.md)
- [TensorBoard Documentation](https://www.tensorflow.org/tensorboard)
- [tensorboard-rs crate](https://docs.rs/tensorboard-rs/)
