# Agent Module

This module implements the core AI agent decision loop using the Grok API (xAI).

## Architecture

The agent consists of several key components:

### 1. Agent Core (`mod.rs`)

The main `Agent` struct manages:
- **Grok API Integration**: OpenAI-compatible API via `async-openai` crate with configurable base URL
- **Decision Loop**: Continuous execution of perception-decision-action cycles
- **State Management**: Running, Paused, Stopped states
- **Tool Execution**: Routing tool calls from Grok to ModClient
- **Metrics Collection**: Tracking performance and costs

### 2. Context Builder (`context.rs`)

Builds context strings for the LLM by:
- Adding system prompts
- Describing available tools
- Including current goal
- Fetching and formatting game state
- Managing token counts

### 3. Metrics Collector (`metrics.rs`)

Tracks agent performance:
- Decision duration
- Token usage (input/output)
- Cost estimation ($0.20/MTok input, $0.50/MTok output for Grok 4.1 Fast)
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
    "grok-4-1-fast-reasoning".to_string(),
    "https://api.x.ai/v1".to_string(),
    mod_client,
    graph_client,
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

1. **Build Context**: Fetch game state and format for the LLM
2. **Define Tools**: Register available tools with their schemas
3. **Call Grok API**: Send context and tools, get response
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
- `GROK_API_KEY`: xAI API key (required)
- `GROK_MODEL`: Model to use (default: grok-4-1-fast-reasoning)
- `GROK_API_BASE`: API base URL (default: https://api.x.ai/v1)
- `AGENT_TICK_RATE`: Decisions per second (default: 0.5 = 2s interval)

## Tool Registration

Tools are defined using the OpenAI-compatible chat completions format via `ChatCompletionTool`:

```rust
make_tool("tool_name",
    "What this tool does",
    serde_json::json!({
        "type": "object",
        "properties": {
            "param1": {"type": "string", "description": "A parameter"}
        },
        "required": ["param1"]
    })
)?
```

## Performance

Target metrics:
- **Decision duration**: 2-5 seconds per cycle
- **API latency**: 1-3 seconds
- **Tool execution**: < 200ms
- **Memory**: Constant (no leaks)

## Future Enhancements

- [ ] Tool result feedback to LLM
- [ ] Conversation branching for different goals
- [ ] Streaming responses for faster reactions
- [ ] Parallel tool execution
- [ ] Dynamic tool registration
- [ ] Goal decomposition and planning
