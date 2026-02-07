# Story 6-1: TimescaleDB Setup and Schema

## Overview
Set up TimescaleDB and create database schema for evaluation data collection.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 4-6 hours
**Depends On**: Phase 5 (Multi-Agent System)
**Blocks**: 6-2, 6-3, 6-4

---

## Description

Install and configure TimescaleDB (PostgreSQL with time-series extensions) for storing agent evaluation data. Create hypertables for LLM decisions, factory snapshots, milestones, and run metadata.

### Why This Matters
- Foundation for entire evaluation system
- Efficient time-series data storage and querying
- Enables tracking agent improvement over time
- Required before implementing telemetry collection

---

## Tasks

### Setup
- [ ] Install TimescaleDB (Docker or native)
- [ ] Configure PostgreSQL connection
- [ ] Enable TimescaleDB extension
- [ ] Create database and user

### Schema Creation
- [ ] Create `llm_decisions` table with hypertable
- [ ] Create `factory_snapshots` table with hypertable
- [ ] Create `milestones` table with hypertable
- [ ] Create `milestone_tracking` staging table
- [ ] Create `agent_runs` metadata table

### Indexes and Optimization
- [ ] Add indexes for common queries (run_id, time ranges)
- [ ] Configure hypertable chunk intervals
- [ ] Set up retention policies
- [ ] Configure continuous aggregates for downsampling

### Testing
- [ ] Verify TimescaleDB extension loaded
- [ ] Test hypertable creation
- [ ] Test time-based queries
- [ ] Benchmark query performance

---

## Acceptance Criteria

### Must Have
- ✅ TimescaleDB installed and running
- ✅ Database schema created (all 5 tables)
- ✅ Hypertables configured with time partitioning
- ✅ Indexes created for common queries
- ✅ Can connect from Rust agent server

### Should Have
- ✅ Retention policies configured (30 days raw, longer aggregated)
- ✅ Query performance acceptable (< 100ms for recent data)
- ✅ Documentation for schema and setup

### Nice to Have
- ✅ Automated backup configuration
- ✅ Monitoring dashboard for database health
- ✅ Migration scripts for schema updates

---

## Success Criteria

**Functional**:
- TimescaleDB accepts connections
- Can insert test data into all tables
- Time-based queries return correct results
- Hypertables automatically partition by time

**Quality**:
- Schema matches specification exactly
- Indexes improve query performance
- JSONB columns validate correctly
- Foreign key constraints work

**Performance**:
- Insert latency < 10ms
- Recent data queries < 100ms
- Chunk size appropriate (~7 days)
- Storage efficiency acceptable

---

## Implementation Guide

### Docker Installation (Recommended for Dev)

```bash
# Pull TimescaleDB image
docker pull timescale/timescaledb:latest-pg15

# Run container
docker run -d \
  --name factorio-timescale \
  -p 5432:5432 \
  -e POSTGRES_PASSWORD=factorio_dev \
  -e POSTGRES_USER=factorio_agent \
  -e POSTGRES_DB=factorio_evals \
  -v timescaledb_data:/var/lib/postgresql/data \
  timescale/timescaledb:latest-pg15

# Verify running
docker ps | grep factorio-timescale
```

### Schema File

`agent_server/migrations/001_evaluation_schema.sql`:

```sql
-- Enable TimescaleDB extension
CREATE EXTENSION IF NOT EXISTS timescaledb;

-- ============================================
-- TABLE: llm_decisions
-- ============================================
CREATE TABLE llm_decisions (
    time TIMESTAMPTZ NOT NULL,
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,
    decision_number INT NOT NULL,

    -- Goal context
    goal_type TEXT,
    goal_description TEXT,
    goal_progress FLOAT,
    goal_started_at TIMESTAMPTZ,

    -- LLM metadata
    model TEXT NOT NULL,
    prompt_tokens INT NOT NULL,
    completion_tokens INT NOT NULL,
    total_tokens INT NOT NULL,
    cost_usd DECIMAL(10, 6) NOT NULL,
    latency_ms INT NOT NULL,

    -- Decision content
    reasoning TEXT,
    tool_calls JSONB,
    tool_results JSONB,

    -- Outcome
    success BOOLEAN NOT NULL,
    error_message TEXT,
    error_type TEXT,

    -- Version tracking
    agent_version TEXT NOT NULL,
    prompt_version TEXT NOT NULL,

    -- Metadata
    metadata JSONB
);

-- Create hypertable (7-day chunks)
SELECT create_hypertable('llm_decisions', 'time', chunk_time_interval => INTERVAL '7 days');

-- Create indexes
CREATE INDEX idx_llm_decisions_run_id ON llm_decisions(run_id, time DESC);
CREATE INDEX idx_llm_decisions_goal_type ON llm_decisions(goal_type, time DESC);
CREATE INDEX idx_llm_decisions_success ON llm_decisions(success, time DESC);
CREATE INDEX idx_llm_decisions_agent_version ON llm_decisions(agent_version, time DESC);
CREATE INDEX idx_llm_decisions_tool_calls ON llm_decisions USING GIN(tool_calls);

-- ============================================
-- TABLE: factory_snapshots
-- ============================================
CREATE TABLE factory_snapshots (
    time TIMESTAMPTZ NOT NULL,
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,

    -- Building statistics
    building_count INT NOT NULL,
    building_types JSONB NOT NULL,

    -- Production metrics
    production_rates JSONB,
    consumption_rates JSONB,

    -- Inventory
    player_inventory JSONB,
    storage_inventory JSONB,

    -- Power network
    power_production_kw INT,
    power_consumption_kw INT,
    power_satisfaction FLOAT,

    -- Research
    current_research TEXT,
    research_progress FLOAT,

    -- Graph metrics
    graph_node_count INT,
    graph_relationship_count INT,
    graph_zone_count INT,

    -- Factory coverage
    factory_bounds JSONB,
    factory_area_tiles INT,

    -- Efficiency metrics
    avg_building_efficiency FLOAT,
    bottleneck_count INT
);

-- Create hypertable (1-day chunks)
SELECT create_hypertable('factory_snapshots', 'time', chunk_time_interval => INTERVAL '1 day');

-- Create index
CREATE INDEX idx_factory_snapshots_run_id ON factory_snapshots(run_id, time DESC);

-- ============================================
-- TABLE: milestones
-- ============================================
CREATE TABLE milestones (
    time TIMESTAMPTZ NOT NULL,
    run_id UUID NOT NULL,
    game_tick BIGINT NOT NULL,

    -- Milestone identification
    milestone_type TEXT NOT NULL,
    milestone_name TEXT NOT NULL,
    milestone_value BIGINT,

    -- Duration tracking
    started_at TIMESTAMPTZ,
    duration_seconds INT,

    -- Context
    metadata JSONB
);

-- Create hypertable (30-day chunks, milestones are rare)
SELECT create_hypertable('milestones', 'time', chunk_time_interval => INTERVAL '30 days');

-- Create indexes
CREATE INDEX idx_milestones_run_id ON milestones(run_id, time DESC);
CREATE INDEX idx_milestones_type ON milestones(milestone_type, time DESC);
CREATE INDEX idx_milestones_name ON milestones(milestone_name, time DESC);

-- ============================================
-- TABLE: milestone_tracking (staging)
-- ============================================
CREATE TABLE milestone_tracking (
    id SERIAL PRIMARY KEY,
    run_id UUID NOT NULL,
    milestone_type TEXT NOT NULL,
    milestone_key TEXT NOT NULL,
    started_at BIGINT NOT NULL,
    started_at_timestamp TIMESTAMPTZ NOT NULL,
    completed BOOLEAN DEFAULT FALSE,

    UNIQUE(run_id, milestone_type, milestone_key)
);

CREATE INDEX idx_milestone_tracking_active ON milestone_tracking(run_id, completed);

-- ============================================
-- TABLE: agent_runs
-- ============================================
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
    status TEXT,
    completion_reason TEXT,

    -- Summary metrics
    total_decisions INT,
    total_cost_usd DECIMAL(10, 6),
    total_duration_seconds INT,
    success_rate FLOAT,

    -- Scores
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

-- ============================================
-- Retention Policies
-- ============================================

-- Keep raw llm_decisions for 30 days
SELECT add_retention_policy('llm_decisions', INTERVAL '30 days');

-- Keep raw factory_snapshots for 30 days
SELECT add_retention_policy('factory_snapshots', INTERVAL '30 days');

-- Keep milestones forever (they're rare and valuable)
-- No retention policy

-- ============================================
-- Continuous Aggregates (for downsampling)
-- ============================================

-- 5-minute factory snapshot aggregates
CREATE MATERIALIZED VIEW factory_snapshots_5min
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('5 minutes', time) AS bucket,
    run_id,
    AVG(building_count) as avg_building_count,
    AVG(power_satisfaction) as avg_power_satisfaction,
    AVG(avg_building_efficiency) as avg_efficiency
FROM factory_snapshots
GROUP BY bucket, run_id;

-- Add policy to keep aggregates for 90 days
SELECT add_retention_policy('factory_snapshots_5min', INTERVAL '90 days');
```

### Rust Database Connection

`agent_server/Cargo.toml`:

```toml
[dependencies]
tokio-postgres = { version = "0.7", features = ["with-chrono-0_4", "with-uuid-1", "with-serde_json-1"] }
tokio = { version = "1.35", features = ["full"] }
uuid = { version = "1.6", features = ["v4", "serde"] }
chrono = { version = "0.4", features = ["serde"] }
serde = { version = "1.0", features = ["derive"] }
serde_json = "1.0"
```

`agent_server/src/database.rs`:

```rust
use tokio_postgres::{Client, NoTls, Error};
use std::sync::Arc;

pub type Database = Arc<Client>;

pub async fn connect_database(connection_string: &str) -> Result<Database, Error> {
    let (client, connection) = tokio_postgres::connect(connection_string, NoTls).await?;

    // Spawn connection handler
    tokio::spawn(async move {
        if let Err(e) = connection.await {
            eprintln!("Database connection error: {}", e);
        }
    });

    Ok(Arc::new(client))
}

pub async fn verify_schema(db: &Database) -> Result<(), Error> {
    // Check TimescaleDB extension
    let row = db.query_one(
        "SELECT default_version, installed_version
         FROM pg_available_extensions
         WHERE name = 'timescaledb'",
        &[]
    ).await?;

    let installed: Option<String> = row.get("installed_version");

    if installed.is_none() {
        return Err(Error::from(std::io::Error::new(
            std::io::ErrorKind::Other,
            "TimescaleDB extension not installed"
        )));
    }

    println!("TimescaleDB version: {}", installed.unwrap());

    // Verify hypertables exist
    let hypertables = vec!["llm_decisions", "factory_snapshots", "milestones"];

    for table in hypertables {
        let count = db.query_one(
            "SELECT COUNT(*) FROM timescaledb_information.hypertables WHERE hypertable_name = $1",
            &[&table]
        ).await?;

        let exists: i64 = count.get(0);

        if exists == 0 {
            return Err(Error::from(std::io::Error::new(
                std::io::ErrorKind::Other,
                format!("Hypertable {} not found", table)
            )));
        }
    }

    println!("Schema verification passed");
    Ok(())
}
```

### Configuration

`agent_server/config.toml`:

```toml
[database]
connection_string = "postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals"
max_connections = 10
connection_timeout_seconds = 5

[evaluation]
snapshot_interval_seconds = 60
score_computation_interval_seconds = 300
flush_interval_decisions = 10
```

---

## Testing

### Manual Verification

```bash
# Connect to database
psql -U factorio_agent -d factorio_evals

# Verify TimescaleDB extension
SELECT default_version, installed_version
FROM pg_available_extensions
WHERE name = 'timescaledb';

# Expected: installed_version is NOT NULL
# ✅ PASS: TimescaleDB extension installed

# List hypertables
SELECT hypertable_name, num_dimensions
FROM timescaledb_information.hypertables;

# Expected: llm_decisions, factory_snapshots, milestones
# ✅ PASS: All hypertables created

# Check indexes
SELECT tablename, indexname
FROM pg_indexes
WHERE tablename IN ('llm_decisions', 'factory_snapshots', 'milestones');

# Expected: Multiple indexes per table
# ✅ PASS: Indexes created
```

### Integration Test

`agent_server/tests/test_database.rs`:

```rust
#[tokio::test]
async fn test_database_connection() {
    let db = connect_database("postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals")
        .await
        .expect("Failed to connect to database");

    // Verify schema
    verify_schema(&db).await.expect("Schema verification failed");
}

#[tokio::test]
async fn test_insert_llm_decision() {
    let db = connect_database("postgresql://...").await.unwrap();
    let run_id = Uuid::new_v4();

    // Insert test decision
    db.execute(
        "INSERT INTO llm_decisions (
            time, run_id, game_tick, decision_number,
            model, prompt_tokens, completion_tokens, total_tokens, cost_usd, latency_ms,
            success, agent_version, prompt_version
        ) VALUES (NOW(), $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)",
        &[
            &run_id,
            &1000i64,
            &1i32,
            &"claude-sonnet-4.5",
            &2340i32,
            &580i32,
            &2920i32,
            &0.00876,
            &1250i32,
            &true,
            &"v0.1.0",
            &"test",
        ],
    )
    .await
    .expect("Failed to insert test decision");

    // Query back
    let row = db.query_one(
        "SELECT * FROM llm_decisions WHERE run_id = $1",
        &[&run_id]
    )
    .await
    .expect("Failed to query decision");

    assert_eq!(row.get::<_, i64>("game_tick"), 1000);
    assert_eq!(row.get::<_, bool>("success"), true);
}

#[tokio::test]
async fn test_query_performance() {
    let db = connect_database("postgresql://...").await.unwrap();
    let run_id = Uuid::new_v4();

    // Insert 1000 test decisions
    for i in 0..1000 {
        db.execute(
            "INSERT INTO llm_decisions (
                time, run_id, game_tick, decision_number,
                model, prompt_tokens, completion_tokens, total_tokens, cost_usd, latency_ms,
                success, agent_version, prompt_version
            ) VALUES (NOW() - INTERVAL '1 second' * $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)",
            &[
                &i,
                &run_id,
                &(i as i64),
                &(i as i32),
                &"claude-sonnet-4.5",
                &2340i32,
                &580i32,
                &2920i32,
                &0.00876,
                &1250i32,
                &true,
                &"v0.1.0",
                &"test",
            ],
        )
        .await
        .unwrap();
    }

    // Time range query
    let start = std::time::Instant::now();

    let rows = db.query(
        "SELECT * FROM llm_decisions
         WHERE run_id = $1
           AND time > NOW() - INTERVAL '10 minutes'
         ORDER BY time DESC
         LIMIT 100",
        &[&run_id]
    )
    .await
    .unwrap();

    let duration = start.elapsed();

    assert_eq!(rows.len(), 100);
    assert!(duration.as_millis() < 100, "Query took {}ms (expected < 100ms)", duration.as_millis());
}
```

---

## Definition of Done

- [ ] TimescaleDB running (Docker or native)
- [ ] Database schema created and verified
- [ ] All 5 tables created with correct structure
- [ ] Hypertables configured with time partitioning
- [ ] Indexes created and verified
- [ ] Rust database connection module implemented
- [ ] Schema verification function works
- [ ] Integration tests pass
- [ ] Query performance acceptable (< 100ms)
- [ ] Documentation updated
- [ ] Migration scripts in version control

---

## Notes

### Connection String Format

```
postgresql://[user]:[password]@[host]:[port]/[database]
```

Example:
```
postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals
```

### Chunk Intervals

- `llm_decisions`: 7 days (frequent writes, frequent queries)
- `factory_snapshots`: 1 day (moderate writes)
- `milestones`: 30 days (rare writes)

### Storage Estimates

Assuming 8-hour test runs:

- **llm_decisions**: ~10k rows per run (~5MB)
- **factory_snapshots**: ~480 rows per run (~500KB)
- **milestones**: ~50 rows per run (~50KB)

Total per run: ~5.5MB raw data

With 100 test runs: ~550MB

With retention policies (30 days) and downsampling, long-term storage stays manageable.

---

## References

- TimescaleDB Docs: https://docs.timescale.com/
- PostgreSQL Docs: https://www.postgresql.org/docs/
- tokio-postgres: https://docs.rs/tokio-postgres/
- [docs/evaluation/DATA_COLLECTION.md](../docs/evaluation/DATA_COLLECTION.md)
- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md)
