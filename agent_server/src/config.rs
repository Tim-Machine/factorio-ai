use anyhow::{Context, Result};
use std::env;

#[derive(Debug, Clone)]
pub struct Config {
    // Factorio Mod API
    pub mod_rcon_host: String,
    pub mod_rcon_port: u16,
    pub mod_rcon_password: String,
    pub mod_api_timeout: u64,

    // Neo4j
    pub neo4j_uri: String,
    pub neo4j_user: String,
    pub neo4j_password: String,

    // Grok API (xAI)
    pub grok_api_key: String,
    pub grok_model: String,
    pub grok_api_base: String,

    // Qdrant (Vector DB) - used by Mem0 for vector storage
    #[allow(dead_code)]
    pub qdrant_url: String,

    // Mem0 (Long-term memory)
    pub mem0_enabled: bool,
    pub mem0_url: String,
    pub mem0_agent_id: String,
    pub mem0_timeout: u64,
    pub mem0_search_limit: usize,
    pub mem0_max_tokens: usize,

    // Agent settings
    pub agent_tick_rate: f64,
    pub max_tool_rounds: usize,
    pub llm_debug_log: bool,
    pub log_level: String,
}

impl Config {
    pub fn from_env() -> Result<Self> {
        Ok(Self {
            // Factorio Mod
            mod_rcon_host: env::var("MOD_RCON_HOST").unwrap_or_else(|_| "localhost".to_string()),
            mod_rcon_port: env::var("MOD_RCON_PORT")
                .unwrap_or_else(|_| "27015".to_string())
                .parse()
                .context("Invalid MOD_RCON_PORT")?,
            mod_rcon_password: env::var("MOD_RCON_PASSWORD")
                .context("MOD_RCON_PASSWORD must be set")?,
            mod_api_timeout: env::var("MOD_API_TIMEOUT")
                .unwrap_or_else(|_| "30".to_string())
                .parse()
                .context("Invalid MOD_API_TIMEOUT")?,

            // Neo4j
            neo4j_uri: env::var("NEO4J_URI")
                .unwrap_or_else(|_| "bolt://localhost:7687".to_string()),
            neo4j_user: env::var("NEO4J_USER").unwrap_or_else(|_| "neo4j".to_string()),
            neo4j_password: env::var("NEO4J_PASSWORD").context("NEO4J_PASSWORD must be set")?,

            // Grok API (xAI)
            grok_api_key: env::var("GROK_API_KEY").context("GROK_API_KEY must be set")?,
            grok_model: env::var("GROK_MODEL")
                .unwrap_or_else(|_| "grok-4-1-fast-reasoning".to_string()),
            grok_api_base: env::var("GROK_API_BASE")
                .unwrap_or_else(|_| "https://api.x.ai/v1".to_string()),

            // Qdrant
            qdrant_url: env::var("QDRANT_URL")
                .unwrap_or_else(|_| "http://localhost:6333".to_string()),

            // Mem0
            mem0_enabled: env::var("MEM0_ENABLED")
                .unwrap_or_else(|_| "false".to_string())
                .parse()
                .unwrap_or(false),
            mem0_url: env::var("MEM0_URL")
                .unwrap_or_else(|_| "http://localhost:8080".to_string()),
            mem0_agent_id: env::var("MEM0_AGENT_ID")
                .unwrap_or_else(|_| "factorio-agent".to_string()),
            mem0_timeout: env::var("MEM0_TIMEOUT")
                .unwrap_or_else(|_| "3".to_string())
                .parse()
                .context("Invalid MEM0_TIMEOUT")?,
            mem0_search_limit: env::var("MEM0_SEARCH_LIMIT")
                .unwrap_or_else(|_| "5".to_string())
                .parse()
                .context("Invalid MEM0_SEARCH_LIMIT")?,
            mem0_max_tokens: env::var("MEM0_MAX_TOKENS")
                .unwrap_or_else(|_| "500".to_string())
                .parse()
                .context("Invalid MEM0_MAX_TOKENS")?,

            // Agent
            agent_tick_rate: env::var("AGENT_TICK_RATE")
                .unwrap_or_else(|_| "2.0".to_string())
                .parse()
                .context("Invalid AGENT_TICK_RATE")?,
            max_tool_rounds: env::var("MAX_TOOL_ROUNDS")
                .unwrap_or_else(|_| "20".to_string())
                .parse()
                .context("Invalid MAX_TOOL_ROUNDS")?,
            llm_debug_log: env::var("LLM_DEBUG_LOG")
                .unwrap_or_else(|_| "false".to_string())
                .parse()
                .unwrap_or(false),
            log_level: env::var("LOG_LEVEL").unwrap_or_else(|_| "info".to_string()),
        })
    }
}
