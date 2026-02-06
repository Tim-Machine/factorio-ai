# Story 3-5: Implement Multi-Step Action Sequences

## Overview
Implement system to execute sequences of actions (move, place, insert) as single atomic operations.

**Phase**: 3 - First Production Chain
**Estimated Effort**: 6-8 hours
**Depends On**: 3-4 (Production Planning Logic), 2-2 (move_to), 2-4 (place_entity), 3-6 (insert_item)
**Blocks**: 3-8 (Test Scenario: Iron Smelting)

---

## Description

Implement multi-step action sequences that combine primitive actions into higher-level operations. For example, "build and configure a furnace" involves: move to location, place furnace, insert fuel, insert ore. By wrapping these into a single sequence, we reduce LLM calls, improve reliability, and simplify the AI's decision-making.

### Why This Matters
- Reduces LLM calls (expensive, slow)
- Increases reliability (atomic operations)
- Simplifies AI reasoning (high-level operations)
- Enables transaction-like behavior (rollback on failure)
- Critical for autonomous factory building

---

## Tasks

### Core Infrastructure
- [ ] Design action sequence framework
- [ ] Implement sequence executor
- [ ] Add rollback/undo capability
- [ ] Handle partial failures gracefully
- [ ] Add sequence validation

### Common Sequences
- [ ] place_and_configure_machine (place + set recipe + insert fuel)
- [ ] build_production_line (place multiple machines + connect with belts)
- [ ] setup_mining_outpost (place miners + furnaces + power)
- [ ] expand_production (add N more machines to zone)

### Rust (Agent Server)
- [ ] Create ActionSequence struct
- [ ] Create SequenceExecutor
- [ ] Implement rollback logic
- [ ] Add sequence monitoring
- [ ] Add to tool registry

---

## Acceptance Criteria

### Must Have
- ✅ Executes sequences of actions in order
- ✅ Handles dependencies between steps
- ✅ Continues on success, stops on failure
- ✅ Returns detailed results for each step
- ✅ Validates sequence before execution
- ✅ Rollback on critical failures

### Should Have
- ✅ Parallel execution where possible
- ✅ Progress reporting (step N of M)
- ✅ Timeout handling (stuck sequences)
- ✅ Retry logic for transient failures
- ✅ Sequence templates (reusable patterns)

### Nice to Have
- ✅ Visual sequence preview (before execution)
- ✅ Dry-run mode (validate without executing)
- ✅ Pause/resume sequences
- ✅ Sequence composition (sequences of sequences)

---

## Success Criteria

**Functional**:
- Sequences execute correctly
- Failures handled gracefully
- Rollback works when needed
- Results are accurate

**Quality**:
- Clean sequence definitions
- Clear error messages
- Idempotent where possible
- Transaction-like semantics

**Performance**:
- Minimal overhead per step
- Efficient parallel execution
- Fast rollback on failure
- Sequence completes < 5s per step

---

## Implementation Guide

### Action Sequence Framework

`agent_server/src/actions/sequence.rs`:
```rust
use anyhow::{Result, bail};
use std::time::{Duration, Instant};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActionSequence {
    pub id: String,
    pub name: String,
    pub description: String,
    pub steps: Vec<ActionStep>,
    pub rollback_on_failure: bool,
    pub continue_on_error: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActionStep {
    pub step_id: usize,
    pub action: String,  // "move_to", "place_entity", "insert_item", etc.
    pub params: serde_json::Value,
    pub depends_on: Vec<usize>,  // Step IDs that must complete first
    pub optional: bool,  // If true, failure doesn't stop sequence
    pub timeout: Option<u64>,  // Max seconds for this step
    pub retry_count: u32,  // Number of retries on failure
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SequenceResult {
    pub sequence_id: String,
    pub success: bool,
    pub completed_steps: usize,
    pub total_steps: usize,
    pub step_results: Vec<StepResult>,
    pub elapsed_time: f64,
    pub error: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StepResult {
    pub step_id: usize,
    pub action: String,
    pub success: bool,
    pub result: Option<serde_json::Value>,
    pub error: Option<String>,
    pub elapsed_time: f64,
    pub retry_count: u32,
}

pub struct SequenceExecutor {
    mod_client: Arc<ModClient>,
    tools: Arc<ToolRegistry>,
}

impl SequenceExecutor {
    pub fn new(mod_client: Arc<ModClient>, tools: Arc<ToolRegistry>) -> Self {
        Self { mod_client, tools }
    }

    /// Execute an action sequence
    pub async fn execute_sequence(&self, sequence: ActionSequence) -> Result<SequenceResult> {
        let start_time = Instant::now();
        let mut step_results = Vec::new();
        let mut completed_steps = 0;

        // Validate sequence first
        self.validate_sequence(&sequence)?;

        // Execute steps in order
        for step in &sequence.steps {
            // Check dependencies
            if !self.check_dependencies_met(step, &step_results) {
                bail!("Dependencies not met for step {}", step.step_id);
            }

            // Execute step with retries
            let step_result = self.execute_step_with_retry(step).await?;

            step_results.push(step_result.clone());

            if step_result.success {
                completed_steps += 1;
            } else {
                // Handle failure
                if !step.optional && !sequence.continue_on_error {
                    // Critical failure, stop sequence
                    if sequence.rollback_on_failure {
                        self.rollback_sequence(&step_results).await?;
                    }

                    return Ok(SequenceResult {
                        sequence_id: sequence.id.clone(),
                        success: false,
                        completed_steps,
                        total_steps: sequence.steps.len(),
                        step_results,
                        elapsed_time: start_time.elapsed().as_secs_f64(),
                        error: step_result.error,
                    });
                }
            }
        }

        Ok(SequenceResult {
            sequence_id: sequence.id.clone(),
            success: true,
            completed_steps,
            total_steps: sequence.steps.len(),
            step_results,
            elapsed_time: start_time.elapsed().as_secs_f64(),
            error: None,
        })
    }

    /// Execute a single step with retry logic
    async fn execute_step_with_retry(&self, step: &ActionStep) -> Result<StepResult> {
        let start_time = Instant::now();
        let mut retry_count = 0;

        loop {
            let result = self.execute_step(step).await;

            match result {
                Ok(value) => {
                    return Ok(StepResult {
                        step_id: step.step_id,
                        action: step.action.clone(),
                        success: true,
                        result: Some(value),
                        error: None,
                        elapsed_time: start_time.elapsed().as_secs_f64(),
                        retry_count,
                    });
                }
                Err(e) => {
                    retry_count += 1;

                    if retry_count > step.retry_count {
                        // Max retries exceeded
                        return Ok(StepResult {
                            step_id: step.step_id,
                            action: step.action.clone(),
                            success: false,
                            result: None,
                            error: Some(e.to_string()),
                            elapsed_time: start_time.elapsed().as_secs_f64(),
                            retry_count,
                        });
                    }

                    // Wait before retry (exponential backoff)
                    let wait_time = Duration::from_millis(100 * (2_u64.pow(retry_count - 1)));
                    tokio::time::sleep(wait_time).await;
                }
            }

            // Check timeout
            if let Some(timeout) = step.timeout {
                if start_time.elapsed().as_secs() >= timeout {
                    return Ok(StepResult {
                        step_id: step.step_id,
                        action: step.action.clone(),
                        success: false,
                        result: None,
                        error: Some("Step timeout exceeded".to_string()),
                        elapsed_time: start_time.elapsed().as_secs_f64(),
                        retry_count,
                    });
                }
            }
        }
    }

    /// Execute a single step
    async fn execute_step(&self, step: &ActionStep) -> Result<serde_json::Value> {
        match step.action.as_str() {
            "move_to" => {
                let params: MoveToParams = serde_json::from_value(step.params.clone())?;
                let result = self.mod_client.move_to(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "place_entity" => {
                let params: PlaceEntityParams = serde_json::from_value(step.params.clone())?;
                let result = self.mod_client.place_entity(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "insert_item" => {
                let params: InsertItemParams = serde_json::from_value(step.params.clone())?;
                let result = self.mod_client.insert_item(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "set_recipe" => {
                let params: SetRecipeParams = serde_json::from_value(step.params.clone())?;
                let result = self.mod_client.set_recipe(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            _ => bail!("Unknown action: {}", step.action),
        }
    }

    /// Check if step dependencies are met
    fn check_dependencies_met(&self, step: &ActionStep, results: &[StepResult]) -> bool {
        for dep_id in &step.depends_on {
            if let Some(dep_result) = results.iter().find(|r| r.step_id == *dep_id) {
                if !dep_result.success {
                    return false;
                }
            } else {
                return false;  // Dependency not executed yet
            }
        }
        true
    }

    /// Validate sequence before execution
    fn validate_sequence(&self, sequence: &ActionSequence) -> Result<()> {
        // Check for circular dependencies
        // Check that all dependencies exist
        // Check that actions are valid
        // TODO: Implement validation logic
        Ok(())
    }

    /// Rollback completed steps
    async fn rollback_sequence(&self, results: &[StepResult]) -> Result<()> {
        // Rollback steps in reverse order
        for result in results.iter().rev() {
            if result.success {
                // Attempt to undo step
                // TODO: Implement rollback logic per action type
                match result.action.as_str() {
                    "place_entity" => {
                        // Mine entity to remove it
                        // TODO
                    }
                    "insert_item" => {
                        // Take item back out
                        // TODO
                    }
                    _ => {}
                }
            }
        }
        Ok(())
    }
}
```

### Common Sequence Templates

`agent_server/src/actions/sequence_templates.rs`:
```rust
impl SequenceExecutor {
    /// Build and configure a machine (furnace, assembler, etc.)
    pub fn build_machine_sequence(
        machine_type: &str,
        position: Position,
        recipe: Option<&str>,
        fuel_amount: Option<u32>,
    ) -> ActionSequence {
        let mut steps = Vec::new();

        // Step 1: Move to location
        steps.push(ActionStep {
            step_id: 0,
            action: "move_to".to_string(),
            params: serde_json::json!({
                "position": position,
                "radius": 5.0
            }),
            depends_on: Vec::new(),
            optional: false,
            timeout: Some(30),
            retry_count: 2,
        });

        // Step 2: Place machine
        steps.push(ActionStep {
            step_id: 1,
            action: "place_entity".to_string(),
            params: serde_json::json!({
                "entity_name": machine_type,
                "position": position
            }),
            depends_on: vec![0],
            optional: false,
            timeout: Some(10),
            retry_count: 1,
        });

        // Step 3: Set recipe (if applicable)
        if let Some(recipe_name) = recipe {
            steps.push(ActionStep {
                step_id: 2,
                action: "set_recipe".to_string(),
                params: serde_json::json!({
                    "entity_id": "{{step_1.entity_id}}",  // Reference previous step result
                    "recipe": recipe_name
                }),
                depends_on: vec![1],
                optional: false,
                timeout: Some(5),
                retry_count: 1,
            });
        }

        // Step 4: Insert fuel (if applicable)
        if let Some(fuel_count) = fuel_amount {
            steps.push(ActionStep {
                step_id: 3,
                action: "insert_item".to_string(),
                params: serde_json::json!({
                    "entity_id": "{{step_1.entity_id}}",
                    "items": [{"name": "coal", "count": fuel_count}],
                    "inventory_type": "fuel"
                }),
                depends_on: vec![1],
                optional: true,  // Don't fail if no fuel available
                timeout: Some(5),
                retry_count: 1,
            });
        }

        ActionSequence {
            id: format!("build_machine_{}", uuid::Uuid::new_v4()),
            name: format!("Build and configure {}", machine_type),
            description: format!("Place {} at ({}, {}) and configure", machine_type, position.x, position.y),
            steps,
            rollback_on_failure: true,
            continue_on_error: false,
        }
    }

    /// Build a complete smelting setup (miner + furnace + chest)
    pub fn build_smelting_setup(
        ore_position: Position,
        furnace_position: Position,
        chest_position: Position,
    ) -> ActionSequence {
        ActionSequence {
            id: format!("smelting_setup_{}", uuid::Uuid::new_v4()),
            name: "Build smelting setup".to_string(),
            description: "Place miner, furnace, and chest for automated smelting".to_string(),
            steps: vec![
                // Place miner
                ActionStep {
                    step_id: 0,
                    action: "place_entity".to_string(),
                    params: serde_json::json!({
                        "entity_name": "burner-mining-drill",
                        "position": ore_position
                    }),
                    depends_on: Vec::new(),
                    optional: false,
                    timeout: Some(10),
                    retry_count: 1,
                },
                // Place furnace
                ActionStep {
                    step_id: 1,
                    action: "place_entity".to_string(),
                    params: serde_json::json!({
                        "entity_name": "stone-furnace",
                        "position": furnace_position
                    }),
                    depends_on: Vec::new(),
                    optional: false,
                    timeout: Some(10),
                    retry_count: 1,
                },
                // Place chest
                ActionStep {
                    step_id: 2,
                    action: "place_entity".to_string(),
                    params: serde_json::json!({
                        "entity_name": "wooden-chest",
                        "position": chest_position
                    }),
                    depends_on: Vec::new(),
                    optional: false,
                    timeout: Some(10),
                    retry_count: 1,
                },
                // Insert fuel into miner
                ActionStep {
                    step_id: 3,
                    action: "insert_item".to_string(),
                    params: serde_json::json!({
                        "entity_id": "{{step_0.entity_id}}",
                        "items": [{"name": "coal", "count": 10}],
                        "inventory_type": "fuel"
                    }),
                    depends_on: vec![0],
                    optional: true,
                    timeout: Some(5),
                    retry_count: 1,
                },
                // Insert fuel into furnace
                ActionStep {
                    step_id: 4,
                    action: "insert_item".to_string(),
                    params: serde_json::json!({
                        "entity_id": "{{step_1.entity_id}}",
                        "items": [{"name": "coal", "count": 10}],
                        "inventory_type": "fuel"
                    }),
                    depends_on: vec![1],
                    optional: true,
                    timeout: Some(5),
                    retry_count: 1,
                },
            ],
            rollback_on_failure: true,
            continue_on_error: false,
        }
    }
}
```

---

## Testing

### Integration Test

`agent_server/tests/sequence_test.rs`:
```rust
#[tokio::test]
async fn test_build_machine_sequence() {
    let mod_client = create_test_mod_client().await;
    let tools = create_test_tool_registry().await;
    let executor = SequenceExecutor::new(mod_client, tools);

    let sequence = SequenceExecutor::build_machine_sequence(
        "stone-furnace",
        Position { x: 10.0, y: 10.0 },
        Some("iron-plate"),
        Some(10),
    );

    let result = executor.execute_sequence(sequence).await.unwrap();

    assert!(result.success);
    assert_eq!(result.completed_steps, result.total_steps);
    assert_eq!(result.step_results.len(), 4);  // move, place, recipe, fuel

    // Verify each step succeeded
    for step_result in &result.step_results {
        assert!(step_result.success, "Step {} failed: {:?}", step_result.step_id, step_result.error);
    }
}

#[tokio::test]
async fn test_sequence_rollback_on_failure() {
    let mod_client = create_test_mod_client().await;
    let tools = create_test_tool_registry().await;
    let executor = SequenceExecutor::new(mod_client, tools);

    // Create sequence that will fail (invalid recipe)
    let sequence = ActionSequence {
        id: "test_rollback".to_string(),
        name: "Test Rollback".to_string(),
        description: "Test rollback on failure".to_string(),
        steps: vec![
            // This will succeed
            ActionStep {
                step_id: 0,
                action: "place_entity".to_string(),
                params: serde_json::json!({
                    "entity_name": "stone-furnace",
                    "position": {"x": 10.0, "y": 10.0}
                }),
                depends_on: Vec::new(),
                optional: false,
                timeout: Some(10),
                retry_count: 0,
            },
            // This will fail (invalid recipe)
            ActionStep {
                step_id: 1,
                action: "set_recipe".to_string(),
                params: serde_json::json!({
                    "entity_id": "{{step_0.entity_id}}",
                    "recipe": "invalid-recipe"
                }),
                depends_on: vec![0],
                optional: false,
                timeout: Some(5),
                retry_count: 0,
            },
        ],
        rollback_on_failure: true,
        continue_on_error: false,
    };

    let result = executor.execute_sequence(sequence).await.unwrap();

    assert!(!result.success);
    assert_eq!(result.completed_steps, 1);
    // TODO: Verify rollback happened (furnace removed)
}
```

---

## Definition of Done

- [ ] Sequence framework implemented
- [ ] Executor handles dependencies
- [ ] Retry logic working
- [ ] Rollback on failure working
- [ ] Common sequence templates created
- [ ] Variable substitution working ({{step_N.field}})
- [ ] Integration tests pass
- [ ] Performance acceptable
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Variable Substitution
- Steps can reference results from previous steps
- Syntax: `{{step_N.field}}` where N is step_id
- Example: `"entity_id": "{{step_1.entity_id}}"` uses entity_id from step 1
- Enables data flow between steps

### Retry Strategy
- Exponential backoff (100ms, 200ms, 400ms, etc.)
- Retry only on transient failures (network, timing)
- Don't retry on logical failures (invalid recipe, no space)
- Max retries configurable per step

### Rollback Considerations
- Not all actions are reversible
- Destructive actions (mine_entity) can't be fully undone
- Best effort rollback (remove placed entities)
- Consider checkpoints for long sequences

### Transaction Semantics
- All-or-nothing: rollback_on_failure = true
- Best-effort: continue_on_error = true
- Idempotent where possible

### Common Sequence Patterns
- **Build machine**: move → place → configure → fuel
- **Mining setup**: place miners → fuel → connect to belts
- **Production line**: place machines → connect inserters → connect belts → set recipes
- **Power setup**: place poles → connect generators → add fuel

### Edge Cases
- Circular dependencies (detect in validation)
- Missing dependencies (step references non-existent step)
- Timeout during critical step
- Partial rollback failure
- Resource exhaustion mid-sequence (no more items)

---

## References
- `2-2-move-to-action.md` - Move action
- `2-4-place-entity-action.md` - Place action
- `3-6-insert-take-item-actions.md` - Insert/take actions
- `.claude-rust.md` - Async patterns
- Saga Pattern: https://microservices.io/patterns/data/saga.html
