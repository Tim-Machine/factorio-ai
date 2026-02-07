# Milestone Tracking System

## Overview

This document details the milestone tracking implementation for measuring agent progress through key game events.

---

## Table of Contents

1. [Milestone Types](#milestone-types)
2. [Research Milestones](#research-milestones)
3. [Production Milestones](#production-milestones)
4. [Goal Milestones](#goal-milestones)
5. [Building Milestones](#building-milestones)
6. [Implementation](#implementation)
7. [Querying Milestones](#querying-milestones)

---

## Milestone Types

### Categories

1. **Research Milestones** - Technology research start → completion
2. **Production Milestones** - Reaching production thresholds (1k, 100k, 1M, etc.)
3. **Goal Milestones** - Agent goal start → completion
4. **Building Milestones** - Factory size growth (10, 50, 100, 500 buildings)

### Why Milestones Matter

- **Track Progress**: Measure how quickly agent achieves key objectives
- **Game Phase Detection**: Identify Early/Mid/Late game based on research
- **Comparative Analysis**: Compare milestone times across agent versions
- **Regression Detection**: Spot when agent gets slower at achieving goals

---

## Research Milestones

### Purpose

Track agent's progression through Factorio's technology tree.

### Key Technologies

Research milestones define game phases:

| Technology | Game Phase | Significance |
|-----------|------------|--------------|
| *(none)* | Pre-Automation | Manual crafting only |
| **automation** | Early Game | Assemblers available, automation begins |
| **logistics** | Early Game | Fast inserters, better belt management |
| **oil-processing** | Mid Game | Oil refineries, chemical plants, advanced products |
| **advanced-electronics** | Mid Game | Advanced circuits, blue belts |
| **production-science-pack** | Late Game | Production scale increases dramatically |
| **utility-science-pack** | Late Game | High-tier technologies |
| **rocket-silo** | End Game | Victory condition available |

### Implementation

#### Tracking Research Start

When research begins:

```rust
pub async fn on_research_started(
    db: &Database,
    run_id: Uuid,
    tech_name: &str,
    game_tick: i64,
) -> Result<()> {
    // Record start time in tracking table
    db.execute(
        "INSERT INTO milestone_tracking (
            run_id, milestone_type, milestone_key,
            started_at, started_at_timestamp
        ) VALUES ($1, 'research', $2, $3, NOW())
        ON CONFLICT (run_id, milestone_type, milestone_key)
        DO UPDATE SET
            started_at = EXCLUDED.started_at,
            started_at_timestamp = EXCLUDED.started_at_timestamp,
            completed = FALSE",
        &[&run_id, &tech_name, &game_tick],
    )
    .await?;

    info!("Research milestone started: {} at tick {}", tech_name, game_tick);
    Ok(())
}
```

#### Tracking Research Completion

When research completes:

```rust
pub async fn on_research_completed(
    db: &Database,
    run_id: Uuid,
    tech_name: &str,
    game_tick: i64,
) -> Result<()> {
    // Fetch start time
    let row = db.query_one(
        "SELECT started_at, started_at_timestamp
         FROM milestone_tracking
         WHERE run_id = $1 AND milestone_type = 'research' AND milestone_key = $2",
        &[&run_id, &tech_name],
    )
    .await?;

    let started_at_tick: i64 = row.get("started_at");
    let started_at_timestamp: SystemTime = row.get("started_at_timestamp");

    // Calculate duration
    let duration_ticks = game_tick - started_at_tick;
    let duration_seconds = duration_ticks / 60;  // 60 ticks = 1 second

    // Record milestone
    db.execute(
        "INSERT INTO milestones (
            time, run_id, game_tick,
            milestone_type, milestone_name,
            started_at, duration_seconds,
            metadata
        ) VALUES (NOW(), $1, $2, 'research', $3, $4, $5, $6)",
        &[
            &run_id,
            &game_tick,
            &tech_name,
            &started_at_timestamp,
            &(duration_seconds as i32),
            &serde_json::json!({
                "duration_ticks": duration_ticks,
                "started_at_tick": started_at_tick,
                "completed_at_tick": game_tick,
            }),
        ],
    )
    .await?;

    // Mark as completed
    db.execute(
        "UPDATE milestone_tracking
         SET completed = TRUE
         WHERE run_id = $1 AND milestone_type = 'research' AND milestone_key = $2",
        &[&run_id, &tech_name],
    )
    .await?;

    info!(
        "Research milestone completed: {} in {} seconds ({} ticks)",
        tech_name, duration_seconds, duration_ticks
    );

    Ok(())
}
```

#### Detecting Research Events

Hook into ModClient tool responses:

```rust
impl ModClient {
    pub async fn check_research_status(&self, telemetry: &TelemetryCollector) -> Result<()> {
        let response = self.call_tool("get_research_status", json!({})).await?;

        let current_research: Option<String> = response["current_research"].as_str().map(String::from);
        let research_progress: f64 = response["progress"].as_f64().unwrap_or(0.0);

        // Check if research just started (progress > 0 but not tracked yet)
        if let Some(ref tech) = current_research {
            if research_progress > 0.0 && research_progress < 0.01 {
                telemetry.on_research_started(tech, self.current_tick).await?;
            }
        }

        // Check if research just completed
        if let Some(ref tech) = response["recently_completed"].as_str() {
            telemetry.on_research_completed(tech, self.current_tick).await?;
        }

        Ok(())
    }
}
```

### Query Examples

#### Research Duration Comparison

```sql
-- Compare research durations across runs
SELECT
    r1.agent_version,
    m.milestone_name,
    AVG(m.duration_seconds) as avg_duration_seconds,
    MIN(m.duration_seconds) as min_duration_seconds,
    MAX(m.duration_seconds) as max_duration_seconds
FROM milestones m
JOIN agent_runs r1 ON m.run_id = r1.run_id
WHERE m.milestone_type = 'research'
  AND m.milestone_name IN ('automation', 'oil-processing', 'production-science-pack')
GROUP BY r1.agent_version, m.milestone_name
ORDER BY m.milestone_name, r1.agent_version;
```

#### Game Phase Timeline

```sql
-- Show when agent transitioned between game phases
SELECT
    milestone_name as technology,
    time as completed_at,
    duration_seconds,
    CASE
        WHEN milestone_name = 'automation' THEN 'Pre-Automation → Early Game'
        WHEN milestone_name = 'oil-processing' THEN 'Early Game → Mid Game'
        WHEN milestone_name = 'production-science-pack' THEN 'Mid Game → Late Game'
        WHEN milestone_name = 'rocket-silo' THEN 'Late Game → End Game'
    END as phase_transition
FROM milestones
WHERE run_id = 'a1b2c3d4-...'
  AND milestone_type = 'research'
  AND milestone_name IN ('automation', 'oil-processing', 'production-science-pack', 'rocket-silo')
ORDER BY time;
```

---

## Production Milestones

### Purpose

Track when agent reaches production quantity thresholds for key items.

### Thresholds

Standard thresholds: **1k**, **100k**, **1M**, **10M**, **100M**

### Tracked Items

Focus on fundamental resources and science packs:

- **iron-plate**
- **copper-plate**
- **stone**
- **coal**
- **automation-science-pack** (red science)
- **logistic-science-pack** (green science)
- **chemical-science-pack** (blue science)
- **production-science-pack** (purple science)
- **utility-science-pack** (yellow science)

### Implementation

#### Production Milestone Tracker

```rust
use std::collections::HashMap;

pub struct ProductionMilestoneTracker {
    // item_name -> Vec of remaining thresholds
    thresholds: HashMap<String, Vec<u64>>,

    // Track cumulative production
    cumulative_production: HashMap<String, u64>,

    // Last check time
    last_check: Instant,
}

impl ProductionMilestoneTracker {
    pub fn new() -> Self {
        let mut thresholds = HashMap::new();

        let standard_thresholds = vec![
            1_000,
            100_000,
            1_000_000,
            10_000_000,
            100_000_000,
        ];

        // Track key items
        let tracked_items = vec![
            "iron-plate",
            "copper-plate",
            "stone",
            "coal",
            "automation-science-pack",
            "logistic-science-pack",
            "chemical-science-pack",
            "production-science-pack",
            "utility-science-pack",
        ];

        for item in tracked_items {
            thresholds.insert(item.to_string(), standard_thresholds.clone());
        }

        Self {
            thresholds,
            cumulative_production: HashMap::new(),
            last_check: Instant::now(),
        }
    }

    /// Update production counts and check for crossed thresholds
    pub async fn update(
        &mut self,
        item_production: HashMap<String, u64>,
        game_tick: i64,
        db: &Database,
        run_id: Uuid,
    ) -> Result<()> {
        for (item, produced_this_period) in item_production {
            // Update cumulative total
            let cumulative = self.cumulative_production
                .entry(item.clone())
                .or_insert(0);
            *cumulative += produced_this_period;

            // Check for crossed thresholds
            if let Some(item_thresholds) = self.thresholds.get_mut(&item) {
                let crossed: Vec<u64> = item_thresholds
                    .iter()
                    .filter(|&&threshold| *cumulative >= threshold)
                    .cloned()
                    .collect();

                for threshold in crossed {
                    // Record milestone
                    self.record_production_milestone(
                        db,
                        run_id,
                        &item,
                        threshold,
                        *cumulative,
                        game_tick,
                    )
                    .await?;

                    // Remove threshold (don't record twice)
                    item_thresholds.retain(|&t| t != threshold);
                }
            }
        }

        self.last_check = Instant::now();
        Ok(())
    }

    async fn record_production_milestone(
        &self,
        db: &Database,
        run_id: Uuid,
        item: &str,
        threshold: u64,
        current_total: u64,
        game_tick: i64,
    ) -> Result<()> {
        let milestone_name = format!("{}-{}", item, Self::format_threshold(threshold));

        db.execute(
            "INSERT INTO milestones (
                time, run_id, game_tick,
                milestone_type, milestone_name, milestone_value,
                metadata
            ) VALUES (NOW(), $1, $2, 'production', $3, $4, $5)",
            &[
                &run_id,
                &game_tick,
                &milestone_name,
                &(threshold as i64),
                &serde_json::json!({
                    "item": item,
                    "threshold": threshold,
                    "current_total": current_total,
                }),
            ],
        )
        .await?;

        info!(
            "Production milestone: {} reached {} (total: {})",
            item, threshold, current_total
        );

        Ok(())
    }

    fn format_threshold(threshold: u64) -> String {
        match threshold {
            1_000 => "1k".to_string(),
            100_000 => "100k".to_string(),
            1_000_000 => "1M".to_string(),
            10_000_000 => "10M".to_string(),
            100_000_000 => "100M".to_string(),
            _ => threshold.to_string(),
        }
    }
}
```

#### Integration with Agent Loop

```rust
pub async fn agent_main_loop(
    mod_client: Arc<ModClient>,
    telemetry: Arc<TelemetryCollector>,
) -> Result<()> {
    let mut production_tracker = ProductionMilestoneTracker::new();
    let mut last_production_check = Instant::now();

    loop {
        // ... agent decision loop ...

        // Check production milestones every 60 seconds
        if last_production_check.elapsed() >= Duration::from_secs(60) {
            let production_stats = mod_client.get_production_stats().await?;

            production_tracker
                .update(
                    production_stats.items_produced,
                    mod_client.current_tick(),
                    &telemetry.db,
                    telemetry.run_id(),
                )
                .await?;

            last_production_check = Instant::now();
        }
    }
}
```

### Query Examples

#### Production Milestone Timeline

```sql
-- Show production milestones over time
SELECT
    time,
    milestone_name,
    milestone_value,
    metadata->>'current_total' as total_produced
FROM milestones
WHERE run_id = 'a1b2c3d4-...'
  AND milestone_type = 'production'
ORDER BY time;
```

#### Time to First 1k Iron Plates

```sql
-- Compare time to produce first 1k iron plates across runs
SELECT
    r.run_id,
    r.agent_version,
    r.started_at,
    m.time as milestone_reached_at,
    EXTRACT(EPOCH FROM (m.time - r.started_at)) as seconds_to_1k_iron
FROM agent_runs r
JOIN milestones m ON r.run_id = m.run_id
WHERE m.milestone_type = 'production'
  AND m.milestone_name = 'iron-plate-1k'
ORDER BY seconds_to_1k_iron;
```

---

## Goal Milestones

### Purpose

Track agent's goal completion times.

### Implementation

#### Goal Start

```rust
pub async fn on_goal_started(
    db: &Database,
    run_id: Uuid,
    goal: &Goal,
    game_tick: i64,
) -> Result<()> {
    let goal_key = format!("{}_{}", goal.goal_type, Uuid::new_v4());  // Unique per goal instance

    db.execute(
        "INSERT INTO milestone_tracking (
            run_id, milestone_type, milestone_key,
            started_at, started_at_timestamp,
            metadata
        ) VALUES ($1, 'goal', $2, $3, NOW(), $4)",
        &[
            &run_id,
            &goal_key,
            &game_tick,
            &serde_json::json!({
                "goal_type": goal.goal_type,
                "description": goal.description,
            }),
        ],
    )
    .await?;

    Ok(())
}
```

#### Goal Completion

```rust
pub async fn on_goal_completed(
    db: &Database,
    run_id: Uuid,
    goal: &Goal,
    game_tick: i64,
    success: bool,
    summary: GoalSummary,
) -> Result<()> {
    let goal_key = &goal.tracking_key;  // Set when goal started

    // Fetch start time
    let row = db.query_one(
        "SELECT started_at, started_at_timestamp, metadata
         FROM milestone_tracking
         WHERE run_id = $1 AND milestone_type = 'goal' AND milestone_key = $2",
        &[&run_id, &goal_key],
    )
    .await?;

    let started_at_tick: i64 = row.get("started_at");
    let started_at_timestamp: SystemTime = row.get("started_at_timestamp");

    let duration_seconds = (game_tick - started_at_tick) / 60;

    // Record milestone
    db.execute(
        "INSERT INTO milestones (
            time, run_id, game_tick,
            milestone_type, milestone_name,
            started_at, duration_seconds,
            metadata
        ) VALUES (NOW(), $1, $2, 'goal', $3, $4, $5, $6)",
        &[
            &run_id,
            &game_tick,
            &format!("{}_complete", goal.goal_type),
            &started_at_timestamp,
            &(duration_seconds as i32),
            &serde_json::json!({
                "goal_type": goal.goal_type,
                "description": goal.description,
                "success": success,
                "decisions_taken": summary.decisions_taken,
                "buildings_placed": summary.buildings_placed,
                "cost_usd": summary.cost_usd,
            }),
        ],
    )
    .await?;

    info!("Goal milestone completed: {} in {} seconds", goal.goal_type, duration_seconds);
    Ok(())
}
```

---

## Building Milestones

### Purpose

Track factory size growth.

### Thresholds

- 10 buildings
- 50 buildings
- 100 buildings
- 500 buildings
- 1,000 buildings

### Implementation

```rust
pub struct BuildingMilestoneTracker {
    thresholds: Vec<usize>,
    last_building_count: usize,
}

impl BuildingMilestoneTracker {
    pub fn new() -> Self {
        Self {
            thresholds: vec![10, 50, 100, 500, 1_000],
            last_building_count: 0,
        }
    }

    pub async fn update(
        &mut self,
        current_building_count: usize,
        game_tick: i64,
        db: &Database,
        run_id: Uuid,
    ) -> Result<()> {
        // Check for crossed thresholds
        let crossed: Vec<usize> = self
            .thresholds
            .iter()
            .filter(|&&threshold| {
                current_building_count >= threshold && self.last_building_count < threshold
            })
            .cloned()
            .collect();

        for threshold in crossed {
            db.execute(
                "INSERT INTO milestones (
                    time, run_id, game_tick,
                    milestone_type, milestone_name, milestone_value,
                    metadata
                ) VALUES (NOW(), $1, $2, 'building', $3, $4, $5)",
                &[
                    &run_id,
                    &game_tick,
                    &format!("{}_buildings", threshold),
                    &(threshold as i64),
                    &serde_json::json!({"building_count": current_building_count}),
                ],
            )
            .await?;

            // Remove threshold
            self.thresholds.retain(|&t| t != threshold);

            info!("Building milestone: {} buildings placed", threshold);
        }

        self.last_building_count = current_building_count;
        Ok(())
    }
}
```

---

## Querying Milestones

### All Milestones for a Run

```sql
SELECT
    time,
    milestone_type,
    milestone_name,
    milestone_value,
    duration_seconds,
    metadata
FROM milestones
WHERE run_id = 'a1b2c3d4-...'
ORDER BY time;
```

### Average Milestone Times Across Runs

```sql
-- Average time to key milestones by agent version
SELECT
    r.agent_version,
    m.milestone_name,
    AVG(m.duration_seconds) as avg_duration,
    COUNT(*) as sample_count
FROM milestones m
JOIN agent_runs r ON m.run_id = r.run_id
WHERE m.milestone_type = 'research'
  AND m.milestone_name IN ('automation', 'oil-processing')
GROUP BY r.agent_version, m.milestone_name
ORDER BY m.milestone_name, r.agent_version;
```

### Milestone Density (Milestones per Hour)

```sql
-- How many milestones are achieved per hour?
SELECT
    time_bucket('1 hour', time) as hour,
    COUNT(*) as milestones_achieved
FROM milestones
WHERE run_id = 'a1b2c3d4-...'
GROUP BY hour
ORDER BY hour;
```

---

## Next Steps

1. See [SCORING_ALGORITHM.md](./SCORING_ALGORITHM.md) for incorporating milestone data into scores
2. See [TENSORBOARD_INTEGRATION.md](./TENSORBOARD_INTEGRATION.md) for visualizing milestone timelines
