use serde::{Deserialize, Serialize};
use super::query::{Position, InventoryItem, deserialize_lua_array};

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
    #[serde(deserialize_with = "deserialize_lua_array", default)]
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

    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub missing_ingredients: Vec<MissingIngredient>,

    #[serde(deserialize_with = "deserialize_lua_array", default)]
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
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub items_inserted: Vec<InventoryItem>,

    #[serde(deserialize_with = "deserialize_lua_array", default)]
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
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub items_taken: Vec<InventoryItem>,

    #[serde(deserialize_with = "deserialize_lua_array", default)]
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
    #[serde(deserialize_with = "deserialize_lua_array", default)]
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

    #[serde(deserialize_with = "deserialize_lua_array", default)]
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
// clear_obstacles
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ClearObstaclesParams {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub center: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub radius: Option<f32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ClearedObstacle {
    pub entity_id: Option<u64>,

    #[serde(rename = "type")]
    pub obstacle_type: String,

    pub name: String,
    pub position: Position,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SkippedObstacle {
    pub entity_id: Option<u64>,

    #[serde(rename = "type")]
    pub obstacle_type: String,

    pub name: String,
    pub position: Position,
    pub reason: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ClearObstacleCounts {
    pub cleared: u32,
    pub failed: u32,
    pub skipped: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ClearObstaclesResult {
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub cleared: Vec<ClearedObstacle>,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub failed: Vec<ClearedObstacle>,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub skipped: Vec<SkippedObstacle>,
    pub counts: ClearObstacleCounts,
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

    #[test]
    fn test_clear_obstacles_result_deserialization() {
        let json = serde_json::json!({
            "cleared": [
                {
                    "entity_id": 101,
                    "type": "tree",
                    "name": "tree-01",
                    "position": {"x": 10.5, "y": 20.5}
                },
                {
                    "entity_id": 102,
                    "type": "rock",
                    "name": "big-rock",
                    "position": {"x": 15.0, "y": 25.0}
                }
            ],
            "failed": [],
            "skipped": [
                {
                    "entity_id": null,
                    "type": "cliff",
                    "name": "cliff",
                    "position": {"x": 18.0, "y": 22.0},
                    "reason": "Requires cliff explosives"
                }
            ],
            "counts": {"cleared": 2, "failed": 0, "skipped": 1}
        });
        let result: ClearObstaclesResult = serde_json::from_value(json).unwrap();
        assert_eq!(result.cleared.len(), 2);
        assert_eq!(result.failed.len(), 0);
        assert_eq!(result.skipped.len(), 1);
        assert_eq!(result.counts.cleared, 2);
        assert_eq!(result.counts.skipped, 1);
        assert_eq!(result.cleared[0].obstacle_type, "tree");
        assert_eq!(result.skipped[0].reason, "Requires cliff explosives");
    }

    #[test]
    fn test_clear_obstacles_result_empty_lua_tables() {
        // Lua empty table {} comes as JSON object {} instead of array []
        let json = serde_json::json!({
            "cleared": {},
            "failed": {},
            "skipped": {},
            "counts": {"cleared": 0, "failed": 0, "skipped": 0}
        });
        let result: ClearObstaclesResult = serde_json::from_value(json).unwrap();
        assert!(result.cleared.is_empty());
        assert!(result.failed.is_empty());
        assert!(result.skipped.is_empty());
    }
}
