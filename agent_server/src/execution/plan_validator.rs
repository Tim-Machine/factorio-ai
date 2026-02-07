// Plan validation - pre-flight checks before execution
//
// Story 4.5-5: Validates action plans before execution to catch syntax errors,
// parameter issues, and obvious problems.

use crate::execution::action_queue::{ActionPlan, PlannedAction};
use serde::{Deserialize, Serialize};

/// Result of plan validation
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ValidationResult {
    pub valid: bool,
    pub errors: Vec<ValidationError>,
    pub warnings: Vec<String>,
}

impl ValidationResult {
    pub fn success() -> Self {
        Self {
            valid: true,
            errors: Vec::new(),
            warnings: Vec::new(),
        }
    }

    pub fn add_error(&mut self, error: ValidationError) {
        self.valid = false;
        self.errors.push(error);
    }

    pub fn add_warning(&mut self, warning: String) {
        self.warnings.push(warning);
    }

    /// Format validation errors for the LLM to fix
    pub fn format_for_llm(&self) -> String {
        let mut output = String::new();

        output.push_str("## Plan Validation Failed\n\n");
        output.push_str(&format!(
            "Found {} error(s) in the submitted plan:\n\n",
            self.errors.len()
        ));

        for (i, error) in self.errors.iter().enumerate() {
            output.push_str(&format!("### Error {}\n\n", i + 1));

            if let Some(seq) = error.action_sequence {
                output.push_str(&format!("**Action {} (step {})**: ", seq, seq + 1));
            }

            output.push_str(&format!("{}\n", error.message));

            if let Some(suggestion) = &error.suggestion {
                output.push_str(&format!("**Suggestion**: {}\n", suggestion));
            }

            output.push('\n');
        }

        if !self.warnings.is_empty() {
            output.push_str("## Warnings\n\n");
            for warning in &self.warnings {
                output.push_str(&format!("- {}\n", warning));
            }
            output.push('\n');
        }

        output.push_str(
            "Please fix these errors and resubmit the plan using submit_action_plan.\n",
        );

        output
    }
}

/// A single validation error
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ValidationError {
    pub action_sequence: Option<usize>,
    pub error_type: ValidationErrorType,
    pub message: String,
    pub suggestion: Option<String>,
}

/// Categories of validation errors
#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum ValidationErrorType {
    StructureError,
    MissingParameter,
    InvalidParameterType,
    InvalidActionName,
    InvalidPosition,
    InvalidValue,
}

/// Validates action plans before execution
pub struct PlanValidator {
    /// Known valid action names
    valid_actions: Vec<&'static str>,
}

impl PlanValidator {
    pub fn new() -> Self {
        Self {
            valid_actions: vec![
                "move_to",
                "place_entity",
                "mine_entity",
                "craft_item",
                "insert_item",
                "take_item",
                "scan_area",
                "set_recipe",
                "rotate_entity",
                "start_research",
                "get_player_info",
                "get_inventory",
                "find_nearest_resource",
                "get_recipe",
                "get_technology_info",
                "get_research_status",
                "check_can_place",
                "scan_obstacles",
                "clear_obstacles",
            ],
        }
    }

    /// Validate an entire plan, collecting all errors
    pub fn validate(&self, plan: &ActionPlan) -> ValidationResult {
        let mut result = ValidationResult::success();

        // 1. Structure: must have actions
        if plan.actions.is_empty() {
            result.add_error(ValidationError {
                action_sequence: None,
                error_type: ValidationErrorType::StructureError,
                message: "Plan must contain at least one action".to_string(),
                suggestion: Some("Add actions to the plan".to_string()),
            });
            return result;
        }

        // 2. Validate sequence numbers
        for (i, action) in plan.actions.iter().enumerate() {
            if action.sequence != i {
                result.add_error(ValidationError {
                    action_sequence: Some(i),
                    error_type: ValidationErrorType::StructureError,
                    message: format!(
                        "Action sequence mismatch at index {}: expected {}, got {}",
                        i, i, action.sequence
                    ),
                    suggestion: Some(format!("Set sequence to {}", i)),
                });
            }
        }

        // 3. Validate each action
        for action in &plan.actions {
            self.validate_action(action, &mut result);
        }

        // 4. Warn on large plans
        if plan.actions.len() > 100 {
            result.add_warning(format!(
                "Plan has {} actions. Consider breaking into smaller sub-plans for reliability.",
                plan.actions.len()
            ));
        }

        result
    }

    fn validate_action(&self, action: &PlannedAction, result: &mut ValidationResult) {
        // Check action name is known
        if !self.valid_actions.contains(&action.action.as_str()) {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::InvalidActionName,
                message: format!("Unknown action type: '{}'", action.action),
                suggestion: Some(format!(
                    "Valid actions: {}",
                    self.valid_actions.join(", ")
                )),
            });
            return;
        }

        // Check params is an object
        if !action.params.is_object() {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::StructureError,
                message: format!(
                    "Action '{}': params must be a JSON object, got {}",
                    action.action,
                    json_type_name(&action.params)
                ),
                suggestion: Some("Wrap params in {}".to_string()),
            });
            return;
        }

        // Action-specific validation
        match action.action.as_str() {
            "move_to" => self.validate_move_to(action, result),
            "place_entity" => self.validate_place_entity(action, result),
            "mine_entity" => self.validate_mine_entity(action, result),
            "craft_item" => self.validate_craft_item(action, result),
            "insert_item" => self.validate_insert_item(action, result),
            "take_item" => self.validate_take_item(action, result),
            "set_recipe" => self.validate_set_recipe(action, result),
            "rotate_entity" => self.validate_rotate_entity(action, result),
            "scan_obstacles" | "clear_obstacles" => {
                self.validate_obstacle_params(action, result)
            }
            _ => {} // scan_area, query tools have all optional params
        }
    }

    fn validate_move_to(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        let has_position = params.contains_key("position");
        let has_xy = params.contains_key("x") && params.contains_key("y");

        if !has_position && !has_xy {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "move_to: requires 'position' object or top-level 'x'/'y'".to_string(),
                suggestion: Some(
                    "Use {\"position\": {\"x\": 100, \"y\": 50}} format".to_string(),
                ),
            });
            return;
        }

        // Validate position coordinates
        if let Some(pos) = params.get("position") {
            self.validate_position_object(pos, action.sequence, "move_to", result);
        } else {
            // Top-level x/y
            if let Some(x) = params.get("x") {
                self.validate_coordinate(x, "x", action.sequence, "move_to", result);
            }
            if let Some(y) = params.get("y") {
                self.validate_coordinate(y, "y", action.sequence, "move_to", result);
            }
        }
    }

    fn validate_place_entity(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        if !params.contains_key("name") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "place_entity: missing required parameter 'name'".to_string(),
                suggestion: Some("Add 'name' of entity to place (e.g., 'burner-mining-drill')".to_string()),
            });
        } else if let Some(name) = params.get("name") {
            if !name.is_string() {
                result.add_error(ValidationError {
                    action_sequence: Some(action.sequence),
                    error_type: ValidationErrorType::InvalidParameterType,
                    message: "place_entity: 'name' must be a string".to_string(),
                    suggestion: None,
                });
            }
        }

        if !params.contains_key("position") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "place_entity: missing required parameter 'position'".to_string(),
                suggestion: Some("Add 'position' object with x and y".to_string()),
            });
        } else if let Some(pos) = params.get("position") {
            self.validate_position_object(pos, action.sequence, "place_entity", result);
        }

        // Validate direction if present
        if let Some(direction) = params.get("direction") {
            if let Some(dir_str) = direction.as_str() {
                let valid_directions = ["north", "south", "east", "west"];
                if !valid_directions.contains(&dir_str) {
                    result.add_error(ValidationError {
                        action_sequence: Some(action.sequence),
                        error_type: ValidationErrorType::InvalidValue,
                        message: format!("place_entity: invalid direction '{}'", dir_str),
                        suggestion: Some("Valid directions: north, south, east, west".to_string()),
                    });
                }
            }
        }
    }

    fn validate_mine_entity(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        if !params.contains_key("entity_id") && !params.contains_key("position") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "mine_entity: requires 'entity_id' or 'position'".to_string(),
                suggestion: Some("Provide entity_id (from scan results) or position".to_string()),
            });
        }

        if let Some(id) = params.get("entity_id") {
            if !id.is_number() {
                result.add_error(ValidationError {
                    action_sequence: Some(action.sequence),
                    error_type: ValidationErrorType::InvalidParameterType,
                    message: "mine_entity: 'entity_id' must be a number".to_string(),
                    suggestion: None,
                });
            }
        }
    }

    fn validate_craft_item(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        if !params.contains_key("recipe") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "craft_item: missing required parameter 'recipe'".to_string(),
                suggestion: Some("Add 'recipe' name to craft".to_string()),
            });
        }

        if let Some(count) = params.get("count") {
            if let Some(count_val) = count.as_u64() {
                if count_val == 0 {
                    result.add_error(ValidationError {
                        action_sequence: Some(action.sequence),
                        error_type: ValidationErrorType::InvalidValue,
                        message: "craft_item: count must be greater than 0".to_string(),
                        suggestion: Some("Use count >= 1".to_string()),
                    });
                }
            } else if let Some(count_val) = count.as_i64() {
                if count_val <= 0 {
                    result.add_error(ValidationError {
                        action_sequence: Some(action.sequence),
                        error_type: ValidationErrorType::InvalidValue,
                        message: "craft_item: count must be a positive integer".to_string(),
                        suggestion: Some("Use count >= 1".to_string()),
                    });
                }
            }
        }
    }

    fn validate_insert_item(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        if !params.contains_key("entity_id") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: format!("{}: missing required parameter 'entity_id'", action.action),
                suggestion: Some("Add 'entity_id' of target entity".to_string()),
            });
        }

        if !params.contains_key("items") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: format!("{}: missing required parameter 'items'", action.action),
                suggestion: Some(
                    "Add 'items' array with [{\"name\": \"item-name\", \"count\": N}]".to_string(),
                ),
            });
        } else if let Some(items) = params.get("items") {
            if !items.is_array() {
                result.add_error(ValidationError {
                    action_sequence: Some(action.sequence),
                    error_type: ValidationErrorType::InvalidParameterType,
                    message: format!("{}: 'items' must be an array", action.action),
                    suggestion: None,
                });
            }
        }
    }

    fn validate_take_item(&self, action: &PlannedAction, result: &mut ValidationResult) {
        // Same validation as insert_item
        self.validate_insert_item(action, result);
    }

    fn validate_set_recipe(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        if !params.contains_key("entity_id") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "set_recipe: missing required parameter 'entity_id'".to_string(),
                suggestion: Some("Add 'entity_id' of assembler/furnace".to_string()),
            });
        }

        if !params.contains_key("recipe") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "set_recipe: missing required parameter 'recipe'".to_string(),
                suggestion: Some("Add 'recipe' name to set".to_string()),
            });
        }
    }

    fn validate_rotate_entity(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        if !params.contains_key("entity_id") {
            result.add_error(ValidationError {
                action_sequence: Some(action.sequence),
                error_type: ValidationErrorType::MissingParameter,
                message: "rotate_entity: missing required parameter 'entity_id'".to_string(),
                suggestion: Some("Add 'entity_id' of entity to rotate".to_string()),
            });
        }
    }

    fn validate_obstacle_params(&self, action: &PlannedAction, result: &mut ValidationResult) {
        let params = action.params.as_object().unwrap();

        // center is optional; if present, validate it's a position object
        if let Some(center) = params.get("center") {
            self.validate_position_object(center, action.sequence, &action.action, result);
        }

        // radius is optional; if present, validate it's a positive number
        if let Some(radius) = params.get("radius") {
            if let Some(r) = radius.as_f64() {
                if r <= 0.0 {
                    result.add_error(ValidationError {
                        action_sequence: Some(action.sequence),
                        error_type: ValidationErrorType::InvalidValue,
                        message: format!("{}: radius must be positive", action.action),
                        suggestion: Some("Use a positive radius value".to_string()),
                    });
                } else if r > 100.0 {
                    result.add_warning(format!(
                        "{}: radius {} is large and will be clamped to 100",
                        action.action, r
                    ));
                }
            } else {
                result.add_error(ValidationError {
                    action_sequence: Some(action.sequence),
                    error_type: ValidationErrorType::InvalidParameterType,
                    message: format!("{}: 'radius' must be a number", action.action),
                    suggestion: None,
                });
            }
        }
    }

    fn validate_position_object(
        &self,
        position: &serde_json::Value,
        seq: usize,
        action_name: &str,
        result: &mut ValidationResult,
    ) {
        if !position.is_object() {
            result.add_error(ValidationError {
                action_sequence: Some(seq),
                error_type: ValidationErrorType::InvalidParameterType,
                message: format!("{}: 'position' must be an object with x and y", action_name),
                suggestion: Some("Use {\"x\": 100, \"y\": 50}".to_string()),
            });
            return;
        }

        let pos_obj = position.as_object().unwrap();

        if !pos_obj.contains_key("x") {
            result.add_error(ValidationError {
                action_sequence: Some(seq),
                error_type: ValidationErrorType::MissingParameter,
                message: format!("{}: position object missing 'x'", action_name),
                suggestion: None,
            });
        } else {
            self.validate_coordinate(
                pos_obj.get("x").unwrap(),
                "position.x",
                seq,
                action_name,
                result,
            );
        }

        if !pos_obj.contains_key("y") {
            result.add_error(ValidationError {
                action_sequence: Some(seq),
                error_type: ValidationErrorType::MissingParameter,
                message: format!("{}: position object missing 'y'", action_name),
                suggestion: None,
            });
        } else {
            self.validate_coordinate(
                pos_obj.get("y").unwrap(),
                "position.y",
                seq,
                action_name,
                result,
            );
        }
    }

    fn validate_coordinate(
        &self,
        value: &serde_json::Value,
        coord_name: &str,
        seq: usize,
        action_name: &str,
        result: &mut ValidationResult,
    ) {
        if !value.is_number() {
            result.add_error(ValidationError {
                action_sequence: Some(seq),
                error_type: ValidationErrorType::InvalidParameterType,
                message: format!("{}: '{}' must be a number", action_name, coord_name),
                suggestion: None,
            });
            return;
        }

        if let Some(val) = value.as_f64() {
            if val.abs() > 1_000_000.0 {
                result.add_error(ValidationError {
                    action_sequence: Some(seq),
                    error_type: ValidationErrorType::InvalidPosition,
                    message: format!(
                        "{}: {} value {} is extremely large",
                        action_name, coord_name, val
                    ),
                    suggestion: Some("Check if this position is correct".to_string()),
                });
            }
        }
    }
}

impl Default for PlanValidator {
    fn default() -> Self {
        Self::new()
    }
}

/// Get a human-readable name for a JSON value type
fn json_type_name(value: &serde_json::Value) -> &'static str {
    match value {
        serde_json::Value::Null => "null",
        serde_json::Value::Bool(_) => "boolean",
        serde_json::Value::Number(_) => "number",
        serde_json::Value::String(_) => "string",
        serde_json::Value::Array(_) => "array",
        serde_json::Value::Object(_) => "object",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::execution::action_queue::PlannedAction;

    #[test]
    fn test_valid_plan_passes() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Valid plan".to_string(),
            vec![PlannedAction::new(
                0,
                "move_to".to_string(),
                serde_json::json!({"position": {"x": 100, "y": 50}}),
                "Move somewhere".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(result.valid, "Expected valid, got errors: {:?}", result.errors);
    }

    #[test]
    fn test_empty_plan_fails() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new("Empty".to_string(), vec![]);
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(!result.errors.is_empty());
    }

    #[test]
    fn test_unknown_action_fails() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Bad action".to_string(),
            vec![PlannedAction::new(
                0,
                "nonexistent_action".to_string(),
                serde_json::json!({}),
                "Do nothing".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors[0].message.contains("Unknown action"));
    }

    #[test]
    fn test_missing_required_param() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Missing param".to_string(),
            vec![PlannedAction::new(
                0,
                "place_entity".to_string(),
                serde_json::json!({"name": "drill"}), // missing position
                "Place".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors.iter().any(|e| e.message.contains("position")));
    }

    #[test]
    fn test_invalid_position_extreme() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Extreme position".to_string(),
            vec![PlannedAction::new(
                0,
                "move_to".to_string(),
                serde_json::json!({"position": {"x": 99999999, "y": 50}}),
                "Move far".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors.iter().any(|e| e.message.contains("extremely large")));
    }

    #[test]
    fn test_sequence_mismatch() {
        let validator = PlanValidator::new();
        let mut action = PlannedAction::new(
            0,
            "move_to".to_string(),
            serde_json::json!({"position": {"x": 100, "y": 50}}),
            "Move".to_string(),
        );
        action.sequence = 5; // Wrong

        let plan = ActionPlan::new("Bad sequence".to_string(), vec![action]);
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors.iter().any(|e| e.message.contains("sequence mismatch")));
    }

    #[test]
    fn test_invalid_direction() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Bad direction".to_string(),
            vec![PlannedAction::new(
                0,
                "place_entity".to_string(),
                serde_json::json!({
                    "name": "transport-belt",
                    "position": {"x": 10, "y": 20},
                    "direction": "northwest"
                }),
                "Place belt".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors.iter().any(|e| e.message.contains("direction")));
    }

    #[test]
    fn test_zero_count_fails() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Zero count".to_string(),
            vec![PlannedAction::new(
                0,
                "craft_item".to_string(),
                serde_json::json!({"recipe": "iron-plate", "count": 0}),
                "Craft nothing".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors.iter().any(|e| e.message.contains("greater than 0")));
    }

    #[test]
    fn test_format_for_llm() {
        let mut result = ValidationResult::success();
        result.add_error(ValidationError {
            action_sequence: Some(0),
            error_type: ValidationErrorType::MissingParameter,
            message: "Missing 'x' parameter".to_string(),
            suggestion: Some("Add x coordinate".to_string()),
        });
        result.add_warning("Plan has many actions".to_string());

        let llm_text = result.format_for_llm();
        assert!(llm_text.contains("Validation Failed"));
        assert!(llm_text.contains("Missing 'x' parameter"));
        assert!(llm_text.contains("Add x coordinate"));
        assert!(llm_text.contains("many actions"));
    }

    #[test]
    fn test_multi_action_plan_validation() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Iron mining setup".to_string(),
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
                    serde_json::json!({
                        "name": "burner-mining-drill",
                        "position": {"x": 100, "y": 50},
                        "direction": "south"
                    }),
                    "Place drill".to_string(),
                ),
                PlannedAction::new(
                    2,
                    "insert_item".to_string(),
                    serde_json::json!({
                        "entity_id": 12345,
                        "items": [{"name": "coal", "count": 10}]
                    }),
                    "Fuel drill".to_string(),
                ),
            ],
        );
        let result = validator.validate(&plan);
        assert!(result.valid, "Expected valid, got errors: {:?}", result.errors);
    }

    #[test]
    fn test_scan_obstacles_valid() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Scan for obstacles".to_string(),
            vec![PlannedAction::new(
                0,
                "scan_obstacles".to_string(),
                serde_json::json!({"center": {"x": 100, "y": 50}, "radius": 25}),
                "Scan area".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(result.valid, "Expected valid, got errors: {:?}", result.errors);
    }

    #[test]
    fn test_clear_obstacles_valid_no_params() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Clear obstacles with defaults".to_string(),
            vec![PlannedAction::new(
                0,
                "clear_obstacles".to_string(),
                serde_json::json!({}),
                "Clear area".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(result.valid, "Expected valid, got errors: {:?}", result.errors);
    }

    #[test]
    fn test_obstacle_negative_radius_fails() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Bad radius".to_string(),
            vec![PlannedAction::new(
                0,
                "scan_obstacles".to_string(),
                serde_json::json!({"radius": -5}),
                "Scan area".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors.iter().any(|e| e.message.contains("radius must be positive")));
    }

    #[test]
    fn test_obstacle_large_radius_warns() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Large radius".to_string(),
            vec![PlannedAction::new(
                0,
                "clear_obstacles".to_string(),
                serde_json::json!({"radius": 200}),
                "Clear large area".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(result.valid); // should still be valid, just warn
        assert!(!result.warnings.is_empty());
        assert!(result.warnings[0].contains("clamped to 100"));
    }

    #[test]
    fn test_obstacle_invalid_center_fails() {
        let validator = PlanValidator::new();
        let plan = ActionPlan::new(
            "Bad center".to_string(),
            vec![PlannedAction::new(
                0,
                "scan_obstacles".to_string(),
                serde_json::json!({"center": "not an object"}),
                "Scan area".to_string(),
            )],
        );
        let result = validator.validate(&plan);
        assert!(!result.valid);
        assert!(result.errors.iter().any(|e| e.message.contains("position")));
    }
}
