# Story 5-9: Multi-Agent Testing Framework

## Overview
Create comprehensive testing framework for multi-agent workflows with mock agents and integration tests.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 6-8 hours
**Depends On**: 5-8 (Iteration & Feedback Loops)
**Blocks**: 5-10 (End-to-end test scenario)

---

## Description

Build a robust testing framework for the multi-agent system:
1. Test harness for multi-agent workflows
2. Mock agents for isolated testing
3. Workflow execution tests
4. Integration tests with all 7 agents
5. Test scenarios for all decision paths

Ensures system reliability before end-to-end testing.

---

## Tasks

### Test Infrastructure
- [ ] Create test harness
- [ ] Build mock agent framework
- [ ] Add workflow test utilities
- [ ] Create test fixtures
- [ ] Add assertion helpers

### Mock Agents
- [ ] Mock Overseer (controllable decisions)
- [ ] Mock Planner (predefined plans)
- [ ] Mock Critics (controllable votes)
- [ ] Mock Executor (simulated execution)

### Test Scenarios
- [ ] Test APPROVE path
- [ ] Test REJECT path
- [ ] Test REVISE path
- [ ] Test INVESTIGATE path
- [ ] Test parallel critic execution
- [ ] Test iteration limits
- [ ] Test deadlock detection

### Integration Tests
- [ ] Test with all real agents
- [ ] Test with mixed real/mock agents
- [ ] Test error handling
- [ ] Test performance

---

## Acceptance Criteria

### Must Have
- ✅ Test harness works
- ✅ Mock agents can replace real agents
- ✅ All decision paths tested
- ✅ Integration tests pass
- ✅ Can run tests without Factorio

### Should Have
- ✅ Fast test execution (< 10s)
- ✅ Clear test output
- ✅ Easy to debug failures
- ✅ Good test coverage (> 80%)

---

## Implementation Guide

### Test Harness

`multi_agent/testing/harness.rs`:
```rust
use std::sync::Arc;
use crate::multi_agent::*;

pub struct MultiAgentTestHarness {
    state: Arc<SharedState>,
    workflow: Option<MultiAgentWorkflow>,
}

impl MultiAgentTestHarness {
    pub fn new() -> Self {
        let state = Arc::new(create_test_shared_state());
        Self {
            state,
            workflow: None,
        }
    }

    /// Use real agents
    pub fn with_real_agents(mut self) -> Result<Self> {
        self.workflow = Some(MultiAgentWorkflow::new(self.state.clone())?);
        Ok(self)
    }

    /// Use mock agents
    pub fn with_mock_agents(mut self) -> Result<Self> {
        self.workflow = Some(create_mock_workflow(self.state.clone())?);
        Ok(self)
    }

    /// Execute workflow
    pub async fn execute(&mut self, goal: &str) -> Result<ExecutionReport> {
        self.workflow.as_mut()
            .ok_or_else(|| anyhow!("No workflow configured"))?
            .execute_goal(goal)
            .await
    }

    /// Set mock critic votes
    pub fn set_critic_votes(&self, votes: Vec<Vote>) {
        // Configure mock critics
    }

    /// Get execution trace
    pub fn get_trace(&self) -> Vec<TraceEvent> {
        // Return execution trace for debugging
        vec![]
    }
}
```

### Mock Agents

`multi_agent/testing/mocks.rs`:
```rust
pub struct MockOverseer {
    decisions: Vec<DecisionType>,
    current_index: usize,
}

impl MockOverseer {
    pub fn new(decisions: Vec<DecisionType>) -> Self {
        Self {
            decisions,
            current_index: 0,
        }
    }

    pub async fn decide(&mut self) -> DecisionType {
        let decision = self.decisions[self.current_index].clone();
        self.current_index = (self.current_index + 1) % self.decisions.len();
        decision
    }
}

pub struct MockCritic {
    votes: Vec<Vote>,
    current_index: usize,
}

impl MockCritic {
    pub fn always_approve() -> Self {
        Self {
            votes: vec![Vote::YAY],
            current_index: 0,
        }
    }

    pub fn always_reject() -> Self {
        Self {
            votes: vec![Vote::NAY],
            current_index: 0,
        }
    }

    pub async fn review(&mut self, _plan: &Plan) -> CriticReview {
        let vote = self.votes[self.current_index].clone();
        self.current_index = (self.current_index + 1) % self.votes.len();

        CriticReview {
            critic_id: "mock_critic".to_string(),
            vote,
            argument: "Mock argument".to_string(),
            concerns: vec![],
            data_points: vec![],
            game_phase: None,
            future_task: None,
            alternative: None,
        }
    }
}
```

### Test Scenarios

`multi_agent/tests/decision_paths.rs`:
```rust
#[tokio::test]
async fn test_approve_path() {
    let mut harness = MultiAgentTestHarness::new()
        .with_mock_agents()
        .unwrap();

    // Configure mocks: all critics vote YAY
    harness.set_critic_votes(vec![Vote::YAY, Vote::YAY, Vote::YAY, Vote::YAY]);

    let report = harness.execute("Test goal").await.unwrap();

    assert_eq!(report.status, "completed");
    let trace = harness.get_trace();
    assert!(trace.contains_event("overseer_approved"));
    assert!(trace.contains_event("executor_started"));
}

#[tokio::test]
async fn test_reject_path() {
    let mut harness = MultiAgentTestHarness::new()
        .with_mock_agents()
        .unwrap();

    // Configure mocks: all critics vote NAY
    harness.set_critic_votes(vec![Vote::NAY, Vote::NAY, Vote::NAY, Vote::NAY]);

    let result = harness.execute("Test goal").await;

    // Should fail or revise
    let trace = harness.get_trace();
    assert!(trace.contains_event("overseer_rejected"));
    assert!(trace.contains_event("planner_revising"));
}

#[tokio::test]
async fn test_revise_path() {
    let mut harness = MultiAgentTestHarness::new()
        .with_mock_agents()
        .unwrap();

    // First review: 2 YAY, 2 NAY (trigger revise)
    // Second review: 4 YAY (approve)
    harness.set_critic_votes(vec![
        Vote::YAY, Vote::NAY, Vote::YAY, Vote::NAY, // First round
        Vote::YAY, Vote::YAY, Vote::YAY, Vote::YAY, // Second round
    ]);

    let report = harness.execute("Test goal").await.unwrap();

    assert_eq!(report.status, "completed");
    let trace = harness.get_trace();
    assert!(trace.contains_event("overseer_requested_revision"));
    assert!(trace.contains_event("planner_revised"));
}

#[tokio::test]
async fn test_iteration_limit() {
    let mut harness = MultiAgentTestHarness::new()
        .with_mock_agents()
        .unwrap();

    // Always reject to force iterations
    harness.set_critic_votes(vec![Vote::NAY, Vote::NAY, Vote::NAY, Vote::NAY]);

    let result = harness.execute("Test goal").await;

    // Should escalate after 3 iterations
    assert!(result.is_err() || result.unwrap().status == "escalated");
}

#[tokio::test]
async fn test_parallel_critics() {
    let mut harness = MultiAgentTestHarness::new()
        .with_real_agents()
        .unwrap();

    let start = std::time::Instant::now();
    let report = harness.execute("Test goal").await.unwrap();
    let duration = start.elapsed();

    // Parallel execution should be faster than 4x sequential
    assert!(duration.as_secs() < 40);
}
```

### Integration Tests

`multi_agent/tests/integration.rs`:
```rust
#[tokio::test]
async fn test_full_workflow_with_real_agents() {
    // Start Factorio test instance
    let factorio = start_test_factorio().await;

    let state = create_real_shared_state(&factorio).await;
    let mut workflow = MultiAgentWorkflow::new(state).unwrap();

    let report = workflow.execute_goal("Craft 10 iron gears").await.unwrap();

    assert_eq!(report.status, "completed");
    assert!(report.steps_completed > 0);
}

#[tokio::test]
async fn test_error_recovery() {
    let mut harness = MultiAgentTestHarness::new()
        .with_mock_agents()
        .unwrap();

    // Inject error in executor
    harness.inject_error("executor", "OutOfReach");

    let report = harness.execute("Test goal").await.unwrap();

    // Should recover and complete
    assert_eq!(report.status, "completed");
    let trace = harness.get_trace();
    assert!(trace.contains_event("executor_retry"));
}
```

### Performance Tests

```rust
#[tokio::test]
async fn test_performance_metrics() {
    let mut harness = MultiAgentTestHarness::new()
        .with_real_agents()
        .unwrap();

    let start = std::time::Instant::now();
    let report = harness.execute("Simple goal").await.unwrap();
    let duration = start.elapsed();

    // Performance targets
    assert!(duration.as_secs() < 60); // Complete in < 1 minute
    assert!(report.llm_calls < 20); // Reasonable LLM usage
}
```

---

## Definition of Done

- [ ] Test harness implemented
- [ ] Mock agents work
- [ ] All decision paths tested
- [ ] Integration tests pass
- [ ] Performance tests pass
- [ ] Test coverage > 80%
- [ ] Documentation complete

---

## Notes

### Test Speed

- Use mocks for fast unit tests
- Use real agents for integration tests
- Separate slow tests with `#[ignore]`

### Debugging

- Trace events for debugging
- Clear error messages
- Ability to inspect state at any point

---

## References
- Rust testing best practices
- Mock frameworks
- Integration test patterns
