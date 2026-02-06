# Story 1-7: Basic Agent Loop

## Overview
Implement the core agent decision loop using rs-graph-llm to orchestrate LLM reasoning and tool execution.

**Phase**: 1 - Foundation
**Estimated Effort**: 6-8 hours
**Depends On**: 1-1 (Project Setup), 1-2 (Neo4j), 1-5 (First Tool), 1-6 (RCON Client)
**Blocks**: All future development

---

## Description

Create the main agent loop that repeatedly queries the game state, asks the LLM for decisions, executes tools, and updates the graph. This is the "brain" of the AI agent.

### Why This Matters
- Core of the entire system
- Establishes the decision-making pattern
- Integrates all components (mod, LLM, graph)
- Foundation for all future goals and behaviors

---

## Tasks

- [ ] Set up rs-graph-llm integration
- [ ] Configure Claude API client
- [ ] Implement context building function
- [ ] Register tools with rs-graph-llm
- [ ] Implement decision loop
- [ ] Add goal tracking (simple for now)
- [ ] Add loop control (start/stop/pause)
- [ ] Implement basic error recovery
- [ ] Add metrics collection
- [ ] Test with simple goal ("Check player position")

---

## Acceptance Criteria

### Must Have
- ✅ Agent loop runs continuously
- ✅ Connects to Claude API successfully
- ✅ Builds context from game state
- ✅ LLM receives context and returns decisions
- ✅ Tools are registered and callable by LLM
- ✅ Tool results are returned to LLM
- ✅ Loop can be started and stopped
- ✅ Errors don't crash the loop (graceful handling)
- ✅ Logs each decision with structured data

### Should Have
- ✅ Configurable loop rate (1-5 seconds)
- ✅ Decision metrics (time, tokens, cost)
- ✅ Context summary function (manage token count)
- ✅ Pause/resume capability

### Nice to Have
- ✅ Web API to control agent (start/stop/pause)
- ✅ Real-time metrics endpoint
- ✅ Decision history saved to disk

---

## Success Criteria

**Functional**:
- Agent loop runs for 5 minutes without crashing
- LLM can call tools successfully
- Tool results inform next decisions
- Goal can be set and tracked

**Quality**:
- Clean separation of concerns
- Error recovery works (continues after tool failure)
- Logging is comprehensive but not verbose

**Performance**:
- 2-5 seconds per decision cycle
- LLM calls complete in 1-3 seconds
- Tool calls complete in < 200ms
- No memory leaks (constant memory usage)

---

## Implementation Guide

### Main Agent Module

`src/agent/mod.rs`:
```rust
use anyhow::{Result, Context};
use rs_graph_llm::GraphLLM;
use tracing::{info, debug, warn, instrument};
use std::time::Duration;

pub mod context;
pub mod metrics;

pub struct Agent {
    llm: GraphLLM,
    current_goal: Option<String>,
    running: bool,
}

impl Agent {
    pub async fn new(
        claude_api_key: String,
        neo4j_uri: String,
        neo4j_user: String,
        neo4j_password: String,
    ) -> Result<Self> {
        info!("Initializing agent...");

        // Create GraphLLM instance
        let llm = GraphLLM::builder()
            .claude_api_key(claude_api_key)
            .neo4j_uri(neo4j_uri)
            .neo4j_user(neo4j_user)
            .neo4j_password(neo4j_password)
            .build()
            .await
            .context("Failed to initialize GraphLLM")?;

        Ok(Self {
            llm,
            current_goal: None,
            running: false,
        })
    }

    pub fn set_goal(&mut self, goal: String) {
        info!("Setting goal: {}", goal);
        self.current_goal = Some(goal);
    }

    pub async fn start(&mut self) -> Result<()> {
        info!("Starting agent loop...");
        self.running = true;

        while self.running {
            if let Err(e) = self.decision_step().await {
                warn!("Decision step failed: {:?}", e);
                // Don't crash, continue loop
                tokio::time::sleep(Duration::from_secs(5)).await;
                continue;
            }

            tokio::time::sleep(Duration::from_secs(2)).await;
        }

        info!("Agent loop stopped");
        Ok(())
    }

    pub fn stop(&mut self) {
        info!("Stopping agent...");
        self.running = false;
    }

    #[instrument(skip(self))]
    async fn decision_step(&mut self) -> Result<()> {
        debug!("Starting decision step");

        // 1. Build context
        let context = self.build_context().await?;

        // 2. Get LLM decision
        let response = self.llm
            .chat(&context)
            .await
            .context("LLM call failed")?;

        debug!("LLM response received: {} tokens", response.tokens());

        // 3. Check if goal achieved
        if let Some(ref goal) = self.current_goal {
            if self.is_goal_achieved(&response).await? {
                info!("Goal achieved: {}", goal);
                self.current_goal = None;
            }
        }

        Ok(())
    }

    async fn build_context(&self) -> Result<String> {
        let mut context = String::new();

        // System prompt
        context.push_str("You are an AI agent playing Factorio.\n");
        context.push_str("You have tools to query game state and take actions.\n\n");

        // Current goal
        if let Some(ref goal) = self.current_goal {
            context.push_str(&format!("Current goal: {}\n\n", goal));
        } else {
            context.push_str("No active goal. Waiting for instructions.\n\n");
        }

        // Current state (from tools)
        context.push_str("What would you like to do?\n");

        Ok(context)
    }

    async fn is_goal_achieved(&self, _response: &str) -> Result<bool> {
        // TODO: Implement goal checking logic
        // For now, always false
        Ok(false)
    }
}
```

### Context Builder

`src/agent/context.rs`:
```rust
use anyhow::Result;
use crate::mod_client::ModClient;

pub async fn build_context(
    mod_client: &ModClient,
    current_goal: Option<&str>,
) -> Result<String> {
    let mut context = String::new();

    // System prompt
    context.push_str("You are an AI agent playing Factorio.\n\n");

    // Available tools
    context.push_str("Available tools:\n");
    context.push_str("- get_player_info(): Get your current position and inventory\n");
    context.push_str("- More tools coming soon...\n\n");

    // Current goal
    if let Some(goal) = current_goal {
        context.push_str(&format!("Current goal: {}\n\n", goal));
    }

    // Current state
    let player_info = mod_client.get_player_info().await?;
    context.push_str(&format!(
        "Current position: ({:.1}, {:.1})\n",
        player_info.position.x,
        player_info.position.y
    ));

    context.push_str(&format!("Inventory items: {}\n\n", player_info.inventory.main.len()));

    context.push_str("What should you do next?\n");

    Ok(context)
}
```

### Main Integration

```rust
// main.rs
use anyhow::Result;
use tracing::info;

mod agent;
mod mod_client;
mod graph;

#[tokio::main]
async fn main() -> Result<()> {
    // Initialize logging
    tracing_subscriber::fmt()
        .with_max_level(tracing::Level::INFO)
        .init();

    // Load config
    dotenv::dotenv().ok();

    let claude_api_key = std::env::var("CLAUDE_API_KEY")?;
    let neo4j_uri = std::env::var("NEO4J_URI")?;
    let neo4j_user = std::env::var("NEO4J_USER")?;
    let neo4j_password = std::env::var("NEO4J_PASSWORD")?;

    // Create agent
    let mut agent = agent::Agent::new(
        claude_api_key,
        neo4j_uri,
        neo4j_user,
        neo4j_password,
    ).await?;

    // Set initial goal
    agent.set_goal("Check your current position using get_player_info".to_string());

    // Start agent loop
    agent.start().await?;

    Ok(())
}
```

---

## Testing

### Manual Test

```bash
# 1. Ensure Factorio running with RCON
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio

# 2. Ensure Neo4j running
docker-compose up -d neo4j

# 3. Set API key
export CLAUDE_API_KEY=your-key-here

# 4. Run agent
cargo run

# Expected output:
# [INFO] Initializing agent...
# [INFO] Setting goal: Check your current position
# [INFO] Starting agent loop...
# [DEBUG] Starting decision step
# [DEBUG] LLM response received
# [INFO] Decision step complete
# (repeats every 2 seconds)

# ✅ PASS: Agent loop runs continuously

# 5. Check logs for LLM decisions
tail -f logs/factorio-agent.log

# Expected: See LLM reasoning, tool calls
# ✅ PASS: LLM is calling tools

# 6. Stop agent (Ctrl+C)
# Expected: Graceful shutdown
# ✅ PASS: Stops cleanly
```

### Integration Test

```rust
#[tokio::test]
async fn test_agent_loop_single_iteration() {
    dotenv::dotenv().ok();

    let mut agent = Agent::new(/* config */).await.unwrap();
    agent.set_goal("Get player position".to_string());

    // Run one decision step
    let result = agent.decision_step().await;

    assert!(result.is_ok(), "Decision step failed");
}

#[tokio::test]
async fn test_agent_with_timeout() {
    let mut agent = Agent::new(/* config */).await.unwrap();
    agent.set_goal("Test goal".to_string());

    // Run for 10 seconds
    tokio::select! {
        _ = agent.start() => {
            panic!("Agent shouldn't stop on its own");
        }
        _ = tokio::time::sleep(Duration::from_secs(10)) => {
            agent.stop();
            // Success - agent ran for 10 seconds
        }
    }
}
```

---

## Definition of Done

- [ ] Agent struct created
- [ ] rs-graph-llm integrated
- [ ] Claude API connection works
- [ ] Tool registration implemented
- [ ] Decision loop runs continuously
- [ ] Context building works
- [ ] LLM can call registered tools
- [ ] Error handling doesn't crash loop
- [ ] Logging is comprehensive
- [ ] Manual test passes (runs for 5 minutes)
- [ ] Integration tests pass
- [ ] Can start/stop agent programmatically
- [ ] Metrics collected (decisions/min, tokens, cost)

---

## Notes

### Claude API Key
Get from: https://console.anthropic.com/

### Loop Rate
Start with 2 seconds per decision:
- Gives LLM time to think
- Not too slow (responsive)
- Can adjust based on performance

### Goal System
For Phase 1, goals are simple strings. Phase 3+ will add structured goal trees and TODOs.

### Next Steps
After this story:
1. Phase 2: Add more tools (scan_area, move_to, place_entity)
2. Phase 2: Improve context building (add memory, recent actions)
3. Phase 3: Add graph synchronization
4. Phase 3: Add goal decomposition

---

## References
- `GOAL_LIFECYCLE.md` - Decision loop specification
- `.claude-rust.md` - Async patterns
- rs-graph-llm: https://github.com/a-agmon/rs-graph-llm
- Claude API: https://docs.anthropic.com/
