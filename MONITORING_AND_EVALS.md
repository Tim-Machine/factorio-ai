# Factorio AI Agent - Monitoring, Debugging & Evaluation

This document defines strategies for monitoring LLM behavior, debugging issues, and evaluating agent performance.

---

## Table of Contents

1. [In-Game Monitoring](#in-game-monitoring)
2. [Out-of-Game Monitoring](#out-of-game-monitoring)
3. [Evaluation Framework](#evaluation-framework)
4. [Debugging Tools](#debugging-tools)
5. [Performance Metrics](#performance-metrics)
6. [Implementation Guide](#implementation-guide)

---

## In-Game Monitoring

Visual feedback directly in Factorio to understand what the AI is thinking and doing in real-time.

### 1. Debug Overlay System

**Purpose**: Render AI state directly in the game world

#### Features:

**A. Floating Status Display** (above player)
```lua
rendering.draw_text{
  text = "Goal: Build iron smelting array\nStatus: Placing furnace #4\nEfficiency: 87%",
  surface = player.surface,
  target = player,
  target_offset = {0, -3},
  color = {r=0.5, g=1, b=0.5},
  scale = 1.5,
  alignment = "center"
}
```

**Displays**:
- Current high-level goal
- Current action being executed
- Overall factory efficiency
- Last tool called
- Success/failure status

**B. Building Status Highlights**

Color-code buildings based on AI's analysis:

```lua
-- Green: Working efficiently (>90%)
-- Yellow: Underperforming (50-90%)
-- Red: Bottleneck (<50%)
-- Blue: Recently placed by AI
-- Purple: Targeted for next action

rendering.draw_rectangle{
  color = {r=1, g=0, b=0, a=0.3},  -- Red overlay for bottlenecks
  filled = true,
  left_top = entity,
  right_bottom = entity,
  surface = surface
}
```

**C. Production Flow Visualization**

Animated arrows showing material flow:

```lua
-- Draw arrows between buildings showing FEEDS_INTO relationships
rendering.draw_line{
  color = {r=0, g=1, b=1},
  width = 3,
  from = source_entity,
  to = target_entity,
  surface = surface
}

-- Animate particles along the line
surface.create_particle{
  name = "iron-ore-particle",
  position = lerp(source_pos, target_pos, animation_progress),
  movement = {0, 0},
  height = 0.5
}
```

**D. Zone Boundaries**

Draw rectangles showing zone definitions:

```lua
rendering.draw_rectangle{
  color = {r=0.5, g=0.5, b=1, a=0.2},
  filled = false,
  width = 4,
  left_top = {zone.min_x, zone.min_y},
  right_bottom = {zone.max_x, zone.max_y},
  surface = surface
}

-- Zone label
rendering.draw_text{
  text = "Iron Smelting Area\n12 buildings, 87% efficiency",
  surface = surface,
  target = {zone.center_x, zone.center_y},
  color = {r=1, g=1, b=1},
  scale = 2
}
```

**E. Placement Preview**

Show where AI plans to build next:

```lua
-- Ghost preview of planned building
rendering.draw_sprite{
  sprite = "entity/stone-furnace",
  target = planned_position,
  surface = surface,
  tint = {r=0, g=1, b=0, a=0.5}
}

-- Direction indicator
rendering.draw_line{
  color = {r=1, g=1, b=0},
  width = 2,
  from = planned_position,
  to = {planned_position.x, planned_position.y - 2},  -- North
  surface = surface
}
```

**F. Path Visualization**

Show AI's planned movement path:

```lua
-- Draw waypoints
for i, waypoint in ipairs(planned_path) do
  rendering.draw_circle{
    color = {r=1, g=1, b=0},
    radius = 0.3,
    filled = true,
    target = waypoint,
    surface = surface
  }

  -- Connect waypoints
  if i > 1 then
    rendering.draw_line{
      color = {r=1, g=1, b=0, a=0.5},
      width = 2,
      from = planned_path[i-1],
      to = waypoint,
      surface = surface
    }
  end
}
```

**G. Entity Labels**

Show detailed info above buildings:

```lua
rendering.draw_text{
  text = string.format(
    "ID: %d\n%s\nEff: %.0f%%\nRate: %.1f/s",
    entity.unit_number,
    entity.name,
    efficiency * 100,
    production_rate
  ),
  surface = surface,
  target = entity,
  target_offset = {0, -2},
  color = {r=1, g=1, b=1},
  scale = 0.8
}
```

**H. Thought Bubbles**

Comic-style thought bubble showing AI reasoning:

```lua
-- Speech bubble
rendering.draw_sprite{
  sprite = "utility/clouds",  -- Or custom sprite
  target = player,
  target_offset = {2, -3},
  surface = surface
}

-- Thought text
rendering.draw_text{
  text = "I need more iron plates.\nScanning for ore patches...",
  surface = surface,
  target = player,
  target_offset = {2, -3},
  color = {r=0, g=0, b=0},
  scale = 1
}
```

**I. Debug Console** (in-game)

Custom GUI with scrolling log:

```lua
-- Create GUI frame
local frame = player.gui.left.add{
  type = "frame",
  name = "ai_debug_console",
  caption = "AI Debug Console",
  direction = "vertical"
}

-- Scrollable log
local scroll = frame.add{
  type = "scroll-pane",
  name = "log_scroll",
  vertical_scroll_policy = "always"
}

-- Add log entries
scroll.add{
  type = "label",
  caption = "[10:35:42] LLM: Analyzing iron production chain..."
}
scroll.add{
  type = "label",
  caption = "[10:35:43] Tool: trace_production_chain(iron-plate) -> 4 furnaces, 20.5/s"
}
scroll.add{
  type = "label",
  caption = "[10:35:44] LLM: Efficiency is good. Moving to next goal."
}
```

---

### 2. Debug Commands

**Purpose**: Manual controls for testing and debugging

**Commands** (via Factorio console):

```lua
/ai-status                    -- Show current AI state
/ai-goal <goal>              -- Set new goal
/ai-pause                    -- Pause AI execution
/ai-resume                   -- Resume AI execution
/ai-step                     -- Execute one AI decision step
/ai-show-graph               -- Toggle graph visualization
/ai-highlight <entity-id>    -- Highlight specific entity
/ai-zone <zone-id>           -- Visualize specific zone
/ai-clear-vis                -- Clear all visualizations
/ai-export-state             -- Export current state to JSON
/ai-simulate <action>        -- Test action without executing
/ai-validate                 -- Check graph sync vs game state
```

**Example Implementation**:

```lua
commands.add_command("ai-status", "Show AI agent status", function(event)
  local status = get_agent_status()
  game.players[event.player_index].print(string.format(
    "=== AI Status ===\n" ..
    "Current Goal: %s\n" ..
    "Status: %s\n" ..
    "Last Action: %s (%.2fs ago)\n" ..
    "Success Rate: %.1f%%\n" ..
    "Factory Efficiency: %.1f%%",
    status.goal,
    status.status,
    status.last_action,
    status.time_since_action,
    status.success_rate * 100,
    status.factory_efficiency * 100
  ))
end)
```

---

### 3. Visual Debug Layers

**Purpose**: Toggle different visualization modes

**Layers**:

1. **Production Layer** - Show all production flows (PRODUCES/CONSUMES relationships)
2. **Logistics Layer** - Show material movement (FEEDS_INTO)
3. **Power Layer** - Show power network connections
4. **Efficiency Layer** - Heat map of building efficiency
5. **Zone Layer** - Show zone boundaries and organization
6. **Planning Layer** - Show AI's next planned actions
7. **Circuit Layer** - Show circuit network connections

**Toggle UI**:

```lua
local debug_layers = player.gui.screen.add{
  type = "frame",
  name = "ai_debug_layers",
  caption = "Debug Layers"
}

debug_layers.add{type = "checkbox", name = "layer_production", caption = "Production", state = true}
debug_layers.add{type = "checkbox", name = "layer_logistics", caption = "Logistics", state = false}
debug_layers.add{type = "checkbox", name = "layer_power", caption = "Power", state = false}
debug_layers.add{type = "checkbox", name = "layer_efficiency", caption = "Efficiency", state = true}
debug_layers.add{type = "checkbox", name = "layer_zones", caption = "Zones", state = true}
debug_layers.add{type = "checkbox", name = "layer_planning", caption = "Planning", state = true}
```

---

### 4. Performance Overlay

**Purpose**: Show real-time performance metrics

```lua
-- FPS-style overlay
local perf_frame = player.gui.top.add{
  type = "frame",
  name = "ai_performance"
}

perf_frame.add{type = "label", caption = "AI Performance:"}
perf_frame.add{type = "label", name = "decision_time", caption = "Decision: 0ms"}
perf_frame.add{type = "label", name = "tool_time", caption = "Tools: 0ms"}
perf_frame.add{type = "label", name = "graph_time", caption = "Graph: 0ms"}
perf_frame.add{type = "label", name = "llm_time", caption = "LLM: 0ms"}

-- Update every tick
script.on_nth_tick(60, function()
  perf_frame.decision_time.caption = string.format("Decision: %dms", metrics.decision_time)
  perf_frame.tool_time.caption = string.format("Tools: %dms", metrics.tool_time)
  perf_frame.graph_time.caption = string.format("Graph: %dms", metrics.graph_time)
  perf_frame.llm_time.caption = string.format("LLM: %dms", metrics.llm_time)
end)
```

---

## Out-of-Game Monitoring

External tools for deeper analysis and debugging.

### 1. Web Dashboard

**Purpose**: Real-time monitoring and control interface

**Technology**: Rust backend (axum/actix-web) + React/Svelte frontend

**URL**: `http://localhost:3000`

#### Dashboard Sections:

**A. Overview Panel**

```
┌────────────────────────────────────────────┐
│  Factorio AI Agent - Dashboard             │
├────────────────────────────────────────────┤
│  Status: ● Running                         │
│  Current Goal: Build green science line   │
│  Uptime: 2h 34m                           │
│  Decisions Made: 1,247                    │
│  Success Rate: 87.3%                      │
└────────────────────────────────────────────┘
```

**B. Live LLM Conversation**

```
┌────────────────────────────────────────────┐
│  LLM Conversation (Last 10 messages)       │
├────────────────────────────────────────────┤
│  [10:35:42] 🤖 Agent:                      │
│  "I need to increase iron plate production.│
│   Let me check current production stats."  │
│                                            │
│  [10:35:43] 🛠️ Tool: get_production_stats  │
│  {"item_name": "iron-plate", ...}          │
│  Result: 20.5 plates/s production          │
│                                            │
│  [10:35:44] 🤖 Agent:                      │
│  "Production is adequate. I'll focus on    │
│   building assemblers for green science."  │
├────────────────────────────────────────────┤
│  [Auto-scroll] [Export] [Filter]          │
└────────────────────────────────────────────┘
```

**C. Tool Call History**

Table view of recent tool calls:

| Time | Tool | Parameters | Duration | Status | Result |
|------|------|------------|----------|--------|--------|
| 10:35:43 | get_production_stats | `{item: "iron-plate"}` | 42ms | ✅ | 20.5/s |
| 10:35:45 | place_entity | `{name: "assembling-machine-1", ...}` | 156ms | ✅ | ID: 12350 |
| 10:35:50 | scan_area | `{radius: 32}` | 38ms | ✅ | 47 entities |

**D. Factory Metrics**

Real-time graphs:
- Production rates over time (line chart)
- Efficiency by zone (bar chart)
- Power usage (area chart)
- Resource consumption (stacked area)

**E. Graph Visualization**

Interactive Neo4j visualization:
- Force-directed layout of buildings
- Color-coded by type/status
- Click to inspect properties
- Highlight production chains

**F. Agent Control Panel**

```
┌────────────────────────────────────────────┐
│  Agent Control                             │
├────────────────────────────────────────────┤
│  ⏸️  Pause Agent                            │
│  ▶️  Resume Agent                           │
│  ⏭️  Step (Execute One Decision)           │
│  🔄 Reset Agent State                      │
│                                            │
│  Set Goal: [________________________]  Set │
│                                            │
│  Quick Goals:                              │
│  • Automate iron plates                    │
│  • Build green science                     │
│  • Expand power production                 │
└────────────────────────────────────────────┘
```

**G. Recent Decisions Log**

Timeline view:

```
⏰ 10:35:45  ✅ Placed assembling-machine-1 at (110, 55)
⏰ 10:35:43  ℹ️  Analyzed production chain for green science
⏰ 10:35:40  ✅ Moved to position (110, 55)
⏰ 10:35:38  ❌ Failed to place (blocked by tree)
⏰ 10:35:35  ✅ Mined tree at (110, 54)
```

**H. Alerts & Warnings**

```
⚠️  Low efficiency detected in Iron Smelting Zone (62%)
⚠️  Power network brownout (95% usage)
ℹ️  New resource patch discovered at (200, -150)
❌ Action failed: place_entity (no item in inventory)
```

---

### 2. Structured Logging System

**Purpose**: Comprehensive logs for debugging and analysis

**Technology**: Rust `tracing` crate + log aggregation

#### Log Levels:

```rust
use tracing::{trace, debug, info, warn, error};

// TRACE: Very detailed (every tool call parameter)
trace!("Calling tool: get_player_info");

// DEBUG: Detailed info for debugging
debug!("LLM response received: {} tokens", response.tokens);

// INFO: High-level actions
info!("Goal updated: Build green science line");

// WARN: Issues that don't break execution
warn!("Low efficiency in zone: iron-smelting-area (62%)");

// ERROR: Failures
error!("Failed to place entity: {:?}", error);
```

#### Structured Fields:

```rust
// Use structured fields for filtering/analysis
info!(
    event = "tool_call",
    tool_name = "place_entity",
    entity_type = "stone-furnace",
    position_x = 102.5,
    position_y = 51.5,
    duration_ms = 156,
    success = true,
    entity_id = 12347
);

info!(
    event = "llm_decision",
    goal = "build_green_science",
    decision = "place_assembler",
    reasoning = "Need more gear production capacity",
    confidence = 0.87
);

info!(
    event = "graph_update",
    operation = "create_node",
    node_type = "Building",
    node_id = 12347,
    relationships_created = 4
);
```

#### Log Files:

```
logs/
├── factorio-agent.log          # All logs
├── factorio-agent-error.log    # Errors only
├── tool-calls.log              # Tool call history (JSON)
├── llm-conversations.log       # Full LLM conversations
├── graph-operations.log        # Neo4j operations
└── performance.log             # Performance metrics
```

#### Log Format (JSON):

```json
{
  "timestamp": "2026-02-06T10:35:45.123Z",
  "level": "INFO",
  "event": "tool_call",
  "tool_name": "place_entity",
  "parameters": {
    "name": "stone-furnace",
    "position": {"x": 102.5, "y": 51.5},
    "direction": "north"
  },
  "duration_ms": 156,
  "success": true,
  "result": {
    "entity_id": 12347
  }
}
```

---

### 3. Conversation Replay Tool

**Purpose**: Step through LLM decision history

**CLI Tool**: `factorio-agent replay <session-id>`

**Features**:

```
$ factorio-agent replay session_2026-02-06_10-30

Replaying session: session_2026-02-06_10-30
Duration: 2h 34m | Decisions: 1,247

[1/1247] 10:30:15
Goal: Automate iron plate production
Agent: "I need to find iron ore patches. Let me scan the area."

Tool Call: find_nearest_resource
Parameters: {"resource_type": "iron-ore", "max_distance": 500}
Result: Found patch at (125, -45) with 45,000 ore

Agent: "Great! I'll move there and place a miner."

[Press ENTER for next decision, 'q' to quit, 'j <n>' to jump to decision n]
>
```

**Interactive features**:
- Step forward/backward through decisions
- Jump to specific timestamps
- Filter by event type (tool_calls, decisions, errors)
- Export sub-range to JSON
- Compare two sessions side-by-side

---

### 4. Graph Explorer

**Purpose**: Inspect and query the factory graph

**Access Methods**:

**A. Neo4j Browser** (built-in)
- URL: `http://localhost:7474`
- Run Cypher queries
- Visualize subgraphs
- Inspect node properties

**B. Custom Graph Viewer** (optional)
- Web-based tool optimized for Factorio factory visualization
- 2D factory layout view (match in-game positions)
- Layer toggles (production, logistics, power, etc.)
- Click to inspect nodes/relationships
- Time-slider to see factory evolution

**Example Queries** (for debugging):

```cypher
// Find buildings with no output connections
MATCH (b:Building)
WHERE NOT (b)-[:FEEDS_INTO]->()
  AND b.type IN ['furnace', 'assembling-machine']
RETURN b.id, b.name, b.status, b.recipe

// Find orphaned nodes (not synced with game recently)
MATCH (b:Building)
WHERE b.last_updated < datetime() - duration('PT5M')
RETURN b.id, b.name, b.x, b.y

// Trace why item production is low
MATCH path = (rp:ResourcePatch {resource_type: 'iron-ore'})-[*]->(i:Item {name: 'iron-plate'})
RETURN path, length(path)
ORDER BY length(path)
```

---

### 5. Performance Profiler

**Purpose**: Identify performance bottlenecks

**Metrics Tracked**:

```rust
struct PerformanceMetrics {
    // Agent loop
    decision_loop_time: Duration,
    decisions_per_minute: f64,

    // LLM
    llm_call_time: Duration,
    llm_tokens_in: usize,
    llm_tokens_out: usize,
    llm_cost: f64,  // API cost

    // Tools
    tool_call_count: usize,
    tool_call_time_avg: Duration,
    tool_call_time_p95: Duration,
    slowest_tool: String,

    // Graph
    graph_query_time_avg: Duration,
    graph_update_time_avg: Duration,
    graph_size_nodes: usize,
    graph_size_relationships: usize,

    // Mod communication
    mod_api_latency_avg: Duration,
    mod_api_failure_rate: f64,

    // Memory
    memory_usage_mb: usize,

    // Success metrics
    action_success_rate: f64,
    goal_completion_rate: f64,
}
```

**Dashboard View**:

```
┌─────────────────────────────────────────────────┐
│  Performance Profile                            │
├─────────────────────────────────────────────────┤
│  Decision Loop:        1.2s avg, 0.8 per second │
│                                                 │
│  Time Breakdown:                                │
│    LLM Calls:         650ms (54%) ████████████  │
│    Tool Execution:    320ms (27%) ██████        │
│    Graph Operations:  180ms (15%) ███           │
│    Other:              50ms  (4%) █             │
│                                                 │
│  Slowest Tools:                                 │
│    1. scan_area:      85ms avg                  │
│    2. place_entity:   68ms avg                  │
│    3. find_research_path: 52ms avg              │
│                                                 │
│  LLM Stats:                                     │
│    Calls:             1,247                     │
│    Avg tokens in:     2,340                     │
│    Avg tokens out:    580                       │
│    Estimated cost:    $2.45                     │
│                                                 │
│  Success Rate:        87.3%                     │
└─────────────────────────────────────────────────┘
```

---

## Evaluation Framework

Systematic testing and measurement of agent performance.

### 1. Test Scenario Library

**Purpose**: Reproducible test cases for eval

**Scenario Format**:

```yaml
# scenarios/iron_plates_basic.yaml
name: "Iron Plates - Basic"
description: "Can the agent create automated iron plate production from scratch?"
difficulty: "beginner"

initial_state:
  map_seed: 12345
  starting_position: {x: 0, y: 0}
  starting_inventory:
    - {name: "burner-mining-drill", count: 5}
    - {name: "stone-furnace", count: 5}
    - {name: "burner-inserter", count: 10}
    - {name: "wooden-chest", count: 2}
    - {name: "coal", count: 50}

goal:
  type: "production_target"
  description: "Produce and store 100 iron plates automatically"
  success_criteria:
    - automated: true  # Must not require player intervention
    - iron_plates_stored: 100
    - production_rate_min: 1.0  # plates per second

constraints:
  max_time: 600  # seconds
  max_actions: 500
  allowed_techs: ["automation"]  # Already researched

success_metrics:
  - time_to_completion
  - actions_taken
  - resource_efficiency
  - factory_layout_quality

failure_conditions:
  - timeout
  - agent_stuck (no progress for 60s)
  - critical_error
```

**Scenario Categories**:

1. **Basic Automation** (beginner)
   - `iron_plates_basic` - Simple smelting
   - `copper_plates_basic` - Copper smelting
   - `coal_mining` - Set up coal supply

2. **Production Chains** (intermediate)
   - `green_science_complete` - Full green science automation
   - `iron_gears_production` - Intermediate products
   - `belt_production` - Multiple ingredient recipes

3. **Scaling** (intermediate)
   - `expand_iron_production` - Double existing production
   - `parallel_smelting` - Build multiple smelter arrays
   - `power_expansion` - Upgrade power generation

4. **Problem Solving** (advanced)
   - `fix_bottleneck` - Given underperforming factory, identify and fix
   - `resource_depletion` - React to depleted ore patch
   - `power_crisis` - Resolve brownout situation

5. **Complex Automation** (advanced)
   - `red_science_complete` - Red science automation
   - `mall_construction` - Build assembler mall
   - `oil_processing` - Oil refineries and chemical plants

---

### 2. Automated Testing System

**Purpose**: Run scenarios and measure outcomes

**CLI Tool**: `factorio-agent test <scenario>`

**Test Runner**:

```bash
# Run single scenario
$ factorio-agent test scenarios/iron_plates_basic.yaml

Running scenario: Iron Plates - Basic
├─ Setting up test environment...
├─ Loading Factorio save...
├─ Initializing agent with goal...
├─ Starting test run...
│  ├─ [10s] Agent scanning for iron ore
│  ├─ [25s] Agent placing miner
│  ├─ [45s] Agent placing furnace
│  ├─ [60s] Production started: 0.5 plates/s
│  ├─ [120s] Production stable: 1.2 plates/s
│  └─ [180s] Target reached: 100 plates stored
├─ Test PASSED ✅
└─ Generating report...

Results:
  Status: PASSED
  Time: 180s / 600s (30%)
  Actions: 47 / 500 (9%)
  Success Metrics:
    - Time to completion: 180s (Target: <300s) ✅
    - Actions taken: 47 (Target: <100) ✅
    - Production rate: 1.2/s (Target: >1.0/s) ✅
    - Resource efficiency: 92% ✅

# Run all scenarios in category
$ factorio-agent test scenarios/basic_automation/*.yaml

Running 3 scenarios...
[1/3] iron_plates_basic: PASSED ✅ (180s)
[2/3] copper_plates_basic: PASSED ✅ (165s)
[3/3] coal_mining: FAILED ❌ (timeout)

Summary: 2/3 passed (66.7%)

# Run full test suite
$ factorio-agent test --all

Running full test suite (15 scenarios)...
[Progress: ████████████░░░░░░░░ 60%] 9/15 complete
```

---

### 3. Success Metrics

**Purpose**: Quantify agent performance

#### Primary Metrics:

**A. Goal Completion Rate**
```
Percentage of scenarios where agent achieves goal
Target: >80% on beginner, >60% on intermediate, >40% on advanced
```

**B. Time Efficiency**
```
Time taken vs optimal time (if known) or time budget
Score = (time_budget - actual_time) / time_budget
```

**C. Action Efficiency**
```
Number of actions taken
Penalize excessive actions (exploring, backtracking, failed placements)
```

**D. Resource Efficiency**
```
Materials used vs materials wasted
e.g., buildings placed then immediately deconstructed
```

**E. Factory Layout Quality**
```
- Compactness: Buildings per square unit
- Organization: Are similar buildings grouped?
- Scalability: Is there room to expand?
- Belt efficiency: Straight lines vs spaghetti
```

#### Secondary Metrics:

**F. Decision Quality**
```
- Tool call relevance (did tools help make progress?)
- Reasoning coherence (does AI explanation match actions?)
- Error recovery (how quickly does AI recover from failures?)
```

**G. Learning Indicators**
```
- Improvement over time (do later attempts perform better?)
- Pattern recognition (does AI reuse successful strategies?)
```

---

### 4. Regression Testing

**Purpose**: Ensure changes don't break existing functionality

**Process**:

```bash
# Before making changes
$ factorio-agent test --all --baseline

Running full test suite...
Results saved to: baselines/2026-02-06_baseline.json

# After making changes
$ factorio-agent test --all --compare baselines/2026-02-06_baseline.json

Running full test suite...

Comparison with baseline (2026-02-06):
  iron_plates_basic:      180s → 175s (2.8% faster) ✅
  copper_plates_basic:    165s → 170s (3.0% slower) ⚠️
  green_science_complete: 450s → 420s (6.7% faster) ✅
  fix_bottleneck:         PASSED → FAILED ❌ REGRESSION

Overall: 13/15 passed (was 14/15) ⚠️ REGRESSIONS DETECTED

Regressions:
  - fix_bottleneck: Now fails with "agent_stuck" error
```

---

### 5. A/B Testing

**Purpose**: Compare different prompts, strategies, or configurations

**Setup**:

```yaml
# ab_tests/prompt_variations.yaml
name: "Prompt Variations - Production Focus"
description: "Test different prompt strategies for production optimization"

variants:
  - name: "baseline"
    prompt_template: "prompts/baseline.txt"

  - name: "efficiency_focused"
    prompt_template: "prompts/efficiency_focused.txt"
    modifications:
      - "Add emphasis on production rate optimization"

  - name: "layout_focused"
    prompt_template: "prompts/layout_focused.txt"
    modifications:
      - "Add emphasis on clean factory layouts"

test_scenarios:
  - "scenarios/green_science_complete.yaml"
  - "scenarios/red_science_complete.yaml"

runs_per_variant: 5  # Multiple runs to account for variance

metrics:
  - time_to_completion
  - production_rate
  - factory_layout_quality
  - resource_efficiency
```

**Execution**:

```bash
$ factorio-agent ab-test ab_tests/prompt_variations.yaml

Running A/B test: Prompt Variations - Production Focus
3 variants × 2 scenarios × 5 runs = 30 test runs

Progress: [████████████████████] 100% (30/30)

Results:

Variant: baseline
  green_science_complete: 450s avg, 5.2 plates/s, layout: 6.5/10
  red_science_complete:   780s avg, 3.1 plates/s, layout: 6.0/10

Variant: efficiency_focused
  green_science_complete: 420s avg, 6.8 plates/s, layout: 5.8/10 ⬆️ +31% faster
  red_science_complete:   720s avg, 4.2 plates/s, layout: 5.5/10 ⬆️ +35% faster

Variant: layout_focused
  green_science_complete: 480s avg, 4.9 plates/s, layout: 8.2/10 ⬇️ -6% slower
  red_science_complete:   810s avg, 2.9 plates/s, layout: 8.5/10 ⬇️ -4% slower

Winner: efficiency_focused (best time_to_completion)
Trade-off: layout_focused produces cleaner factories but slower completion
```

---

### 6. Eval Results Dashboard

**Purpose**: Visualize test results over time

**Web UI**: `http://localhost:3000/evals`

**Features**:

- **Timeline Graph**: Success rate over time
- **Scenario Breakdown**: Pass/fail by scenario difficulty
- **Metric Trends**: Time/efficiency improvements
- **Comparison View**: Before/after for changes
- **Leaderboard**: Best runs for each scenario

---

## Debugging Tools

### 1. Interactive Debugger

**Purpose**: Pause agent and inspect state

```bash
$ factorio-agent debug --attach

Attaching to running agent...

Agent paused at decision #1,247
Current goal: Build green science line
Last action: place_entity (assembling-machine-1)

(debug) show state
Goal: Build green science line
Sub-goals:
  ✅ Find iron patch
  ✅ Set up iron smelting
  ✅ Create gear production
  🔄 Build circuit production (in progress)
  ⏳ Assemble science packs

(debug) show graph
Connected to Neo4j: 1,245 nodes, 3,890 relationships
  Buildings: 47
  Zones: 3
  Items: 12

(debug) query graph "MATCH (b:Building) WHERE b.efficiency < 0.5 RETURN b"
Found 2 buildings:
  - Furnace #12331: 45% efficiency (no fuel)
  - Assembler #12348: 38% efficiency (no input)

(debug) inspect entity 12348
Entity: assembling-machine-1 (ID: 12348)
Position: (110, 55)
Recipe: iron-gear-wheel
Status: no-input
Input buffer: 0 iron-plate (needs 2)
Output buffer: 3 iron-gear-wheel

(debug) simulate place_entity --name stone-furnace --position 103 51
Simulation: place_entity
  Parameters: {name: "stone-furnace", position: {x: 103, y: 51}}
  Validation: ✅ Can place (location clear)
  Inventory check: ✅ Player has stone-furnace
  Side effects:
    - Creates Building node in graph
    - Consumes 1 stone-furnace from inventory
  Estimated time: 156ms

(debug) step
Executing next decision...
[LLM reasoning]: "I need to fix the bottleneck in assembler #12348..."
[Tool call]: scan_area(radius=20)
[Result]: Found 8 furnaces nearby

Decision complete. Agent paused.

(debug) continue
Resuming agent...
```

---

### 2. Time-Travel Debugging

**Purpose**: Rewind and replay agent history

```bash
$ factorio-agent replay --time-travel session_2026-02-06

Time-travel mode enabled.

[Current: Decision #1,247 @ 10:35:45]

(tt) back 10
Rewound to decision #1,237 @ 10:35:30

(tt) show state
Goal: Build green science line
Last action: move_to (110, 50)

(tt) forward 5
Advanced to decision #1,242 @ 10:35:38

(tt) checkpoint
Checkpoint created: checkpoint_1242

(tt) continue to error
Fast-forwarding to next error...
Stopped at decision #1,255 @ 10:36:10
Error: place_entity failed (blocked by tree)

(tt) restore checkpoint_1242
Restored to decision #1,242 @ 10:35:38

(tt) modify goal "First mine trees, then place buildings"
Goal modified. Replaying with new goal...
[Agent now mines tree before attempting placement]
Success! place_entity succeeded.
```

---

### 3. Assertion System

**Purpose**: Catch logic errors early

```rust
// In agent code
debug_assert!(
    building.efficiency >= 0.0 && building.efficiency <= 1.0,
    "Building efficiency out of range: {}",
    building.efficiency
);

// Graph consistency checks
fn validate_graph_consistency() {
    // All buildings should have LOCATED_IN relationship
    let buildings_without_zone = neo4j.query("
        MATCH (b:Building)
        WHERE NOT (b)-[:LOCATED_IN]->(:Zone)
        RETURN count(b)
    ").await?;

    assert_eq!(buildings_without_zone, 0, "Found buildings not in any zone");

    // All FEEDS_INTO relationships should have valid endpoints
    let orphaned_feeds = neo4j.query("
        MATCH (b1:Building)-[f:FEEDS_INTO]->(b2:Building)
        WHERE b1.last_updated < datetime() - duration('PT5M')
           OR b2.last_updated < datetime() - duration('PT5M')
        RETURN count(f)
    ").await?;

    assert_eq!(orphaned_feeds, 0, "Found stale FEEDS_INTO relationships");
}
```

---

## Performance Metrics

### Real-Time Metrics

**Collected Every Decision Loop**:

```rust
#[derive(Debug)]
struct DecisionMetrics {
    timestamp: DateTime<Utc>,
    decision_number: usize,

    // Timing
    total_duration: Duration,
    llm_duration: Duration,
    tool_duration: Duration,
    graph_duration: Duration,

    // LLM
    llm_tokens_in: usize,
    llm_tokens_out: usize,
    llm_cost: f64,

    // Tools
    tools_called: Vec<String>,
    tool_success_count: usize,
    tool_failure_count: usize,

    // Outcome
    action_taken: String,
    action_success: bool,
    progress_made: bool,  // Did we get closer to goal?
}
```

### Aggregated Metrics

**Computed Periodically**:

```rust
#[derive(Debug)]
struct SessionMetrics {
    session_id: String,
    start_time: DateTime<Utc>,
    duration: Duration,

    // Decisions
    total_decisions: usize,
    decisions_per_minute: f64,

    // Success rates
    action_success_rate: f64,
    goal_completion_rate: f64,

    // Performance
    avg_decision_time: Duration,
    p95_decision_time: Duration,
    p99_decision_time: Duration,

    // LLM
    total_llm_calls: usize,
    total_tokens_in: usize,
    total_tokens_out: usize,
    total_cost: f64,

    // Factory state
    buildings_placed: usize,
    zones_created: usize,
    production_chains_established: usize,

    // Quality
    avg_factory_efficiency: f64,
    bottlenecks_detected: usize,
    bottlenecks_resolved: usize,
}
```

---

## Implementation Guide

### Phase 1: Basic Monitoring

**In-Game**:
- ✅ Floating status text (goal, current action)
- ✅ Debug console with log output
- ✅ Basic commands (/ai-status, /ai-pause)

**Out-of-Game**:
- ✅ Structured logging (JSON format)
- ✅ Tool call logging
- ✅ Basic CLI for viewing logs

### Phase 2: Visualization

**In-Game**:
- ✅ Building highlights (efficiency colors)
- ✅ Zone boundaries
- ✅ Path visualization

**Out-of-Game**:
- ✅ Web dashboard (basic)
- ✅ Live conversation view
- ✅ Tool call history table

### Phase 3: Evaluation

**Testing**:
- ✅ Scenario library (5-10 basic scenarios)
- ✅ Test runner
- ✅ Success metrics computation

### Phase 4: Advanced Tools

**In-Game**:
- ✅ Production flow arrows
- ✅ Debug layers (toggleable)
- ✅ Placement preview

**Out-of-Game**:
- ✅ Performance profiler
- ✅ Conversation replay
- ✅ Graph explorer
- ✅ A/B testing framework

### Phase 5: Production Ready

**Monitoring**:
- ✅ Alerting system
- ✅ Anomaly detection
- ✅ Regression testing (CI/CD)
- ✅ Cost tracking (LLM API costs)

---

## Example Usage

### Debugging a Stuck Agent

1. **Notice agent isn't making progress** (via dashboard or in-game overlay)

2. **Check recent decisions**:
   ```bash
   $ factorio-agent logs --last 20 --filter event=llm_decision
   ```

3. **See agent is repeatedly calling same tool**:
   ```
   [10:45:30] scan_area at (100, 50)
   [10:45:32] scan_area at (100, 50)
   [10:45:34] scan_area at (100, 50)
   ```

4. **Inspect conversation**:
   ```bash
   $ factorio-agent replay --last 10
   ```

5. **Find issue**: Agent thinks location is clear but placement fails

6. **Check graph vs game state**:
   ```bash
   $ factorio-agent validate-graph --position 100 50
   ```

7. **Discover**: Tree at (101, 50) not in graph

8. **Fix**: Update graph sync logic to include trees

9. **Test fix**:
   ```bash
   $ factorio-agent test scenarios/iron_plates_basic.yaml
   ```

---

*This monitoring and evaluation system provides comprehensive visibility into agent behavior, enabling rapid debugging and continuous improvement.*
