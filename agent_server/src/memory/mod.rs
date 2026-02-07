// Memory systems - Working memory and multi-step action sequences
// Phase 3: Multi-step action sequences (Story 3-5)
// The ActionSequence API and builder functions are used by tests and will be
// called from the agent's sequence executor once full sequence execution is wired up.

use serde::{Deserialize, Serialize};

/// Represents a multi-step action sequence that can be executed atomically.
/// These compound operations break down complex tasks into ordered steps.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActionSequence {
    pub name: String,
    pub description: String,
    pub steps: Vec<ActionStep>,
    pub current_step: usize,
    pub status: SequenceStatus,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub enum SequenceStatus {
    Pending,
    InProgress,
    Completed,
    Failed(String),
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActionStep {
    pub tool: String,
    pub params: serde_json::Value,
    pub description: String,
    pub status: StepStatus,
    pub result: Option<serde_json::Value>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub enum StepStatus {
    Pending,
    InProgress,
    Completed,
    Skipped,
    Failed(String),
}

#[allow(dead_code)]
impl ActionSequence {
    pub fn new(name: &str, description: &str) -> Self {
        Self {
            name: name.to_string(),
            description: description.to_string(),
            steps: Vec::new(),
            current_step: 0,
            status: SequenceStatus::Pending,
        }
    }

    pub fn add_step(&mut self, tool: &str, params: serde_json::Value, description: &str) {
        self.steps.push(ActionStep {
            tool: tool.to_string(),
            params,
            description: description.to_string(),
            status: StepStatus::Pending,
            result: None,
        });
    }

    pub fn next_step(&self) -> Option<&ActionStep> {
        self.steps.get(self.current_step)
    }

    pub fn advance(&mut self, result: serde_json::Value) {
        if let Some(step) = self.steps.get_mut(self.current_step) {
            step.status = StepStatus::Completed;
            step.result = Some(result);
        }
        self.current_step += 1;
        if self.current_step >= self.steps.len() {
            self.status = SequenceStatus::Completed;
        }
    }

    pub fn fail(&mut self, error: String) {
        if let Some(step) = self.steps.get_mut(self.current_step) {
            step.status = StepStatus::Failed(error.clone());
        }
        self.status = SequenceStatus::Failed(error);
    }

    pub fn is_complete(&self) -> bool {
        self.status == SequenceStatus::Completed
    }

    pub fn is_failed(&self) -> bool {
        matches!(self.status, SequenceStatus::Failed(_))
    }

    pub fn progress_summary(&self) -> String {
        let completed = self.steps.iter().filter(|s| s.status == StepStatus::Completed).count();
        format!("{}/{} steps complete", completed, self.steps.len())
    }
}

/// Create a sequence for building a mining setup at a resource patch.
/// Steps: move_to -> place_miner -> insert_fuel (for burner) -> place_chest
#[allow(dead_code)]
pub fn build_mining_setup_sequence(
    resource_pos_x: f64,
    resource_pos_y: f64,
    miner_type: &str,
) -> ActionSequence {
    let mut seq = ActionSequence::new(
        "build_mining_setup",
        &format!("Set up {} mining at ({:.0}, {:.0})", miner_type, resource_pos_x, resource_pos_y),
    );

    // Step 1: Move to the resource
    seq.add_step("move_to", serde_json::json!({
        "position": {"x": resource_pos_x, "y": resource_pos_y},
        "radius": 5.0
    }), "Move to resource patch");

    // Step 2: Place the miner on the resource
    seq.add_step("place_entity", serde_json::json!({
        "name": miner_type,
        "position": {"x": resource_pos_x, "y": resource_pos_y},
        "direction": "south"
    }), "Place mining drill");

    // Step 3: If burner miner, insert fuel
    if miner_type == "burner-mining-drill" {
        seq.add_step("insert_item", serde_json::json!({
            "entity_id": 0,  // Will be updated from step 2 result
            "items": [{"name": "coal", "count": 5}],
            "inventory_type": "fuel"
        }), "Insert fuel into burner miner");
    }

    // Step 4: Place a chest next to the miner output
    seq.add_step("place_entity", serde_json::json!({
        "name": "wooden-chest",
        "position": {"x": resource_pos_x, "y": resource_pos_y + 2.0},
        "direction": "north"
    }), "Place output chest near miner");

    seq
}

/// Create a sequence for building an iron smelting setup.
/// Steps: place_furnace -> insert_fuel -> place_input_chest -> place_output_chest
#[allow(dead_code)]
pub fn build_smelting_setup_sequence(
    pos_x: f64,
    pos_y: f64,
    recipe: &str,
) -> ActionSequence {
    let mut seq = ActionSequence::new(
        "build_smelting_setup",
        &format!("Set up {} smelting at ({:.0}, {:.0})", recipe, pos_x, pos_y),
    );

    // Step 1: Move to position
    seq.add_step("move_to", serde_json::json!({
        "position": {"x": pos_x, "y": pos_y},
        "radius": 5.0
    }), "Move to smelting position");

    // Step 2: Place furnace
    seq.add_step("place_entity", serde_json::json!({
        "name": "stone-furnace",
        "position": {"x": pos_x, "y": pos_y}
    }), "Place stone furnace");

    // Step 3: Insert fuel
    seq.add_step("insert_item", serde_json::json!({
        "entity_id": 0,
        "items": [{"name": "coal", "count": 10}],
        "inventory_type": "fuel"
    }), "Insert fuel into furnace");

    seq
}

/// Working memory for the agent
#[derive(Debug, Default)]
pub struct WorkingMemory {
    pub active_sequences: Vec<ActionSequence>,
    #[allow(dead_code)]
    pub completed_sequences: Vec<ActionSequence>,
    pub recent_actions: Vec<(String, serde_json::Value)>,
}

impl WorkingMemory {
    pub fn new() -> Self {
        Self::default()
    }

    #[allow(dead_code)]
    pub fn start_sequence(&mut self, sequence: ActionSequence) {
        self.active_sequences.push(sequence);
    }

    pub fn get_active_sequence(&self) -> Option<&ActionSequence> {
        self.active_sequences.last()
    }

    #[allow(dead_code)]
    pub fn get_active_sequence_mut(&mut self) -> Option<&mut ActionSequence> {
        self.active_sequences.last_mut()
    }

    #[allow(dead_code)]
    pub fn complete_current_sequence(&mut self) {
        if let Some(seq) = self.active_sequences.pop() {
            self.completed_sequences.push(seq);
        }
    }

    pub fn record_action(&mut self, tool: String, result: serde_json::Value) {
        self.recent_actions.push((tool, result));
        // Keep last 50 actions
        if self.recent_actions.len() > 50 {
            self.recent_actions.remove(0);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_action_sequence_lifecycle() {
        let mut seq = ActionSequence::new("test", "Test sequence");
        seq.add_step("move_to", serde_json::json!({"position": {"x": 0, "y": 0}}), "Move");
        seq.add_step("mine_entity", serde_json::json!({"entity_id": 1}), "Mine");

        assert_eq!(seq.current_step, 0);
        assert!(!seq.is_complete());
        assert_eq!(seq.progress_summary(), "0/2 steps complete");

        // Advance first step
        seq.status = SequenceStatus::InProgress;
        seq.advance(serde_json::json!({"success": true}));
        assert_eq!(seq.current_step, 1);
        assert_eq!(seq.progress_summary(), "1/2 steps complete");

        // Advance second step
        seq.advance(serde_json::json!({"success": true}));
        assert!(seq.is_complete());
        assert_eq!(seq.progress_summary(), "2/2 steps complete");
    }

    #[test]
    fn test_action_sequence_failure() {
        let mut seq = ActionSequence::new("test", "Test sequence");
        seq.add_step("move_to", serde_json::json!({}), "Move");

        seq.fail("Path blocked".to_string());
        assert!(seq.is_failed());
    }

    #[test]
    fn test_mining_setup_sequence() {
        let seq = build_mining_setup_sequence(100.0, 50.0, "burner-mining-drill");
        assert_eq!(seq.name, "build_mining_setup");
        assert!(seq.steps.len() >= 3); // move + place miner + fuel + chest
    }

    #[test]
    fn test_smelting_setup_sequence() {
        let seq = build_smelting_setup_sequence(100.0, 50.0, "iron-plate");
        assert_eq!(seq.name, "build_smelting_setup");
        assert_eq!(seq.steps.len(), 3); // move + place furnace + fuel
    }

    #[test]
    fn test_working_memory() {
        let mut memory = WorkingMemory::new();
        let seq = ActionSequence::new("test", "Test");
        memory.start_sequence(seq);
        assert!(memory.get_active_sequence().is_some());

        memory.record_action("move_to".to_string(), serde_json::json!({}));
        assert_eq!(memory.recent_actions.len(), 1);
    }
}
