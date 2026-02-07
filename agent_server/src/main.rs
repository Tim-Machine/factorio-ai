use anyhow::Result;
use std::sync::Arc;
use std::time::Duration;
use tracing::info;

mod agent;
mod config;
mod execution;
mod graph;
mod long_term_memory;
mod memory;
mod mod_client;
mod tools;

#[tokio::main]
async fn main() -> Result<()> {
    // Load configuration from .env (before logging init so we can use log_level)
    // Try CWD first, then fall back to the crate's source directory (agent_server/)
    if dotenv::dotenv().is_err() {
        let manifest_dir = std::path::PathBuf::from(env!("CARGO_MANIFEST_DIR"));
        let env_path = manifest_dir.join(".env");
        if env_path.exists() {
            dotenv::from_path(&env_path).ok();
        }
    }

    // Load configuration
    let config = config::Config::from_env()?;

    // Initialize logging using config log_level
    let log_level = match config.log_level.to_lowercase().as_str() {
        "trace" => tracing::Level::TRACE,
        "debug" => tracing::Level::DEBUG,
        "warn" | "warning" => tracing::Level::WARN,
        "error" => tracing::Level::ERROR,
        _ => tracing::Level::INFO,
    };
    tracing_subscriber::fmt()
        .with_max_level(log_level)
        .with_target(false)
        .with_thread_ids(false)
        .with_file(true)
        .with_line_number(true)
        .init();

    info!("🤖 Factorio AI Agent starting...");
    info!("Version: {}", env!("CARGO_PKG_VERSION"));
    info!("Configuration loaded successfully (log_level: {})", config.log_level);

    // Initialize Neo4j
    info!("Connecting to Neo4j...");
    let graph_client = graph::GraphClient::connect_with_retry(
        &config.neo4j_uri,
        &config.neo4j_user,
        &config.neo4j_password,
        5,
    )
    .await?;

    // Create schema
    graph::schema::create_schema(graph_client.graph()).await?;
    graph::schema::validate_schema(graph_client.graph()).await?;

    // Connect to Factorio mod via RCON
    info!("Connecting to Factorio mod via RCON...");
    let mod_client = mod_client::ModClient::connect_with_timeout(
        &config.mod_rcon_host,
        config.mod_rcon_port,
        &config.mod_rcon_password,
        config.mod_api_timeout,
    )
    .await?;
    info!("RCON connection established");

    // Test mod connection
    match mod_client.health_check().await {
        Ok(health) => info!("Mod health check passed: {:?}", health),
        Err(e) => {
            info!("Warning: Mod health check failed: {}", e);
            info!("Agent will attempt to connect anyway...");
        }
    }

    let mod_client = Arc::new(mod_client);
    let graph_client = Arc::new(graph_client);

    // Initialize Mem0 long-term memory (optional)
    let mem0_client = if config.mem0_enabled {
        info!("Initializing Mem0 long-term memory...");
        let client = long_term_memory::Mem0Client::new(
            &config.mem0_url,
            &config.mem0_agent_id,
            Duration::from_secs(config.mem0_timeout),
            config.mem0_max_tokens,
            config.mem0_search_limit,
        );
        match client.health_check().await {
            Ok(true) => {
                info!("Mem0 health check passed ({})", config.mem0_url);
                Some(Arc::new(client))
            }
            Ok(false) => {
                info!("Warning: Mem0 not reachable at {} -- continuing without long-term memory", config.mem0_url);
                None
            }
            Err(e) => {
                info!("Warning: Mem0 health check error: {} -- continuing without long-term memory", e);
                None
            }
        }
    } else {
        info!("Mem0 long-term memory disabled (MEM0_ENABLED=false)");
        None
    };

    // Initialize agent
    info!("Initializing agent...");
    let agent = agent::Agent::new(
        config.grok_api_key.clone(),
        config.grok_model.clone(),
        config.grok_api_base.clone(),
        mod_client.clone(),
        graph_client.clone(),
        mem0_client,
        config.agent_tick_rate,
        config.max_tool_rounds,
        config.llm_debug_log,
    )
    .await?;

    // Set initial goal
    agent.set_goal(
        "Smelt 100 iron plates using stone furnaces. Find iron ore and coal, \
         set up furnaces to smelt the ore into plates. Hand-crafting does not count. \
         Call goal_complete with a summary once 100 iron plates have been produced."
            .to_string(),
    ).await;

    info!("✅ Initialization complete");
    info!("Starting agent loop...");
    info!("Press Ctrl+C to stop");

    // Clone agent for signal handler
    let agent_for_shutdown = agent.clone();

    // Spawn agent loop in separate task
    let agent_handle = tokio::spawn(async move {
        if let Err(e) = agent.start().await {
            tracing::error!("Agent loop error: {:?}", e);
        }
    });

    // Wait for Ctrl+C
    tokio::signal::ctrl_c().await?;
    info!("Shutdown signal received...");

    // Stop agent gracefully
    agent_for_shutdown.stop().await;

    // Wait for agent to stop (with timeout)
    tokio::select! {
        _ = agent_handle => {
            info!("Agent stopped cleanly");
        }
        _ = tokio::time::sleep(std::time::Duration::from_secs(5)) => {
            info!("Agent stop timeout, forcing shutdown");
        }
    }

    // Print final metrics
    info!("\n{}", agent_for_shutdown.get_metrics_summary().await);

    info!("Shutting down...");
    Ok(())
}
