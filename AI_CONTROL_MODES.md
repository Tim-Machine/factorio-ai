# Factorio AI Agent - Control Modes & Game Start

This document defines how the AI agent interacts with the game and different modes of operation.

---

## Table of Contents

1. [Control Mode Options](#control-mode-options)
2. [Recommended Approach](#recommended-approach)
3. [Game Start Modes](#game-start-modes)
4. [Player Interaction](#player-interaction)
5. [Implementation Details](#implementation-details)

---

## Control Mode Options

### Option 1: AI Controls Player Character ⭐ **RECOMMENDED**

**Description**: The AI takes control of the existing player character in the game.

```
┌─────────────────────────────┐
│   Factorio World            │
│                             │
│   🧑‍💼 ← AI-controlled        │
│   Player Character          │
│                             │
│   [Camera follows AI]       │
└─────────────────────────────┘
```

**How It Works**:
- AI sends commands to move/interact using the player character
- Mod API controls: `player.walking_state`, `player.mine_entity()`, `player.build_from_cursor()`, etc.
- Player's inventory is the AI's inventory
- Player's position is the AI's position

**Pros**:
- ✅ **Simplest to implement** - Use existing Factorio player API
- ✅ **Realistic constraints** - AI has same limitations as human player (reach distance, movement speed, inventory)
- ✅ **Easy to visualize** - Camera follows AI, player sees what AI sees
- ✅ **Natural handoff** - Player can take control at any time
- ✅ **Well-documented** - Factorio modding API for player is mature
- ✅ **Debuggable** - Easy to see where AI is and what it's doing

**Cons**:
- ❌ Player can't play while AI is running (locked out)
- ❌ Only one AI per game
- ❌ AI must physically walk to locations (slower)

**Best For**:
- Phase 1-4 development
- Demonstrations and testing
- Realistic gameplay scenarios
- Learning and research

---

### Option 2: AI as Standalone NPC Character

**Description**: AI spawns its own character entity separate from the player.

```
┌─────────────────────────────┐
│   Factorio World            │
│                             │
│   🧑 Player (idle/watching)  │
│                             │
│   🤖 AI Character           │
│   (autonomous entity)       │
└─────────────────────────────┘
```

**How It Works**:
- Create custom character entity for AI
- AI has its own inventory, position, health
- Player and AI coexist in the world
- AI operates independently

**Pros**:
- ✅ Player can watch AI while still playing
- ✅ Could support multiple AI agents
- ✅ Truly autonomous (separate entity)
- ✅ More impressive visually
- ✅ Player can assist AI (build together)

**Cons**:
- ❌ **Complex implementation** - Need to create/manage custom entity
- ❌ **More mod code** - Entity lifecycle, collision, rendering
- ❌ **Pathfinding challenges** - NPC pathfinding is harder
- ❌ **Multiplayer issues** - Who owns the AI character?
- ❌ **Edge cases** - Death, respawn, force changes

**Best For**:
- Phase 5+ (future enhancement)
- Multiplayer scenarios
- Multiple simultaneous AIs
- "AI assistant" mode

---

### Option 3: God Mode AI (No Physical Presence)

**Description**: AI has no character - manipulates game state directly.

```
┌─────────────────────────────┐
│   Factorio World            │
│                             │
│   🧑 Player                  │
│                             │
│   ☁️ AI (omnipresent)        │
│   [No physical form]        │
└─────────────────────────────┘
```

**How It Works**:
- AI uses `surface.create_entity()` directly (no player required)
- Instant placement, no movement
- No inventory constraints
- Omniscient view of map

**Pros**:
- ✅ No movement limitations (instant action anywhere)
- ✅ No inventory management needed
- ✅ Fastest execution
- ✅ Could work on entire map simultaneously

**Cons**:
- ❌ **Feels like cheating** - Not realistic gameplay
- ❌ **Harder to debug** - Where is the AI "looking"?
- ❌ **No constraints** - Too powerful, less interesting research
- ❌ **Harder to visualize** - No focal point to follow
- ❌ **Unrealistic** - Doesn't match human gameplay

**Best For**:
- Factory optimization tools (non-gameplay)
- Blueprint generation
- Post-game analysis
- NOT recommended for this project

---

### Option 4: Commander Mode (Semi-Autonomous)

**Description**: AI suggests actions, player executes them.

```
┌─────────────────────────────┐
│   Factorio World            │
│                             │
│   🧑 Player                  │
│                             │
│   💭 AI (advisor)            │
│   "Place furnace at (102,51)"│
│   [Approve] [Deny]          │
└─────────────────────────────┘
```

**How It Works**:
- AI generates action plans
- Player sees suggestions in GUI
- Player clicks to approve/execute
- Player maintains full control

**Pros**:
- ✅ Player stays in control
- ✅ Educational (see AI reasoning)
- ✅ Safe (player can veto bad decisions)
- ✅ Interesting hybrid gameplay

**Cons**:
- ❌ **Not fully autonomous** - Requires player interaction
- ❌ **Slower** - Bottlenecked by player approval
- ❌ **Different scope** - This is an assistant, not an agent
- ❌ **Complex UI** - Need rich approval interface

**Best For**:
- Different project entirely (AI assistant vs AI agent)
- Player-facing tools
- Learning mode

---

## Recommended Approach

### **Phase 1-4: AI Controls Player Character** (Option 1)

**Rationale**:
- Fastest to implement and iterate
- Realistic constraints make the problem interesting
- Easy to debug and visualize
- Matches project goals (autonomous agent)

**Implementation**:
```lua
-- Mod controls player character
local player = game.players[1]

-- AI decisions execute through player
function execute_ai_action(action)
  if action.type == "move" then
    player.walking_state = {
      walking = true,
      direction = calculate_direction(player.position, action.target)
    }
  elseif action.type == "place_entity" then
    player.cursor_stack.set_stack({name = action.entity_name, count = 1})
    player.build_from_cursor({
      position = action.position,
      direction = action.direction
    })
  elseif action.type == "mine" then
    player.mine_entity(action.entity)
  end
end
```

### **Phase 5+: Optional NPC Mode** (Option 2)

After core functionality is proven, could add:
- Custom AI character entity
- Player can spawn AI and watch
- Multiple AIs possible
- More complex but more impressive

---

## Game Start Modes

How does a player initiate the AI?

### Mode A: New Game from Scratch ⭐ **PRIMARY MODE**

**Description**: Start fresh Factorio game, AI plays from beginning

**User Flow**:
```
1. Player launches Factorio
2. Player loads AI mod
3. Player creates new game (or loads preset scenario)
4. Mod GUI appears: "Start AI Agent?"
5. Player sets initial goal (optional)
6. AI takes control and begins playing
```

**Initial State**:
- Standard Factorio start (crashed spaceship, few items)
- AI has inventory: burner drill, furnace, a few items
- AI starts at spawn (0, 0)
- No research completed

**Goal**:
- Default: "Launch rocket" (full game)
- Or player-specified: "Automate green science"

**Pros**:
- ✅ Clean slate
- ✅ Proves full autonomous capability
- ✅ Easier to test (reproducible)
- ✅ Fair comparison (same starting conditions)

**Cons**:
- ❌ Takes longest (starting from zero)
- ❌ Must handle early game (manual mining, burner phase)

---

### Mode B: Existing Save Takeover

**Description**: Load existing factory, AI inherits current state

**User Flow**:
```
1. Player loads existing save (hours of progress)
2. Player activates AI mod
3. AI analyzes current factory state
4. Player sets goal: "Fix this bottleneck" or "Expand production"
5. AI continues from current state
```

**Initial State**:
- Factory already built (could be any state)
- Research may be advanced
- Resources partially depleted
- Complex existing layout

**Pros**:
- ✅ Test AI on established factories
- ✅ Faster to see interesting behavior
- ✅ More realistic use case (assisting existing factory)
- ✅ Can test specific scenarios

**Cons**:
- ❌ Harder to evaluate (inconsistent starting conditions)
- ❌ AI must understand/adapt to player's layout
- ❌ Legacy issues (weird belt spaghetti)

**Use Cases**:
- Testing factory optimization
- Debugging/fixing existing layouts
- Continued gameplay assistance

---

### Mode C: Scenario-Based Start

**Description**: Pre-configured test scenarios with specific goals

**User Flow**:
```
1. Player selects scenario from menu
2. Scenario loads: "Automate Iron Plates"
3. Map has nearby resources, specific starting items
4. AI must achieve goal within constraints
```

**Initial State**:
- Customized for scenario
- Resources placed specifically
- Starting inventory tailored to goal
- Clear success criteria

**Example Scenarios**:
```
scenario_iron_plates:
  map_seed: 12345
  starting_position: {x: 0, y: 0}
  starting_inventory:
    - burner-mining-drill: 5
    - stone-furnace: 5
    - burner-inserter: 10
  goal: "Produce 100 iron plates automatically"
  time_limit: 600 seconds
```

**Pros**:
- ✅ **Best for testing/evals**
- ✅ Reproducible
- ✅ Incremental difficulty
- ✅ Fast iteration
- ✅ Clear success/failure

**Cons**:
- ❌ Requires scenario creation
- ❌ Less "real gameplay"

**Use Cases**:
- Automated testing
- Evaluation framework
- Development/debugging
- Tutorials/demos

---

### Mode D: Sandbox/Creative Mode

**Description**: AI in sandbox with infinite resources

**Initial State**:
- Infinite items in inventory
- Instant research
- No enemies
- Flat, clear map

**Pros**:
- ✅ Fastest prototyping
- ✅ No resource constraints
- ✅ Focus on logic, not gathering

**Cons**:
- ❌ Not realistic gameplay
- ❌ Hides resource management challenges

**Use Cases**:
- Early development
- Algorithm testing
- Layout generation research

---

## Player Interaction

How can the player interact with the AI during gameplay?

### Control Levels

**Level 1: Full Autonomous** ⭐ **DEFAULT**
```
Player: [Watch Only]
AI: [Full Control]

Player can:
- Watch AI play
- View debug overlays
- Pause AI (but not interact)
```

**Level 2: Pauseable Autonomous**
```
Player: [Can Pause/Resume]
AI: [Full Control When Running]

Player can:
- Pause AI at any time
- View state while paused
- Resume AI
- NOT manually control during pause
```

**Level 3: Interruptible Autonomous**
```
Player: [Can Take Control]
AI: [Full Control, Yields to Player]

Player can:
- Press key to take control
- Play manually
- Press key to return control to AI
- AI remembers state and resumes
```

**Level 4: Collaborative**
```
Player: [Can Build Alongside]
AI: [Works in Parallel]

Both player and AI:
- Build simultaneously
- AI adapts to player's changes
- Shared resources/inventory

Complexity: HIGH
```

---

### Control UI

**In-Game GUI Panel**:

```lua
┌─────────────────────────────────────┐
│  🤖 Factorio AI Agent               │
├─────────────────────────────────────┤
│  Status: ● Running                  │
│  Goal: Build green science line     │
│  Progress: 65%                      │
│                                     │
│  ⏸️  Pause    ▶️  Resume    ⏹️  Stop  │
│                                     │
│  🎯 Change Goal: [____________] Set │
│                                     │
│  ⚙️ Settings   📊 Stats   📝 Logs   │
└─────────────────────────────────────┘
```

**Keyboard Shortcuts**:
```
Ctrl+Shift+P : Pause AI
Ctrl+Shift+R : Resume AI
Ctrl+Shift+T : Take Control (switch to manual)
Ctrl+Shift+A : Return Control to AI
Ctrl+Shift+D : Toggle Debug Overlays
```

---

## Implementation Details

### Recommended: Phase 1 - AI Controls Player

**Mod Structure**:

```lua
-- control.lua (mod entry point)

local ai_state = {
  enabled = false,
  goal = nil,
  player_index = 1
}

-- On game start, show UI
script.on_init(function()
  show_ai_control_gui()
end)

-- Player clicks "Start AI"
function on_start_ai_clicked(event)
  ai_state.enabled = true
  ai_state.goal = event.element.goal_text.text

  -- Notify Rust agent server
  send_to_agent({
    event = "start",
    goal = ai_state.goal,
    initial_state = get_game_state()
  })
end

-- Every tick, check for AI commands
script.on_nth_tick(60, function()  -- Every second
  if not ai_state.enabled then return end

  -- Poll agent server for next action
  local action = poll_agent_for_action()

  if action then
    execute_action(action)
  end
end)

-- Execute AI's commanded action
function execute_action(action)
  local player = game.players[ai_state.player_index]

  if action.type == "move_to" then
    -- Set player to walk toward target
    start_walking_to(player, action.target)

  elseif action.type == "place_entity" then
    -- Place building from cursor
    player.cursor_stack.set_stack({name = action.entity_name})
    player.build_from_cursor({
      position = action.position,
      direction = action.direction
    })

  elseif action.type == "mine_entity" then
    -- Mine resource or deconstruct
    player.mine_entity(action.entity, true)

  elseif action.type == "craft_item" then
    -- Queue crafting
    player.begin_crafting({
      recipe = action.recipe,
      count = action.count
    })
  end

  -- Report result back to agent
  send_to_agent({
    event = "action_result",
    action_id = action.id,
    success = true
  })
end
```

**Agent Server (Rust)**:

```rust
// Main agent loop
async fn agent_loop() {
    loop {
        // 1. Get current game state from mod
        let game_state = mod_client.query("get_player_info").await?;

        // 2. Check if goal achieved
        if goal_achieved(&game_state, &current_goal) {
            info!("Goal achieved! Setting new goal...");
            current_goal = determine_next_goal(&game_state).await?;
        }

        // 3. Ask LLM for next action
        let prompt = format!(
            "Current goal: {}\nGame state: {:?}\nWhat should I do next?",
            current_goal, game_state
        );

        let response = graph_llm.chat(&prompt).await?;

        // 4. LLM calls tools (which may execute actions via mod)
        // rs-graph-llm handles tool execution automatically

        // 5. Wait before next decision
        tokio::time::sleep(Duration::from_secs(1)).await;
    }
}
```

---

### Camera Control

**Option A: Camera Follows AI** ⭐ **RECOMMENDED**
```lua
-- Every few ticks, center camera on player
script.on_nth_tick(30, function()
  if ai_state.enabled then
    local player = game.players[ai_state.player_index]
    player.zoom = 1.0
    -- Camera automatically follows player character
  end
end)
```

**Option B: Free Camera (Player Controls)**
```lua
-- Player can move camera independently
-- AI still controls character, but camera is free
-- Good for overview but can lose track of AI
```

**Option C: Smart Camera**
```lua
-- Camera zooms out when AI is walking long distances
-- Camera zooms in when AI is building
-- Highlights current focus area
```

---

## Quick Start Guide (Player Perspective)

### Starting a New AI Game

```
1. Launch Factorio with AI Agent mod installed

2. Main Menu → New Game → "AI Agent Scenario"

3. Configure AI:
   ┌─────────────────────────────────┐
   │  AI Agent Configuration         │
   ├─────────────────────────────────┤
   │  Starting Goal:                 │
   │  ● Automate green science       │
   │  ○ Launch rocket (full game)    │
   │  ○ Custom: [_____________]      │
   │                                 │
   │  Difficulty:                    │
   │  ● Normal  ○ Hard  ○ Very Hard  │
   │                                 │
   │  [ Start Game ]                 │
   └─────────────────────────────────┘

4. Game loads, AI takes control

5. Watch AI play! 🤖
   - See floating status text
   - View debug overlays (optional)
   - Check web dashboard (http://localhost:3000)

6. Pause/resume as needed
   - Press Ctrl+Shift+P to pause
   - Inspect state, view graphs
   - Press Ctrl+Shift+R to resume
```

### Taking Over from AI

```
1. Press Ctrl+Shift+T to take control

2. AI pauses, you can play normally

3. Make changes, build things

4. Press Ctrl+Shift+A to return control to AI

5. AI scans changes, updates graph, continues
```

---

## Summary & Recommendations

### **Phase 1-4 Recommendation:**

✅ **AI Controls Player Character** (Option 1)
- Simplest implementation
- Realistic constraints
- Easy to visualize and debug
- Can always add NPC mode later

✅ **Primary Mode: New Game from Scratch** (Mode A)
- Proves full autonomous capability
- Clean, reproducible
- Most impressive

✅ **Secondary Mode: Scenarios** (Mode C)
- Essential for testing/evals
- Faster iteration
- Incremental difficulty

✅ **Control Level: Pauseable Autonomous** (Level 2)
- Player can pause/resume
- View state while paused
- Simple and safe

### **Future Enhancements (Phase 5+):**

- 🔮 Standalone NPC mode (multiple AIs)
- 🔮 Collaborative mode (AI + player)
- 🔮 Existing save takeover
- 🔮 Smart camera system

---

## Implementation Checklist

### Phase 1 - Basic Control

- [ ] Mod: Create control GUI (start/pause/stop)
- [ ] Mod: Implement player character control
- [ ] Mod: Action execution (move, mine, place, craft)
- [ ] Agent: Poll mod for state
- [ ] Agent: Send actions to mod
- [ ] Test: AI can move player around

### Phase 2 - Goal System

- [ ] GUI: Goal input field
- [ ] Agent: Goal tracking
- [ ] Agent: Goal achievement detection
- [ ] Test: AI completes "mine 50 iron ore" goal

### Phase 3 - Scenarios

- [ ] Mod: Scenario loader
- [ ] Create 3-5 basic scenarios
- [ ] Agent: Scenario goal handling
- [ ] Test: AI passes iron_plates_basic scenario

### Phase 4 - Camera & Visualization

- [ ] Mod: Camera follow player
- [ ] Mod: Debug overlays (status, highlights)
- [ ] Agent: Report actions for visualization
- [ ] Test: Watching AI is clear and informative

---

*This control mode design provides a clear path from simple (player control) to advanced (NPC mode), with player experience at the forefront.*
