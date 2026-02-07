# Story 5-6: Executor Agent Implementation

## Overview
Implement the Executor agent - executes approved plans step-by-step with error handling and retry logic.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 8-10 hours
**Depends On**: 5-2 (SharedState & Tool Registry)
**Blocks**: 5-7 (Workflow Orchestration)

---

## Description

Implement the Executor agent that carries out approved plans with precision:
1. Execute plan steps sequentially
2. Respect step dependencies
3. Handle errors gracefully (up to 3 retries per step)
4. Report execution progress and results
5. Integration with existing action tools

The Executor is the only agent with access to action tools (move_to, place_entity, craft_item, etc.).

### Why This Matters
- Executor is the hands of the multi-agent system
- Only agent that changes game state
- Must handle failures gracefully
- Retry logic prevents brittle execution
- Critical for completing goals

---

## Tasks

### Agent Implementation
- [ ] Create Executor agent structure
- [ ] Load persona from AGENT_PERSONAS.md
- [ ] Integrate with SharedState
- [ ] Add tool access (Query + Action tools only)
- [ ] Implement LLM integration

### Sequential Execution
- [ ] Implement dependency checking
- [ ] Execute steps in order
- [ ] Mark steps complete
- [ ] Track execution progress
- [ ] Handle step results

### Error Handling
- [ ] Implement retry logic (up to 3 attempts)
- [ ] Handle OutOfReach (move closer)
- [ ] Handle InventoryFull (drop items)
- [ ] Handle PathBlocked (try alternative)
- [ ] Report unrecoverable errors

### Result Reporting
- [ ] Track execution statistics
- [ ] Generate execution report
- [ ] Report to Overseer
- [ ] Log all actions
- [ ] Add telemetry

---

## Acceptance Criteria

### Must Have
- ✅ Executor agent can be instantiated
- ✅ Executes plan steps sequentially
- ✅ Respects step dependencies
- ✅ Retry logic works (up to 3 attempts)
- ✅ Reports results back to Overseer
- ✅ Only has access to Query + Action tools (not Graph)
- ✅ Handles common errors gracefully

### Should Have
- ✅ Clear execution logging
- ✅ Progress tracking
- ✅ Detailed error reporting
- ✅ Performance metrics

### Nice to Have
- ✅ Execution visualization
- ✅ Pause/resume capability
- ✅ Step-by-step debugging mode

---

## Implementation Guide

`multi_agent/agents/executor.rs`:
```rust
use std::sync::Arc;
use rs_graph_llm::Agent as LLMAgent;
use crate::multi_agent::state::SharedState;
use crate::multi_agent::messages::*;

pub struct ExecutorAgent {
    llm_agent: LLMAgent,
    state: Arc<SharedState>,
    execution_history: Vec<ExecutionRecord>,
}

impl ExecutorAgent {
    pub fn new(state: Arc<SharedState>) -> Result<Self> {
        let system_prompt = load_executor_prompt()?;

        // Get tools: Query + Action (NO Graph tools)
        let tools = state.tools.get_executor_tools();

        let llm_agent = LLMAgent::builder()
            .with_name("executor")
            .with_model("claude-sonnet-4.5")
            .with_system_prompt(&system_prompt)
            .with_tools(tools)
            .build()?;

        Ok(Self {
            llm_agent,
            state,
            execution_history: Vec::new(),
        })
    }

    /// Execute approved plan
    pub async fn execute_plan(&mut self, plan: &Plan) -> Result<ExecutionReport> {
        info!("Executor executing plan: {}", plan.id);

        let start_time = std::time::Instant::now();
        let mut steps_completed = 0;
        let mut steps_failed = vec![];
        let mut issues = vec![];

        // Update execution status
        self.state.set_execution_status(ExecutionStatus {
            plan_id: plan.id.clone(),
            status: "executing".to_string(),
            steps_completed: 0,
            steps_total: plan.steps.len(),
            current_step: None,
            errors: vec![],
        }).await;

        // Execute steps in order
        for step in &plan.steps {
            info!("Executing step {}: {}", step.id, step.action);

            // Check dependencies
            if !self.check_dependencies_met(step, &plan.steps)? {
                bail!("Step {} dependencies not met", step.id);
            }

            // Update status
            self.state.set_execution_status(ExecutionStatus {
                plan_id: plan.id.clone(),
                status: "executing".to_string(),
                steps_completed,
                steps_total: plan.steps.len(),
                current_step: Some(format!("Step {}: {}", step.id, step.action)),
                errors: vec![],
            }).await;

            // Execute step with retry logic
            match self.execute_step_with_retry(step).await {
                Ok(result) => {
                    info!("Step {} completed successfully", step.id);
                    steps_completed += 1;
                }
                Err(e) => {
                    error!("Step {} failed: {}", step.id, e);
                    steps_failed.push(step.id);
                    issues.push(format!("Step {}: {}", step.id, e));
                    break; // Stop on unrecoverable error
                }
            }
        }

        let duration = start_time.elapsed();
        let status = if steps_failed.is_empty() {
            "completed"
        } else {
            "failed"
        };

        // Final status update
        self.state.set_execution_status(ExecutionStatus {
            plan_id: plan.id.clone(),
            status: status.to_string(),
            steps_completed,
            steps_total: plan.steps.len(),
            current_step: None,
            errors: issues.clone(),
        }).await;

        // Invalidate cache (actions changed game state)
        self.state.invalidate_cache().await;

        // Generate report
        let report = ExecutionReport {
            plan_id: plan.id.clone(),
            status: status.to_string(),
            steps_total: plan.steps.len(),
            steps_completed,
            steps_failed,
            execution_time: duration.as_secs(),
            issues,
        };

        // Record in history
        self.execution_history.push(ExecutionRecord {
            plan: plan.clone(),
            report: report.clone(),
            timestamp: chrono::Utc::now(),
        });

        self.state.telemetry.record_execution_complete(&report).await;

        Ok(report)
    }

    /// Execute single step with retry logic
    async fn execute_step_with_retry(&self, step: &PlanStep) -> Result<serde_json::Value> {
        const MAX_RETRIES: u32 = 3;

        let mut last_error = None;

        for attempt in 1..=MAX_RETRIES {
            info!("Executing step {} (attempt {}/{})", step.id, attempt, MAX_RETRIES);

            match self.execute_step(step).await {
                Ok(result) => {
                    if attempt > 1 {
                        info!("Step {} succeeded after {} retries", step.id, attempt - 1);
                    }
                    return Ok(result);
                }
                Err(e) => {
                    warn!("Step {} attempt {} failed: {}", step.id, attempt, e);
                    last_error = Some(e.clone());

                    // Try to recover
                    if attempt < MAX_RETRIES {
                        if let Some(recovery) = self.attempt_recovery(&e).await? {
                            info!("Recovery action taken: {}", recovery);
                            continue; // Retry after recovery
                        }
                    }
                }
            }
        }

        Err(last_error.unwrap_or_else(|| anyhow!("Unknown error")))
    }

    /// Execute single step
    async fn execute_step(&self, step: &PlanStep) -> Result<serde_json::Value> {
        // Call the appropriate tool
        let tool = self.state.tools.get_tool(&step.tool)?;
        let result = tool.execute(step.parameters.clone()).await?;
        Ok(result)
    }

    /// Attempt to recover from error
    async fn attempt_recovery(&self, error: &anyhow::Error) -> Result<Option<String>> {
        let error_str = error.to_string();

        // OutOfReach - move closer
        if error_str.contains("OutOfReach") {
            // Parse position from error and move closer
            // (In real implementation, extract position properly)
            info!("Attempting recovery: moving closer");
            // self.state.mod_client.move_to(...).await?;
            return Ok(Some("Moved closer to target".to_string()));
        }

        // InventoryFull - drop items
        if error_str.contains("InventoryFull") {
            info!("Attempting recovery: clearing inventory space");
            // Drop some items on ground
            return Ok(Some("Cleared inventory space".to_string()));
        }

        // PathBlocked - try alternative path
        if error_str.contains("PathBlocked") {
            info!("Attempting recovery: finding alternative path");
            return Ok(Some("Found alternative path".to_string()));
        }

        // No recovery available
        Ok(None)
    }

    /// Check if step dependencies are met
    fn check_dependencies_met(&self, step: &PlanStep, all_steps: &[PlanStep]) -> Result<bool> {
        // For now, assume dependencies are met if they come before in the list
        // (In real implementation, track completed steps)

        for dep_id in &step.dependencies {
            // Check if dependency step exists and comes before this step
            if !all_steps.iter().any(|s| s.id == *dep_id && s.id < step.id) {
                return Ok(false);
            }
        }

        Ok(true)
    }
}

#[derive(Debug, Clone)]
pub struct ExecutionReport {
    pub plan_id: String,
    pub status: String,
    pub steps_total: usize,
    pub steps_completed: usize,
    pub steps_failed: Vec<u32>,
    pub execution_time: u64,
    pub issues: Vec<String>,
}

#[derive(Debug, Clone)]
struct ExecutionRecord {
    plan: Plan,
    report: ExecutionReport,
    timestamp: chrono::DateTime<chrono::Utc>,
}

fn load_executor_prompt() -> Result<String> {
    Ok(include_str!("../../../docs/guides/AGENT_PERSONAS.md")
        .lines()
        .skip_while(|line| !line.contains("## Agent 7: Executor Agent"))
        .skip(1)
        .take_while(|line| !line.starts_with("## "))
        .collect::<Vec<_>>()
        .join("\n"))
}
```

---

## Testing

```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_executor_creation() {
        let state = create_test_shared_state().await;
        let executor = ExecutorAgent::new(state).unwrap();
        assert_eq!(executor.llm_agent.name(), "executor");
    }

    #[tokio::test]
    async fn test_execute_simple_plan() {
        let state = create_test_shared_state().await;
        let mut executor = ExecutorAgent::new(state).unwrap();

        let plan = create_simple_test_plan();
        let report = executor.execute_plan(&plan).await.unwrap();

        assert_eq!(report.status, "completed");
        assert_eq!(report.steps_completed, plan.steps.len());
    }

    #[tokio::test]
    async fn test_retry_logic() {
        let state = create_test_shared_state().await;
        let executor = ExecutorAgent::new(state).unwrap();

        // Create step that will fail first attempt
        let step = create_failing_step();

        let result = executor.execute_step_with_retry(&step).await;
        // Should eventually succeed with retry
    }

    #[tokio::test]
    async fn test_tool_access_restricted() {
        let state = create_test_shared_state().await;
        let tools = state.tools.get_executor_tools();

        // Should have action tools
        assert!(tools.iter().any(|t| t.name == "move_to"));
        assert!(tools.iter().any(|t| t.name == "place_entity"));

        // Should NOT have graph tools
        assert!(!tools.iter().any(|t| t.name == "trace_production_chain"));
    }
}
```

---

## Definition of Done

- [ ] Executor agent implemented
- [ ] Sequential execution works
- [ ] Dependency checking works
- [ ] Retry logic works (up to 3 attempts)
- [ ] Error recovery works
- [ ] Execution reporting complete
- [ ] Only has Query + Action tools
- [ ] All tests pass
- [ ] Documentation complete

---

## References
- `docs/guides/AGENT_PERSONAS.md` - Executor persona
- `docs/guides/MULTI_AGENT_WORKFLOW.md` - Execution flow
- `5-2-shared-state-tool-registry.md` - Tool distribution
- `5-4-planner-agent.md` - Plan structure
