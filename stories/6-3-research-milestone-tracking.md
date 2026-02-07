# Story 6-3: Research Milestone Tracking

## Overview
Implement research milestone tracking to measure agent's progression through the technology tree.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 4-6 hours
**Depends On**: 6-2 (TelemetryCollector)
**Blocks**: 6-5 (Scoring Algorithm)

---

## Description

Track when agent starts and completes research, recording duration and metadata. Use research milestones to detect game phase transitions (Pre-Automation → Early Game → Mid Game → Late Game → End Game).

### Why This Matters
- Key indicator of agent progress
- Defines game phases for Visionary critic
- Enables comparison of research efficiency across runs
- Critical for speed score calculation

---

## Tasks

### Core Implementation
- [ ] Create `ResearchMilestoneTracker` struct
- [ ] Implement `on_research_started()` method
- [ ] Implement `on_research_completed()` method
- [ ] Calculate research duration (ticks → seconds)
- [ ] Store milestone in database

### ModClient Integration
- [ ] Add `get_research_status()` tool wrapper
- [ ] Detect research start events (progress > 0 but not tracked)
- [ ] Detect research completion events
- [ ] Handle multiple researches in queue

### Game Phase Detection
- [ ] Implement `get_current_game_phase()` based on completed research
- [ ] Define phase transition thresholds
- [ ] Make available to Visionary critic

### Testing
- [ ] Unit tests for duration calculation
- [ ] Integration test with database
- [ ] Test research start/complete detection
- [ ] Test game phase detection

---

## Acceptance Criteria

### Must Have
- ✅ Research start tracked in `milestone_tracking` table
- ✅ Research completion recorded in `milestones` table
- ✅ Duration calculated correctly (ticks → seconds)
- ✅ Game phase detection works
- ✅ Integrated with ModClient

### Should Have
- ✅ Handle research cancellation
- ✅ Track research queue
- ✅ Metadata includes research cost
- ✅ Multiple concurrent researches handled

### Nice to Have
- ✅ Research efficiency score (time vs baseline)
- ✅ Research dependencies tracked
- ✅ Visualize tech tree progress

---

## Success Criteria

**Functional**:
- All research start/complete events captured
- Duration accurate within 1 second
- Game phase transitions detected correctly
- No duplicate milestones

**Quality**:
- Clean API for other modules
- Handles edge cases (cancel, queue)
- Good error messages
- Well-documented

**Performance**:
- Minimal overhead (< 5ms per check)
- Efficient database queries
- No polling (event-driven)

---

## Implementation Guide

### ResearchMilestoneTracker

`agent_server/src/telemetry/research_tracker.rs`:

```rust
use super::models::*;
use tokio_postgres::Client;
use uuid::Uuid;
use std::sync::Arc;
use tracing::{info, warn};

pub struct ResearchMilestoneTracker {
    db: Arc<Client>,
    run_id: Uuid,
}

impl ResearchMilestoneTracker {
    pub fn new(db: Arc<Client>, run_id: Uuid) -> Self {
        Self { db, run_id }
    }

    /// Record research started
    pub async fn on_research_started(
        &self,
        tech_name: &str,
        game_tick: i64,
    ) -> Result<(), anyhow::Error> {
        // Insert into staging table
        self.db
            .execute(
                "INSERT INTO milestone_tracking (
                    run_id, milestone_type, milestone_key,
                    started_at, started_at_timestamp
                ) VALUES ($1, 'research', $2, $3, NOW())
                ON CONFLICT (run_id, milestone_type, milestone_key)
                DO UPDATE SET
                    started_at = EXCLUDED.started_at,
                    started_at_timestamp = EXCLUDED.started_at_timestamp,
                    completed = FALSE",
                &[&self.run_id, &tech_name, &game_tick],
            )
            .await?;

        info!(
            tech = tech_name,
            game_tick,
            "Research milestone started"
        );

        Ok(())
    }

    /// Record research completed
    pub async fn on_research_completed(
        &self,
        tech_name: &str,
        game_tick: i64,
        metadata: Option<serde_json::Value>,
    ) -> Result<(), anyhow::Error> {
        // Fetch start time
        let row = self
            .db
            .query_opt(
                "SELECT started_at, started_at_timestamp
                 FROM milestone_tracking
                 WHERE run_id = $1 AND milestone_type = 'research' AND milestone_key = $2
                   AND completed = FALSE",
                &[&self.run_id, &tech_name],
            )
            .await?;

        let (started_at_tick, started_at_timestamp) = if let Some(row) = row {
            (
                row.get::<_, i64>("started_at"),
                row.get::<_, chrono::DateTime<chrono::Utc>>("started_at_timestamp"),
            )
        } else {
            warn!(
                tech = tech_name,
                "Research completed but no start tracked, using 0 duration"
            );
            (game_tick, chrono::Utc::now())
        };

        // Calculate duration
        let duration_ticks = game_tick - started_at_tick;
        let duration_seconds = duration_ticks / 60; // 60 ticks = 1 second

        // Record milestone
        self.db
            .execute(
                "INSERT INTO milestones (
                    time, run_id, game_tick,
                    milestone_type, milestone_name,
                    started_at, duration_seconds,
                    metadata
                ) VALUES (NOW(), $1, $2, 'research', $3, $4, $5, $6)",
                &[
                    &self.run_id,
                    &game_tick,
                    &tech_name,
                    &started_at_timestamp,
                    &(duration_seconds as i32),
                    &metadata.unwrap_or_else(|| serde_json::json!({})),
                ],
            )
            .await?;

        // Mark as completed
        self.db
            .execute(
                "UPDATE milestone_tracking
                 SET completed = TRUE
                 WHERE run_id = $1 AND milestone_type = 'research' AND milestone_key = $2",
                &[&self.run_id, &tech_name],
            )
            .await?;

        info!(
            tech = tech_name,
            duration_seconds,
            "Research milestone completed"
        );

        Ok(())
    }

    /// Get completed research for current run
    pub async fn get_completed_research(&self) -> Result<Vec<String>, anyhow::Error> {
        let rows = self
            .db
            .query(
                "SELECT milestone_name
                 FROM milestones
                 WHERE run_id = $1 AND milestone_type = 'research'
                 ORDER BY time",
                &[&self.run_id],
            )
            .await?;

        Ok(rows
            .into_iter()
            .map(|row| row.get::<_, String>("milestone_name"))
            .collect())
    }

    /// Determine current game phase based on research
    pub async fn get_current_game_phase(&self) -> Result<GamePhase, anyhow::Error> {
        let completed = self.get_completed_research().await?;

        // Check phase transitions (reverse order)
        if completed.contains(&"rocket-silo".to_string()) {
            return Ok(GamePhase::EndGame);
        }
        if completed.contains(&"production-science-pack".to_string()) {
            return Ok(GamePhase::LateGame);
        }
        if completed.contains(&"oil-processing".to_string()) {
            return Ok(GamePhase::MidGame);
        }
        if completed.contains(&"automation".to_string()) {
            return Ok(GamePhase::EarlyGame);
        }

        Ok(GamePhase::PreAutomation)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum GamePhase {
    PreAutomation,
    EarlyGame,
    MidGame,
    LateGame,
    EndGame,
}

impl GamePhase {
    pub fn as_str(&self) -> &str {
        match self {
            GamePhase::PreAutomation => "Pre-Automation",
            GamePhase::EarlyGame => "Early Game",
            GamePhase::MidGame => "Mid Game",
            GamePhase::LateGame => "Late Game",
            GamePhase::EndGame => "End Game",
        }
    }

    /// Get Visionary critic leniency level for this phase
    pub fn visionary_leniency(&self) -> &str {
        match self {
            GamePhase::PreAutomation => "VERY_LENIENT",
            GamePhase::EarlyGame => "LENIENT",
            GamePhase::MidGame => "BALANCED",
            GamePhase::LateGame => "STRICT",
            GamePhase::EndGame => "UNCOMPROMISING",
        }
    }
}
```

### ModClient Integration

`agent_server/src/mod_client/research.rs`:

```rust
use crate::telemetry::ResearchMilestoneTracker;
use std::sync::Arc;

impl ModClient {
    /// Get current research status
    pub async fn get_research_status(&self) -> Result<ResearchStatus, anyhow::Error> {
        let response = self
            .call_tool("get_research_status", serde_json::json!({}))
            .await?;

        Ok(serde_json::from_value(response)?)
    }

    /// Check for research events and record milestones
    pub async fn check_research_events(
        &self,
        tracker: &ResearchMilestoneTracker,
        last_status: &Option<ResearchStatus>,
    ) -> Result<Option<ResearchStatus>, anyhow::Error> {
        let current_status = self.get_research_status().await?;

        // Check for newly started research
        if let Some(ref tech) = current_status.current_research {
            let is_new_research = if let Some(ref last) = last_status {
                last.current_research.as_ref() != Some(tech) || last.progress < 0.01
            } else {
                true
            };

            if is_new_research && current_status.progress > 0.0 && current_status.progress < 0.1 {
                // Research just started
                tracker
                    .on_research_started(tech, self.current_tick())
                    .await?;
            }
        }

        // Check for completed research
        if let Some(ref completed_tech) = current_status.recently_completed {
            tracker
                .on_research_completed(
                    completed_tech,
                    self.current_tick(),
                    Some(serde_json::json!({
                        "research_rate": current_status.research_rate,
                    })),
                )
                .await?;
        }

        Ok(Some(current_status))
    }
}

#[derive(Debug, Clone, serde::Deserialize)]
pub struct ResearchStatus {
    pub current_research: Option<String>,
    pub progress: f32,
    pub research_rate: f32,
    pub recently_completed: Option<String>,
}
```

### Integration into Agent Loop

`agent_server/src/main.rs`:

```rust
use telemetry::ResearchMilestoneTracker;

#[tokio::main]
async fn main() -> Result<(), anyhow::Error> {
    // ... existing setup ...

    let research_tracker = ResearchMilestoneTracker::new(
        Arc::clone(&db),
        telemetry.run_id(),
    );

    let mut last_research_status: Option<ResearchStatus> = None;

    // Agent decision loop
    loop {
        // Check for research events (every decision)
        last_research_status = mod_client
            .check_research_events(&research_tracker, &last_research_status)
            .await?;

        // Get current game phase for Visionary critic
        let game_phase = research_tracker.get_current_game_phase().await?;

        // Pass game phase to Visionary critic
        let visionary_prompt = format!(
            "Game Phase: {} (Leniency: {})\n\n{}",
            game_phase.as_str(),
            game_phase.visionary_leniency(),
            VISIONARY_BASE_PROMPT
        );

        // ... agent decision logic ...
    }
}
```

### Tool Addition to ModClient

Factorio mod needs to expose research status:

`factorio_mod/control.lua`:

```lua
-- GET /research_status
handlers["/research_status"] = function(request)
  local force = game.forces.player

  local current_research = nil
  local progress = 0
  local research_rate = 0
  local recently_completed = nil

  if force.current_research then
    current_research = force.current_research.name
    progress = force.research_progress

    -- Calculate research rate (packs per second)
    local labs = game.surfaces[1].find_entities_filtered{type = "lab"}
    research_rate = #labs * (1 / force.current_research.research_unit_energy) * 60
  end

  -- Check for recently completed research (last 5 seconds)
  local last_tick = global.last_research_check_tick or 0
  local current_tick = game.tick

  if current_tick - last_tick < 300 then  -- 5 seconds
    for tech_name, tech in pairs(force.technologies) do
      if tech.researched and not global.researched_techs[tech_name] then
        recently_completed = tech_name
        global.researched_techs[tech_name] = true
        break
      end
    end
  end

  global.last_research_check_tick = current_tick

  return {
    current_research = current_research,
    progress = progress,
    research_rate = research_rate,
    recently_completed = recently_completed,
  }
end
```

---

## Testing

### Unit Tests

```rust
#[tokio::test]
async fn test_research_milestone() {
    let db = connect_test_database().await;
    let run_id = Uuid::new_v4();
    let tracker = ResearchMilestoneTracker::new(db, run_id);

    // Start research at tick 1000
    tracker.on_research_started("automation", 1000).await.unwrap();

    // Complete research at tick 11800 (180 seconds later)
    tracker
        .on_research_completed("automation", 11800, None)
        .await
        .unwrap();

    // Verify milestone recorded
    let completed = tracker.get_completed_research().await.unwrap();
    assert!(completed.contains(&"automation".to_string()));

    // Verify game phase
    let phase = tracker.get_current_game_phase().await.unwrap();
    assert_eq!(phase, GamePhase::EarlyGame);
}

#[tokio::test]
async fn test_game_phase_progression() {
    let db = connect_test_database().await;
    let run_id = Uuid::new_v4();
    let tracker = ResearchMilestoneTracker::new(db, run_id);

    // Pre-Automation
    assert_eq!(
        tracker.get_current_game_phase().await.unwrap(),
        GamePhase::PreAutomation
    );

    // Complete automation → Early Game
    tracker.on_research_completed("automation", 10000, None).await.unwrap();
    assert_eq!(
        tracker.get_current_game_phase().await.unwrap(),
        GamePhase::EarlyGame
    );

    // Complete oil-processing → Mid Game
    tracker.on_research_completed("oil-processing", 50000, None).await.unwrap();
    assert_eq!(
        tracker.get_current_game_phase().await.unwrap(),
        GamePhase::MidGame
    );
}
```

---

## Definition of Done

- [ ] ResearchMilestoneTracker implemented
- [ ] Research start/complete tracking works
- [ ] Duration calculated correctly
- [ ] Game phase detection works
- [ ] ModClient integration complete
- [ ] Factorio mod exposes research_status endpoint
- [ ] All unit tests pass
- [ ] Documentation complete

---

## References

- [docs/evaluation/MILESTONE_TRACKING.md](../docs/evaluation/MILESTONE_TRACKING.md#research-milestones)
- [docs/guides/AGENT_PERSONAS.md](../docs/guides/AGENT_PERSONAS.md) - Visionary game phase awareness
