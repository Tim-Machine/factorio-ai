# Multi-Agent Workflow

This document describes the complete workflow for the multi-agent Factorio AI system, from goal setting through execution and iteration.

---

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    OVERSEER AGENT                           │
│          (Goal Setter & Final Decision Maker)               │
└─────────┬───────────────────────────────────────────┬───────┘
          │                                           │
          │ 1. Delegate Goal                          │ 7. Monitor Results
          ▼                                           │
┌─────────────────────────────────────────────────────▼───────┐
│                    PLANNER AGENT                            │
│               (Creates Detailed Plans)                      │
└─────────┬───────────────────────────────────────────────────┘
          │
          │ 2. Submit Plan for Review
          │
          ├────────────┬────────────┬────────────┬────────────┐
          ▼            ▼            ▼            ▼            │
     ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────────┐    │
     │Efficiency│ │Logistics│ │Root Cause│ │ Visionary   │    │
     │ Critic  │ │ Critic  │ │ Critic  │ │  Critic     │    │
     └────┬────┘ └────┬────┘ └────┬────┘ └──────┬──────┘    │
          │           │           │              │            │
          │ 3. Review Plan in Parallel           │            │
          │           │           │              │            │
          └───────────┴───────────┴──────────────┘            │
                      │                                       │
          4. Submit Arguments (Vote + Reasoning)              │
                      │                                       │
                      ▼                                       │
          ┌──────────────────────────┐                       │
          │   OVERSEER AGENT         │                       │
          │   (Weighs Arguments)     │                       │
          └──────────┬───────────────┘                       │
                     │                                        │
          5. Make Decision                                    │
                     │                                        │
        ┌────────────┼────────────┐                          │
        │            │            │                          │
    APPROVE      REJECT       REVISE/INVESTIGATE             │
        │            │            │                          │
        │            └────────────┴──────────────────────────┘
        │                         (Back to Planner)
        ▼
┌──────────────────────────────┐
│      EXECUTOR AGENT          │
│   (Executes Approved Plan)   │
└──────────────┬───────────────┘
               │
               │ 6. Report Results
               ▼
          (Back to Overseer)
```

---

## 📋 Detailed Workflow Steps

### Step 0: Initialization

**Trigger:** Game starts or previous goal completes

**Overseer Actions:**
1. Query current game state
2. Assess factory status
3. Determine next goal based on:
   - Current objective (from user or AI strategy)
   - Factory capabilities
   - Research status
   - Resource availability

**Output:** Goal statement

**Example:**
```json
{
  "goal": "Automate iron plate production",
  "success_criteria": {
    "production_rate_min": "100 plates/min",
    "automated": true,
    "zone_created": true
  },
  "priority": "high",
  "context": "Need iron for red science automation"
}
```

---

### Step 1: Overseer Delegates to Planner

**Message:** Overseer → Planner

```json
{
  "message_type": "delegate_goal",
  "from": "overseer",
  "to": "planner",
  "goal": {
    "description": "Automate iron plate production",
    "success_criteria": {...},
    "constraints": {
      "time_budget": "300 seconds",
      "action_budget": 50
    }
  },
  "context": {
    "current_state": "Manual iron production, no automation",
    "available_resources": "500 iron plates in inventory",
    "research_status": "automation researched"
  }
}
```

**Planner Actions:**
1. Receive goal
2. Query game state extensively
3. Analyze current infrastructure
4. Design plan to achieve goal
5. Submit plan for review

---

### Step 2: Planner Creates and Submits Plan

**Planner Process:**

1. **Analysis Phase** (1-2s)
   - Query current state (inventory, buildings, production)
   - Check graph (existing zones, production chains)
   - Verify prerequisites (tech unlocked, items available)

2. **Design Phase** (2-3s)
   - Break down goal into concrete steps
   - Calculate resource requirements
   - Determine optimal locations
   - Establish step dependencies

3. **Documentation Phase** (1s)
   - Write clear step-by-step plan
   - Explain reasoning
   - State assumptions

**Message:** Planner → Critic Pool

```json
{
  "message_type": "plan_proposal",
  "from": "planner",
  "to": "critic_pool",
  "plan": {
    "id": "plan_001",
    "goal": "Automate iron plate production",
    "approach": "Build mining drill → furnace array → belt connection",
    "steps": [
      {
        "id": 1,
        "action": "find_iron_ore",
        "tool": "find_nearest_resource",
        "parameters": {"resource_type": "iron-ore"},
        "dependencies": [],
        "reason": "Locate iron resource patch for mining"
      },
      {
        "id": 2,
        "action": "move_to_iron",
        "tool": "move_to",
        "parameters": {"position": "${step_1.result.patch.center}"},
        "dependencies": [1],
        "reason": "Move to iron patch to place drill"
      },
      {
        "id": 3,
        "action": "craft_drill",
        "tool": "craft_item",
        "parameters": {"recipe": "burner-mining-drill", "count": 1},
        "dependencies": [],
        "reason": "Need drill to automate mining"
      },
      {
        "id": 4,
        "action": "place_drill",
        "tool": "place_entity",
        "parameters": {
          "name": "burner-mining-drill",
          "position": "${step_1.result.patch.center}",
          "direction": "north"
        },
        "dependencies": [2, 3],
        "reason": "Place drill on iron patch"
      },
      {
        "id": 5,
        "action": "place_furnaces",
        "tool": "place_entity",
        "parameters": {
          "name": "stone-furnace",
          "position": "${step_4.position + offset(5, 0)}",
          "count": 4
        },
        "dependencies": [4],
        "reason": "1 drill feeds 2-4 furnaces optimally"
      },
      // ... more steps ...
    ],
    "resources_required": {
      "burner-mining-drill": 1,
      "stone-furnace": 4,
      "transport-belt": 15,
      "burner-inserter": 6,
      "coal": 50
    },
    "expected_time": "180 seconds",
    "expected_output": "100+ iron plates/min automated"
  },
  "reasoning": "Simplest automation setup. 1 burner drill produces ~30 ore/min, feeding 4 furnaces gives ~30 plates/min initially. Can expand by adding more drills later.",
  "assumptions": [
    "Iron patch within 200 tiles",
    "Have materials to craft drill and furnaces",
    "Coal available for fuel"
  ]
}
```

---

### Step 3: Critics Review Plan (Parallel)

**Timing:** All 4 critics review **simultaneously** (parallel execution)

Each critic:
1. Receives the plan
2. Queries data relevant to their focus area
3. Evaluates plan against their criteria
4. Formulates vote + argument
5. Submits review to Overseer

**Critic 1: Efficiency Critic**

```json
{
  "critic": "efficiency_critic",
  "plan_id": "plan_001",
  "vote": "YAY",
  "argument": "Resource allocation is efficient. 1 burner drill feeds 4 furnaces at ~1:4 ratio (slightly over-capacity but acceptable buffer). Material cost is 65 iron total for 30+ plates/min sustained output. Good ROI. Layout is compact.",
  "concerns": [],
  "data_points": [
    "Burner drill: 0.525 ore/s = 31.5 ore/min",
    "Stone furnace: 0.3125 ore/s input = 18.75 ore/min",
    "4 furnaces consume: 75 ore/min (2.4x drill output - slightly over but allows for productivity)",
    "Cost: 1 drill (10 iron) + 4 furnaces (20 iron) + belts (15 iron) = 45 iron",
    "Output: 30 plates/min sustained"
  ]
}
```

**Critic 2: Logistics Critic**

```json
{
  "critic": "logistics_critic",
  "plan_id": "plan_001",
  "vote": "YAY",
  "argument": "Plan is buildable. Assumes iron patch within 200 tiles (typical). Build sequence is logical: craft → move → place. All items are craftable with starting resources. Belt distances are reasonable (<50 tiles estimated). No obvious collision issues.",
  "concerns": [
    "Plan assumes we have coal for fuel - should verify",
    "Step 5 uses formula syntax ${step_4.position + offset} - executor needs to resolve this"
  ],
  "data_points": [
    "Inventory check: iron-plate: 500 (sufficient)",
    "Craftable: burner-drill requires 9 iron + 3 stone (✓)",
    "Craftable: furnace requires 5 stone (need to verify stone availability)",
    "Player reach: 10 tiles (sufficient for local building)"
  ],
  "alternative": null
}
```

**Critic 3: Root Cause Critic**

```json
{
  "critic": "root_cause_critic",
  "plan_id": "plan_001",
  "vote": "YAY",
  "argument": "Problem diagnosis is correct. Goal is 'automate iron production' and plan delivers exactly that - converts manual mining to automated mining + smelting. No existing automation detected (verified via graph query). Prerequisites met: automation research completed, have resources. This addresses the actual need.",
  "concerns": [],
  "data_points": [
    "Current iron production: 0 automated plates/min",
    "Goal: 100+ automated plates/min",
    "Gap: Need to build automation from scratch",
    "Automation tech: researched ✓",
    "Existing iron automation: None (graph query returned 0 results)",
    "Bottleneck: No automation exists (not a scaling issue)"
  ],
  "root_cause_analysis": "Core problem is complete lack of automation. Plan correctly addresses root cause by building first automated production.",
  "alternative": null
}
```

**Critic 4: Visionary Critic**

```json
{
  "critic": "visionary_critic",
  "plan_id": "plan_001",
  "game_phase": "EARLY GAME",
  "leniency_mode": "LENIENT",
  "vote": "YAY",
  "argument": "Early game phase detected (automation researched, oil not yet). Plan location strategy is not detailed - only says 'at iron patch center'. This could be problematic if patch is on oil field or in bad location. HOWEVER, in early game, speed matters more than optimal positioning. Approve with future task to relocate if needed.",
  "concerns": [
    "Location not fully specified - depends on find_nearest_resource result",
    "Could end up building on future oil field (unknown until scanned)",
    "Layout is simple linear - won't scale to 10x (but fine for early game)"
  ],
  "data_points": [
    "Game phase: EARLY GAME (automation researched, oil-processing 3 techs away)",
    "Research status: automation ✓, oil-processing ✗",
    "Time to oil unlock: ~40-60 minutes estimated",
    "Current production scale: starter level (30 plates/min target)"
  ],
  "criticality": "INFO",
  "future_task": {
    "description": "Review iron automation location after oil processing research",
    "reason": "Verify not blocking oil infrastructure. Relocate if necessary.",
    "priority": "low",
    "trigger": "oil-processing research completed"
  },
  "alternative": null
}
```

---

### Step 4: Overseer Reviews Arguments and Decides

**Overseer Process:**

1. **Receive all critic reviews** (waits for all 4)
2. **Analyze vote distribution**:
   - 4 YAY, 0 NAY: Strong consensus
   - 3 YAY, 1 NAY: Majority, but investigate dissent
   - 2 YAY, 2 NAY: Split decision, weigh arguments carefully
   - 0 YAY, 4 NAY: Strong rejection

3. **Read all arguments** (votes alone don't decide)
4. **Weigh competing concerns**:
   - Is one critic identifying fundamental flaw?
   - Are concerns minor or major?
   - Do I have additional context?

5. **Query additional data** (if needed)
6. **Make decision**

**Overseer Decision:**

```json
{
  "message_type": "decision",
  "from": "overseer",
  "plan_id": "plan_001",
  "decision": "APPROVE",
  "reasoning": "All four critics approve. Efficiency Critic confirms resource efficiency. Logistics Critic validates buildability (with minor coal concern, but reasonable assumption). Root Cause Critic validates problem diagnosis. Visionary Critic approves with future task (appropriate for early game phase). No fundamental flaws identified. Minor concerns (coal availability, location specificity) are manageable risks.",
  "key_factors": [
    "Unanimous approval from all critics",
    "Problem diagnosis validated (Root Cause)",
    "Early game leniency appropriate (Visionary)",
    "Resource efficiency confirmed (Efficiency)",
    "Buildability verified (Logistics)"
  ],
  "concerns_acknowledged": [
    "Coal availability assumption (minor - common resource)",
    "Location not pre-specified (acceptable - dynamic based on find_nearest)",
    "Linear layout doesn't scale (acceptable in early game)"
  ],
  "future_tasks_accepted": [
    "Review iron automation location when oil processing unlocks"
  ],
  "notes": "Solid first automation plan. Low risk. High value. Execute."
}
```

**Decision sends plan to Executor**

---

### Step 5: Executor Executes Plan

**Message:** Overseer → Executor

```json
{
  "message_type": "execute_plan",
  "from": "overseer",
  "to": "executor",
  "plan": {
    "id": "plan_001",
    "steps": [...],
    "approved_by": "overseer",
    "timestamp": "2026-02-06T10:15:30Z"
  }
}
```

**Executor Process:**

```
FOR EACH STEP in plan.steps (ordered by dependencies):

    1. CHECK DEPENDENCIES
       IF step.dependencies NOT empty:
           FOR EACH dep_id in step.dependencies:
               IF step[dep_id].status != "completed":
                   WAIT or FAIL

    2. EXECUTE ACTION
       result = call_tool(step.tool, step.parameters)

    3. HANDLE RESULT
       IF result.success:
           step.status = "completed"
           step.result = result
           CONTINUE to next step

       ELSE:
           IF retries < 3:
               attempt_recovery(result.error)
               retry_count++
               RETRY step
           ELSE:
               step.status = "failed"
               REPORT failure to Overseer
               HALT execution

    4. VERIFY
       check_expectations(step, result)
       IF discrepancy:
           LOG warning
```

**Example Execution Trace:**

```
[10:15:35] Executing Step 1: find_iron_ore
  → Tool: find_nearest_resource(resource_type="iron-ore")
  → Result: Found patch at (145, -23), 45000 ore
  ✓ Status: completed

[10:15:37] Executing Step 2: move_to_iron
  → Tool: move_to(position=(145, -23), radius=5)
  → Moving... (15 seconds)
  → Result: Arrived at (147, -21), distance=132 tiles
  ✓ Status: completed

[10:15:52] Executing Step 3: craft_drill
  → Tool: craft_item(recipe="burner-mining-drill", count=1)
  → Result: Crafted 1 burner-mining-drill (3.2s crafting time)
  ✓ Status: completed

[10:15:56] Executing Step 4: place_drill
  → Tool: place_entity(name="burner-mining-drill", position=(145, -23))
  → Error: OutOfReach (distance 4.2, reach 3.0)
  → Recovery: Moving closer...
  → Retry: place_entity(name="burner-mining-drill", position=(145, -23))
  → Result: Placed entity_id=12340
  ✓ Status: completed (1 retry)

[10:16:02] Executing Step 5: place_furnaces
  → Tool: place_entity(name="stone-furnace", position=(150, -23))
  → Result: Placed entity_id=12341
  → Tool: place_entity(name="stone-furnace", position=(153, -23))
  → Result: Placed entity_id=12342
  → Tool: place_entity(name="stone-furnace", position=(156, -23))
  → Result: Placed entity_id=12343
  → Tool: place_entity(name="stone-furnace", position=(159, -23))
  → Result: Placed entity_id=12344
  ✓ Status: completed

[... more steps ...]

[10:18:45] Plan Execution Complete
  Total time: 190 seconds
  Steps completed: 12/12
  Steps failed: 0
  Retries: 1
```

---

### Step 6: Executor Reports Results

**Message:** Executor → Overseer

```json
{
  "message_type": "execution_report",
  "from": "executor",
  "to": "overseer",
  "plan_id": "plan_001",
  "status": "completed",
  "summary": {
    "steps_total": 12,
    "steps_completed": 12,
    "steps_failed": 0,
    "execution_time": "190 seconds",
    "retries": 1
  },
  "results": {
    "buildings_placed": [
      {"type": "burner-mining-drill", "id": 12340, "position": {"x": 145, "y": -23}},
      {"type": "stone-furnace", "id": 12341, "position": {"x": 150, "y": -23}},
      {"type": "stone-furnace", "id": 12342, "position": {"x": 153, "y": -23}},
      {"type": "stone-furnace", "id": 12343, "position": {"x": 156, "y": -23}},
      {"type": "stone-furnace", "id": 12344, "position": {"x": 159, "y": -23}}
    ],
    "items_crafted": [
      {"item": "burner-mining-drill", "count": 1},
      {"item": "transport-belt", "count": 15}
    ],
    "zone_created": "Iron Zone 1"
  },
  "issues": [
    "Step 4: OutOfReach error (resolved after moving closer)"
  ],
  "final_state": {
    "iron_production_rate": "32 plates/min",
    "automation_complete": true,
    "fuel_status": "furnaces fueled, drill fueled"
  }
}
```

---

### Step 7: Overseer Monitors & Sets Next Goal

**Overseer Actions:**

1. **Receive execution report**
2. **Verify goal achieved**:
   - Check success criteria
   - Query production stats
   - Validate automation working

3. **Update state**:
   - Mark goal complete
   - Update factory memory (graph sync)
   - Store learned patterns

4. **Determine next goal**:
   - Check master plan
   - Assess current capabilities
   - Set new goal

5. **LOOP back to Step 0** (or pause if no more goals)

**Example Next Goal:**

```json
{
  "goal": "Automate copper plate production",
  "reason": "Need copper for circuits and red science",
  "priority": "high",
  "dependencies_met": true
}
```

---

## 🔀 Decision Tree: Overseer Options

After reviewing critic arguments, Overseer has 4 decision paths:

### Decision 1: APPROVE

**Condition:** Plan is sound, proceed with execution

**Action:**
```
Overseer → Executor: "Execute plan_001"
Executor executes → Reports back
Overseer monitors results → Sets next goal
```

**Example:** All critics approve, no fundamental issues

---

### Decision 2: REJECT

**Condition:** Plan has fundamental flaws, needs completely new plan

**Action:**
```
Overseer → Planner: "Rejected. Reason: [specific issue]. Create new plan."
Planner analyzes feedback → Creates new plan
New plan → Critics (repeat from Step 2)
```

**Example:** Root Cause Critic identifies wrong problem diagnosis

**Message:**
```json
{
  "decision": "REJECT",
  "reasoning": "Root Cause Critic is correct - bottleneck is smelting, not mining. Plan addresses wrong problem. Need completely different approach.",
  "feedback_to_planner": "Don't expand mining. Instead, expand smelting capacity in Iron Zone 1. Add 20 stone furnaces to increase throughput from 150 to 400 plates/min.",
  "new_goal": "Increase smelting capacity in Iron Zone 1"
}
```

---

### Decision 3: REVISE

**Condition:** Plan is mostly good but needs specific changes

**Action:**
```
Overseer → Planner: "Revise. Changes needed: [specific modifications]"
Planner revises plan → Resubmits to Critics
Critics re-review → Back to Overseer
```

**Example:** Logistics Critic identifies missing prerequisite

**Message:**
```json
{
  "decision": "REVISE",
  "reasoning": "Plan is solid overall, but Logistics Critic correctly identifies we're missing coal for fuel. Need to add steps to acquire coal first.",
  "feedback_to_planner": "Add steps before placing furnaces: 1) Find nearest coal patch, 2) Mine 50 coal, 3) Then proceed with furnace placement. Otherwise plan is good.",
  "required_changes": [
    "Insert steps 5a-5b: find and mine coal",
    "Update dependencies: furnace placement depends on coal acquisition"
  ]
}
```

---

### Decision 4: INVESTIGATE

**Condition:** Need more data before deciding

**Action:**
```
Overseer queries additional data
Overseer analyzes results
Overseer makes decision (APPROVE/REJECT/REVISE)
```

**Example:** Critics disagree, need data to determine who's right

**Message:**
```json
{
  "decision": "INVESTIGATE",
  "reasoning": "Root Cause Critic says smelting is bottleneck, but Planner says mining is bottleneck. Need production data to verify which is correct.",
  "queries_to_run": [
    "get_production_stats('iron-ore', '5m') - check raw ore production",
    "get_production_stats('iron-plate', '5m') - check plate output",
    "find_bottlenecks('Iron Zone 1') - identify actual constraint"
  ]
}
```

After investigation:
```json
{
  "investigation_results": {
    "iron_ore_production": "1000 ore/min",
    "iron_plate_production": "150 plates/min",
    "bottleneck_detected": "smelting capacity (8 furnaces can't process 1000 ore/min)"
  },
  "conclusion": "Root Cause Critic was correct. Smelting is the bottleneck.",
  "final_decision": "REJECT",
  "feedback_to_planner": "Create plan to expand smelting, not mining."
}
```

---

## 🔄 Iteration: Planner Receives Feedback

When plan is REJECTED or REVISED, Planner receives feedback and iterates:

### Iteration Process

**1. Receive Feedback**
```json
{
  "from": "overseer",
  "to": "planner",
  "message_type": "revision_request",
  "plan_id": "plan_001",
  "decision": "REVISE",
  "feedback": "Add coal acquisition steps before furnace placement",
  "specific_changes": [...]
}
```

**2. Analyze Feedback**
- Understand what went wrong
- Identify what needs to change
- Query additional data if needed

**3. Revise Plan**
- Incorporate feedback
- Fix identified issues
- Re-verify plan

**4. Resubmit**
- Send revised plan to Critics
- Include changelog explaining what changed

**Revised Plan Submission:**
```json
{
  "message_type": "plan_proposal",
  "plan": {
    "id": "plan_001_v2",
    "previous_version": "plan_001",
    "changes": [
      "Added steps 5a-5b: Find and mine coal",
      "Updated dependencies: Furnace placement now depends on coal acquisition",
      "Estimated time increased from 180s to 210s (coal mining)"
    ]
  },
  // ... full revised plan
}
```

**Iteration Limit:**
- Maximum 3 revision cycles
- If 3rd revision still rejected → Escalate to user or try completely different approach

---

## ⚠️ Error Handling

### Executor Failures

**Scenario 1: Recoverable Error**

Example: "OutOfReach"

```
Action: place_entity(position=(100, 50))
Error: OutOfReach (player at (92, 48), distance 8.2, reach 3.0)

Recovery:
1. move_to(position=(100, 50), radius=3)
2. Retry: place_entity(position=(100, 50))
Result: Success
```

**Scenario 2: Unrecoverable Error**

Example: "PositionBlocked"

```
Action: place_entity(position=(100, 50))
Error: PositionBlocked (water at location)

Recovery attempts:
1. Check if landfill available → No
2. Check alternative position → Plan doesn't specify

Report to Overseer:
"Step 4 failed: Cannot place at (100, 50) - water blocks position.
Plan doesn't specify alternative. Need new plan with different location."

Overseer Decision: REJECT plan, send back to Planner with feedback
```

### Planner Failures

**Scenario: Can't Create Valid Plan**

Example: Goal requires technology not yet researched

```
Goal: "Automate oil processing"
Planner queries: get_research_status()
Result: oil-processing NOT researched

Planner Response:
"Cannot create plan. Goal requires 'oil-processing' technology.
Prerequisites not met. Suggest alternate goal: 'Research oil-processing' first."

Overseer Decision: Accept recommendation, set new goal to research prerequisite tech
```

### Critic Failures

**Scenario: Critics Deadlock**

Example: Multiple revision cycles, no consensus

```
Cycle 1: Critics reject plan (fix X)
Cycle 2: Planner fixes X, critics reject (now Y is wrong)
Cycle 3: Planner fixes Y, critics reject (now X is wrong again)

Overseer detects: Deadlock (circular feedback)

Overseer Action:
1. Analyze underlying issue (are critics disagreeing with each other?)
2. Make executive decision (override critics if necessary)
3. OR simplify goal (break into smaller pieces)
4. OR try completely different approach
```

---

## 📊 State Management

### Shared State

All agents have access to:

```rust
struct SharedState {
    // Current goal
    current_goal: Goal,

    // Current plan (if any)
    current_plan: Option<Plan>,

    // Critic reviews (if any)
    critic_reviews: Vec<CriticReview>,

    // Execution status
    execution_status: Option<ExecutionReport>,

    // External systems
    mod_client: Arc<ModClient>,        // Factorio API
    graph: Arc<Graph>,                  // Neo4j
    telemetry: Arc<TelemetryCollector>, // Metrics

    // Game state cache (avoid redundant queries)
    game_state_cache: GameStateCache,
}
```

### Message Passing

Messages are typed and versioned:

```rust
enum AgentMessage {
    DelegateGoal {
        goal: Goal,
        context: Context,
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
    },
    AllReviews {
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
        results: ExecutionResults,
    },
}
```

---

## 🎯 Example: Complete Workflow

### Scenario: Automate Green Science Production

**Goal:** "Automate green science pack production"

**Overseer (Step 0-1):**
```
Current State: Red science automated, need green science
Goal: Automate green science
Prerequisites:
- automation-2 researched? ✓
- Have assemblers? ✓
- Have iron/copper production? ✓
Delegate to Planner...
```

**Planner (Step 2):**
```
Analyzing goal...
- Green science requires: transport-belt + inserter
- Transport belt requires: iron plates + iron gears
- Inserter requires: iron plates + iron gears + electronic circuits
- Electronic circuits require: copper cables + iron plates

Production chain:
  Iron plates (existing) ─┐
  Copper plates (existing) ─┤
                           │
  Iron gears ← Iron plates ─┤
  Copper cables ← Copper ──┤
  Electronic circuits ← Cables + Iron ─┤
  Inserter ← Circuits + Gears + Iron ─┤
  Transport belt ← Gears + Iron ─┤
  Green science ← Inserter + Belt

Plan:
1. Create "Green Science Zone"
2. Build gear production (2 assemblers)
3. Build cable production (1 assembler)
4. Build circuit production (1 assembler)
5. Build inserter production (1 assembler)
6. Build belt production (1 assembler)
7. Build science pack production (1 assembler)
8. Connect with belts/inserters
9. Feed inputs from iron/copper zones

Submitting plan to critics...
```

**Critics (Step 3):**

**Efficiency Critic:** "NAY - 1 assembler per product will bottleneck. Need 2 assemblers for circuits (high demand). Recalculate ratios."

**Logistics Critic:** "YAY - Location reasonable, items available, build sequence logical."

**Root Cause Critic:** "YAY - Correct diagnosis, green science is next science tier, dependencies properly analyzed."

**Visionary Critic:** "YAY - Game phase MID GAME (oil researched). Zone placement OK. Design scales to 10x with more assemblers. Approve."

**Overseer (Step 4):**
```
Vote: 3 YAY, 1 NAY
Efficiency Critic raises valid point about circuits.
Let me verify...

Query: trace_production_chain("automation-science-pack")
Result: Circuits consumed at 2x rate of other intermediates

Decision: REVISE
Feedback: "Increase circuit production to 2 assemblers (Efficiency Critic correct).
Otherwise plan is solid."
```

**Planner (Iteration):**
```
Revising plan...
- Changed: Step 4 now places 2 circuit assemblers (was 1)
- Updated: Resource requirements (+1 assembler, +materials)
- Updated: Expected time 200s → 220s

Resubmitting to critics...
```

**Critics (Second Review):**

All 4 critics: "YAY"

**Overseer:**
```
Decision: APPROVE
All critics approve revised plan. Execute.
```

**Executor (Step 5-6):**
```
Executing 15 steps...
[Progress bar]
Completed: 15/15 steps
Time: 235 seconds
Result: Green science producing at 1.2 packs/min

Reporting to Overseer...
```

**Overseer (Step 7):**
```
Goal achieved! Green science automation complete.
Production rate: 1.2 packs/min (meets target 1.0+)

Next goal: "Research advanced-electronics" (needs blue science)
Continue? Yes.

Setting new goal...
```

---

## 🔧 Implementation Notes

### rs-graph-llm Integration

```rust
// Define workflow graph
let workflow = WorkflowBuilder::new()
    .add_node("overseer", overseer_agent)
    .add_node("planner", planner_agent)
    .add_node("efficiency_critic", efficiency_critic_agent)
    .add_node("logistics_critic", logistics_critic_agent)
    .add_node("root_cause_critic", root_cause_critic_agent)
    .add_node("visionary_critic", visionary_critic_agent)
    .add_node("executor", executor_agent)

    // Edges define message flow
    .add_edge("overseer", "planner")
    .add_parallel_edges("planner", vec![
        "efficiency_critic",
        "logistics_critic",
        "root_cause_critic",
        "visionary_critic"
    ])
    .add_merge_node("critic_aggregator") // Collects all 4 reviews
    .add_edge("critic_aggregator", "overseer")

    .add_conditional_edge("overseer", |decision| {
        match decision.action {
            DecisionAction::Approve => "executor",
            DecisionAction::Reject => "planner",
            DecisionAction::Revise => "planner",
            DecisionAction::Investigate => "overseer", // Loop back
        }
    })

    .add_edge("executor", "overseer")

    .set_entry_point("overseer")

    .build()?;

// Run workflow
let result = workflow.execute(initial_state).await?;
```

---

## 📈 Metrics & Telemetry

Track these metrics at each stage:

- **Overseer**: Decision quality, approval rate, override rate
- **Planner**: Time to plan, revision cycles, acceptance rate
- **Critics**: Vote accuracy, argument quality, false positives/negatives
- **Executor**: Success rate, retry rate, execution time
- **Overall**: Goal completion rate, time per goal, cost per goal

---

**Last Updated:** 2026-02-06
**Status:** Design Complete - Ready for Implementation

---

*This workflow enables autonomous factory construction through structured debate, deliberation, and decisive action.*
