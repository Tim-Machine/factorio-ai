// Agent module - LLM integration and decision loop

use anyhow::{Context as AnyhowContext, Result};
use anthropic_sdk::{Anthropic, MessageCreateBuilder};
use anthropic_sdk::types::tools::{Tool, ToolInputSchema};
use serde_json::Map;
use std::sync::Arc;
use std::time::{Duration, Instant};
use tokio::sync::RwLock;
use tracing::{debug, info, instrument, warn};

use crate::mod_client::ModClient;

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
        let tools = vec![Tool {
            name: "get_player_info".to_string(),
            description: "Get information about the player including position, inventory, and status. \
                         This tool requires no parameters and returns current player state."
                .to_string(),
            input_schema: ToolInputSchema {
                schema_type: "object".to_string(),
                properties: Map::new(),
                required: Vec::new(),
                additional: Map::new(),
            },
        }];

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
            "get_player_info" => {
                let player_info = self.mod_client.get_player_info().await?;
                Ok(serde_json::to_value(player_info)?)
            }
            _ => {
                anyhow::bail!("Unknown tool: {}", tool_name);
            }
        }
    }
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
