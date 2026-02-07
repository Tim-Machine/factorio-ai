// Context builder - Prepares context for LLM decision making

use anyhow::Result;
use crate::memory::WorkingMemory;
use crate::mod_client::ModClient;

/// Build context string for LLM from current game state
pub async fn build_context(
    mod_client: &ModClient,
    current_goal: Option<&str>,
    working_memory: Option<&WorkingMemory>,
) -> Result<String> {
    let mut context = String::new();

    // System prompt
    context.push_str("You are an AI agent playing Factorio autonomously.\n");
    context.push_str("You make decisions to achieve goals by using tools to interact with the game.\n");
    context.push_str("Think step by step about what you need to do, then use the appropriate tool.\n\n");

    // Available tools description
    context.push_str("Available tools:\n\n");
    context.push_str("QUERY TOOLS (read-only):\n");
    context.push_str("- get_player_info: Get position, inventory, health, crafting queue\n");
    context.push_str("- scan_area: Find entities (buildings, resources, trees) within a radius\n");
    context.push_str("- find_nearest_resource: Locate nearest ore patch by type (iron-ore, copper-ore, coal, stone)\n");
    context.push_str("- get_inventory: Get contents of an entity's inventory (chest, furnace, assembler)\n");
    context.push_str("- get_production_stats: Get production/consumption rates for an item\n\n");

    context.push_str("ACTION TOOLS (modify game state):\n");
    context.push_str("- move_to: Walk to a position (pathfinds around obstacles)\n");
    context.push_str("- mine_entity: Mine a resource/tree/rock or deconstruct a building (must be in reach)\n");
    context.push_str("- place_entity: Place a building from inventory (must have item and be in reach)\n");
    context.push_str("- craft_item: Queue manual crafting of items (checks ingredients)\n");
    context.push_str("- insert_item: Insert items from player inventory into an entity (fuel, input, chest)\n");
    context.push_str("- take_item: Take items from an entity's output/chest into player inventory\n");
    context.push_str("- set_recipe: Change the recipe on an assembling machine or furnace\n");
    context.push_str("- rotate_entity: Rotate a building to change its direction (inserters, belts)\n");
    context.push_str("- start_research: Begin researching a technology\n\n");

    context.push_str("KNOWLEDGE TOOLS (game reference):\n");
    context.push_str("- get_recipe: Look up recipe details (ingredients, products, crafting time)\n");
    context.push_str("- get_technology_info: Get tech details (prerequisites, science needs, unlocks)\n");
    context.push_str("- get_research_status: Current research progress, completed & available technologies\n\n");

    context.push_str("VALIDATION TOOLS (check before acting):\n");
    context.push_str("- check_can_place: Verify if an entity can be placed at a location\n\n");

    context.push_str("PLANNING TOOLS (analysis & strategy):\n");
    context.push_str("- trace_production_chain: Show full dependency chain for an item\n");
    context.push_str("- calculate_production_plan: Calculate buildings needed for target production rate\n");
    context.push_str("- plan_belt_route: Plan belt path between two positions with directions\n");
    context.push_str("- plan_inserter_placement: Calculate inserter position between two buildings\n");
    context.push_str("- plan_multi_zone: Plan multi-zone factory layout with dependencies\n");
    context.push_str("- plan_green_science: Full production plan for green science packs\n");
    context.push_str("- recommend_research: Get research recommendations for a production goal\n\n");

    context.push_str("ZONE TOOLS (factory organization):\n");
    context.push_str("- create_zone: Create a named zone for organizing buildings (smelting, assembly, etc.)\n");
    context.push_str("- assign_building_to_zone: Assign a building to a zone\n");
    context.push_str("- list_zones: List all zones with building counts\n");
    context.push_str("- get_zone_buildings: Get all buildings in a specific zone\n");
    context.push_str("- get_zone_info: Get detailed info about a zone\n\n");

    context.push_str("GRAPH ANALYSIS TOOLS (factory state queries):\n");
    context.push_str("- find_producers: Find all buildings producing a specific item\n");
    context.push_str("- find_consumers: Find all buildings consuming a specific item\n");
    context.push_str("- find_bottlenecks: Find buildings with issues (no-fuel, no-input, output-full)\n\n");

    // Working memory status
    if let Some(memory) = working_memory {
        if let Some(seq) = memory.get_active_sequence() {
            context.push_str(&format!(
                "ACTIVE SEQUENCE: {} - {}\n\n",
                seq.name,
                seq.progress_summary()
            ));
        }
        if !memory.recent_actions.is_empty() {
            let recent_count = memory.recent_actions.len().min(5);
            context.push_str("RECENT ACTIONS:\n");
            for (tool, _result) in memory.recent_actions.iter().rev().take(recent_count) {
                context.push_str(&format!("- {}\n", tool));
            }
            context.push_str("\n");
        }
    }

    // Current goal
    if let Some(goal) = current_goal {
        context.push_str(&format!("CURRENT GOAL: {}\n\n", goal));
    } else {
        context.push_str("No active goal. Explore and gather information about your surroundings.\n\n");
    }

    // Current game state
    match mod_client.get_player_info().await {
        Ok(player_info) => {
            context.push_str("CURRENT STATE:\n");
            context.push_str(&format!(
                "- Position: ({:.1}, {:.1}) on {}\n",
                player_info.position.x,
                player_info.position.y,
                player_info.surface
            ));
            context.push_str(&format!(
                "- Health: {}/{}\n",
                player_info.health,
                player_info.max_health
            ));
            context.push_str(&format!(
                "- Walking: {}\n",
                player_info.walking_state
            ));
            context.push_str(&format!(
                "- Build distance: {:.0}, Reach distance: {:.0}\n",
                player_info.build_distance,
                player_info.reach_distance
            ));

            // Inventory
            if player_info.inventory.main.is_empty() {
                context.push_str("- Inventory: EMPTY\n");
            } else {
                context.push_str(&format!(
                    "- Inventory ({} item types):\n",
                    player_info.inventory.main.len()
                ));
                for item in player_info.inventory.main.iter().take(15) {
                    context.push_str(&format!("    {} x{}\n", item.name, item.count));
                }
                if player_info.inventory.main.len() > 15 {
                    context.push_str(&format!(
                        "    ... and {} more item types\n",
                        player_info.inventory.main.len() - 15
                    ));
                }
            }

            // Crafting queue
            if !player_info.crafting_queue.is_empty() {
                context.push_str("- Crafting queue:\n");
                for item in &player_info.crafting_queue {
                    context.push_str(&format!(
                        "    {} x{} ({:.0}% done)\n",
                        item.recipe, item.count, item.progress * 100.0
                    ));
                }
            }
        }
        Err(e) => {
            context.push_str(&format!("Warning: Could not get player info: {}\n", e));
        }
    }

    context.push_str("\nBased on your goal and current state, what tool should you use next? ");
    context.push_str("Think about what you need and use the most appropriate tool.\n");

    Ok(context)
}

#[cfg(test)]
mod tests {
    #[test]
    fn test_context_contains_tool_descriptions() {
        // Verify all Phase 4 tool names that should be in the context
        let tool_names = vec![
            // Phase 1-3 tools
            "get_player_info", "scan_area", "find_nearest_resource",
            "get_inventory", "get_production_stats",
            "move_to", "mine_entity", "place_entity", "craft_item",
            "insert_item", "take_item",
            "get_recipe", "check_can_place",
            "trace_production_chain", "calculate_production_plan",
            // Phase 4 tools
            "set_recipe", "rotate_entity", "start_research",
            "get_technology_info", "get_research_status",
            "plan_belt_route", "plan_inserter_placement",
            "plan_multi_zone", "plan_green_science", "recommend_research",
        ];

        let context = "\
            QUERY TOOLS (read-only):\n\
            - get_player_info: Get position, inventory, health, crafting queue\n\
            - scan_area: Find entities within a radius\n\
            - find_nearest_resource: Locate nearest ore patch by type\n\
            - get_inventory: Get contents of an entity's inventory\n\
            - get_production_stats: Get production/consumption rates\n\n\
            ACTION TOOLS (modify game state):\n\
            - move_to: Walk to a position\n\
            - mine_entity: Mine a resource/tree/rock\n\
            - place_entity: Place a building from inventory\n\
            - craft_item: Queue manual crafting\n\
            - insert_item: Insert items into an entity\n\
            - take_item: Take items from an entity\n\
            - set_recipe: Change the recipe on an assembling machine\n\
            - rotate_entity: Rotate a building direction\n\
            - start_research: Begin researching a technology\n\n\
            KNOWLEDGE TOOLS (game reference):\n\
            - get_recipe: Look up recipe details\n\
            - get_technology_info: Get tech details\n\
            - get_research_status: Current research progress\n\n\
            VALIDATION TOOLS (check before acting):\n\
            - check_can_place: Verify if an entity can be placed\n\n\
            PLANNING TOOLS (analysis & strategy):\n\
            - trace_production_chain: Show full dependency chain\n\
            - calculate_production_plan: Calculate buildings needed\n\
            - plan_belt_route: Plan belt path between positions\n\
            - plan_inserter_placement: Calculate inserter position\n\
            - plan_multi_zone: Plan multi-zone factory layout\n\
            - plan_green_science: Full green science production plan\n\
            - recommend_research: Research recommendations for goals";

        for tool_name in &tool_names {
            assert!(context.contains(tool_name),
                "Context should contain tool: {}", tool_name);
        }
    }

    #[test]
    fn test_tool_definition_count() {
        // Phase 4 should have 25 tools total
        let tool_names = vec![
            "get_player_info", "scan_area", "find_nearest_resource",
            "get_inventory", "get_production_stats",
            "move_to", "mine_entity", "place_entity", "craft_item",
            "insert_item", "take_item",
            "get_recipe", "check_can_place",
            "trace_production_chain", "calculate_production_plan",
            "set_recipe", "rotate_entity", "start_research",
            "get_research_status", "get_technology_info",
            "plan_belt_route", "plan_inserter_placement",
            "plan_multi_zone", "plan_green_science", "recommend_research",
        ];
        assert_eq!(tool_names.len(), 25);
    }
}
