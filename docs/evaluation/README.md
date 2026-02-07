# Evaluation & Observation System

This directory contains the complete documentation for the Factorio AI agent evaluation and observation system.

## Overview

The evaluation system provides comprehensive monitoring, measurement, and analysis of agent performance through:

- **Time-series data collection** with TimescaleDB
- **Milestone tracking** for research and production
- **Multi-dimensional scoring** across 5 key dimensions
- **Visualization** with TensorBoard and Grafana
- **Comparative analysis** to track improvement over time

## Documents

### 📋 [EVALUATION_OVERVIEW.md](./EVALUATION_OVERVIEW.md)

**Start here!** High-level overview of the entire evaluation system.

**Contents**:
- System architecture
- Core principles (LLM actions only, self-comparative, etc.)
- Data collection strategy (what, when, why)
- Overview of all components
- Implementation roadmap

**Read this first** to understand the big picture.

---

### 💾 [DATA_COLLECTION.md](./DATA_COLLECTION.md)

Detailed implementation of the data collection infrastructure.

**Contents**:
- TimescaleDB setup (Docker, native installation)
- Complete database schema (llm_decisions, factory_snapshots, milestones)
- TelemetryCollector implementation in Rust
- Query examples
- Retention policies and downsampling

**Use this when** setting up the database and implementing data collection.

---

### 🎯 [MILESTONE_TRACKING.md](./MILESTONE_TRACKING.md)

Implementation of milestone tracking for key game events.

**Contents**:
- Research milestones (automation, oil-processing, etc.)
- Production milestones (1k, 100k, 1M thresholds)
- Goal milestones (goal completion times)
- Building milestones (factory size growth)
- Complete Rust implementation

**Use this when** implementing milestone detection and recording.

---

### 📊 [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md)

Detailed specification of the 5-dimensional scoring algorithm.

**Contents**:
- **Efficiency Score** (25%) - Resource usage, waste, production ratios
- **Speed Score** (20%) - Goal completion time, research duration
- **Reliability Score** (30%) - Success rate, error recovery, uptime
- **Cost Score** (15%) - LLM API costs, token efficiency
- **Autonomy Score** (10%) - Progress ratio, exploration, adaptation
- Composite score calculation with weighted average
- Complete formulas and Rust implementation

**Use this when** implementing score computation or understanding agent quality metrics.

---

### 📈 [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md)

Complete guide to TensorBoard integration for visualization.

**Contents**:
- TensorBoard setup and configuration
- Logging infrastructure (TensorBoardLogger wrapper)
- **5 Dashboard specifications**:
  1. Overview Dashboard (success rate, cost, completion time)
  2. Decision Analysis Dashboard (tool usage, success rates)
  3. Factory Performance Dashboard (production, buildings, efficiency)
  4. LLM Performance Dashboard (tokens, costs, latency)
  5. Multi-Dimensional Scores Dashboard (5-dimension tracking)
- Comparative analysis workflow
- Grafana integration

**Use this when** setting up visualization and dashboards.

---

## Quick Start

### 1. Set Up Database

```bash
# Start TimescaleDB with Docker
docker run -d \
  --name factorio-timescale \
  -p 5432:5432 \
  -e POSTGRES_PASSWORD=factorio_dev \
  -e POSTGRES_USER=factorio_agent \
  -e POSTGRES_DB=factorio_evals \
  timescale/timescaledb:latest-pg15

# Initialize schema
psql -U factorio_agent -d factorio_evals -f schema.sql
```

See [DATA_COLLECTION.md](./DATA_COLLECTION.md) for details.

### 2. Integrate Telemetry

```rust
// In agent_server/src/main.rs
use telemetry::TelemetryCollector;

let telemetry = TelemetryCollector::new("postgresql://...").await?;
telemetry.start_run("test_scenario", "Automate iron production").await?;

// In agent loop
telemetry.log_decision(game_tick, &goal, &llm_response, tool_calls, tool_results, success, error).await?;
```

See [DATA_COLLECTION.md](./DATA_COLLECTION.md#telemetrycollector-implementation) for full implementation.

### 3. Track Milestones

```rust
// Research milestone
telemetry.on_research_started("automation", game_tick).await?;
telemetry.on_research_completed("automation", game_tick).await?;

// Production milestone
production_tracker.update(production_stats, game_tick, &db, run_id).await?;
```

See [MILESTONE_TRACKING.md](./MILESTONE_TRACKING.md) for details.

### 4. Compute Scores

```rust
// Every 5 minutes
let metrics = fetch_metrics(&db, run_id).await?;
let scores = calculate_scores(&metrics);
store_scores(&db, run_id, &scores).await?;
```

See [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md#implementation) for full implementation.

### 5. Visualize in TensorBoard

```rust
let mut tensorboard = TensorBoardLogger::new(Path::new("tensorboard_logs"), &run_id)?;

// Log metrics
tensorboard.log_scalars(vec![
    ("overview/success_rate", success_rate),
    ("score/overall", overall_score),
    ("factory/production/iron_plate", iron_plate_rate),
]);

tensorboard.step();
```

```bash
# Launch TensorBoard
tensorboard --logdir=tensorboard_logs --port=6006

# Open http://localhost:6006
```

See [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md) for dashboard setup.

---

## Architecture Diagram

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

## Data Flow

### 1. LLM Decision (Every 2-5 seconds)

```
Agent makes decision
    ↓
TelemetryCollector.log_decision()
    ↓
Insert into llm_decisions table
    ↓
TensorBoard.log_scalar("overview/success_rate", ...)
```

### 2. Factory Snapshot (Every 60 seconds)

```
Timer triggers
    ↓
Fetch game state from ModClient
    ↓
Fetch graph stats from Neo4j
    ↓
Insert into factory_snapshots table
    ↓
TensorBoard.log_scalars("factory/production/...", ...)
```

### 3. Milestone Event (Event-driven)

```
Research completes / Production threshold reached
    ↓
on_research_completed() / production_tracker.update()
    ↓
Calculate duration
    ↓
Insert into milestones table
    ↓
TensorBoard.log_text("milestones/recent", ...)
```

### 4. Score Computation (Every 5 minutes)

```
Timer triggers
    ↓
Fetch metrics from database (last 5 minutes)
    ↓
calculate_scores(&metrics)
    ↓
Store scores in database
    ↓
TensorBoard.log_scalars("score/*", ...)
```

---

## Key Principles

### 1. LLM Actions Only, Not Game Events

✅ **Capture**: LLM reasoning, tool calls, decisions, goal changes
❌ **Don't Capture**: Entity updates, belt movements, production ticks

**Why?** We care about agent decisions, not every in-game event.

### 2. Self-Comparative Analysis

Compare agent against **its past self**, not external benchmarks.

**Why?** Factorio is too open-ended for absolute benchmarks. Focus on improvement: "Is V2 better than V1?"

### 3. Multi-Dimensional Scoring

Agent quality cannot be captured by a single metric. We need 5 dimensions:

- **Efficiency** (25%) - Resource usage
- **Speed** (20%) - Goal completion time
- **Reliability** (30%) - Success rate
- **Cost** (15%) - LLM API costs
- **Autonomy** (10%) - Self-sufficiency

### 4. Time-Series Storage

Use TimescaleDB for efficient time-based queries and automatic downsampling.

### 5. Milestone-Based Tracking

Track key events (research, production thresholds) to measure progress objectively.

---

## Implementation Phases

### Phase 1: Foundation ✅
- Set up TimescaleDB
- Implement TelemetryCollector
- Log LLM decisions and factory snapshots

### Phase 2: Milestone Tracking
- Research milestone tracking
- Production milestone tracking
- Goal milestone tracking

### Phase 3: Scoring Algorithm
- Implement 5 dimension calculations
- Compute composite score
- Store scores in database

### Phase 4: TensorBoard Integration
- Set up TensorBoard logging
- Create 5 dashboard views
- Test with sample runs

### Phase 5: Analysis Tools
- CLI tools for querying metrics
- Run comparison tools
- Export to CSV/JSON

### Phase 6: Continuous Evaluation
- Automated test scenarios
- Regression detection
- CI/CD integration

---

## Related Documentation

### Within This Directory
- [EVALUATION_OVERVIEW.md](./EVALUATION_OVERVIEW.md) - System overview
- [DATA_COLLECTION.md](./DATA_COLLECTION.md) - Database and telemetry
- [MILESTONE_TRACKING.md](./MILESTONE_TRACKING.md) - Milestone implementation
- [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md) - Scoring details
- [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md) - Visualization

### Other Documentation
- [../operations/MONITORING_AND_EVALS.md](../operations/MONITORING_AND_EVALS.md) - In-game monitoring and debugging
- [../guides/AGENT_PERSONAS.md](../guides/AGENT_PERSONAS.md) - Multi-agent personas
- [../guides/MULTI_AGENT_WORKFLOW.md](../guides/MULTI_AGENT_WORKFLOW.md) - Multi-agent workflow

---

## Questions?

For implementation questions, see the detailed documentation files above.

For conceptual questions about the evaluation system design, see [EVALUATION_OVERVIEW.md](./EVALUATION_OVERVIEW.md).
