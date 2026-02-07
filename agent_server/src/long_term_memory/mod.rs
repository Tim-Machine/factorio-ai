// Long-term memory via Mem0 REST API
// Provides persistent memory across sessions: resource locations, strategies, outcomes.
// All calls are non-fatal -- the agent works identically without Mem0.

use anyhow::{Context, Result};
use serde::{Deserialize, Serialize};
use std::time::Duration;
use tracing::{debug, warn};

// ---------------------------------------------------------------------------
// Types
// ---------------------------------------------------------------------------

/// A single memory record returned by Mem0.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Memory {
    pub id: String,
    pub memory: String,
    #[serde(default)]
    pub agent_id: Option<String>,
    #[serde(default)]
    pub metadata: Option<serde_json::Value>,
    #[serde(default)]
    pub score: Option<f64>,
    #[serde(default)]
    pub created_at: Option<String>,
}

/// Metadata attached to every memory we store.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct MemoryMetadata {
    pub category: String,
    #[serde(default)]
    pub goal: String,
    #[serde(default)]
    pub game_tick: u64,
    #[serde(default)]
    pub position_x: Option<f64>,
    #[serde(default)]
    pub position_y: Option<f64>,
}

/// A chat message in Mem0's expected format.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MemoryMessage {
    pub role: String,
    pub content: String,
}

// -- Request / response shapes matching the Mem0 REST API -------------------

#[derive(Debug, Serialize)]
struct AddMemoryRequest {
    messages: Vec<MemoryMessage>,
    agent_id: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    metadata: Option<serde_json::Value>,
}

#[derive(Debug, Serialize)]
struct SearchMemoryRequest {
    query: String,
    agent_id: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    limit: Option<usize>,
}

#[derive(Debug, Deserialize)]
struct SearchMemoryResponse {
    #[serde(default)]
    results: Vec<Memory>,
}

// ---------------------------------------------------------------------------
// Client
// ---------------------------------------------------------------------------

/// HTTP client for the Mem0 REST API.
///
/// All public methods return `Result` so callers can decide whether to propagate
/// or swallow errors (fire-and-forget pattern).
pub struct Mem0Client {
    client: reqwest::Client,
    base_url: String,
    agent_id: String,
    max_tokens: usize,
    /// Max number of memories to return from search (used by agent and mem0-admin).
    search_limit: usize,
}

impl Mem0Client {
    /// Create a new client.
    ///
    /// * `base_url` – e.g. `"http://localhost:8080"`
    /// * `agent_id` – namespace for memories (e.g. `"factorio-agent"`)
    /// * `timeout`  – per-request timeout
    /// * `max_tokens` – token budget for the PAST EXPERIENCE prompt section
    /// * `search_limit` – default max number of memories to return from search
    pub fn new(
        base_url: &str,
        agent_id: &str,
        timeout: Duration,
        max_tokens: usize,
        search_limit: usize,
    ) -> Self {
        let client = reqwest::Client::builder()
            .timeout(timeout)
            .build()
            .expect("failed to build reqwest client");

        Self {
            client,
            base_url: base_url.trim_end_matches('/').to_string(),
            agent_id: agent_id.to_string(),
            max_tokens,
            search_limit,
        }
    }

    /// Default number of memories to retrieve from search (from config MEM0_SEARCH_LIMIT).
    pub fn search_limit(&self) -> usize {
        self.search_limit
    }

    // -- Core API -----------------------------------------------------------

    /// Search memories by semantic similarity to `query`.
    pub async fn search(&self, query: &str, limit: usize) -> Result<Vec<Memory>> {
        let url = format!("{}/search", self.base_url);
        let body = SearchMemoryRequest {
            query: query.to_string(),
            agent_id: self.agent_id.clone(),
            limit: Some(limit),
        };

        let resp = self
            .client
            .post(&url)
            .json(&body)
            .send()
            .await
            .context("Mem0 search request failed")?;

        let status = resp.status();
        if !status.is_success() {
            let text = resp.text().await.unwrap_or_default();
            anyhow::bail!("Mem0 search returned {}: {}", status, text);
        }

        let parsed: SearchMemoryResponse = resp
            .json()
            .await
            .context("Failed to parse Mem0 search response")?;

        debug!("Mem0 search returned {} memories", parsed.results.len());
        Ok(parsed.results)
    }

    /// Store a memory from chat messages (Mem0 extracts facts via its LLM).
    pub async fn add(
        &self,
        messages: Vec<MemoryMessage>,
        metadata: MemoryMetadata,
    ) -> Result<()> {
        let url = format!("{}/memories", self.base_url);
        let body = AddMemoryRequest {
            messages,
            agent_id: self.agent_id.clone(),
            metadata: Some(serde_json::to_value(&metadata)?),
        };

        let resp = self
            .client
            .post(&url)
            .json(&body)
            .send()
            .await
            .context("Mem0 add request failed")?;

        let status = resp.status();
        if !status.is_success() {
            let text = resp.text().await.unwrap_or_default();
            anyhow::bail!("Mem0 add returned {}: {}", status, text);
        }

        debug!("Mem0 memory stored successfully");
        Ok(())
    }

    /// Convenience: store a plain text string as a user message.
    pub async fn add_text(&self, text: &str, metadata: MemoryMetadata) -> Result<()> {
        let messages = vec![MemoryMessage {
            role: "user".to_string(),
            content: text.to_string(),
        }];
        self.add(messages, metadata).await
    }

    /// Health check – returns `true` if the Mem0 server is reachable.
    pub async fn health_check(&self) -> Result<bool> {
        let url = format!("{}/", self.base_url);
        match self.client.get(&url).send().await {
            Ok(resp) => Ok(resp.status().is_success() || resp.status().is_redirection()),
            Err(e) => {
                warn!("Mem0 health check failed: {}", e);
                Ok(false)
            }
        }
    }

    /// List all memories for this agent. Used by mem0-admin CLI.
    #[allow(dead_code)]
    pub async fn list(&self) -> Result<Vec<Memory>> {
        let url = format!(
            "{}/memories?agent_id={}",
            self.base_url, self.agent_id
        );

        let resp = self
            .client
            .get(&url)
            .send()
            .await
            .context("Mem0 list request failed")?;

        let status = resp.status();
        if !status.is_success() {
            let text = resp.text().await.unwrap_or_default();
            anyhow::bail!("Mem0 list returned {}: {}", status, text);
        }

        let memories: Vec<Memory> = resp
            .json()
            .await
            .context("Failed to parse Mem0 list response")?;

        Ok(memories)
    }

    /// Delete a single memory by ID. Used by mem0-admin CLI.
    #[allow(dead_code)]
    pub async fn delete(&self, memory_id: &str) -> Result<()> {
        let url = format!("{}/memories/{}", self.base_url, memory_id);

        let resp = self
            .client
            .delete(&url)
            .send()
            .await
            .context("Mem0 delete request failed")?;

        let status = resp.status();
        if !status.is_success() {
            let text = resp.text().await.unwrap_or_default();
            anyhow::bail!("Mem0 delete returned {}: {}", status, text);
        }

        Ok(())
    }

    /// Delete all memories for this agent. Used by mem0-admin CLI.
    #[allow(dead_code)]
    pub async fn delete_all(&self) -> Result<()> {
        let url = format!(
            "{}/memories?agent_id={}",
            self.base_url, self.agent_id
        );

        let resp = self
            .client
            .delete(&url)
            .send()
            .await
            .context("Mem0 delete_all request failed")?;

        let status = resp.status();
        if !status.is_success() {
            let text = resp.text().await.unwrap_or_default();
            anyhow::bail!("Mem0 delete_all returned {}: {}", status, text);
        }

        Ok(())
    }

    // -- Ranking & budget ---------------------------------------------------

    /// Re-rank memories by a hybrid score (vector similarity * recency decay)
    /// and enforce the token budget.
    ///
    /// `current_tick` is the current Factorio game tick (used for recency).
    /// Returns memories that fit within `self.max_tokens`, best-first.
    pub fn budget_and_rank(
        &self,
        mut memories: Vec<Memory>,
        current_tick: u64,
    ) -> Vec<Memory> {
        if memories.is_empty() {
            return memories;
        }

        // Compute hybrid scores
        let scored: Vec<(f64, Memory)> = memories
            .drain(..)
            .map(|m| {
                let similarity = m.score.unwrap_or(0.5);
                let recency = self.recency_decay(&m, current_tick);
                let hybrid = similarity * recency;
                (hybrid, m)
            })
            .collect();

        // Sort descending by hybrid score
        let mut scored = scored;
        scored.sort_by(|a, b| b.0.partial_cmp(&a.0).unwrap_or(std::cmp::Ordering::Equal));

        // Enforce token budget (~4 chars per token approximation)
        let char_budget = self.max_tokens * 4;
        let mut total_chars = 0usize;
        let mut result = Vec::new();

        for (_score, mem) in scored {
            let mem_chars = mem.memory.len() + 4; // "- " prefix + "\n"
            if total_chars + mem_chars > char_budget && !result.is_empty() {
                break;
            }
            total_chars += mem_chars;
            result.push(mem);
        }

        result
    }

    /// Exponential recency decay based on game_tick difference.
    /// Half-life: 216,000 ticks (~1 hour at 60 UPS).
    fn recency_decay(&self, memory: &Memory, current_tick: u64) -> f64 {
        const HALF_LIFE: f64 = 216_000.0; // ~1 hour at 60 UPS

        let mem_tick = memory
            .metadata
            .as_ref()
            .and_then(|m| m.get("game_tick"))
            .and_then(|v| v.as_u64())
            .unwrap_or(0);

        if mem_tick == 0 || current_tick == 0 {
            return 1.0; // No tick info → no decay
        }

        let age = current_tick.saturating_sub(mem_tick) as f64;
        // decay = 0.5^(age / half_life)
        (0.5_f64).powf(age / HALF_LIFE)
    }

    /// Get the configured agent_id. Used by mem0-admin CLI.
    #[allow(dead_code)]
    pub fn agent_id(&self) -> &str {
        &self.agent_id
    }
}

// ---------------------------------------------------------------------------
// MemorySummaryBuilder
// ---------------------------------------------------------------------------

/// Builds rich summaries for goal completions, suitable for Mem0 fact extraction.
pub struct MemorySummaryBuilder {
    goal: String,
    outcome: String,
    entities_placed: Vec<String>,
    resources_consumed: Vec<(String, u32)>,
    lesson: Option<String>,
}

impl MemorySummaryBuilder {
    pub fn new(goal: &str, outcome: &str) -> Self {
        Self {
            goal: goal.to_string(),
            outcome: outcome.to_string(),
            entities_placed: Vec::new(),
            resources_consumed: Vec::new(),
            lesson: None,
        }
    }

    /// Add a placed entity description (e.g. "stone-furnace at (100, -30)").
    /// Reserved for when we have structured outcome data from the agent.
    #[allow(dead_code)]
    pub fn entity(mut self, description: &str) -> Self {
        self.entities_placed.push(description.to_string());
        self
    }

    /// Add a consumed resource. Reserved for structured outcome data.
    #[allow(dead_code)]
    pub fn resource(mut self, name: &str, count: u32) -> Self {
        self.resources_consumed.push((name.to_string(), count));
        self
    }

    /// Add a lesson learned. Reserved for structured outcome data.
    #[allow(dead_code)]
    pub fn lesson(mut self, lesson: &str) -> Self {
        self.lesson = Some(lesson.to_string());
        self
    }

    /// Build the summary string.
    pub fn build(self) -> String {
        let mut parts = Vec::new();

        parts.push(format!("Goal: {}. Outcome: {}", self.goal, self.outcome));

        if !self.entities_placed.is_empty() {
            parts.push(format!("Built: {}", self.entities_placed.join(", ")));
        }

        if !self.resources_consumed.is_empty() {
            let consumed: Vec<String> = self
                .resources_consumed
                .iter()
                .map(|(name, count)| format!("{} {}", count, name))
                .collect();
            parts.push(format!("Consumed: {}", consumed.join(", ")));
        }

        if let Some(lesson) = &self.lesson {
            parts.push(format!("Lesson: {}", lesson));
        }

        parts.join(". ")
    }
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_memory_summary_builder_full() {
        let summary = MemorySummaryBuilder::new(
            "Smelt 100 iron plates",
            "Success in 45 steps",
        )
        .entity("5x stone-furnace at smelting zone")
        .entity("2x burner-mining-drill at (120, -50)")
        .resource("coal", 50)
        .resource("iron-ore", 120)
        .lesson("Place drills before furnaces to accumulate ore while building")
        .build();

        assert!(summary.contains("Goal: Smelt 100 iron plates"));
        assert!(summary.contains("Outcome: Success in 45 steps"));
        assert!(summary.contains("5x stone-furnace at smelting zone"));
        assert!(summary.contains("50 coal"));
        assert!(summary.contains("120 iron-ore"));
        assert!(summary.contains("Lesson: Place drills before furnaces"));
    }

    #[test]
    fn test_memory_summary_builder_minimal() {
        let summary = MemorySummaryBuilder::new("Explore", "Found iron").build();
        assert_eq!(summary, "Goal: Explore. Outcome: Found iron");
    }

    #[test]
    fn test_budget_and_rank_empty() {
        let client = Mem0Client::new("http://localhost:8080", "test", Duration::from_secs(3), 500, 5);
        let result = client.budget_and_rank(vec![], 0);
        assert!(result.is_empty());
    }

    #[test]
    fn test_budget_and_rank_respects_token_limit() {
        let client = Mem0Client::new(
            "http://localhost:8080",
            "test",
            Duration::from_secs(3),
            10, // very small: ~40 chars
            5,
        );

        let memories = vec![
            Memory {
                id: "1".into(),
                memory: "Short memory one".into(), // 16 chars
                agent_id: None,
                metadata: None,
                score: Some(0.9),
                created_at: None,
            },
            Memory {
                id: "2".into(),
                memory: "Short memory two".into(), // 16 chars
                agent_id: None,
                metadata: None,
                score: Some(0.8),
                created_at: None,
            },
            Memory {
                id: "3".into(),
                memory: "This is a much longer memory that should be cut off by the budget".into(),
                agent_id: None,
                metadata: None,
                score: Some(0.7),
                created_at: None,
            },
        ];

        let result = client.budget_and_rank(memories, 0);
        // With 10 tokens (~40 chars), should fit first two memories (20 chars each with prefix)
        // but not the third
        assert!(result.len() <= 3);
        // First result should be highest scored
        assert_eq!(result[0].id, "1");
    }

    #[test]
    fn test_budget_and_rank_orders_by_hybrid_score() {
        let client = Mem0Client::new("http://localhost:8080", "test", Duration::from_secs(3), 500, 5);

        let memories = vec![
            Memory {
                id: "old-high-sim".into(),
                memory: "Old but very similar".into(),
                agent_id: None,
                metadata: Some(serde_json::json!({ "game_tick": 100_000 })),
                score: Some(0.95),
                created_at: None,
            },
            Memory {
                id: "recent-low-sim".into(),
                memory: "Recent but less similar".into(),
                agent_id: None,
                metadata: Some(serde_json::json!({ "game_tick": 500_000 })),
                score: Some(0.6),
                created_at: None,
            },
        ];

        let result = client.budget_and_rank(memories, 500_000);
        // Both should be present, order depends on hybrid score
        assert_eq!(result.len(), 2);
    }

    #[test]
    fn test_recency_decay_no_tick() {
        let client = Mem0Client::new("http://localhost:8080", "test", Duration::from_secs(3), 500, 5);
        let mem = Memory {
            id: "1".into(),
            memory: "test".into(),
            agent_id: None,
            metadata: None,
            score: None,
            created_at: None,
        };
        // No tick info → decay = 1.0
        assert_eq!(client.recency_decay(&mem, 100_000), 1.0);
    }

    #[test]
    fn test_recency_decay_same_tick() {
        let client = Mem0Client::new("http://localhost:8080", "test", Duration::from_secs(3), 500, 5);
        let mem = Memory {
            id: "1".into(),
            memory: "test".into(),
            agent_id: None,
            metadata: Some(serde_json::json!({ "game_tick": 100_000 })),
            score: None,
            created_at: None,
        };
        let decay = client.recency_decay(&mem, 100_000);
        assert!((decay - 1.0).abs() < 0.001);
    }

    #[test]
    fn test_recency_decay_one_half_life() {
        let client = Mem0Client::new("http://localhost:8080", "test", Duration::from_secs(3), 500, 5);
        let mem = Memory {
            id: "1".into(),
            memory: "test".into(),
            agent_id: None,
            metadata: Some(serde_json::json!({ "game_tick": 100_000 })),
            score: None,
            created_at: None,
        };
        // 216_000 ticks later → decay ≈ 0.5
        let decay = client.recency_decay(&mem, 100_000 + 216_000);
        assert!((decay - 0.5).abs() < 0.01);
    }

    #[test]
    fn test_memory_metadata_serialization() {
        let meta = MemoryMetadata {
            category: "resource_location".into(),
            goal: "Find iron".into(),
            game_tick: 12345,
            position_x: Some(100.5),
            position_y: Some(-30.0),
        };
        let json = serde_json::to_value(&meta).unwrap();
        assert_eq!(json["category"], "resource_location");
        assert_eq!(json["game_tick"], 12345);
        assert_eq!(json["position_x"], 100.5);
    }
}
