# TensorBoard Integration

## Overview

This document details TensorBoard integration for visualizing agent performance, training progress, and comparative analysis.

---

## Table of Contents

1. [Why TensorBoard?](#why-tensorboard)
2. [Setup](#setup)
3. [Logging Infrastructure](#logging-infrastructure)
4. [Dashboard 1: Overview](#dashboard-1-overview)
5. [Dashboard 2: Decision Analysis](#dashboard-2-decision-analysis)
6. [Dashboard 3: Factory Performance](#dashboard-3-factory-performance)
7. [Dashboard 4: LLM Performance](#dashboard-4-llm-performance)
8. [Dashboard 5: Multi-Dimensional Scores](#dashboard-5-multi-dimensional-scores)
9. [Comparative Analysis](#comparative-analysis)
10. [Advanced Visualizations](#advanced-visualizations)

---

## Why TensorBoard?

### Strengths

- ✅ **Designed for ML/AI** - Built for tracking training runs, perfect for LLM agents
- ✅ **Time-series plotting** - Excellent line charts, smoothing, outlier detection
- ✅ **Comparison tools** - Overlay multiple runs easily
- ✅ **Scalars, histograms, images, text** - Rich data types
- ✅ **Familiar** - Widely used in ML community
- ✅ **Free and open-source**

### Limitations

- ❌ **Not real-time** - Better for post-run analysis than live monitoring
- ❌ **Limited dashboarding** - Can't customize layout much
- ❌ **File-based storage** - Not integrated with TimescaleDB

### Alternative: Grafana

For **real-time monitoring** during development, use Grafana:
- Native TimescaleDB integration
- Real-time updates
- Customizable dashboards
- Alerting

**Recommended Approach**: Use **both**
- **Grafana** for real-time monitoring during development
- **TensorBoard** for post-run analysis and comparisons

---

## Setup

### Installation

```bash
# Install TensorBoard
pip install tensorboard

# Install Rust TensorBoard writer
cd agent_server
cargo add tensorboard-rs
```

### Rust Dependencies

```toml
# Cargo.toml
[dependencies]
tensorboard-rs = "0.7"
tokio = { version = "1.35", features = ["full"] }
```

### Directory Structure

```
factorio-ai/
├── tensorboard_logs/
│   ├── run_2026-02-06_10-30/
│   │   ├── events.out.tfevents...
│   │   └── metadata.json
│   ├── run_2026-02-06_14-00/
│   └── run_2026-02-07_09-15/
└── agent_server/
```

### Launch TensorBoard

```bash
# Start TensorBoard web server
tensorboard --logdir=tensorboard_logs --port=6006

# Open in browser
http://localhost:6006
```

---

## Logging Infrastructure

### TensorBoard Writer Wrapper

```rust
use tensorboard_rs::summary_writer::SummaryWriter;
use std::path::Path;
use chrono::Utc;

pub struct TensorBoardLogger {
    writer: SummaryWriter,
    run_id: String,
    global_step: u64,
}

impl TensorBoardLogger {
    pub fn new(log_dir: &Path, run_id: &str) -> Result<Self> {
        let run_path = log_dir.join(format!("run_{}", run_id));
        std::fs::create_dir_all(&run_path)?;

        let writer = SummaryWriter::new(&run_path)?;

        Ok(Self {
            writer,
            run_id: run_id.to_string(),
            global_step: 0,
        })
    }

    /// Log a scalar value
    pub fn log_scalar(&mut self, tag: &str, value: f32) {
        self.writer.add_scalar(tag, value, self.global_step);
    }

    /// Log multiple scalars at once
    pub fn log_scalars(&mut self, scalars: Vec<(&str, f32)>) {
        for (tag, value) in scalars {
            self.log_scalar(tag, value);
        }
    }

    /// Log a histogram (distribution of values)
    pub fn log_histogram(&mut self, tag: &str, values: Vec<f32>) {
        self.writer.add_histogram(tag, values, self.global_step);
    }

    /// Log text (LLM reasoning, errors)
    pub fn log_text(&mut self, tag: &str, text: &str) {
        self.writer.add_text(tag, text, self.global_step);
    }

    /// Log an image (factory heatmap, visualization)
    pub fn log_image(&mut self, tag: &str, image: Vec<u8>, width: u32, height: u32) {
        self.writer.add_image(tag, image, width, height, self.global_step);
    }

    /// Increment step counter (call after each decision)
    pub fn step(&mut self) {
        self.global_step += 1;
    }

    /// Flush to disk
    pub fn flush(&mut self) {
        self.writer.flush();
    }
}
```

### Integration with Agent Loop

```rust
pub async fn agent_main_loop(
    mod_client: Arc<ModClient>,
    telemetry: Arc<TelemetryCollector>,
) -> Result<()> {
    let mut tensorboard = TensorBoardLogger::new(
        Path::new("tensorboard_logs"),
        &telemetry.run_id().to_string(),
    )?;

    loop {
        // Agent makes decision
        let decision = agent.decide(&game_state).await?;

        // Execute decision
        let result = execute_decision(&mod_client, &decision).await?;

        // Log to TensorBoard
        tensorboard.log_scalars(vec![
            ("overview/success_rate", calculate_success_rate()),
            ("overview/cost_per_goal", calculate_cost_per_goal()),
            ("llm/tokens_per_decision", decision.tokens as f32),
            ("llm/latency_ms", decision.latency_ms as f32),
        ]);

        tensorboard.step();

        // Flush every 10 decisions
        if tensorboard.global_step % 10 == 0 {
            tensorboard.flush();
        }
    }
}
```

---

## Dashboard 1: Overview

### Purpose

High-level metrics for quick assessment of agent health.

### Scalars

#### 1. Success Rate

```rust
// Log success rate (rolling average over last 100 decisions)
let success_rate = calculate_rolling_success_rate(window=100);
tensorboard.log_scalar("overview/success_rate", success_rate);
```

**Chart**: Line chart, 0-100%

**Interpretation**:
- **> 85%**: Healthy agent
- **70-85%**: Acceptable, room for improvement
- **< 70%**: Agent struggling, investigate

#### 2. Completion Time

```rust
// When goal completes, log duration
tensorboard.log_scalar("overview/goal_completion_seconds", goal_duration);
```

**Chart**: Line chart with smoothing

**Interpretation**: Trending down = agent getting faster

#### 3. Cost Per Goal

```rust
// Cumulative cost / goals completed
let cost_per_goal = cumulative_cost / goals_completed;
tensorboard.log_scalar("overview/cost_per_goal_usd", cost_per_goal);
```

**Chart**: Line chart

**Interpretation**: Trending down = agent becoming more efficient

#### 4. Actions Per Goal

```rust
let actions_per_goal = total_actions / goals_completed;
tensorboard.log_scalar("overview/actions_per_goal", actions_per_goal);
```

**Chart**: Line chart

**Interpretation**: Fewer actions = more efficient planning

#### 5. Resource Waste

```rust
let waste_ratio = buildings_deconstructed / buildings_placed;
tensorboard.log_scalar("overview/resource_waste_ratio", waste_ratio);
```

**Chart**: Line chart, 0-1 scale

**Interpretation**: Lower = less wasted effort

---

## Dashboard 2: Decision Analysis

### Purpose

Understand how agent makes decisions and uses tools.

### Scalars: Tool Usage

```rust
// Count tool calls per type
let tool_counts = count_tool_usage(last_100_decisions);

for (tool_name, count) in tool_counts {
    tensorboard.log_scalar(
        &format!("decisions/tool_usage/{}", tool_name),
        count as f32,
    );
}
```

**Tools to track**:
- `place_entity`
- `mine_entity`
- `move_to`
- `scan_area`
- `get_production_stats`
- `find_nearest_resource`
- ... (all tools)

**Chart**: Multiple line charts, one per tool

**Interpretation**: Understand agent behavior patterns

### Scalars: Tool Success Rate

```rust
let success_rates = calculate_tool_success_rates();

for (tool_name, rate) in success_rates {
    tensorboard.log_scalar(
        &format!("decisions/tool_success_rate/{}", tool_name),
        rate,
    );
}
```

**Chart**: Line charts, 0-100%

**Interpretation**: Identify problematic tools

### Histograms: Tool Latency

```rust
// Collect latencies for each tool type
let place_entity_latencies: Vec<f32> = get_latencies("place_entity");

tensorboard.log_histogram("decisions/latency/place_entity", place_entity_latencies);
```

**Chart**: Histogram showing distribution

**Interpretation**: Identify slow tools

### Text: Recent Reasoning

```rust
// Log last 5 LLM reasoning strings
let recent_reasoning = get_recent_reasoning(limit=5);

tensorboard.log_text(
    "decisions/recent_reasoning",
    &recent_reasoning.join("\n\n---\n\n"),
);
```

**View**: Text log viewer

**Interpretation**: Understand agent's thought process

---

## Dashboard 3: Factory Performance

### Purpose

Track factory metrics (production, buildings, efficiency).

### Scalars: Production Rates

```rust
// Log production rates for key items
let production_rates = get_production_rates();

tensorboard.log_scalars(vec![
    ("factory/production/iron_plate", production_rates["iron-plate"]),
    ("factory/production/copper_plate", production_rates["copper-plate"]),
    ("factory/production/iron_gear", production_rates["iron-gear-wheel"]),
    ("factory/production/green_science", production_rates["automation-science-pack"]),
]);
```

**Chart**: Multi-line chart showing all items

**Interpretation**: Track factory growth over time

### Scalars: Building Counts

```rust
let building_counts = get_building_counts();

tensorboard.log_scalars(vec![
    ("factory/buildings/total", building_counts.total as f32),
    ("factory/buildings/miners", building_counts.miners as f32),
    ("factory/buildings/furnaces", building_counts.furnaces as f32),
    ("factory/buildings/assemblers", building_counts.assemblers as f32),
]);
```

**Chart**: Stacked area chart

**Interpretation**: Factory expansion rate

### Scalars: Efficiency

```rust
tensorboard.log_scalars(vec![
    ("factory/efficiency/avg_building", avg_building_efficiency),
    ("factory/efficiency/power_satisfaction", power_satisfaction),
    ("factory/efficiency/bottleneck_count", bottleneck_count as f32),
]);
```

**Chart**: Line charts

**Interpretation**: Factory health

### Images: Building Heatmap

```rust
// Generate 2D heatmap of building density
let heatmap = generate_building_heatmap(&game_state);

tensorboard.log_image(
    "factory/building_heatmap",
    heatmap.to_bytes(),
    heatmap.width,
    heatmap.height,
);
```

**View**: Image viewer with slider

**Interpretation**: Visualize factory layout over time

---

## Dashboard 4: LLM Performance

### Purpose

Track LLM usage, costs, and efficiency.

### Scalars: Token Usage

```rust
tensorboard.log_scalars(vec![
    ("llm/tokens_per_decision", avg_tokens_per_decision),
    ("llm/prompt_tokens", avg_prompt_tokens),
    ("llm/completion_tokens", avg_completion_tokens),
]);
```

**Chart**: Line charts

**Interpretation**: Token usage trends

### Scalars: Cost Tracking

```rust
tensorboard.log_scalars(vec![
    ("llm/cost_per_decision_usd", cost_per_decision),
    ("llm/cumulative_cost_usd", cumulative_cost),
    ("llm/cost_per_hour_usd", cost_per_hour),
]);
```

**Chart**: Line charts with cost $ on Y-axis

**Interpretation**: Cost tracking over time

### Scalars: Context Window Utilization

```rust
// Claude Sonnet 4.5 has 200k context
let utilization = avg_prompt_tokens / 200_000.0;

tensorboard.log_scalar("llm/context_utilization", utilization);
```

**Chart**: Line chart, 0-1 scale

**Interpretation**: Risk of context truncation

### Histograms: Token Distribution

```rust
// Collect all token counts
let token_counts: Vec<f32> = get_all_token_counts();

tensorboard.log_histogram("llm/token_distribution", token_counts);
```

**Chart**: Histogram

**Interpretation**: Understand token usage patterns

### Scalars: Latency

```rust
tensorboard.log_scalars(vec![
    ("llm/latency_ms", avg_llm_latency),
    ("llm/latency_p95_ms", p95_llm_latency),
    ("llm/latency_p99_ms", p99_llm_latency),
]);
```

**Chart**: Line charts

**Interpretation**: API performance

---

## Dashboard 5: Multi-Dimensional Scores

### Purpose

Track agent quality across 5 dimensions.

### Scalars: Individual Dimensions

```rust
let scores = calculate_scores(&metrics);

tensorboard.log_scalars(vec![
    ("score/efficiency", scores.efficiency_score),
    ("score/speed", scores.speed_score),
    ("score/reliability", scores.reliability_score),
    ("score/cost", scores.cost_score),
    ("score/autonomy", scores.autonomy_score),
]);
```

**Chart**: 5 separate line charts

**Interpretation**: Track improvement in each dimension

### Scalars: Overall Score

```rust
tensorboard.log_scalar("score/overall", scores.overall_score);
```

**Chart**: Line chart with thick line

**Interpretation**: Overall agent quality trending up/down

### Radar Chart (Custom)

While TensorBoard doesn't support radar charts natively, you can:

1. **Export scores** to JSON
2. **Generate radar chart image** using Python (matplotlib)
3. **Log image** to TensorBoard

```python
# generate_radar_chart.py
import matplotlib.pyplot as plt
import numpy as np
import json

def generate_radar_chart(scores_dict):
    categories = ['Efficiency', 'Speed', 'Reliability', 'Cost', 'Autonomy']
    values = [
        scores_dict['efficiency'],
        scores_dict['speed'],
        scores_dict['reliability'],
        scores_dict['cost'],
        scores_dict['autonomy'],
    ]

    # Radar chart
    angles = np.linspace(0, 2 * np.pi, len(categories), endpoint=False).tolist()
    values += values[:1]  # Complete the circle
    angles += angles[:1]

    fig, ax = plt.subplots(figsize=(6, 6), subplot_kw=dict(projection='polar'))
    ax.plot(angles, values, 'o-', linewidth=2)
    ax.fill(angles, values, alpha=0.25)
    ax.set_xticks(angles[:-1])
    ax.set_xticklabels(categories)
    ax.set_ylim(0, 100)

    plt.savefig('radar_chart.png')
    plt.close()

# Load scores from JSON, generate chart, log to TensorBoard
```

---

## Comparative Analysis

### Purpose

Compare multiple agent runs side-by-side.

### TensorBoard Run Selection

TensorBoard allows selecting multiple runs:

```bash
tensorboard --logdir=tensorboard_logs
```

In UI:
1. Left sidebar → Select runs to compare
2. All charts now overlay selected runs

### Naming Convention

Use descriptive run names:

```rust
// Format: version_description_timestamp
let run_name = format!(
    "v{}_{}_{}",
    agent_version,
    description,
    Utc::now().format("%Y%m%d_%H%M")
);

// Examples:
// "v0.5.2_baseline_20260206_1030"
// "v0.5.3_optimized_prompts_20260206_1400"
// "v0.6.0_multi_agent_20260207_0915"
```

### Comparison Workflow

1. **Baseline Run**: Establish baseline (e.g., v0.5.2)
2. **Experimental Run**: Test changes (e.g., v0.5.3 with new prompts)
3. **Compare in TensorBoard**:
   - Select both runs
   - View overlaid charts
   - Identify improvements/regressions

**Example Comparison**:

```
Efficiency Score:
  v0.5.2 (baseline):    ████████████████░░░░ 82
  v0.5.3 (optimized):   ██████████████████░░ 90 (+8)

Speed Score:
  v0.5.2 (baseline):    ████████████░░░░░░░░ 65
  v0.5.3 (optimized):   ███████████████░░░░░ 75 (+10)

Overall Score:
  v0.5.2 (baseline):    ████████████████░░░░ 78.6
  v0.5.3 (optimized):   ██████████████████░░ 87.2 (+8.6)
```

---

## Advanced Visualizations

### Custom Plugins

TensorBoard supports custom plugins for specialized visualizations.

#### 1. Factory Timeline Plugin

**Purpose**: Visualize factory layout evolution over time

**Implementation**:
1. Capture factory layout snapshots (PNG images)
2. Log as images to TensorBoard
3. Use image slider to see evolution

```rust
// Every 5 minutes, capture factory visualization
if game_tick % (60 * 5 * 60) == 0 {  // 5 minutes
    let factory_image = render_factory_to_image(&game_state);
    tensorboard.log_image("factory/layout", factory_image, width, height);
}
```

#### 2. Decision Tree Visualization

**Purpose**: Show decision-making flow

**Implementation**:
1. Log tool call sequences as text
2. Visualize as flow diagram (external tool)
3. Import back as image

### Embedding Links

TensorBoard text supports markdown, so you can embed links:

```rust
let metadata = format!(
    "## Run Metadata\n\
     - Run ID: {}\n\
     - Agent Version: {}\n\
     - Scenario: {}\n\
     - [View in Grafana](http://localhost:3000/dashboard/{})\n\
     - [Neo4j Browser](http://localhost:7474)",
    run_id,
    agent_version,
    scenario_name,
    run_id
);

tensorboard.log_text("metadata/info", &metadata);
```

---

## Best Practices

### 1. Flush Regularly

```rust
// Flush every 10 decisions to avoid data loss
if global_step % 10 == 0 {
    tensorboard.flush();
}
```

### 2. Use Descriptive Tags

```rust
// Good: Hierarchical, descriptive
"overview/success_rate"
"decisions/tool_usage/place_entity"
"factory/production/iron_plate"

// Bad: Flat, ambiguous
"success_rate"
"place_entity"
"iron"
```

### 3. Smooth Noisy Signals

TensorBoard has built-in smoothing slider, but you can also:

```rust
// Log rolling average for noisy metrics
let smoothed = rolling_average(&raw_values, window=20);
tensorboard.log_scalar("metric_smoothed", smoothed);
```

### 4. Add Metadata

```rust
// Log run configuration as text
let config = serde_json::to_string_pretty(&agent_config)?;
tensorboard.log_text("metadata/config", &config);
```

### 5. Version Control Logs

```bash
# Add to .gitignore
tensorboard_logs/

# But keep metadata
git add tensorboard_logs/*/metadata.json
```

---

## Troubleshooting

### TensorBoard Not Showing Data

1. **Check flush**: Ensure `writer.flush()` is called
2. **Check path**: Verify `tensorboard --logdir` points to correct directory
3. **Restart TensorBoard**: Sometimes needs restart to pick up new runs

### Charts Look Wrong

1. **Check step counter**: Ensure `step()` is called correctly
2. **Check value types**: TensorBoard expects `f32`/`f64`, not integers
3. **Check tag names**: Hierarchical tags (e.g., `category/metric`) render better

### Performance Issues

1. **Reduce logging frequency**: Don't log every tick, log every decision
2. **Batch writes**: Use `log_scalars()` instead of multiple `log_scalar()`
3. **Downsample**: For long runs, consider logging less frequently over time

---

## Integration with Grafana

### Dual Setup

**Grafana** (real-time):
- Connect to TimescaleDB directly
- Live dashboards during development
- Alerts and notifications

**TensorBoard** (analysis):
- Post-run analysis
- Comparing multiple runs
- ML-focused visualizations

### Workflow

```
During Development:
  └─> Watch Grafana for real-time feedback

After Run:
  └─> Analyze in TensorBoard for detailed insights

Before Release:
  └─> Compare in TensorBoard to ensure improvements
```

---

## Next Steps

1. See [DATA_COLLECTION.md](./DATA_COLLECTION.md) for metrics to log
2. See [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md) for score computation
3. See [EVALUATION_OVERVIEW.md](./EVALUATION_OVERVIEW.md) for system architecture
