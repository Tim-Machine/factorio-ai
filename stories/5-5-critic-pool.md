# Story 5-5: Critic Pool Implementation

## Overview
Implement all 4 critic agents (Efficiency, Logistics, Root Cause, Visionary) with parallel review execution.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 10-12 hours
**Depends On**: 5-2 (SharedState & Tool Registry)
**Blocks**: 5-7 (Workflow Orchestration)

---

## Description

Implement the complete critic pool with all 4 specialized critics:
1. **Efficiency Critic** - Resource optimization and ratios
2. **Logistics Critic** - Buildability and feasibility
3. **Root Cause Critic** - Problem diagnosis
4. **Visionary Critic** - Strategic planning and future-proofing

All critics review plans in **parallel** and submit arguments with votes.

### Why This Matters
- Critics provide diverse perspectives on plans
- Parallel execution keeps workflow fast
- Each critic has specialized knowledge domain
- Vote + argument system enables informed decisions
- Visionary's game-phase detection critical for appropriate standards

---

## Tasks

### Infrastructure
- [ ] Create base Critic trait
- [ ] Implement parallel execution framework
- [ ] Create review aggregation node
- [ ] Add vote counting logic

### Efficiency Critic (Agent 3)
- [ ] Implement Efficiency Critic agent
- [ ] Load persona from AGENT_PERSONAS.md
- [ ] Add resource ratio calculations
- [ ] Add efficiency metrics
- [ ] Test approval/rejection logic

### Logistics Critic (Agent 4)
- [ ] Implement Logistics Critic agent
- [ ] Load persona from AGENT_PERSONAS.md
- [ ] Add distance/reachability checks
- [ ] Add inventory validation
- [ ] Test buildability verification

### Root Cause Critic (Agent 5)
- [ ] Implement Root Cause Critic agent
- [ ] Load persona from AGENT_PERSONAS.md
- [ ] Add problem diagnosis logic
- [ ] Add bottleneck detection
- [ ] Test with misdiagnosed problems

### Visionary Critic (Agent 6)
- [ ] Implement Visionary Critic agent
- [ ] Load persona from AGENT_PERSONAS.md
- [ ] Add game phase detection (research-based)
- [ ] Implement leniency modes (PRE-AUTO, EARLY, MID, LATE)
- [ ] Add future task creation
- [ ] Add resource conflict detection (oil, uranium)
- [ ] Test phase-appropriate standards

### Integration
- [ ] Connect all critics to workflow
- [ ] Test parallel execution
- [ ] Verify review aggregation
- [ ] Add telemetry for each critic

---

## Acceptance Criteria

### Must Have
- ✅ All 4 critics can be instantiated
- ✅ Critics review plans in parallel
- ✅ Each critic produces vote + argument
- ✅ Visionary detects game phase correctly
- ✅ Leniency modes work (strict in late game, lenient early)
- ✅ Future task creation works
- ✅ Review aggregation collects all 4 reviews
- ✅ All critics have correct tool access

### Should Have
- ✅ Critics use data to support arguments
- ✅ Arguments are clear and actionable
- ✅ Visionary identifies resource conflicts
- ✅ Root Cause identifies misdiagnosis
- ✅ Proper error handling

### Nice to Have
- ✅ Critics learn from past reviews
- ✅ Argument quality metrics tracked
- ✅ Visualization of critic perspectives

---

## Success Criteria

**Functional**:
- All critics work independently
- Parallel execution completes in < 15s
- Reviews are properly formatted
- Vote counting is accurate

**Quality**:
- Arguments are well-reasoned
- Data supports claims
- Recommendations are actionable
- Clear critic differentiation

**Performance**:
- Parallel execution faster than sequential
- Each critic completes in < 10s
- No race conditions
- Efficient tool usage

---

## Implementation Guide

### Base Critic Trait

`multi_agent/agents/critics/mod.rs`:
```rust
use async_trait::async_trait;
use crate::multi_agent::messages::{Plan, CriticReview};
use anyhow::Result;

#[async_trait]
pub trait Critic: Send + Sync {
    /// Get critic ID
    fn id(&self) -> &str;

    /// Review a plan
    async fn review(&mut self, plan: &Plan) -> Result<CriticReview>;
}

// Export all critics
pub mod efficiency;
pub mod logistics;
pub mod root_cause;
pub mod visionary;

pub use efficiency::EfficiencyCritic;
pub use logistics::LogisticsCritic;
pub use root_cause::RootCauseCritic;
pub use visionary::VisionaryCritic;
```

### Efficiency Critic

`multi_agent/agents/critics/efficiency.rs`:
```rust
use std::sync::Arc;
use rs_graph_llm::Agent as LLMAgent;
use crate::multi_agent::state::SharedState;
use crate::multi_agent::messages::*;
use super::Critic;

pub struct EfficiencyCritic {
    llm_agent: LLMAgent,
    state: Arc<SharedState>,
}

impl EfficiencyCritic {
    pub fn new(state: Arc<SharedState>) -> Result<Self> {
        let system_prompt = load_efficiency_critic_prompt()?;
        let tools = state.tools.get_critic_tools();

        let llm_agent = LLMAgent::builder()
            .with_name("efficiency_critic")
            .with_model("claude-sonnet-4.5")
            .with_system_prompt(&system_prompt)
            .with_tools(tools)
            .build()?;

        Ok(Self { llm_agent, state })
    }
}

#[async_trait]
impl Critic for EfficiencyCritic {
    fn id(&self) -> &str {
        "efficiency_critic"
    }

    async fn review(&mut self, plan: &Plan) -> Result<CriticReview> {
        let prompt = format!(
            r#"Review this plan from an efficiency perspective.

PLAN:
{}

Focus on:
- Resource efficiency
- Production ratios
- ROI and cost-effectiveness
- Whether simpler alternatives exist

Respond with JSON:
{{
  "vote": "YAY" | "NAY",
  "argument": "Main reasoning (2-3 sentences)",
  "concerns": ["concern1", "concern2"],
  "data_points": ["data1", "data2"],
  "alternative": "More efficient approach (if NAY)" | null
}}
"#,
            serde_json::to_string_pretty(plan)?
        );

        let response = self.llm_agent.execute(&prompt).await?;
        let review = self.parse_review(&response)?;

        self.state.telemetry.record_review_submitted(&review).await;
        Ok(review)
    }
}

impl EfficiencyCritic {
    fn parse_review(&self, response: &str) -> Result<CriticReview> {
        // Parse JSON from response
        let json_str = extract_json(response)?;
        let parsed: serde_json::Value = serde_json::from_str(json_str)?;

        Ok(CriticReview {
            critic_id: "efficiency_critic".to_string(),
            vote: match parsed["vote"].as_str() {
                Some("YAY") => Vote::YAY,
                Some("NAY") => Vote::NAY,
                _ => bail!("Invalid vote"),
            },
            argument: parsed["argument"].as_str().unwrap_or("").to_string(),
            concerns: parse_string_array(&parsed["concerns"]),
            data_points: parse_string_array(&parsed["data_points"]),
            game_phase: None,
            future_task: None,
            alternative: parsed["alternative"].as_str().map(String::from),
        })
    }
}
```

### Visionary Critic (Most Complex)

`multi_agent/agents/critics/visionary.rs`:
```rust
use std::sync::Arc;
use rs_graph_llm::Agent as LLMAgent;
use crate::multi_agent::state::SharedState;
use crate::multi_agent::messages::*;
use super::Critic;

pub struct VisionaryCritic {
    llm_agent: LLMAgent,
    state: Arc<SharedState>,
}

impl VisionaryCritic {
    pub fn new(state: Arc<SharedState>) -> Result<Self> {
        let system_prompt = load_visionary_critic_prompt()?;
        let tools = state.tools.get_critic_tools();

        let llm_agent = LLMAgent::builder()
            .with_name("visionary_critic")
            .with_model("claude-sonnet-4.5")
            .with_system_prompt(&system_prompt)
            .with_tools(tools)
            .build()?;

        Ok(Self { llm_agent, state })
    }

    /// Detect game phase based on research status
    async fn detect_game_phase(&self) -> Result<GamePhase> {
        let research = self.state.get_research_status().await?;

        // Check research milestones
        if research.completed.contains(&"production-science-pack".to_string()) {
            Ok(GamePhase::LateGame)
        } else if research.completed.contains(&"oil-processing".to_string()) {
            Ok(GamePhase::MidGame)
        } else if research.completed.contains(&"automation".to_string()) {
            Ok(GamePhase::EarlyGame)
        } else {
            Ok(GamePhase::PreAutomation)
        }
    }

    fn get_leniency_mode(&self, phase: &GamePhase) -> LeniencyMode {
        match phase {
            GamePhase::PreAutomation => LeniencyMode::VeryLenient,
            GamePhase::EarlyGame => LeniencyMode::Lenient,
            GamePhase::MidGame => LeniencyMode::Balanced,
            GamePhase::LateGame => LeniencyMode::Strict,
        }
    }
}

#[async_trait]
impl Critic for VisionaryCritic {
    fn id(&self) -> &str {
        "visionary_critic"
    }

    async fn review(&mut self, plan: &Plan) -> Result<CriticReview> {
        // Detect game phase
        let game_phase = self.detect_game_phase().await?;
        let leniency = self.get_leniency_mode(&game_phase);

        let prompt = format!(
            r#"Review this plan from a strategic/long-term perspective.

PLAN:
{}

GAME PHASE: {:?}
LENIENCY MODE: {:?}

Apply phase-appropriate standards:
- PRE-AUTOMATION: Very lenient, approve almost anything
- EARLY GAME: Lenient, flag issues for later
- MID GAME: Balanced, start enforcing good practices
- LATE GAME: Strict, demand optimization

Check for:
- Resource conflicts (building on only oil/uranium)
- Future bottlenecks
- Strategic positioning
- Scalability (10x for MID, 100x for LATE)

Respond with JSON:
{{
  "vote": "YAY" | "NAY",
  "game_phase": "PRE-AUTOMATION" | "EARLY GAME" | "MID GAME" | "LATE GAME",
  "leniency_mode": "VERY LENIENT" | "LENIENT" | "BALANCED" | "STRICT",
  "argument": "Main reasoning (2-3 sentences)",
  "concerns": ["concern1"],
  "data_points": ["data1"],
  "criticality": "CRITICAL" | "WARNING" | "INFO",
  "future_task": {{
    "description": "Task description",
    "reason": "Why needed",
    "priority": "high" | "medium" | "low",
    "trigger": "When to do it"
  }} | null,
  "alternative": "Strategic alternative (if NAY)" | null
}}
"#,
            serde_json::to_string_pretty(plan)?,
            game_phase,
            leniency,
        );

        let response = self.llm_agent.execute(&prompt).await?;
        let review = self.parse_review(&response)?;

        self.state.telemetry.record_review_submitted(&review).await;
        Ok(review)
    }
}

impl VisionaryCritic {
    fn parse_review(&self, response: &str) -> Result<CriticReview> {
        let json_str = extract_json(response)?;
        let parsed: serde_json::Value = serde_json::from_str(json_str)?;

        let future_task = if let Some(task_data) = parsed["future_task"].as_object() {
            Some(FutureTask {
                description: task_data["description"].as_str().unwrap_or("").to_string(),
                reason: task_data["reason"].as_str().unwrap_or("").to_string(),
                priority: task_data["priority"].as_str().unwrap_or("low").to_string(),
                trigger: task_data["trigger"].as_str().unwrap_or("").to_string(),
                estimated_cost: task_data.get("estimated_cost")
                    .and_then(|v| v.as_str())
                    .unwrap_or("unknown").to_string(),
            })
        } else {
            None
        };

        Ok(CriticReview {
            critic_id: "visionary_critic".to_string(),
            vote: match parsed["vote"].as_str() {
                Some("YAY") => Vote::YAY,
                Some("NAY") => Vote::NAY,
                _ => bail!("Invalid vote"),
            },
            argument: parsed["argument"].as_str().unwrap_or("").to_string(),
            concerns: parse_string_array(&parsed["concerns"]),
            data_points: parse_string_array(&parsed["data_points"]),
            game_phase: Some(parsed["game_phase"].as_str().unwrap_or("UNKNOWN").to_string()),
            future_task,
            alternative: parsed["alternative"].as_str().map(String::from),
        })
    }
}

#[derive(Debug, Clone)]
enum GamePhase {
    PreAutomation,
    EarlyGame,
    MidGame,
    LateGame,
}

#[derive(Debug, Clone)]
enum LeniencyMode {
    VeryLenient,
    Lenient,
    Balanced,
    Strict,
}
```

### Parallel Execution

`multi_agent/critic_pool.rs`:
```rust
use std::sync::Arc;
use tokio::task::JoinSet;
use crate::multi_agent::agents::critics::*;
use crate::multi_agent::state::SharedState;
use crate::multi_agent::messages::{Plan, CriticReview};

pub struct CriticPool {
    efficiency: EfficiencyCritic,
    logistics: LogisticsCritic,
    root_cause: RootCauseCritic,
    visionary: VisionaryCritic,
}

impl CriticPool {
    pub fn new(state: Arc<SharedState>) -> Result<Self> {
        Ok(Self {
            efficiency: EfficiencyCritic::new(state.clone())?,
            logistics: LogisticsCritic::new(state.clone())?,
            root_cause: RootCauseCritic::new(state.clone())?,
            visionary: VisionaryCritic::new(state.clone())?,
        })
    }

    /// Review plan with all critics in parallel
    pub async fn review_plan(&mut self, plan: &Plan) -> Result<Vec<CriticReview>> {
        info!("Critic pool reviewing plan: {}", plan.id);

        let mut join_set = JoinSet::new();

        // Spawn parallel reviews
        let plan1 = plan.clone();
        let mut efficiency = self.efficiency.clone();
        join_set.spawn(async move {
            efficiency.review(&plan1).await
        });

        let plan2 = plan.clone();
        let mut logistics = self.logistics.clone();
        join_set.spawn(async move {
            logistics.review(&plan2).await
        });

        let plan3 = plan.clone();
        let mut root_cause = self.root_cause.clone();
        join_set.spawn(async move {
            root_cause.review(&plan3).await
        });

        let plan4 = plan.clone();
        let mut visionary = self.visionary.clone();
        join_set.spawn(async move {
            visionary.review(&plan4).await
        });

        // Collect results
        let mut reviews = Vec::new();
        while let Some(result) = join_set.join_next().await {
            let review = result??;
            reviews.push(review);
        }

        info!("All {} critics completed review", reviews.len());
        Ok(reviews)
    }
}
```

---

## Testing

```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_all_critics_instantiate() {
        let state = create_test_shared_state().await;

        let efficiency = EfficiencyCritic::new(state.clone()).unwrap();
        let logistics = LogisticsCritic::new(state.clone()).unwrap();
        let root_cause = RootCauseCritic::new(state.clone()).unwrap();
        let visionary = VisionaryCritic::new(state.clone()).unwrap();

        assert_eq!(efficiency.id(), "efficiency_critic");
        assert_eq!(logistics.id(), "logistics_critic");
        assert_eq!(root_cause.id(), "root_cause_critic");
        assert_eq!(visionary.id(), "visionary_critic");
    }

    #[tokio::test]
    async fn test_parallel_review() {
        let state = create_test_shared_state().await;
        let mut pool = CriticPool::new(state).unwrap();

        let plan = create_test_plan();

        let start = std::time::Instant::now();
        let reviews = pool.review_plan(&plan).await.unwrap();
        let duration = start.elapsed();

        assert_eq!(reviews.len(), 4);
        // Parallel should be faster than 4x sequential
        assert!(duration.as_secs() < 40); // Generous upper bound
    }

    #[tokio::test]
    async fn test_visionary_game_phase_detection() {
        let state = create_test_shared_state().await;
        let visionary = VisionaryCritic::new(state.clone()).unwrap();

        // Set research status to early game
        mock_research_status(state.clone(), vec!["automation"]).await;

        let phase = visionary.detect_game_phase().await.unwrap();
        assert!(matches!(phase, GamePhase::EarlyGame));
    }
}
```

---

## Definition of Done

- [ ] All 4 critics implemented
- [ ] System prompts loaded from AGENT_PERSONAS.md
- [ ] Parallel execution works
- [ ] Game phase detection works
- [ ] Leniency modes function correctly
- [ ] Future task creation works
- [ ] All unit tests pass
- [ ] Integration tests pass
- [ ] Documentation complete

---

## References
- `docs/guides/AGENT_PERSONAS.md` - All critic personas
- `docs/guides/MULTI_AGENT_WORKFLOW.md` - Workflow details
- `5-2-shared-state-tool-registry.md` - Tool access
- `5-3-overseer-agent.md` - Review consumer
