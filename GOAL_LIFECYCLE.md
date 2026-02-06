# Factorio AI Agent - Goal Achievement Lifecycle

This document describes the operational lifecycle of how the AI agent achieves goals in Factorio, from high-level planning to low-level execution.

---

## Table of Contents

1. [Lifecycle Overview](#lifecycle-overview)
2. [Goal Hierarchy](#goal-hierarchy)
3. [Planning Phase](#planning-phase)
4. [Execution Phase](#execution-phase)
5. [Monitoring & Adaptation](#monitoring--adaptation)
6. [Example Walkthrough](#example-walkthrough)
7. [State Machine](#state-machine)
8. [Decision Loop](#decision-loop)

---

## Lifecycle Overview

### The Big Picture

```
┌─────────────────────────────────────────────────┐
│  1. GOAL SETTING                                │
│     "Automate green science production"        │
└──────────────────┬──────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────┐
│  2. GOAL ANALYSIS & DECOMPOSITION               │
│     Break down into sub-goals                   │
│     • Set up iron smelting                      │
│     • Set up copper smelting                    │
│     • Build gear production                     │
│     • Build circuit production                  │
│     • Assemble science packs                    │
└──────────────────┬──────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────┐
│  3. RESOURCE DISCOVERY                          │
│     Find what's needed                          │
│     • Locate iron ore patches                   │
│     • Locate copper ore patches                 │
│     • Check available inventory                 │
│     • Identify research requirements            │
└──────────────────┬──────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────┐
│  4. PLANNING                                    │
│     Design the solution                         │
│     • Zone layout (where to build)              │
│     • Building placement (what goes where)      │
│     • Production ratios (how many of each)      │
│     • Dependencies (what needs what)            │
└──────────────────┬──────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────┐
│  5. EXECUTION                                   │
│     Take actions in the game                    │
│     • Move to locations                         │
│     • Mine resources                            │
│     • Craft prerequisite items                  │
│     • Place buildings                           │
│     • Connect with belts/inserters              │
│     • Configure recipes                         │
└──────────────────┬──────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────┐
│  6. MONITORING                                  │
│     Check if it's working                       │
│     • Measure production rates                  │
│     • Detect bottlenecks                        │
│     • Identify failures                         │
└──────────────────┬──────────────────────────────┘
                   │
                   │   ┌─────────────────────┐
                   │   │  Issues detected?   │
                   └───►  Yes: ADAPT          │
                       │  No: Continue        │
                       └──────┬───────┬───────┘
                              │       │
                   ┌──────────┘       └──────────┐
                   │                             │
┌──────────────────▼──────────────────┐    ┌────▼─────────┐
│  7. ADAPTATION                      │    │  8. SUCCESS  │
│     Fix problems                    │    │     Goal     │
│     • Expand capacity               │    │   Achieved!  │
│     • Reroute logistics             │    └──────────────┘
│     • Add missing buildings         │
│     • Handle resource depletion     │
└──────────────────┬──────────────────┘
                   │
                   └─────► Back to MONITORING
```

---

## Goal Hierarchy

Goals exist at multiple levels of abstraction.

### Level 1: Strategic Goals (High-Level)

**Examples**:
- "Launch a rocket"
- "Automate green science production"
- "Set up oil processing"

**Characteristics**:
- Long-term (minutes to hours)
- Requires multiple sub-goals
- Player-facing (what player asks for)

---

### Level 2: Tactical Goals (Mid-Level)

**Examples** (for "Automate green science"):
- "Set up iron plate production"
- "Set up copper plate production"
- "Build gear production line"
- "Build electronic circuit production"
- "Assemble automation science packs"

**Characteristics**:
- Medium-term (seconds to minutes)
- Specific production chains
- Derived from strategic goals

---

### Level 3: Operational Goals (Low-Level)

**Examples** (for "Set up iron plate production"):
- "Find iron ore patch"
- "Place miner on iron ore"
- "Place furnace near miner"
- "Connect miner to furnace with inserter"
- "Add fuel to miner and furnace"
- "Place output chest at furnace"

**Characteristics**:
- Short-term (seconds)
- Concrete actions
- Directly executable

---

### Level 4: Primitive Actions (Lowest-Level)

**Examples**:
- "Move to position (125, -45)"
- "Mine tree at (103, 51)"
- "Craft 5 stone furnaces"
- "Place stone-furnace at (102, 50) facing north"
- "Insert 10 coal into entity #12345"

**Characteristics**:
- Immediate (< 1 second to few seconds)
- Single tool calls
- Map directly to game actions

---

### Goal Tree Example

```
[Strategic] Launch Rocket
├─ [Tactical] Automate all science production
│  ├─ [Tactical] Automate green science
│  │  ├─ [Operational] Build iron smelting zone
│  │  │  ├─ [Operational] Find iron ore
│  │  │  │  └─ [Action] tool: find_nearest_resource(iron-ore)
│  │  │  ├─ [Operational] Place miner
│  │  │  │  ├─ [Action] tool: move_to(125, -45)
│  │  │  │  └─ [Action] tool: place_entity(burner-mining-drill, ...)
│  │  │  └─ [Operational] Place furnace
│  │  │     ├─ [Action] tool: move_to(120, -45)
│  │  │     └─ [Action] tool: place_entity(stone-furnace, ...)
│  │  ├─ [Operational] Build copper smelting zone
│  │  └─ [Operational] Build gear production
│  ├─ [Tactical] Automate red science
│  └─ [Tactical] Automate blue science
└─ [Tactical] Build rocket silo
```

---

## Planning Phase

### Step 1: Goal Understanding

**LLM Reasoning**:
```
Goal: "Automate green science production"

Let me understand what this means:
- Query recipe for automation-science-pack
- Result: needs 1 copper-plate + 1 iron-gear-wheel
- Query recipe for iron-gear-wheel
- Result: needs 2 iron-plate

So I need:
1. Copper plates (from copper ore)
2. Iron plates (from iron ore)
3. Iron gears (crafted from iron plates)
4. Assembler to combine them into science packs
```

**Tools Used**:
- `get_recipe("automation-science-pack")`
- `get_recipe("iron-gear-wheel")`
- `trace_production_chain("automation-science-pack")` (graph tool)

---

### Step 2: Dependency Analysis

**LLM Reasoning**:
```
Production chain:
  Iron Ore → [Smelting] → Iron Plates
                              ↓
                     [Assembling] → Iron Gears
                                      ↓
  Copper Ore → [Smelting] → Copper Plates
                              ↓
                        [Assembling] → Automation Science Packs

Dependencies:
- Need iron ore patch
- Need copper ore patch
- Need coal for fuel
- Need assembling-machine (check if unlocked)
- Need research: automation (check if researched)
```

**Tools Used**:
- `trace_production_chain("automation-science-pack")`
- `get_research_status()`
- `list_available_entities()`

---

### Step 3: Resource Discovery

**LLM Reasoning**:
```
Let me find resources:
- Find nearest iron ore patch: Found at (125, -45), 45000 ore
- Find nearest copper ore patch: Found at (80, 60), 30000 ore
- Find nearest coal: Found at (50, -20), 15000 coal

Check inventory:
- Have: 5 burner-mining-drills, 5 stone-furnaces, 10 burner-inserters
- Need to craft: assembling-machine-1 (need automation research first)

Research status:
- Automation: Not researched
- Available to research: Yes
```

**Tools Used**:
- `find_nearest_resource("iron-ore")`
- `find_nearest_resource("copper-ore")`
- `find_nearest_resource("coal")`
- `get_player_info()` (check inventory)
- `get_research_status()`

---

### Step 4: Sub-Goal Generation

**LLM Creates Task List**:

```
Main Goal: Automate green science production

Sub-goals (in order):
1. ✅ PREREQ: Research automation technology
   - Requires: 10 automation science packs (manual crafting)
   - Status: Not started

2. ⏳ Build iron smelting zone
   - Location: Near iron ore (125, -45)
   - Buildings: 2 miners, 4 furnaces, inserters, chests
   - Status: Not started

3. ⏳ Build copper smelting zone
   - Location: Near copper ore (80, 60)
   - Buildings: 1 miner, 2 furnaces, inserters, chests
   - Status: Not started

4. ⏳ Build iron gear production
   - Location: Near iron smelting zone
   - Buildings: 1 assembler, inserters, chests
   - Status: Not started

5. ⏳ Build green science assembly
   - Location: Central area
   - Buildings: 1 assembler, inserters, chests
   - Status: Not started

6. ⏳ Validate production
   - Check: Producing >1 science pack per second
   - Status: Not started
```

**Tools Used**:
- Internal reasoning (LLM generates plan)
- Can use `find_research_path("automation")` to understand prerequisites

---

### Step 5: Zone Planning

**LLM Reasoning**:
```
I'll create zones for organization:

Zone 1: "Iron Smelting Zone"
- Location: (120, -45) to (140, -35)
- Purpose: Smelt iron ore into iron plates
- Layout:
  [Iron Ore Patch]
       ↓
  [Miner] → [Inserter] → [Furnace] → [Inserter] → [Chest]
  [Miner] → [Inserter] → [Furnace] → [Inserter] → [Chest]
                         [Furnace]
                         [Furnace]

Zone 2: "Copper Smelting Zone"
- Location: (75, 55) to (90, 70)
- Purpose: Smelt copper ore into copper plates
- Similar layout

Zone 3: "Green Science Production"
- Location: (100, 0) to (120, 20)
- Purpose: Assemble green science packs
- Layout:
  [Iron Plate Chest] → [Inserter] → [Assembler (gears)] → [Inserter] → [Gear Chest]
                                                                            ↓
  [Copper Plate Chest] → [Inserter] → [Assembler (science)] ← [Inserter] ┘
                                            ↓
                                       [Science Chest]
```

**Tools Used**:
- Internal reasoning for spatial planning
- Could use `scan_area()` to check if locations are clear

---

## Execution Phase

### Execution Loop for Each Sub-Goal

**Structure**:
```
FOR EACH sub-goal in priority order:
  1. Navigate to location
  2. Clear obstacles (trees, rocks)
  3. Place buildings in sequence
  4. Connect buildings (inserters, belts)
  5. Add fuel/configure
  6. Validate placement
  7. Update graph
  8. Move to next sub-goal
```

---

### Example: Execute "Build iron smelting zone"

**Step 1: Navigate to iron ore patch**

```
LLM Decision:
"I need to go to the iron ore patch at (125, -45). Let me move there."

Action: move_to({x: 125, y: -45})
Execution time: ~15 seconds (walking)
Result: ✅ Arrived at (124.8, -44.9)
```

---

**Step 2: Check if location is suitable**

```
LLM Decision:
"Let me scan the area to see what's here."

Action: scan_area({center: {x: 125, y: -45}, radius: 20})
Result:
  - Iron ore tiles: 45 tiles (good!)
  - Trees: 8 trees in the way
  - Rocks: 2 rocks
  - Buildings: None

LLM: "I need to clear trees and rocks first."
```

---

**Step 3: Clear obstacles**

```
FOR EACH tree/rock:
  LLM Decision: "Mining tree at (126, -44)"
  Action: mine_entity(tree_entity_id)
  Time: ~2 seconds per tree
  Result: ✅ Tree removed, wood added to inventory

Cleared: 8 trees, 2 rocks
Time: ~20 seconds
```

---

**Step 4: Place first miner**

```
LLM Decision:
"I'll place a miner on the iron ore at (125, -45) facing north."

Action: check_can_place({
  name: "burner-mining-drill",
  position: {x: 125, y: -45},
  direction: "north"
})
Result: ✅ Can place

Action: place_entity({
  name: "burner-mining-drill",
  position: {x: 125, y: -45},
  direction: "north"
})
Result: ✅ Placed, entity_id: 12320

Graph Update:
  - Create Building node (id: 12320, type: miner)
  - Create MINES_FROM relationship to ResourcePatch
  - Assign to Zone "Iron Smelting"
```

---

**Step 5: Add fuel to miner**

```
LLM Decision:
"Miner needs fuel. Let me insert coal."

Action: insert_item({
  entity_id: 12320,
  items: [{name: "coal", count: 10}],
  inventory_type: "fuel"
})
Result: ✅ Inserted 10 coal

Miner status: Working, mining iron ore
```

---

**Step 6: Place furnace nearby**

```
LLM Decision:
"I'll place a furnace to smelt the iron ore. It should be near the miner output.
Based on entity_info, miner outputs on the south side. I'll place furnace at (125, -43)."

Action: place_entity({
  name: "stone-furnace",
  position: {x: 125, y: -43},
  direction: "north"
})
Result: ✅ Placed, entity_id: 12330

Graph Update:
  - Create Building node (id: 12330, type: furnace)
  - Assign to Zone "Iron Smelting"
  - Will create FEEDS_INTO after inserter placed
```

---

**Step 7: Connect miner to furnace with inserter**

```
LLM Decision:
"I need an inserter to move iron ore from miner to furnace.
Miner output: south side (125, -44.5)
Furnace input: north side (125, -43.5)
Inserter position: (125, -44) facing south"

Action: place_entity({
  name: "burner-inserter",
  position: {x: 125, y: -44},
  direction: "south"
})
Result: ✅ Placed, entity_id: 12325

Action: insert_item({
  entity_id: 12325,
  items: [{name: "coal", count: 5}]
})
Result: ✅ Fueled

Graph Update:
  - Create FEEDS_INTO: Miner(12320) → Furnace(12330)
  - Relationship properties: {item: "iron-ore", connection_type: "inserter"}
```

---

**Step 8: Configure furnace**

```
LLM Decision:
"Furnace needs fuel and will automatically smelt iron ore to iron plates."

Action: insert_item({
  entity_id: 12330,
  items: [{name: "coal", count: 10}],
  inventory_type: "fuel"
})
Result: ✅ Fueled

Graph Update:
  - Add CONSUMES relationship: Furnace → Item(iron-ore)
  - Add PRODUCES relationship: Furnace → Item(iron-plate)
```

---

**Step 9: Place output chest**

```
LLM Decision:
"I need a chest to collect iron plates. Furnace outputs on east/west sides.
I'll place chest at (126, -43) and add inserter."

Action: place_entity({name: "wooden-chest", position: {x: 126, y: -43}})
Result: ✅ Placed, entity_id: 12340

Action: place_entity({
  name: "burner-inserter",
  position: {x: 125.5, y: -43},
  direction: "east"
})
Result: ✅ Placed, entity_id: 12335

Action: insert_item({entity_id: 12335, items: [{name: "coal", count: 5}]})
Result: ✅ Fueled

Graph Update:
  - Create FEEDS_INTO: Furnace(12330) → Chest(12340)
```

---

**Step 10: Validate**

```
LLM Decision:
"Let me check if everything is working."

Action: get_entity_details({entity_id: 12330})
Result:
  - Status: "working"
  - Recipe: "iron-plate"
  - Fuel: 9 coal remaining
  - Input: 2 iron-ore
  - Output: 0 iron-plate (just started)
  - Crafting progress: 0.25

LLM: "✅ Furnace is working! Iron ore is being smelted."

Action: Wait 10 seconds and check again
Result:
  - Output: 3 iron-plate
  - Production rate: ~0.9 plates/second

LLM: "✅ First iron smelter is operational!"
```

---

**Step 11: Repeat for more capacity**

```
LLM Decision:
"One furnace isn't enough. I'll place 3 more furnaces in parallel.
This will give me ~4 plates/second which should be sufficient for green science."

[Repeat steps 6-9 for furnaces at (128, -43), (131, -43), (134, -43)]
```

---

**Step 12: Mark sub-goal complete**

```
LLM:
"✅ Sub-goal complete: Iron smelting zone built
   - 2 miners producing iron ore
   - 4 furnaces smelting to iron plates
   - Output chest collecting plates
   - Production rate: ~4 plates/second"

Update task list:
1. ✅ Research automation (completed earlier)
2. ✅ Build iron smelting zone (JUST COMPLETED)
3. ⏳ Build copper smelting zone (NEXT)
4. ⏳ Build iron gear production
5. ⏳ Build green science assembly
```

---

### Continue with remaining sub-goals...

The process repeats for:
- Copper smelting zone (similar to iron)
- Gear production (assembler + inserters)
- Green science assembly (final assembler)

---

## Monitoring & Adaptation

### Continuous Monitoring

**Every 30-60 seconds** while goal is active:

```
LLM checks:
1. Production rates (are we making enough?)
2. Bottlenecks (is anything starved or backed up?)
3. Resource depletion (are ore patches running low?)
4. Failures (any buildings stopped?)
5. Goal progress (are we getting closer?)
```

**Tools Used**:
- `get_production_stats("iron-plate")`
- `get_production_stats("automation-science-pack")`
- `find_bottlenecks("Iron Smelting Zone")`
- `get_zone_buildings("Iron Smelting Zone")`

---

### Example Monitoring Check

```
LLM Decision:
"Let me check how green science production is going."

Action: get_production_stats({
  item_name: "automation-science-pack",
  timeframe: "1m"
})

Result:
  production: {total: 45, rate: 0.75/s}
  consumption: {total: 0, rate: 0/s}  # Not being consumed yet
  net_rate: 0.75/s

LLM: "Production rate is 0.75/s. Goal is >1.0/s. Let me find the bottleneck."

Action: find_bottlenecks({threshold: 0.7})

Result:
  bottlenecks: [
    {
      entity_id: 12348,
      type: "assembling-machine-1",
      recipe: "iron-gear-wheel",
      efficiency: 0.45,
      issue: "no-input",
      missing_items: ["iron-plate"]
    }
  ]

LLM: "Aha! The gear assembler is starved for iron plates. Let me check iron production."

Action: get_production_stats({item_name: "iron-plate"})
Result:
  production: {rate: 4.0/s}
  consumption: {rate: 4.5/s}
  net_rate: -0.5/s  # SHORTAGE!

LLM: "Iron plate production is insufficient. I need to expand the iron smelting zone."
```

---

### Adaptation Response

**When issues detected, LLM adapts:**

```
LLM Decision:
"Iron production shortage. I'll add 2 more furnaces to iron smelting zone."

Actions:
1. Navigate to iron smelting zone
2. Find available space near existing furnaces
3. Place 2 more furnaces with inserters
4. Add fuel
5. Validate new production rate

Result:
  Iron production: 4.0 → 6.0 plates/s
  Net rate: -0.5 → +1.5 plates/s (surplus)

LLM: "✅ Issue resolved. Iron production expanded."

Wait 60 seconds and re-check bottlenecks...

Result: Gear assembler now working at 95% efficiency
Science production: 0.75 → 1.2/s

LLM: "✅ Goal achieved! Green science is producing >1.0/s"
```

---

## Example Walkthrough: "Automate Green Science"

### Complete Timeline

**T=0s: Goal Set**
```
User: "Automate green science production"
LLM: "Understood. Let me analyze what's needed..."
```

**T=5s: Planning Complete**
```
LLM has:
- Analyzed recipes
- Identified resource needs
- Created sub-goal list
- Planned zones
```

**T=10s: Begin Execution**
```
Sub-goal 1: Research automation
LLM: "I need to manually craft 10 science packs to research automation."
Actions: Craft copper plates → Craft gears → Craft science → Research
Time: ~60 seconds
Status: ✅ Automation researched
```

**T=70s: Build Iron Smelting**
```
Sub-goal 2: Build iron smelting zone
Actions:
  - Navigate to iron ore (15s)
  - Clear trees (20s)
  - Place 2 miners (10s)
  - Place 4 furnaces (20s)
  - Place inserters and chests (30s)
  - Fuel everything (10s)
  - Validate (5s)
Time: ~110 seconds
Status: ✅ Iron smelting operational (4.0 plates/s)
```

**T=180s: Build Copper Smelting**
```
Sub-goal 3: Build copper smelting zone
[Similar process to iron]
Time: ~90 seconds
Status: ✅ Copper smelting operational (2.0 plates/s)
```

**T=270s: Build Gear Production**
```
Sub-goal 4: Build iron gear production
Actions:
  - Navigate to assembly area
  - Craft assembling-machine-1
  - Place assembler
  - Place input chest for iron plates
  - Place output chest for gears
  - Add inserters
  - Set recipe to iron-gear-wheel
Time: ~60 seconds
Status: ✅ Gear production operational (1.0 gears/s)
```

**T=330s: Build Science Assembly**
```
Sub-goal 5: Build green science assembly
Actions:
  - Place assembler
  - Connect to gear chest and copper plate chest
  - Place output chest for science packs
  - Add inserters
  - Set recipe to automation-science-pack
Time: ~60 seconds
Status: ✅ Science assembly operational (0.75 packs/s)
```

**T=390s: Monitor & Detect Issue**
```
Sub-goal 6: Validate production
LLM: "Production is only 0.75/s, target is >1.0/s. Checking bottlenecks..."
Status: ⚠️ Issue detected (iron shortage)
```

**T=420s: Adapt & Fix**
```
LLM: "Expanding iron production..."
Actions:
  - Add 2 more furnaces to iron zone
Time: ~30 seconds
Status: ✅ Iron production increased to 6.0/s
```

**T=450s: Re-validate**
```
LLM: "Checking production again..."
Result: 1.2 science packs/s (exceeds target!)
Status: ✅ Goal achieved!
```

**T=480s: Goal Complete**
```
LLM: "🎉 Goal complete! Green science production is automated at 1.2 packs/second."

Graph state:
  - 3 zones created
  - 15 buildings placed
  - 12 production relationships
  - All buildings >85% efficiency
```

---

## State Machine

The agent operates as a state machine for each goal:

```
                    ┌─────────────┐
                    │   IDLE      │
                    └──────┬──────┘
                           │ Goal received
                           ▼
                    ┌─────────────┐
                    │  ANALYZING  │──────┐
                    └──────┬──────┘      │ Dependencies
                           │             │ not met
                           │ Analysis    │
                           │ complete    │
                           ▼             │
                    ┌─────────────┐      │
                    │  PLANNING   │      │
                    └──────┬──────┘      │
                           │             │
                           │ Plan ready  │
                           ▼             │
                    ┌─────────────┐      │
          ┌────────►│  EXECUTING  │      │
          │         └──────┬──────┘      │
          │                │             │
          │                │ Sub-goal    │
          │                │ complete    │
          │                ▼             │
          │         ┌─────────────┐      │
          │         │ MONITORING  │      │
          │         └──────┬──────┘      │
          │                │             │
          │         ┌──────┴──────┐      │
          │         │             │      │
          │    Issue found    All good   │
          │         │             │      │
          │         ▼             │      │
          │  ┌─────────────┐     │      │
          └──┤  ADAPTING   │     │      │
             └─────────────┘     │      │
                                 │      │
                          More sub-goals?
                                 │      │
                           ┌─────┴──────┤
                           │            │
                          Yes          No
                           │            │
                           └─► Loop     ▼
                                 ┌─────────────┐
                                 │  SUCCESS    │
                                 └─────────────┘
```

**States**:

1. **IDLE**: Waiting for goal
2. **ANALYZING**: Understanding requirements
3. **PLANNING**: Creating sub-goals and plan
4. **EXECUTING**: Taking actions in game
5. **MONITORING**: Checking if things work
6. **ADAPTING**: Fixing issues
7. **SUCCESS**: Goal achieved
8. **FAILED**: Goal cannot be achieved (rare)

---

## Decision Loop

**The core agent loop (runs every 1-5 seconds):**

```rust
async fn decision_loop() {
    loop {
        // 1. Get current state
        let game_state = get_game_state().await?;
        let goal_state = get_goal_state().await?;

        // 2. Determine what to do
        let context = build_llm_context(&game_state, &goal_state);
        let decision = llm.decide(context).await?;

        // 3. Execute decision (may call multiple tools)
        let result = execute_decision(decision).await?;

        // 4. Update graph and memory
        update_graph_from_result(&result).await?;
        update_goal_progress(&result).await?;

        // 5. Check if goal achieved
        if goal_achieved(&goal_state) {
            celebrate_and_set_next_goal().await?;
        }

        // 6. Wait before next iteration
        tokio::time::sleep(Duration::from_secs(2)).await;
    }
}
```

**Detailed Loop**:

```
┌───────────────────────────────────────────────┐
│  DECISION LOOP (every 2 seconds)              │
├───────────────────────────────────────────────┤
│                                               │
│  1. Context Gathering (200ms)                 │
│     ├─ Get player state (position, inventory)│
│     ├─ Get current goal status               │
│     ├─ Get recent actions and results        │
│     └─ Query relevant graph data             │
│                                               │
│  2. LLM Reasoning (1-3 seconds)               │
│     ├─ Analyze current state                 │
│     ├─ Determine next action                 │
│     ├─ Call tools as needed                  │
│     └─ Generate action plan                  │
│                                               │
│  3. Action Execution (varies)                 │
│     ├─ Send action to mod                    │
│     ├─ Wait for completion                   │
│     └─ Receive result                        │
│                                               │
│  4. State Update (100ms)                      │
│     ├─ Update graph database                 │
│     ├─ Update goal progress                  │
│     └─ Log decision and result               │
│                                               │
│  5. Goal Check (50ms)                         │
│     ├─ Is sub-goal complete?                 │
│     ├─ Is main goal complete?                │
│     └─ Need to adapt?                        │
│                                               │
└───────────────────────────────────────────────┘
         │
         └─► Repeat
```

---

## Key Insights

### 1. **Hierarchical Planning**
- Strategic → Tactical → Operational → Actions
- Allows LLM to work at appropriate abstraction level
- Can replan at any level if needed

### 2. **Continuous Monitoring**
- Don't assume plans work perfectly
- Check production rates, detect bottlenecks
- Adapt when reality differs from plan

### 3. **Graph as Memory**
- Graph stores "what was built" (persistent memory)
- LLM can query graph to understand current state
- Don't need to remember everything in LLM context

### 4. **Incremental Progress**
- Break big goals into small sub-goals
- Each sub-goal is achievable in minutes
- Clear success criteria for each

### 5. **Failure Recovery**
- Actions may fail (blocked placement, no resources)
- LLM can try alternatives (find different location, craft needed items)
- Retry with adaptation, not blind retry

---

## Summary

**Goal Lifecycle in a Nutshell**:

1. **Receive Goal** → "Automate green science"
2. **Analyze** → Understand recipes, dependencies
3. **Plan** → Break into sub-goals, design zones
4. **Execute** → Build infrastructure step by step
5. **Monitor** → Check if it's working
6. **Adapt** → Fix bottlenecks, expand capacity
7. **Complete** → Achieve goal, move to next

**Time Scale**:
- Strategic goals: Hours (launch rocket)
- Tactical goals: Minutes (automate green science)
- Operational goals: Seconds to minutes (build zone)
- Actions: Seconds (place building)

**Key to Success**:
- Break down complexity
- Execute incrementally
- Monitor continuously
- Adapt when needed
- Use graph as persistent memory

---

*This lifecycle provides a framework for the AI to tackle goals of any complexity, from simple tasks to the ultimate goal of launching a rocket.*
