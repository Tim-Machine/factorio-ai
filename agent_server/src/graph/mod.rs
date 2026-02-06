// Graph module - Neo4j operations

use anyhow::{Context, Result};
use neo4rs::{Graph, ConfigBuilder};
use tracing::{info, debug};

pub mod queries;
pub mod schema;
pub mod sync;
pub mod zones;

pub struct GraphClient {
    graph: Graph,
}

impl GraphClient {
    pub async fn connect(uri: &str, user: &str, password: &str) -> Result<Self> {
        info!("Connecting to Neo4j at {}", uri);

        let config = ConfigBuilder::default()
            .uri(uri)
            .user(user)
            .password(password)
            .db("neo4j")
            .build()
            .context("Failed to build Neo4j config")?;

        let graph = Graph::connect(config)
            .await
            .context("Failed to connect to Neo4j")?;

        // Test connection
        graph.run("RETURN 1 AS test".into())
            .await
            .context("Failed to test Neo4j connection")?;

        info!("Successfully connected to Neo4j");

        Ok(Self { graph })
    }

    pub async fn connect_with_retry(
        uri: &str,
        user: &str,
        password: &str,
        max_retries: u32,
    ) -> Result<Self> {
        let mut attempts = 0;

        loop {
            attempts += 1;

            match Self::connect(uri, user, password).await {
                Ok(client) => return Ok(client),
                Err(e) if attempts < max_retries => {
                    debug!("Connection attempt {} failed: {}", attempts, e);
                    tokio::time::sleep(tokio::time::Duration::from_secs(2)).await;
                }
                Err(e) => {
                    return Err(e).context(format!(
                        "Failed to connect after {} attempts",
                        attempts
                    ))
                }
            }
        }
    }

    pub fn graph(&self) -> &Graph {
        &self.graph
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    #[ignore] // Requires Neo4j running
    async fn test_connection() {
        dotenv::dotenv().ok();

        let uri = std::env::var("NEO4J_URI").unwrap_or_else(|_| "bolt://localhost:7687".into());
        let user = std::env::var("NEO4J_USER").unwrap_or_else(|_| "neo4j".into());
        let password = std::env::var("NEO4J_PASSWORD").unwrap_or_else(|_| "factorio".into());

        let client = GraphClient::connect(&uri, &user, &password).await;
        assert!(client.is_ok(), "Failed to connect to Neo4j");
    }
}
