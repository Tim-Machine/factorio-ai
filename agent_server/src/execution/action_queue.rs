// Action queue data structures for multi-step plan execution
//
// Story 4.5-1: Defines type-safe data structures for action plans that the LLM
// can generate and the executor can run sequentially.

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use uuid::Uuid;

/// A plan containing a sequence of actions to execute without further LLM calls
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActionPlan {
    /// Unique identifier for this plan
    #[serde(default = "Uuid::new_v4")]
    pub id: Uuid,

    /// High-level description of what this plan accomplishes
    pub description: String,

    /// Sequence of actions to execute in order
    pub actions: Vec<PlannedAction>,

    /// When this plan was created
    #[serde(default = "Utc::now")]
    pub created_at: DateTime<Utc>,

    /// Estimated total duration (seconds)
    #[serde(skip_serializing_if = "Option::is_none", default)]
    pub estimated_duration_seconds: Option<f32>,

    /// Additional metadata
    #[serde(default)]
    pub metadata: HashMap<String, serde_json::Value>,
}


/// A single action in a plan
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlannedAction {
    /// Position in the sequence (0-indexed)
    pub sequence: usize,

    /// Action/tool name (e.g., "move_to", "place_entity")
    pub action: String,

    /// Parameters for this action (JSON object)
    pub params: serde_json::Value,

    /// Human-readable description of what this action does
    pub description: String,

    /// If true, abort entire plan on failure.
    /// If false, log warning and continue.
    #[serde(default = "default_critical")]
    pub critical: bool,
}

fn default_critical() -> bool {
    true // By default, treat all actions as critical
}


/// Result of executing a plan
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ExecutionResult {
    /// ID of the plan that was executed
    pub plan_id: Uuid,

    /// Status of execution
    pub status: PlanStatus,

    /// High-level title describing the outcome
    pub title: String,

    /// Total number of actions in the plan
    pub total_actions: usize,

    /// Number of actions completed successfully
    pub completed: usize,

    /// Number of non-critical actions that failed but were skipped
    pub skipped_failures: usize,

    /// If execution failed, details about the failure
    #[serde(skip_serializing_if = "Option::is_none")]
    pub failed_action: Option<FailedAction>,

    /// Remaining actions that weren't executed (due to failure)
    #[serde(skip_serializing_if = "Vec::is_empty", default)]
    pub remaining_actions: Vec<PlannedAction>,

    /// Total execution time in milliseconds
    pub duration_ms: u64,

    /// When execution started
    pub started_at: DateTime<Utc>,

    /// When execution ended
    pub ended_at: DateTime<Utc>,
}

impl ExecutionResult {
    pub fn success(
        plan: &ActionPlan,
        completed: usize,
        skipped_failures: usize,
        duration_ms: u64,
        started_at: DateTime<Utc>,
    ) -> Self {
        Self {
            plan_id: plan.id,
            status: PlanStatus::Completed,
            title: format!("Completed: {}", plan.description),
            total_actions: plan.actions.len(),
            completed,
            skipped_failures,
            failed_action: None,
            remaining_actions: Vec::new(),
            duration_ms,
            started_at,
            ended_at: Utc::now(),
        }
    }

    pub fn failure(
        plan: &ActionPlan,
        failed_action: FailedAction,
        completed: usize,
        skipped_failures: usize,
        remaining_actions: Vec<PlannedAction>,
        duration_ms: u64,
        started_at: DateTime<Utc>,
    ) -> Self {
        Self {
            plan_id: plan.id,
            status: PlanStatus::Failed,
            title: format!(
                "Failed: {} (at step {})",
                plan.description,
                failed_action.sequence + 1
            ),
            total_actions: plan.actions.len(),
            completed,
            skipped_failures,
            failed_action: Some(failed_action),
            remaining_actions,
            duration_ms,
            started_at,
            ended_at: Utc::now(),
        }
    }

}

/// Status of plan execution
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum PlanStatus {
    /// All actions completed successfully (some non-critical may have been skipped)
    Completed,
    /// Execution failed at a critical action
    Failed,
    /// Validation failed before execution started
    ValidationFailed,
}

/// Details about a failed action
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FailedAction {
    /// Sequence number of the action that failed
    pub sequence: usize,

    /// Action name
    pub action: String,

    /// Parameters that were used
    pub params: serde_json::Value,

    /// Error message
    pub error: String,

    /// Game state snapshot at the time of failure
    pub game_state_at_failure: GameStateSnapshot,
}

/// Snapshot of relevant game state captured on failure
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GameStateSnapshot {
    pub player_position: Position,
    #[serde(default)]
    pub player_inventory_summary: Vec<InventoryItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Position {
    pub x: f64,
    pub y: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InventoryItem {
    pub name: String,
    pub count: u32,
}

#[cfg(test)]
impl ActionPlan {
    /// Test helper: build an ActionPlan programmatically (production uses serde deserialization)
    pub fn new(description: String, actions: Vec<PlannedAction>) -> Self {
        Self {
            id: Uuid::new_v4(),
            description,
            actions,
            created_at: Utc::now(),
            estimated_duration_seconds: None,
            metadata: HashMap::new(),
        }
    }
}

#[cfg(test)]
impl PlannedAction {
    /// Test helper: build a PlannedAction programmatically (production uses serde deserialization)
    pub fn new(
        sequence: usize,
        action: String,
        params: serde_json::Value,
        description: String,
    ) -> Self {
        Self {
            sequence,
            action,
            params,
            description,
            critical: true,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_action_plan_serialization() {
        let plan = ActionPlan::new(
            "Test plan".to_string(),
            vec![PlannedAction::new(
                0,
                "move_to".to_string(),
                serde_json::json!({"position": {"x": 100, "y": 50}}),
                "Move to location".to_string(),
            )],
        );

        let json = serde_json::to_string(&plan).unwrap();
        let deserialized: ActionPlan = serde_json::from_str(&json).unwrap();

        assert_eq!(deserialized.description, "Test plan");
        assert_eq!(deserialized.actions.len(), 1);
        assert_eq!(deserialized.actions[0].action, "move_to");
    }

    #[test]
    fn test_execution_result_success() {
        let plan = ActionPlan::new("Test".to_string(), vec![]);
        let result = ExecutionResult::success(&plan, 5, 0, 1000, Utc::now());
        assert_eq!(result.status, PlanStatus::Completed);
        assert_eq!(result.completed, 5);
        assert!(result.failed_action.is_none());
    }

    #[test]
    fn test_execution_result_failure() {
        let plan = ActionPlan::new("Test".to_string(), vec![]);
        let failed = FailedAction {
            sequence: 2,
            action: "place_entity".to_string(),
            params: serde_json::json!({}),
            error: "Position blocked".to_string(),
            game_state_at_failure: GameStateSnapshot {
                player_position: Position { x: 100.0, y: 50.0 },
                player_inventory_summary: vec![],
            },
        };
        let result = ExecutionResult::failure(&plan, failed, 2, 0, vec![], 500, Utc::now());
        assert_eq!(result.status, PlanStatus::Failed);
        assert_eq!(result.completed, 2);
        assert!(result.failed_action.is_some());
    }

    #[test]
    fn test_deserialization_from_llm_format() {
        // Simulate what the LLM would generate as tool arguments
        let llm_json = r#"{
            "description": "Set up iron mining with 2 drills",
            "actions": [
                {
                    "sequence": 0,
                    "action": "move_to",
                    "params": {"position": {"x": 100, "y": 50}},
                    "description": "Move to iron patch",
                    "critical": true
                },
                {
                    "sequence": 1,
                    "action": "place_entity",
                    "params": {"name": "burner-mining-drill", "position": {"x": 100, "y": 50}, "direction": "south"},
                    "description": "Place first drill",
                    "critical": true
                },
                {
                    "sequence": 2,
                    "action": "insert_item",
                    "params": {"entity_id": 12345, "items": [{"name": "coal", "count": 10}]},
                    "description": "Fuel first drill",
                    "critical": true
                }
            ]
        }"#;

        let plan: ActionPlan = serde_json::from_str(llm_json).unwrap();
        assert_eq!(plan.description, "Set up iron mining with 2 drills");
        assert_eq!(plan.actions.len(), 3);
    }
}
