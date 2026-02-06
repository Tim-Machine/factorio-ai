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
| **[PRODUCT_OVERVIEW.md](PRODUCT_OVERVIEW.md)** | Vision, architecture, roadmap | First! Big picture understanding |
| **[ARCHITECTURE.md](ARCHITECTURE.md)** | Technical architecture, Rust + Neo4j design | Understanding how components interact |
| **[AI_CONTROL_MODES.md](AI_CONTROL_MODES.md)** | How AI controls the game (player vs NPC vs god mode) | Understanding game integration |

### Component Specifications

| Document | Purpose | Read When |
|----------|---------|-----------|
| **[TOOL_SPECIFICATION.md](TOOL_SPECIFICATION.md)** | All 40+ tools (query, action, knowledge, validation) | Implementing tools or understanding capabilities |
| **[RESEARCH_TOOLS.md](RESEARCH_TOOLS.md)** | Technology/research planning tools (6 additional tools) | Working on tech tree features |
| **[NEO4J_SCHEMA.md](NEO4J_SCHEMA.md)** | Complete graph database schema (nodes, relationships, queries) | Setting up Neo4j or querying graph |

### Operational Details

| Document | Purpose | Read When |
|----------|---------|-----------|
| **[GOAL_LIFECYCLE.md](GOAL_LIFECYCLE.md)** | How goals are achieved (planning → execution → monitoring) | Understanding agent decision-making |
| **[TODOS_AND_MEMORY.md](TODOS_AND_MEMORY.md)** | Task management and memory systems (short-term, long-term, semantic) | Implementing memory or TODO tracking |
| **[MONITORING_AND_EVALS.md](MONITORING_AND_EVALS.md)** | Debugging, visualization, testing, evaluation framework | Testing, debugging, or measuring performance |

### Reading Order

**For Understanding the Project**:
1. This README (you are here!)
2. PRODUCT_OVERVIEW.md - Vision and high-level design
3. GOAL_LIFECYCLE.md - How the AI actually operates
4. ARCHITECTURE.md - Technical implementation details

**For Implementation**:
1. ARCHITECTURE.md - Component boundaries
2. TOOL_SPECIFICATION.md - What tools to build
3. NEO4J_SCHEMA.md - Database structure
4. AI_CONTROL_MODES.md - Game integration approach

**For Testing/Debugging**:
1. MONITORING_AND_EVALS.md - Visualization and testing
2. GOAL_LIFECYCLE.md - Understanding decision flow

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

```bash
# Required
- Factorio (Steam version)
- Rust 1.70+ (for agent server)
- Neo4j 5.0+ (for graph database)
- Claude API key (Anthropic)

# Optional
- Docker (for containerized Neo4j)
```

### Setup

```bash
# 1. Clone repository
git clone <repo-url>
cd factorio-ai

# 2. Start Neo4j
docker run -d \
  -p 7474:7474 -p 7687:7687 \
  -e NEO4J_AUTH=neo4j/factorio \
  --name factorio-neo4j \
  neo4j:latest

# 3. Configure agent server
cd agent_server
cp .env.example .env
# Edit .env with your Claude API key

# 4. Install Factorio mod
cp -r factorio_mod ~/factorio/mods/factorio-ai-agent
# (Windows: %appdata%\Factorio\mods\)

# 5. Build agent server
cargo build --release

# 6. Run agent server
cargo run --release

# 7. Launch Factorio
# Load mod, start new game
# AI will take control automatically
```

---

## 📊 Project Status

### Current Phase: Planning & Design ✅

All core documentation complete:
- ✅ Architecture defined (Rust + Neo4j + rs-graph-llm)
- ✅ 48 tools specified (40 game tools + 8 graph tools)
- ✅ Neo4j schema designed (7 node types, 14 relationships)
- ✅ Goal lifecycle mapped (planning → execution → monitoring)
- ✅ Memory systems designed (5 types, storage strategy)
- ✅ Monitoring/eval framework (in-game + web dashboard)

### Next Phase: Foundation (Weeks 1-2)

- [ ] Create Factorio mod skeleton
- [ ] Implement basic HTTP API (player info, move, scan)
- [ ] Set up Rust agent server with rs-graph-llm
- [ ] Connect to Neo4j (basic schema setup)
- [ ] Test: AI can move player around

### Phase 2: Basic Actions (Weeks 3-4)

- [ ] Implement action tools (mine, craft, place)
- [ ] Resource finding tools
- [ ] Basic graph synchronization
- [ ] Test: AI can mine ore and craft iron plates

### Phase 3: First Production Chain (Weeks 5-7)

- [ ] Recipe understanding
- [ ] Zone management (graph)
- [ ] Production chain tools
- [ ] Test: AI builds automated iron smelting (miner → furnace → chest)

### Phase 4: Green Science (Weeks 8-10)

- [ ] Multi-stage planning
- [ ] Belt/inserter placement logic
- [ ] Bottleneck detection
- [ ] Test: AI automates green science production

### Phase 5+: Advanced Features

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

See: [AI_CONTROL_MODES.md](AI_CONTROL_MODES.md)

---

### Why Rust (Not Python)?

**Decision**: Agent server in Rust

**Rationale**:
- Performance (faster than Python)
- Memory safety (important for long-running agent)
- Great async support (tokio)
- rs-graph-llm integration (Rust-native)
- Type safety helps catch bugs early

See: [ARCHITECTURE.md](ARCHITECTURE.md)

---

### Why Neo4j (Not Relational DB)?

**Decision**: Use graph database for factory memory

**Rationale**:
- Factories ARE graphs (production flows, spatial relationships)
- Natural queries ("trace production chain", "find bottlenecks")
- Flexible schema (easy to add new relationships)
- Built-in visualization (Neo4j Browser)
- LLM-friendly (can reason about "flows")

See: [NEO4J_SCHEMA.md](NEO4J_SCHEMA.md)

---

### Why Tool-Based (Not Full State Dumps)?

**Decision**: LLM queries what it needs via tools

**Rationale**:
- Efficient (don't send megabytes of data)
- Scalable (works even as factory grows huge)
- Natural reasoning ("I need X, let me query for X")
- Mirrors human gameplay (explore and remember)
- Better context management (fit in token limits)

See: [TOOL_SPECIFICATION.md](TOOL_SPECIFICATION.md)

---

### Why Vector DB for Memories?

**Decision**: Use Qdrant for semantic memories

**Rationale**:
- Semantic search ("problems like this")
- Retrieval-augmented generation (RAG)
- Learn from experience (store patterns)
- Scale to thousands of memories
- LLM embeddings work naturally

See: [TODOS_AND_MEMORY.md](TODOS_AND_MEMORY.md)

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
