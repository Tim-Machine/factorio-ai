# Story 5-7: Workflow Graph & Orchestration

## Overview
Define complete workflow graph in rs-graph-llm and implement orchestration logic for all 7 agents.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 6-8 hours
**Depends On**: 5-3, 5-4, 5-5, 5-6 (all agents)
**Blocks**: 5-8, 5-9, 5-10

---

## Description

Create the complete workflow graph that orchestrates all 7 agents:
1. Define workflow edges (Overseer → Planner → Critics → Overseer → Executor)
2. Implement conditional routing (APPROVE → Executor, REJECT → Planner)
3. Create message routing and aggregation
4. Implement critic vote aggregation node
5. Handle parallel critic execution

This is the glue that connects all agents into a cohesive system.

---

## Tasks

- [ ] Define complete workflow graph
- [ ] Implement conditional edges
- [ ] Create critic aggregation node
- [ ] Add message routing
- [ ] Implement parallel critic execution
- [ ] Add workflow execution loop
- [ ] Handle workflow state management
- [ ] Add comprehensive logging
- [ ] Add telemetry hooks

---

## Acceptance Criteria

### Must Have
- ✅ Complete workflow graph defined
- ✅ All agents connected correctly
- ✅ Conditional routing works (APPROVE/REJECT/REVISE/INVESTIGATE)
- ✅ Critics execute in parallel
- ✅ Reviews properly aggregated
- ✅ Messages route correctly between agents
- ✅ Workflow executes end-to-end

---

## Implementation Guide

`multi_agent/workflow.rs`:
```rust
use std::sync::Arc;
use rs_graph_llm::{WorkflowBuilder, WorkflowGraph};
use crate::multi_agent::state::SharedState;
use crate::multi_agent::agents::*;

pub struct MultiAgentWorkflow {
    workflow: WorkflowGraph,
    state: Arc<SharedState>,
}

impl MultiAgentWorkflow {
    pub fn new(state: Arc<SharedState>) -> Result<Self> {
        // Create all agents
        let overseer = OverseerAgent::new(state.clone())?;
        let planner = PlannerAgent::new(state.clone())?;
        let critic_pool = CriticPool::new(state.clone())?;
        let executor = ExecutorAgent::new(state.clone())?;

        // Build workflow graph
        let workflow = WorkflowBuilder::new()
            // Entry point
            .set_entry_point("overseer")

            // Overseer → Planner
            .add_node("overseer", overseer)
            .add_node("planner", planner)
            .add_edge("overseer", "planner", "delegate_goal")

            // Planner → Critics (parallel)
            .add_node("critic_pool", critic_pool)
            .add_edge("planner", "critic_pool", "review_plan")

            // Critics → Overseer
            .add_edge("critic_pool", "overseer", "submit_reviews")

            // Overseer conditional routing
            .add_conditional_edge("overseer", |decision| {
                match decision.decision_type {
                    DecisionType::Approve => "executor",
                    DecisionType::Reject { .. } => "planner",
                    DecisionType::Revise { .. } => "planner",
                    DecisionType::Investigate { .. } => "overseer", // Loop back
                }
            })

            // Executor → Overseer (report results)
            .add_node("executor", executor)
            .add_edge("executor", "overseer", "execution_complete")

            .build()?;

        Ok(Self { workflow, state })
    }

    /// Execute workflow for a goal
    pub async fn execute_goal(&mut self, goal_description: &str) -> Result<ExecutionReport> {
        info!("Starting workflow for goal: {}", goal_description);

        // Set initial goal
        let goal = self.create_goal(goal_description).await?;

        // Execute workflow
        let result = self.workflow.execute(json!({
            "goal": goal
        })).await?;

        // Extract execution report
        let report = serde_json::from_value(result)?;

        Ok(report)
    }

    async fn create_goal(&self, description: &str) -> Result<Goal> {
        Ok(Goal {
            id: uuid::Uuid::new_v4().to_string(),
            description: description.to_string(),
            success_criteria: json!({}),
            priority: "high".to_string(),
            context: json!({}),
            created_at: chrono::Utc::now(),
        })
    }
}
```

### Critic Aggregation Node

```rust
pub struct CriticAggregationNode {
    state: Arc<SharedState>,
}

impl CriticAggregationNode {
    pub async fn aggregate_reviews(&self) -> Result<Vec<CriticReview>> {
        // Wait for all 4 critics to submit reviews
        let reviews = self.state.get_reviews().await;

        while reviews.len() < 4 {
            tokio::time::sleep(tokio::time::Duration::from_millis(100)).await;
            reviews = self.state.get_reviews().await;
        }

        Ok(reviews)
    }
}
```

---

## Testing

```rust
#[tokio::test]
async fn test_complete_workflow() {
    let state = create_test_shared_state().await;
    let mut workflow = MultiAgentWorkflow::new(state).unwrap();

    let report = workflow.execute_goal("Automate iron production").await.unwrap();

    assert_eq!(report.status, "completed");
}
```

---

## Definition of Done

- [ ] Workflow graph defined
- [ ] All agents connected
- [ ] Conditional routing works
- [ ] Parallel execution works
- [ ] End-to-end test passes
- [ ] Documentation complete

---

## References
- `docs/guides/MULTI_AGENT_WORKFLOW.md` - Complete workflow specification
- rs-graph-llm documentation
