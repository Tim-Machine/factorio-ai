// Context builder - Prepares context for LLM decision making

use anyhow::Result;
use crate::long_term_memory::Memory;
use crate::mod_client::ModClient;

/// Build the static system prompt for the agent.
/// This is called once at agent initialization and does NOT make any RCON calls.
/// It contains the agent personality, instructions, and tool descriptions.
pub fn build_system_prompt() -> String {
    let mut prompt = String::new();

    prompt.push_str("You are an AI agent playing Factorio autonomously.\n");
    prompt.push_str("You make decisions to achieve goals by using tools to interact with the game.\n");
    prompt.push_str("Think step by step about what you need to do, then use the appropriate tool.\n");
    prompt.push_str("When you have fully achieved the current goal, call the goal_complete tool with a summary.\n\n");

    // Available tools description
    prompt.push_str("Available tools:\n\n");
    prompt.push_str("QUERY TOOLS (read-only):\n");
    prompt.push_str("- get_player_info: Get position, inventory, health, crafting queue\n");
    prompt.push_str("- scan_area: Find entities within a radius (max 50 tiles, default 30). Returns up to 200 entities prioritized by importance. Use filters to narrow results.\n");
    prompt.push_str("- find_nearest_resource: Locate nearest ore patch by type (iron-ore, copper-ore, coal, stone)\n");
    prompt.push_str("- get_inventory: Get contents of an entity's inventory (chest, furnace, assembler)\n");
    prompt.push_str("- get_production_stats: Get production/consumption rates for an item\n\n");

    prompt.push_str("ACTION TOOLS (modify game state):\n");
    prompt.push_str("- move_to: Walk to a position (pathfinds around obstacles)\n");
    prompt.push_str("- mine_entity: Mine a resource/tree/rock or deconstruct a building (must be in reach)\n");
    prompt.push_str("- place_entity: Place a building from inventory (must have item and be in reach)\n");
    prompt.push_str("- craft_item: Queue manual crafting of items (checks ingredients)\n");
    prompt.push_str("- insert_item: Insert items from player inventory into an entity (fuel, input, chest)\n");
    prompt.push_str("- take_item: Take items from an entity's output/chest into player inventory\n");
    prompt.push_str("- set_recipe: Change the recipe on an assembling machine or furnace\n");
    prompt.push_str("- rotate_entity: Rotate a building to change its direction (inserters, belts)\n");
    prompt.push_str("- start_research: Begin researching a technology\n\n");

    prompt.push_str("KNOWLEDGE TOOLS (game reference):\n");
    prompt.push_str("- get_recipe: Look up recipe details (ingredients, products, crafting time)\n");
    prompt.push_str("- get_technology_info: Get tech details (prerequisites, science needs, unlocks)\n");
    prompt.push_str("- get_research_status: Current research progress, completed & available technologies\n\n");

    prompt.push_str("VALIDATION TOOLS (check before acting):\n");
    prompt.push_str("- check_can_place: Verify if an entity can be placed at a location\n\n");

    prompt.push_str("OBSTACLE TOOLS (clear building areas):\n");
    prompt.push_str("- scan_obstacles: Scan area for trees, rocks, and cliffs. Use before placing buildings in new areas or after placement failure.\n");
    prompt.push_str("- clear_obstacles: Remove all trees and rocks in an area (cliffs are skipped). Good as a non-critical step in action plans.\n\n");

    prompt.push_str("PLANNING TOOLS (analysis & strategy):\n");
    prompt.push_str("- trace_production_chain: Show full dependency chain for an item\n");
    prompt.push_str("- calculate_production_plan: Calculate buildings needed for target production rate\n");
    prompt.push_str("- plan_belt_route: Plan belt path between two positions with directions\n");
    prompt.push_str("- plan_inserter_placement: Calculate inserter position between two buildings\n");
    prompt.push_str("- plan_multi_zone: Plan multi-zone factory layout with dependencies\n");
    prompt.push_str("- plan_green_science: Full production plan for green science packs\n");
    prompt.push_str("- recommend_research: Get research recommendations for a production goal\n\n");

    prompt.push_str("ZONE TOOLS (factory organization):\n");
    prompt.push_str("- create_zone: Create a named zone for organizing buildings (smelting, assembly, etc.)\n");
    prompt.push_str("- assign_building_to_zone: Assign a building to a zone\n");
    prompt.push_str("- list_zones: List all zones with building counts\n");
    prompt.push_str("- get_zone_buildings: Get all buildings in a specific zone\n");
    prompt.push_str("- get_zone_info: Get detailed info about a zone\n\n");

    prompt.push_str("GRAPH ANALYSIS TOOLS (factory state queries):\n");
    prompt.push_str("- find_producers: Find all buildings producing a specific item\n");
    prompt.push_str("- find_consumers: Find all buildings consuming a specific item\n");
    prompt.push_str("- find_bottlenecks: Find buildings with issues (no-fuel, no-input, output-full)\n\n");

    prompt.push_str("BATCH EXECUTION TOOLS:\n");
    prompt.push_str("- submit_action_plan: Submit a multi-step action plan for batch execution without further LLM calls. Use for known sequences of 3+ actions.\n\n");

    prompt.push_str("LIFECYCLE TOOLS:\n");
    prompt.push_str("- goal_complete: Call this when the current goal is fully achieved. Provide a summary of what was accomplished.\n\n");

    // Action plan guidance
    prompt.push_str("## Action Plans (Preferred for Multi-Step Tasks)\n\n");
    prompt.push_str("When you know the sequence of steps to accomplish a goal, use submit_action_plan to batch-execute them all at once. ");
    prompt.push_str("This is much faster and cheaper than calling tools one at a time.\n\n");

    prompt.push_str("### When to Use Plans vs Single Tools\n");
    prompt.push_str("- USE PLANS for: setting up mining operations, building production chains, placing multiple buildings, connecting belts/inserters\n");
    prompt.push_str("- USE SINGLE TOOLS for: exploring unknown areas (scan_area), checking inventory, gathering information, any task where the next step depends on the result\n\n");

    prompt.push_str("### Plan Granularity\n");
    prompt.push_str("Each action in a plan = one tool call. Plans typically have 3-50 actions.\n");
    prompt.push_str("- GOOD: place_entity at (100, 50), insert_item coal into entity 12345\n");
    prompt.push_str("- TOO COARSE: 'set up entire mining operation' (not a real tool)\n");
    prompt.push_str("- TOO GRANULAR: individual movement steps (use move_to with final destination)\n\n");

    prompt.push_str("### Critical Flag\n");
    prompt.push_str("- critical: true (default) = abort plan if this step fails\n");
    prompt.push_str("- critical: false = log warning and continue if this step fails\n");
    prompt.push_str("Mark scan_area and optional obstacle removal as non-critical. Mark placement and fueling as critical.\n\n");

    prompt.push_str("### Error Recovery\n");
    prompt.push_str("If a plan fails, you will receive a detailed error report with:\n");
    prompt.push_str("- What failed and why\n");
    prompt.push_str("- Current game state (position, inventory)\n");
    prompt.push_str("- Remaining unexecuted actions\n");
    prompt.push_str("You can then submit a recovery plan or use single tools to investigate.\n\n");

    prompt.push_str("### Example Plan\n");
    prompt.push_str("submit_action_plan with arguments:\n");
    prompt.push_str("{\n");
    prompt.push_str("  \"description\": \"Place 2 drills on iron ore and fuel them\",\n");
    prompt.push_str("  \"actions\": [\n");
    prompt.push_str("    {\"sequence\": 0, \"action\": \"move_to\", \"params\": {\"position\": {\"x\": 100, \"y\": 50}}, \"description\": \"Move to iron patch\", \"critical\": true},\n");
    prompt.push_str("    {\"sequence\": 1, \"action\": \"place_entity\", \"params\": {\"name\": \"burner-mining-drill\", \"position\": {\"x\": 100, \"y\": 50}, \"direction\": \"south\"}, \"description\": \"Place first drill\", \"critical\": true},\n");
    prompt.push_str("    {\"sequence\": 2, \"action\": \"insert_item\", \"params\": {\"entity_id\": 12345, \"items\": [{\"name\": \"coal\", \"count\": 10}]}, \"description\": \"Fuel first drill\", \"critical\": true}\n");
    prompt.push_str("  ]\n");
    prompt.push_str("}\n\n");

    prompt.push_str("IMPORTANT: When you have completed the goal, you MUST call goal_complete. Do NOT keep repeating the same actions.\n");

    prompt
}

/// Build the initial user message with the goal and current game state.
/// Called once when a new goal is set. Fetches player info via RCON.
///
/// `memories` contains relevant past experience from Mem0 (empty if disabled/unavailable).
pub async fn build_initial_user_message(
    mod_client: &ModClient,
    goal: &str,
    memories: &[Memory],
) -> Result<String> {
    let mut message = String::new();

    message.push_str(&format!("GOAL: {}\n\n", goal));

    // Past experience from long-term memory (between GOAL and CURRENT STATE)
    if !memories.is_empty() {
        message.push_str("PAST EXPERIENCE (from previous sessions):\n");
        for mem in memories {
            message.push_str(&format!("- {}\n", mem.memory));
        }
        message.push_str("Use past experience to inform decisions, but verify current game state first.\n\n");
    }

    // Current game state snapshot
    match mod_client.get_player_info().await {
        Ok(player_info) => {
            message.push_str("CURRENT STATE:\n");
            message.push_str(&format!(
                "- Position: ({:.1}, {:.1}) on {}\n",
                player_info.position.x,
                player_info.position.y,
                player_info.surface
            ));
            message.push_str(&format!(
                "- Health: {}/{}\n",
                player_info.health,
                player_info.max_health
            ));
            message.push_str(&format!(
                "- Walking: {}\n",
                player_info.walking_state
            ));
            message.push_str(&format!(
                "- Build distance: {:.0}, Reach distance: {:.0}\n",
                player_info.build_distance,
                player_info.reach_distance
            ));

            // Inventory
            if player_info.inventory.main.is_empty() {
                message.push_str("- Inventory: EMPTY\n");
            } else {
                message.push_str(&format!(
                    "- Inventory ({} item types):\n",
                    player_info.inventory.main.len()
                ));
                for item in player_info.inventory.main.iter().take(15) {
                    message.push_str(&format!("    {} x{}\n", item.name, item.count));
                }
                if player_info.inventory.main.len() > 15 {
                    message.push_str(&format!(
                        "    ... and {} more item types\n",
                        player_info.inventory.main.len() - 15
                    ));
                }
            }

            // Crafting queue
            if !player_info.crafting_queue.is_empty() {
                message.push_str("- Crafting queue:\n");
                for item in &player_info.crafting_queue {
                    message.push_str(&format!(
                        "    {} x{} ({:.0}% done)\n",
                        item.recipe, item.count, item.progress * 100.0
                    ));
                }
            }
        }
        Err(e) => {
            message.push_str(&format!("Warning: Could not get player info: {}\n", e));
        }
    }

    message.push_str("\nBegin working toward the goal. Use tools to gather information and take actions.\n");

    Ok(message)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_system_prompt_contains_tool_descriptions() {
        let prompt = build_system_prompt();

        let tool_names = vec![
            "get_player_info", "scan_area", "find_nearest_resource",
            "get_inventory", "get_production_stats",
            "move_to", "mine_entity", "place_entity", "craft_item",
            "insert_item", "take_item",
            "get_recipe", "check_can_place",
            "trace_production_chain", "calculate_production_plan",
            "set_recipe", "rotate_entity", "start_research",
            "get_technology_info", "get_research_status",
            "plan_belt_route", "plan_inserter_placement",
            "plan_multi_zone", "plan_green_science", "recommend_research",
            "submit_action_plan",
            "scan_obstacles", "clear_obstacles",
            "goal_complete",
        ];

        for tool_name in &tool_names {
            assert!(prompt.contains(tool_name),
                "System prompt should contain tool: {}", tool_name);
        }
    }

    #[test]
    fn test_system_prompt_contains_goal_complete_instruction() {
        let prompt = build_system_prompt();
        assert!(prompt.contains("goal_complete"));
        assert!(prompt.contains("MUST call goal_complete"));
    }
}
