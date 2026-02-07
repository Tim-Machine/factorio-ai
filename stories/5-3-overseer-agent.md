# Story 5-3: Overseer Agent Implementation

## Overview
Implement the Overseer agent - the decision-maker and goal-setter for the multi-agent system.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 8-10 hours
**Depends On**: 5-2 (SharedState & Tool Registry)
**Blocks**: 5-7 (Workflow Orchestration)

---

## Description

Implement the Overseer agent with full decision-making capabilities:
1. Goal setting and tracking
2. Plan review and decision-making (APPROVE/REJECT/REVISE/INVESTIGATE)
3. Weighing critic arguments
4. Goal transition logic
5. Integration with existing goal system

The Overseer is the central decision-maker with final authority over all actions.

### Why This Matters
- Overseer is the brain of the multi-agent system
- Makes final decisions based on critic arguments
- Manages goal lifecycle
- Prevents deadlocks and resolves conflicts
- Required for workflow orchestration

---

## Tasks

### Agent Implementation
- [ ] Create Overseer agent structure
- [ ] Load persona from AGENT_PERSONAS.md
- [ ] Integrate with SharedState
- [ ] Add tool access (Query + Graph + Knowledge + Validation)
- [ ] Implement LLM integration

### Goal Management
- [ ] Implement goal setting logic
- [ ] Track goal history
- [ ] Monitor goal progress
- [ ] Handle goal transitions
- [ ] Integrate with existing goal system

### Decision Making
- [ ] Implement APPROVE decision path
- [ ] Implement REJECT decision path
- [ ] Implement REVISE decision path
- [ ] Implement INVESTIGATE decision path
- [ ] Add decision logging and telemetry

### Critic Argument Weighing
- [ ] Receive and parse critic reviews
- [ ] Analyze vote distribution
- [ ] Evaluate argument quality
- [ ] Identify fundamental flaws
- [ ] Make informed decisions

### Integration
- [ ] Connect to Planner (delegate goals)
- [ ] Connect to Critic Pool (receive reviews)
- [ ] Connect to Executor (send approved plans)
- [ ] Add comprehensive logging
- [ ] Add telemetry hooks

---

## Acceptance Criteria

### Must Have
- ✅ Overseer agent can be instantiated
- ✅ Can set and track goals
- ✅ Receives critic reviews correctly
- ✅ Makes all 4 types of decisions (APPROVE/REJECT/REVISE/INVESTIGATE)
- ✅ Delegates goals to Planner
- ✅ Sends approved plans to Executor
- ✅ Integrates with SharedState
- ✅ All tools accessible and working

### Should Have
- ✅ Decision rationale is clear and logged
- ✅ Handles edge cases (all critics disagree, etc.)
- ✅ Tracks decision quality metrics
- ✅ Can override critics with justification
- ✅ Proper error handling

### Nice to Have
- ✅ Learns from past decisions
- ✅ Adjusts decision thresholds over time
- ✅ Provides decision explanations to user

---

## Success Criteria

**Functional**:
- All decision types work correctly
- Goal transitions are smooth
- Critic reviews are properly evaluated
- Plans are correctly routed

**Quality**:
- Decisions are well-reasoned
- Clear logging of decision process
- Proper error handling
- Good test coverage

**Performance**:
- Decision-making < 5 seconds (with LLM)
- No blocking on I/O
- Efficient critic review processing

---

## Implementation Guide

### Overseer Agent Structure

`multi_agent/agents/overseer.rs`:
```rust
use std::sync::Arc;
use rs_graph_llm::Agent as LLMAgent;
use crate::multi_agent::state::SharedState;
use crate::multi_agent::messages::*;
use anyhow::{Result, bail};

/// Overseer Agent - Final decision maker
pub struct OverseerAgent {
    /// rs-graph-llm agent
    llm_agent: LLMAgent,

    /// Shared state
    state: Arc<SharedState>,

    /// Decision history (for learning)
    decision_history: Vec<DecisionRecord>,
}

impl OverseerAgent {
    pub fn new(state: Arc<SharedState>) -> Result<Self> {
        // Load system prompt from AGENT_PERSONAS.md
        let system_prompt = load_overseer_prompt()?;

        // Get tools from registry
        let tools = state.tools.get_overseer_tools();

        // Create LLM agent
        let llm_agent = LLMAgent::builder()
            .with_name("overseer")
            .with_model("claude-sonnet-4.5")
            .with_system_prompt(&system_prompt)
            .with_tools(tools)
            .with_temperature(1.0)
            .build()?;

        Ok(Self {
            llm_agent,
            state,
            decision_history: Vec::new(),
        })
    }

    /// Set a new goal
    pub async fn set_goal(&mut self, goal_description: &str) -> Result<Goal> {
        // Query current game state
        let player_info = self.state.get_player_info().await?;
        let research_status = self.state.get_research_status().await?;

        // Create goal structure
        let goal = Goal {
            id: uuid::Uuid::new_v4().to_string(),
            description: goal_description.to_string(),
            success_criteria: json!({}), // TODO: LLM can help define this
            priority: "high".to_string(),
            context: json!({
                "player_position": player_info.position,
                "research_status": research_status,
            }),
            created_at: chrono::Utc::now(),
        };

        // Store in shared state
        self.state.set_goal(goal.clone()).await?;

        info!("Overseer set goal: {}", goal_description);
        self.state.telemetry.record_goal_set(&goal).await;

        Ok(goal)
    }

    /// Review plan and critic arguments, make decision
    pub async fn review_plan_and_decide(&mut self) -> Result<OverseerDecision> {
        // Get current plan
        let plan = self.state.get_plan().await
            .ok_or_else(|| anyhow!("No plan to review"))?;

        // Get all critic reviews
        let reviews = self.state.get_reviews().await;

        if reviews.len() != 4 {
            bail!("Expected 4 critic reviews, got {}", reviews.len());
        }

        // Analyze vote distribution
        let vote_summary = self.analyze_votes(&reviews);

        // Build prompt for LLM
        let decision_prompt = self.build_decision_prompt(&plan, &reviews, &vote_summary);

        // Call LLM to make decision
        let response = self.llm_agent.execute(&decision_prompt).await?;

        // Parse decision
        let decision = self.parse_decision(&response)?;

        // Record decision
        let record = DecisionRecord {
            decision: decision.clone(),
            plan_id: plan.id.clone(),
            reviews: reviews.clone(),
            timestamp: chrono::Utc::now(),
        };
        self.decision_history.push(record);

        // Log decision
        info!("Overseer decision: {:?}", decision.decision_type);
        self.state.telemetry.record_decision(&decision).await;

        Ok(decision)
    }

    /// Analyze vote distribution
    fn analyze_votes(&self, reviews: &[CriticReview]) -> VoteSummary {
        let yay_count = reviews.iter().filter(|r| matches!(r.vote, Vote::YAY)).count();
        let nay_count = reviews.iter().filter(|r| matches!(r.vote, Vote::NAY)).count();

        VoteSummary {
            yay: yay_count,
            nay: nay_count,
            unanimous: yay_count == 4 || nay_count == 4,
            strong_consensus: yay_count >= 3 || nay_count >= 3,
            split: yay_count == 2 && nay_count == 2,
        }
    }

    /// Build decision prompt for LLM
    fn build_decision_prompt(
        &self,
        plan: &Plan,
        reviews: &[CriticReview],
        vote_summary: &VoteSummary,
    ) -> String {
        format!(
            r#"You are the Overseer. Review this plan and make a decision.

PLAN:
{}

CRITIC REVIEWS:
Vote Summary: {} YAY, {} NAY (unanimous: {}, split: {})

{}

YOUR TASK:
1. Read all critic arguments carefully
2. Weigh the evidence and reasoning
3. Make a decision: APPROVE, REJECT, REVISE, or INVESTIGATE

Consider:
- Which critic arguments are most compelling?
- Is one critic identifying a fundamental flaw?
- Do you have additional context?
- What's the risk/reward?

Respond with JSON:
{{
  "decision": "APPROVE" | "REJECT" | "REVISE" | "INVESTIGATE",
  "reasoning": "Your clear explanation (2-4 sentences)",
  "key_factors": ["Factor 1", "Factor 2", ...],
  "feedback_to_planner": "Specific guidance (if REJECT or REVISE)" | null,
  "queries_to_run": ["query1", "query2"] | null
}}
"#,
            serde_json::to_string_pretty(&plan).unwrap(),
            vote_summary.yay,
            vote_summary.nay,
            vote_summary.unanimous,
            vote_summary.split,
            self.format_reviews(reviews),
        )
    }

    /// Format reviews for prompt
    fn format_reviews(&self, reviews: &[CriticReview]) -> String {
        reviews.iter().enumerate().map(|(i, review)| {
            format!(
                "{}. {} (Vote: {:?})\n   Argument: {}\n   Concerns: {:?}\n   Data: {:?}\n",
                i + 1,
                review.critic_id,
                review.vote,
                review.argument,
                review.concerns,
                review.data_points,
            )
        }).collect::<Vec<_>>().join("\n")
    }

    /// Parse LLM response into decision
    fn parse_decision(&self, response: &str) -> Result<OverseerDecision> {
        // Extract JSON from response
        let json_str = if let Some(start) = response.find('{') {
            if let Some(end) = response.rfind('}') {
                &response[start..=end]
            } else {
                bail!("Invalid JSON in response");
            }
        } else {
            bail!("No JSON found in response");
        };

        let parsed: serde_json::Value = serde_json::from_str(json_str)?;

        let decision_type = match parsed["decision"].as_str() {
            Some("APPROVE") => DecisionType::Approve,
            Some("REJECT") => {
                let feedback = parsed["feedback_to_planner"]
                    .as_str()
                    .ok_or_else(|| anyhow!("REJECT needs feedback"))?
                    .to_string();
                DecisionType::Reject { feedback }
            }
            Some("REVISE") => {
                let feedback = parsed["feedback_to_planner"]
                    .as_str()
                    .ok_or_else(|| anyhow!("REVISE needs feedback"))?
                    .to_string();
                DecisionType::Revise { feedback }
            }
            Some("INVESTIGATE") => {
                let queries: Vec<String> = parsed["queries_to_run"]
                    .as_array()
                    .ok_or_else(|| anyhow!("INVESTIGATE needs queries"))?
                    .iter()
                    .filter_map(|q| q.as_str().map(String::from))
                    .collect();
                DecisionType::Investigate { queries }
            }
            _ => bail!("Invalid decision type"),
        };

        Ok(OverseerDecision {
            decision_type,
            reasoning: parsed["reasoning"].as_str().unwrap_or("").to_string(),
            key_factors: parsed["key_factors"]
                .as_array()
                .map(|arr| {
                    arr.iter()
                        .filter_map(|v| v.as_str().map(String::from))
                        .collect()
                })
                .unwrap_or_default(),
        })
    }

    /// Execute INVESTIGATE queries
    pub async fn investigate(&mut self, queries: Vec<String>) -> Result<Vec<serde_json::Value>> {
        let mut results = Vec::new();

        for query_str in queries {
            info!("Overseer investigating: {}", query_str);

            // Parse query and execute
            // Format: "tool_name(param1=value1, param2=value2)"
            let result = self.execute_query(&query_str).await?;
            results.push(result);
        }

        Ok(results)
    }

    /// Execute a single query
    async fn execute_query(&self, query_str: &str) -> Result<serde_json::Value> {
        // Simple parser for queries like "get_production_stats(item='iron-plate')"
        // In real implementation, use proper parser or let LLM handle it

        if query_str.starts_with("get_production_stats") {
            let item = self.extract_param(query_str, "item")?;
            let stats = self.state.get_production_stats(&item).await?;
            Ok(serde_json::to_value(stats)?)
        } else if query_str.starts_with("find_bottlenecks") {
            let zone = self.extract_param(query_str, "zone").ok();
            let bottlenecks = self.state.mod_client.find_bottlenecks(zone).await?;
            Ok(serde_json::to_value(bottlenecks)?)
        } else {
            bail!("Unknown query: {}", query_str);
        }
    }

    fn extract_param(&self, query: &str, param_name: &str) -> Result<String> {
        // Simple param extraction (in real impl, use proper parser)
        let pattern = format!("{}='", param_name);
        if let Some(start) = query.find(&pattern) {
            let start = start + pattern.len();
            if let Some(end) = query[start..].find('\'') {
                return Ok(query[start..start + end].to_string());
            }
        }
        bail!("Param {} not found in query", param_name);
    }

    /// Check if goal is achieved
    pub async fn check_goal_achieved(&self) -> Result<bool> {
        let goal = self.state.get_goal().await
            .ok_or_else(|| anyhow!("No current goal"))?;

        // Query game state to check success criteria
        // This is goal-specific logic
        // For now, simplified check

        // Example: Check if execution completed successfully
        if let Some(status) = self.state.get_execution_status().await {
            if status.status == "completed" {
                info!("Goal achieved: {}", goal.description);
                return Ok(true);
            }
        }

        Ok(false)
    }

    /// Transition to next goal
    pub async fn transition_to_next_goal(&mut self) -> Result<Option<Goal>> {
        // Archive current goal
        let current = self.state.get_goal().await;

        // Determine next goal based on game state and strategy
        // For now, return None (manual goal setting)
        // In future, AI can determine next goals autonomously

        Ok(None)
    }
}

#[derive(Debug, Clone)]
pub struct VoteSummary {
    pub yay: usize,
    pub nay: usize,
    pub unanimous: bool,
    pub strong_consensus: bool,
    pub split: bool,
}

#[derive(Debug, Clone)]
pub struct OverseerDecision {
    pub decision_type: DecisionType,
    pub reasoning: String,
    pub key_factors: Vec<String>,
}

#[derive(Debug, Clone)]
pub enum DecisionType {
    Approve,
    Reject { feedback: String },
    Revise { feedback: String },
    Investigate { queries: Vec<String> },
}

#[derive(Debug, Clone)]
struct DecisionRecord {
    decision: OverseerDecision,
    plan_id: String,
    reviews: Vec<CriticReview>,
    timestamp: chrono::DateTime<chrono::Utc>,
}

/// Load overseer system prompt
fn load_overseer_prompt() -> Result<String> {
    // Load from AGENT_PERSONAS.md or hardcode
    Ok(include_str!("../../../docs/guides/AGENT_PERSONAS.md")
        .lines()
        .skip_while(|line| !line.contains("## Agent 1: Overseer Agent"))
        .skip(1)
        .take_while(|line| !line.contains("## Agent 2:"))
        .collect::<Vec<_>>()
        .join("\n"))
}
```

### Message Types

Add to `multi_agent/messages.rs`:
```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DelegateGoalMessage {
    pub goal: Goal,
    pub context: serde_json::Value,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DecisionMessage {
    pub plan_id: String,
    pub decision: DecisionType,
    pub reasoning: String,
    pub feedback: Option<String>,
}
```

---

## Testing

### Unit Tests

```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_overseer_creation() {
        let state = create_test_shared_state().await;
        let overseer = OverseerAgent::new(state).unwrap();

        assert_eq!(overseer.llm_agent.name(), "overseer");
    }

    #[tokio::test]
    async fn test_goal_setting() {
        let state = create_test_shared_state().await;
        let mut overseer = OverseerAgent::new(state.clone()).unwrap();

        let goal = overseer.set_goal("Test goal").await.unwrap();

        assert_eq!(goal.description, "Test goal");

        // Verify stored in shared state
        let stored = state.get_goal().await.unwrap();
        assert_eq!(stored.id, goal.id);
    }

    #[tokio::test]
    async fn test_vote_analysis() {
        let state = create_test_shared_state().await;
        let overseer = OverseerAgent::new(state).unwrap();

        let reviews = vec![
            create_test_review("critic1", Vote::YAY),
            create_test_review("critic2", Vote::YAY),
            create_test_review("critic3", Vote::YAY),
            create_test_review("critic4", Vote::NAY),
        ];

        let summary = overseer.analyze_votes(&reviews);

        assert_eq!(summary.yay, 3);
        assert_eq!(summary.nay, 1);
        assert!(summary.strong_consensus);
        assert!(!summary.unanimous);
        assert!(!summary.split);
    }

    #[tokio::test]
    async fn test_decision_approve_unanimous() {
        let state = create_test_shared_state().await;
        let mut overseer = OverseerAgent::new(state.clone()).unwrap();

        // Set up plan
        let plan = create_test_plan();
        state.set_plan(plan).await.unwrap();

        // Add unanimous YAY reviews
        for i in 1..=4 {
            state.add_review(create_test_review(&format!("critic{}", i), Vote::YAY)).await.unwrap();
        }

        // Make decision
        let decision = overseer.review_plan_and_decide().await.unwrap();

        // Should approve
        assert!(matches!(decision.decision_type, DecisionType::Approve));
    }

    #[tokio::test]
    async fn test_decision_reject_unanimous() {
        let state = create_test_shared_state().await;
        let mut overseer = OverseerAgent::new(state.clone()).unwrap();

        let plan = create_test_plan();
        state.set_plan(plan).await.unwrap();

        // Add unanimous NAY reviews
        for i in 1..=4 {
            let mut review = create_test_review(&format!("critic{}", i), Vote::NAY);
            review.concerns = vec!["Fundamental flaw detected".to_string()];
            state.add_review(review).await.unwrap();
        }

        let decision = overseer.review_plan_and_decide().await.unwrap();

        // Should reject
        assert!(matches!(decision.decision_type, DecisionType::Reject { .. }));
    }

    #[tokio::test]
    async fn test_decision_split_vote() {
        let state = create_test_shared_state().await;
        let mut overseer = OverseerAgent::new(state.clone()).unwrap();

        let plan = create_test_plan();
        state.set_plan(plan).await.unwrap();

        // Add split reviews (2 YAY, 2 NAY)
        state.add_review(create_test_review("critic1", Vote::YAY)).await.unwrap();
        state.add_review(create_test_review("critic2", Vote::YAY)).await.unwrap();
        state.add_review(create_test_review("critic3", Vote::NAY)).await.unwrap();
        state.add_review(create_test_review("critic4", Vote::NAY)).await.unwrap();

        let decision = overseer.review_plan_and_decide().await.unwrap();

        // Overseer must break tie
        assert!(matches!(
            decision.decision_type,
            DecisionType::Approve | DecisionType::Revise { .. } | DecisionType::Investigate { .. }
        ));
    }

    #[tokio::test]
    async fn test_investigate_queries() {
        let state = create_test_shared_state().await;
        let mut overseer = OverseerAgent::new(state).unwrap();

        let queries = vec![
            "get_production_stats(item='iron-plate')".to_string(),
        ];

        let results = overseer.investigate(queries).await.unwrap();

        assert_eq!(results.len(), 1);
    }

    fn create_test_review(critic_id: &str, vote: Vote) -> CriticReview {
        CriticReview {
            critic_id: critic_id.to_string(),
            vote,
            argument: "Test argument".to_string(),
            concerns: vec![],
            data_points: vec![],
            game_phase: None,
            future_task: None,
            alternative: None,
        }
    }

    fn create_test_plan() -> Plan {
        Plan {
            id: "test_plan".to_string(),
            goal: "Test goal".to_string(),
            steps: vec![],
            resources_required: std::collections::HashMap::new(),
            expected_time: 60,
            reasoning: "Test reasoning".to_string(),
        }
    }
}
```

### Integration Test

```rust
#[tokio::test]
async fn test_overseer_complete_workflow() {
    // Create full system
    let state = create_test_shared_state().await;
    let mut overseer = OverseerAgent::new(state.clone()).await.unwrap();

    // 1. Set goal
    let goal = overseer.set_goal("Automate iron production").await.unwrap();
    assert_eq!(state.get_goal().await.unwrap().id, goal.id);

    // 2. (Planner would create plan - simulated)
    let plan = create_test_plan();
    state.set_plan(plan).await.unwrap();

    // 3. (Critics would review - simulated)
    for i in 1..=4 {
        state.add_review(create_test_review(&format!("critic{}", i), Vote::YAY)).await.unwrap();
    }

    // 4. Overseer decides
    let decision = overseer.review_plan_and_decide().await.unwrap();
    assert!(matches!(decision.decision_type, DecisionType::Approve));

    // 5. (Executor would execute - simulated)
    state.set_execution_status(ExecutionStatus {
        plan_id: "test_plan".to_string(),
        status: "completed".to_string(),
        steps_completed: 5,
        steps_total: 5,
        current_step: None,
        errors: vec![],
    }).await;

    // 6. Check goal achieved
    let achieved = overseer.check_goal_achieved().await.unwrap();
    assert!(achieved);
}
```

---

## Definition of Done

- [ ] Overseer agent structure implemented
- [ ] System prompt loaded from AGENT_PERSONAS.md
- [ ] Goal management works (set, track, transition)
- [ ] All 4 decision types work (APPROVE/REJECT/REVISE/INVESTIGATE)
- [ ] Vote analysis implemented
- [ ] Critic argument weighing works
- [ ] Integration with SharedState complete
- [ ] Tool access verified
- [ ] All unit tests pass
- [ ] Integration tests pass
- [ ] Comprehensive logging
- [ ] Telemetry hooks added
- [ ] Documentation complete
- [ ] Code follows guidelines

---

## Notes

### Decision Priority

When weighing critic arguments, Overseer should consider:

1. **Unanimous votes** - Strong signal, usually follow
2. **Root Cause Critic concerns** - Often identifies misdiagnosed problems
3. **Critical severity issues** - Block immediately
4. **Data-backed arguments** - Trust evidence over opinion
5. **Game phase context** - Visionary's leniency modes matter

### Override Scenarios

Overseer CAN override critics when:
- Has additional context critics lack
- Unanimous NAY but issue is actually minor
- Time pressure demands "good enough now"
- One critic identifies flaw others missed

### Learning from Decisions

Track decision outcomes:
- If APPROVE → Plan succeeds: Good decision
- If APPROVE → Plan fails: Learn what was missed
- If REJECT → New plan succeeds: Good decision
- If REJECT → Still failing: Misdiagnosed problem

---

## References
- `docs/guides/AGENT_PERSONAS.md` - Overseer persona and system prompt
- `docs/guides/MULTI_AGENT_WORKFLOW.md` - Workflow details
- `5-2-shared-state-tool-registry.md` - SharedState structure
- `5-4-planner-agent.md` - Planner interface
- `5-5-critic-pool.md` - Critic review format
