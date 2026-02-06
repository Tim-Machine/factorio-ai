use serde::{Deserialize, Serialize};
use super::query::Position;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MoveToParams {
    pub position: Position,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub radius: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub timeout: Option<f32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MoveToResult {
    pub status: String,
    pub final_position: Position,
    pub distance_traveled: f32,
    pub time_taken: f32,
    pub path_blocked: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct MoveToStartResult {
    pub status: String,
    pub movement_id: u64,
    pub estimated_time: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct MovementStatus {
    pub status: String,
    pub player_index: u32,
    pub target: Position,
    pub radius: f32,
    pub started_at: u64,
    pub start_position: Position,
    pub timeout_ticks: u64,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub final_position: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub distance_traveled: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub time_taken: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub path_blocked: Option<bool>,
}
