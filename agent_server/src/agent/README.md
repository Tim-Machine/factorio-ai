# Agent Module

This module implements the core AI agent decision loop using Claude API.

## Architecture

The agent consists of several key components:

### 1. Agent Core (`mod.rs`)

The main `Agent` struct manages:
- **Claude API Integration**: Direct integration with Anthropic SDK
- **Decision Loop**: Continuous execution of perception-decision-action cycles
- **State Management**: Running, Paused, Stopped states
- **Tool Execution**: Routing tool calls from Claude to ModClient
- **Metrics Collection**: Tracking performance and costs

### 2. Context Builder (`context.rs`)

Builds context strings for Claude by:
- Adding system prompts
- Describing available tools
- Including current goal
- Fetching and formatting game state
- Managing token counts

### 3. Metrics Collector (`metrics.rs`)

Tracks agent performance:
- Decision duration
- Token usage (input/output)
- Cost estimation ($3/MTok input, $15/MTok output for Sonnet 4.5)
- Success/failure rates
- Decisions per minute

## Usage

### Basic Setup

```rust
use factorio_agent::agent::Agent;
use std::sync::Arc;

// Create ModClient
let mod_client = ModClient::connect("localhost", 27015, "password").await?;
let mod_client = Arc::new(mod_client);

// Create Agent
let agent = Agent::new(
    "your-api-key".to_string(),
    "claude-sonnet-4-5-20250929".to_string(),
    mod_client,
    0.5, // tick_rate: 0.5 decisions per second = 2 second interval
)
.await?;

// Set goal
agent.set_goal("Check your current position".to_string()).await;

// Start agent loop (blocking)
agent.start().await?;
```

### Async Control

```rust
// Clone agent for control
let agent_for_control = agent.clone();

// Run agent in background
tokio::spawn(async move {
    agent.start().await.unwrap();
});

// Control from another task
agent_for_control.pause().await;
tokio::time::sleep(Duration::from_secs(5)).await;
agent_for_control.resume().await;

// Eventually stop
agent_for_control.stop().await;
```

### Metrics

```rust
// Get metrics summary
let summary = agent.get_metrics_summary().await;
println!("{}", summary);
```

## Decision Loop

Each decision cycle:

1. **Build Context**: Fetch game state and format for Claude
2. **Define Tools**: Register available tools with their schemas
3. **Call Claude API**: Send context and tools, get response
4. **Process Response**: Handle text responses and tool calls
5. **Execute Tools**: Route tool calls to ModClient
6. **Record Metrics**: Track performance and costs
7. **Sleep**: Wait based on tick_rate before next cycle

## Error Handling

The agent implements robust error recovery:
- API failures don't crash the loop
- Tool execution errors are logged but don't stop decisions
- Failed metrics are recorded for analysis
- 5-second backoff after errors

## Configuration

Environment variables:
- `CLAUDE_API_KEY`: Anthropic API key (required)
- `CLAUDE_MODEL`: Model to use (default: claude-sonnet-4-5-20250929)
- `AGENT_TICK_RATE`: Decisions per second (default: 0.5 = 2s interval)

## Tool Registration

Tools are defined using the Anthropic SDK format:

```rust
Tool {
    name: "tool_name".to_string(),
    description: "What this tool does".to_string(),
    input_schema: ToolInputSchema {
        schema_type: "object".to_string(),
        properties: Map::new(),  // Add parameters here
        required: Vec::new(),    // Required parameter names
        additional: Map::new(),
    },
}
```

## Performance

Target metrics:
- **Decision duration**: 2-5 seconds per cycle
- **API latency**: 1-3 seconds
- **Tool execution**: < 200ms
- **Memory**: Constant (no leaks)

## Future Enhancements

- [ ] Multi-turn conversations (keep message history)
- [ ] Tool result feedback to Claude
- [ ] Conversation branching for different goals
- [ ] Streaming responses for faster reactions
- [ ] Parallel tool execution
- [ ] Dynamic tool registration
- [ ] Goal decomposition and planning
