# Story 5-1: Integrate rs-graph-llm Multi-Agent Framework

## Overview
Set up rs-graph-llm library and create basic multi-agent infrastructure for the Factorio AI system.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 6-8 hours
**Depends On**: All Phase 1-4 (existing single-agent system)
**Blocks**: 5-2, 5-3, 5-4, 5-5, 5-6

---

## Description

Integrate the rs-graph-llm framework into the existing Rust agent server to support multi-agent workflows. This includes adding the dependency, setting up the basic infrastructure, and creating the foundation for agent-to-agent communication.

### Why This Matters
- Foundation for entire multi-agent system
- Enables specialized agent roles (Overseer, Planner, Critics, Executor)
- Provides workflow orchestration
- Handles message passing between agents
- Required before implementing individual agents

---

## Tasks

### Setup
- [ ] Add rs-graph-llm to Cargo.toml
- [ ] Update dependencies and resolve conflicts
- [ ] Review rs-graph-llm documentation
- [ ] Understand graph-based workflow patterns

### Infrastructure
- [ ] Create multi_agent module structure
- [ ] Set up basic agent trait/interface
- [ ] Implement message passing types
- [ ] Create workflow builder
- [ ] Add agent registry

### Configuration
- [ ] Design agent configuration structure
- [ ] Set up prompt loading from files
- [ ] Configure LLM client for multiple agents
- [ ] Add telemetry hooks for multi-agent

### Testing
- [ ] Create simple 2-agent test (sender → receiver)
- [ ] Test message serialization/deserialization
- [ ] Test workflow execution
- [ ] Verify rs-graph-llm integration works

---

## Acceptance Criteria

### Must Have
- ✅ rs-graph-llm dependency added and builds successfully
- ✅ Can create basic agents
- ✅ Agents can send/receive messages
- ✅ Basic workflow graph can be defined
- ✅ Workflow can execute end-to-end
- ✅ Integration works with existing ModClient and Neo4j

### Should Have
- ✅ Clean module structure for multi-agent code
- ✅ Type-safe message passing
- ✅ Agent configuration from files
- ✅ Telemetry integration

### Nice to Have
- ✅ Hot-reload prompts without recompiling
- ✅ Visual workflow graph debugging
- ✅ Agent performance metrics

---

## Success Criteria

**Functional**:
- rs-graph-llm integrates cleanly
- Basic agents can be created
- Messages pass between agents
- Workflows execute correctly

**Quality**:
- Clean separation from existing single-agent code
- Type-safe message handling
- Good error messages
- Well-organized module structure

**Performance**:
- Message passing overhead < 10ms
- Agent creation < 50ms
- No memory leaks
- Workflow execution is efficient

---

## Implementation Guide

### Cargo.toml

```toml
[dependencies]
# Existing dependencies...
tokio = { version = "1.35", features = ["full"] }
serde = { version = "1.0", features = ["derive"] }
serde_json = "1.0"
anyhow = "1.0"
neo4rs = "0.7"

# Add rs-graph-llm
rs-graph-llm = "0.1"  # Check for latest version
```

### Module Structure

```
agent_server/src/
├── multi_agent/
│   ├── mod.rs                 // Module definition
│   ├── agents/
│   │   ├── mod.rs
│   │   ├── overseer.rs        // Overseer agent (Story 5-3)
│   │   ├── planner.rs         // Planner agent (Story 5-4)
│   │   ├── critics/
│   │   │   ├── mod.rs
│   │   │   ├── efficiency.rs   // Efficiency critic
│   │   │   ├── logistics.rs    // Logistics critic
│   │   │   ├── root_cause.rs   // Root cause critic
│   │   │   └── visionary.rs    // Visionary critic
│   │   └── executor.rs        // Executor agent (Story 5-6)
│   ├── messages.rs            // Message types
│   ├── workflow.rs            // Workflow graph definition
│   ├── state.rs               // Shared state
│   └── tools.rs               // Tool registry
├── agent/                     // Existing single-agent (keep for now)
├── mod_client/                // Existing
├── graph/                     // Existing
└── main.rs
```

### Basic Message Types

`multi_agent/messages.rs`:
```rust
use serde::{Deserialize, Serialize};
use crate::types::{Goal, Plan, Position};

/// Base message structure
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AgentMessage {
    pub id: String,
    pub from: String,
    pub to: String,
    pub message_type: MessageType,
    pub timestamp: i64,
    pub payload: MessagePayload,
}

/// Message type enum
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(tag = "type", content = "data")]
pub enum MessageType {
    DelegateGoal,
    PlanProposal,
    CriticReview,
    AllReviews,
    OverseerDecision,
    ExecutePlan,
    ExecutionReport,
}

/// Message payload
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(untagged)]
pub enum MessagePayload {
    DelegateGoal {
        goal: Goal,
        context: serde_json::Value,
    },
    PlanProposal {
        plan: Plan,
        reasoning: String,
    },
    CriticReview {
        critic_id: String,
        vote: Vote,
        argument: String,
        concerns: Vec<String>,
        data_points: Vec<String>,
        alternative: Option<String>,
    },
    AllReviews {
        plan_id: String,
        reviews: Vec<CriticReview>,
    },
    OverseerDecision {
        decision: Decision,
        reasoning: String,
        feedback: Option<String>,
    },
    ExecutePlan {
        plan: Plan,
    },
    ExecutionReport {
        plan_id: String,
        status: ExecutionStatus,
        results: serde_json::Value,
    },
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum Vote {
    YAY,
    NAY,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum Decision {
    Approve,
    Reject { new_goal: String },
    Revise { feedback: String },
    Investigate { queries: Vec<String> },
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CriticReview {
    pub critic_id: String,
    pub vote: Vote,
    pub argument: String,
    pub concerns: Vec<String>,
    pub data_points: Vec<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub game_phase: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub future_task: Option<FutureTask>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub alternative: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FutureTask {
    pub description: String,
    pub reason: String,
    pub priority: String,
    pub trigger: String,
    pub estimated_cost: String,
}
```

### Shared State

`multi_agent/state.rs`:
```rust
use std::sync::Arc;
use tokio::sync::RwLock;
use neo4rs::Graph;
use crate::mod_client::ModClient;
use crate::types::{Goal, Plan};

/// Shared state accessible to all agents
#[derive(Clone)]
pub struct SharedState {
    // Current goal and plan
    pub current_goal: Arc<RwLock<Option<Goal>>>,
    pub current_plan: Arc<RwLock<Option<Plan>>>,
    pub critic_reviews: Arc<RwLock<Vec<CriticReview>>>,

    // External systems (shared references)
    pub mod_client: Arc<ModClient>,
    pub graph: Arc<Graph>,
    pub telemetry: Arc<TelemetryCollector>,

    // Cached game state (avoid redundant queries)
    pub game_state_cache: Arc<RwLock<GameStateCache>>,
}

impl SharedState {
    pub fn new(
        mod_client: Arc<ModClient>,
        graph: Arc<Graph>,
        telemetry: Arc<TelemetryCollector>,
    ) -> Self {
        Self {
            current_goal: Arc::new(RwLock::new(None)),
            current_plan: Arc::new(RwLock::new(None)),
            critic_reviews: Arc::new(RwLock::new(Vec::new())),
            mod_client,
            graph,
            telemetry,
            game_state_cache: Arc::new(RwLock::new(GameStateCache::new())),
        }
    }

    /// Set current goal
    pub async fn set_goal(&self, goal: Goal) {
        let mut current = self.current_goal.write().await;
        *current = Some(goal);
    }

    /// Get current goal
    pub async fn get_goal(&self) -> Option<Goal> {
        self.current_goal.read().await.clone()
    }

    /// Set current plan
    pub async fn set_plan(&self, plan: Plan) {
        let mut current = self.current_plan.write().await;
        *current = Some(plan);
    }

    /// Get current plan
    pub async fn get_plan(&self) -> Option<Plan> {
        self.current_plan.read().await.clone()
    }
}

#[derive(Debug, Clone)]
pub struct GameStateCache {
    pub player_info: Option<(PlayerInfo, i64)>,  // (data, timestamp)
    pub research_status: Option<(ResearchStatus, i64)>,
    // ... other cached data
}

impl GameStateCache {
    pub fn new() -> Self {
        Self {
            player_info: None,
            research_status: None,
        }
    }

    /// Check if cache is fresh (< 5 seconds old)
    pub fn is_fresh(&self, timestamp: i64, max_age_secs: i64) -> bool {
        let now = chrono::Utc::now().timestamp();
        now - timestamp < max_age_secs
    }
}
```

### Simple Agent Example

```rust
use rs_graph_llm::{Agent, AgentConfig};

/// Create a basic agent
pub fn create_test_agent(name: &str, prompt: &str) -> Agent {
    let config = AgentConfig {
        name: name.to_string(),
        model: "claude-sonnet-4.5".to_string(),
        system_prompt: prompt.to_string(),
        temperature: 1.0,
        max_tokens: 4096,
    };

    Agent::new(config)
}

/// Basic workflow test
#[tokio::test]
async fn test_basic_agent_communication() {
    // Create two agents
    let sender = create_test_agent("sender", "You send a greeting message.");
    let receiver = create_test_agent("receiver", "You receive and respond to greetings.");

    // Create simple workflow
    let workflow = WorkflowBuilder::new()
        .add_node("sender", sender)
        .add_node("receiver", receiver)
        .add_edge("sender", "receiver")
        .set_entry_point("sender")
        .build()
        .unwrap();

    // Execute
    let result = workflow.execute(json!({"action": "greet"})).await;

    assert!(result.is_ok());
}
```

---

## Testing

### Manual Test

```bash
# Add rs-graph-llm dependency
cd agent_server
cargo add rs-graph-llm

# Build with new dependency
cargo build

# Expected: Builds successfully
# ✅ PASS: Compiles without errors
```

### Integration Test

```rust
#[tokio::test]
async fn test_rs_graph_llm_integration() {
    // Verify we can create agents
    let agent = create_test_agent("test", "You are a test agent.");
    assert_eq!(agent.name(), "test");

    // Verify we can create workflows
    let workflow = WorkflowBuilder::new()
        .add_node("test", agent)
        .build();

    assert!(workflow.is_ok());
}

#[tokio::test]
async fn test_shared_state() {
    let mod_client = Arc::new(ModClient::connect().await.unwrap());
    let graph = Arc::new(create_test_graph().await);
    let telemetry = Arc::new(TelemetryCollector::new());

    let state = SharedState::new(mod_client, graph, telemetry);

    // Test goal management
    let goal = Goal {
        description: "Test goal".to_string(),
        success_criteria: json!({}),
    };

    state.set_goal(goal.clone()).await;
    let retrieved = state.get_goal().await;

    assert_eq!(retrieved.unwrap().description, "Test goal");
}
```

---

## Definition of Done

- [ ] rs-graph-llm dependency added to Cargo.toml
- [ ] Project builds successfully with new dependency
- [ ] Basic agent creation works
- [ ] Message types defined
- [ ] Shared state structure implemented
- [ ] Simple 2-agent workflow test passes
- [ ] Integration tests pass
- [ ] Documentation updated
- [ ] No breaking changes to existing Phase 1-4 code
- [ ] Code follows guidelines

---

## Notes

### rs-graph-llm Overview
- Graph-based agent workflow orchestration
- Built on top of Neo4j (we already use Neo4j!)
- Supports parallel agent execution
- Message passing between agents
- State management built-in

### Migration Strategy
- Keep existing single-agent code in `agent/` module
- Add new multi-agent code in `multi_agent/` module
- Both can coexist during transition
- Feature flag to switch between modes

### Backward Compatibility
- Don't break existing tool implementations
- ModClient remains unchanged
- Neo4j graph operations unchanged
- Can toggle between single-agent and multi-agent modes

### Future Considerations
- May want to unify single-agent and multi-agent later
- Could deprecate single-agent once multi-agent is stable
- For now, maintain both for safety

---

## References
- rs-graph-llm: https://github.com/a-agmon/rs-graph-llm
- `AGENT_PERSONAS.md` - Agent definitions
- `MULTI_AGENT_WORKFLOW.md` - Workflow specification
- `ARCHITECTURE.md` - System architecture
