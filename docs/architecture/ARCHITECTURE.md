# Factorio AI Agent - Technical Architecture

## Overview

This document defines the technical architecture, component boundaries, and communication patterns for the Factorio AI Agent.

---

## Technology Stack (Updated)

| Component | Technology | Purpose |
|-----------|------------|---------|
| **Game Mod** | Lua | Factorio's native scripting, direct game state access |
| **Agent Server** | Rust | Performance, safety, async capabilities |
| **Graph Orchestration** | [rs-graph-llm](https://github.com/a-agmon/rs-graph-llm) | LLM + Neo4j graph workflow management |
| **Graph Database** | Neo4j | Factory spatial/relational memory |
| **LLM** | Claude (Anthropic) | Reasoning and decision-making |
| **Communication** | HTTP/JSON | Mod ↔ Agent Server |

---

## Architecture Diagram

```
┌─────────────────────────────────────────────────┐
│            Factorio Game                        │
│  ┌───────────────────────────────────────────┐  │
│  │        Custom Mod (Lua)                   │  │
│  │  • Game State Query API                   │  │
│  │  • Action Execution API                   │  │
│  │  • Knowledge Query API                    │  │
│  │  • HTTP Server (lua-http or RCON)        │  │
│  └───────────────────┬───────────────────────┘  │
└────────────────────────┼──────────────────────────┘
                         │
                         │ HTTP/JSON
                         │ (localhost:8080)
                         │
┌────────────────────────▼──────────────────────────┐
│         Agent Server (Rust)                       │
│  ┌────────────────────────────────────────────┐  │
│  │  rs-graph-llm Integration                  │  │
│  │  • LLM Tool Registry                       │  │
│  │  • Tool Execution Router                   │  │
│  │  • Agent Loop Orchestration                │  │
│  └────────────────────────────────────────────┘  │
│                                                   │
│  ┌─────────────────┐    ┌────────────────────┐  │
│  │  Mod Client     │    │  Graph Tools       │  │
│  │  • HTTP client  │    │  • Query Neo4j     │  │
│  │  • Tool wrapper │    │  • Update graph    │  │
│  └─────────────────┘    │  • Analytics       │  │
│                         └──────────┬──────────┘  │
│  ┌─────────────────┐              │              │
│  │  Memory Manager │              │              │
│  │  • Goals/tasks  │              │              │
│  │  • History      │              │              │
│  └─────────────────┘              │              │
│                                   │              │
│  ┌─────────────────┐              │              │
│  │  LLM Client     │              │              │
│  │  • Claude API   │              │              │
│  │  • Prompts      │              │              │
│  └─────────────────┘              │              │
└───────────────────────────────────┼──────────────┘
                                    │
                                    │ Bolt Protocol
                                    │ (localhost:7687)
                                    │
┌───────────────────────────────────▼──────────────┐
│           Neo4j Graph Database                   │
│  • Factory structure (buildings, zones)          │
│  • Production relationships (feeds, produces)    │
│  • Spatial relationships (located_in, near)      │
└──────────────────────────────────────────────────┘
```

---

## Component Responsibilities

### 1. Factorio Mod (Lua)

**Purpose**: Bridge between game engine and agent server

**Responsibilities**:
- ✅ Query game state (player, entities, resources, research, etc.)
- ✅ Execute actions (move, mine, craft, place, etc.)
- ✅ Validate actions before execution
- ✅ Provide static knowledge (recipes, entity info, tech tree)
- ✅ Expose HTTP API for agent server
- ❌ NO decision-making
- ❌ NO graph database access
- ❌ NO LLM interaction

**API Endpoints**:
```
POST /query/{tool_name}      - Execute query tool (get_player_info, scan_area, etc.)
POST /action/{tool_name}     - Execute action tool (move_to, place_entity, etc.)
POST /validate/{tool_name}   - Execute validation tool (check_can_place, etc.)
POST /knowledge/{tool_name}  - Execute knowledge tool (get_recipe, etc.)
GET  /health                 - Health check
GET  /game_state             - Basic game state for initialization
```

**Tools Implemented in Mod** (32 tools):

**Query Tools (9)**:
- get_player_info
- scan_area
- get_entity_details
- find_nearest_resource
- get_power_stats
- get_production_stats
- get_research_status
- get_surface_info
- get_inventory

**Action Tools (13)**:
- move_to
- mine_entity
- craft_item
- place_entity
- rotate_entity
- insert_item
- take_item
- set_recipe
- start_research
- connect_wire
- disconnect_wire
- (future: more actions)

**Knowledge Tools (5)**:
- get_recipe
- get_entity_info
- list_available_recipes
- list_available_entities
- get_technology_info

**Validation Tools (4)**:
- check_can_place
- check_can_craft
- check_can_research
- check_path_exists

**Research Tools (6)** - from ../specifications/RESEARCH_TOOLS.md:
- list_all_technologies
- find_research_path
- get_technology_tree
- recommend_next_research
- get_unlock_dependencies
- get_science_pack_requirements

---

### 2. Agent Server (Rust)

**Purpose**: Orchestrate agent behavior, manage graph memory, integrate LLM

**Responsibilities**:
- ✅ LLM integration via rs-graph-llm
- ✅ Tool registry and routing (mod tools + graph tools)
- ✅ Neo4j graph database management
- ✅ Graph synchronization (keep graph in sync with game state)
- ✅ High-level reasoning and planning
- ✅ Memory management (goals, history, learned patterns)
- ✅ Agent loop orchestration
- ❌ NO direct game state access (must go through mod)

**Modules**:
```
factorio-agent/
├── src/
│   ├── main.rs                    # Entry point, server initialization
│   ├── agent/
│   │   ├── mod.rs                 # Agent loop orchestration
│   │   ├── llm_integration.rs     # rs-graph-llm setup and usage
│   │   └── tool_registry.rs       # Register all tools for LLM
│   ├── mod_client/
│   │   ├── mod.rs                 # HTTP client for Factorio mod
│   │   ├── query_tools.rs         # Wrapper for mod query tools
│   │   ├── action_tools.rs        # Wrapper for mod action tools
│   │   ├── knowledge_tools.rs     # Wrapper for mod knowledge tools
│   │   └── validation_tools.rs    # Wrapper for mod validation tools
│   ├── graph/
│   │   ├── mod.rs                 # Neo4j connection management
│   │   ├── sync.rs                # Sync game state → graph
│   │   ├── schema.rs              # Node/relationship definitions
│   │   ├── queries.rs             # Common Cypher queries
│   │   └── tools.rs               # Graph tools for LLM
│   ├── memory/
│   │   ├── mod.rs                 # Memory management
│   │   ├── goals.rs               # Goal tracking
│   │   ├── history.rs             # Action history
│   │   └── patterns.rs            # Learned patterns
│   ├── tools/
│   │   ├── mod.rs                 # Tool trait definitions
│   │   ├── graph_tools.rs         # Graph query tools
│   │   └── planning_tools.rs      # High-level planning tools
│   └── config.rs                  # Configuration
├── Cargo.toml
└── .env                           # API keys, connection strings
```

**Tools Implemented in Rust** (8+ tools):

**Graph Tools (7)**:
- trace_production_chain
- find_producers
- find_consumers
- get_zone_buildings
- find_bottlenecks
- get_building_relationships
- query_graph

**Planning Tools** (new, Rust-only):
- analyze_factory_efficiency - Overall factory performance analysis
- suggest_expansion - Where to expand production
- optimize_layout - Layout improvement suggestions
- plan_production_chain - Plan new production from scratch

---

### 3. rs-graph-llm Integration

**Purpose**: Manage LLM + Neo4j workflow

**How We Use It**:

```rust
use rs_graph_llm::{GraphLLM, Tool, ToolRegistry};

// Initialize rs-graph-llm
let graph_llm = GraphLLM::builder()
    .neo4j_uri("bolt://localhost:7687")
    .neo4j_user("neo4j")
    .neo4j_password("factorio")
    .llm_provider(ClaudeProvider::new(api_key))
    .build()?;

// Register tools from Factorio mod
let mod_client = FactorioModClient::new("http://localhost:8080");

// Query tools
graph_llm.register_tool(Tool::new(
    "get_player_info",
    "Get player position, inventory, and status",
    move |params| mod_client.query("get_player_info", params)
));

graph_llm.register_tool(Tool::new(
    "scan_area",
    "Scan for entities in radius",
    move |params| mod_client.query("scan_area", params)
));

// Action tools
graph_llm.register_tool(Tool::new(
    "place_entity",
    "Place a building at position",
    move |params| mod_client.action("place_entity", params)
));

// Graph tools (native Rust)
graph_llm.register_tool(Tool::new(
    "trace_production_chain",
    "Follow production chain from resources to target item",
    move |params| trace_production_chain_impl(&neo4j_client, params)
));

// Agent loop
let goal = "Create automated iron plate production";
loop {
    let response = graph_llm.chat(goal).await?;

    // rs-graph-llm handles:
    // - Calling tools (mod or graph)
    // - Updating graph based on actions
    // - Managing conversation context
    // - Executing Cypher queries

    if response.goal_achieved {
        break;
    }
}
```

**Benefits of rs-graph-llm**:
- ✅ Built-in Neo4j integration
- ✅ Tool registry and execution
- ✅ LLM conversation management
- ✅ Graph context injection
- ✅ Automatic graph updates
- ✅ Rust performance and safety

---

## Communication Patterns

### Mod → Agent Server
**Not used** - Mod is passive, agent server polls or drives actions

### Agent Server → Mod

**Protocol**: HTTP/JSON

**Request Format**:
```json
POST /action/place_entity
Content-Type: application/json

{
  "name": "stone-furnace",
  "position": {"x": 102.5, "y": 51.5},
  "direction": "north",
  "recipe": "iron-plate"
}
```

**Response Format**:
```json
{
  "success": true,
  "entity_id": 12347,
  "position": {"x": 102.5, "y": 51.5},
  "direction": "north"
}
```

**Error Format**:
```json
{
  "success": false,
  "error": "NoItemInInventory",
  "message": "Player does not have stone-furnace in inventory",
  "details": {
    "required": "stone-furnace",
    "available": 0
  }
}
```

### Agent Server ↔ Neo4j

**Protocol**: Bolt (Neo4j native)

**Connection**: Via rs-graph-llm or neo4j Rust driver

**Example Query**:
```rust
let query = "
    MATCH (b:Building)-[:PRODUCES]->(i:Item {name: $item_name})
    RETURN b.id, b.type, b.position
";

let result = graph_llm.query(query, params! {"item_name" => "iron-plate"}).await?;
```

### Agent Server ↔ Claude API

**Protocol**: HTTPS/JSON (via rs-graph-llm)

**Handled by**: rs-graph-llm library

---

## Tool Execution Flow

### Example: LLM wants to place a furnace

```
1. LLM (via rs-graph-llm): "I need to place a stone-furnace at (102, 51)"

2. rs-graph-llm: Identifies tool call: place_entity

3. Agent Server (Rust):
   - Receives tool call
   - Routes to mod_client.action("place_entity", params)

4. Mod Client (Rust):
   - Makes HTTP POST to http://localhost:8080/action/place_entity
   - Sends JSON params

5. Factorio Mod (Lua):
   - Receives HTTP request
   - Validates parameters
   - Executes game.player.build_from_cursor(...)
   - Returns result JSON

6. Mod Client (Rust):
   - Receives response
   - Parses JSON
   - Returns to rs-graph-llm

7. Agent Server (Rust):
   - Updates Neo4j graph with new building
   - Creates Building node, relationships

8. rs-graph-llm:
   - Injects result into LLM context
   - LLM continues reasoning

9. LLM: "Successfully placed furnace. Now I need to add fuel..."
```

### Example: LLM wants to find bottlenecks

```
1. LLM (via rs-graph-llm): "Show me production bottlenecks"

2. rs-graph-llm: Identifies tool call: find_bottlenecks

3. Agent Server (Rust):
   - Receives tool call
   - Routes to graph/tools.rs::find_bottlenecks()

4. Graph Tools (Rust):
   - Queries Neo4j for buildings with low efficiency
   - Analyzes input/output flows
   - Identifies starved or blocked buildings
   - Returns structured result

5. rs-graph-llm:
   - Injects result into LLM context

6. LLM: "I found 2 bottlenecks: Assembler #12348 lacks iron-plate input..."
```

---

## Graph Synchronization Strategy

**Challenge**: Keep Neo4j graph in sync with actual game state

**Approach**:

### Initial Sync (on agent start)
```rust
async fn initialize_factory_graph() {
    // 1. Scan entire explored area
    let scan_result = mod_client.query("scan_area", params! {
        "center": {"x": 0, "y": 0},
        "radius": 100
    }).await?;

    // 2. Create nodes for all entities
    for entity in scan_result.entities {
        create_building_node(&entity).await?;
    }

    // 3. Scan resource patches
    let resources = find_all_resources().await?;
    for resource in resources {
        create_resource_patch_node(&resource).await?;
    }

    // 4. Infer relationships from positions
    infer_production_flows().await?;
}
```

### Incremental Sync (during gameplay)
```rust
async fn on_entity_placed(entity_id: u64) {
    // 1. Query entity details from mod
    let entity = mod_client.query("get_entity_details", params! {
        "entity_id": entity_id
    }).await?;

    // 2. Create graph node
    create_building_node(&entity).await?;

    // 3. Detect connections (belts, inserters nearby)
    update_production_flows(entity_id).await?;

    // 4. Update zone if applicable
    assign_to_zone(entity_id).await?;
}

async fn on_entity_removed(entity_id: u64) {
    // Remove from graph
    delete_building_node(entity_id).await?;
}
```

### Periodic Validation
```rust
async fn validate_graph_consistency() {
    // Every 60 seconds, spot-check graph vs game
    let graph_buildings = get_all_building_nodes().await?;

    for building in graph_buildings.sample(10) {
        let game_entity = mod_client.query("get_entity_details", params! {
            "entity_id": building.id
        }).await?;

        if game_entity.is_none() {
            // Entity destroyed, remove from graph
            delete_building_node(building.id).await?;
        }
    }
}
```

---

## Deployment Architecture

### Development Setup

```
┌─────────────────────────────┐
│  Local Machine              │
│                             │
│  ┌───────────────────────┐  │
│  │  Factorio + Mod       │  │
│  │  :8080                │  │
│  └───────────────────────┘  │
│                             │
│  ┌───────────────────────┐  │
│  │  Agent Server (Rust)  │  │
│  │  cargo run            │  │
│  └───────────────────────┘  │
│                             │
│  ┌───────────────────────┐  │
│  │  Neo4j (Docker)       │  │
│  │  :7474, :7687         │  │
│  └───────────────────────┘  │
│                             │
│  All communicate via        │
│  localhost                  │
└─────────────────────────────┘
```

### Docker Compose Setup (Optional)

```yaml
version: '3.8'

services:
  neo4j:
    image: neo4j:latest
    ports:
      - "7474:7474"  # HTTP
      - "7687:7687"  # Bolt
    environment:
      - NEO4J_AUTH=neo4j/factorio
    volumes:
      - neo4j_data:/data

  agent-server:
    build: ./agent_server
    ports:
      - "3000:3000"  # Optional API
    environment:
      - MOD_API_URL=http://host.docker.internal:8080
      - NEO4J_URI=bolt://neo4j:7687
      - CLAUDE_API_KEY=${CLAUDE_API_KEY}
    depends_on:
      - neo4j

volumes:
  neo4j_data:
```

---

## Configuration

### Agent Server (.env)
```env
# Factorio Mod
MOD_API_URL=http://localhost:8080
MOD_API_TIMEOUT=30

# Neo4j
NEO4J_URI=bolt://localhost:7687
NEO4J_USER=neo4j
NEO4J_PASSWORD=factorio

# Claude API
CLAUDE_API_KEY=sk-ant-...
CLAUDE_MODEL=claude-sonnet-4-5-20250929

# Agent
AGENT_TICK_RATE=1.0  # seconds between agent loop iterations
LOG_LEVEL=info
```

### Factorio Mod (config.lua)
```lua
config = {
    http_port = 8080,
    enable_remote_control = true,
    max_scan_radius = 100,
    action_timeout = 30,
    log_all_requests = true
}
```

---

## Error Handling

### Mod API Errors

**Categories**:
- `InvalidParameters` - Bad request format
- `ActionFailed` - Game rejected action (blocked, no resources, etc.)
- `NotInReach` - Player can't reach target
- `NoPermission` - Action not allowed
- `GameError` - Factorio engine error

**Handling in Rust**:
```rust
match mod_client.action("place_entity", params).await {
    Ok(result) => {
        update_graph(result).await?;
        Ok(result)
    }
    Err(ModApiError::NotInReach { position }) => {
        // Try moving closer first
        mod_client.action("move_to", params! {"position": position}).await?;
        // Retry action
        mod_client.action("place_entity", params).await
    }
    Err(ModApiError::ActionFailed { reason }) => {
        // Report to LLM for replanning
        Err(reason)
    }
    Err(e) => Err(e)
}
```

### Graph Sync Errors

**Approach**: Graceful degradation
- If graph update fails, log but continue
- Periodic validation corrects drift
- Agent can function with stale graph (will be slower/less optimal)

---

## Performance Considerations

### Mod API Calls
- **Target**: < 50ms per call
- **Optimization**: Batch queries where possible (scan_area instead of multiple get_entity_details)
- **Caching**: Rust client caches static data (recipes, entity info)

### Graph Queries
- **Target**: < 100ms per query
- **Optimization**: Index frequently-queried properties (entity type, zone)
- **Caching**: Cache common queries (list of producers for iron-plate)

### Agent Loop
- **Target**: 1 decision per second
- **Optimization**:
  - LLM calls are slowest (1-3s) - minimize by good context
  - Parallel execution where possible
  - rs-graph-llm handles async efficiently

---

## Security Considerations

### Factorio Mod
- Only accept connections from localhost (default)
- No authentication (localhost only)
- Validate all inputs (prevent Lua injection)
- Rate limiting (prevent DOS)

### Agent Server
- Secure storage of API keys (.env, not committed)
- Neo4j credentials managed securely
- Read-only Cypher queries from LLM (prevent WRITE/DELETE)

---

## Testing Strategy

### Mod Testing
- Unit tests for individual tools (mock game state)
- Integration tests with test world
- Performance benchmarks

### Rust Testing
```rust
#[cfg(test)]
mod tests {
    #[tokio::test]
    async fn test_mod_client_connection() {
        let client = FactorioModClient::new("http://localhost:8080");
        let health = client.health_check().await;
        assert!(health.is_ok());
    }

    #[tokio::test]
    async fn test_place_entity() {
        let client = FactorioModClient::new("http://localhost:8080");
        let result = client.action("place_entity", params! {
            "name": "stone-furnace",
            "position": {"x": 0, "y": 0}
        }).await;
        assert!(result.is_ok());
    }

    #[tokio::test]
    async fn test_graph_sync() {
        // Test that placing entity updates graph
    }
}
```

### Integration Testing
- Full agent loop test (agent plays for 5 minutes)
- Graph consistency validation
- Memory usage monitoring

---

## Summary: Tool Location Quick Reference

| Tool Category | Count | Location | Access Method |
|---------------|-------|----------|---------------|
| Query Tools | 9 | Mod (Lua) | HTTP → Mod |
| Action Tools | 13 | Mod (Lua) | HTTP → Mod |
| Knowledge Tools | 5 | Mod (Lua) | HTTP → Mod |
| Validation Tools | 4 | Mod (Lua) | HTTP → Mod |
| Research Tools | 6 | Mod (Lua) | HTTP → Mod |
| Graph Tools | 7 | Rust | Neo4j direct |
| Planning Tools | 4+ | Rust | Rust functions |

**Total**: 37 mod tools, 11+ Rust tools

---

*This architecture provides clear boundaries, efficient communication, and leverages rs-graph-llm for LLM + graph orchestration.*
