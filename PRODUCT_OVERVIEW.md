# Factorio AI Agent - Product Overview

## Project Vision

An autonomous AI agent powered by Large Language Models (LLMs) that can play Factorio from scratch - reasoning about production chains, building factories, managing resources, and progressively achieving game objectives through intelligent decision-making and spatial understanding.

## What is This?

This project combines the complexity of Factorio's factory-building gameplay with modern AI capabilities to create an agent that can:

- **Reason strategically** about production chains and resource management
- **Build autonomously** by placing buildings, belts, and infrastructure
- **Learn progressively** through incremental goals (iron plates → automation → rocket launch)
- **Understand spatially** where buildings are, how they connect, and how materials flow
- **Adapt dynamically** to resource availability, bottlenecks, and changing conditions

Unlike traditional game AI that follows hardcoded rules, this agent uses LLM reasoning to make decisions, plan factory layouts, and solve problems as they arise.

---

## How It Works

### Core Concept

The AI agent doesn't receive the full game state (which would be overwhelming). Instead, it operates like a human player with **tools** - it can query specific information when needed and take specific actions.

**Agent Loop:**
```
1. Assess current goal (e.g., "Create automated iron plate production")
2. Query game state using tools (e.g., "Where are iron ore patches?")
3. Reason about what to do next (LLM processing)
4. Take actions (place buildings, move, mine resources)
5. Update spatial memory (track what was built and where)
6. Repeat
```

### Key Innovation: Graph-Based Factory Representation

The agent maintains a **Neo4j graph database** that represents the factory as a network:

- **Nodes**: Buildings, resource patches, zones, items
- **Edges**: Production flows, spatial relationships, dependencies

This allows the agent to:
- Trace production chains (iron ore → miner → furnace → iron plates)
- Identify bottlenecks (which buildings are starved for input?)
- Understand dependencies (green science needs iron AND copper production)
- Query spatial relationships (what's in my iron smelting zone?)
- Reason about factory organization at a high level

**Example Graph:**
```
(Iron Ore Patch) -[SUPPLIES]→ (Miner) -[FEEDS_INTO]→ (Furnace) -[PRODUCES]→ (Iron Plate)
                                  ↓                      ↓
                            [LOCATED_IN]          [LOCATED_IN]
                                  ↓                      ↓
                         (Iron Smelting Zone)   (Iron Smelting Zone)
```

---

## Architecture

```
┌─────────────────────────────────────────────────┐
│           Factorio Game + Custom Mod            │
│  • Exposes game state via API (not full dumps)  │
│  • Provides action execution (place, move, etc.) │
│  • Communicates with Agent Server               │
└────────────────────┬────────────────────────────┘
                     │
                     │ HTTP/JSON Communication
                     │
┌────────────────────▼────────────────────────────┐
│            Agent Server (Python)                │
│  ┌──────────────────────────────────────────┐  │
│  │ LLM Interface (Claude API)               │  │
│  │ • Receives game queries                  │  │
│  │ • Reasons about strategy                 │  │
│  │ • Decides on actions                     │  │
│  │ • Function calling for tools             │  │
│  └──────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────┐  │
│  │ Tool Provider                            │  │
│  │ • Query tools (get power, find resources)│  │
│  │ • Action tools (place, mine, craft)      │  │
│  │ • Graph tools (trace chains, find gaps)  │  │
│  └──────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────┐  │
│  │ Graph Synchronizer                       │  │
│  │ • Updates Neo4j from game state          │  │
│  │ • Maintains spatial memory               │  │
│  │ • Tracks building relationships          │  │
│  └──────────────────────────────────────────┘  │
└────────────────────┬────────────────────────────┘
                     │
                     │ Cypher Queries & Updates
                     │
┌────────────────────▼────────────────────────────┐
│           Neo4j Graph Database                  │
│  • Nodes: Buildings, Zones, Resources, Items    │
│  • Edges: Production flow, spatial relations    │
│  • Enables: Chain analysis, bottleneck detection│
│  • Provides: Visualization and debugging        │
└─────────────────────────────────────────────────┘
```

---

## Key Components

### 1. Factorio Mod (Lua)

**Purpose**: Bridge between game and AI agent

**Responsibilities:**
- Expose game state via API endpoints
- Execute agent commands (place building, move player, mine entity)
- Provide query interface (scan area, get entity details, check recipes)
- Handle game tick coordination

**Tools Provided:**
- `get_player_info()` - Current position, inventory, status
- `scan_area(x, y, radius)` - Get all entities in an area
- `find_nearest_resource(type, max_distance)` - Locate ore patches
- `place_entity(type, x, y, direction, recipe)` - Build something
- `mine_entity(entity_id)` - Mine resource or deconstruct
- `get_power_stats()` - Power network status
- `get_production_stats(item_name)` - Item production/consumption
- `check_can_place(type, x, y, direction)` - Validate placement
- ... and more

### 2. Agent Server (Python)

**Purpose**: Brain of the operation - handles LLM integration and coordination

**Responsibilities:**
- Format prompts for LLM with context (current goal, memory, available tools)
- Process LLM responses and extract tool calls
- Execute tools (query game or graph database)
- Manage conversation/reasoning loop
- Maintain persistent memory across sessions
- Update graph database based on actions taken

**Key Modules:**
```
agent_server/
├── llm/
│   ├── claude_client.py      # Claude API integration
│   ├── prompt_builder.py     # Context-aware prompt construction
│   └── tool_parser.py        # Parse LLM tool calls
├── tools/
│   ├── game_tools.py         # Wrap mod API calls
│   ├── graph_tools.py        # Neo4j query tools
│   └── knowledge_tools.py    # Recipe/entity info
├── memory/
│   ├── spatial_memory.py     # High-level factory memory
│   └── goal_tracker.py       # Current objectives
└── graph/
    ├── sync.py               # Update graph from game state
    └── queries.py            # Common Cypher queries
```

### 3. Neo4j Graph Database

**Purpose**: Spatial and relational memory of the factory

**Node Types:**
- `Building` (miners, furnaces, assemblers, inserters, belts, chests, etc.)
- `ResourcePatch` (iron ore, copper ore, coal, stone, oil)
- `Zone` (conceptual areas like "Iron Smelting", "Green Science Production")
- `Item` (iron-plate, copper-wire, electronic-circuit, etc.)
- `PowerNetwork` (electrical grid information)

**Relationship Types:**
- `PRODUCES` - Building produces an item type
- `CONSUMES` - Building consumes an item type
- `FEEDS_INTO` - Material flow between buildings (via belts/inserters)
- `LOCATED_IN` - Building is part of a zone
- `MINES_FROM` - Miner extracts from resource patch
- `ADJACENT_TO` - Spatial proximity
- `DEPENDS_ON` - Zone dependencies (for high-level planning)
- `POWERED_BY` - Connection to power network

**Example Queries:**
```cypher
// Find all producers of iron plates
MATCH (b:Building)-[:PRODUCES]->(i:Item {name: "iron-plate"})
RETURN b

// Trace production chain for green science
MATCH path = (r:ResourcePatch)-[*]->(i:Item {name: "automation-science-pack"})
RETURN path

// Find buildings in a zone
MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {name: "Iron Smelting"})
RETURN b

// Identify bottlenecks (buildings with low throughput)
MATCH (b:Building)-[:CONSUMES]->(i:Item)
WHERE b.throughput < b.expected_throughput
RETURN b, i
```

---

## Technology Stack

| Component | Technology | Why |
|-----------|------------|-----|
| **Game Mod** | Lua | Factorio's native scripting language |
| **Agent Server** | Python 3.11+ | Rich ecosystem for AI/ML, great libraries |
| **LLM** | Claude (Anthropic) | Excellent reasoning, function calling, long context |
| **Graph DB** | Neo4j Community | Purpose-built for graph data, great visualization |
| **Communication** | HTTP/REST + JSON | Simple, debuggable, language-agnostic |
| **Data Models** | Pydantic | Type safety, validation |
| **Web Framework** | FastAPI | Modern, async, auto-docs |
| **Graph Driver** | Neo4j Python Driver | Official, well-maintained |

**Optional/Future:**
- Vector DB (Pinecone/Chroma) for semantic memory
- Fine-tuning infrastructure (if needed)
- Visualization dashboard (React + Neo4j visualization)

---

## Development Roadmap

### Phase 1: Foundation (Weeks 1-2)
**Goal**: Basic infrastructure and communication

- [ ] Create Factorio mod skeleton
- [ ] Implement basic game state export (player info, simple scan)
- [ ] Set up Agent Server with FastAPI
- [ ] Establish HTTP communication between mod and server
- [ ] Integrate Claude API with basic function calling
- [ ] Test: Agent can query player position and move around

**Deliverable**: Agent can connect to game, receive state, and execute simple movement

---

### Phase 2: Basic Actions (Weeks 3-4)
**Goal**: Agent can interact with the game world

- [ ] Implement mining tool (extract resources)
- [ ] Implement crafting tool (manual crafting)
- [ ] Implement placement tool (place buildings)
- [ ] Add resource finding tool
- [ ] Set up basic Neo4j instance
- [ ] Create initial graph schema (buildings, resources)
- [ ] Test: Agent can mine iron ore and manually craft iron plates

**Deliverable**: Agent can gather resources and craft basic items manually

---

### Phase 3: First Production Chain (Weeks 5-7)
**Goal**: Automated iron plate production

- [ ] Implement recipe understanding (what ingredients, what machines)
- [ ] Add placement validation (can place here?)
- [ ] Implement entity scanning (what's already built?)
- [ ] Build graph synchronization (update graph from game state)
- [ ] Add production chain tools (trace, find gaps)
- [ ] Implement zone concepts in graph
- [ ] Test: Agent builds miner → furnace → chest setup

**Deliverable**: Autonomous iron plate production (miner extracting, furnace smelting, output to chest)

---

### Phase 4: Green Science Automation (Weeks 8-10)
**Goal**: Multi-stage production chain

- [ ] Add belt placement logic
- [ ] Implement inserter placement (understanding input/output sides)
- [ ] Multi-step planning (iron + copper → gears + circuits → science)
- [ ] Zone management (organize factory into areas)
- [ ] Production rate monitoring
- [ ] Bottleneck detection
- [ ] Test: Agent builds complete green science production line

**Deliverable**: Automated green science production from ore to science packs

---

### Phase 5: Scaling & Red Science (Weeks 11-14)
**Goal**: Expand production, add complexity

- [ ] Red science (requires copper cables)
- [ ] Power management (boilers, steam engines, power poles)
- [ ] Expansion strategies (when to add more buildings)
- [ ] Resource depletion handling (find new patches)
- [ ] Factory optimization (improve throughput)
- [ ] Test: Agent maintains both green and red science production

**Deliverable**: Self-sustaining factory producing multiple science types

---

### Phase 6+: Advanced Gameplay
**Future goals:**
- Military science (ammo production, turret defense)
- Oil processing (fluid handling, complex chemistry)
- Blue science (advanced circuits, engines)
- Logistics networks (robots, requester/provider chests)
- Trains (long-distance transport)
- Late-game science (production, utility, space)
- Final goal: Launch rocket

---

## Why This Approach?

### Tool-Based Architecture
**Traditional approach**: Send full game state → LLM reasons → send back actions
**Our approach**: LLM queries what it needs via tools

**Benefits**:
- Efficient (don't send megabytes of irrelevant data)
- Scalable (works even as factory grows huge)
- Natural reasoning ("I need to check power... let me query power stats")
- Mirrors human gameplay (you don't see entire map, you explore and remember)

### Graph Database for Factory Memory
**Traditional approach**: Store buildings in relational tables or JSON
**Our approach**: Graph database representing production flows

**Benefits**:
- Natural representation (factories are literally graphs)
- Powerful queries (trace production chains, find bottlenecks)
- Spatial + relational (buildings are both "placed" and "connected")
- Visualization (Neo4j browser shows factory structure)
- LLM-friendly (can reason about "flows" and "dependencies")

### LLM-Based Decision Making
**Traditional approach**: Hardcoded rules or trained RL models
**Our approach**: LLM reasoning with memory and tools

**Benefits**:
- Flexible (handles unexpected situations)
- Explainable (can see LLM's reasoning)
- Adaptable (can adjust strategy based on context)
- Extensible (new challenges don't need retraining)
- Progressive (can tackle incrementally complex goals)

### Incremental Goals
**Traditional approach**: Train on full game objective
**Our approach**: Master simple goals, then progressively harder ones

**Benefits**:
- Achievable (iron plates → green science → red science → ...)
- Debuggable (know exactly what's failing)
- Educational (learn factory building patterns step by step)
- Motivating (see progress quickly)

---

## Success Criteria

### Milestone 1: Basic Autonomy
- Agent can mine resources without human intervention
- Agent can craft items based on goals
- Agent can place buildings in valid locations

### Milestone 2: Simple Production
- Agent creates automated iron plate production
- Agent understands resource flow (ore → smelting → output)
- Graph database accurately represents factory

### Milestone 3: Multi-Stage Production
- Agent builds green science production chain
- Agent manages multiple production zones
- Agent can identify and fix bottlenecks

### Milestone 4: Self-Sustaining Factory
- Agent maintains power production
- Agent expands when resources deplete
- Agent optimizes production rates

### Ultimate Goal: Rocket Launch
- Agent progresses through all science types
- Agent handles oil processing and advanced production
- Agent successfully launches rocket

---

## Getting Started

### Prerequisites
- Factorio (Steam version recommended)
- Python 3.11+
- Neo4j Community Edition
- Claude API key (Anthropic)

### Quick Start
```bash
# 1. Install Neo4j
docker run -d -p 7474:7474 -p 7687:7687 \
  -e NEO4J_AUTH=neo4j/factorio \
  neo4j:latest

# 2. Set up Python environment
cd agent_server
python -m venv venv
source venv/bin/activate  # or `venv\Scripts\activate` on Windows
pip install -r requirements.txt

# 3. Configure
cp .env.example .env
# Edit .env with your Claude API key

# 4. Install Factorio mod
cp -r factorio_mod ~/factorio/mods/factorio-ai-agent

# 5. Run agent server
python main.py

# 6. Launch Factorio and start new game
# The agent will connect automatically
```

---

## Contributing

This project is in active development. Key areas for contribution:
- **Factorio Mod**: Expand tool API, optimize performance
- **Agent Logic**: Improve decision-making, add strategies
- **Graph Schema**: Refine relationships, add node types
- **Tooling**: Better debugging, visualization, logging
- **Documentation**: Tutorials, architecture deep-dives

---

## License

[To be determined]

---

## Contact & Resources

- **Project Repository**: [To be created]
- **Documentation**: [To be created]
- **Discord Community**: [Optional]

---

*Last Updated: 2026-02-06*
