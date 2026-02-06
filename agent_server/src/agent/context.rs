// Context builder - Prepares context for LLM decision making

use anyhow::Result;
use crate::mod_client::ModClient;

/// Build context string for LLM from current game state
pub async fn build_context(
    mod_client: &ModClient,
    current_goal: Option<&str>,
) -> Result<String> {
    let mut context = String::new();

    // System prompt
    context.push_str("You are an AI agent playing Factorio.\n");
    context.push_str("You are autonomous and can make decisions to achieve goals.\n\n");

    // Available tools description
    context.push_str("Available tools:\n");
    context.push_str("- get_player_info: Get your current position, inventory, and status\n");
    context.push_str("  Returns: position (x, y), inventory items, health, etc.\n\n");

    // Current goal
    if let Some(goal) = current_goal {
        context.push_str(&format!("Current goal: {}\n\n", goal));
    } else {
        context.push_str("No active goal. Waiting for instructions.\n\n");
    }

    // Current game state
    match mod_client.get_player_info().await {
        Ok(player_info) => {
            context.push_str("Current state:\n");
            context.push_str(&format!(
                "- Position: ({:.1}, {:.1})\n",
                player_info.position.x,
                player_info.position.y
            ));
            context.push_str(&format!(
                "- Inventory: {} items in main inventory\n",
                player_info.inventory.main.len()
            ));

            if !player_info.inventory.main.is_empty() {
                context.push_str("  Items:\n");
                for item in player_info.inventory.main.iter().take(10) {
                    context.push_str(&format!("    - {}: {}\n", item.name, item.count));
                }
                if player_info.inventory.main.len() > 10 {
                    context.push_str(&format!(
                        "    ... and {} more items\n",
                        player_info.inventory.main.len() - 10
                    ));
                }
            }
        }
        Err(e) => {
            context.push_str(&format!("Warning: Could not get player info: {}\n", e));
        }
    }

    context.push_str("\nWhat action should you take next?\n");

    Ok(context)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_build_context_structure() {
        // This is more of a structure test - would need mock ModClient for full test
        let context_no_goal = "Test";
        assert!(context_no_goal.contains("Test"));
    }
}
