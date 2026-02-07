// Error handling and plan refactoring context
//
// Story 4.5-4: Builds rich context when plans fail so the LLM can generate
// informed recovery plans.

use crate::execution::action_queue::{ExecutionResult, PlanStatus};
use serde::{Deserialize, Serialize};

/// Context for the LLM to generate a recovery plan after failure
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RefactoringContext {
    /// Original plan description
    pub original_plan_description: String,
    /// What action failed
    pub failed_action_description: String,
    /// Why it failed
    pub failure_reason: String,
    /// Which step failed (1-indexed for human readability)
    pub failed_at_step: usize,
    /// Total steps in original plan
    pub total_steps: usize,
    /// How many steps completed before failure
    pub completed_steps: usize,
    /// Number of non-critical actions that were skipped
    pub skipped_failures: usize,
}

impl RefactoringContext {
    /// Build context from a failed execution result
    pub fn from_execution_result(result: &ExecutionResult) -> Option<Self> {
        if result.status != PlanStatus::Failed {
            return None;
        }

        let failed_action = result.failed_action.as_ref()?;

        Some(Self {
            original_plan_description: result.title.clone(),
            failed_action_description: format!(
                "{} ({})",
                failed_action.action,
                serde_json::to_string(&failed_action.params).unwrap_or_default()
            ),
            failure_reason: failed_action.error.clone(),
            failed_at_step: failed_action.sequence + 1, // 1-indexed
            total_steps: result.total_actions,
            completed_steps: result.completed,
            skipped_failures: result.skipped_failures,
        })
    }

    /// Generate a comprehensive error report for the LLM
    pub fn to_error_report(&self, result: &ExecutionResult) -> String {
        let mut report = String::new();

        report.push_str("## Plan Execution Failed\n\n");
        report.push_str(&format!(
            "**Original Plan**: {}\n\n",
            self.original_plan_description
        ));
        report.push_str(&format!(
            "**Failed at step {}/{}**\n\n",
            self.failed_at_step, self.total_steps
        ));
        report.push_str(&format!(
            "**Action that failed**: {}\n\n",
            self.failed_action_description
        ));
        report.push_str(&format!("**Reason**: {}\n\n", self.failure_reason));
        report.push_str(&format!(
            "**Steps completed before failure**: {}\n\n",
            self.completed_steps
        ));

        // Game state at failure
        if let Some(failed) = &result.failed_action {
            let state = &failed.game_state_at_failure;
            report.push_str("### Current Game State\n\n");
            report.push_str(&format!(
                "- Player position: ({:.1}, {:.1})\n",
                state.player_position.x, state.player_position.y
            ));

            if !state.player_inventory_summary.is_empty() {
                report.push_str("- Inventory:\n");
                for item in &state.player_inventory_summary {
                    report.push_str(&format!("  - {} x{}\n", item.name, item.count));
                }
            }
        }

        // Remaining actions
        if !result.remaining_actions.is_empty() {
            report.push_str(&format!(
                "\n### Remaining Unexecuted Actions ({} steps)\n\n",
                result.remaining_actions.len()
            ));

            for action in &result.remaining_actions {
                report.push_str(&format!(
                    "- Step {}: **{}** - {}\n",
                    action.sequence + 1,
                    action.action,
                    action.description
                ));
            }
        }

        // Recovery guidance
        report.push_str("\n### Recovery Guidance\n\n");
        report.push_str("Consider these approaches:\n");
        report.push_str("- **Remove obstacle**: If placement failed due to blocking entity, mine it first\n");
        report.push_str("- **Craft missing items**: If action failed due to missing item, craft it\n");
        report.push_str("- **Adjust positions**: If placement failed due to collision, try a nearby position\n");
        report.push_str("- **Scan for info**: If unsure what went wrong, scan the area first\n\n");

        report.push_str("You can submit a new plan using submit_action_plan to continue toward the original goal, or use individual tool calls to investigate.\n");

        report
    }
}

/// Generate error report string from an ExecutionResult
pub fn build_failure_report(result: &ExecutionResult) -> Option<String> {
    let context = RefactoringContext::from_execution_result(result)?;
    Some(context.to_error_report(result))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::execution::action_queue::*;
    use chrono::Utc;

    fn make_failed_result() -> ExecutionResult {
        let plan = ActionPlan::new(
            "Set up iron mining".to_string(),
            vec![
                PlannedAction::new(
                    0,
                    "move_to".to_string(),
                    serde_json::json!({"position": {"x": 100, "y": 50}}),
                    "Move to iron".to_string(),
                ),
                PlannedAction::new(
                    1,
                    "place_entity".to_string(),
                    serde_json::json!({"name": "drill", "position": {"x": 100, "y": 50}}),
                    "Place drill".to_string(),
                ),
                PlannedAction::new(
                    2,
                    "insert_item".to_string(),
                    serde_json::json!({"entity_id": 123, "items": [{"name": "coal", "count": 10}]}),
                    "Fuel drill".to_string(),
                ),
            ],
        );

        let failed_action = FailedAction {
            sequence: 1,
            action: "place_entity".to_string(),
            params: serde_json::json!({"name": "drill", "position": {"x": 100, "y": 50}}),
            error: "Position blocked by rock-huge".to_string(),
            game_state_at_failure: GameStateSnapshot {
                player_position: Position { x: 100.0, y: 50.0 },
                player_inventory_summary: vec![
                    InventoryItem {
                        name: "burner-mining-drill".to_string(),
                        count: 5,
                    },
                    InventoryItem {
                        name: "coal".to_string(),
                        count: 50,
                    },
                ],
            },
        };

        ExecutionResult::failure(
            &plan,
            failed_action,
            1,
            0,
            vec![plan.actions[2].clone()],
            1500,
            Utc::now(),
        )
    }

    #[test]
    fn test_refactoring_context_creation() {
        let result = make_failed_result();
        let context = RefactoringContext::from_execution_result(&result).unwrap();

        assert_eq!(context.failed_at_step, 2); // 1-indexed
        assert_eq!(context.total_steps, 3);
        assert_eq!(context.completed_steps, 1);
        assert!(context.failure_reason.contains("blocked"));
    }

    #[test]
    fn test_error_report_formatting() {
        let result = make_failed_result();
        let context = RefactoringContext::from_execution_result(&result).unwrap();
        let report = context.to_error_report(&result);

        assert!(report.contains("Plan Execution Failed"));
        assert!(report.contains("step 2/3"));
        assert!(report.contains("blocked by rock"));
        assert!(report.contains("100.0, 50.0"));
        assert!(report.contains("Remaining Unexecuted Actions"));
        assert!(report.contains("insert_item"));
        assert!(report.contains("Recovery Guidance"));
    }

    #[test]
    fn test_no_context_for_success() {
        let plan = ActionPlan::new("Test".to_string(), vec![]);
        let result = ExecutionResult::success(&plan, 0, 0, 100, Utc::now());
        assert!(RefactoringContext::from_execution_result(&result).is_none());
    }

    #[test]
    fn test_build_failure_report() {
        let result = make_failed_result();
        let report = build_failure_report(&result);
        assert!(report.is_some());
        assert!(report.unwrap().contains("Plan Execution Failed"));
    }
}
