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
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::{Duration, Instant};
use tokio::sync::RwLock;
use tracing::{debug, info, instrument, warn};

use crate::execution::action_queue::{ActionPlan, PlanStatus};
use crate::execution::error_handler;
use crate::execution::plan_validator::PlanValidator;
use crate::execution::progress_reporter::ProgressReporter;
use crate::execution::queue_executor::QueueExecutor;
use crate::graph::GraphClient;
use crate::long_term_memory::{Mem0Client, MemoryMetadata, MemorySummaryBuilder};
use crate::memory::WorkingMemory;
use crate::mod_client::{
    ModClient, ScanAreaResult, Position, GuiQueueItem,
    MoveToParams, MineEntityParams, PlaceEntityParams, CraftItemParams,
    FindNearestResourceParams, CheckCanPlaceParams,
    InsertItemParams, TakeItemParams, GetInventoryParams, GetProductionStatsParams,
    SetRecipeParams, RotateEntityParams, StartResearchParams,
    ScanObstaclesParams, ClearObstaclesParams,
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

    // Phase 4.5: Action queue system
    queue_executor: Arc<QueueExecutor>,
    plan_validator: Arc<PlanValidator>,
    progress_reporter: Arc<RwLock<ProgressReporter>>,

    // Long-term memory (Mem0) - None if MEM0_ENABLED=false or unavailable
    mem0_client: Option<Arc<Mem0Client>>,

    /// Monotonic decision step counter for log correlation
    decision_step_count: Arc<AtomicU64>,

    /// Max tool-use rounds per decision step (from config)
    max_tool_rounds: usize,
    /// Whether to write full LLM request/response JSON to logs/ directory
    llm_debug_log: bool,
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
            queue_executor: Arc::clone(&self.queue_executor),
            plan_validator: Arc::clone(&self.plan_validator),
            progress_reporter: Arc::clone(&self.progress_reporter),
            mem0_client: self.mem0_client.as_ref().map(Arc::clone),
            decision_step_count: Arc::clone(&self.decision_step_count),
            max_tool_rounds: self.max_tool_rounds,
            llm_debug_log: self.llm_debug_log,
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
        mem0_client: Option<Arc<Mem0Client>>,
        tick_rate: f64,
        max_tool_rounds: usize,
        llm_debug_log: bool,
    ) -> Result<Self> {
        info!("Initializing agent...");

        let oai_config = OpenAIConfig::new()
            .with_api_key(&grok_api_key)
            .with_api_base(&grok_api_base);
        let client = Client::with_config(oai_config);

        info!("Grok API client configured (base: {})", grok_api_base);

        if mem0_client.is_some() {
            info!("Long-term memory (Mem0) enabled");
        } else {
            info!("Long-term memory (Mem0) disabled");
        }

        let system_prompt = context::build_system_prompt();

        // Phase 4.5: Initialize action queue system
        let queue_executor = Arc::new(QueueExecutor::new(Arc::clone(&mod_client)));
        let plan_validator = Arc::new(PlanValidator::new());
        let progress_reporter = Arc::new(RwLock::new(ProgressReporter::new()));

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
            queue_executor,
            plan_validator,
            progress_reporter,
            mem0_client,
            decision_step_count: Arc::new(AtomicU64::new(0)),
            max_tool_rounds,
            llm_debug_log,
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

        // Per-run cleanup of LLM debug logs
        if self.llm_debug_log {
            let logs_dir = std::path::Path::new("logs");
            if logs_dir.exists() {
                if let Ok(entries) = std::fs::read_dir(logs_dir) {
                    let mut removed = 0;
                    for entry in entries.flatten() {
                        let name = entry.file_name();
                        let name_str = name.to_string_lossy();
                        if name_str.starts_with("llm_step") && name_str.ends_with(".json") {
                            if std::fs::remove_file(entry.path()).is_ok() {
                                removed += 1;
                            }
                        }
                    }
                    if removed > 0 {
                        info!("Cleaned up {} previous LLM debug log files", removed);
                    }
                }
            } else {
                std::fs::create_dir_all(logs_dir).ok();
            }
            info!("LLM debug logging enabled — writing to logs/ directory");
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
        let step_num = self.decision_step_count.fetch_add(1, Ordering::Relaxed) + 1;
        info!("══════ Decision Step {} ══════", step_num);

        let mut metrics = DecisionMetrics::new();
        let mut total_input_tokens: usize = 0;
        let mut total_output_tokens: usize = 0;
        let mut tool_call_count: usize = 0;
        let mut round_count: usize = 0;

        // 1. Initialize conversation if empty (first step for this goal)
        {
            let history = self.conversation_history.read().await;
            if history.is_empty() {
                drop(history);
                let goal = self.current_goal.read().await.clone()
                    .unwrap_or_else(|| "Explore your surroundings.".to_string());

                // Search long-term memory for relevant past experience
                let memories = if let Some(mem0) = &self.mem0_client {
                    match mem0.search(&goal, mem0.search_limit()).await {
                        Ok(raw_memories) => {
                            // Use tick=0 for now (no recency decay) until game_tick is
                            // available on PlayerInfo. Recency decay activates once
                            // stored memories include game_tick metadata.
                            let ranked = mem0.budget_and_rank(raw_memories, 0);
                            if !ranked.is_empty() {
                                info!("Retrieved {} memories from long-term memory", ranked.len());
                            }
                            ranked
                        }
                        Err(e) => {
                            warn!("Failed to search long-term memory (non-fatal): {}", e);
                            Vec::new()
                        }
                    }
                } else {
                    Vec::new()
                };

                let initial_message = context::build_initial_user_message(
                    &self.mod_client, &goal, &memories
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
        let max_tool_rounds = self.max_tool_rounds;
        //print out converstion history for debugging
        {
            let history = self.conversation_history.read().await;
            // get last 2 message
            let last_message = history.last().unwrap().clone();
            info!("Last message: {:?}", last_message);
            drop(history);
        }       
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

            info!("Sending request to LLM API (round {})...", _round + 1);

            // Debug: write full request to file
            if self.llm_debug_log {
                let history = self.conversation_history.read().await;
                let log_data = serde_json::json!({
                    "step": step_num,
                    "round": _round + 1,
                    "model": &self.model,
                    "message_count": history.len(),
                    "messages": *history,
                });
                drop(history);
                let log_path = format!("logs/llm_step{}_round{}_request.json", step_num, _round + 1);
                if let Err(e) = std::fs::write(&log_path, serde_json::to_string_pretty(&log_data).unwrap_or_default()) {
                    debug!("Failed to write LLM debug log {}: {:?}", log_path, e);
                } else {
                    info!("LLM request logged to {}", log_path);
                }
            }

            let llm_start = std::time::Instant::now();
            let response = self.client
                .chat()
                .create(request)
                .await
                .context("Grok API call failed")?;
            let llm_elapsed = llm_start.elapsed();

            // Debug: write full response to file
            if self.llm_debug_log {
                let log_data = serde_json::json!({
                    "step": step_num,
                    "round": _round + 1,
                    "elapsed_ms": llm_elapsed.as_millis(),
                    "usage": &response.usage,
                    "choices": &response.choices,
                });
                let log_path = format!("logs/llm_step{}_round{}_response.json", step_num, _round + 1);
                if let Err(e) = std::fs::write(&log_path, serde_json::to_string_pretty(&log_data).unwrap_or_default()) {
                    debug!("Failed to write LLM debug log {}: {:?}", log_path, e);
                } else {
                    info!("LLM response logged to {}", log_path);
                }
            }

            // Track token usage across all rounds
            if let Some(usage) = &response.usage {
                total_input_tokens += usage.prompt_tokens as usize;
                total_output_tokens += usage.completion_tokens as usize;
                info!(
                    "LLM responded in {:.1}s | tokens: {} in / {} out | finish_reason: {:?}",
                    llm_elapsed.as_secs_f64(),
                    usage.prompt_tokens,
                    usage.completion_tokens,
                    response.choices.first().map(|c| &c.finish_reason),
                );
            } else {
                info!(
                    "LLM responded in {:.1}s | no usage data | finish_reason: {:?}",
                    llm_elapsed.as_secs_f64(),
                    response.choices.first().map(|c| &c.finish_reason),
                );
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
                info!("LLM finished with {:?} — ending decision step (no more tool calls)", choice.finish_reason);
                break;
            }

            // Extract tool calls and execute them
            let tool_calls = choice.message.tool_calls.clone().unwrap_or_default();
            round_count += 1;

            // Log round summary with tool names
            {
                let tool_names: Vec<String> = tool_calls.iter().filter_map(|tc| {
                    match tc {
                        ChatCompletionMessageToolCalls::Function(f) => Some(f.function.name.clone()),
                        _ => None,
                    }
                }).collect();
                info!("Round {}: LLM returned {} tool call(s): [{}]",
                    round_count,
                    tool_names.len(),
                    tool_names.join(", ")
                );
            }

            let mut tool_result_messages: Vec<ChatCompletionRequestMessage> = Vec::new();
            let mut batch_actions: Vec<(String, serde_json::Value)> = Vec::new();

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

                let param_summary = summarize_tool_params(tool_name, &tool_input);
                if param_summary.is_empty() {
                    info!("Executing tool: {} [id: {}]", tool_name, tool_id);
                } else {
                    info!("Executing tool: {} ({}) [id: {}]", tool_name, param_summary, tool_id);
                }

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

                    // Store goal outcome in long-term memory (fire-and-forget)
                    if let Some(mem0) = &self.mem0_client {
                        let goal_text = self.current_goal.read().await.clone()
                            .unwrap_or_default();
                        let rich_summary = MemorySummaryBuilder::new(&goal_text, summary)
                            .build();
                        let metadata = MemoryMetadata {
                            category: "goal_outcome".into(),
                            goal: goal_text,
                            ..Default::default()
                        };
                        let mem0 = Arc::clone(mem0);
                        tokio::spawn(async move {
                            if let Err(e) = mem0.add_text(&rich_summary, metadata).await {
                                tracing::warn!("Failed to store goal memory (non-fatal): {}", e);
                            } else {
                                tracing::info!("Stored goal outcome in long-term memory");
                            }
                        });
                    }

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

                // Execute regular tool with timing
                let tool_start = Instant::now();
                match self.execute_tool(tool_name, tool_input.clone()).await {
                    Ok(result) => {
                        let elapsed_ms = tool_start.elapsed().as_millis();
                        info!("Tool {} succeeded in {}ms: {}", tool_name, elapsed_ms, summarize_tool_result(tool_name, &result));
                        batch_actions.push((tool_name.to_string(), result.clone()));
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
                        let elapsed_ms = tool_start.elapsed().as_millis();
                        warn!("Tool {} failed in {}ms: {:?}", tool_name, elapsed_ms, e);
                        batch_actions.push((tool_name.to_string(), serde_json::json!({"error": e.to_string()})));
                        tool_result_messages.push(ChatCompletionRequestMessage::Tool(
                            ChatCompletionRequestToolMessageArgs::default()
                                .content(format!("Error: {}", e))
                                .tool_call_id(tool_id)
                                .build()?
                        ));
                    }
                }

            }

            // Record this round's actions as a batch for loop detection
            if !batch_actions.is_empty() {
                self.working_memory.write().await.record_action_batch(batch_actions);
            }

            // Loop detection: check at the LLM response batch level.
            // Each "batch" is one LLM response's tool calls, so parallel calls
            // (e.g., 3 find_nearest_resource in one response) count as one batch.
            let memory = self.working_memory.read().await;
            if let Some(stuck_tools) = memory.detect_loop(5) {
                drop(memory);
                warn!("Loop detected: [{}] repeated 5 responses in a row. Force-stopping.", stuck_tools);
                *self.goal_completed.write().await = true;
                self.stop().await;
            } else if let Some(stuck_tools) = memory.detect_loop(3) {
                drop(memory);
                warn!("Possible loop: [{}] repeated 3 responses in a row. Nudging LLM.", stuck_tools);
                tool_result_messages.push(ChatCompletionRequestMessage::User(
                    ChatCompletionRequestUserMessageArgs::default()
                        .content(format!(
                            "WARNING: You have called [{}] 3 responses in a row. \
                             If the goal is complete, call goal_complete now. \
                             If stuck, try a different approach.",
                            stuck_tools
                        ))
                        .build()?
                ));
            } else {
                drop(memory);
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
                let old_len = history.len();
                let keep_start = 2.min(history.len()); // system + initial user
                let keep_end = 20.min(history.len() - keep_start);
                let start_msgs: Vec<ChatCompletionRequestMessage> = history[..keep_start].to_vec();
                let end_msgs: Vec<ChatCompletionRequestMessage> = history[history.len() - keep_end..].to_vec();
                *history = start_msgs;
                history.extend(end_msgs);
                info!("Trimmed conversation history: {} -> {} messages", old_len, history.len());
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

        let history_len = self.conversation_history.read().await.len();
        info!(
            "Decision Step {} complete: {} rounds, {} tool calls in {:.1}s | {} tokens (${:.4}) | history: {} messages",
            step_num,
            round_count,
            metrics.tool_calls,
            metrics.decision_duration.as_secs_f64(),
            metrics.total_tokens,
            metrics.estimate_cost(),
            history_len,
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
                let params: FindNearestResourceParams = serde_json::from_value(input.clone())?;
                let result = self.mod_client.find_nearest_resource(params).await?;
                let result_value = serde_json::to_value(&result)?;

                // Store resource discovery in long-term memory (fire-and-forget)
                if let Some(mem0) = &self.mem0_client {
                    let found = result_value.get("found").and_then(|v| v.as_bool()).unwrap_or(false);
                    if found {
                        let resource_type = input.get("resource_type")
                            .and_then(|v| v.as_str()).unwrap_or("unknown");
                        let patch = result_value.get("patch").cloned().unwrap_or_default();
                        let px = patch.get("center_x").or_else(|| patch.get("x"))
                            .and_then(|v| v.as_f64());
                        let py = patch.get("center_y").or_else(|| patch.get("y"))
                            .and_then(|v| v.as_f64());
                        let amount = patch.get("total_amount").or_else(|| patch.get("amount"))
                            .and_then(|v| v.as_u64()).unwrap_or(0);

                        if let (Some(x), Some(y)) = (px, py) {
                            let text = format!(
                                "{} patch found at ({:.0}, {:.0}), ~{} total amount",
                                resource_type, x, y, amount
                            );
                            let metadata = MemoryMetadata {
                                category: "resource_location".into(),
                                position_x: Some(x),
                                position_y: Some(y),
                                ..Default::default()
                            };
                            let mem0 = Arc::clone(mem0);
                            tokio::spawn(async move {
                                if let Err(e) = mem0.add_text(&text, metadata).await {
                                    tracing::warn!("Failed to store resource memory (non-fatal): {}", e);
                                }
                            });
                        }
                    }
                }

                Ok(result_value)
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

            // Obstacle tools (Phase 4.5-9)
            "scan_obstacles" => {
                let params: ScanObstaclesParams = serde_json::from_value(input)?;
                let result = self.mod_client.scan_obstacles(params).await?;
                Ok(serde_json::to_value(result)?)
            }
            "clear_obstacles" => {
                let params: ClearObstaclesParams = serde_json::from_value(input)?;
                let result = self.mod_client.clear_obstacles(params).await?;
                Ok(serde_json::to_value(result)?)
            }

            // Phase 4.5: Batch action plan execution
            "submit_action_plan" => {
                self.handle_submit_action_plan(input).await
            }

            _ => {
                anyhow::bail!("Unknown tool: {}", tool_name);
            }
        };

        // Note: action recording is now done at batch level in decision_step()
        // via record_action_batch() for correct loop detection.
        result
    }

    /// Handle the submit_action_plan tool call (Phase 4.5)
    ///
    /// 1. Parse ActionPlan from the tool arguments
    /// 2. Validate the plan
    /// 3. If invalid: return validation errors as the tool result
    /// 4. If valid: execute all actions sequentially via QueueExecutor
    /// 5. Return success/failure report as the tool result
    async fn handle_submit_action_plan(
        &self,
        input: serde_json::Value,
    ) -> Result<serde_json::Value> {
        // 1. Parse the ActionPlan from the LLM's tool arguments
        let plan: ActionPlan = serde_json::from_value(input.clone())
            .map_err(|e| anyhow::anyhow!(
                "Failed to parse action plan: {}. Ensure the plan has 'description' (string) and 'actions' (array of objects with sequence, action, params, description).",
                e
            ))?;

        info!(
            "Received action plan: '{}' with {} actions",
            plan.description,
            plan.actions.len()
        );

        // Push plan to GUI action queue
        let gui_items: Vec<GuiQueueItem> = plan
            .actions
            .iter()
            .map(|a| GuiQueueItem {
                action: a.action.clone(),
                summary: a.description.clone(),
                status: "pending".to_string(),
                description: Some(format!("Step {}: {}", a.sequence + 1, a.description)),
            })
            .collect();
        if let Err(e) = self.mod_client.push_action_queue(&gui_items).await {
            debug!("Failed to push action queue to GUI (non-fatal): {:?}", e);
        }

        // 2. Validate the plan
        let validation_result = self.plan_validator.validate(&plan);

        if !validation_result.valid {
            warn!(
                "Plan validation failed with {} errors",
                validation_result.errors.len()
            );
            self.progress_reporter
                .write()
                .await
                .report_validation_failed(&plan.description, &validation_result);

            // Return validation errors so the LLM can fix the plan
            let error_report = validation_result.format_for_llm();
            return Ok(serde_json::json!({
                "status": "validation_failed",
                "error": error_report
            }));
        }

        // 3. Execute the plan
        info!("Plan validated, executing {} actions...", plan.actions.len());

        // Update GUI status
        let goal_text = self.current_goal.read().await.clone().unwrap_or_default();
        if let Err(e) = self
            .mod_client
            .push_status_update(
                "running",
                &format!("Executing plan: {}", plan.description),
                &goal_text,
            )
            .await
        {
            debug!("Failed to push plan execution status (non-fatal): {:?}", e);
        }

        let execution_result = self.queue_executor.execute_plan(&plan).await;

        // 4. Report and return result
        match execution_result.status {
            PlanStatus::Completed => {
                self.progress_reporter
                    .write()
                    .await
                    .report_success(&execution_result);

                // Push completion to GUI
                if let Err(e) = self
                    .mod_client
                    .push_decision_log(
                        &format!("Plan completed: {}", plan.description),
                        "success",
                        &format!(
                            "{} actions in {}ms",
                            execution_result.completed, execution_result.duration_ms
                        ),
                    )
                    .await
                {
                    debug!("Failed to push plan completion log (non-fatal): {:?}", e);
                }

                Ok(serde_json::json!({
                    "status": "completed",
                    "title": execution_result.title,
                    "completed": execution_result.completed,
                    "skipped_failures": execution_result.skipped_failures,
                    "duration_ms": execution_result.duration_ms
                }))
            }
            PlanStatus::Failed => {
                self.progress_reporter
                    .write()
                    .await
                    .report_execution_error(&execution_result);

                // Build rich error report for the LLM
                let error_report = error_handler::build_failure_report(&execution_result)
                    .unwrap_or_else(|| "Plan execution failed (no details available)".to_string());

                // Store plan failure in long-term memory (fire-and-forget)
                if let Some(mem0) = &self.mem0_client {
                    let text = format!(
                        "Plan '{}' failed after {}/{} actions. Error: {}",
                        execution_result.title,
                        execution_result.completed,
                        execution_result.total_actions,
                        error_report.chars().take(500).collect::<String>()
                    );
                    let goal_text = self.current_goal.read().await.clone()
                        .unwrap_or_default();
                    let metadata = MemoryMetadata {
                        category: "failure".into(),
                        goal: goal_text,
                        ..Default::default()
                    };
                    let mem0 = Arc::clone(mem0);
                    tokio::spawn(async move {
                        if let Err(e) = mem0.add_text(&text, metadata).await {
                            tracing::warn!("Failed to store failure memory (non-fatal): {}", e);
                        }
                    });
                }

                // Push failure to GUI
                if let Err(e) = self
                    .mod_client
                    .push_alert(
                        "warning",
                        &format!("Plan failed: {}", execution_result.title),
                        Some(&error_report),
                    )
                    .await
                {
                    debug!("Failed to push plan failure alert (non-fatal): {:?}", e);
                }

                Ok(serde_json::json!({
                    "status": "failed",
                    "error": error_report,
                    "completed": execution_result.completed,
                    "total": execution_result.total_actions,
                    "remaining_actions": execution_result.remaining_actions.len()
                }))
            }
            PlanStatus::ValidationFailed => {
                // Shouldn't happen (we validated above), but handle gracefully
                Ok(serde_json::json!({
                    "status": "validation_failed",
                    "error": "Plan failed validation during execution"
                }))
            }
        }
    }
}

// ============================================================================
// Log summarization helpers
// ============================================================================

/// Summarize tool parameters into a compact one-line string for logging.
/// NOTE: when adding new tools, add a match arm here for better log output.
/// Unknown tools fall back to truncated JSON.
fn summarize_tool_params(tool_name: &str, params: &serde_json::Value) -> String {
    let p = params;
    match tool_name {
        "find_nearest_resource" => {
            let resource = p.get("resource_type").and_then(|v| v.as_str()).unwrap_or("?");
            let max_dist = p.get("max_distance").and_then(|v| v.as_f64());
            match max_dist {
                Some(d) => format!("resource_type={}, max_distance={}", resource, d),
                None => format!("resource_type={}", resource),
            }
        }
        "move_to" => {
            if let Some(pos) = p.get("position") {
                let x = pos.get("x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let y = pos.get("y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                format!("pos=({:.0}, {:.0})", x, y)
            } else {
                let x = p.get("x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let y = p.get("y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                format!("pos=({:.0}, {:.0})", x, y)
            }
        }
        "place_entity" => {
            let name = p.get("name").and_then(|v| v.as_str()).unwrap_or("?");
            let pos_str = if let Some(pos) = p.get("position") {
                let x = pos.get("x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let y = pos.get("y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                format!("({:.0}, {:.0})", x, y)
            } else {
                "?".to_string()
            };
            let dir = p.get("direction").and_then(|v| v.as_str());
            match dir {
                Some(d) => format!("name={}, pos={}, dir={}", name, pos_str, d),
                None => format!("name={}, pos={}", name, pos_str),
            }
        }
        "mine_entity" => {
            if let Some(id) = p.get("entity_id").and_then(|v| v.as_u64()) {
                format!("entity_id={}", id)
            } else if let Some(pos) = p.get("position") {
                let x = pos.get("x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let y = pos.get("y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                format!("pos=({:.0}, {:.0})", x, y)
            } else {
                "?".to_string()
            }
        }
        "craft_item" => {
            let recipe = p.get("recipe").and_then(|v| v.as_str()).unwrap_or("?");
            let count = p.get("count").and_then(|v| v.as_u64()).unwrap_or(1);
            format!("recipe={}, count={}", recipe, count)
        }
        "insert_item" | "take_item" => {
            let eid = p.get("entity_id").and_then(|v| v.as_u64()).map(|v| v.to_string()).unwrap_or("?".to_string());
            let items_summary = if let Some(items) = p.get("items").and_then(|v| v.as_array()) {
                items.iter().map(|item| {
                    let name = item.get("name").and_then(|v| v.as_str()).unwrap_or("?");
                    let count = item.get("count").and_then(|v| v.as_u64()).unwrap_or(0);
                    format!("{} x{}", name, count)
                }).collect::<Vec<_>>().join(", ")
            } else {
                "?".to_string()
            };
            format!("entity_id={}, items=[{}]", eid, items_summary)
        }
        "get_inventory" => {
            let eid = p.get("entity_id").and_then(|v| v.as_u64()).map(|v| v.to_string()).unwrap_or("?".to_string());
            format!("entity_id={}", eid)
        }
        "set_recipe" => {
            let eid = p.get("entity_id").and_then(|v| v.as_u64()).map(|v| v.to_string()).unwrap_or("?".to_string());
            let recipe = p.get("recipe").and_then(|v| v.as_str()).unwrap_or("?");
            format!("entity_id={}, recipe={}", eid, recipe)
        }
        "rotate_entity" => {
            let eid = p.get("entity_id").and_then(|v| v.as_u64()).map(|v| v.to_string()).unwrap_or("?".to_string());
            let dir = p.get("direction").and_then(|v| v.as_str()).unwrap_or("?");
            format!("entity_id={}, dir={}", eid, dir)
        }
        "check_can_place" => {
            let name = p.get("entity_name").and_then(|v| v.as_str()).unwrap_or("?");
            let pos_str = if let Some(pos) = p.get("position") {
                let x = pos.get("x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let y = pos.get("y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                format!("({:.0}, {:.0})", x, y)
            } else {
                "?".to_string()
            };
            format!("entity={}, pos={}", name, pos_str)
        }
        "scan_area" => {
            let radius = p.get("radius").and_then(|v| v.as_f64());
            match radius {
                Some(r) => format!("radius={:.0}", r),
                None => "defaults".to_string(),
            }
        }
        "scan_obstacles" | "clear_obstacles" => {
            let center_str = if let Some(c) = p.get("center") {
                let x = c.get("x").and_then(|v| v.as_f64()).unwrap_or(0.0);
                let y = c.get("y").and_then(|v| v.as_f64()).unwrap_or(0.0);
                format!("center=({:.0}, {:.0})", x, y)
            } else {
                "center=player".to_string()
            };
            let radius = p.get("radius").and_then(|v| v.as_f64());
            match radius {
                Some(r) => format!("{}, radius={:.0}", center_str, r),
                None => center_str,
            }
        }
        "start_research" => {
            let tech = p.get("technology").and_then(|v| v.as_str()).unwrap_or("?");
            format!("technology={}", tech)
        }
        "get_recipe" => {
            let name = p.get("recipe_name").and_then(|v| v.as_str()).unwrap_or("?");
            format!("recipe_name={}", name)
        }
        "get_technology_info" => {
            let name = p.get("technology_name").and_then(|v| v.as_str()).unwrap_or("?");
            format!("technology_name={}", name)
        }
        "get_production_stats" => {
            let name = p.get("item_name").and_then(|v| v.as_str()).unwrap_or("?");
            format!("item_name={}", name)
        }
        "get_player_info" | "get_research_status" | "goal_complete" => {
            String::new()
        }
        _ => {
            // Fallback: truncated JSON
            let s = params.to_string();
            if s.len() > 120 {
                format!("{}...", &s[..120])
            } else {
                s
            }
        }
    }
}

/// Summarize tool result into a compact one-line string for logging.
/// NOTE: when adding new tools, add a match arm here for better log output.
/// Unknown tools fall back to truncated JSON.
fn summarize_tool_result(tool_name: &str, result: &serde_json::Value) -> String {
    let r = result;
    match tool_name {
        "find_nearest_resource" => {
            let found = r.get("found").and_then(|v| v.as_bool()).unwrap_or(false);
            if found {
                let dist = r.get("patch")
                    .and_then(|p| p.get("distance"))
                    .and_then(|v| v.as_f64())
                    .map(|d| format!(", distance={:.1}", d))
                    .unwrap_or_default();
                format!("found=true{}", dist)
            } else {
                "found=false".to_string()
            }
        }
        "place_entity" => {
            let eid = r.get("entity_id").and_then(|v| v.as_u64());
            let name = r.get("name").and_then(|v| v.as_str()).unwrap_or("?");
            match eid {
                Some(id) => format!("entity_id={}, name={}", id, name),
                None => format!("name={}", name),
            }
        }
        "mine_entity" => {
            let mined = r.get("entity_mined").and_then(|v| v.as_str()).unwrap_or("?");
            let items = r.get("items_received").and_then(|v| v.as_array())
                .map(|arr| arr.iter().map(|item| {
                    let name = item.get("name").and_then(|v| v.as_str()).unwrap_or("?");
                    let count = item.get("count").and_then(|v| v.as_u64()).unwrap_or(0);
                    format!("{} x{}", name, count)
                }).collect::<Vec<_>>().join(", "))
                .unwrap_or_default();
            format!("mined={}, items=[{}]", mined, items)
        }
        "move_to" => {
            let status = r.get("status").and_then(|v| v.as_str()).unwrap_or("?");
            let dist = r.get("distance_traveled").and_then(|v| v.as_f64()).unwrap_or(0.0);
            format!("status={}, distance={:.1}", status, dist)
        }
        "craft_item" => {
            let recipe = r.get("recipe").and_then(|v| v.as_str()).unwrap_or("?");
            let queued = r.get("count_queued").and_then(|v| v.as_u64()).unwrap_or(0);
            let can = r.get("can_craft").and_then(|v| v.as_bool()).unwrap_or(false);
            format!("recipe={}, queued={}, can_craft={}", recipe, queued, can)
        }
        "insert_item" | "take_item" => {
            let items = r.get("items_inserted")
                .or_else(|| r.get("items_taken"))
                .and_then(|v| v.as_array())
                .map(|arr| arr.iter().map(|item| {
                    let name = item.get("name").and_then(|v| v.as_str()).unwrap_or("?");
                    let count = item.get("count").and_then(|v| v.as_u64()).unwrap_or(0);
                    format!("{} x{}", name, count)
                }).collect::<Vec<_>>().join(", "))
                .unwrap_or_default();
            format!("[{}]", items)
        }
        "scan_area" => {
            let entity_count = r.get("entities").and_then(|v| v.as_array()).map(|a| a.len()).unwrap_or(0);
            let total = r.get("area_scanned")
                .and_then(|a| a.get("total_in_area"))
                .and_then(|v| v.as_u64())
                .unwrap_or(entity_count as u64);
            let capped = r.get("area_scanned")
                .and_then(|a| a.get("capped"))
                .and_then(|v| v.as_bool())
                .unwrap_or(false);
            if capped {
                format!("entities={} (capped, {} total in area)", entity_count, total)
            } else {
                format!("entities={}", entity_count)
            }
        }
        "scan_obstacles" => {
            let total = r.get("total").and_then(|v| v.as_u64()).unwrap_or(0);
            let counts = r.get("counts");
            let trees = counts.and_then(|c| c.get("trees")).and_then(|v| v.as_u64()).unwrap_or(0);
            let rocks = counts.and_then(|c| c.get("rocks")).and_then(|v| v.as_u64()).unwrap_or(0);
            let cliffs = counts.and_then(|c| c.get("cliffs")).and_then(|v| v.as_u64()).unwrap_or(0);
            format!("total={}, trees={}, rocks={}, cliffs={}", total, trees, rocks, cliffs)
        }
        "clear_obstacles" => {
            let counts = r.get("counts");
            let cleared = counts.and_then(|c| c.get("cleared")).and_then(|v| v.as_u64()).unwrap_or(0);
            let failed = counts.and_then(|c| c.get("failed")).and_then(|v| v.as_u64()).unwrap_or(0);
            let skipped = counts.and_then(|c| c.get("skipped")).and_then(|v| v.as_u64()).unwrap_or(0);
            format!("cleared={}, failed={}, skipped={}", cleared, failed, skipped)
        }
        "check_can_place" => {
            let can = r.get("can_place").and_then(|v| v.as_bool()).unwrap_or(false);
            let reason = r.get("reason").and_then(|v| v.as_str());
            match reason {
                Some(msg) => format!("can_place={}, reason={}", can, msg),
                None => format!("can_place={}", can),
            }
        }
        "get_player_info" => {
            let pos = r.get("position");
            let x = pos.and_then(|p| p.get("x")).and_then(|v| v.as_f64()).unwrap_or(0.0);
            let y = pos.and_then(|p| p.get("y")).and_then(|v| v.as_f64()).unwrap_or(0.0);
            format!("pos=({:.0}, {:.0})", x, y)
        }
        _ => {
            // Fallback: truncated JSON
            let s = result.to_string();
            if s.len() > 120 {
                format!("{}...", &s[..120])
            } else {
                s
            }
        }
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
         Returns up to 200 entities within radius, prioritizing player buildings > resources > natural terrain. \
         Use filters to narrow results. If the area has more than 200 entities, lower-priority items (trees, rocks) are trimmed first.",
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
                    "description": "Scan radius in tiles (max 50, default 30). Use smaller radius for denser areas."
                },
                "filters": {
                    "type": "object",
                    "description": "Optional filters for entity type, name, or force. Use filters when you only need specific entity types.",
                    "properties": {
                        "type": {"type": "array", "items": {"type": "string"}, "description": "Entity types to include (e.g. resource, mining-drill, furnace)"},
                        "name": {"type": "array", "items": {"type": "string"}, "description": "Entity names to include (e.g. iron-ore, burner-mining-drill)"},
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

    // --- scan_obstacles (Phase 4.5-9) ---
    tools.push(make_tool("scan_obstacles",
        "Scan an area for obstacles (trees, rocks, cliffs). Returns a list of obstacles with \
         positions and whether they can be removed. Use before placing buildings in new areas \
         or after a placement failure due to obstructions.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "center": {
                    "type": "object",
                    "description": "Center position to scan around (defaults to player position)",
                    "properties": {
                        "x": {"type": "number"},
                        "y": {"type": "number"}
                    },
                    "required": ["x", "y"]
                },
                "radius": {"type": "number", "description": "Scan radius in tiles (default 30, max 100)"}
            },
            "required": []
        })
    )?);

    // --- clear_obstacles (Phase 4.5-9) ---
    tools.push(make_tool("clear_obstacles",
        "Clear all removable obstacles (trees, rocks) in an area. Mines them automatically \
         and collects resources. Cliffs cannot be removed and will be reported as skipped. \
         Good as a non-critical step in action plans before building.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "center": {
                    "type": "object",
                    "description": "Center position to clear around (defaults to player position)",
                    "properties": {
                        "x": {"type": "number"},
                        "y": {"type": "number"}
                    },
                    "required": ["x", "y"]
                },
                "radius": {"type": "number", "description": "Clear radius in tiles (default 30, max 100)"}
            },
            "required": []
        })
    )?);

    // --- submit_action_plan (Phase 4.5) ---
    tools.push(make_tool("submit_action_plan",
        "Submit a multi-step action plan for batch execution. All actions execute sequentially \
         without further LLM calls. Use for known sequences of 3+ actions like setting up mining, \
         building production chains, or placing multiple buildings. Returns success/failure report.",
        serde_json::json!({
            "type": "object",
            "properties": {
                "description": {
                    "type": "string",
                    "description": "High-level description of what this plan accomplishes"
                },
                "actions": {
                    "type": "array",
                    "description": "Ordered sequence of actions to execute",
                    "items": {
                        "type": "object",
                        "properties": {
                            "sequence": {
                                "type": "integer",
                                "description": "Position in sequence (0-indexed, must be sequential)"
                            },
                            "action": {
                                "type": "string",
                                "description": "Tool name to call (move_to, place_entity, mine_entity, craft_item, insert_item, take_item, scan_area, set_recipe, rotate_entity, start_research)"
                            },
                            "params": {
                                "type": "object",
                                "description": "Parameters for the tool call (same format as calling the tool directly)"
                            },
                            "description": {
                                "type": "string",
                                "description": "Human-readable description of what this step does"
                            },
                            "critical": {
                                "type": "boolean",
                                "description": "If true (default), abort entire plan on failure. If false, log warning and continue."
                            }
                        },
                        "required": ["sequence", "action", "params", "description"]
                    }
                }
            },
            "required": ["description", "actions"]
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
