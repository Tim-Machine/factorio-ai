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

/// Generic deserializer for Lua arrays that may come as JSON `[]`, `{}` (empty Lua table),
/// or `null`. Lua's `helpers.table_to_json()` serializes empty tables `{}` as JSON objects
/// `{}` instead of arrays `[]`, which breaks serde's default Vec deserialization.
///
/// Used across query.rs and action.rs for all Vec fields in Lua responses.
pub(super) fn deserialize_lua_array<'de, D, T>(deserializer: D) -> Result<Vec<T>, D::Error>
where
    D: serde::Deserializer<'de>,
    T: serde::de::DeserializeOwned,
{
    use serde_json::Value;
    let value = Value::deserialize(deserializer)?;
    match value {
        Value::Array(arr) => arr
            .into_iter()
            .map(|v| serde_json::from_value(v).map_err(serde::de::Error::custom))
            .collect(),
        Value::Object(_) | Value::Null => Ok(Vec::new()),
        _ => Err(serde::de::Error::custom(
            "expected array, object, or null for Lua array field",
        )),
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Inventory {
    /// Main inventory items. Lua empty tables `{}` serialize as JSON `{}` (object)
    /// rather than `[]` (array), so we use a custom deserializer to handle both.
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub main: Vec<InventoryItem>,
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

    /// Crafting queue may be an empty Lua table `{}` which serializes as JSON `{}`
    #[serde(deserialize_with = "deserialize_lua_array", default)]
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
    #[serde(default)]
    pub direction: u8,
    #[serde(default)]
    pub health: f32,
    #[serde(default)]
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
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub entities: Vec<Entity>,
    pub area_scanned: AreaInfo,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AreaInfo {
    pub center: Position,
    pub radius: f32,
    pub entity_count: usize,
    #[serde(default)]
    pub total_in_area: Option<usize>,
    #[serde(default)]
    pub capped: Option<bool>,
}

// ============================================================================
// find_nearest_resource
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindNearestResourceParams {
    pub resource_type: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub origin: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub max_distance: Option<f32>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub min_amount: Option<u32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResourcePatchInfo {
    pub center: Position,
    pub distance: f32,
    pub total_amount: u64,
    pub tile_count: u32,
    pub richness: String,
    pub bounding_box: BoundingBox,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BoundingBox {
    pub left_top: Position,
    pub right_bottom: Position,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindNearestResourceResult {
    pub found: bool,
    pub resource_type: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub patch: Option<ResourcePatchInfo>,
}

// ============================================================================
// Knowledge tool types (get_recipe)
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RecipeIngredient {
    pub name: String,
    pub r#type: String,
    pub amount: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RecipeProduct {
    pub name: String,
    pub r#type: String,
    pub amount: f32,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub probability: Option<f32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RecipeInfo {
    pub name: String,
    pub enabled: bool,
    pub category: String,
    pub ingredients: Vec<RecipeIngredient>,
    pub products: Vec<RecipeProduct>,
    pub energy_required: f32,

    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub crafting_machines: Vec<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub unlocked_by: Option<String>,
}

// ============================================================================
// Validation tool types (check_can_place)
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CheckCanPlaceParams {
    pub entity_name: String,
    pub position: Position,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub direction: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub check_inventory: Option<bool>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CheckCanPlaceResult {
    pub can_place: bool,
    pub position: Position,
    pub direction: String,
    pub in_inventory: bool,
    pub inventory_count: u32,
    pub in_reach: bool,

    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub collisions: Vec<String>,

    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub warnings: Vec<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub reason: Option<String>,
}

// ============================================================================
// get_production_stats
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GetProductionStatsParams {
    pub item_name: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionFlow {
    pub total: u64,
    pub rate: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionStatsResult {
    pub item_name: String,
    pub production: ProductionFlow,
    pub consumption: ProductionFlow,
    pub net_rate: f64,
    pub current_storage: u64,
    pub trend: String,
}

// ============================================================================
// get_research_status
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CurrentResearch {
    pub name: String,
    pub progress: f64,
    pub level: u32,
    pub required_science: Vec<ScienceRequirement>,
    pub labs_working: u32,
    pub labs_idle: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScienceRequirement {
    pub name: String,
    pub count: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AvailableResearch {
    pub name: String,
    pub can_research: bool,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub required_science: Vec<ScienceRequirement>,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub prerequisites: Vec<String>,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub unlocks: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResearchStatusResult {
    pub current_research: Option<CurrentResearch>,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub completed_research: Vec<String>,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub available_research: Vec<AvailableResearch>,

    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub research_queue: Vec<String>,
}

// ============================================================================
// get_technology_info
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TechPrerequisite {
    pub name: String,
    pub researched: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TechEffect {
    pub r#type: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub recipe: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub modifier: Option<f64>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TechnologyInfoResult {
    pub name: String,
    pub level: u32,
    pub researched: bool,
    pub enabled: bool,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub prerequisites: Vec<TechPrerequisite>,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub research_unit_ingredients: Vec<ScienceRequirement>,
    pub research_unit_count: u32,
    pub research_unit_energy: f64,
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub effects: Vec<TechEffect>,
    pub can_research_now: bool,
}

// ============================================================================
// scan_obstacles
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanObstaclesParams {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub center: Option<Position>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub radius: Option<f32>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Obstacle {
    pub entity_id: Option<u64>,

    #[serde(rename = "type")]
    pub obstacle_type: String,

    pub name: String,
    pub position: Position,
    pub can_be_removed: bool,
    pub health: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ObstacleCounts {
    pub trees: u32,
    pub rocks: u32,
    pub cliffs: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScanObstaclesResult {
    #[serde(deserialize_with = "deserialize_lua_array", default)]
    pub obstacles: Vec<Obstacle>,
    pub counts: ObstacleCounts,
    pub total: u32,
    pub center: Position,
    pub radius: f32,
}

// ============================================================================
// Unit tests
// ============================================================================

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_position_serialization() {
        let pos = Position { x: 10.5, y: -20.0 };
        let json = serde_json::to_value(&pos).unwrap();
        assert_eq!(json["x"], 10.5);
        assert_eq!(json["y"], -20.0);

        // Test roundtrip
        let roundtrip: Position = serde_json::from_value(json).unwrap();
        assert!((roundtrip.x - 10.5).abs() < 0.01);
        assert!((roundtrip.y - (-20.0)).abs() < 0.01);
    }

    #[test]
    fn test_find_nearest_resource_params() {
        let params = FindNearestResourceParams {
            resource_type: "iron-ore".to_string(),
            origin: None,
            max_distance: Some(500.0),
            min_amount: Some(1000),
        };
        let json = serde_json::to_value(&params).unwrap();
        assert_eq!(json["resource_type"], "iron-ore");
        assert_eq!(json["max_distance"], 500.0);
    }

    #[test]
    fn test_find_nearest_resource_result_found() {
        let json = serde_json::json!({
            "found": true,
            "resource_type": "iron-ore",
            "patch": {
                "center": {"x": 125.5, "y": -45.0},
                "distance": 134.5,
                "total_amount": 45000,
                "tile_count": 250,
                "richness": "medium",
                "bounding_box": {
                    "left_top": {"x": 118.0, "y": -52.0},
                    "right_bottom": {"x": 133.0, "y": -38.0}
                }
            }
        });
        let result: FindNearestResourceResult = serde_json::from_value(json).unwrap();
        assert!(result.found);
        assert!(result.patch.is_some());
        let patch = result.patch.unwrap();
        assert_eq!(patch.total_amount, 45000);
        assert_eq!(patch.richness, "medium");
    }

    #[test]
    fn test_find_nearest_resource_result_not_found() {
        let json = serde_json::json!({
            "found": false,
            "resource_type": "uranium-ore"
        });
        let result: FindNearestResourceResult = serde_json::from_value(json).unwrap();
        assert!(!result.found);
        assert!(result.patch.is_none());
    }

    #[test]
    fn test_recipe_info_deserialization() {
        let json = serde_json::json!({
            "name": "iron-gear-wheel",
            "enabled": true,
            "category": "crafting",
            "ingredients": [
                {"name": "iron-plate", "type": "item", "amount": 2.0}
            ],
            "products": [
                {"name": "iron-gear-wheel", "type": "item", "amount": 1.0, "probability": 1.0}
            ],
            "energy_required": 0.5,
            "crafting_machines": ["assembling-machine-1", "player"],
            "unlocked_by": "automation"
        });
        let recipe: RecipeInfo = serde_json::from_value(json).unwrap();
        assert_eq!(recipe.name, "iron-gear-wheel");
        assert!(recipe.enabled);
        assert_eq!(recipe.ingredients.len(), 1);
        assert_eq!(recipe.products.len(), 1);
        assert_eq!(recipe.energy_required, 0.5);
    }

    #[test]
    fn test_check_can_place_params() {
        let params = CheckCanPlaceParams {
            entity_name: "stone-furnace".to_string(),
            position: Position { x: 10.0, y: 20.0 },
            direction: Some("north".to_string()),
            check_inventory: Some(true),
        };
        let json = serde_json::to_value(&params).unwrap();
        assert_eq!(json["entity_name"], "stone-furnace");
        assert_eq!(json["check_inventory"], true);
    }

    #[test]
    fn test_check_can_place_result() {
        let json = serde_json::json!({
            "can_place": true,
            "position": {"x": 10.0, "y": 20.0},
            "direction": "north",
            "in_inventory": true,
            "inventory_count": 5,
            "in_reach": true,
            "collisions": [],
            "warnings": ["Will remove 1 tree"]
        });
        let result: CheckCanPlaceResult = serde_json::from_value(json).unwrap();
        assert!(result.can_place);
        assert!(result.in_inventory);
        assert_eq!(result.warnings.len(), 1);
    }

    #[test]
    fn test_check_can_place_result_lua_empty_tables() {
        // Lua's helpers.table_to_json() serializes empty tables {} as JSON objects {}
        // instead of arrays []. This must not crash deserialization.
        let json = serde_json::json!({
            "can_place": false,
            "position": {"x": 10.0, "y": 20.0},
            "direction": "north",
            "in_inventory": true,
            "inventory_count": 5,
            "in_reach": false,
            "collisions": {},
            "warnings": {},
            "reason": "Entity would collide"
        });
        let result: CheckCanPlaceResult = serde_json::from_value(json).unwrap();
        assert!(!result.can_place);
        assert!(result.collisions.is_empty());
        assert!(result.warnings.is_empty());
        assert_eq!(result.reason, Some("Entity would collide".to_string()));
    }

    #[test]
    fn test_production_stats_deserialization() {
        let json = serde_json::json!({
            "item_name": "iron-plate",
            "production": {"total": 1250, "rate": 20.83},
            "consumption": {"total": 980, "rate": 16.33},
            "net_rate": 4.5,
            "current_storage": 8500,
            "trend": "increasing"
        });
        let result: ProductionStatsResult = serde_json::from_value(json).unwrap();
        assert_eq!(result.item_name, "iron-plate");
        assert_eq!(result.net_rate, 4.5);
        assert_eq!(result.trend, "increasing");
    }

    #[test]
    fn test_scan_obstacles_result_deserialization() {
        let json = serde_json::json!({
            "obstacles": [
                {
                    "entity_id": 101,
                    "type": "tree",
                    "name": "tree-01",
                    "position": {"x": 10.5, "y": 20.5},
                    "can_be_removed": true,
                    "health": 50.0
                },
                {
                    "entity_id": 102,
                    "type": "rock",
                    "name": "rock-big",
                    "position": {"x": 15.0, "y": 25.0},
                    "can_be_removed": true,
                    "health": 100.0
                },
                {
                    "entity_id": null,
                    "type": "cliff",
                    "name": "cliff",
                    "position": {"x": 18.0, "y": 22.0},
                    "can_be_removed": false,
                    "health": 0.0
                }
            ],
            "counts": {"trees": 1, "rocks": 1, "cliffs": 1},
            "total": 3,
            "center": {"x": 15.0, "y": 22.0},
            "radius": 30.0
        });
        let result: ScanObstaclesResult = serde_json::from_value(json).unwrap();
        assert_eq!(result.obstacles.len(), 3);
        assert_eq!(result.total, 3);
        assert_eq!(result.counts.trees, 1);
        assert_eq!(result.counts.rocks, 1);
        assert_eq!(result.counts.cliffs, 1);
        assert_eq!(result.obstacles[0].obstacle_type, "tree");
        assert!(result.obstacles[0].can_be_removed);
        assert!(!result.obstacles[2].can_be_removed);
    }

    #[test]
    fn test_scan_obstacles_result_empty_obstacles() {
        // Lua empty table {} comes as JSON object {} instead of array []
        let json = serde_json::json!({
            "obstacles": {},
            "counts": {"trees": 0, "rocks": 0, "cliffs": 0},
            "total": 0,
            "center": {"x": 0.0, "y": 0.0},
            "radius": 30.0
        });
        let result: ScanObstaclesResult = serde_json::from_value(json).unwrap();
        assert!(result.obstacles.is_empty());
        assert_eq!(result.total, 0);
    }
}
