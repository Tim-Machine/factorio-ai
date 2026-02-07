# Story 6-4: Production Milestone Tracking

## Overview
Implement production milestone tracking to measure agent's progress through production quantity thresholds.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 4-6 hours
**Depends On**: 6-2 (TelemetryCollector)
**Blocks**: 6-5 (Multi-Dimensional Scoring)

---

## Description

Track when agent reaches production quantity thresholds (1k, 100k, 1M, 10M, 100M) for key items. This enables measuring production efficiency, factory scaling, and comparing production speed across runs.

### Why This Matters
- Measures factory scaling efficiency
- Key metric for speed score calculation
- Enables production rate comparison across agent versions
- Provides concrete milestones for tracking progress

---

## Tasks

### Core Implementation
- [ ] Create `ProductionMilestoneTracker` struct
- [ ] Define standard thresholds (1k, 100k, 1M, 10M, 100M)
- [ ] Define tracked items (iron, copper, science packs)
- [ ] Implement `update()` method to check for crossed thresholds
- [ ] Record milestones to database

### ModClient Integration
- [ ] Add `get_production_stats()` tool wrapper
- [ ] Fetch cumulative production statistics
- [ ] Call production tracker in background task
- [ ] Handle production data from Factorio mod

### Factorio Mod Extension
- [ ] Add production statistics tracking endpoint
- [ ] Track cumulative production per item
- [ ] Return production stats via HTTP API

### Testing
- [ ] Unit tests for threshold crossing detection
- [ ] Integration test with database
- [ ] Test multiple simultaneous threshold crossings
- [ ] Test edge cases (reset, overflow)

---

## Acceptance Criteria

### Must Have
- ✅ Production thresholds tracked for key items
- ✅ Milestones recorded in `milestones` table
- ✅ Threshold detection accurate (no duplicates, no misses)
- ✅ Integration with ModClient and Factorio mod
- ✅ Background task checks production every 60s

### Should Have
- ✅ Support for custom thresholds per item
- ✅ Metadata includes production rate at milestone
- ✅ Handle production statistics from multiple sources
- ✅ Graceful handling of missing data

### Nice to Have
- ✅ Production rate trend analysis
- ✅ Predict time to next milestone
- ✅ Visual alerts when milestones reached

---

## Success Criteria

**Functional**:
- All threshold crossings captured
- No duplicate milestone records
- Milestones recorded with correct metadata
- Production stats queried correctly

**Quality**:
- Clean API for integrating with other modules
- Efficient threshold checking (O(1) per item)
- Good error messages
- Well-documented

**Performance**:
- Minimal overhead (< 5ms per check)
- Efficient database writes
- No polling overhead (timer-based)

---

## Implementation Guide

### ProductionMilestoneTracker Structure

`agent_server/src/telemetry/production_tracker.rs`:

```rust
use tokio_postgres::Client;
use uuid::Uuid;
use std::collections::HashMap;
use std::sync::Arc;
use tracing::{info, warn};

pub struct ProductionMilestoneTracker {
    db: Arc<Client>,
    run_id: Uuid,

    // item_name -> Vec of remaining thresholds (sorted descending)
    thresholds: HashMap<String, Vec<u64>>,

    // Track cumulative production
    cumulative_production: HashMap<String, u64>,
}

impl ProductionMilestoneTracker {
    pub fn new(db: Arc<Client>, run_id: Uuid) -> Self {
        let mut thresholds = HashMap::new();

        // Standard thresholds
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
            db,
            run_id,
            thresholds,
            cumulative_production: HashMap::new(),
        }
    }

    /// Update production counts and check for crossed thresholds
    pub async fn update(
        &mut self,
        production_stats: HashMap<String, u64>,
        game_tick: i64,
    ) -> Result<(), anyhow::Error> {
        for (item, total_produced) in production_stats {
            // Skip items we're not tracking
            if !self.thresholds.contains_key(&item) {
                continue;
            }

            // Update cumulative total
            let previous_total = self.cumulative_production
                .insert(item.clone(), total_produced)
                .unwrap_or(0);

            // Check for crossed thresholds
            if let Some(item_thresholds) = self.thresholds.get_mut(&item) {
                let crossed: Vec<u64> = item_thresholds
                    .iter()
                    .filter(|&&threshold| total_produced >= threshold && previous_total < threshold)
                    .cloned()
                    .collect();

                for threshold in crossed {
                    // Record milestone
                    self.record_milestone(
                        &item,
                        threshold,
                        total_produced,
                        game_tick,
                    )
                    .await?;

                    // Remove threshold (don't record twice)
                    item_thresholds.retain(|&t| t != threshold);
                }
            }
        }

        Ok(())
    }

    async fn record_milestone(
        &self,
        item: &str,
        threshold: u64,
        current_total: u64,
        game_tick: i64,
    ) -> Result<(), anyhow::Error> {
        let milestone_name = format!("{}-{}", item, Self::format_threshold(threshold));

        self.db
            .execute(
                "INSERT INTO milestones (
                    time, run_id, game_tick,
                    milestone_type, milestone_name, milestone_value,
                    metadata
                ) VALUES (NOW(), $1, $2, 'production', $3, $4, $5)",
                &[
                    &self.run_id,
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
            item = item,
            threshold = threshold,
            total = current_total,
            "Production milestone reached"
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

    /// Get current production totals
    pub fn get_production_totals(&self) -> &HashMap<String, u64> {
        &self.cumulative_production
    }

    /// Get remaining thresholds for an item
    pub fn remaining_thresholds(&self, item: &str) -> Option<&Vec<u64>> {
        self.thresholds.get(item)
    }
}
```

### ModClient Integration

`agent_server/src/mod_client/production.rs`:

```rust
use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionStats {
    pub items_produced: HashMap<String, u64>,
    pub items_consumed: HashMap<String, u64>,
    pub production_rates: HashMap<String, f32>,  // items per second
}

impl ModClient {
    /// Get production statistics from Factorio
    pub async fn get_production_stats(&self) -> Result<ProductionStats, anyhow::Error> {
        let response = self
            .call_tool("get_production_stats", serde_json::json!({}))
            .await?;

        Ok(serde_json::from_value(response)?)
    }
}
```

### Background Task

`agent_server/src/telemetry/production_task.rs`:

```rust
use super::ProductionMilestoneTracker;
use crate::mod_client::ModClient;
use std::sync::Arc;
use tokio::sync::Mutex;
use tokio::time::{interval, Duration};
use tracing::{error, info};

/// Start background task for periodic production milestone checking
pub async fn start_production_tracking_task(
    tracker: Arc<Mutex<ProductionMilestoneTracker>>,
    mod_client: Arc<ModClient>,
    interval_seconds: u64,
) {
    let mut ticker = interval(Duration::from_secs(interval_seconds));

    info!(
        interval_seconds = interval_seconds,
        "Production tracking task started"
    );

    loop {
        ticker.tick().await;

        // Fetch production stats
        let stats = match mod_client.get_production_stats().await {
            Ok(stats) => stats,
            Err(e) => {
                error!("Failed to fetch production stats: {}", e);
                continue;
            }
        };

        // Get current game tick
        let game_tick = mod_client.current_tick();

        // Update tracker
        let mut tracker = tracker.lock().await;
        if let Err(e) = tracker.update(stats.items_produced, game_tick).await {
            error!("Failed to update production tracker: {}", e);
        }
    }
}
```

### Factorio Mod Extension

`factorio_mod/control.lua`:

```lua
-- Initialize global production tracking
script.on_init(function()
  global.cumulative_production = global.cumulative_production or {}
  global.cumulative_consumption = global.cumulative_consumption or {}
end)

-- GET /production_stats
handlers["/production_stats"] = function(request)
  local force = game.forces.player

  -- Get production statistics (all-time cumulative)
  local items_produced = {}
  local items_consumed = {}
  local production_rates = {}

  -- Get statistics from force
  for item_name, _ in pairs(game.item_prototypes) do
    -- Get production count (all-time)
    local produced = force.item_production_statistics.input_counts[item_name] or 0
    if produced > 0 then
      items_produced[item_name] = produced
    end

    -- Get consumption count (all-time)
    local consumed = force.item_production_statistics.output_counts[item_name] or 0
    if consumed > 0 then
      items_consumed[item_name] = consumed
    end

    -- Get production rate (items per second, averaged over last 5 minutes)
    local rate = force.item_production_statistics.get_flow_count{
      name = item_name,
      input = true,
      precision_index = defines.flow_precision_index.five_seconds,
      count = true
    } or 0

    if rate > 0 then
      production_rates[item_name] = rate / 5.0  -- Convert to per-second
    end
  end

  return {
    items_produced = items_produced,
    items_consumed = items_consumed,
    production_rates = production_rates,
  }
end
```

### Integration into Main Loop

`agent_server/src/main.rs`:

```rust
use telemetry::{ProductionMilestoneTracker, start_production_tracking_task};

#[tokio::main]
async fn main() -> Result<(), anyhow::Error> {
    // ... existing setup ...

    // Initialize production tracker
    let production_tracker = Arc::new(Mutex::new(
        ProductionMilestoneTracker::new(
            Arc::clone(&db),
            telemetry.run_id(),
        )
    ));

    // Start production tracking background task (check every 60s)
    tokio::spawn(start_production_tracking_task(
        Arc::clone(&production_tracker),
        Arc::clone(&mod_client),
        60,  // Check every 60 seconds
    ));

    // Agent decision loop
    loop {
        // ... agent logic ...
    }
}
```

---

## Testing

### Unit Tests

`agent_server/tests/test_production_tracker.rs`:

```rust
#[tokio::test]
async fn test_threshold_crossing() {
    let db = connect_test_database().await;
    let run_id = Uuid::new_v4();
    let mut tracker = ProductionMilestoneTracker::new(db, run_id);

    // Initial production: 500 iron plates
    let mut production = HashMap::new();
    production.insert("iron-plate".to_string(), 500);
    tracker.update(production.clone(), 1000).await.unwrap();

    // Check no thresholds crossed yet
    assert_eq!(tracker.remaining_thresholds("iron-plate").unwrap().len(), 5);

    // Update production: 1500 iron plates (crosses 1k threshold)
    production.insert("iron-plate".to_string(), 1500);
    tracker.update(production.clone(), 5000).await.unwrap();

    // Check 1k threshold removed
    assert_eq!(tracker.remaining_thresholds("iron-plate").unwrap().len(), 4);
    assert!(!tracker.remaining_thresholds("iron-plate").unwrap().contains(&1_000));

    // Verify milestone recorded in database
    let row = db.query_one(
        "SELECT * FROM milestones
         WHERE run_id = $1 AND milestone_type = 'production' AND milestone_name = 'iron-plate-1k'",
        &[&run_id]
    )
    .await
    .unwrap();

    assert_eq!(row.get::<_, i64>("milestone_value"), 1000);
}

#[tokio::test]
async fn test_multiple_thresholds_crossed() {
    let db = connect_test_database().await;
    let run_id = Uuid::new_v4();
    let mut tracker = ProductionMilestoneTracker::new(db, run_id);

    // Jump straight to 150k (crosses 1k and 100k)
    let mut production = HashMap::new();
    production.insert("copper-plate".to_string(), 150_000);
    tracker.update(production, 10000).await.unwrap();

    // Check both thresholds crossed
    assert_eq!(tracker.remaining_thresholds("copper-plate").unwrap().len(), 3);

    // Verify both milestones in database
    let count = db.query_one(
        "SELECT COUNT(*) FROM milestones
         WHERE run_id = $1 AND milestone_type = 'production'
           AND milestone_name LIKE 'copper-plate-%'",
        &[&run_id]
    )
    .await
    .unwrap()
    .get::<_, i64>(0);

    assert_eq!(count, 2);
}

#[tokio::test]
async fn test_no_duplicate_milestones() {
    let db = connect_test_database().await;
    let run_id = Uuid::new_v4();
    let mut tracker = ProductionMilestoneTracker::new(db, run_id);

    // Cross 1k threshold
    let mut production = HashMap::new();
    production.insert("stone".to_string(), 1500);
    tracker.update(production.clone(), 1000).await.unwrap();

    // Update again with same value
    tracker.update(production.clone(), 2000).await.unwrap();

    // Update with higher value (but no new threshold)
    production.insert("stone".to_string(), 2000);
    tracker.update(production, 3000).await.unwrap();

    // Verify only one milestone recorded
    let count = db.query_one(
        "SELECT COUNT(*) FROM milestones
         WHERE run_id = $1 AND milestone_type = 'production' AND milestone_name = 'stone-1k'",
        &[&run_id]
    )
    .await
    .unwrap()
    .get::<_, i64>(0);

    assert_eq!(count, 1);
}

#[test]
fn test_threshold_formatting() {
    assert_eq!(
        ProductionMilestoneTracker::format_threshold(1_000),
        "1k"
    );
    assert_eq!(
        ProductionMilestoneTracker::format_threshold(100_000),
        "100k"
    );
    assert_eq!(
        ProductionMilestoneTracker::format_threshold(1_000_000),
        "1M"
    );
    assert_eq!(
        ProductionMilestoneTracker::format_threshold(10_000_000),
        "10M"
    );
    assert_eq!(
        ProductionMilestoneTracker::format_threshold(100_000_000),
        "100M"
    );
}
```

### Integration Test

```rust
#[tokio::test]
async fn test_production_tracking_integration() {
    let db = connect_test_database().await;
    let mod_client = create_test_mod_client().await;
    let run_id = Uuid::new_v4();

    let tracker = Arc::new(Mutex::new(
        ProductionMilestoneTracker::new(Arc::clone(&db), run_id)
    ));

    // Simulate production task
    for _ in 0..5 {
        let stats = mod_client.get_production_stats().await.unwrap();
        let game_tick = mod_client.current_tick();

        let mut tracker = tracker.lock().await;
        tracker.update(stats.items_produced, game_tick).await.unwrap();

        tokio::time::sleep(Duration::from_secs(1)).await;
    }

    // Verify milestones recorded
    let count = db.query_one(
        "SELECT COUNT(*) FROM milestones
         WHERE run_id = $1 AND milestone_type = 'production'",
        &[&run_id]
    )
    .await
    .unwrap()
    .get::<_, i64>(0);

    assert!(count > 0, "Should have recorded at least one production milestone");
}
```

---

## Definition of Done

- [ ] ProductionMilestoneTracker implemented
- [ ] Threshold crossing detection works correctly
- [ ] Milestones recorded to database with metadata
- [ ] ModClient integration complete
- [ ] Factorio mod exposes production_stats endpoint
- [ ] Background task runs every 60 seconds
- [ ] All unit tests pass
- [ ] Integration test passes
- [ ] No duplicate milestones recorded
- [ ] Documentation complete

---

## Notes

### Threshold Selection Rationale

**1k**: Early game milestone (first small-scale production)
**100k**: Mid game milestone (first medium factory)
**1M**: Late game milestone (large-scale production)
**10M**: Mega-base milestone (very large factory)
**100M**: Extreme milestone (massive mega-base)

### Tracked Items

Focus on fundamental resources and science packs:
- **Base resources**: iron, copper, stone, coal
- **Science packs**: All 5 types (red, green, blue, purple, yellow)

### Storage Estimates

With 9 tracked items and 5 thresholds each:
- Max 45 production milestones per run
- ~5KB storage per run
- Negligible storage impact

### Query Examples

```sql
-- Time to first 1k iron plates across runs
SELECT
    r.agent_version,
    r.started_at,
    m.time as milestone_time,
    EXTRACT(EPOCH FROM (m.time - r.started_at)) as seconds_to_1k
FROM agent_runs r
JOIN milestones m ON r.run_id = m.run_id
WHERE m.milestone_type = 'production'
  AND m.milestone_name = 'iron-plate-1k'
ORDER BY seconds_to_1k;

-- Production milestone timeline
SELECT
    time,
    milestone_name,
    milestone_value,
    metadata->>'current_total' as total
FROM milestones
WHERE run_id = $1
  AND milestone_type = 'production'
ORDER BY time;
```

---

## References

- [docs/evaluation/MILESTONE_TRACKING.md](../docs/evaluation/MILESTONE_TRACKING.md#production-milestones)
- [docs/evaluation/SCORING_ALGORITHM.md](../docs/evaluation/SCORING_ALGORITHM.md#dimension-2-speed-score)
- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md#milestone-tracking)
