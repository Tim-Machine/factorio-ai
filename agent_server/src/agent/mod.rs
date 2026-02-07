// Agent module - LLM integration and decision loop

use anyhow::{Context as AnyhowContext, Result};
use async_openai::{
    Client,
    config::OpenAIConfig,
    types::chat::{
        ChatCompletionRequestMessage,
        ChatCompletionRequestSystemMessageArgs,
        ChatCompletionRequestUserMessageArgs,
        ChatCompletionRequestAssistantMessageArgs,
        ChatCompletionRequestToolMessageArgs,
        ChatCompletionTool, ChatCompletionTools,
        ChatCompletionMessageToolCalls,
        FunctionObjectArgs,
        ChatCompletionToolChoiceOption,
        ToolChoiceOptions,
        FinishReason,
        CreateChatCompletionRequestArgs,
    },
};
use std::sync::Arc;
use std::time::{Duration, Instant};
use tokio::sync::RwLock;
use tracing::{debug, info, instrument, warn};

use crate::graph::GraphClient;
use crate::memory::WorkingMemory;
use crate::mod_client::{
    ModClient, ScanAreaResult, Position,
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
    #[allow(dead_code)] // Reserved for future external control API
    Paused,
}

pub struct Agent {
    client: Arc<Client<OpenAIConfig>>,
    mod_client: Arc<ModClient>,
    graph_client: Arc<GraphClient>,
    working_memory: Arc<RwLock<WorkingMemory>>,
    model: String,
    current_goal: Arc<RwLock<Option<String>>>,
    state: Arc<RwLock<AgentState>>,
    metrics: Arc<RwLock<MetricsCollector>>,
    tick_rate: f64,
    /// Static system prompt built once at initialization
    system_prompt: String,
    /// Full conversation history for multi-turn context
    conversation_history: Arc<RwLock<Vec<ChatCompletionRequestMessage>>>,
    /// Flag set when LLM calls goal_complete - stops all further API calls
    goal_completed: Arc<RwLock<bool>>,
}

impl Clone for Agent {
    fn clone(&self) -> Self {
        Self {
            client: Arc::clone(&self.client),
            mod_client: Arc::clone(&self.mod_client),
            graph_client: Arc::clone(&self.graph_client),
            working_memory: Arc::clone(&self.working_memory),
            model: self.model.clone(),
            current_goal: Arc::clone(&self.current_goal),
            state: Arc::clone(&self.state),
            metrics: Arc::clone(&self.metrics),
            tick_rate: self.tick_rate,
            system_prompt: self.system_prompt.clone(),
            conversation_history: Arc::clone(&self.conversation_history),
            goal_completed: Arc::clone(&self.goal_completed),
        }
    }
}

impl Agent {
    pub async fn new(
        grok_api_key: String,
        model: String,
        grok_api_base: String,
        mod_client: Arc<ModClient>,
        graph_client: Arc<GraphClient>,
        tick_rate: f64,
    ) -> Result<Self> {
        info!("Initializing agent...");

        let oai_config = OpenAIConfig::new()
            .with_api_key(&grok_api_key)
            .with_api_base(&grok_api_base);
        let client = Client::with_config(oai_config);

        info!("Grok API client configured (base: {})", grok_api_base);

        let system_prompt = context::build_system_prompt();

        Ok(Self {
            client: Arc::new(client),
            mod_client,
            graph_client,
            working_memory: Arc::new(RwLock::new(WorkingMemory::new())),
            model,
            current_goal: Arc::new(RwLock::new(None)),
            state: Arc::new(RwLock::new(AgentState::Stopped)),
            metrics: Arc::new(RwLock::new(MetricsCollector::new())),
            tick_rate,
            system_prompt,
            conversation_history: Arc::new(RwLock::new(Vec::new())),
            goal_completed: Arc::new(RwLock::new(false)),
        })
    }

    pub async fn set_goal(&self, goal: String) {
        info!("Setting goal: {}", goal);
        // Reset conversation and completion state for the new goal
        *self.goal_completed.write().await = false;
        self.conversation_history.write().await.clear();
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
                    // Check GUI control state before each decision
                    match self.check_gui_state().await {
                        Ok(true) => {} // Continue
                        Ok(false) => {
                            // GUI says pause or stop - respect it
                            tokio::time::sleep(Duration::from_secs(1)).await;
                            continue;
                        }
                        Err(e) => {
                            debug!("Failed to check GUI state (non-fatal): {:?}", e);
                        }
                    }

                    // Push status update: running
                    let goal_text = self.current_goal.read().await.clone().unwrap_or_default();
                    if let Err(e) = self.mod_client.push_status_update(
                        "running", "Thinking...", &goal_text
                    ).await {
                        debug!("Failed to push status update (non-fatal): {:?}", e);
                    }

                    // Execute decision step
                    if let Err(e) = self.decision_step().await {
                        warn!("Decision step failed: {:?}", e);
                        // Record failed metrics
                        let mut metrics = DecisionMetrics::new();
                        metrics.success = false;
                        metrics.error = Some(e.to_string());
                        self.metrics.write().await.record(metrics);

                        // Push error alert to GUI
                        if let Err(push_err) = self.mod_client.push_alert(
                            "error",
                            &format!("Decision failed: {}", e),
                            None,
                        ).await {
                            debug!("Failed to push alert (non-fatal): {:?}", push_err);
                        }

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

    #[allow(dead_code)] // Reserved for future external control API
    pub async fn pause(&self) {
        info!("Pausing agent...");
        let mut state = self.state.write().await;
        *state = AgentState::Paused;
    }

    #[allow(dead_code)] // Reserved for future external control API
    pub async fn resume(&self) {
        info!("Resuming agent...");
        let mut state = self.state.write().await;
        *state = AgentState::Running;
    }

    pub async fn get_metrics_summary(&self) -> String {
        self.metrics.read().await.summary()
    }

    /// Check GUI control state from the mod - returns true if we should continue
    async fn check_gui_state(&self) -> Result<bool> {
        let gui_state = self.mod_client.get_gui_state().await?;

        if !gui_state.enabled {
            info!("Agent disabled via GUI, stopping");
            self.stop().await;
            return Ok(false);
        }

        if gui_state.paused {
            debug!("Agent paused via GUI");
            let mut state = self.state.write().await;
            *state = AgentState::Paused;
            return Ok(false);
        }

        Ok(true)
    }

    #[instrument(skip(self))]
    async fn decision_step(&self) -> Result<()> {
        // Check if goal is already completed - no more API calls needed
        if *self.goal_completed.read().await {
            info!("Goal already completed, stopping agent");
            self.stop().await;
            return Ok(());
        }

        let start_time = Instant::now();
        debug!("Starting decision step");

        let mut metrics = DecisionMetrics::new();
        let mut total_input_tokens: usize = 0;
        let mut total_output_tokens: usize = 0;
        let mut tool_call_count: usize = 0;

        // 1. Initialize conversation if empty (first step for this goal)
        {
            let history = self.conversation_history.read().await;
            if history.is_empty() {
                drop(history);
                let goal = self.current_goal.read().await.clone()
                    .unwrap_or_else(|| "Explore your surroundings.".to_string());
                let initial_message = context::build_initial_user_message(
                    &self.mod_client, &goal
                ).await.context("Failed to build initial user message")?;

                let mut hist = self.conversation_history.write().await;
                // System message at index 0 (must always be preserved during trimming)
                hist.push(ChatCompletionRequestMessage::System(
                    ChatCompletionRequestSystemMessageArgs::default()
                        .content(self.system_prompt.as_str())
                        .build()?
                ));
                // Initial user message at index 1
                hist.push(ChatCompletionRequestMessage::User(
                    ChatCompletionRequestUserMessageArgs::default()
                        .content(initial_message)
                        .build()?
                ));
            }
        }

        // 2. Tool-use conversation loop (LLM may call tools, we send results back)
        let max_tool_rounds = 10; // Safety limit per decision step
        for _round in 0..max_tool_rounds {
            // Build API request from conversation history
            let tools = build_tool_definitions()?;
            let history = self.conversation_history.read().await;

            let request = CreateChatCompletionRequestArgs::default()
                .model(&self.model)
                .max_completion_tokens(4096u32)
                .messages(history.clone())
                .tools(tools)
                .tool_choice(ChatCompletionToolChoiceOption::Mode(ToolChoiceOptions::Auto))
                .build()?;
            drop(history);

            debug!("Sending request to Grok API (round {})...", _round + 1);
            let response = self.client
                .chat()
                .create(request)
                .await
                .context("Grok API call failed")?;

            // Track token usage across all rounds
            if let Some(usage) = &response.usage {
                total_input_tokens += usage.prompt_tokens as usize;
                total_output_tokens += usage.completion_tokens as usize;
            }

            // Get the first choice
            let choice = response.choices.first()
                .ok_or_else(|| anyhow::anyhow!("No choices in Grok API response"))?;

            // Log any text content
            if let Some(text) = &choice.message.content {
                if !text.is_empty() {
                    info!("Grok: {}", text);
                }
            }

            // Build assistant message for history (must include tool_calls)
            let mut assistant_msg = ChatCompletionRequestAssistantMessageArgs::default();
            if let Some(text) = &choice.message.content {
                assistant_msg.content(text.as_str());
            }
            if let Some(tc) = &choice.message.tool_calls {
                assistant_msg.tool_calls(tc.clone());
            }
            self.conversation_history.write().await.push(
                ChatCompletionRequestMessage::Assistant(assistant_msg.build()?)
            );

            // Check finish reason - if not tool_calls, this decision step is done
            if choice.finish_reason != Some(FinishReason::ToolCalls) {
                debug!("LLM finished (finish_reason: {:?}), ending decision step", choice.finish_reason);
                break;
            }

            // Extract tool calls and execute them
            let tool_calls = choice.message.tool_calls.clone().unwrap_or_default();

            let mut tool_result_messages: Vec<ChatCompletionRequestMessage> = Vec::new();

            for tool_call_item in &tool_calls {
                // Extract the function tool call from the enum
                let func_call = match tool_call_item {
                    ChatCompletionMessageToolCalls::Function(tc) => tc,
                    _ => continue, // skip non-function tool calls
                };
                tool_call_count += 1;
                let tool_id = &func_call.id;
                let tool_name = &func_call.function.name;
                // OpenAI returns arguments as a JSON string - must parse
                let tool_input: serde_json::Value = serde_json::from_str(&func_call.function.arguments)
                    .unwrap_or(serde_json::json!({}));

                info!("Executing tool: {} (id: {})", tool_name, tool_id);

                // Push current action to GUI (non-blocking, fire-and-forget)
                let goal_text = self.current_goal.read().await.clone().unwrap_or_default();
                if let Err(e) = self.mod_client.push_status_update(
                    "running",
                    &format!("Executing: {}", tool_name),
                    &goal_text,
                ).await {
                    debug!("Failed to push tool status (non-fatal): {:?}", e);
                }

                // Handle goal_complete specially
                if tool_name == "goal_complete" {
                    let summary = tool_input.get("summary")
                        .and_then(|v| v.as_str())
                        .unwrap_or("Goal completed");
                    info!("Goal completed: {}", summary);
                    *self.goal_completed.write().await = true;

                    tool_result_messages.push(ChatCompletionRequestMessage::Tool(
                        ChatCompletionRequestToolMessageArgs::default()
                            .content(format!("{{\"status\": \"completed\", \"summary\": \"{}\"}}", summary))
                            .tool_call_id(tool_id)
                            .build()?
                    ));

                    // Stop the agent after processing this round
                    self.stop().await;
                    break;
                }

                // Execute regular tool
                match self.execute_tool(tool_name, tool_input.clone()).await {
                    Ok(result) => {
                        info!("Tool {} succeeded", tool_name);
                        let result_str = serde_json::to_string(&result)
                            .unwrap_or_else(|_| "{}".to_string());
                        tool_result_messages.push(ChatCompletionRequestMessage::Tool(
                            ChatCompletionRequestToolMessageArgs::default()
                                .content(result_str)
                                .tool_call_id(tool_id)
                                .build()?
                        ));
                    }
                    Err(e) => {
                        warn!("Tool {} failed: {:?}", tool_name, e);
                        tool_result_messages.push(ChatCompletionRequestMessage::Tool(
                            ChatCompletionRequestToolMessageArgs::default()
                                .content(format!("Error: {}", e))
                                .tool_call_id(tool_id)
                                .build()?
                        ));
                    }
                }

                // Loop detection: check if agent is stuck
                let memory = self.working_memory.read().await;
                if let Some(stuck_tool) = memory.detect_loop(5) {
                    drop(memory);
                    warn!("Loop detected: {} called 5 times in a row. Force-stopping.", stuck_tool);
                    *self.goal_completed.write().await = true;
                    self.stop().await;
                    break;
                } else if let Some(stuck_tool) = memory.detect_loop(3) {
                    drop(memory);
                    warn!("Possible loop: {} called 3 times in a row. Nudging LLM.", stuck_tool);
                    tool_result_messages.push(ChatCompletionRequestMessage::User(
                        ChatCompletionRequestUserMessageArgs::default()
                            .content(format!(
                                "WARNING: You have called '{}' 3 times in a row. \
                                 If the goal is complete, call goal_complete now. \
                                 If stuck, try a different approach.",
                                stuck_tool
                            ))
                            .build()?
                    ));
                }
            }

            // Append tool result messages to conversation history
            if !tool_result_messages.is_empty() {
                let mut hist = self.conversation_history.write().await;
                hist.extend(tool_result_messages);
            }

            // If goal was completed during tool execution, break out
            if *self.goal_completed.read().await {
                break;
            }
        }

        // 3. Trim conversation history if too long
        // Always keep system message (index 0) + initial user message (index 1) + last N
        {
            let mut history = self.conversation_history.write().await;
            let max_messages = 30;
            if history.len() > max_messages {
                let keep_start = 2.min(history.len()); // system + initial user
                let keep_end = 20.min(history.len() - keep_start);
                let start_msgs: Vec<ChatCompletionRequestMessage> = history[..keep_start].to_vec();
                let end_msgs: Vec<ChatCompletionRequestMessage> = history[history.len() - keep_end..].to_vec();
                *history = start_msgs;
                history.extend(end_msgs);
                debug!("Trimmed conversation history to {} messages", history.len());
            }
        }

        // 4. Record metrics
        metrics.context_tokens = total_input_tokens;
        metrics.response_tokens = total_output_tokens;
        metrics.total_tokens = total_input_tokens + total_output_tokens;
        metrics.tool_calls = tool_call_count;
        metrics.decision_duration = start_time.elapsed();
        metrics.success = true;

        self.metrics.write().await.record(metrics.clone());

        info!(
            "Decision step complete in {:.2}s, {} tokens used (${:.4}), {} tool calls",
            metrics.decision_duration.as_secs_f64(),
            metrics.total_tokens,
            metrics.estimate_cost(),
            metrics.tool_calls,
        );

        // Push decision log entry to GUI
        let action_summary = format!("{} tool calls in {:.1}s", tool_call_count, metrics.decision_duration.as_secs_f64());
        if let Err(e) = self.mod_client.push_decision_log(
            &action_summary,
            "success",
            &format!("{} tokens, ${:.4}", metrics.total_tokens, metrics.estimate_cost()),
        ).await {
            debug!("Failed to push decision log (non-fatal): {:?}", e);
        }

        // Update status to idle after decision
        let goal_text = self.current_goal.read().await.clone().unwrap_or_default();
        if let Err(e) = self.mod_client.push_status_update(
            if *self.goal_completed.read().await { "stopped" } else { "idle" },
            "",
            &goal_text,
        ).await {
            debug!("Failed to push status update (non-fatal): {:?}", e);
        }

        Ok(())
    }

    async fn execute_tool(&self, tool_name: &str, input: serde_json::Value) -> Result<serde_json::Value> {
        debug!("Executing tool: {} with input: {:?}", tool_name, input);

        let graph = self.graph_client.graph();

        let result = match tool_name {
            // Query tools
            "get_player_info" => {
                let player_info = self.mod_client.get_player_info().await?;
                Ok(serde_json::to_value(player_info)?)
            }
            "scan_area" => {
                let params = serde_json::from_value(input)?;
                let scan_result: ScanAreaResult = self.mod_client.scan_area(params).await?;

                // Sync scanned entities to graph (Story 2-9)
                match crate::graph::sync::sync_entities_to_graph(graph, &scan_result).await {
                    Ok(sync_result) => {
                        debug!("Graph sync: {} created, {} updated, {} failed",
                            sync_result.created, sync_result.updated, sync_result.failed);
                    }
                    Err(e) => {
                        warn!("Graph sync failed after scan_area: {:?}", e);
                    }
                }

                Ok(serde_json::to_value(scan_result)?)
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

                // Capture entity info before mining for graph removal
                let entity_name = params.position.as_ref().map(|_| "unknown".to_string());
                let entity_pos = params.position.clone();

                let result = self.mod_client.mine_entity(params).await?;

                // Remove mined building from graph (Story 2-9)
                if let Some(pos) = entity_pos {
                    let name = entity_name.unwrap_or_else(|| "unknown".to_string());
                    if let Err(e) = crate::graph::sync::remove_building_from_graph(
                        graph, &name, &pos
                    ).await {
                        warn!("Graph sync failed after mine_entity: {:?}", e);
                    }
                }

                Ok(serde_json::to_value(result)?)
            }
            "place_entity" => {
                let params: PlaceEntityParams = serde_json::from_value(input)?;
                let entity_name = params.name.clone();
                let entity_direction = params.direction.clone().unwrap_or_else(|| "north".to_string());
                let result = self.mod_client.place_entity(params).await?;

                // Sync placed building to graph (Story 2-9)
                if let Some(entity_id) = result.entity_id {
                    let pos = Position {
                        x: result.position.x,
                        y: result.position.y,
                    };
                    if let Err(e) = crate::graph::sync::sync_placed_building(
                        graph,
                        entity_id,
                        &entity_name,
                        &result.r#type,
                        &pos,
                        &entity_direction,
                    ).await {
                        warn!("Graph sync failed after place_entity: {:?}", e);
                    }
                }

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

            // Graph tools - real implementations (Stories 3-2, 3-3, 4-4)
            "trace_production_chain" => {
                let item_name = input.get("item_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing item_name parameter"))?;
                let max_depth = input.get("max_depth")
                    .and_then(|v| v.as_u64())
                    .unwrap_or(10) as u32;
                let result = crate::tools::trace_production_chain(graph, item_name, max_depth).await?;
                Ok(serde_json::to_value(result)?)
            }
            "find_producers" => {
                let item_name = input.get("item_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing item_name parameter"))?;
                let zone_filter = input.get("zone")
                    .and_then(|v| v.as_str());
                let result = crate::tools::find_producers(graph, item_name, zone_filter).await?;
                Ok(serde_json::to_value(result)?)
            }
            "find_consumers" => {
                let item_name = input.get("item_name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing item_name parameter"))?;
                let zone_filter = input.get("zone")
                    .and_then(|v| v.as_str());
                let result = crate::tools::find_consumers(graph, item_name, zone_filter).await?;
                Ok(serde_json::to_value(result)?)
            }
            "find_bottlenecks" => {
                let zone_filter = input.get("zone")
                    .and_then(|v| v.as_str());
                let threshold = input.get("threshold")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.5);
                let result = crate::tools::find_bottlenecks(graph, zone_filter, threshold).await?;
                Ok(serde_json::to_value(result)?)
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

            // Zone management tools (Story 3-1)
            "create_zone" => {
                let id = input.get("id")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing id parameter"))?;
                let name = input.get("name")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing name parameter"))?;
                let purpose = input.get("purpose")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing purpose parameter"))?;
                let category = input.get("category")
                    .and_then(|v| v.as_str())
                    .unwrap_or("general");
                let center_x = input.get("center_x")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.0);
                let center_y = input.get("center_y")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.0);
                crate::graph::zones::create_zone(graph, id, name, purpose, category, center_x, center_y).await?;
                Ok(serde_json::json!({"success": true, "zone_id": id}))
            }
            "assign_building_to_zone" => {
                let building_id = input.get("building_id")
                    .and_then(|v| v.as_i64())
                    .ok_or_else(|| anyhow::anyhow!("Missing building_id parameter"))?;
                let zone_id = input.get("zone_id")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing zone_id parameter"))?;
                crate::graph::zones::assign_building_to_zone(graph, building_id, zone_id).await?;
                Ok(serde_json::json!({"success": true}))
            }
            "list_zones" => {
                let zones = crate::graph::zones::get_all_zones(graph).await?;
                Ok(serde_json::to_value(zones)?)
            }
            "get_zone_buildings" => {
                let zone_id = input.get("zone_id")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing zone_id parameter"))?;
                let buildings = crate::graph::zones::get_zone_buildings(graph, zone_id).await?;
                Ok(serde_json::to_value(buildings)?)
            }
            "get_zone_info" => {
                let zone_id = input.get("zone_id")
                    .and_then(|v| v.as_str())
                    .ok_or_else(|| anyhow::anyhow!("Missing zone_id parameter"))?;
                let zone = crate::graph::zones::get_zone_by_id(graph, zone_id).await?;
                Ok(serde_json::to_value(zone)?)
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
        };

        // Record action to working memory (Story 3-5)
        if let Ok(ref result_value) = result {
            self.working_memory.write().await.record_action(
                tool_name.to_string(),
                result_value.clone(),
            );
        }

        result
    }
}

/// Build the tool definitions for the chat completions API
fn build_tool_definitions() -> Result<Vec<ChatCompletionTools>> {
    let mut tools = Vec::new();

    // Helper to build a ChatCompletionTools from name, description, and JSON schema
    let make_tool = |name: &str, description: &str, parameters: serde_json::Value| -> Result<ChatCompletionTools> {
        Ok(ChatCompletionTools::Function(ChatCompletionTool {
            function: FunctionObjectArgs::default()
                .name(name)
                .description(description)
                .parameters(parameters)
                .build()?,
        }))
    };

    // --- get_player_info ---
    tools.push(make_tool("get_player_info",
        "Get information about the player including position, inventory, health, \
         and status. Returns current player state. No parameters required.",
        serde_json::json!({"type": "object", "properties": {}, "required": []})
    )?);

    // --- scan_area ---
    tools.push(make_tool("scan_area",
        "Scan an area for entities (buildings, resources, trees, etc.). \
         Returns all entities within radius with their details.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "center": {
                    "type": "object",
                    "description": "Center position to scan from (defaults to player position)",
                    "properties": {
                        "x": {"type": "number"},
                        "y": {"type": "number"}
                    }
                },
                "radius": {
                    "type": "number",
                    "description": "Scan radius in tiles (max 100, default: player reach distance)"
                },
                "filters": {
                    "type": "object",
                    "description": "Optional filters for entity type, name, or force",
                    "properties": {
                        "type": {"type": "array", "items": {"type": "string"}, "description": "Entity types to include"},
                        "name": {"type": "array", "items": {"type": "string"}, "description": "Entity names to include"},
                        "force": {"type": "string", "description": "Force filter (player, enemy, neutral)"}
                    }
                }
            },
            "required": []
        })
    )?);

    // --- find_nearest_resource ---
    tools.push(make_tool("find_nearest_resource",
        "Find the nearest resource patch of a specific type (iron-ore, copper-ore, coal, stone). \
         Returns patch location, total amount, size, and richness.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "resource_type": {"type": "string", "description": "Resource to find: iron-ore, copper-ore, coal, stone, crude-oil, uranium-ore"},
                "max_distance": {"type": "number", "description": "Maximum search distance in tiles (default 500)"},
                "min_amount": {"type": "integer", "description": "Minimum total resource amount in patch (default 1)"}
            },
            "required": ["resource_type"]
        })
    )?);

    // --- move_to ---
    tools.push(make_tool("move_to",
        "Move the player character to a specified position. \
         Uses pathfinding to navigate around obstacles. Returns final position and distance traveled.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "position": {
                    "type": "object",
                    "description": "Target position to move to",
                    "properties": {
                        "x": {"type": "number"},
                        "y": {"type": "number"}
                    },
                    "required": ["x", "y"]
                },
                "radius": {"type": "number", "description": "How close to get to target (default 0.5 tiles)"},
                "timeout": {"type": "number", "description": "Timeout in seconds (default 30)"}
            },
            "required": ["position"]
        })
    )?);

    // --- mine_entity ---
    tools.push(make_tool("mine_entity",
        "Mine a resource, tree, rock, or deconstruct a building. \
         Provide either entity_id or position. Entity must be within reach distance. \
         Returns items received from mining.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "entity_id": {"type": "integer", "description": "ID of entity to mine (from scan_area results)"},
                "position": {
                    "type": "object",
                    "description": "Position of entity to mine (alternative to entity_id)",
                    "properties": {
                        "x": {"type": "number"},
                        "y": {"type": "number"}
                    }
                }
            },
            "required": []
        })
    )?);

    // --- place_entity ---
    tools.push(make_tool("place_entity",
        "Place a building, belt, inserter, or other entity from inventory. \
         Must have the item in inventory and position must be within build distance. \
         Returns the newly placed entity's ID and details.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "name": {"type": "string", "description": "Entity name to place (e.g., stone-furnace, burner-mining-drill, transport-belt)"},
                "position": {
                    "type": "object",
                    "description": "Position to place entity at",
                    "properties": {
                        "x": {"type": "number"},
                        "y": {"type": "number"}
                    },
                    "required": ["x", "y"]
                },
                "direction": {"type": "string", "description": "Direction: north, east, south, west (default: north)", "enum": ["north", "east", "south", "west"]},
                "recipe": {"type": "string", "description": "Recipe to set for assembling machines (optional)"}
            },
            "required": ["name", "position"]
        })
    )?);

    // --- craft_item ---
    tools.push(make_tool("craft_item",
        "Manually craft items using player's crafting queue. \
         Checks ingredient availability and queues crafting. \
         Returns immediately (doesn't wait for crafting to complete).",
        serde_json::json!({
            "type": "object",
            "properties": {
                "recipe": {"type": "string", "description": "Recipe name to craft (e.g., iron-gear-wheel, stone-furnace)"},
                "count": {"type": "integer", "description": "Number of items to craft (default 1)"}
            },
            "required": ["recipe"]
        })
    )?);

    // --- get_recipe ---
    tools.push(make_tool("get_recipe",
        "Get detailed recipe information including ingredients, products, \
         crafting time, compatible machines, and technology requirements.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "recipe_name": {"type": "string", "description": "Name of recipe to look up (e.g., iron-plate, iron-gear-wheel)"}
            },
            "required": ["recipe_name"]
        })
    )?);

    // --- check_can_place ---
    tools.push(make_tool("check_can_place",
        "Check if an entity can be placed at a specific location. \
         Returns whether placement is valid, inventory availability, \
         reach distance, collisions, and warnings.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "entity_name": {"type": "string", "description": "Name of entity to check placement for"},
                "position": {
                    "type": "object",
                    "description": "Position to check",
                    "properties": {
                        "x": {"type": "number"},
                        "y": {"type": "number"}
                    },
                    "required": ["x", "y"]
                },
                "direction": {"type": "string", "description": "Direction: north, east, south, west (default: north)"},
                "check_inventory": {"type": "boolean", "description": "Also check if player has item in inventory (default true)"}
            },
            "required": ["entity_name", "position"]
        })
    )?);

    // --- insert_item ---
    tools.push(make_tool("insert_item",
        "Insert items from player inventory into an entity (chest, furnace, assembler). \
         Use inventory_type 'fuel' for furnace/miner fuel, 'input' for crafting inputs.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "entity_id": {"type": "integer", "description": "ID of entity to insert items into (from scan_area or place_entity results)"},
                "items": {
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
                },
                "inventory_type": {"type": "string", "description": "Target inventory: input, fuel, main (default: auto-detect)", "enum": ["input", "fuel", "main"]}
            },
            "required": ["entity_id", "items"]
        })
    )?);

    // --- take_item ---
    tools.push(make_tool("take_item",
        "Take items from an entity's inventory into player inventory. \
         Use to collect output from furnaces/assemblers or retrieve items from chests.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "entity_id": {"type": "integer", "description": "ID of entity to take items from"},
                "items": {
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
                },
                "inventory_type": {"type": "string", "description": "Source inventory: output, fuel, main (default: output)", "enum": ["output", "fuel", "main"]}
            },
            "required": ["entity_id", "items"]
        })
    )?);

    // --- get_inventory ---
    tools.push(make_tool("get_inventory",
        "Get the inventory contents of an entity (chest, furnace, assembler). \
         Shows all inventory slots with item counts.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "entity_id": {"type": "integer", "description": "ID of entity to check inventory of"}
            },
            "required": ["entity_id"]
        })
    )?);

    // --- get_production_stats ---
    tools.push(make_tool("get_production_stats",
        "Get production and consumption statistics for a specific item. \
         Shows production rate, consumption rate, net rate, storage, and trend.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "item_name": {"type": "string", "description": "Item name to get production stats for (e.g., iron-plate)"}
            },
            "required": ["item_name"]
        })
    )?);

    // --- trace_production_chain ---
    tools.push(make_tool("trace_production_chain",
        "Trace the complete production chain from raw resources to a target item. \
         Shows all intermediate steps, required buildings, and dependency levels.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "item_name": {"type": "string", "description": "Target item to trace production chain for"},
                "max_depth": {"type": "integer", "description": "Maximum depth to traverse (default 10)"}
            },
            "required": ["item_name"]
        })
    )?);

    // --- calculate_production_plan ---
    tools.push(make_tool("calculate_production_plan",
        "Calculate a production plan for a target item. \
         Returns required buildings, machines needed per step, and input/output rates.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "target_item": {"type": "string", "description": "Item to plan production for"},
                "target_rate": {"type": "number", "description": "Desired production rate in items per second (default 1.0)"}
            },
            "required": ["target_item"]
        })
    )?);

    // --- Phase 4 tools ---

    // --- set_recipe ---
    tools.push(make_tool("set_recipe",
        "Set or change the recipe on an assembling machine or furnace. \
         Returns items from the previous recipe to player inventory.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "entity_id": {"type": "integer", "description": "ID of the crafting machine to change recipe on"},
                "recipe": {"type": "string", "description": "Name of the recipe to set (e.g. 'iron-gear-wheel', 'electronic-circuit')"}
            },
            "required": ["entity_id", "recipe"]
        })
    )?);

    // --- rotate_entity ---
    tools.push(make_tool("rotate_entity",
        "Rotate a building to change its direction. \
         Useful for inserters, belts, and other directional entities.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "entity_id": {"type": "integer", "description": "ID of the entity to rotate"},
                "direction": {"type": "string", "description": "Target direction: north, east, south, west"}
            },
            "required": ["entity_id"]
        })
    )?);

    // --- start_research ---
    tools.push(make_tool("start_research",
        "Begin researching a technology. \
         Prerequisites must be met. Returns success/failure.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "technology": {"type": "string", "description": "Name of the technology to research (e.g. 'automation', 'logistics')"}
            },
            "required": ["technology"]
        })
    )?);

    // --- get_research_status ---
    tools.push(make_tool("get_research_status",
        "Get current research progress, completed technologies, and available research. \
         Shows labs working/idle and science requirements.",
        serde_json::json!({"type": "object", "properties": {}, "required": []})
    )?);

    // --- get_technology_info ---
    tools.push(make_tool("get_technology_info",
        "Get detailed information about a technology including prerequisites, \
         science requirements, and what it unlocks.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "technology_name": {"type": "string", "description": "Name of the technology to look up"}
            },
            "required": ["technology_name"]
        })
    )?);

    // --- plan_belt_route ---
    tools.push(make_tool("plan_belt_route",
        "Plan a belt route between two positions. Returns belt segments with positions and directions. \
         Use this to calculate belt paths before placing them.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "from_x": {"type": "number", "description": "Start X position"},
                "from_y": {"type": "number", "description": "Start Y position"},
                "to_x": {"type": "number", "description": "End X position"},
                "to_y": {"type": "number", "description": "End Y position"},
                "belt_type": {"type": "string", "description": "Belt type: transport-belt, fast-transport-belt, express-transport-belt"}
            },
            "required": ["from_x", "from_y", "to_x", "to_y"]
        })
    )?);

    // --- plan_inserter_placement ---
    tools.push(make_tool("plan_inserter_placement",
        "Calculate where to place an inserter to connect two adjacent buildings. \
         Returns position and direction for the inserter.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "source_x": {"type": "number", "description": "Source building X"},
                "source_y": {"type": "number", "description": "Source building Y"},
                "target_x": {"type": "number", "description": "Target building X"},
                "target_y": {"type": "number", "description": "Target building Y"},
                "inserter_type": {"type": "string", "description": "Inserter type (inserter, fast-inserter, long-handed-inserter)"}
            },
            "required": ["source_x", "source_y", "target_x", "target_y"]
        })
    )?);

    // --- plan_multi_zone ---
    tools.push(make_tool("plan_multi_zone",
        "Plan a multi-zone factory layout for a target item. \
         Returns zones needed (mining, smelting, assembly) with dependencies.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "target_item": {"type": "string", "description": "Target item to plan zones for (e.g. 'logistic-science-pack')"}
            },
            "required": ["target_item"]
        })
    )?);

    // --- plan_green_science ---
    tools.push(make_tool("plan_green_science",
        "Generate a complete production plan for green science (logistic-science-pack). \
         Includes full chain: transport-belt, inserter, electronic-circuit, copper-cable, plates, ores.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "target_rate": {"type": "number", "description": "Target production rate in packs per second (default 0.5)"}
            },
            "required": []
        })
    )?);

    // --- recommend_research ---
    tools.push(make_tool("recommend_research",
        "Recommend which technologies to research based on production goals. \
         Returns prioritized list of technologies with reasons.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "goal": {"type": "string", "description": "Production goal to recommend research for (e.g. 'green-science', 'automation-science')"}
            },
            "required": ["goal"]
        })
    )?);

    // --- Zone management tools (Story 3-1) ---

    // --- create_zone ---
    tools.push(make_tool("create_zone",
        "Create a named zone for organizing buildings into logical production areas. \
         Zones help organize the factory into sections like smelting, assembly, science.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "id": {"type": "string", "description": "Unique zone ID (e.g. 'iron-smelting-1')"},
                "name": {"type": "string", "description": "Human-readable zone name (e.g. 'Iron Smelting')"},
                "purpose": {"type": "string", "description": "Zone purpose: smelting, assembly, science, logistics, power, mining"},
                "category": {"type": "string", "description": "Zone category (default: general)"},
                "center_x": {"type": "number", "description": "Center X position of the zone"},
                "center_y": {"type": "number", "description": "Center Y position of the zone"}
            },
            "required": ["id", "name", "purpose"]
        })
    )?);

    // --- assign_building_to_zone ---
    tools.push(make_tool("assign_building_to_zone",
        "Assign a building to a zone. Buildings can only belong to one zone at a time.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "building_id": {"type": "integer", "description": "ID of the building to assign"},
                "zone_id": {"type": "string", "description": "ID of the zone to assign the building to"}
            },
            "required": ["building_id", "zone_id"]
        })
    )?);

    // --- list_zones ---
    tools.push(make_tool("list_zones",
        "List all zones with their building counts and status.",
        serde_json::json!({"type": "object", "properties": {}, "required": []})
    )?);

    // --- get_zone_buildings ---
    tools.push(make_tool("get_zone_buildings",
        "Get all buildings in a specific zone with their details.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "zone_id": {"type": "string", "description": "ID of the zone to get buildings for"}
            },
            "required": ["zone_id"]
        })
    )?);

    // --- get_zone_info ---
    tools.push(make_tool("get_zone_info",
        "Get detailed information about a zone including bounds, building count, and status.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "zone_id": {"type": "string", "description": "ID of the zone to get info for"}
            },
            "required": ["zone_id"]
        })
    )?);

    // --- Graph analysis tools (Stories 3-2, 3-3, 4-4) ---

    // --- find_producers ---
    tools.push(make_tool("find_producers",
        "Find all buildings in the graph that produce a specific item. \
         Returns building IDs, types, recipes, and production rates.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "item_name": {"type": "string", "description": "Item name to find producers for (e.g. 'iron-plate')"},
                "zone": {"type": "string", "description": "Optional zone ID to filter by"}
            },
            "required": ["item_name"]
        })
    )?);

    // --- find_consumers ---
    tools.push(make_tool("find_consumers",
        "Find all buildings that consume a specific item. \
         Returns building IDs, types, recipes, and consumption rates.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "item_name": {"type": "string", "description": "Item name to find consumers for"},
                "zone": {"type": "string", "description": "Optional zone ID to filter by"}
            },
            "required": ["item_name"]
        })
    )?);

    // --- find_bottlenecks ---
    tools.push(make_tool("find_bottlenecks",
        "Find buildings with production issues: no-fuel, no-input, output-full, \
         no-power, or low efficiency. Returns actionable recommendations.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "zone": {"type": "string", "description": "Optional zone ID to filter bottleneck search"},
                "threshold": {"type": "number", "description": "Efficiency threshold below which buildings are flagged (default 0.5)"}
            },
            "required": []
        })
    )?);

    // --- goal_complete ---
    tools.push(make_tool("goal_complete",
        "Call this tool when the current goal has been fully achieved. \
         Provide a brief summary of what was accomplished. \
         The agent will stop making further API calls after this.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "summary": {"type": "string", "description": "Brief summary of what was accomplished for this goal"}
            },
            "required": ["summary"]
        })
    )?);

    Ok(tools)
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
