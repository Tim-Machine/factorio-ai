# Story 5-8: Iteration & Feedback Loops

## Overview
Implement revision cycles, iteration limits, deadlock detection, and escalation handling.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 4-6 hours
**Depends On**: 5-7 (Workflow Orchestration)
**Blocks**: 5-9, 5-10

---

## Description

Implement the feedback loop mechanisms that allow the system to iterate and improve:
1. Revision cycles (Overseer → Planner → Critics → Overseer loop)
2. Iteration limit (max 3 revisions)
3. Deadlock detection (circular feedback)
4. Escalation handling (when iterations fail)

Prevents infinite loops and ensures forward progress.

---

## Tasks

- [ ] Track revision count per plan
- [ ] Implement max iteration limit (3)
- [ ] Detect deadlock conditions
- [ ] Implement escalation logic
- [ ] Add revision history tracking
- [ ] Handle revision feedback
- [ ] Test iteration scenarios
- [ ] Add telemetry for iterations

---

## Acceptance Criteria

### Must Have
- ✅ Revision cycles work (loop back to Planner)
- ✅ Max 3 iterations enforced
- ✅ Deadlock detection works
- ✅ Escalation triggers after limit
- ✅ Revision history tracked

---

## Implementation Guide

`multi_agent/iteration.rs`:
```rust
use std::sync::Arc;
use crate::multi_agent::state::SharedState;
use crate::multi_agent::messages::*;

pub struct IterationManager {
    state: Arc<SharedState>,
    max_iterations: u32,
}

impl IterationManager {
    pub fn new(state: Arc<SharedState>) -> Self {
        Self {
            state,
            max_iterations: 3,
        }
    }

    /// Check if iteration limit reached
    pub fn is_iteration_limit_reached(&self, plan: &Plan) -> bool {
        let version = self.extract_version_number(&plan.id);
        version >= self.max_iterations
    }

    /// Detect deadlock (circular feedback)
    pub fn detect_deadlock(&self, plan_history: &[Plan]) -> bool {
        if plan_history.len() < 3 {
            return false;
        }

        // Check if we're seeing the same issues repeatedly
        // (Simple heuristic: if last 3 plans have similar structure)
        let recent = &plan_history[plan_history.len() - 3..];

        // Compare step counts (if oscillating, likely deadlock)
        let step_counts: Vec<usize> = recent.iter().map(|p| p.steps.len()).collect();

        // If step count is oscillating, might be deadlock
        if step_counts.windows(2).all(|w| w[0] != w[1]) {
            warn!("Potential deadlock detected: step counts oscillating");
            return true;
        }

        false
    }

    /// Handle escalation
    pub async fn escalate(&self, reason: &str) -> Result<EscalationAction> {
        warn!("Escalating: {}", reason);

        // Options:
        // 1. Break goal into smaller sub-goals
        // 2. Simplify requirements
        // 3. Ask user for input
        // 4. Abort goal

        Ok(EscalationAction::SimplifyGoal)
    }

    fn extract_version_number(&self, plan_id: &str) -> u32 {
        // Extract version from plan_id (e.g., "plan_001_v2" → 2)
        if let Some(v_pos) = plan_id.rfind("_v") {
            let version_str = &plan_id[v_pos + 2..];
            version_str.parse().unwrap_or(1)
        } else {
            1
        }
    }
}

#[derive(Debug, Clone)]
pub enum EscalationAction {
    SimplifyGoal,
    BreakIntoSubGoals,
    RequestUserInput,
    AbortGoal,
}
```

### Workflow Integration

```rust
impl MultiAgentWorkflow {
    pub async fn execute_with_iterations(&mut self, goal: &str) -> Result<ExecutionReport> {
        let iteration_mgr = IterationManager::new(self.state.clone());
        let mut iteration_count = 0;

        loop {
            iteration_count += 1;
            info!("Iteration {}", iteration_count);

            // Execute one cycle
            match self.execute_cycle().await {
                Ok(report) if report.status == "completed" => {
                    return Ok(report);
                }
                Ok(_) => {
                    // Check iteration limit
                    if iteration_count >= 3 {
                        warn!("Iteration limit reached");
                        return iteration_mgr.escalate("Max iterations reached").await?;
                    }

                    // Check deadlock
                    if iteration_mgr.detect_deadlock(&self.get_plan_history()) {
                        warn!("Deadlock detected");
                        return iteration_mgr.escalate("Deadlock").await?;
                    }

                    // Continue to next iteration
                    continue;
                }
                Err(e) => {
                    return Err(e);
                }
            }
        }
    }
}
```

---

## Testing

```rust
#[tokio::test]
async fn test_iteration_limit() {
    let state = create_test_shared_state().await;
    let mgr = IterationManager::new(state);

    let plan = Plan {
        id: "plan_001_v3".to_string(),
        // ...
    };

    assert!(mgr.is_iteration_limit_reached(&plan));
}

#[tokio::test]
async fn test_deadlock_detection() {
    let state = create_test_shared_state().await;
    let mgr = IterationManager::new(state);

    let history = vec![
        create_plan_with_steps(10),
        create_plan_with_steps(5),
        create_plan_with_steps(10),
    ];

    assert!(mgr.detect_deadlock(&history));
}
```

---

## Definition of Done

- [ ] Iteration tracking implemented
- [ ] Max iterations enforced
- [ ] Deadlock detection works
- [ ] Escalation logic implemented
- [ ] All tests pass
- [ ] Documentation complete

---

## References
- `docs/guides/MULTI_AGENT_WORKFLOW.md` - Iteration details
