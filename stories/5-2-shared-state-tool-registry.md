# Story 5-2: Shared State & Tool Registry

## Overview
Implement shared state management and tool registry for multi-agent architecture with proper tool distribution across agents.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 4-6 hours
**Depends On**: 5-1 (rs-graph-llm integration)
**Blocks**: 5-3, 5-4, 5-5, 5-6 (all agent implementations)

---

## Description

Create the shared state infrastructure and tool registry that all agents will use. This includes:
1. SharedState for coordinating between agents
2. Tool registry with proper categorization
3. Tool distribution (query/graph/knowledge/validation for most agents, action tools only for Executor)
4. Game state caching to avoid redundant queries

### Why This Matters
- All agents need access to shared game state
- Tool distribution prevents critics from accidentally executing actions
- Caching reduces API calls and improves performance
- Foundation for all agent implementations
- Required before any agent can function

---

## Tasks

### Shared State
- [ ] Implement SharedState structure
- [ ] Add goal tracking (current goal, history)
- [ ] Add plan tracking (current plan, versions)
- [ ] Add critic review aggregation
- [ ] Add execution status tracking
- [ ] Implement thread-safe access (RwLock)

### Tool Registry
- [ ] Create tool categorization system
- [ ] Wrap all existing Query tools
- [ ] Wrap all existing Graph tools
- [ ] Wrap all existing Knowledge tools
- [ ] Wrap all existing Validation tools
- [ ] Wrap all existing Action tools
- [ ] Create tool builder for each agent type

### Game State Cache
- [ ] Implement cache structure
- [ ] Add timestamp-based freshness checks
- [ ] Cache player info (5s TTL)
- [ ] Cache research status (30s TTL)
- [ ] Cache production stats (10s TTL)
- [ ] Add cache invalidation on actions

### Integration
- [ ] Connect SharedState to ModClient
- [ ] Connect SharedState to Neo4j Graph
- [ ] Add telemetry hooks
- [ ] Create helper methods for common queries
- [ ] Add tests for concurrent access

---

## Acceptance Criteria

### Must Have
- ✅ SharedState implemented with thread-safe access
- ✅ All existing tools wrapped and categorized
- ✅ Tool registry can distribute tools by agent type
- ✅ Game state cache working with TTL
- ✅ Multiple agents can safely access shared state
- ✅ Cache reduces redundant queries (verified)
- ✅ No race conditions or deadlocks

### Should Have
- ✅ Cache hit rate > 60% for repeated queries
- ✅ Clear separation between query and action tools
- ✅ Helper methods for common operations
- ✅ Telemetry for cache performance

### Nice to Have
- ✅ Cache warming on startup
- ✅ Adaptive TTL based on change frequency
- ✅ Cache statistics dashboard

---

## Success Criteria

**Functional**:
- All tools accessible through registry
- Shared state works across agents
- Cache correctly serves fresh data
- No tool access violations

**Quality**:
- Thread-safe concurrent access
- Clean tool categorization
- Well-documented APIs
- Proper error handling

**Performance**:
- SharedState access < 1ms
- Cache lookup < 0.1ms
- Cache hit rate > 60%
- No memory leaks

---

## Implementation Guide

### SharedState Structure

`multi_agent/state.rs`:
```rust
use std::sync::Arc;
use tokio::sync::RwLock;
use chrono::{DateTime, Utc};
use neo4rs::Graph;
use crate::mod_client::ModClient;
use crate::telemetry::TelemetryCollector;
use super::messages::{Plan, CriticReview};

/// Shared state accessible to all agents
#[derive(Clone)]
pub struct SharedState {
    // Current workflow state
    pub current_goal: Arc<RwLock<Option<Goal>>>,
    pub goal_history: Arc<RwLock<Vec<Goal>>>,

    pub current_plan: Arc<RwLock<Option<Plan>>>,
    pub plan_versions: Arc<RwLock<Vec<PlanVersion>>>,

    pub critic_reviews: Arc<RwLock<Vec<CriticReview>>>,
    pub execution_status: Arc<RwLock<Option<ExecutionStatus>>>,

    // External systems
    pub mod_client: Arc<ModClient>,
    pub graph: Arc<Graph>,
    pub telemetry: Arc<TelemetryCollector>,

    // Cached game state
    pub cache: Arc<RwLock<GameStateCache>>,

    // Tool registry
    pub tools: Arc<ToolRegistry>,
}

impl SharedState {
    pub fn new(
        mod_client: Arc<ModClient>,
        graph: Arc<Graph>,
        telemetry: Arc<TelemetryCollector>,
    ) -> Self {
        let tools = Arc::new(ToolRegistry::new(
            mod_client.clone(),
            graph.clone(),
        ));

        Self {
            current_goal: Arc::new(RwLock::new(None)),
            goal_history: Arc::new(RwLock::new(Vec::new())),
            current_plan: Arc::new(RwLock::new(None)),
            plan_versions: Arc::new(RwLock::new(Vec::new())),
            critic_reviews: Arc::new(RwLock::new(Vec::new())),
            execution_status: Arc::new(RwLock::new(None)),
            mod_client,
            graph,
            telemetry,
            cache: Arc::new(RwLock::new(GameStateCache::new())),
            tools,
        }
    }

    // ===== Goal Management =====

    pub async fn set_goal(&self, goal: Goal) -> Result<()> {
        // Archive previous goal
        if let Some(prev_goal) = self.current_goal.read().await.clone() {
            let mut history = self.goal_history.write().await;
            history.push(prev_goal);
        }

        // Set new goal
        let mut current = self.current_goal.write().await;
        *current = Some(goal.clone());

        // Clear plan and reviews (new goal = start fresh)
        *self.current_plan.write().await = None;
        *self.critic_reviews.write().await = Vec::new();

        self.telemetry.record_goal_set(&goal).await;
        Ok(())
    }

    pub async fn get_goal(&self) -> Option<Goal> {
        self.current_goal.read().await.clone()
    }

    // ===== Plan Management =====

    pub async fn set_plan(&self, plan: Plan) -> Result<()> {
        // Archive previous version
        if let Some(prev_plan) = self.current_plan.read().await.clone() {
            let version = PlanVersion {
                plan: prev_plan,
                timestamp: Utc::now(),
                reason: "Superseded by new plan".to_string(),
            };
            let mut versions = self.plan_versions.write().await;
            versions.push(version);
        }

        // Set new plan
        let mut current = self.current_plan.write().await;
        *current = Some(plan.clone());

        self.telemetry.record_plan_created(&plan).await;
        Ok(())
    }

    pub async fn get_plan(&self) -> Option<Plan> {
        self.current_plan.read().await.clone()
    }

    // ===== Critic Review Management =====

    pub async fn add_review(&self, review: CriticReview) -> Result<()> {
        let mut reviews = self.critic_reviews.write().await;
        reviews.push(review.clone());

        self.telemetry.record_review_submitted(&review).await;
        Ok(())
    }

    pub async fn get_reviews(&self) -> Vec<CriticReview> {
        self.critic_reviews.read().await.clone()
    }

    pub async fn clear_reviews(&self) {
        self.critic_reviews.write().await.clear();
    }

    // ===== Execution Status =====

    pub async fn set_execution_status(&self, status: ExecutionStatus) {
        *self.execution_status.write().await = Some(status);
    }

    pub async fn get_execution_status(&self) -> Option<ExecutionStatus> {
        self.execution_status.read().await.clone()
    }
}

#[derive(Debug, Clone)]
pub struct Goal {
    pub id: String,
    pub description: String,
    pub success_criteria: serde_json::Value,
    pub priority: String,
    pub context: serde_json::Value,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone)]
pub struct PlanVersion {
    pub plan: Plan,
    pub timestamp: DateTime<Utc>,
    pub reason: String,
}

#[derive(Debug, Clone)]
pub struct ExecutionStatus {
    pub plan_id: String,
    pub status: String,
    pub steps_completed: usize,
    pub steps_total: usize,
    pub current_step: Option<String>,
    pub errors: Vec<String>,
}
```

### Game State Cache

`multi_agent/cache.rs`:
```rust
use chrono::{DateTime, Utc};
use crate::types::{PlayerInfo, ResearchStatus, ProductionStats};

/// Game state cache with TTL
#[derive(Debug, Clone)]
pub struct GameStateCache {
    // Cached data with timestamps
    pub player_info: Option<CachedData<PlayerInfo>>,
    pub research_status: Option<CachedData<ResearchStatus>>,
    pub production_stats: std::collections::HashMap<String, CachedData<ProductionStats>>,

    // Cache statistics
    pub stats: CacheStats,
}

#[derive(Debug, Clone)]
pub struct CachedData<T> {
    pub data: T,
    pub cached_at: DateTime<Utc>,
    pub ttl_seconds: i64,
}

impl<T> CachedData<T> {
    pub fn new(data: T, ttl_seconds: i64) -> Self {
        Self {
            data,
            cached_at: Utc::now(),
            ttl_seconds,
        }
    }

    pub fn is_fresh(&self) -> bool {
        let elapsed = (Utc::now() - self.cached_at).num_seconds();
        elapsed < self.ttl_seconds
    }
}

#[derive(Debug, Clone, Default)]
pub struct CacheStats {
    pub hits: u64,
    pub misses: u64,
    pub invalidations: u64,
}

impl CacheStats {
    pub fn hit_rate(&self) -> f64 {
        if self.hits + self.misses == 0 {
            return 0.0;
        }
        self.hits as f64 / (self.hits + self.misses) as f64
    }
}

impl GameStateCache {
    pub fn new() -> Self {
        Self {
            player_info: None,
            research_status: None,
            production_stats: std::collections::HashMap::new(),
            stats: CacheStats::default(),
        }
    }

    // Player info (5 second TTL - changes frequently due to position)
    pub fn get_player_info(&mut self) -> Option<PlayerInfo> {
        if let Some(cached) = &self.player_info {
            if cached.is_fresh() {
                self.stats.hits += 1;
                return Some(cached.data.clone());
            }
        }
        self.stats.misses += 1;
        None
    }

    pub fn set_player_info(&mut self, info: PlayerInfo) {
        self.player_info = Some(CachedData::new(info, 5));
    }

    // Research status (30 second TTL - doesn't change often)
    pub fn get_research_status(&mut self) -> Option<ResearchStatus> {
        if let Some(cached) = &self.research_status {
            if cached.is_fresh() {
                self.stats.hits += 1;
                return Some(cached.data.clone());
            }
        }
        self.stats.misses += 1;
        None
    }

    pub fn set_research_status(&mut self, status: ResearchStatus) {
        self.research_status = Some(CachedData::new(status, 30));
    }

    // Production stats (10 second TTL - moderate change frequency)
    pub fn get_production_stats(&mut self, item: &str) -> Option<ProductionStats> {
        if let Some(cached) = self.production_stats.get(item) {
            if cached.is_fresh() {
                self.stats.hits += 1;
                return Some(cached.data.clone());
            }
        }
        self.stats.misses += 1;
        None
    }

    pub fn set_production_stats(&mut self, item: String, stats: ProductionStats) {
        self.production_stats.insert(item, CachedData::new(stats, 10));
    }

    // Invalidate cache (called after actions that change state)
    pub fn invalidate_all(&mut self) {
        self.player_info = None;
        self.research_status = None;
        self.production_stats.clear();
        self.stats.invalidations += 1;
    }

    pub fn invalidate_player_info(&mut self) {
        self.player_info = None;
        self.stats.invalidations += 1;
    }
}
```

### Tool Registry

`multi_agent/tools.rs`:
```rust
use std::sync::Arc;
use crate::mod_client::ModClient;
use neo4rs::Graph;

/// Tool registry - categorizes and distributes tools to agents
pub struct ToolRegistry {
    mod_client: Arc<ModClient>,
    graph: Arc<Graph>,
}

impl ToolRegistry {
    pub fn new(mod_client: Arc<ModClient>, graph: Arc<Graph>) -> Self {
        Self { mod_client, graph }
    }

    /// Get tools for Overseer (Query + Graph + Knowledge + Validation)
    pub fn get_overseer_tools(&self) -> Vec<Tool> {
        let mut tools = Vec::new();
        tools.extend(self.get_query_tools());
        tools.extend(self.get_graph_tools());
        tools.extend(self.get_knowledge_tools());
        tools.extend(self.get_validation_tools());
        tools
    }

    /// Get tools for Planner (Query + Graph + Knowledge + Validation)
    pub fn get_planner_tools(&self) -> Vec<Tool> {
        let mut tools = Vec::new();
        tools.extend(self.get_query_tools());
        tools.extend(self.get_graph_tools());
        tools.extend(self.get_knowledge_tools());
        tools.extend(self.get_validation_tools());
        tools
    }

    /// Get tools for Critics (Query + Graph + Knowledge + Validation)
    pub fn get_critic_tools(&self) -> Vec<Tool> {
        let mut tools = Vec::new();
        tools.extend(self.get_query_tools());
        tools.extend(self.get_graph_tools());
        tools.extend(self.get_knowledge_tools());
        tools.extend(self.get_validation_tools());
        tools
    }

    /// Get tools for Executor (Query + Action)
    pub fn get_executor_tools(&self) -> Vec<Tool> {
        let mut tools = Vec::new();
        tools.extend(self.get_query_tools());
        tools.extend(self.get_action_tools());
        tools
    }

    // ===== Query Tools =====
    fn get_query_tools(&self) -> Vec<Tool> {
        vec![
            Tool::new("get_player_info", self.mod_client.clone()),
            Tool::new("scan_area", self.mod_client.clone()),
            Tool::new("get_production_stats", self.mod_client.clone()),
            Tool::new("find_nearest_resource", self.mod_client.clone()),
            Tool::new("get_entity_details", self.mod_client.clone()),
        ]
    }

    // ===== Graph Tools =====
    fn get_graph_tools(&self) -> Vec<Tool> {
        vec![
            Tool::new("trace_production_chain", self.graph.clone()),
            Tool::new("find_producers", self.graph.clone()),
            Tool::new("find_consumers", self.graph.clone()),
            Tool::new("get_zone_buildings", self.graph.clone()),
            Tool::new("find_bottlenecks", self.graph.clone()),
        ]
    }

    // ===== Knowledge Tools =====
    fn get_knowledge_tools(&self) -> Vec<Tool> {
        vec![
            Tool::new("get_recipe", self.mod_client.clone()),
            Tool::new("get_entity_info", self.mod_client.clone()),
            Tool::new("list_available_recipes", self.mod_client.clone()),
            Tool::new("get_technology_info", self.mod_client.clone()),
            Tool::new("get_research_status", self.mod_client.clone()),
        ]
    }

    // ===== Validation Tools =====
    fn get_validation_tools(&self) -> Vec<Tool> {
        vec![
            Tool::new("check_can_place", self.mod_client.clone()),
            Tool::new("check_can_craft", self.mod_client.clone()),
            Tool::new("check_can_research", self.mod_client.clone()),
            Tool::new("check_path_exists", self.mod_client.clone()),
        ]
    }

    // ===== Action Tools (Executor only!) =====
    fn get_action_tools(&self) -> Vec<Tool> {
        vec![
            Tool::new("move_to", self.mod_client.clone()),
            Tool::new("mine_entity", self.mod_client.clone()),
            Tool::new("craft_item", self.mod_client.clone()),
            Tool::new("place_entity", self.mod_client.clone()),
            Tool::new("insert_item", self.mod_client.clone()),
            Tool::new("take_item", self.mod_client.clone()),
            Tool::new("set_recipe", self.mod_client.clone()),
            Tool::new("start_research", self.mod_client.clone()),
        ]
    }
}

/// Tool wrapper for rs-graph-llm
#[derive(Clone)]
pub struct Tool {
    pub name: String,
    pub description: String,
    pub parameters: serde_json::Value,
    handler: Arc<dyn ToolHandler>,
}

impl Tool {
    pub fn new<T: ToolHandler + 'static>(name: &str, handler: Arc<T>) -> Self {
        Self {
            name: name.to_string(),
            description: Self::get_description(name),
            parameters: Self::get_parameters(name),
            handler,
        }
    }

    fn get_description(name: &str) -> String {
        // Load from TOOL_SPECIFICATION.md or hardcode
        match name {
            "get_player_info" => "Get current player information including position, inventory, and status".to_string(),
            "scan_area" => "Scan an area to detect entities, resources, and terrain".to_string(),
            "trace_production_chain" => "Trace the complete production chain for an item".to_string(),
            // ... more descriptions
            _ => format!("Tool: {}", name),
        }
    }

    fn get_parameters(name: &str) -> serde_json::Value {
        // Load parameter schemas
        json!({
            "type": "object",
            "properties": {},
            "required": []
        })
    }

    pub async fn execute(&self, params: serde_json::Value) -> Result<serde_json::Value> {
        self.handler.execute(&self.name, params).await
    }
}

/// Tool handler trait
#[async_trait::async_trait]
pub trait ToolHandler: Send + Sync {
    async fn execute(&self, tool_name: &str, params: serde_json::Value) -> Result<serde_json::Value>;
}

// Implement ToolHandler for ModClient and Graph
// (delegate to existing methods)
```

### Helper Methods

`multi_agent/state.rs` (continued):
```rust
impl SharedState {
    /// Get player info (with caching)
    pub async fn get_player_info(&self) -> Result<PlayerInfo> {
        // Check cache first
        let mut cache = self.cache.write().await;
        if let Some(info) = cache.get_player_info() {
            return Ok(info);
        }

        // Cache miss - query from game
        drop(cache); // Release write lock
        let info = self.mod_client.get_player_info().await?;

        // Update cache
        let mut cache = self.cache.write().await;
        cache.set_player_info(info.clone());

        Ok(info)
    }

    /// Get research status (with caching)
    pub async fn get_research_status(&self) -> Result<ResearchStatus> {
        let mut cache = self.cache.write().await;
        if let Some(status) = cache.get_research_status() {
            return Ok(status);
        }

        drop(cache);
        let status = self.mod_client.get_research_status().await?;

        let mut cache = self.cache.write().await;
        cache.set_research_status(status.clone());

        Ok(status)
    }

    /// Get production stats (with caching)
    pub async fn get_production_stats(&self, item: &str) -> Result<ProductionStats> {
        let mut cache = self.cache.write().await;
        if let Some(stats) = cache.get_production_stats(item) {
            return Ok(stats);
        }

        drop(cache);
        let stats = self.mod_client.get_production_stats(item).await?;

        let mut cache = self.cache.write().await;
        cache.set_production_stats(item.to_string(), stats.clone());

        Ok(stats)
    }

    /// Invalidate cache after action
    pub async fn invalidate_cache(&self) {
        let mut cache = self.cache.write().await;
        cache.invalidate_all();
    }

    /// Get cache statistics
    pub async fn get_cache_stats(&self) -> CacheStats {
        self.cache.read().await.stats.clone()
    }
}
```

---

## Testing

### Manual Test

```bash
cd agent_server

# Build with new code
cargo build

# Run tests
cargo test shared_state
cargo test tool_registry
cargo test cache

# Expected: All tests pass
```

### Unit Tests

```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_shared_state_goal_management() {
        let state = create_test_shared_state().await;

        let goal = Goal {
            id: "test_goal".to_string(),
            description: "Test goal".to_string(),
            success_criteria: json!({}),
            priority: "high".to_string(),
            context: json!({}),
            created_at: Utc::now(),
        };

        state.set_goal(goal.clone()).await.unwrap();
        let retrieved = state.get_goal().await;

        assert_eq!(retrieved.unwrap().id, "test_goal");
    }

    #[tokio::test]
    async fn test_concurrent_access() {
        let state = create_test_shared_state().await;

        // Spawn multiple tasks accessing shared state
        let mut handles = vec![];
        for i in 0..10 {
            let state_clone = state.clone();
            let handle = tokio::spawn(async move {
                let goal = Goal {
                    id: format!("goal_{}", i),
                    description: format!("Goal {}", i),
                    success_criteria: json!({}),
                    priority: "low".to_string(),
                    context: json!({}),
                    created_at: Utc::now(),
                };
                state_clone.set_goal(goal).await.unwrap();
            });
            handles.push(handle);
        }

        for handle in handles {
            handle.await.unwrap();
        }

        // Should have last goal set
        let goal = state.get_goal().await.unwrap();
        assert!(goal.id.starts_with("goal_"));
    }

    #[tokio::test]
    async fn test_cache_freshness() {
        let mut cache = GameStateCache::new();

        let info = PlayerInfo {
            position: Position { x: 0.0, y: 0.0 },
            inventory: vec![],
        };

        cache.set_player_info(info.clone());

        // Should be fresh immediately
        assert!(cache.get_player_info().is_some());

        // Wait 6 seconds (TTL is 5 seconds)
        tokio::time::sleep(tokio::time::Duration::from_secs(6)).await;

        // Should be stale now
        assert!(cache.get_player_info().is_none());
    }

    #[tokio::test]
    async fn test_tool_registry_distribution() {
        let mod_client = Arc::new(create_test_mod_client().await);
        let graph = Arc::new(create_test_graph().await);
        let registry = ToolRegistry::new(mod_client, graph);

        // Overseer gets query + graph + knowledge + validation
        let overseer_tools = registry.get_overseer_tools();
        assert!(!overseer_tools.is_empty());
        assert!(overseer_tools.iter().any(|t| t.name == "get_player_info"));
        assert!(overseer_tools.iter().any(|t| t.name == "trace_production_chain"));
        assert!(!overseer_tools.iter().any(|t| t.name == "move_to")); // No actions

        // Executor gets query + action
        let executor_tools = registry.get_executor_tools();
        assert!(executor_tools.iter().any(|t| t.name == "get_player_info"));
        assert!(executor_tools.iter().any(|t| t.name == "move_to")); // Has actions
        assert!(!executor_tools.iter().any(|t| t.name == "trace_production_chain")); // No graph tools
    }

    #[tokio::test]
    async fn test_cache_statistics() {
        let state = create_test_shared_state().await;

        // Generate some cache hits and misses
        for _ in 0..10 {
            let _ = state.get_player_info().await;
        }

        let stats = state.get_cache_stats().await;
        assert!(stats.hits > 0);
        assert!(stats.misses > 0);
        assert!(stats.hit_rate() > 0.0);
    }
}
```

---

## Definition of Done

- [ ] SharedState structure implemented
- [ ] Thread-safe concurrent access verified
- [ ] Tool registry categorizes all tools
- [ ] Tool distribution by agent type works
- [ ] Game state cache implemented with TTL
- [ ] Cache hit rate > 60% in tests
- [ ] Helper methods for common queries
- [ ] Integration with ModClient and Graph
- [ ] All unit tests pass
- [ ] Concurrent access tests pass
- [ ] Documentation complete
- [ ] Code follows guidelines

---

## Notes

### Tool Distribution Rationale

**Query/Graph/Knowledge/Validation for Most Agents:**
- These tools READ state but don't change it
- Safe for critics to use when evaluating plans
- Planner needs these to gather information
- Overseer needs these to verify claims

**Action Tools ONLY for Executor:**
- These tools WRITE state (move, place, craft)
- Only Executor should execute actions
- Prevents critics from accidentally changing game state
- Clear separation of concerns

### Cache TTL Guidelines

**5 seconds (player_info):**
- Player position changes frequently
- Inventory changes often
- Need relatively fresh data

**30 seconds (research_status):**
- Research doesn't complete instantly
- Can tolerate some staleness
- Reduces query load

**10 seconds (production_stats):**
- Production rates change moderately
- Balance between freshness and performance

### Performance Considerations

**RwLock vs Mutex:**
- Use RwLock for shared state (many readers, few writers)
- Allows concurrent reads
- Only blocks on write

**Cache Design:**
- Per-item TTL (not global)
- Allows different freshness requirements
- Tracks statistics for tuning

---

## References
- `5-1-rs-graph-llm-integration.md` - Framework setup
- `AGENT_PERSONAS.md` - Tool requirements per agent
- `TOOL_SPECIFICATION.md` - Tool definitions
- `ARCHITECTURE.md` - System architecture
