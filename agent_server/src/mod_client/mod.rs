// Mod client - Communication with Factorio mod via RCON

use anyhow::{Result, bail, anyhow};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::time::Duration;
use tracing::{debug, error};

mod rcon;
pub mod query;
pub mod action;

#[allow(unused_imports)] // ScanFilters used by integration tests
pub use query::{
    PlayerInfo, ScanAreaParams, ScanAreaResult, ScanFilters,
    Position,
    FindNearestResourceParams, FindNearestResourceResult,
    RecipeInfo,
    CheckCanPlaceParams, CheckCanPlaceResult,
    GetProductionStatsParams, ProductionStatsResult,
    ResearchStatusResult,
    TechnologyInfoResult,
    ScanObstaclesParams, ScanObstaclesResult,
};
pub use action::{
    MoveToParams, MoveToResult,
    MineEntityParams, MineEntityResult,
    PlaceEntityParams, PlaceEntityResult,
    CraftItemParams, CraftItemResult,
    InsertItemParams, InsertItemResult,
    TakeItemParams, TakeItemResult,
    GetInventoryParams, GetInventoryResult,
    SetRecipeParams, SetRecipeResult,
    RotateEntityParams, RotateEntityResult,
    StartResearchParams, StartResearchResult,
    ClearObstaclesParams, ClearObstaclesResult,
};

// GUI types (Phase 7)
// GuiControlState and GuiQueueItem are defined at the bottom of this file

pub struct ModClient {
    rcon: rcon::RconClient,
    api_timeout: Duration,
}

impl ModClient {
    #[allow(dead_code)]
    pub async fn connect(rcon_host: &str, rcon_port: u16, rcon_password: &str) -> Result<Self> {
        Self::connect_with_timeout(rcon_host, rcon_port, rcon_password, 30).await
    }

    pub async fn connect_with_timeout(
        rcon_host: &str,
        rcon_port: u16,
        rcon_password: &str,
        api_timeout_secs: u64,
    ) -> Result<Self> {
        let rcon = rcon::RconClient::connect(rcon_host, rcon_port, rcon_password).await?;

        Ok(Self {
            rcon,
            api_timeout: Duration::from_secs(api_timeout_secs),
        })
    }

    pub async fn query(&self, tool_name: &str, params: Value) -> Result<Value> {
        let request = serde_json::json!({
            "endpoint": format!("query/{}", tool_name),
            "params": params
        });

        let request_json = serde_json::to_string(&request)?;

        // Call via RCON with timeout
        let response_str = tokio::time::timeout(
            self.api_timeout,
            self.rcon.call_remote("ai_agent", "execute", &request_json)
        ).await
            .map_err(|_| anyhow!("RCON query '{}' timed out after {:?}", tool_name, self.api_timeout))?
            ?;

        // Parse JSON response
        let response: Value = serde_json::from_str(&response_str)?;

        // Check success
        if let Some(false) = response.get("success").and_then(|v| v.as_bool()) {
            let error = response.get("error")
                .and_then(|v| v.as_str())
                .unwrap_or("Unknown error");

            bail!("Tool call failed: {}", error);
        }

        // Extract result field
        let result = response.get("result")
            .ok_or_else(|| anyhow!("Response missing result field"))?
            .clone();

        Ok(result)
    }

    pub async fn action(&self, tool_name: &str, params: Value) -> Result<Value> {
        let request = serde_json::json!({
            "endpoint": format!("action/{}", tool_name),
            "params": params
        });

        let request_json = serde_json::to_string(&request)?;

        // Call via RCON with timeout
        let response_str = tokio::time::timeout(
            self.api_timeout,
            self.rcon.call_remote("ai_agent", "execute", &request_json)
        ).await
            .map_err(|_| anyhow!("RCON action '{}' timed out after {:?}", tool_name, self.api_timeout))?
            ?;

        // Parse JSON response
        let response: Value = serde_json::from_str(&response_str)?;

        // Check success
        if let Some(false) = response.get("success").and_then(|v| v.as_bool()) {
            let error = response.get("error")
                .and_then(|v| v.as_str())
                .unwrap_or("Unknown error");
            let message = response.get("message")
                .and_then(|v| v.as_str())
                .unwrap_or("");

            bail!("Action failed: {} - {}", error, message);
        }

        // Extract result field
        let result = response.get("result")
            .ok_or_else(|| anyhow!("Response missing result field"))?
            .clone();

        Ok(result)
    }

    pub async fn knowledge(&self, tool_name: &str, params: Value) -> Result<Value> {
        let request = serde_json::json!({
            "endpoint": format!("knowledge/{}", tool_name),
            "params": params
        });

        let request_json = serde_json::to_string(&request)?;

        let response_str = tokio::time::timeout(
            self.api_timeout,
            self.rcon.call_remote("ai_agent", "execute", &request_json)
        ).await
            .map_err(|_| anyhow!("RCON knowledge '{}' timed out after {:?}", tool_name, self.api_timeout))?
            ?;

        let response: Value = serde_json::from_str(&response_str)?;

        if let Some(false) = response.get("success").and_then(|v| v.as_bool()) {
            let error = response.get("error")
                .and_then(|v| v.as_str())
                .unwrap_or("Unknown error");
            let message = response.get("message")
                .and_then(|v| v.as_str())
                .unwrap_or("");
            bail!("Knowledge query failed: {} - {}", error, message);
        }

        let result = response.get("result")
            .ok_or_else(|| anyhow!("Response missing result field"))?
            .clone();

        Ok(result)
    }

    pub async fn validation(&self, tool_name: &str, params: Value) -> Result<Value> {
        let request = serde_json::json!({
            "endpoint": format!("validation/{}", tool_name),
            "params": params
        });

        let request_json = serde_json::to_string(&request)?;

        let response_str = tokio::time::timeout(
            self.api_timeout,
            self.rcon.call_remote("ai_agent", "execute", &request_json)
        ).await
            .map_err(|_| anyhow!("RCON validation '{}' timed out after {:?}", tool_name, self.api_timeout))?
            ?;

        let response: Value = serde_json::from_str(&response_str)?;

        if let Some(false) = response.get("success").and_then(|v| v.as_bool()) {
            let error = response.get("error")
                .and_then(|v| v.as_str())
                .unwrap_or("Unknown error");
            let message = response.get("message")
                .and_then(|v| v.as_str())
                .unwrap_or("");
            bail!("Validation query failed: {} - {}", error, message);
        }

        let result = response.get("result")
            .ok_or_else(|| anyhow!("Response missing result field"))?
            .clone();

        Ok(result)
    }

    pub async fn health_check(&self) -> Result<Value> {
        let response_str = self.rcon
            .call_remote("ai_agent", "health", "")
            .await?;

        let response: Value = serde_json::from_str(&response_str)?;
        Ok(response)
    }

    // ========================================================================
    // Query tools
    // ========================================================================

    pub async fn get_player_info(&self) -> Result<PlayerInfo> {
        let result = self.query("get_player_info", serde_json::json!({})).await?;
        debug!("Raw get_player_info JSON: {}", serde_json::to_string_pretty(&result).unwrap_or_default());
        let player_info: PlayerInfo = serde_json::from_value(result.clone())
            .map_err(|e| {
                error!("Failed to deserialize PlayerInfo: {}. Raw JSON: {}", e, serde_json::to_string_pretty(&result).unwrap_or_default());
                e
            })?;
        Ok(player_info)
    }

    pub async fn scan_area(&self, params: ScanAreaParams) -> Result<ScanAreaResult> {
        let response = self
            .query("scan_area", serde_json::to_value(params)?)
            .await?;
        let result: ScanAreaResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn find_nearest_resource(&self, params: FindNearestResourceParams) -> Result<FindNearestResourceResult> {
        let response = self
            .query("find_nearest_resource", serde_json::to_value(params)?)
            .await?;
        let result: FindNearestResourceResult = serde_json::from_value(response)?;
        Ok(result)
    }

    // ========================================================================
    // Action tools
    // ========================================================================

    pub async fn move_to(&self, params: MoveToParams) -> Result<MoveToResult> {
        // Start movement
        let response = self
            .action("move_to", serde_json::to_value(params)?)
            .await?;

        let movement_id: u64 = response.get("movement_id")
            .and_then(|v| v.as_u64())
            .ok_or_else(|| anyhow!("Missing movement_id in response"))?;

        // Rust-side safety timeout: api_timeout + 5s buffer
        // This prevents infinite polling if the Lua side never reports back
        let timeout_secs = self.api_timeout.as_secs() + 5;
        let deadline = std::time::Instant::now() + Duration::from_secs(timeout_secs);

        // Poll for completion
        loop {
            if std::time::Instant::now() > deadline {
                return Err(anyhow!(
                    "move_to timed out after {}s (Rust-side safety limit, Lua timeout: {}s)",
                    timeout_secs,
                    self.api_timeout.as_secs()
                ));
            }

            tokio::time::sleep(Duration::from_millis(500)).await;

            let status_response = self.action(
                "get_movement_status",
                serde_json::json!({"movement_id": movement_id})
            ).await?;

            let status_str = status_response.get("status")
                .and_then(|v| v.as_str())
                .ok_or_else(|| anyhow!("Missing status in movement status response"))?;

            match status_str {
                "completed" => {
                    let final_position = status_response.get("final_position")
                        .ok_or_else(|| anyhow!("Missing final_position"))?
                        .clone();
                    let distance_traveled = status_response.get("distance_traveled")
                        .and_then(|v| v.as_f64())
                        .ok_or_else(|| anyhow!("Missing distance_traveled"))? as f32;
                    let time_taken = status_response.get("time_taken")
                        .and_then(|v| v.as_f64())
                        .ok_or_else(|| anyhow!("Missing time_taken"))? as f32;
                    let path_blocked = status_response.get("path_blocked")
                        .and_then(|v| v.as_bool())
                        .unwrap_or(false);

                    return Ok(MoveToResult {
                        status: "completed".to_string(),
                        final_position: serde_json::from_value(final_position)?,
                        distance_traveled,
                        time_taken,
                        path_blocked,
                    });
                }
                "timeout" => {
                    let final_position = status_response.get("final_position")
                        .ok_or_else(|| anyhow!("Missing final_position"))?
                        .clone();
                    let distance_traveled = status_response.get("distance_traveled")
                        .and_then(|v| v.as_f64())
                        .unwrap_or(0.0) as f32;
                    let time_taken = status_response.get("time_taken")
                        .and_then(|v| v.as_f64())
                        .unwrap_or(0.0) as f32;

                    return Ok(MoveToResult {
                        status: "timeout".to_string(),
                        final_position: serde_json::from_value(final_position)?,
                        distance_traveled,
                        time_taken,
                        path_blocked: false,
                    });
                }
                "moving" | "pending" => {
                    // Still in progress, continue polling
                }
                other => {
                    return Err(anyhow!(
                        "move_to received unexpected status: '{}'. Full response: {:?}",
                        other, status_response
                    ));
                }
            }
        }
    }

    pub async fn mine_entity(&self, params: MineEntityParams) -> Result<MineEntityResult> {
        let response = self
            .action("mine_entity", serde_json::to_value(params)?)
            .await?;
        let result: MineEntityResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn place_entity(&self, params: PlaceEntityParams) -> Result<PlaceEntityResult> {
        let response = self
            .action("place_entity", serde_json::to_value(params)?)
            .await?;
        let result: PlaceEntityResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn craft_item(&self, params: CraftItemParams) -> Result<CraftItemResult> {
        let response = self
            .action("craft_item", serde_json::to_value(params)?)
            .await?;
        let result: CraftItemResult = serde_json::from_value(response)?;
        Ok(result)
    }

    // ========================================================================
    // Knowledge tools
    // ========================================================================

    pub async fn get_recipe(&self, recipe_name: &str) -> Result<RecipeInfo> {
        let response = self
            .knowledge("get_recipe", serde_json::json!({"recipe_name": recipe_name}))
            .await?;
        let result: RecipeInfo = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn insert_item(&self, params: InsertItemParams) -> Result<InsertItemResult> {
        let response = self
            .action("insert_item", serde_json::to_value(params)?)
            .await?;
        let result: InsertItemResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn take_item(&self, params: TakeItemParams) -> Result<TakeItemResult> {
        let response = self
            .action("take_item", serde_json::to_value(params)?)
            .await?;
        let result: TakeItemResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn get_inventory(&self, params: GetInventoryParams) -> Result<GetInventoryResult> {
        let response = self
            .action("get_inventory", serde_json::to_value(params)?)
            .await?;
        let result: GetInventoryResult = serde_json::from_value(response)?;
        Ok(result)
    }

    // ========================================================================
    // Validation tools
    // ========================================================================

    pub async fn check_can_place(&self, params: CheckCanPlaceParams) -> Result<CheckCanPlaceResult> {
        let response = self
            .validation("check_can_place", serde_json::to_value(params)?)
            .await?;
        let result: CheckCanPlaceResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn get_production_stats(&self, params: GetProductionStatsParams) -> Result<ProductionStatsResult> {
        let response = self
            .query("get_production_stats", serde_json::to_value(params)?)
            .await?;
        let result: ProductionStatsResult = serde_json::from_value(response)?;
        Ok(result)
    }

    // ========================================================================
    // Phase 4 tools
    // ========================================================================

    pub async fn set_recipe(&self, params: SetRecipeParams) -> Result<SetRecipeResult> {
        let response = self
            .action("set_recipe", serde_json::to_value(params)?)
            .await?;
        let result: SetRecipeResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn rotate_entity(&self, params: RotateEntityParams) -> Result<RotateEntityResult> {
        let response = self
            .action("rotate_entity", serde_json::to_value(params)?)
            .await?;
        let result: RotateEntityResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn start_research(&self, params: StartResearchParams) -> Result<StartResearchResult> {
        let response = self
            .action("start_research", serde_json::to_value(params)?)
            .await?;
        let result: StartResearchResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn get_research_status(&self) -> Result<ResearchStatusResult> {
        let response = self
            .query("get_research_status", serde_json::json!({}))
            .await?;
        let result: ResearchStatusResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn get_technology_info(&self, technology_name: &str) -> Result<TechnologyInfoResult> {
        let response = self
            .knowledge("get_technology_info", serde_json::json!({"technology_name": technology_name}))
            .await?;
        let result: TechnologyInfoResult = serde_json::from_value(response)?;
        Ok(result)
    }

    // ========================================================================
    // Obstacle tools (Phase 4.5-9)
    // ========================================================================

    pub async fn scan_obstacles(&self, params: ScanObstaclesParams) -> Result<ScanObstaclesResult> {
        let response = self
            .query("scan_obstacles", serde_json::to_value(params)?)
            .await?;
        let result: ScanObstaclesResult = serde_json::from_value(response)?;
        Ok(result)
    }

    pub async fn clear_obstacles(&self, params: ClearObstaclesParams) -> Result<ClearObstaclesResult> {
        let response = self
            .action("clear_obstacles", serde_json::to_value(params)?)
            .await?;
        let result: ClearObstaclesResult = serde_json::from_value(response)?;
        Ok(result)
    }

    // ========================================================================
    // GUI push methods (Phase 7)
    // ========================================================================

    /// Push a status update to the in-game GUI
    pub async fn push_status_update(&self, status: &str, current_action: &str, current_goal: &str) -> Result<()> {
        let data = serde_json::json!({
            "status": status,
            "current_action": current_action,
            "current_goal": current_goal,
            "api_connected": true,
        });
        let json_str = serde_json::to_string(&data)?;
        let response = self.rcon.call_remote("ai_agent", "update_status", &json_str).await?;
        debug!("push_status_update response: {}", response);
        Ok(())
    }

    /// Push action queue state to the in-game GUI
    #[allow(dead_code)] // Used when action queue system (Phase 4.5) is active
    pub async fn push_action_queue(&self, queue: &[GuiQueueItem]) -> Result<()> {
        let data = serde_json::json!({
            "queue": queue,
        });
        let json_str = serde_json::to_string(&data)?;
        let response = self.rcon.call_remote("ai_agent", "update_action_queue", &json_str).await?;
        debug!("push_action_queue response: {}", response);
        Ok(())
    }

    /// Push a decision log entry to the in-game GUI
    pub async fn push_decision_log(&self, action: &str, outcome: &str, reasoning: &str) -> Result<()> {
        let data = serde_json::json!({
            "action": action,
            "outcome": outcome,
            "reasoning": reasoning,
        });
        let json_str = serde_json::to_string(&data)?;
        let response = self.rcon.call_remote("ai_agent", "log_decision", &json_str).await?;
        debug!("push_decision_log response: {}", response);
        Ok(())
    }

    /// Push an alert to the in-game GUI
    pub async fn push_alert(&self, severity: &str, message: &str, details: Option<&str>) -> Result<()> {
        let mut data = serde_json::json!({
            "severity": severity,
            "message": message,
        });
        if let Some(d) = details {
            data["details"] = serde_json::Value::String(d.to_string());
        }
        let json_str = serde_json::to_string(&data)?;
        let response = self.rcon.call_remote("ai_agent", "add_alert", &json_str).await?;
        debug!("push_alert response: {}", response);
        Ok(())
    }

    /// Get the GUI control state (pause/stop/speed) from the mod
    pub async fn get_gui_state(&self) -> Result<GuiControlState> {
        let response_str = self.rcon
            .call_remote("ai_agent", "get_gui_state", "")
            .await?;

        let response: Value = serde_json::from_str(&response_str)?;

        if let Some(false) = response.get("success").and_then(|v| v.as_bool()) {
            let error = response.get("error")
                .and_then(|v| v.as_str())
                .unwrap_or("Unknown error");
            bail!("get_gui_state failed: {}", error);
        }

        let result = response.get("result")
            .ok_or_else(|| anyhow!("Response missing result field"))?
            .clone();

        let state: GuiControlState = serde_json::from_value(result)?;
        Ok(state)
    }
}

/// GUI control state returned from the mod
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GuiControlState {
    pub enabled: bool,
    pub paused: bool,
    pub decision_interval: u32,
    pub status: String,
}

/// Queue item for GUI display
#[allow(dead_code)] // Used when action queue system (Phase 4.5) is active
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GuiQueueItem {
    pub action: String,
    pub summary: String,
    pub status: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub description: Option<String>,
}
