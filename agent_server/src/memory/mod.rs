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
    /// Tool names per LLM response batch, for loop detection at the response level.
    /// Each entry is the sorted list of tool names from one LLM response.
    pub recent_batches: Vec<Vec<String>>,
}

impl WorkingMemory {
    pub fn new() -> Self {
        Self::default()
    }

    #[allow(dead_code)]
    pub fn start_sequence(&mut self, sequence: ActionSequence) {
        self.active_sequences.push(sequence);
    }

    #[allow(dead_code)]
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

    /// Record a single tool action (kept for backward compat / unit tests).
    #[allow(dead_code)]
    pub fn record_action(&mut self, tool: String, result: serde_json::Value) {
        self.recent_actions.push((tool, result));
        // Keep last 50 actions
        if self.recent_actions.len() > 50 {
            self.recent_actions.remove(0);
        }
    }

    /// Record a batch of tool calls from a single LLM response.
    /// Stores individual actions for history, and one batch entry for loop detection.
    pub fn record_action_batch(&mut self, tools: Vec<(String, serde_json::Value)>) {
        // Record individual actions for history
        for (tool, result) in &tools {
            self.recent_actions.push((tool.clone(), result.clone()));
        }

        // Record one batch entry for loop detection (sorted for stable comparison)
        let mut batch_names: Vec<String> = tools.iter().map(|(t, _)| t.clone()).collect();
        batch_names.sort();
        self.recent_batches.push(batch_names);

        // Keep bounded
        while self.recent_actions.len() > 50 {
            self.recent_actions.remove(0);
        }
        while self.recent_batches.len() > 20 {
            self.recent_batches.remove(0);
        }
    }

    /// Detect if the agent is stuck in a loop at the LLM response level.
    /// Returns the tool name if the last `window` **batches** have identical tool sets.
    /// This prevents false positives from parallel calls in a single response
    /// (e.g., 3 find_nearest_resource calls for different resources in one response).
    pub fn detect_loop(&self, window: usize) -> Option<String> {
        if self.recent_batches.len() < window {
            return None;
        }
        let last_n: Vec<&Vec<String>> = self.recent_batches
            .iter()
            .rev()
            .take(window)
            .collect();
        // Check if all batches are identical
        if last_n.iter().all(|batch| *batch == last_n[0]) {
            // Return a representative tool name for the warning message
            Some(last_n[0].join(", "))
        } else {
            None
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

        memory.record_action_batch(vec![
            ("move_to".to_string(), serde_json::json!({})),
        ]);
        assert_eq!(memory.recent_actions.len(), 1);
        assert_eq!(memory.recent_batches.len(), 1);
    }

    #[test]
    fn test_detect_loop_parallel_calls_no_false_positive() {
        // 3 parallel find_nearest_resource calls in ONE response should NOT trigger
        let mut memory = WorkingMemory::new();
        memory.record_action_batch(vec![
            ("find_nearest_resource".to_string(), serde_json::json!({"resource_type": "iron-ore"})),
            ("find_nearest_resource".to_string(), serde_json::json!({"resource_type": "coal"})),
            ("find_nearest_resource".to_string(), serde_json::json!({"resource_type": "stone"})),
        ]);
        // Only 1 batch, so detect_loop(3) should NOT fire
        assert!(memory.detect_loop(3).is_none());
    }

    #[test]
    fn test_detect_loop_repeated_batches_triggers() {
        // 3 separate responses each calling find_nearest_resource once SHOULD trigger
        let mut memory = WorkingMemory::new();
        memory.record_action_batch(vec![
            ("find_nearest_resource".to_string(), serde_json::json!({})),
        ]);
        memory.record_action_batch(vec![
            ("find_nearest_resource".to_string(), serde_json::json!({})),
        ]);
        memory.record_action_batch(vec![
            ("find_nearest_resource".to_string(), serde_json::json!({})),
        ]);
        assert!(memory.detect_loop(3).is_some());
        let stuck = memory.detect_loop(3).unwrap();
        assert!(stuck.contains("find_nearest_resource"));
    }

    #[test]
    fn test_detect_loop_mixed_batches_no_trigger() {
        // Different tools across responses should NOT trigger
        let mut memory = WorkingMemory::new();
        memory.record_action_batch(vec![
            ("find_nearest_resource".to_string(), serde_json::json!({})),
        ]);
        memory.record_action_batch(vec![
            ("place_entity".to_string(), serde_json::json!({})),
        ]);
        memory.record_action_batch(vec![
            ("insert_item".to_string(), serde_json::json!({})),
        ]);
        assert!(memory.detect_loop(3).is_none());
    }

    #[test]
    fn test_detect_loop_identical_multi_tool_batches() {
        // Same multi-tool batch repeated 3 times SHOULD trigger
        let mut memory = WorkingMemory::new();
        for _ in 0..3 {
            memory.record_action_batch(vec![
                ("check_can_place".to_string(), serde_json::json!({})),
                ("scan_area".to_string(), serde_json::json!({})),
            ]);
        }
        assert!(memory.detect_loop(3).is_some());
    }
}
