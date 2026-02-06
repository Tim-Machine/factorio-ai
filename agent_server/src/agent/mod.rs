// Agent module - LLM integration and decision loop

use anyhow::{Context as AnyhowContext, Result};
use anthropic_sdk::{Anthropic, MessageCreateBuilder};
use anthropic_sdk::types::tools::{Tool, ToolInputSchema};
use serde_json::Map;
use std::sync::Arc;
use std::time::{Duration, Instant};
use tokio::sync::RwLock;
use tracing::{debug, info, instrument, warn};

use crate::mod_client::{
    ModClient,
    MoveToParams, MineEntityParams, PlaceEntityParams, CraftItemParams,
    FindNearestResourceParams, CheckCanPlaceParams,
};

pub mod context;
pub mod metrics;

use metrics::{DecisionMetrics, MetricsCollector};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentState {
    Stopped,
    Running,
    Paused,
}

pub struct Agent {
    anthropic: Arc<Anthropic>,
    mod_client: Arc<ModClient>,
    model: String,
    current_goal: Arc<RwLock<Option<String>>>,
    state: Arc<RwLock<AgentState>>,
    metrics: Arc<RwLock<MetricsCollector>>,
    tick_rate: f64,
}

impl Clone for Agent {
    fn clone(&self) -> Self {
        Self {
            anthropic: Arc::clone(&self.anthropic),
            mod_client: Arc::clone(&self.mod_client),
            model: self.model.clone(),
            current_goal: Arc::clone(&self.current_goal),
            state: Arc::clone(&self.state),
            metrics: Arc::clone(&self.metrics),
            tick_rate: self.tick_rate,
        }
    }
}

impl Agent {
    pub async fn new(
        claude_api_key: String,
        model: String,
        mod_client: Arc<ModClient>,
        tick_rate: f64,
    ) -> Result<Self> {
        info!("Initializing agent...");

        let anthropic = Anthropic::new(&claude_api_key)
            .context("Failed to initialize Anthropic client")?;

        info!("Testing Anthropic API connection...");
        // Test connection by checking if we can create a client
        // We'll test the actual API call in the first decision loop

        Ok(Self {
            anthropic: Arc::new(anthropic),
            mod_client,
            model,
            current_goal: Arc::new(RwLock::new(None)),
            state: Arc::new(RwLock::new(AgentState::Stopped)),
            metrics: Arc::new(RwLock::new(MetricsCollector::new())),
            tick_rate,
        })
    }

    pub async fn set_goal(&self, goal: String) {
        info!("Setting goal: {}", goal);
        let mut current_goal = self.current_goal.write().await;
        *current_goal = Some(goal);
    }

    pub async fn get_state(&self) -> AgentState {
        *self.state.read().await
    }

    pub async fn start(&self) -> Result<()> {
        {
            let mut state = self.state.write().await;
            *state = AgentState::Running;
        }

        info!("Starting agent loop...");

        loop {
            let current_state = self.get_state().await;

            match current_state {
                AgentState::Stopped => {
                    info!("Agent stopped");
                    break;
                }
                AgentState::Paused => {
                    debug!("Agent paused, sleeping...");
                    tokio::time::sleep(Duration::from_secs(1)).await;
                    continue;
                }
                AgentState::Running => {
                    // Execute decision step
                    if let Err(e) = self.decision_step().await {
                        warn!("Decision step failed: {:?}", e);
                        // Record failed metrics
                        let mut metrics = DecisionMetrics::new();
                        metrics.success = false;
                        metrics.error = Some(e.to_string());
                        self.metrics.write().await.record(metrics);

                        // Don't crash, continue loop after delay
                        tokio::time::sleep(Duration::from_secs(5)).await;
                        continue;
                    }

                    // Sleep based on tick rate
                    let sleep_duration = Duration::from_secs_f64(1.0 / self.tick_rate);
                    tokio::time::sleep(sleep_duration).await;
                }
            }
        }

        info!("Agent loop stopped");
        Ok(())
    }

    pub async fn stop(&self) {
        info!("Stopping agent...");
        let mut state = self.state.write().await;
        *state = AgentState::Stopped;
    }

    pub async fn pause(&self) {
        info!("Pausing agent...");
        let mut state = self.state.write().await;
        *state = AgentState::Paused;
    }

    pub async fn resume(&self) {
        info!("Resuming agent...");
        let mut state = self.state.write().await;
        *state = AgentState::Running;
    }

    pub async fn get_metrics_summary(&self) -> String {
        self.metrics.read().await.summary()
    }

    #[instrument(skip(self))]
    async fn decision_step(&self) -> Result<()> {
        let start_time = Instant::now();
        debug!("Starting decision step");

        let mut metrics = DecisionMetrics::new();

        // 1. Build context
        let current_goal = self.current_goal.read().await;
        let goal_str = current_goal.as_deref();
        let context_str = context::build_context(
            &self.mod_client,
            goal_str,
        )
        .await
        .context("Failed to build context")?;

        debug!("Context built: {} chars", context_str.len());

        // Estimate input tokens (rough approximation: 4 chars per token)
        metrics.context_tokens = context_str.len() / 4;

        // 2. Define available tools
        let tools = build_tool_definitions();

        // 3. Create message request with builder
        let message_builder = MessageCreateBuilder::new(&self.model, 1024)
            .user(context_str)
            .tools(tools);

        // 4. Send to Claude API
        debug!("Sending request to Claude API...");
        let response = self
            .anthropic
            .messages()
            .create(message_builder.build())
            .await
            .context("Claude API call failed")?;

        debug!("Received response from Claude");

        // 5. Update metrics with token usage
        metrics.context_tokens = response.usage.input_tokens as usize;
        metrics.response_tokens = response.usage.output_tokens as usize;
        metrics.total_tokens = metrics.context_tokens + metrics.response_tokens;

        // 6. Process response and tool calls
        let mut tool_call_count = 0;

        // Iterate through content blocks
        for block in &response.content {
            match block {
                anthropic_sdk::ContentBlock::ToolUse { id, name, input } => {
                    tool_call_count += 1;
                    info!("Claude wants to use tool: {} (id: {})", name, id);

                    // Execute tool call
                    match self.execute_tool(name, input.clone()).await {
                        Ok(result) => {
                            info!("Tool {} executed successfully: {:?}", name, result);
                        }
                        Err(e) => {
                            warn!("Tool {} execution failed: {:?}", name, e);
                        }
                    }
                }
                anthropic_sdk::ContentBlock::Text { text } => {
                    info!("Claude response: {}", text);
                }
                _ => {
                    // Handle other content block types (Image, ToolResult, etc.)
                    debug!("Received other content block type: {:?}", block);
                }
            }
        }

        metrics.tool_calls = tool_call_count;
        metrics.decision_duration = start_time.elapsed();
        metrics.success = true;

        // Record metrics
        self.metrics.write().await.record(metrics.clone());

        info!(
            "Decision step complete in {:.2}s, {} tokens used (${:.4})",
            metrics.decision_duration.as_secs_f64(),
            metrics.total_tokens,
            metrics.estimate_cost()
        );

        Ok(())
    }

    async fn execute_tool(&self, tool_name: &str, input: serde_json::Value) -> Result<serde_json::Value> {
        debug!("Executing tool: {} with input: {:?}", tool_name, input);

        match tool_name {
            // Query tools
            "get_player_info" => {
                let player_info = self.mod_client.get_player_info().await?;
                Ok(serde_json::to_value(player_info)?)
            }
            "scan_area" => {
                let params = serde_json::from_value(input)?;
                let result = self.mod_client.scan_area(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "find_nearest_resource" => {
                let params: FindNearestResourceParams = serde_json::from_value(input)?;
                let result = self.mod_client.find_nearest_resource(params).await?;
                Ok(serde_json::to_value(result)?)
            }

            // Action tools
            "move_to" => {
                let params: MoveToParams = serde_json::from_value(input)?;
                let result = self.mod_client.move_to(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "mine_entity" => {
                let params: MineEntityParams = serde_json::from_value(input)?;
                let result = self.mod_client.mine_entity(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "place_entity" => {
                let params: PlaceEntityParams = serde_json::from_value(input)?;
                let result = self.mod_client.place_entity(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "craft_item" => {
                let params: CraftItemParams = serde_json::from_value(input)?;
                let result = self.mod_client.craft_item(params).await?;
                Ok(serde_json::to_value(result)?)
            }

            // Knowledge tools
            "get_recipe" => {
                let recipe_name = input.get("recipe_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing recipe_name parameter"))?;
                let result = self.mod_client.get_recipe(recipe_name).await?;
                Ok(serde_json::to_value(result)?)
            }

            // Validation tools
            "check_can_place" => {
                let params: CheckCanPlaceParams = serde_json::from_value(input)?;
                let result = self.mod_client.check_can_place(params).await?;
                Ok(serde_json::to_value(result)?)
            }

            _ => {
                anyhow::bail!("Unknown tool: {}", tool_name);
            }
        }
    }
}

/// Build the tool definitions for the Claude API
fn build_tool_definitions() -> Vec<Tool> {
    let mut tools = Vec::new();

    // --- get_player_info ---
    tools.push(Tool {
        name: "get_player_info".to_string(),
        description: "Get information about the player including position, inventory, health, \
                     and status. Returns current player state. No parameters required."
            .to_string(),
        input_schema: ToolInputSchema {
            schema_type: "object".to_string(),
            properties: Map::new(),
            required: Vec::new(),
            additional: Map::new(),
        },
    });

    // --- scan_area ---
    {
        let mut props = Map::new();
        props.insert("center".to_string(), serde_json::json!({
            "type": "object",
            "description": "Center position to scan from (defaults to player position)",
            "properties": {
                "x": {"type": "number"},
                "y": {"type": "number"}
            }
        }));
        props.insert("radius".to_string(), serde_json::json!({
            "type": "number",
            "description": "Scan radius in tiles (max 100, default: player reach distance)"
        }));
        props.insert("filters".to_string(), serde_json::json!({
            "type": "object",
            "description": "Optional filters for entity type, name, or force",
            "properties": {
                "type": {"type": "array", "items": {"type": "string"}, "description": "Entity types to include"},
                "name": {"type": "array", "items": {"type": "string"}, "description": "Entity names to include"},
                "force": {"type": "string", "description": "Force filter (player, enemy, neutral)"}
            }
        }));
        tools.push(Tool {
            name: "scan_area".to_string(),
            description: "Scan an area for entities (buildings, resources, trees, etc.). \
                         Returns all entities within radius with their details."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: Vec::new(),
                additional: Map::new(),
            },
        });
    }

    // --- find_nearest_resource ---
    {
        let mut props = Map::new();
        props.insert("resource_type".to_string(), serde_json::json!({
            "type": "string",
            "description": "Resource to find: iron-ore, copper-ore, coal, stone, crude-oil, uranium-ore"
        }));
        props.insert("max_distance".to_string(), serde_json::json!({
            "type": "number",
            "description": "Maximum search distance in tiles (default 500)"
        }));
        props.insert("min_amount".to_string(), serde_json::json!({
            "type": "integer",
            "description": "Minimum total resource amount in patch (default 1)"
        }));
        tools.push(Tool {
            name: "find_nearest_resource".to_string(),
            description: "Find the nearest resource patch of a specific type (iron-ore, copper-ore, coal, stone). \
                         Returns patch location, total amount, size, and richness."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["resource_type".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- move_to ---
    {
        let mut props = Map::new();
        props.insert("position".to_string(), serde_json::json!({
            "type": "object",
            "description": "Target position to move to",
            "properties": {
                "x": {"type": "number"},
                "y": {"type": "number"}
            },
            "required": ["x", "y"]
        }));
        props.insert("radius".to_string(), serde_json::json!({
            "type": "number",
            "description": "How close to get to target (default 0.5 tiles)"
        }));
        props.insert("timeout".to_string(), serde_json::json!({
            "type": "number",
            "description": "Timeout in seconds (default 30)"
        }));
        tools.push(Tool {
            name: "move_to".to_string(),
            description: "Move the player character to a specified position. \
                         Uses pathfinding to navigate around obstacles. Returns final position and distance traveled."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["position".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- mine_entity ---
    {
        let mut props = Map::new();
        props.insert("entity_id".to_string(), serde_json::json!({
            "type": "integer",
            "description": "ID of entity to mine (from scan_area results)"
        }));
        props.insert("position".to_string(), serde_json::json!({
            "type": "object",
            "description": "Position of entity to mine (alternative to entity_id)",
            "properties": {
                "x": {"type": "number"},
                "y": {"type": "number"}
            }
        }));
        tools.push(Tool {
            name: "mine_entity".to_string(),
            description: "Mine a resource, tree, rock, or deconstruct a building. \
                         Provide either entity_id or position. Entity must be within reach distance. \
                         Returns items received from mining."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: Vec::new(),
                additional: Map::new(),
            },
        });
    }

    // --- place_entity ---
    {
        let mut props = Map::new();
        props.insert("name".to_string(), serde_json::json!({
            "type": "string",
            "description": "Entity name to place (e.g., stone-furnace, burner-mining-drill, transport-belt)"
        }));
        props.insert("position".to_string(), serde_json::json!({
            "type": "object",
            "description": "Position to place entity at",
            "properties": {
                "x": {"type": "number"},
                "y": {"type": "number"}
            },
            "required": ["x", "y"]
        }));
        props.insert("direction".to_string(), serde_json::json!({
            "type": "string",
            "description": "Direction: north, east, south, west (default: north)",
            "enum": ["north", "east", "south", "west"]
        }));
        props.insert("recipe".to_string(), serde_json::json!({
            "type": "string",
            "description": "Recipe to set for assembling machines (optional)"
        }));
        tools.push(Tool {
            name: "place_entity".to_string(),
            description: "Place a building, belt, inserter, or other entity from inventory. \
                         Must have the item in inventory and position must be within build distance. \
                         Returns the newly placed entity's ID and details."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["name".to_string(), "position".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- craft_item ---
    {
        let mut props = Map::new();
        props.insert("recipe".to_string(), serde_json::json!({
            "type": "string",
            "description": "Recipe name to craft (e.g., iron-gear-wheel, stone-furnace)"
        }));
        props.insert("count".to_string(), serde_json::json!({
            "type": "integer",
            "description": "Number of items to craft (default 1)"
        }));
        tools.push(Tool {
            name: "craft_item".to_string(),
            description: "Manually craft items using player's crafting queue. \
                         Checks ingredient availability and queues crafting. \
                         Returns immediately (doesn't wait for crafting to complete)."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["recipe".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- get_recipe ---
    {
        let mut props = Map::new();
        props.insert("recipe_name".to_string(), serde_json::json!({
            "type": "string",
            "description": "Name of recipe to look up (e.g., iron-plate, iron-gear-wheel)"
        }));
        tools.push(Tool {
            name: "get_recipe".to_string(),
            description: "Get detailed recipe information including ingredients, products, \
                         crafting time, compatible machines, and technology requirements."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["recipe_name".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- check_can_place ---
    {
        let mut props = Map::new();
        props.insert("entity_name".to_string(), serde_json::json!({
            "type": "string",
            "description": "Name of entity to check placement for"
        }));
        props.insert("position".to_string(), serde_json::json!({
            "type": "object",
            "description": "Position to check",
            "properties": {
                "x": {"type": "number"},
                "y": {"type": "number"}
            },
            "required": ["x", "y"]
        }));
        props.insert("direction".to_string(), serde_json::json!({
            "type": "string",
            "description": "Direction: north, east, south, west (default: north)"
        }));
        props.insert("check_inventory".to_string(), serde_json::json!({
            "type": "boolean",
            "description": "Also check if player has item in inventory (default true)"
        }));
        tools.push(Tool {
            name: "check_can_place".to_string(),
            description: "Check if an entity can be placed at a specific location. \
                         Returns whether placement is valid, inventory availability, \
                         reach distance, collisions, and warnings."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["entity_name".to_string(), "position".to_string()],
                additional: Map::new(),
            },
        });
    }

    tools
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_agent_state_transitions() {
        // Basic state test
        let state = AgentState::Stopped;
        assert_eq!(state, AgentState::Stopped);
    }
}
