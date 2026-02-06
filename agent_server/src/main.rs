use anyhow::Result;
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
    ).await?;

    // Create schema
    graph::schema::create_schema(graph_client.graph()).await?;
    graph::schema::validate_schema(graph_client.graph()).await?;

    // TODO: Initialize other components
    // - Connect to Factorio mod via RCON
    // - Initialize agent
    // - Start agent loop

    info!("✅ Initialization complete");
    info!("Press Ctrl+C to stop");

    // Keep running
    tokio::signal::ctrl_c().await?;
    info!("Shutting down...");

    Ok(())
}
