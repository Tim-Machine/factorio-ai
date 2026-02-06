use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Position {
    pub x: f32,
    pub y: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InventoryItem {
    pub name: String,
    pub count: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Inventory {
    pub main: Vec<InventoryItem>,
    pub quickbar: Vec<InventoryItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CraftingQueueItem {
    pub recipe: String,
    pub count: u32,
    pub progress: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlayerInfo {
    pub position: Position,
    pub surface: String,
    pub health: f32,
    pub max_health: f32,
    pub inventory: Inventory,
    pub walking_state: String,
    pub build_distance: f32,
    pub reach_distance: f32,
    pub crafting_queue: Vec<CraftingQueueItem>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub armor: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub mining_target: Option<u64>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub selected_entity: Option<u64>,
}

// scan_area data structures

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanAreaParams {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub center: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub radius: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub filters: Option<ScanFilters>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanFilters {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub r#type: Option<Vec<String>>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub name: Option<Vec<String>>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub force: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Entity {
    pub id: Option<u64>,
    pub name: String,
    pub r#type: String,
    pub position: Position,
    pub direction: u8,
    pub health: f32,
    pub max_health: f32,
    pub force: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub status: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub recipe: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub crafting_progress: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub crafting_speed: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub amount: Option<u32>, // For resources

    #[serde(skip_serializing_if = "Option::is_none")]
    pub mining_target: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub mining_progress: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub pickup_target: Option<u64>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub drop_target: Option<u64>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub inventory: Option<HashMap<String, Vec<InventoryItem>>>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanAreaResult {
    pub entities: Vec<Entity>,
    pub area_scanned: AreaInfo,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AreaInfo {
    pub center: Position,
    pub radius: f32,
    pub entity_count: usize,
}
