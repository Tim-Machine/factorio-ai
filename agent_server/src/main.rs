use anyhow::Result;
use std::sync::Arc;
use tracing::{info, Level};

mod agent;
mod config;
mod graph;
mod memory;
mod mod_client;
mod tools;

#[tokio::main]
async fn main() -> Result<()> {
    // Initialize logging
    tracing_subscriber::fmt()
        .with_max_level(Level::INFO)
        .with_target(false)
        .with_thread_ids(false)
        .with_file(true)
        .with_line_number(true)
        .init();

    // Load configuration from .env
    dotenv::dotenv().ok();

    info!("🤖 Factorio AI Agent starting...");
    info!("Version: {}", env!("CARGO_PKG_VERSION"));

    // Load configuration
    let config = config::Config::from_env()?;
    info!("Configuration loaded successfully");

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
    let mod_client = mod_client::ModClient::connect(
        &config.mod_rcon_host,
        config.mod_rcon_port,
        &config.mod_rcon_password,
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

    // Initialize agent
    info!("Initializing agent...");
    let agent = agent::Agent::new(
        config.claude_api_key.clone(),
        config.claude_model.clone(),
        mod_client.clone(),
        config.agent_tick_rate,
    )
    .await?;

    // Set initial goal
    agent.set_goal("Check your current position and inventory using get_player_info tool".to_string()).await;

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
