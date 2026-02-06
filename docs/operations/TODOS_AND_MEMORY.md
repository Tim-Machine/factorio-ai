# Factorio AI Agent - TODOs & Memory Systems

This document defines how the AI agent manages tasks (TODOs) and maintains memory across sessions.

---

## Table of Contents

1. [TODO System](#todo-system)
2. [Memory Types](#memory-types)
3. [Storage Architecture](#storage-architecture)
4. [TODO Management](#todo-management)
5. [Memory Management](#memory-management)
6. [Context Building](#context-building)
7. [Examples](#examples)

---

## TODO System

### Purpose

Track what needs to be done, what's in progress, and what's completed.

### TODO Hierarchy

TODOs exist at multiple levels matching the goal hierarchy:

```
Main Goal: "Automate green science production"
│
├─ Strategic TODO: "Set up all production chains"
│  │
│  ├─ Tactical TODO: "Build iron smelting zone"
│  │  │
│  │  ├─ Operational TODO: "Place 4 furnaces"
│  │  │  │
│  │  │  ├─ Task: "Place furnace #1 at (125, -43)"
│  │  │  ├─ Task: "Place furnace #2 at (128, -43)"
│  │  │  ├─ Task: "Place furnace #3 at (131, -43)"
│  │  │  └─ Task: "Place furnace #4 at (134, -43)"
│  │  │
│  │  ├─ Operational TODO: "Connect furnaces with inserters"
│  │  └─ Operational TODO: "Add fuel to all furnaces"
│  │
│  ├─ Tactical TODO: "Build copper smelting zone"
│  └─ Tactical TODO: "Build gear production"
│
└─ Strategic TODO: "Validate and optimize"
```

---

## Memory Types

### 1. Working Memory (Current Session)

**What**: Information needed for current goal execution

**Lifespan**: Current goal/session (minutes to hours)

**Contents**:
- Current goal and sub-goals
- Task list (pending, in-progress, completed)
- Recent actions (last 20-50)
- Recent LLM reasoning
- Active blockers/issues
- Resource tracking (what's been used)

**Storage**: In-memory + LLM context + periodic saves

---

### 2. Episodic Memory (Session History)

**What**: Historical record of what happened

**Lifespan**: Session (saved to disk, loaded when needed)

**Contents**:
- Decision timeline (every decision made)
- Action log (every action taken with results)
- Goal history (goals set and achieved)
- Errors and failures (what went wrong)
- Performance metrics (timing, success rates)

**Storage**: SQLite or JSON files

---

### 3. Semantic Memory (Learned Knowledge)

**What**: Patterns and knowledge learned from experience

**Lifespan**: Persistent across all sessions

**Contents**:
- Learned patterns ("1 miner feeds 2 furnaces efficiently")
- Successful strategies ("This belt layout works well")
- Failed approaches ("Don't place inserters this way")
- Optimal ratios ("Green science needs 2:1 iron:copper ratio")
- Common problems and solutions
- Blueprint-like patterns

**Storage**: Vector database (for semantic search) + files

---

### 4. Structural Memory (Factory State)

**What**: Current factory structure and relationships

**Lifespan**: Persistent, updated continuously

**Contents**:
- Buildings and their state (in Neo4j graph)
- Production chains
- Resource patches
- Zone organization
- Power networks

**Storage**: Neo4j graph database

---

### 5. Procedural Memory (How-To Knowledge)

**What**: Game mechanics and procedures

**Lifespan**: Persistent, rarely changes

**Contents**:
- Recipes (how to craft items)
- Entity properties (building stats)
- Tech tree (research dependencies)
- Game rules (placement constraints, etc.)

**Storage**: Static data in code or files, cached

---

## Storage Architecture

### Architecture Diagram

```
┌──────────────────────────────────────────────────────┐
│           Agent Server (Rust)                        │
│                                                      │
│  ┌────────────────────────────────────────────────┐ │
│  │  Working Memory (In-Memory)                    │ │
│  │  • Current goal tree                           │ │
│  │  • Active tasks                                │ │
│  │  • Recent actions (last 50)                    │ │
│  │  • LLM conversation context                    │ │
│  └────────────────────────────────────────────────┘ │
│                        │                             │
│                        │ (read/write)                │
│                        ▼                             │
│  ┌────────────────────────────────────────────────┐ │
│  │  Memory Manager                                │ │
│  │  • Context builder                             │ │
│  │  • Memory retrieval                            │ │
│  │  • Memory storage                              │ │
│  │  • Summarization                               │ │
│  └────────────────────────────────────────────────┘ │
│         │              │              │              │
└─────────┼──────────────┼──────────────┼──────────────┘
          │              │              │
          ▼              ▼              ▼
┌─────────────┐  ┌─────────────┐  ┌─────────────┐
│   Neo4j     │  │   Vector    │  │   SQLite    │
│   Graph     │  │   Database  │  │  (Tasks &   │
│             │  │  (Semantic  │  │   History)  │
│  • Factory  │  │   Memory)   │  │             │
│  • Zones    │  │             │  │  • TODOs    │
│  • Prod     │  │  • Learned  │  │  • Actions  │
│    chains   │  │    patterns │  │  • Decisions│
│  • Items    │  │  • Strats   │  │  • Metrics  │
└─────────────┘  └─────────────┘  └─────────────┘
```

---

## TODO Management

### TODO Data Structure

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
struct Todo {
    id: String,                // Unique ID (uuid)
    parent_id: Option<String>, // Parent TODO (for hierarchy)

    // Content
    title: String,             // "Place 4 furnaces"
    description: String,       // Detailed description
    goal_level: GoalLevel,     // Strategic, Tactical, Operational, Task

    // Status
    status: TodoStatus,        // Pending, InProgress, Completed, Failed, Blocked
    priority: u8,              // 0-10 (higher = more urgent)

    // Progress
    progress: f32,             // 0.0 to 1.0
    created_at: DateTime<Utc>,
    started_at: Option<DateTime<Utc>>,
    completed_at: Option<DateTime<Utc>>,

    // Dependencies
    depends_on: Vec<String>,   // Must complete these TODOs first
    blocks: Vec<String>,       // These TODOs wait on this one

    // Context
    related_entities: Vec<u64>, // Building IDs related to this TODO
    zone_id: Option<String>,    // Zone this TODO is part of

    // Execution
    estimated_time: Option<Duration>, // How long will this take?
    actual_time: Option<Duration>,    // How long did it take?
    attempts: u32,                    // Number of times tried
    last_error: Option<String>,       // If failed, why?

    // Metadata
    tags: Vec<String>,         // ["smelting", "iron", "zone-setup"]
    notes: Vec<String>,        // LLM can add notes
}

#[derive(Debug, Clone)]
enum TodoStatus {
    Pending,      // Not started yet
    InProgress,   // Currently working on
    Completed,    // Successfully done
    Failed,       // Tried and failed
    Blocked,      // Waiting on dependencies
    Cancelled,    // No longer needed
}

#[derive(Debug, Clone)]
enum GoalLevel {
    Strategic,   // High-level (hours)
    Tactical,    // Mid-level (minutes)
    Operational, // Low-level (seconds to minutes)
    Task,        // Single action (seconds)
}
```

---

### TODO Operations

#### Create TODO

```rust
async fn create_todo(
    title: &str,
    description: &str,
    level: GoalLevel,
    parent_id: Option<String>,
) -> Result<Todo> {
    let todo = Todo {
        id: Uuid::new_v4().to_string(),
        parent_id,
        title: title.to_string(),
        description: description.to_string(),
        goal_level: level,
        status: TodoStatus::Pending,
        priority: 5, // default
        progress: 0.0,
        created_at: Utc::now(),
        started_at: None,
        completed_at: None,
        depends_on: vec![],
        blocks: vec![],
        related_entities: vec![],
        zone_id: None,
        estimated_time: None,
        actual_time: None,
        attempts: 0,
        last_error: None,
        tags: vec![],
        notes: vec![],
    };

    // Store in database
    db.insert_todo(&todo).await?;

    Ok(todo)
}
```

---

#### Update TODO Status

```rust
async fn update_todo_status(
    todo_id: &str,
    new_status: TodoStatus,
) -> Result<()> {
    let mut todo = db.get_todo(todo_id).await?;

    todo.status = new_status.clone();

    match new_status {
        TodoStatus::InProgress => {
            todo.started_at = Some(Utc::now());
            todo.attempts += 1;
        }
        TodoStatus::Completed => {
            todo.completed_at = Some(Utc::now());
            todo.progress = 1.0;

            if let Some(started) = todo.started_at {
                todo.actual_time = Some(Utc::now() - started);
            }

            // Unblock dependent TODOs
            unblock_dependent_todos(todo_id).await?;
        }
        TodoStatus::Failed => {
            // Log failure for learning
            log_todo_failure(&todo).await?;
        }
        _ => {}
    }

    db.update_todo(&todo).await?;

    Ok(())
}
```

---

#### Get Next TODO

```rust
async fn get_next_todo() -> Result<Option<Todo>> {
    // Get all pending TODOs that are not blocked
    let candidates = db.query_todos(|todo| {
        todo.status == TodoStatus::Pending
            && todo.depends_on.is_empty() // No dependencies
            && !is_blocked(todo)
    }).await?;

    // Sort by priority (highest first)
    candidates.sort_by_key(|t| std::cmp::Reverse(t.priority));

    Ok(candidates.first().cloned())
}
```

---

#### Decompose TODO into Sub-TODOs

```rust
async fn decompose_todo(
    todo_id: &str,
    llm: &LLM,
) -> Result<Vec<Todo>> {
    let parent_todo = db.get_todo(todo_id).await?;

    // Ask LLM to break down the TODO
    let prompt = format!(
        "Break down this TODO into 3-5 smaller sub-tasks:\n\
         Title: {}\n\
         Description: {}\n\
         Level: {:?}\n\n\
         Provide sub-tasks that are concrete and achievable.",
        parent_todo.title,
        parent_todo.description,
        parent_todo.goal_level
    );

    let response = llm.chat(&prompt).await?;

    // Parse LLM response into sub-TODOs
    let sub_todos = parse_subtodos_from_response(&response)?;

    // Create sub-TODOs with parent reference
    let mut created = vec![];
    for (i, (title, desc)) in sub_todos.iter().enumerate() {
        let mut sub_todo = create_todo(
            title,
            desc,
            GoalLevel::lower_level(parent_todo.goal_level),
            Some(parent_todo.id.clone()),
        ).await?;

        // Set priority based on order
        sub_todo.priority = parent_todo.priority + (5 - i as u8);

        db.update_todo(&sub_todo).await?;
        created.push(sub_todo);
    }

    Ok(created)
}
```

---

### TODO Visualization

**CLI View**:

```
Current Goal: Automate green science production
Progress: 65% (11/17 tasks complete)

TODOs:
  ✅ Research automation technology
  ✅ Build iron smelting zone
  │  ✅ Find iron ore patch
  │  ✅ Place miners (2/2)
  │  ✅ Place furnaces (4/4)
  │  ✅ Add fuel to all buildings
  ✅ Build copper smelting zone
  │  ✅ Find copper ore patch
  │  ✅ Place miners (1/1)
  │  ✅ Place furnaces (2/2)
  🔄 Build gear production [IN PROGRESS]
  │  ✅ Place assembler
  │  🔄 Connect input chest [IN PROGRESS]
  │  ⏳ Connect output chest [PENDING]
  ⏳ Build science assembly [PENDING]
  │  ⏳ Place assembler
  │  ⏳ Connect gear input
  │  ⏳ Connect copper input
  │  ⏳ Add output chest
  ⏳ Validate production >1.0/s [BLOCKED - waiting on assembly]
```

---

## Memory Management

### Working Memory Structure

```rust
#[derive(Debug, Clone)]
struct WorkingMemory {
    // Goal context
    main_goal: String,
    goal_tree: GoalTree,
    current_focus: String, // Current sub-goal

    // Task tracking
    active_todos: Vec<Todo>,
    recently_completed: Vec<Todo>, // Last 10

    // Action history (recent)
    recent_actions: VecDeque<ActionRecord>,  // Last 50
    recent_decisions: VecDeque<DecisionRecord>, // Last 20

    // Current state
    player_position: Position,
    player_inventory: HashMap<String, u32>,
    active_zone: Option<String>,

    // Active problems
    current_blockers: Vec<Blocker>,
    detected_issues: Vec<Issue>,

    // Metrics
    session_start: DateTime<Utc>,
    decisions_made: u32,
    actions_taken: u32,
    buildings_placed: u32,

    // Context window management
    token_count: usize,  // Approximate tokens in context
    last_summarized: DateTime<Utc>,
}

#[derive(Debug, Clone)]
struct ActionRecord {
    timestamp: DateTime<Utc>,
    action_type: String,  // "move_to", "place_entity", etc.
    parameters: serde_json::Value,
    result: ActionResult,
    duration: Duration,
}

#[derive(Debug, Clone)]
struct DecisionRecord {
    timestamp: DateTime<Utc>,
    context_summary: String,
    llm_reasoning: String,
    decision: String,
    outcome: DecisionOutcome,
}
```

---

### Episodic Memory Structure

```rust
#[derive(Debug, Clone)]
struct EpisodicMemory {
    session_id: String,
    start_time: DateTime<Utc>,
    end_time: Option<DateTime<Utc>>,

    // Complete history
    all_decisions: Vec<DecisionRecord>,
    all_actions: Vec<ActionRecord>,

    // Goal tracking
    goals_set: Vec<(String, DateTime<Utc>)>,
    goals_achieved: Vec<(String, DateTime<Utc>, Duration)>,
    goals_failed: Vec<(String, DateTime<Utc>, String)>,

    // Session summary
    total_buildings_placed: u32,
    total_items_crafted: u32,
    zones_created: Vec<String>,
    research_completed: Vec<String>,

    // Performance
    avg_decision_time: Duration,
    success_rate: f32,
    total_cost: f32, // LLM API cost
}
```

---

### Semantic Memory Structure

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
struct SemanticMemory {
    id: String,
    memory_type: MemoryType,

    // Content
    title: String,
    content: String,

    // Metadata
    confidence: f32,      // 0.0 to 1.0 (how sure are we this is correct?)
    uses: u32,            // How many times has this been referenced?
    success_rate: f32,    // When applied, how often does it work?

    // Context
    tags: Vec<String>,
    related_items: Vec<String>,
    related_buildings: Vec<String>,

    // Provenance
    learned_from: LearnedFrom,
    created_at: DateTime<Utc>,
    last_used: DateTime<Utc>,

    // Embedding for similarity search
    embedding: Option<Vec<f32>>, // Vector embedding for RAG
}

#[derive(Debug, Clone)]
enum MemoryType {
    Pattern,        // "1 miner feeds 2 furnaces"
    Strategy,       // "Build power before expanding"
    Problem,        // "Running out of power causes cascading failures"
    Solution,       // "Add accumulators near laser turrets"
    Layout,         // "This belt layout works well"
    Ratio,          // "Green science needs 2:1 iron:copper"
    Mistake,        // "Don't place furnaces too far from miners"
    Optimization,   // "Place labs in a line for easier beaconing"
}

#[derive(Debug, Clone)]
enum LearnedFrom {
    Experience { session_id: String, timestamp: DateTime<Utc> },
    UserTaught { user: String, timestamp: DateTime<Utc> },
    ExternalSource { source: String },
}
```

---

### Memory Storage

#### SQLite Schema (TODOs & Episodic Memory)

```sql
-- TODOs
CREATE TABLE todos (
    id TEXT PRIMARY KEY,
    parent_id TEXT,
    title TEXT NOT NULL,
    description TEXT,
    goal_level TEXT NOT NULL,
    status TEXT NOT NULL,
    priority INTEGER,
    progress REAL,
    created_at TIMESTAMP,
    started_at TIMESTAMP,
    completed_at TIMESTAMP,
    estimated_time INTEGER, -- seconds
    actual_time INTEGER,
    attempts INTEGER,
    last_error TEXT,
    tags TEXT, -- JSON array
    notes TEXT, -- JSON array
    FOREIGN KEY (parent_id) REFERENCES todos(id)
);

CREATE TABLE todo_dependencies (
    todo_id TEXT NOT NULL,
    depends_on_id TEXT NOT NULL,
    PRIMARY KEY (todo_id, depends_on_id),
    FOREIGN KEY (todo_id) REFERENCES todos(id),
    FOREIGN KEY (depends_on_id) REFERENCES todos(id)
);

-- Episodic Memory
CREATE TABLE sessions (
    session_id TEXT PRIMARY KEY,
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP,
    main_goal TEXT,
    total_decisions INTEGER,
    total_actions INTEGER,
    success_rate REAL,
    total_cost REAL
);

CREATE TABLE decisions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    session_id TEXT NOT NULL,
    timestamp TIMESTAMP NOT NULL,
    context_summary TEXT,
    llm_reasoning TEXT,
    decision TEXT,
    outcome TEXT,
    FOREIGN KEY (session_id) REFERENCES sessions(session_id)
);

CREATE TABLE actions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    session_id TEXT NOT NULL,
    timestamp TIMESTAMP NOT NULL,
    action_type TEXT NOT NULL,
    parameters TEXT, -- JSON
    result TEXT, -- JSON
    duration INTEGER, -- milliseconds
    success BOOLEAN,
    FOREIGN KEY (session_id) REFERENCES sessions(session_id)
);

-- Semantic Memory
CREATE TABLE semantic_memories (
    id TEXT PRIMARY KEY,
    memory_type TEXT NOT NULL,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    confidence REAL,
    uses INTEGER,
    success_rate REAL,
    tags TEXT, -- JSON array
    learned_from TEXT, -- JSON
    created_at TIMESTAMP,
    last_used TIMESTAMP
);
```

---

#### Vector Database (Semantic Memory)

**Using Qdrant (or similar)**:

```rust
use qdrant_client::prelude::*;

async fn store_semantic_memory(
    memory: &SemanticMemory,
    qdrant: &QdrantClient,
) -> Result<()> {
    // Generate embedding from content
    let embedding = generate_embedding(&memory.content).await?;

    // Store in Qdrant
    qdrant.upsert_points_blocking(
        "factorio_memories",
        vec![PointStruct::new(
            memory.id.clone(),
            embedding,
            json!({
                "title": memory.title,
                "content": memory.content,
                "type": format!("{:?}", memory.memory_type),
                "confidence": memory.confidence,
                "tags": memory.tags,
            })
        )],
        None,
    ).await?;

    Ok(())
}

async fn search_memories(
    query: &str,
    limit: usize,
    qdrant: &QdrantClient,
) -> Result<Vec<SemanticMemory>> {
    // Generate query embedding
    let query_embedding = generate_embedding(query).await?;

    // Search for similar memories
    let results = qdrant.search_points(&SearchPoints {
        collection_name: "factorio_memories".to_string(),
        vector: query_embedding,
        limit: limit as u64,
        with_payload: Some(true.into()),
        ..Default::default()
    }).await?;

    // Convert results to SemanticMemory objects
    let memories = results.result
        .into_iter()
        .map(|point| memory_from_point(point))
        .collect();

    Ok(memories)
}
```

---

### Memory Operations

#### Store New Memory

```rust
async fn learn_pattern(
    title: &str,
    content: &str,
    context: &Context,
) -> Result<SemanticMemory> {
    let memory = SemanticMemory {
        id: Uuid::new_v4().to_string(),
        memory_type: MemoryType::Pattern,
        title: title.to_string(),
        content: content.to_string(),
        confidence: 0.7, // Initial confidence
        uses: 0,
        success_rate: 0.0,
        tags: extract_tags(content),
        related_items: context.items.clone(),
        related_buildings: context.buildings.clone(),
        learned_from: LearnedFrom::Experience {
            session_id: context.session_id.clone(),
            timestamp: Utc::now(),
        },
        created_at: Utc::now(),
        last_used: Utc::now(),
        embedding: None,
    };

    // Store in SQLite
    db.insert_semantic_memory(&memory).await?;

    // Store in vector DB
    store_semantic_memory(&memory, &qdrant).await?;

    info!("Learned new pattern: {}", title);

    Ok(memory)
}
```

---

#### Retrieve Relevant Memories

```rust
async fn retrieve_relevant_memories(
    context: &str,
    limit: usize,
) -> Result<Vec<SemanticMemory>> {
    // Search vector DB for semantically similar memories
    let memories = search_memories(context, limit, &qdrant).await?;

    // Filter by confidence and recency
    let filtered: Vec<_> = memories
        .into_iter()
        .filter(|m| m.confidence > 0.5)
        .take(limit)
        .collect();

    // Update last_used timestamp
    for memory in &filtered {
        db.update_memory_last_used(&memory.id).await?;
    }

    Ok(filtered)
}
```

---

#### Update Memory Based on Outcome

```rust
async fn reinforce_memory(
    memory_id: &str,
    success: bool,
) -> Result<()> {
    let mut memory = db.get_semantic_memory(memory_id).await?;

    memory.uses += 1;

    // Update success rate (running average)
    let weight = 1.0 / memory.uses as f32;
    if success {
        memory.success_rate += weight * (1.0 - memory.success_rate);
        memory.confidence = (memory.confidence + 0.1).min(1.0);
    } else {
        memory.success_rate += weight * (0.0 - memory.success_rate);
        memory.confidence = (memory.confidence - 0.1).max(0.0);
    }

    db.update_semantic_memory(&memory).await?;

    Ok(())
}
```

---

## Context Building

### Building LLM Context

**Challenge**: LLM has limited context window (200k tokens for Claude)

**Strategy**: Include only relevant information

```rust
async fn build_llm_context(
    working_memory: &WorkingMemory,
) -> Result<String> {
    let mut context = String::new();

    // 1. System prompt (static, ~500 tokens)
    context.push_str(&load_system_prompt());

    // 2. Current goal and progress (~200 tokens)
    context.push_str(&format!(
        "\n## Current Goal\n{}\n\nProgress: {:.0}%\n",
        working_memory.main_goal,
        working_memory.goal_tree.progress() * 100.0
    ));

    // 3. Active TODOs (~500 tokens)
    context.push_str("\n## Active TODOs\n");
    for todo in &working_memory.active_todos {
        context.push_str(&format!(
            "- [{}] {}: {}\n",
            status_emoji(todo.status),
            todo.title,
            todo.description
        ));
    }

    // 4. Recent actions (last 10, ~1000 tokens)
    context.push_str("\n## Recent Actions\n");
    for action in working_memory.recent_actions.iter().rev().take(10) {
        context.push_str(&format!(
            "[{}] {}: {}\n",
            action.timestamp.format("%H:%M:%S"),
            action.action_type,
            summarize_action(action)
        ));
    }

    // 5. Current state (~300 tokens)
    context.push_str(&format!(
        "\n## Current State\n\
         Position: ({:.1}, {:.1})\n\
         Inventory highlights: {}\n\
         Active zone: {}\n",
        working_memory.player_position.x,
        working_memory.player_position.y,
        summarize_inventory(&working_memory.player_inventory),
        working_memory.active_zone.as_deref().unwrap_or("None")
    ));

    // 6. Current issues/blockers (~200 tokens)
    if !working_memory.current_blockers.is_empty() {
        context.push_str("\n## Current Issues\n");
        for blocker in &working_memory.current_blockers {
            context.push_str(&format!("⚠️ {}\n", blocker.description));
        }
    }

    // 7. Relevant memories from vector DB (~2000 tokens)
    let relevant_memories = retrieve_relevant_memories(
        &working_memory.current_focus,
        5
    ).await?;

    if !relevant_memories.is_empty() {
        context.push_str("\n## Relevant Past Learnings\n");
        for memory in relevant_memories {
            context.push_str(&format!(
                "💡 {}: {}\n   (confidence: {:.0}%, used {} times)\n",
                memory.title,
                memory.content,
                memory.confidence * 100.0,
                memory.uses
            ));
        }
    }

    // 8. Factory state summary from graph (~1000 tokens)
    let factory_summary = get_factory_summary().await?;
    context.push_str("\n## Factory Status\n");
    context.push_str(&factory_summary);

    // Total: ~5,700 tokens (plenty of room for LLM reasoning)

    Ok(context)
}
```

---

### Context Summarization

When context grows too large, summarize older information:

```rust
async fn summarize_working_memory(
    memory: &mut WorkingMemory,
    llm: &LLM,
) -> Result<()> {
    // If action history > 50, summarize oldest 20
    if memory.recent_actions.len() > 50 {
        let to_summarize: Vec<_> = memory.recent_actions
            .drain(0..20)
            .collect();

        let summary = llm.summarize(&format!(
            "Summarize these actions in 2-3 sentences:\n{}",
            format_actions(&to_summarize)
        )).await?;

        // Store summary as a note
        memory.notes.push(Note {
            timestamp: Utc::now(),
            content: summary,
            note_type: NoteType::ActionSummary,
        });
    }

    memory.last_summarized = Utc::now();

    Ok(())
}
```

---

## Examples

### Example 1: Learning a Pattern

**Scenario**: AI discovers that 1 miner efficiently feeds 2 furnaces

```rust
// During execution, AI observes production rates
let miner_rate = 0.525; // items/s
let furnace_rate = 0.94; // items/s (when fully supplied)

// AI realizes: 1 miner (0.525/s) can feed 2 furnaces (0.525/2 ≈ 0.26/s each)
// but starves 3 furnaces (0.525/3 ≈ 0.18/s each)

// LLM learns this pattern
learn_pattern(
    "Miner to Furnace Ratio",
    "One burner mining drill (0.525 items/s) can efficiently supply 2 stone furnaces \
     (0.26 items/s each). Adding a 3rd furnace will cause input starvation. \
     For 4+ furnaces, add a second miner.",
    &context
).await?;
```

**Later usage**:

```
LLM: "I need to set up iron smelting. Let me check my memories..."

Retrieved memory:
💡 Miner to Furnace Ratio: One burner mining drill can efficiently supply
   2 stone furnaces. For 4+ furnaces, add a second miner.
   (confidence: 85%, used 3 times)

LLM: "I want 4 furnaces for good production. Based on my memory, I need 2 miners."
```

---

### Example 2: TODO Decomposition

**Initial Goal**: "Automate green science production"

```rust
// LLM decomposes into tactical TODOs
create_todo(
    "Set up iron production chain",
    "Build complete iron smelting: miners, furnaces, output storage",
    GoalLevel::Tactical,
    Some(main_goal_id)
).await?;

// LLM further decomposes tactical TODO
decompose_todo(iron_production_id, &llm).await?;

// Creates operational TODOs:
// - "Find and navigate to iron ore patch"
// - "Place 2 miners on iron ore"
// - "Place 4 furnaces near miners"
// - "Connect miners to furnaces with inserters"
// - "Add fuel to all buildings"
// - "Place output chest with inserter"
```

**Task tree**:
```
Main Goal: Automate green science
└─ Tactical: Set up iron production chain
   ├─ Operational: Find iron ore
   │  └─ Task: find_nearest_resource("iron-ore")
   ├─ Operational: Place 2 miners
   │  ├─ Task: move_to(125, -45)
   │  ├─ Task: place_entity("burner-mining-drill", ...)
   │  └─ Task: place_entity("burner-mining-drill", ...)
   └─ Operational: Place 4 furnaces
      ├─ Task: place_entity("stone-furnace", (125, -43))
      ├─ Task: place_entity("stone-furnace", (128, -43))
      ├─ Task: place_entity("stone-furnace", (131, -43))
      └─ Task: place_entity("stone-furnace", (134, -43))
```

---

### Example 3: Memory-Guided Recovery

**Scenario**: Power brownout detected

```rust
// Detected issue
detect_issue(Issue {
    type: IssueType::PowerShortage,
    severity: Severity::High,
    description: "Power satisfaction at 45%, production halted",
});

// Query memories for solutions
let memories = retrieve_relevant_memories(
    "power shortage brownout solution",
    3
).await?;

// Retrieved memory:
// "When power shortage occurs, immediately build more boilers and steam engines.
//  Don't try to optimize existing setup first - just add capacity.
//  Ratio: 1 boiler to 2 steam engines."

// LLM applies learned solution
create_todo(
    "Emergency power expansion",
    "Add 2 boilers + 4 steam engines to resolve brownout (based on past learning)",
    GoalLevel::Tactical,
    None  // Urgent, no parent
).await?;
```

---

### Example 4: Context Window Management

```rust
// Every 10 minutes
async fn maintain_context_window() {
    let mut memory = get_working_memory().await?;

    // Check token count (approximate)
    let token_count = estimate_tokens(&memory);

    if token_count > 50_000 {
        info!("Context window getting large, summarizing...");

        // Summarize oldest actions
        summarize_working_memory(&mut memory, &llm).await?;

        // Archive completed TODOs older than 10 minutes
        archive_old_todos(&mut memory).await?;

        // Keep only last 20 decisions (archive rest)
        archive_old_decisions(&mut memory).await?;

        info!("Context window reduced to ~{} tokens", estimate_tokens(&memory));
    }
}
```

---

## Summary

### TODO System
- **Hierarchical**: Strategic → Tactical → Operational → Task
- **Status tracking**: Pending, InProgress, Completed, Failed, Blocked
- **Dependencies**: TODOs can depend on other TODOs
- **Storage**: SQLite for structure and queries
- **Visualization**: CLI/web view of task tree

### Memory Types
1. **Working Memory**: Current session (in-memory + LLM context)
2. **Episodic Memory**: Session history (SQLite)
3. **Semantic Memory**: Learned patterns (Vector DB + SQLite)
4. **Structural Memory**: Factory state (Neo4j)
5. **Procedural Memory**: Game knowledge (static data)

### Storage Strategy
- **Neo4j**: Factory structure and relationships
- **Vector DB** (Qdrant): Semantic memories for RAG
- **SQLite**: TODOs, episodic history, structured data
- **In-memory**: Current working state, LLM context

### Key Features
- ✅ Learn from experience (patterns, strategies)
- ✅ Remember past failures (avoid repeating)
- ✅ Retrieve relevant memories (RAG)
- ✅ Context window management (summarization)
- ✅ Task dependencies and priorities
- ✅ Progress tracking across sessions

---

*This TODO and memory system provides the AI agent with both short-term task management and long-term learning capabilities.*
