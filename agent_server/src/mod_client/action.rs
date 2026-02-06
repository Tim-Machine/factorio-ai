use serde::{Deserialize, Serialize};
use super::query::{Position, InventoryItem};

// ============================================================================
// move_to
// ============================================================================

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

// ============================================================================
// mine_entity
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MineEntityParams {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub entity_id: Option<u64>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub position: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub count: Option<u32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MineEntityResult {
    pub entity_mined: String,
    pub entity_type: String,
    pub position: Position,
    pub items_received: Vec<InventoryItem>,
    pub entity_destroyed: bool,
}

// ============================================================================
// place_entity
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlaceEntityParams {
    pub name: String,
    pub position: Position,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub direction: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub recipe: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlaceEntityResult {
    pub entity_id: Option<u64>,
    pub name: String,
    pub r#type: String,
    pub position: Position,
    pub direction: String,
    pub item_consumed: bool,
}

// ============================================================================
// craft_item
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CraftItemParams {
    pub recipe: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub count: Option<u32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IngredientInfo {
    pub name: String,
    pub required: u32,
    pub available: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MissingIngredient {
    pub name: String,
    pub required: u32,
    pub available: u32,
    pub short: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CraftItemResult {
    pub recipe: String,
    pub count_queued: u32,
    pub can_craft: bool,
    pub max_craftable: u32,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub crafting_time: Option<f32>,

    #[serde(default)]
    pub missing_ingredients: Vec<MissingIngredient>,

    #[serde(default)]
    pub ingredients_available: Vec<IngredientInfo>,
}

// ============================================================================
// insert_item
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InsertItemParams {
    pub entity_id: u64,
    pub items: Vec<InventoryItem>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub inventory_type: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InsertItemResult {
    pub entity_id: u64,
    pub items_inserted: Vec<InventoryItem>,

    #[serde(default)]
    pub items_remaining: Vec<InventoryItem>,

    pub inventory_full: bool,
}

// ============================================================================
// take_item
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TakeItemParams {
    pub entity_id: u64,
    pub items: Vec<InventoryItem>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub inventory_type: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TakeItemResult {
    pub entity_id: u64,
    pub items_taken: Vec<InventoryItem>,

    #[serde(default)]
    pub items_remaining_in_entity: Vec<InventoryItem>,

    pub player_inventory_full: bool,
}

// ============================================================================
// get_inventory (query for entity inventory)
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GetInventoryParams {
    pub entity_id: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InventorySlot {
    pub size: u32,
    pub items: Vec<InventoryItem>,
    pub empty_slots: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GetInventoryResult {
    pub entity_id: u64,
    pub entity_name: String,
    pub inventories: std::collections::HashMap<String, InventorySlot>,
}

// ============================================================================
// set_recipe
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SetRecipeParams {
    pub entity_id: u64,
    pub recipe: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SetRecipeResult {
    pub entity_id: u64,
    pub old_recipe: Option<String>,
    pub new_recipe: String,

    #[serde(default)]
    pub items_returned: Vec<InventoryItem>,
}

// ============================================================================
// rotate_entity
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RotateEntityParams {
    pub entity_id: u64,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub direction: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub reverse: Option<bool>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RotateEntityResult {
    pub entity_id: u64,
    pub old_direction: String,
    pub new_direction: String,
}

// ============================================================================
// start_research
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StartResearchParams {
    pub technology: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StartResearchResult {
    pub technology: String,
    pub prerequisites_met: bool,
    pub already_researched: bool,
    pub started: bool,
}

// ============================================================================
// Unit tests
// ============================================================================

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_mine_entity_params_serialization() {
        let params = MineEntityParams {
            entity_id: Some(12345),
            position: None,
            count: None,
        };
        let json = serde_json::to_value(&params).unwrap();
        assert_eq!(json["entity_id"], 12345);
        assert!(json.get("position").is_none());
    }

    #[test]
    fn test_mine_entity_params_by_position() {
        let params = MineEntityParams {
            entity_id: None,
            position: Some(Position { x: 10.0, y: 20.0 }),
            count: Some(5),
        };
        let json = serde_json::to_value(&params).unwrap();
        assert_eq!(json["position"]["x"], 10.0);
        assert_eq!(json["count"], 5);
    }

    #[test]
    fn test_place_entity_params_serialization() {
        let params = PlaceEntityParams {
            name: "stone-furnace".to_string(),
            position: Position { x: 100.5, y: 50.5 },
            direction: Some("north".to_string()),
            recipe: Some("iron-plate".to_string()),
        };
        let json = serde_json::to_value(&params).unwrap();
        assert_eq!(json["name"], "stone-furnace");
        assert_eq!(json["position"]["x"], 100.5);
        assert_eq!(json["direction"], "north");
        assert_eq!(json["recipe"], "iron-plate");
    }

    #[test]
    fn test_place_entity_params_minimal() {
        let params = PlaceEntityParams {
            name: "transport-belt".to_string(),
            position: Position { x: 5.0, y: 10.0 },
            direction: None,
            recipe: None,
        };
        let json = serde_json::to_value(&params).unwrap();
        assert_eq!(json["name"], "transport-belt");
        assert!(json.get("direction").is_none());
        assert!(json.get("recipe").is_none());
    }

    #[test]
    fn test_craft_item_params_serialization() {
        let params = CraftItemParams {
            recipe: "iron-gear-wheel".to_string(),
            count: Some(10),
        };
        let json = serde_json::to_value(&params).unwrap();
        assert_eq!(json["recipe"], "iron-gear-wheel");
        assert_eq!(json["count"], 10);
    }

    #[test]
    fn test_craft_item_result_deserialization() {
        let json = serde_json::json!({
            "recipe": "iron-gear-wheel",
            "count_queued": 10,
            "can_craft": true,
            "max_craftable": 25,
            "crafting_time": 5.0,
            "missing_ingredients": [],
            "ingredients_available": [
                {"name": "iron-plate", "required": 20, "available": 50}
            ]
        });
        let result: CraftItemResult = serde_json::from_value(json).unwrap();
        assert_eq!(result.recipe, "iron-gear-wheel");
        assert_eq!(result.count_queued, 10);
        assert!(result.can_craft);
        assert_eq!(result.max_craftable, 25);
        assert_eq!(result.ingredients_available.len(), 1);
    }

    #[test]
    fn test_mine_entity_result_deserialization() {
        let json = serde_json::json!({
            "entity_mined": "iron-ore",
            "entity_type": "resource",
            "position": {"x": 10.0, "y": 20.0},
            "items_received": [{"name": "iron-ore", "count": 1}],
            "entity_destroyed": true
        });
        let result: MineEntityResult = serde_json::from_value(json).unwrap();
        assert_eq!(result.entity_mined, "iron-ore");
        assert_eq!(result.items_received.len(), 1);
        assert!(result.entity_destroyed);
    }

    #[test]
    fn test_place_entity_result_deserialization() {
        let json = serde_json::json!({
            "entity_id": 12345,
            "name": "stone-furnace",
            "type": "furnace",
            "position": {"x": 100.5, "y": 50.5},
            "direction": "north",
            "item_consumed": true
        });
        let result: PlaceEntityResult = serde_json::from_value(json).unwrap();
        assert_eq!(result.entity_id, Some(12345));
        assert_eq!(result.name, "stone-furnace");
        assert!(result.item_consumed);
    }
}
