// Sequential queue executor for action plans
//
// Story 4.5-3: Executes ActionPlan sequences by dispatching each action to
// ModClient tools, tracking progress, and handling failures.

use crate::execution::action_queue::{
    ActionPlan, ExecutionResult, FailedAction, GameStateSnapshot, InventoryItem, PlannedAction,
    Position,
};
use crate::mod_client::ModClient;
use chrono::Utc;
use std::sync::Arc;
use std::time::Instant;
use tracing::{debug, error, info, warn};

pub struct QueueExecutor {
    mod_client: Arc<ModClient>,
}

impl QueueExecutor {
    pub fn new(mod_client: Arc<ModClient>) -> Self {
        Self { mod_client }
    }

    /// Execute an action plan sequentially
    pub async fn execute_plan(&self, plan: &ActionPlan) -> ExecutionResult {
        let started_at = Utc::now();
        let start_time = Instant::now();
        let mut completed: usize = 0;
        let mut skipped_failures: usize = 0;

        info!(
            "Starting execution of plan: {} ({} actions)",
            plan.description,
            plan.actions.len()
        );

        for (idx, action) in plan.actions.iter().enumerate() {
            debug!(
                "Executing action {}/{}: {} - {}",
                idx + 1,
                plan.actions.len(),
                action.action,
                action.description
            );

            let action_start = Instant::now();

            match self.execute_action(action).await {
                Ok(result) => {
                    completed += 1;
                    let action_duration = action_start.elapsed();
                    debug!(
                        "Action {}/{} ({}) completed in {:?}",
                        idx + 1,
                        plan.actions.len(),
                        action.action,
                        action_duration
                    );
                    debug!("Action result: {}", truncate_json(&result, 500));
                }
                Err(error_msg) => {
                    let action_duration = action_start.elapsed();
                    error!(
                        "Action {}/{} ({}) failed after {:?}: {}",
                        idx + 1,
                        plan.actions.len(),
                        action.action,
                        action_duration,
                        error_msg
                    );

                    if action.critical {
                        // Critical failure - abort plan and capture state
                        error!("Critical action failed, aborting plan execution");
                        let game_state = self.capture_game_state().await;
                        let remaining_actions = plan.actions[idx + 1..].to_vec();
                        let duration_ms = start_time.elapsed().as_millis() as u64;

                        let failed_action = FailedAction {
                            sequence: action.sequence,
                            action: action.action.clone(),
                            params: action.params.clone(),
                            error: error_msg,
                            game_state_at_failure: game_state,
                        };

                        return ExecutionResult::failure(
                            plan,
                            failed_action,
                            completed,
                            skipped_failures,
                            remaining_actions,
                            duration_ms,
                            started_at,
                        );
                    } else {
                        // Non-critical failure - log and continue
                        warn!(
                            "Non-critical action '{}' failed, continuing: {}",
                            action.action, error_msg
                        );
                        skipped_failures += 1;
                    }
                }
            }
        }

        // All actions completed
        let duration_ms = start_time.elapsed().as_millis() as u64;
        info!(
            "Plan completed: {} actions succeeded, {} non-critical skipped, {}ms total",
            completed, skipped_failures, duration_ms
        );

        ExecutionResult::success(plan, completed, skipped_failures, duration_ms, started_at)
    }

    /// Execute a single action by calling the appropriate ModClient endpoint.
    ///
    /// Most actions are dispatched via `mod_client.action(name, params)`.
    /// Query-type actions (scan_area) use `mod_client.query(name, params)`.
    /// move_to uses the typed method which handles movement polling.
    async fn execute_action(
        &self,
        action: &PlannedAction,
    ) -> Result<serde_json::Value, String> {
        match action.action.as_str() {
            // move_to needs special handling for movement polling
            "move_to" => {
                let params: crate::mod_client::MoveToParams =
                    serde_json::from_value(action.params.clone())
                        .map_err(|e| format!("move_to: invalid params: {}", e))?;
                let result = self
                    .mod_client
                    .move_to(params)
                    .await
                    .map_err(|e| format!("move_to failed: {}", e))?;
                serde_json::to_value(result)
                    .map_err(|e| format!("move_to: failed to serialize result: {}", e))
            }

            // scan_area is a query, not an action
            "scan_area" => self
                .mod_client
                .query("scan_area", action.params.clone())
                .await
                .map_err(|e| format!("scan_area failed: {}", e)),

            // find_nearest_resource is a query
            "find_nearest_resource" => self
                .mod_client
                .query("find_nearest_resource", action.params.clone())
                .await
                .map_err(|e| format!("find_nearest_resource failed: {}", e)),

            // get_player_info is a query
            "get_player_info" => self
                .mod_client
                .query("get_player_info", action.params.clone())
                .await
                .map_err(|e| format!("get_player_info failed: {}", e)),

            // scan_obstacles is a query
            "scan_obstacles" => self
                .mod_client
                .query("scan_obstacles", action.params.clone())
                .await
                .map_err(|e| format!("scan_obstacles failed: {}", e)),

            // clear_obstacles is an action
            "clear_obstacles" => self
                .mod_client
                .action("clear_obstacles", action.params.clone())
                .await
                .map_err(|e| format!("clear_obstacles failed: {}", e)),

            // All other standard actions go through the generic action endpoint
            "place_entity" | "mine_entity" | "craft_item" | "insert_item" | "take_item"
            | "set_recipe" | "rotate_entity" | "start_research" | "get_inventory" => self
                .mod_client
                .action(&action.action, action.params.clone())
                .await
                .map_err(|e| format!("{} failed: {}", action.action, e)),

            // Knowledge queries
            "get_recipe" | "get_technology_info" | "get_research_status" => self
                .mod_client
                .knowledge(&action.action, action.params.clone())
                .await
                .map_err(|e| format!("{} failed: {}", action.action, e)),

            // Validation queries
            "check_can_place" => self
                .mod_client
                .validation(&action.action, action.params.clone())
                .await
                .map_err(|e| format!("{} failed: {}", action.action, e)),

            unknown => Err(format!("Unknown action type: '{}'", unknown)),
        }
    }

    /// Capture current game state for error reporting
    async fn capture_game_state(&self) -> GameStateSnapshot {
        debug!("Capturing game state snapshot for failure report");

        // Get player info for position and inventory
        match self.mod_client.get_player_info().await {
            Ok(player_info) => {
                let inventory_summary: Vec<InventoryItem> = player_info
                    .inventory
                    .main
                    .iter()
                    .take(20) // Limit to 20 most relevant items
                    .map(|item| InventoryItem {
                        name: item.name.clone(),
                        count: item.count,
                    })
                    .collect();

                GameStateSnapshot {
                    player_position: Position {
                        x: player_info.position.x as f64,
                        y: player_info.position.y as f64,
                    },
                    player_inventory_summary: inventory_summary,
                }
            }
            Err(e) => {
                error!("Failed to capture game state: {}", e);
                GameStateSnapshot {
                    player_position: Position { x: 0.0, y: 0.0 },
                    player_inventory_summary: vec![],
                }
            }
        }
    }
}

/// Truncate a JSON value to a maximum string length for logging
fn truncate_json(value: &serde_json::Value, max_len: usize) -> String {
    let s = value.to_string();
    if s.len() > max_len {
        format!("{}...(truncated)", &s[..max_len])
    } else {
        s
    }
}
