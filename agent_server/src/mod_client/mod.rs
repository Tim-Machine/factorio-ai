// Mod client - Communication with Factorio mod via RCON

use anyhow::{Result, bail, anyhow};
use serde_json::Value;
use std::time::Duration;

mod rcon;
pub mod query;
pub mod action;

pub use query::{PlayerInfo, ScanAreaParams, ScanAreaResult, Position};
pub use action::{MoveToParams, MoveToResult};

pub struct ModClient {
    rcon: rcon::RconClient,
}

impl ModClient {
    pub async fn connect(rcon_host: &str, rcon_port: u16, rcon_password: &str) -> Result<Self> {
        let rcon = rcon::RconClient::connect(rcon_host, rcon_port, rcon_password).await?;

        Ok(Self { rcon })
    }

    pub async fn query(&self, tool_name: &str, params: Value) -> Result<Value> {
        let request = serde_json::json!({
            "endpoint": format!("query/{}", tool_name),
            "params": params
        });

        let request_json = serde_json::to_string(&request)?;

        // Call via RCON
        let response_str = self.rcon
            .call_remote("ai_agent", "execute", &request_json)
            .await?;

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

        // Call via RCON
        let response_str = self.rcon
            .call_remote("ai_agent", "execute", &request_json)
            .await?;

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

    pub async fn health_check(&self) -> Result<Value> {
        let response_str = self.rcon
            .call_remote("ai_agent", "health", "")
            .await?;

        let response: Value = serde_json::from_str(&response_str)?;
        Ok(response)
    }

    pub async fn get_player_info(&self) -> Result<PlayerInfo> {
        let result = self.query("get_player_info", serde_json::json!({})).await?;
        let player_info: PlayerInfo = serde_json::from_value(result)?;
        Ok(player_info)
    }

    pub async fn scan_area(&self, params: ScanAreaParams) -> Result<ScanAreaResult> {
        let response = self
            .query("scan_area", serde_json::to_value(params)?)
            .await?;

        let result: ScanAreaResult = serde_json::from_value(response)?;

        Ok(result)
    }

    pub async fn move_to(&self, params: MoveToParams) -> Result<MoveToResult> {
        // Start movement
        let response = self
            .action("move_to", serde_json::to_value(params)?)
            .await?;

        let movement_id: u64 = response.get("movement_id")
            .and_then(|v| v.as_u64())
            .ok_or_else(|| anyhow!("Missing movement_id in response"))?;

        // Poll for completion
        loop {
            tokio::time::sleep(Duration::from_millis(500)).await;

            let status_response = self.action(
                "get_movement_status",
                serde_json::json!({"movement_id": movement_id})
            ).await?;

            let status_str = status_response.get("status")
                .and_then(|v| v.as_str())
                .ok_or_else(|| anyhow!("Missing status in movement status response"))?;

            if status_str == "completed" {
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
            } else if status_str == "timeout" {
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

            // Still moving, keep polling
        }
    }
}
