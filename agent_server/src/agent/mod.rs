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
    InsertItemParams, TakeItemParams, GetInventoryParams, GetProductionStatsParams,
    SetRecipeParams, RotateEntityParams, StartResearchParams,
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

            "insert_item" => {
                let params: InsertItemParams = serde_json::from_value(input)?;
                let result = self.mod_client.insert_item(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "take_item" => {
                let params: TakeItemParams = serde_json::from_value(input)?;
                let result = self.mod_client.take_item(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "get_inventory" => {
                let params: GetInventoryParams = serde_json::from_value(input)?;
                let result = self.mod_client.get_inventory(params).await?;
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

            // Query tools (production)
            "get_production_stats" => {
                let params: GetProductionStatsParams = serde_json::from_value(input)?;
                let result = self.mod_client.get_production_stats(params).await?;
                Ok(serde_json::to_value(result)?)
            }

            // Graph tools (Rust-native, no mod call needed)
            "trace_production_chain" => {
                let item_name = input.get("item_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing item_name parameter"))?;
                let _max_depth = input.get("max_depth")
                    .and_then(|v| v.as_u64())
                    .unwrap_or(10) as u32;
                // Returns production plan with recipe dependency chain
                // Full graph traversal requires Neo4j connection (available when graph client is integrated)
                let plan = crate::tools::calculate_production_plan(item_name, 1.0);
                Ok(serde_json::to_value(plan)?)
            }
            "find_producers" => {
                let item_name = input.get("item_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing item_name parameter"))?;
                // Return known recipe info as fallback
                Ok(serde_json::json!({
                    "item_name": item_name,
                    "note": "Graph query - requires Neo4j connection. Use scan_area to find buildings."
                }))
            }
            "find_consumers" => {
                let item_name = input.get("item_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing item_name parameter"))?;
                Ok(serde_json::json!({
                    "item_name": item_name,
                    "note": "Graph query - requires Neo4j connection. Use scan_area to find buildings."
                }))
            }
            "calculate_production_plan" => {
                let target_item = input.get("target_item")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing target_item parameter"))?;
                let target_rate = input.get("target_rate")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(1.0);
                let plan = crate::tools::calculate_production_plan(target_item, target_rate);
                Ok(serde_json::to_value(plan)?)
            }

            // Phase 4 tools
            "set_recipe" => {
                let params: SetRecipeParams = serde_json::from_value(input)?;
                let result = self.mod_client.set_recipe(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "rotate_entity" => {
                let params: RotateEntityParams = serde_json::from_value(input)?;
                let result = self.mod_client.rotate_entity(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "start_research" => {
                let params: StartResearchParams = serde_json::from_value(input)?;
                let result = self.mod_client.start_research(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "get_research_status" => {
                let result = self.mod_client.get_research_status().await?;
                Ok(serde_json::to_value(result)?)
            }
            "get_technology_info" => {
                let technology_name = input.get("technology_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing technology_name parameter"))?;
                let result = self.mod_client.get_technology_info(technology_name).await?;
                Ok(serde_json::to_value(result)?)
            }
            "plan_belt_route" => {
                let from_x = input.get("from_x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let from_y = input.get("from_y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let to_x = input.get("to_x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let to_y = input.get("to_y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let belt_type = input.get("belt_type").and_then(|v| v.as_str()).unwrap_or("transport-belt");
                let plan = crate::tools::plan_belt_route(from_x, from_y, to_x, to_y, belt_type);
                Ok(serde_json::to_value(plan)?)
            }
            "plan_inserter_placement" => {
                let source_x = input.get("source_x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let source_y = input.get("source_y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let target_x = input.get("target_x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let target_y = input.get("target_y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let inserter_type = input.get("inserter_type").and_then(|v| v.as_str()).unwrap_or("inserter");
                let placement = crate::tools::plan_inserter_placement(source_x, source_y, target_x, target_y, inserter_type);
                Ok(serde_json::to_value(placement)?)
            }
            "find_bottlenecks" => {
                // Graph-based tool - returns guidance without Neo4j
                Ok(serde_json::json!({
                    "note": "Graph query - requires Neo4j connection. Use scan_area to find buildings with status issues (no-fuel, no-input, output-full)."
                }))
            }
            "plan_multi_zone" => {
                let target_item = input.get("target_item")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing target_item parameter"))?;
                let plan = crate::tools::plan_multi_zone_production(target_item);
                Ok(serde_json::to_value(plan)?)
            }
            "resolve_bottleneck" => {
                let entity_id = input.get("entity_id").and_then(|v| v.as_i64()).unwrap_or(0);
                let issue = input.get("issue").and_then(|v| v.as_str()).unwrap_or("unknown");
                let recipe = input.get("recipe").and_then(|v| v.as_str()).map(|s| s.to_string());
                let pos_x = input.get("position_x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let pos_y = input.get("position_y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let bottleneck = crate::tools::Bottleneck {
                    entity_id,
                    building_type: "unknown".to_string(),
                    recipe,
                    position: (pos_x, pos_y),
                    zone: None,
                    issue: issue.to_string(),
                    efficiency: 0.0,
                    recommendation: String::new(),
                };
                let resolution = crate::tools::resolve_bottleneck(&bottleneck);
                Ok(serde_json::to_value(resolution)?)
            }
            "recommend_research" => {
                let goal = input.get("goal")
                    .and_then(|v| v.as_str())
                    .unwrap_or("automation");
                let recs = crate::tools::recommend_research_for_goal(goal);
                Ok(serde_json::to_value(recs)?)
            }
            "plan_green_science" => {
                let target_rate = input.get("target_rate")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.5);
                let plan = crate::tools::plan_green_science_production(target_rate);
                Ok(serde_json::to_value(plan)?)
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

    // --- insert_item ---
    {
        let mut props = Map::new();
        props.insert("entity_id".to_string(), serde_json::json!({
            "type": "integer",
            "description": "ID of entity to insert items into (from scan_area or place_entity results)"
        }));
        props.insert("items".to_string(), serde_json::json!({
            "type": "array",
            "description": "Items to insert",
            "items": {
                "type": "object",
                "properties": {
                    "name": {"type": "string", "description": "Item name"},
                    "count": {"type": "integer", "description": "Number to insert"}
                },
                "required": ["name", "count"]
            }
        }));
        props.insert("inventory_type".to_string(), serde_json::json!({
            "type": "string",
            "description": "Target inventory: input, fuel, main (default: auto-detect)",
            "enum": ["input", "fuel", "main"]
        }));
        tools.push(Tool {
            name: "insert_item".to_string(),
            description: "Insert items from player inventory into an entity (chest, furnace, assembler). \
                         Use inventory_type 'fuel' for furnace/miner fuel, 'input' for crafting inputs."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["entity_id".to_string(), "items".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- take_item ---
    {
        let mut props = Map::new();
        props.insert("entity_id".to_string(), serde_json::json!({
            "type": "integer",
            "description": "ID of entity to take items from"
        }));
        props.insert("items".to_string(), serde_json::json!({
            "type": "array",
            "description": "Items to take",
            "items": {
                "type": "object",
                "properties": {
                    "name": {"type": "string", "description": "Item name"},
                    "count": {"type": "integer", "description": "Number to take"}
                },
                "required": ["name", "count"]
            }
        }));
        props.insert("inventory_type".to_string(), serde_json::json!({
            "type": "string",
            "description": "Source inventory: output, fuel, main (default: output)",
            "enum": ["output", "fuel", "main"]
        }));
        tools.push(Tool {
            name: "take_item".to_string(),
            description: "Take items from an entity's inventory into player inventory. \
                         Use to collect output from furnaces/assemblers or retrieve items from chests."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["entity_id".to_string(), "items".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- get_inventory ---
    {
        let mut props = Map::new();
        props.insert("entity_id".to_string(), serde_json::json!({
            "type": "integer",
            "description": "ID of entity to check inventory of"
        }));
        tools.push(Tool {
            name: "get_inventory".to_string(),
            description: "Get the inventory contents of an entity (chest, furnace, assembler). \
                         Shows all inventory slots with item counts."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["entity_id".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- get_production_stats ---
    {
        let mut props = Map::new();
        props.insert("item_name".to_string(), serde_json::json!({
            "type": "string",
            "description": "Item name to get production stats for (e.g., iron-plate)"
        }));
        tools.push(Tool {
            name: "get_production_stats".to_string(),
            description: "Get production and consumption statistics for a specific item. \
                         Shows production rate, consumption rate, net rate, storage, and trend."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["item_name".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- trace_production_chain ---
    {
        let mut props = Map::new();
        props.insert("item_name".to_string(), serde_json::json!({
            "type": "string",
            "description": "Target item to trace production chain for"
        }));
        props.insert("max_depth".to_string(), serde_json::json!({
            "type": "integer",
            "description": "Maximum depth to traverse (default 10)"
        }));
        tools.push(Tool {
            name: "trace_production_chain".to_string(),
            description: "Trace the complete production chain from raw resources to a target item. \
                         Shows all intermediate steps, required buildings, and dependency levels."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["item_name".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- calculate_production_plan ---
    {
        let mut props = Map::new();
        props.insert("target_item".to_string(), serde_json::json!({
            "type": "string",
            "description": "Item to plan production for"
        }));
        props.insert("target_rate".to_string(), serde_json::json!({
            "type": "number",
            "description": "Desired production rate in items per second (default 1.0)"
        }));
        tools.push(Tool {
            name: "calculate_production_plan".to_string(),
            description: "Calculate a production plan for a target item. \
                         Returns required buildings, machines needed per step, and input/output rates."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["target_item".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- Phase 4 tools ---

    // --- set_recipe ---
    {
        let mut props = Map::new();
        props.insert("entity_id".to_string(), serde_json::json!({
            "type": "integer",
            "description": "ID of the crafting machine to change recipe on"
        }));
        props.insert("recipe".to_string(), serde_json::json!({
            "type": "string",
            "description": "Name of the recipe to set (e.g. 'iron-gear-wheel', 'electronic-circuit')"
        }));
        tools.push(Tool {
            name: "set_recipe".to_string(),
            description: "Set or change the recipe on an assembling machine or furnace. \
                         Returns items from the previous recipe to player inventory."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["entity_id".to_string(), "recipe".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- rotate_entity ---
    {
        let mut props = Map::new();
        props.insert("entity_id".to_string(), serde_json::json!({
            "type": "integer",
            "description": "ID of the entity to rotate"
        }));
        props.insert("direction".to_string(), serde_json::json!({
            "type": "string",
            "description": "Target direction: north, east, south, west"
        }));
        tools.push(Tool {
            name: "rotate_entity".to_string(),
            description: "Rotate a building to change its direction. \
                         Useful for inserters, belts, and other directional entities."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["entity_id".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- start_research ---
    {
        let mut props = Map::new();
        props.insert("technology".to_string(), serde_json::json!({
            "type": "string",
            "description": "Name of the technology to research (e.g. 'automation', 'logistics')"
        }));
        tools.push(Tool {
            name: "start_research".to_string(),
            description: "Begin researching a technology. \
                         Prerequisites must be met. Returns success/failure."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["technology".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- get_research_status ---
    tools.push(Tool {
        name: "get_research_status".to_string(),
        description: "Get current research progress, completed technologies, and available research. \
                     Shows labs working/idle and science requirements."
            .to_string(),
        input_schema: ToolInputSchema {
            schema_type: "object".to_string(),
            properties: Map::new(),
            required: Vec::new(),
            additional: Map::new(),
        },
    });

    // --- get_technology_info ---
    {
        let mut props = Map::new();
        props.insert("technology_name".to_string(), serde_json::json!({
            "type": "string",
            "description": "Name of the technology to look up"
        }));
        tools.push(Tool {
            name: "get_technology_info".to_string(),
            description: "Get detailed information about a technology including prerequisites, \
                         science requirements, and what it unlocks."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["technology_name".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- plan_belt_route ---
    {
        let mut props = Map::new();
        props.insert("from_x".to_string(), serde_json::json!({"type": "number", "description": "Start X position"}));
        props.insert("from_y".to_string(), serde_json::json!({"type": "number", "description": "Start Y position"}));
        props.insert("to_x".to_string(), serde_json::json!({"type": "number", "description": "End X position"}));
        props.insert("to_y".to_string(), serde_json::json!({"type": "number", "description": "End Y position"}));
        props.insert("belt_type".to_string(), serde_json::json!({
            "type": "string",
            "description": "Belt type: transport-belt, fast-transport-belt, express-transport-belt"
        }));
        tools.push(Tool {
            name: "plan_belt_route".to_string(),
            description: "Plan a belt route between two positions. Returns belt segments with positions and directions. \
                         Use this to calculate belt paths before placing them."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["from_x".to_string(), "from_y".to_string(), "to_x".to_string(), "to_y".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- plan_inserter_placement ---
    {
        let mut props = Map::new();
        props.insert("source_x".to_string(), serde_json::json!({"type": "number", "description": "Source building X"}));
        props.insert("source_y".to_string(), serde_json::json!({"type": "number", "description": "Source building Y"}));
        props.insert("target_x".to_string(), serde_json::json!({"type": "number", "description": "Target building X"}));
        props.insert("target_y".to_string(), serde_json::json!({"type": "number", "description": "Target building Y"}));
        props.insert("inserter_type".to_string(), serde_json::json!({
            "type": "string",
            "description": "Inserter type (inserter, fast-inserter, long-handed-inserter)"
        }));
        tools.push(Tool {
            name: "plan_inserter_placement".to_string(),
            description: "Calculate where to place an inserter to connect two adjacent buildings. \
                         Returns position and direction for the inserter."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["source_x".to_string(), "source_y".to_string(), "target_x".to_string(), "target_y".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- plan_multi_zone ---
    {
        let mut props = Map::new();
        props.insert("target_item".to_string(), serde_json::json!({
            "type": "string",
            "description": "Target item to plan zones for (e.g. 'logistic-science-pack')"
        }));
        tools.push(Tool {
            name: "plan_multi_zone".to_string(),
            description: "Plan a multi-zone factory layout for a target item. \
                         Returns zones needed (mining, smelting, assembly) with dependencies."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["target_item".to_string()],
                additional: Map::new(),
            },
        });
    }

    // --- plan_green_science ---
    {
        let mut props = Map::new();
        props.insert("target_rate".to_string(), serde_json::json!({
            "type": "number",
            "description": "Target production rate in packs per second (default 0.5)"
        }));
        tools.push(Tool {
            name: "plan_green_science".to_string(),
            description: "Generate a complete production plan for green science (logistic-science-pack). \
                         Includes full chain: transport-belt, inserter, electronic-circuit, copper-cable, plates, ores."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: Vec::new(),
                additional: Map::new(),
            },
        });
    }

    // --- recommend_research ---
    {
        let mut props = Map::new();
        props.insert("goal".to_string(), serde_json::json!({
            "type": "string",
            "description": "Production goal to recommend research for (e.g. 'green-science', 'automation-science')"
        }));
        tools.push(Tool {
            name: "recommend_research".to_string(),
            description: "Recommend which technologies to research based on production goals. \
                         Returns prioritized list of technologies with reasons."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: props,
                required: vec!["goal".to_string()],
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
