# Factorio AI Agent GUI Design

## Overview

This document outlines the design for an in-game GUI that allows players to monitor and control the AI agent. The GUI serves as the primary interface between the player and the autonomous AI system.

## Design Goals

1. **Visibility** - Always know what the AI is doing and why
2. **Control** - Ability to pause, stop, or override AI decisions
3. **Debugging** - Easy to diagnose issues and understand AI behavior
4. **Non-intrusive** - Doesn't block gameplay or clutter the screen
5. **Performance** - Minimal impact on game performance

---

## Essential Features (Phase 1 - MVP)

### 1. AI Control Panel

Primary controls for managing the AI agent.

**Components:**
- **Enable/Disable Toggle** - Master switch for the AI
- **Pause/Resume Button** - Temporarily halt without full shutdown
- **Emergency Stop** - Immediate action cancellation
- **Speed Control Slider** - Adjust decision loop frequency (2s / 5s / 10s)

**Visual Design:**
```
┌─────────────────────────────┐
│  FACTORIO AI AGENT          │
│  Status: ● RUNNING          │
│  [ENABLE] [PAUSE] [STOP]    │
│  Speed: [====|====] 2s      │
└─────────────────────────────┘
```

**Implementation Notes:**
- Status indicator: Green (running), Yellow (paused), Red (stopped), Gray (disabled)
- Controls send RCON commands to agent server
- Speed control updates agent's decision loop interval

---

### 2. Current Status Display

Real-time information about what the AI is currently doing.

**Information Shown:**
- **Current Action** - What the AI is doing right now (1-line summary)
- **Current Goal** - High-level objective being pursued
- **Last Decision Time** - Timestamp of most recent decision
- **API Status** - Connection health, rate limits, errors

**Visual Design:**
```
┌─────────────────────────────┐
│  CURRENT STATUS             │
├─────────────────────────────┤
│  Action: Building smelters  │
│  Goal: Expand iron prod.    │
│  Last: 12:34:56 (2s ago)    │
│  API: ✓ Connected           │
└─────────────────────────────┘
```

**Implementation Notes:**
- Update every tick when status changes
- Show warning icon if decision loop stalled (>30s)
- API status checks RCON connection health

---

### 3. Action Queue / Todo List

Displays upcoming tasks the AI plans to execute.

**Information Shown:**
- Top 5-10 prioritized tasks
- Task status (Queued, In Progress, Blocked, Failed)
- Option to expand to see full list
- Manual cancel/reorder capability (optional)

**Visual Design:**
```
┌─────────────────────────────┐
│  TODO LIST (5)              │
├─────────────────────────────┤
│  ▶ Expand iron mining       │
│  ☐ Build more furnaces      │
│  ☐ Research automation-2    │
│  ⚠ Connect power grid       │
│  ☐ Set up green circuits    │
│                             │
│  [View All (15) →]          │
└─────────────────────────────┘
```

**Symbols:**
- `▶` - Currently executing
- `☐` - Queued
- `⚠` - Blocked (dependency not met)
- `✗` - Failed
- `✓` - Completed (shown briefly then removed)

**Implementation Notes:**
- Data stored in mod's global table or fetched from Neo4j
- Click to expand shows full task list with details
- Consider collapsible categories (Building, Research, Logistics)

---

### 4. Decision History Log

Scrollable feed of recent AI decisions and outcomes.

**Information Shown per Entry:**
- Timestamp
- Action taken
- Reasoning (why this decision)
- Outcome (success/failure/pending)
- Filter by category (Building, Research, Combat, Logistics)

**Visual Design:**
```
┌─────────────────────────────┐
│  RECENT DECISIONS           │
│  [All] [Build] [Research]   │
├─────────────────────────────┤
│  12:34:56 Built 10 furnaces │
│  ➜ Iron production +50/m    │
│  ✓ Success                  │
│                             │
│  12:34:45 Researched steel  │
│  ➜ Unlocked new recipes     │
│  ✓ Success                  │
│                             │
│  12:33:10 Placed miner      │
│  ➜ Iron patch exhausted     │
│  ✗ Failed - no space        │
│                             │
│  [View All History →]       │
└─────────────────────────────┘
```

**Implementation Notes:**
- Store last 20-50 decisions in mod memory
- Full history stored in Qdrant or log files
- Click entry to expand for full reasoning text
- Color code: Green (success), Red (failure), Yellow (pending)

---

## Nice-to-Have Features (Phase 2)

### 5. Resource Overview

Quick dashboard of key metrics the AI is tracking.

**Metrics:**
- Production rates (items/minute)
- Inventory levels
- Power generation/consumption
- Research progress
- Pollution levels

**Visual Design:**
```
┌─────────────────────────────┐
│  RESOURCES                  │
├─────────────────────────────┤
│  Iron Plate:  450/min  ⚠️   │
│  Copper:      320/min  ✓    │
│  Coal:        180/min  ✓    │
│  Power:    15MW/20MW   ✓    │
│  Pollution:      120   ⚠️   │
└─────────────────────────────┘
```

**Color Coding:**
- 🔴 Red - Critical bottleneck
- ⚠️ Yellow - Warning threshold
- ✓ Green - Healthy

---

### 6. Map Annotations

Visual overlays showing AI's plans and mental model.

**Annotation Types:**
- **Planned Build Zones** - Ghost blueprints with AI notes
- **Problem Areas** - Bottlenecks, pollution hotspots
- **Protected Zones** - Areas AI won't modify
- **Resource Mapping** - AI's understanding of ore patches
- **Factory Layout** - Named zones (smelting, science, mall)

**Implementation:**
- Toggle layers on/off
- Click annotation to see details
- Use Factorio's chart/map rendering API

---

### 7. Goal Management Interface

Allows player to set high-level objectives for the AI.

**Features:**
- Add custom goals ("Produce 100 science/min")
- Predefined goal templates
- Priority ordering
- Progress tracking with progress bars
- Goal completion celebration

**Example Goals:**
- Launch a rocket
- Achieve X items/minute production
- Research all technologies
- Build megabase (1K+ SPM)

---

### 8. Inspection Mode

Click any entity to see AI's internal notes and plans.

**Information Shown:**
- Entity name and type
- AI's classification (e.g., "Iron Smelting Array #3")
- Part of which plan/goal?
- Production statistics
- Issues detected
- Planned modifications

**Use Cases:**
- Debug why AI placed entity here
- Understand factory organization
- See bottleneck analysis

---

### 9. Error and Warning Panel

Consolidated view of all issues.

**Error Categories:**
- **Critical** - Agent crashed, API down, RCON disconnected
- **Errors** - Lua errors, tool failures, invalid actions
- **Warnings** - Resource shortages, blocked tasks
- **Info** - Normal status updates

**Visual Design:**
```
┌─────────────────────────────┐
│  ALERTS (3)                 │
├─────────────────────────────┤
│  🔴 RCON connection lost    │
│     12:35:00                │
│                             │
│  ⚠️ Iron ore running low    │
│     AI cannot expand        │
│     12:34:30                │
│                             │
│  ⚠️ Power shortage          │
│     Need 5MW more           │
│     12:33:15                │
└─────────────────────────────┘
```

---

### 10. Performance Dashboard

Metrics for optimizing the AI agent.

**Metrics:**
- Actions executed per minute
- Decision loop time (avg/max)
- Claude API latency
- Neo4j query time
- Qdrant search time
- Memory usage
- Tool call success rate

**Use Cases:**
- Identify performance bottlenecks
- Monitor API rate limits
- Optimize decision loop frequency

---

## UI Layout Options

### Option A: Side Panel (Recommended)

A persistent side panel similar to production statistics.

**Advantages:**
- Always visible
- Non-intrusive
- Quick reference
- Minimizable to status bar only

**Layout:**
```
┌─────────────────────────────┐
│  FACTORIO AI AGENT          │
├─────────────────────────────┤
│  Status: ● RUNNING          │
│  Current: Building smelters │
│  [PAUSE] [STOP] [CONFIG]    │
├─────────────────────────────┤
│  TODO LIST (5)              │
│  ▶ Expand iron mining       │
│  ☐ Build more furnaces      │
│  ☐ Research automation-2    │
│  [View All →]               │
├─────────────────────────────┤
│  RECENT DECISIONS           │
│  12:34:56 Built furnaces    │
│  12:34:45 Researched steel  │
│  [View All →]               │
├─────────────────────────────┤
│  RESOURCES                  │
│  Iron:  450/min  ⚠️         │
│  Power: 15MW/20MW ✓         │
└─────────────────────────────┘
```

**Dimensions:**
- Width: ~300-400px
- Collapsible sections
- Scrollable if needed
- Hotkey: Shift+A (configurable)

---

### Option B: Multi-Tab Window

A centered modal window with multiple tabs.

**Advantages:**
- More screen space for details
- Organized by category
- Better for in-depth inspection

**Layout:**
```
┌────────────────────────────────────┐
│ [Status] [Todo] [History] [Map]   │
├────────────────────────────────────┤
│                                    │
│                                    │
│        (Tab content here)          │
│                                    │
│                                    │
└────────────────────────────────────┘
```

**Dimensions:**
- 600x400px centered
- Draggable
- Resizable
- Close button

---

### Option C: Hybrid (Recommended)

Combines best of both approaches.

**Components:**
1. **Minimal Side Panel** - Status + controls only
2. **Expandable Windows** - Click sections to open detailed views
3. **Floating Panels** - Can be detached and positioned

**Advantages:**
- Flexible for different use cases
- Minimal by default
- Detailed when needed
- Player can customize layout

---

## Technical Implementation

### Communication Architecture

```
┌─────────────┐         ┌─────────────┐         ┌─────────────┐
│  Factorio   │  RCON   │   Agent     │  HTTP   │   Neo4j     │
│  Mod GUI    │◄───────►│   Server    │◄───────►│   Qdrant    │
│  (Lua)      │         │   (Rust)    │         │             │
└─────────────┘         └─────────────┘         └─────────────┘
```

**Data Flow:**
1. **GUI → Agent** - Control commands (enable/disable/pause) via RCON
2. **Agent → GUI** - Status updates via RCON or mod global state
3. **GUI → Databases** - Read-only queries for history/todos (optional)
4. **Agent → Databases** - Primary data storage

**Update Mechanisms:**
- **Push** - Agent sends updates when state changes
- **Pull** - GUI polls agent state periodically (every 1-2s)
- **Event-driven** - Lua events trigger GUI refresh

---

### Data Storage Strategy

**In Mod Memory (Fast Access):**
- Current status (global.ai_status)
- Last 20 decisions (circular buffer)
- Top 10 todos (synced from agent)
- Resource metrics cache
- Error log (last 50 entries)

**In Neo4j (Persistent):**
- Full todo list with dependencies
- Factory structure and plans
- Entity annotations
- Goal definitions and progress

**In Qdrant (Semantic Search):**
- Full decision history with reasoning
- Learned patterns and strategies
- Problem solutions

**In Log Files:**
- Debug logs
- Performance metrics
- API traces

---

### Performance Considerations

**Optimization Strategies:**
1. **Lazy Loading** - Only fetch detailed data when user opens a section
2. **Caching** - Cache frequently accessed data (resources, status)
3. **Rate Limiting** - Update GUI at reasonable intervals (not every tick)
4. **Pagination** - Show top N items, load more on demand
5. **Async Updates** - Don't block game loop for data fetching

**Target Performance:**
- GUI update: <5ms per frame
- Data fetch: <50ms for network requests
- No noticeable FPS impact

---

### GUI Framework (Factorio Lua)

**Factorio GUI System:**
- Built-in GUI API (`player.gui`)
- Supports frames, buttons, labels, textfields, scrollpanes
- Event-driven (on_gui_click, on_gui_checked_state_changed)
- Style system for consistent theming

**Recommended Structure:**
```lua
-- gui/main.lua
function create_ai_gui(player)
    local frame = player.gui.left.add({
        type = "frame",
        name = "ai_agent_frame",
        direction = "vertical"
    })

    -- Add sections: status, todo, history, resources
end

-- gui/status.lua
function update_status_section(player)
    -- Update status display
end

-- gui/events.lua
script.on_event(defines.events.on_gui_click, function(event)
    if event.element.name == "ai_pause_button" then
        toggle_ai_pause()
    end
end)
```

---

## Development Phases

### Phase 1: MVP (Essential Features)
**Timeline:** 1-2 weeks

**Deliverables:**
- Side panel with status display
- Enable/disable/pause controls
- Basic todo list (top 5 items)
- Recent decisions (last 5-10)
- Simple error display

**Success Criteria:**
- Can monitor AI in real-time
- Can stop/start AI from game
- No performance impact

---

### Phase 2: Enhanced Monitoring
**Timeline:** 1-2 weeks

**Deliverables:**
- Full decision history with search
- Resource overview dashboard
- Expandable todo list with details
- Error and warning panel
- Performance metrics

**Success Criteria:**
- Can debug AI behavior easily
- Can identify bottlenecks
- Can review full history

---

### Phase 3: Advanced Features
**Timeline:** 2-3 weeks

**Deliverables:**
- Map annotations and overlays
- Goal management interface
- Inspection mode
- Custom goal creation
- Layout customization

**Success Criteria:**
- Can set AI objectives from GUI
- Can visualize AI's plans on map
- Can inspect any entity

---

## User Experience Guidelines

### Clarity
- Use clear, concise language
- Color code for quick scanning (red/yellow/green)
- Show timestamps for temporal context
- Include tooltips for abbreviations

### Responsiveness
- Instant feedback for button clicks
- Loading indicators for slow operations
- Don't freeze the game

### Discoverability
- Obvious entry point (hotkey + menu button)
- Tooltips explain all features
- "What is this?" help text
- Tutorial/guide on first use

### Accessibility
- Readable font sizes
- High contrast colors
- Keyboard navigation support
- Configurable hotkeys

---

## Future Enhancements

### Advanced Control
- Manual task injection ("Build X here")
- Behavior tuning sliders (aggression, efficiency, expansion)
- Blacklist entities/areas
- AI personality selection

### Visualization
- 3D factory visualization
- Production flow diagrams
- Heatmaps (efficiency, pollution, traffic)
- Time-lapse of factory growth

### Collaboration
- Multi-agent coordination view
- Agent chat/communication log
- Workload distribution

### Analytics
- Performance trends over time
- Efficiency graphs
- Comparison with benchmarks
- Export reports (CSV, JSON)

---

## Open Questions

1. **WebSocket vs RCON?** - Should we use websockets for real-time updates, or stick with RCON?
2. **GUI Framework?** - Pure Lua, or integrate a web-based dashboard (electron/tauri)?
3. **Data Retention?** - How much history to keep in memory vs database?
4. **Customization?** - Allow players to customize GUI layout/colors/content?
5. **Multiplayer?** - How does GUI work with multiple players? Each sees same AI state?

---

## References

- [Factorio Lua API - GUI](https://lua-api.factorio.com/latest/LuaGuiElement.html)
- [Factorio Modding Tutorial - GUI](https://wiki.factorio.com/Tutorial:Modding_tutorial/GUI)
- [Factorio GUI Style Guide](https://lua-api.factorio.com/latest/LuaStyle.html)

---

## Appendix: Example Mockups

### Minimal View (Collapsed)
```
┌─────────────────────────────┐
│ AI: ● Running [▼]           │
└─────────────────────────────┘
```

### Expanded View
```
┌─────────────────────────────┐
│  FACTORIO AI AGENT      [×] │
├─────────────────────────────┤
│  ● RUNNING                  │
│  Building iron smelters     │
│  [PAUSE] [STOP] [⚙️]        │
├─────────────────────────────┤
│  TODO (5)               [▼] │
│  ▶ Expand iron mining       │
│  ☐ Build more furnaces      │
│  ☐ Research automation      │
├─────────────────────────────┤
│  DECISIONS (3)          [▼] │
│  ✓ Built 10 furnaces        │
│  ✓ Researched steel         │
│  ✗ Miner placement failed   │
├─────────────────────────────┤
│  RESOURCES              [▼] │
│  Iron:  450/min  ⚠️         │
│  Power: 15MW/20MW ✓         │
└─────────────────────────────┘
```

---

## Change Log

- **2026-02-06** - Initial design document created
- **TBD** - Refinements based on user feedback
- **TBD** - Implementation notes from Phase 1

---

## Contributing

This is a living document. Feedback and suggestions are welcome!

**Discussion Topics:**
- Which features are most important?
- Layout preferences?
- Performance concerns?
- Implementation challenges?
