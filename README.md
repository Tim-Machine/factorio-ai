# Factorio AI Agent

An autonomous AI agent that learns to play Factorio from scratch using Large Language Models (LLMs), graph databases, and modern AI techniques.

---

## 🎯 What Is This?

An AI agent that can:
- **Play Factorio autonomously** from a fresh start
- **Build and optimize factories** (smelting, assembly, science production)
- **Learn from experience** (remember patterns, avoid past mistakes)
- **Achieve complex goals** incrementally (iron plates → green science → rocket launch)
- **Adapt to problems** (bottlenecks, resource depletion, power issues)

**Not a bot that follows rules** - this agent *reasons* about what to do next using an LLM, maintains memory of its factory in a graph database, and learns patterns over time.

---

## 📚 Documentation Map

All documentation is in this directory. **Start here, then dive deeper as needed.**

### Core Architecture Documents

| Document | Purpose | Read When |
|----------|---------|-----------|
| **[PRODUCT_OVERVIEW.md](docs/architecture/PRODUCT_OVERVIEW.md)** | Vision, architecture, roadmap | First! Big picture understanding |
| **[ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md)** | Technical architecture, Rust + Neo4j design | Understanding how components interact |
| **[AI_CONTROL_MODES.md](docs/architecture/AI_CONTROL_MODES.md)** | How AI controls the game (player vs NPC vs god mode) | Understanding game integration |

### Component Specifications

| Document | Purpose | Read When |
|----------|---------|-----------|
| **[TOOL_SPECIFICATION.md](docs/specifications/TOOL_SPECIFICATION.md)** | All 40+ tools (query, action, knowledge, validation) | Implementing tools or understanding capabilities |
| **[RESEARCH_TOOLS.md](docs/specifications/RESEARCH_TOOLS.md)** | Technology/research planning tools (6 additional tools) | Working on tech tree features |
| **[NEO4J_SCHEMA.md](docs/specifications/NEO4J_SCHEMA.md)** | Complete graph database schema (nodes, relationships, queries) | Setting up Neo4j or querying graph |

### Operational Details

| Document | Purpose | Read When |
|----------|---------|-----------|
| **[GOAL_LIFECYCLE.md](docs/operations/GOAL_LIFECYCLE.md)** | How goals are achieved (planning → execution → monitoring) | Understanding agent decision-making |
| **[TODOS_AND_MEMORY.md](docs/operations/TODOS_AND_MEMORY.md)** | Task management and memory systems (short-term, long-term, semantic) | Implementing memory or TODO tracking |
| **[MONITORING_AND_EVALS.md](docs/operations/MONITORING_AND_EVALS.md)** | Debugging, visualization, testing, evaluation framework | Testing, debugging, or measuring performance |

### Reading Order

**For Understanding the Project**:
1. This README (you are here!)
2. [PRODUCT_OVERVIEW.md](docs/architecture/PRODUCT_OVERVIEW.md) - Vision and high-level design
3. [GOAL_LIFECYCLE.md](docs/operations/GOAL_LIFECYCLE.md) - How the AI actually operates
4. [ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md) - Technical implementation details

**For Implementation**:
1. [ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md) - Component boundaries
2. [TOOL_SPECIFICATION.md](docs/specifications/TOOL_SPECIFICATION.md) - What tools to build
3. [NEO4J_SCHEMA.md](docs/specifications/NEO4J_SCHEMA.md) - Database structure
4. [AI_CONTROL_MODES.md](docs/architecture/AI_CONTROL_MODES.md) - Game integration approach

**For Testing/Debugging**:
1. [MONITORING_AND_EVALS.md](docs/operations/MONITORING_AND_EVALS.md) - Visualization and testing
2. [GOAL_LIFECYCLE.md](docs/operations/GOAL_LIFECYCLE.md) - Understanding decision flow

---

## 🏗️ High-Level Architecture

### The Three Main Components

```
┌─────────────────────────────┐
│   Factorio Game + Mod       │  ← Lua mod provides game interface
│   (Lua scripting)            │
└──────────────┬──────────────┘
               │ HTTP/JSON
               │
┌──────────────▼──────────────┐
│   Agent Server              │  ← Rust server orchestrates everything
│   (Rust + rs-graph-llm)     │
└──────────────┬──────────────┘
               │ Bolt Protocol
               │
┌──────────────▼──────────────┐
│   Neo4j Graph Database      │  ← Stores factory structure as graph
└─────────────────────────────┘
```

### How It Works

1. **Factorio Mod** exposes 40+ tools via HTTP API:
   - Query tools (get player info, scan area, find resources)
   - Action tools (move, mine, place buildings, craft)
   - Knowledge tools (recipes, entity info, tech tree)
   - Validation tools (can I place this here?)

2. **Agent Server** (Rust) runs the AI brain:
   - Maintains working memory (current goal, active tasks)
   - Calls Claude API (LLM) for reasoning and decisions
   - Routes tool calls to mod or graph database
   - Updates Neo4j graph with factory state
   - Stores learned patterns in vector database

3. **Neo4j Graph** stores factory structure:
   - Nodes: Buildings, ResourcePatches, Zones, Items, Recipes
   - Relationships: PRODUCES, CONSUMES, FEEDS_INTO, LOCATED_IN
   - Enables queries like "trace production chain" or "find bottlenecks"

---

## 🧠 Core Concepts

### Goal Hierarchy (4 Levels)

Goals break down into smaller goals recursively:

```
Strategic Goal: "Launch rocket" (hours)
  ├─ Tactical Goal: "Automate green science" (minutes)
  │   ├─ Operational Goal: "Build iron smelting zone" (seconds-minutes)
  │   │   └─ Action: place_entity("stone-furnace", x, y) (immediate)
  │   └─ Operational Goal: "Build gear production"
  └─ Tactical Goal: "Automate red science"
```

**Key insight**: AI works at appropriate abstraction level. Strategic reasoning uses high-level concepts. Action execution is concrete and precise.

---

### The Decision Loop

The agent runs this loop every 1-5 seconds:

```rust
loop {
    // 1. Gather context (200ms)
    let state = get_game_state().await?;  // Position, inventory, etc.
    let todos = get_active_todos().await?; // What needs doing
    let memories = retrieve_relevant_memories().await?; // Past learnings

    // 2. LLM reasoning (1-3s)
    let context = build_llm_context(state, todos, memories);
    let decision = llm.decide(context).await?;  // What to do next

    // 3. Execute (varies)
    execute_decision(decision).await?;  // May call multiple tools

    // 4. Update state (100ms)
    update_graph(result).await?;  // Update Neo4j
    update_todos(result).await?;  // Mark tasks complete

    // 5. Check progress (50ms)
    if goal_achieved() {
        celebrate_and_set_next_goal().await?;
    }

    sleep(2s);
}
```

---

### Memory System (5 Types)

The agent has multiple memory systems:

1. **Working Memory** (in-memory, current session)
   - Current goal, active TODOs, recent actions
   - Loaded into LLM context each loop

2. **Episodic Memory** (SQLite, session history)
   - Complete timeline of decisions and actions
   - Used for replay and analysis

3. **Semantic Memory** (Vector DB, learned patterns)
   - "1 miner feeds 2 furnaces efficiently"
   - Retrieved via semantic search (RAG)

4. **Structural Memory** (Neo4j, factory state)
   - Buildings, production chains, zones
   - Persistent and queryable

5. **Procedural Memory** (static, game knowledge)
   - Recipes, entity properties, tech tree
   - Cached from game data

**Key insight**: Different memory types for different purposes. Short-term for execution, long-term for learning.

---

### Graph-Based Factory Memory

The factory is represented as a graph in Neo4j:

```
(Iron Ore Patch) -[SUPPLIES]→ (Zone: Iron Smelting)
       ↓
(Miner) -[MINES_FROM]→ (Iron Ore Patch)
   ↓
(Miner) -[FEEDS_INTO]→ (Furnace) -[PRODUCES]→ (Item: Iron Plate)
   ↓                       ↓
[LOCATED_IN]         [LOCATED_IN]
   ↓                       ↓
(Zone: Iron Smelting) ← ← ←
```

**Benefits**:
- Query production chains: "What makes iron plates?"
- Find bottlenecks: "Which buildings are starved for input?"
- Trace dependencies: "What does green science require?"
- Understand spatial layout: "What's in this zone?"

---

## 🚀 Quick Start

### Prerequisites

- **Factorio** (Steam version recommended) - [factorio.com](https://factorio.com)
- **Rust 1.70+** - Install via [rustup.rs](https://rustup.rs)
- **Docker** - For Neo4j database - [docker.com](https://docker.com)
- **Claude API Key** - Get from [console.anthropic.com](https://console.anthropic.com)

### Step-by-Step Setup

#### 1. Start Databases (Neo4j + Qdrant)

**Option A: Start All Services (Recommended)**
```powershell
# PowerShell
.\start-all-services.ps1

# Or Batch
start-all-services.bat

# Or directly
docker-compose up -d
```

This starts:
- **Neo4j** (graph database) - localhost:7474 / bolt://localhost:7687
- **Qdrant** (vector database) - http://localhost:6333
- **Factorio Server** - localhost:27015 (RCON) / localhost:34197 (game)

**Option B: Start Databases Only**
```bash
# Start Neo4j and Qdrant
docker-compose up -d neo4j qdrant

# Verify they're running
docker-compose ps
```

**Access points:**
- Neo4j Browser: http://localhost:7474 (neo4j / factorio)
- Qdrant Dashboard: http://localhost:6333/dashboard

---

#### 2. Install Factorio Mod

```bash
# Copy mod to Factorio mods directory

# Windows:
xcopy /E /I factorio_mod "%appdata%\Factorio\mods\factorio-ai-agent"

# Linux/Mac:
cp -r factorio_mod ~/.factorio/mods/factorio-ai-agent
```

**Verify**:
- Launch Factorio
- Go to Mods menu
- You should see "Factorio AI Agent v0.1.0"
- Enable it and restart Factorio

---

#### 3. Start Factorio Server with RCON

The agent needs RCON access to communicate with Factorio.

**Option A: Docker (Recommended for Development)**

Best for running game client and server simultaneously:

```powershell
# PowerShell
.\start-docker-server.ps1

# Or Batch
start-docker-server.bat

# Or directly
docker-compose up -d factorio
```

**First time setup** - Create a save file:
```bash
docker-compose exec factorio /bin/bash -c "factorio --create ./saves/ai-test-world.zip"
docker-compose restart factorio
```

**Benefits**: Run server separately from game client, live mod mounting, no port conflicts.

See [DOCKER_SETUP.md](DOCKER_SETUP.md) for detailed Docker instructions.

---

**Option B: Local PowerShell/Batch Scripts**

For running a local headless server:

```powershell
.\start-factorio-server.ps1
# or
start-factorio-server.bat
```

Both scripts will:
- Load the "AI Test World" save file
- Enable RCON on port 27015 with password "factorio"
- Display helpful status messages and error checking

**Note**: Cannot run game client at the same time (port conflicts).

---

**Option C: Manual Command**

```bash
factorio --start-server "path/to/save.zip" \
  --rcon-port 27015 \
  --rcon-password factorio
```

---

#### 4. Configure Agent Server

```bash
cd agent_server

# Copy environment template
cp .env.example .env

# Edit .env file:
# Required:
#   CLAUDE_API_KEY=sk-ant-your-key-here
#   MOD_RCON_PASSWORD=factorio
#   NEO4J_PASSWORD=factorio
# Optional:
#   AGENT_TICK_RATE=2.0 (seconds between decisions)
#   LOG_LEVEL=info (or debug for verbose output)
```

**Get your Claude API key**:
1. Go to [console.anthropic.com](https://console.anthropic.com)
2. Create account or sign in
3. Go to API Keys section
4. Create new key
5. Copy to .env file

---

#### 5. Build and Run Agent

```bash
# Build the agent server
cargo build --release

# Run the agent
cargo run --release
```

**Expected Output**:
```
🤖 Factorio AI Agent starting...
Version: 0.1.0
Configuration loaded successfully
Connecting to Neo4j...
Successfully connected to Neo4j
✅ Schema creation complete
✅ Schema validation complete
Connecting to Factorio mod via RCON...
RCON connection established
Mod health check passed
Initializing agent...
Registered 15 tools
✅ Initialization complete
Starting agent loop...
Press Ctrl+C to stop

[Every 2 seconds, agent makes decisions...]
Claude wants to use tool: get_player_info
Tool executed successfully
Claude response: I can see I'm at position (0.0, 0.0)...
```

---

#### 6. Monitor the Agent

**In Factorio Console** (`~` key):
```
/ai-status
# Shows: Enabled, version, request count, uptime

/ai-test-player-info
# Shows: Position, inventory summary

/ai-test-move
# Player moves 10 tiles north
```

**Neo4j Browser** (http://localhost:7474):
```cypher
// See all buildings the agent has created
MATCH (b:Building) RETURN b

// See all resource patches discovered
MATCH (rp:ResourcePatch) RETURN rp

// See all zones
MATCH (z:Zone) RETURN z
```

**Agent Logs**:
```bash
# Follow agent decisions in real-time
tail -f logs/factorio-agent.log
```

---

### Stopping the System

```bash
# Stop agent (Ctrl+C in agent terminal)
# Outputs metrics summary

# Stop Factorio server (Ctrl+C in Factorio terminal)

# Stop Neo4j
docker-compose down
# or
docker stop factorio-neo4j
```

---

### Troubleshooting

**"Failed to connect to Neo4j"**:
```bash
# Check if Neo4j is running
docker ps | grep neo4j

# View Neo4j logs
docker logs factorio-neo4j

# Restart Neo4j
docker-compose restart neo4j
```

**"Failed to connect to RCON"**:
```bash
# Ensure Factorio is running as server with RCON
# Check the Factorio command includes:
#   --rcon-port 27015
#   --rcon-password factorio

# Verify port in .env matches:
#   MOD_RCON_PORT=27015
#   MOD_RCON_PASSWORD=factorio
```

**"CLAUDE_API_KEY must be set"**:
```bash
# Ensure .env file exists
ls agent_server/.env

# Check it has your API key
cat agent_server/.env | grep CLAUDE_API_KEY

# If not, copy from example and edit
cp agent_server/.env.example agent_server/.env
nano agent_server/.env
```

**"Mod not loading in Factorio"**:
```bash
# Check mod was copied correctly
# Windows: %appdata%\Factorio\mods\factorio-ai-agent\
# Should contain: info.json, control.lua, etc.

# Check factorio-current.log for errors
# Windows: %appdata%\Factorio\factorio-current.log
```

---

## 📊 Project Status

### Current Phase: **Phase 3 Complete!** ✅ Ready for Phase 4

**Phases Complete**: 3/5 (Phases 1, 2, 3)
**Stories Complete**: 25/34 (74%)
**Build Status**: ✅ Compiling and running
**Tests**: 40 unit tests + 26 integration tests passing

---

### ✅ Phase 1: Foundation - COMPLETE

- ✅ Rust workspace with dependencies
- ✅ Neo4j database with schema
- ✅ Factorio mod with RCON interface
- ✅ Agent decision loop with Claude API
- ✅ **Result**: Agent connects and runs autonomously

### ✅ Phase 2: Basic Actions - COMPLETE

- ✅ Query tools (get_player_info, scan_area, find_nearest_resource)
- ✅ Action tools (move_to, mine_entity, place_entity, craft_item)
- ✅ Knowledge tools (get_recipe)
- ✅ Validation tools (check_can_place)
- ✅ Inventory management (insert_item, take_item, get_inventory)
- ✅ Graph synchronization (scan results → Neo4j)
- ✅ **Result**: Agent can mine, craft, and build

### ✅ Phase 3: First Production Chain - COMPLETE

- ✅ Zone management (create zones, assign buildings)
- ✅ Production chain analysis (trace_production_chain)
- ✅ Producer/consumer finding (find_producers, find_consumers)
- ✅ Production planning (calculate_production_plan)
- ✅ Multi-step action sequences (mining setup, smelting setup)
- ✅ Production monitoring (get_production_stats)
- ✅ **Result**: Agent can plan and monitor production chains

### 🎯 Phase 4: Green Science - IN PROGRESS (0/9 stories)

- [ ] Belt placement logic
- [ ] Inserter placement with I/O positioning
- [ ] Multi-zone planning and coordination
- [ ] Bottleneck detection and resolution
- [ ] Recipe configuration (set_recipe)
- [ ] Research automation (tech tree planning, start_research)
- [ ] **Goal**: Agent automates green science production

### Phase 5+: Advanced Features

- Red science, oil processing, optimization, rocket launch

- Scaling, optimization, red science, oil processing, rocket launch

---

## 🎮 How the AI Plays

### Game Start

1. Player loads Factorio with AI mod
2. Starts new game (or loads existing save)
3. AI control GUI appears: "Start AI Agent?"
4. Player sets goal (e.g., "Automate green science")
5. AI takes control of player character

### Execution

The AI goes through a complete lifecycle for each goal:

1. **Analysis** - Understand what's needed (query recipes, tech tree)
2. **Planning** - Break down into sub-goals (iron → copper → gears → science)
3. **Resource Discovery** - Find ore patches, check inventory
4. **Execution** - Build infrastructure step by step
5. **Monitoring** - Check production rates, detect bottlenecks
6. **Adaptation** - Fix issues (expand capacity, reroute logistics)
7. **Completion** - Goal achieved, move to next

**Example timeline** for "Automate green science" (~8 minutes):
- T+0s: Goal set
- T+70s: Automation researched (manual crafting)
- T+180s: Iron smelting operational (4 plates/s)
- T+270s: Copper smelting operational (2 plates/s)
- T+330s: Gear production operational (1 gear/s)
- T+390s: Science assembly operational (0.75 packs/s)
- T+420s: Bottleneck detected, iron expanded
- T+480s: ✅ Goal achieved (1.2 packs/s)

### Player Interaction

- **Watch**: See AI play via in-game overlays and web dashboard
- **Pause**: `Ctrl+Shift+P` to pause, inspect state
- **Resume**: `Ctrl+Shift+R` to resume
- **Take control**: `Ctrl+Shift+T` to play manually, return control later

---

## 🔍 Monitoring & Debugging

### In-Game Visualization

- **Floating status text** - Current goal, action, efficiency
- **Building highlights** - Color-coded by efficiency (green/yellow/red)
- **Production flow arrows** - Animated material flow
- **Zone boundaries** - Rectangles showing factory organization
- **Debug console** - Scrolling log of AI decisions

### Web Dashboard

`http://localhost:3000`

- Live LLM conversation
- Tool call history
- Factory metrics (production graphs)
- Graph visualization (Neo4j explorer)
- Agent control panel (pause/resume/set goal)

### Logs

```
logs/
├── factorio-agent.log        # All logs
├── tool-calls.log            # Tool history (JSON)
├── llm-conversations.log     # Full LLM reasoning
└── performance.log           # Metrics
```

### Testing

```bash
# Run single test scenario
cargo run --bin test-runner -- scenarios/iron_plates_basic.yaml

# Run full test suite
cargo run --bin test-runner -- --all

# A/B test prompt variations
cargo run --bin ab-test -- ab_tests/prompt_variations.yaml
```

---

## 🛠️ Technology Stack

| Component | Technology | Why |
|-----------|------------|-----|
| Game Mod | Lua | Factorio's native scripting language |
| Agent Server | Rust | Performance, safety, great async |
| Graph Orchestration | [rs-graph-llm](https://github.com/a-agmon/rs-graph-llm) | LLM + Neo4j integration |
| Graph Database | Neo4j | Perfect for production chains and spatial relationships |
| LLM | Claude Sonnet 4.5 | Best reasoning, function calling, 200k context |
| Vector DB | Qdrant | Semantic memory search (RAG) |
| Task Storage | SQLite | Simple, embedded, sufficient for TODOs |
| Communication | HTTP/JSON | Simple, debuggable |

---

## 🧪 Testing Strategy

### Test Scenario Library

Pre-defined reproducible test cases:

```yaml
# scenarios/iron_plates_basic.yaml
name: "Iron Plates - Basic"
goal: "Produce 100 iron plates automatically"
time_limit: 600s
success_criteria:
  - iron_plates_stored: 100
  - production_rate_min: 1.0
  - automated: true
```

**Categories**:
- Basic Automation (beginner): Iron/copper smelting
- Production Chains (intermediate): Green science, gear production
- Scaling (intermediate): Expand existing production
- Problem Solving (advanced): Fix bottlenecks, handle depletion
- Complex Automation (advanced): Red science, oil processing

### Automated Testing

```bash
# Run scenario
cargo test scenarios/iron_plates_basic.yaml

# Results:
#   Status: PASSED ✅
#   Time: 180s / 600s (30%)
#   Actions: 47 / 500 (9%)
#   Production rate: 1.2/s ✅
```

### Evaluation Metrics

- **Goal completion rate** - % of scenarios achieved
- **Time efficiency** - Actual time vs budget
- **Action efficiency** - Minimize wasted actions
- **Resource efficiency** - Materials used vs wasted
- **Factory layout quality** - Compactness, organization

### Regression Testing

```bash
# Create baseline
cargo test --all --baseline

# Compare after changes
cargo test --all --compare baseline.json
```

---

## 🔑 Key Design Decisions

### Why AI Controls Player Character (Not NPC)?

**Decision**: AI controls existing player character

**Rationale**:
- Simplest to implement (use standard player API)
- Realistic constraints (reach distance, movement speed)
- Easy to visualize (camera follows AI)
- Player can take control anytime
- Can add NPC mode later if desired

See: [AI_CONTROL_MODES.md](docs/architecture/AI_CONTROL_MODES.md)

---

### Why Rust (Not Python)?

**Decision**: Agent server in Rust

**Rationale**:
- Performance (faster than Python)
- Memory safety (important for long-running agent)
- Great async support (tokio)
- rs-graph-llm integration (Rust-native)
- Type safety helps catch bugs early

See: [ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md)

---

### Why Neo4j (Not Relational DB)?

**Decision**: Use graph database for factory memory

**Rationale**:
- Factories ARE graphs (production flows, spatial relationships)
- Natural queries ("trace production chain", "find bottlenecks")
- Flexible schema (easy to add new relationships)
- Built-in visualization (Neo4j Browser)
- LLM-friendly (can reason about "flows")

See: [NEO4J_SCHEMA.md](docs/specifications/NEO4J_SCHEMA.md)

---

### Why Tool-Based (Not Full State Dumps)?

**Decision**: LLM queries what it needs via tools

**Rationale**:
- Efficient (don't send megabytes of data)
- Scalable (works even as factory grows huge)
- Natural reasoning ("I need X, let me query for X")
- Mirrors human gameplay (explore and remember)
- Better context management (fit in token limits)

See: [TOOL_SPECIFICATION.md](docs/specifications/TOOL_SPECIFICATION.md)

---

### Why Vector DB for Memories?

**Decision**: Use Qdrant for semantic memories

**Rationale**:
- Semantic search ("problems like this")
- Retrieval-augmented generation (RAG)
- Learn from experience (store patterns)
- Scale to thousands of memories
- LLM embeddings work naturally

See: [TODOS_AND_MEMORY.md](docs/operations/TODOS_AND_MEMORY.md)

---

## 🤔 Common Questions

### Q: Can the AI handle all of Factorio?

**A**: Not initially. We're building incrementally:
- Phase 3: Simple automation (iron/copper smelting)
- Phase 4: Green science (multi-step production)
- Phase 5+: Red science, scaling, oil processing
- Ultimate goal: Rocket launch (but will take time)

### Q: Does the AI cheat?

**A**: No! The AI has same constraints as human player:
- Must walk to locations (no teleporting)
- Limited reach distance
- Inventory limits
- Must research technologies
- Can only see explored areas

### Q: Can I play while the AI is running?

**A**: Not initially (AI controls player character). But you can:
- Pause AI anytime
- View state while paused
- Take control manually

Future: NPC mode where AI is separate character.

### Q: How does the AI learn?

**A**: Multiple ways:
1. **During session**: Remember recent actions, adapt to issues
2. **Across sessions**: Store learned patterns in vector DB
3. **From evaluation**: Test scenarios measure improvement
4. **From failures**: Remember what didn't work

### Q: Can I teach the AI?

**A**: Future feature! Could add:
- Manual memory injection ("always do X")
- Approve/deny AI decisions
- Provide hints or corrections

### Q: How expensive is this (LLM costs)?

**A**: Estimated ~$2-5 per hour of gameplay at current Claude pricing:
- ~30 LLM calls per minute
- ~2,500 tokens per call (input + output)
- Can optimize by caching, using cheaper models for simple tasks

---

## 📝 Contributing

### Development Workflow

1. Pick a component from roadmap
2. Read relevant docs
3. Implement with tests
4. Run evaluation scenarios
5. Document any new learnings

### Code Organization

```
factorio-ai/
├── README.md                    # This file
├── *.md                         # All documentation
├── factorio_mod/                # Lua mod
│   ├── control.lua
│   ├── data.lua
│   └── api/                     # HTTP API endpoints
├── agent_server/                # Rust agent
│   ├── src/
│   │   ├── main.rs
│   │   ├── agent/               # Agent loop, LLM integration
│   │   ├── mod_client/          # Mod API client
│   │   ├── graph/               # Neo4j operations
│   │   ├── memory/              # Memory systems
│   │   └── tools/               # Tool implementations
│   ├── tests/                   # Unit tests
│   └── Cargo.toml
├── scenarios/                   # Test scenarios (YAML)
├── logs/                        # Log output
└── data/                        # Memories, sessions, etc.
```

---

## 🎯 Success Criteria

### Milestone 1: Basic Autonomy
- ✅ AI can move player around
- ✅ AI can mine resources
- ✅ AI can craft items
- ✅ AI can place buildings

### Milestone 2: Simple Production
- ✅ AI creates automated iron plate production
- ✅ Graph accurately represents factory
- ✅ AI can monitor production rates

### Milestone 3: Multi-Stage Production
- ✅ AI builds green science production chain
- ✅ AI manages multiple zones
- ✅ AI detects and fixes bottlenecks

### Milestone 4: Self-Sustaining Factory
- ✅ AI maintains power production
- ✅ AI expands when resources deplete
- ✅ AI optimizes production rates

### Ultimate Goal: Rocket Launch
- ✅ AI progresses through all science types
- ✅ AI handles oil processing
- ✅ AI successfully launches rocket

---

## 📖 Further Reading

- **rs-graph-llm**: https://github.com/a-agmon/rs-graph-llm
- **Factorio Wiki**: https://wiki.factorio.com/
- **Neo4j Documentation**: https://neo4j.com/docs/
- **Claude API**: https://docs.anthropic.com/

---

## 📧 Contact

[Add contact information, Discord, etc.]

---

## 📄 License

[To be determined]

---

**Last Updated**: 2026-02-06

**Status**: Planning & Design Complete ✅ | Implementation Phase: Not Started

---

*This project demonstrates how modern AI (LLMs, graph databases, semantic memory) can tackle complex, open-ended problems that require planning, execution, monitoring, and adaptation - all in a fun, visual domain (Factorio!).*
