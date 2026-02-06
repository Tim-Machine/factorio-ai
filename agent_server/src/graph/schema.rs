// Schema creation for Neo4j

use anyhow::{Result, Context};
use neo4rs::Graph;
use tracing::{info, debug};

pub async fn create_schema(graph: &Graph) -> Result<()> {
    info!("Creating Neo4j schema...");

    create_constraints(graph).await?;
    create_indexes(graph).await?;

    info!("✅ Schema creation complete");

    Ok(())
}

async fn create_constraints(graph: &Graph) -> Result<()> {
    info!("Creating constraints...");

    let constraints = vec![
        // Building ID uniqueness
        "CREATE CONSTRAINT building_id_unique IF NOT EXISTS FOR (b:Building) REQUIRE b.id IS UNIQUE",

        // Item name uniqueness
        "CREATE CONSTRAINT item_name_unique IF NOT EXISTS FOR (i:Item) REQUIRE i.name IS UNIQUE",

        // Recipe name uniqueness
        "CREATE CONSTRAINT recipe_name_unique IF NOT EXISTS FOR (r:Recipe) REQUIRE r.name IS UNIQUE",

        // Technology name uniqueness
        "CREATE CONSTRAINT tech_name_unique IF NOT EXISTS FOR (t:Technology) REQUIRE t.name IS UNIQUE",

        // Zone ID uniqueness
        "CREATE CONSTRAINT zone_id_unique IF NOT EXISTS FOR (z:Zone) REQUIRE z.id IS UNIQUE",

        // ResourcePatch ID uniqueness
        "CREATE CONSTRAINT resource_patch_id_unique IF NOT EXISTS FOR (rp:ResourcePatch) REQUIRE rp.id IS UNIQUE",

        // PowerNetwork ID uniqueness
        "CREATE CONSTRAINT power_network_id_unique IF NOT EXISTS FOR (pn:PowerNetwork) REQUIRE pn.id IS UNIQUE",
    ];

    let count = constraints.len();

    for constraint in constraints {
        debug!("Creating constraint");
        graph.run(constraint.into())
            .await
            .context(format!("Failed to create constraint"))?;
    }

    info!("✅ Created {} constraints", count);

    Ok(())
}

async fn create_indexes(graph: &Graph) -> Result<()> {
    info!("Creating indexes...");

    let indexes = vec![
        // Building indexes
        "CREATE INDEX building_type IF NOT EXISTS FOR (b:Building) ON (b.type)",
        "CREATE INDEX building_status IF NOT EXISTS FOR (b:Building) ON (b.status)",
        "CREATE INDEX building_position IF NOT EXISTS FOR (b:Building) ON (b.x, b.y)",
        "CREATE INDEX building_recipe IF NOT EXISTS FOR (b:Building) ON (b.recipe)",

        // Item indexes
        "CREATE INDEX item_category IF NOT EXISTS FOR (i:Item) ON (i.category)",

        // ResourcePatch indexes
        "CREATE INDEX resource_patch_type IF NOT EXISTS FOR (rp:ResourcePatch) ON (rp.resource_type)",
        "CREATE INDEX resource_patch_status IF NOT EXISTS FOR (rp:ResourcePatch) ON (rp.status)",

        // Zone indexes
        "CREATE INDEX zone_category IF NOT EXISTS FOR (z:Zone) ON (z.category)",
        "CREATE INDEX zone_status IF NOT EXISTS FOR (z:Zone) ON (z.status)",

        // Technology indexes
        "CREATE INDEX tech_researched IF NOT EXISTS FOR (t:Technology) ON (t.researched)",
        "CREATE INDEX tech_available IF NOT EXISTS FOR (t:Technology) ON (t.available)",
    ];

    let count = indexes.len();

    for index in indexes {
        debug!("Creating index");
        graph.run(index.into())
            .await
            .context("Failed to create index")?;
    }

    info!("✅ Created {} indexes", count);

    Ok(())
}

pub async fn validate_schema(graph: &Graph) -> Result<()> {
    info!("Validating schema...");

    // Simple validation - check if we can create and query a test node
    graph.run("CREATE (test:Building {id: 999999, name: 'test', type: 'test', x: 0.0, y: 0.0})".into())
        .await
        .context("Failed to create test node")?;

    graph.run("MATCH (test:Building {id: 999999}) DELETE test".into())
        .await
        .context("Failed to delete test node")?;

    info!("✅ Schema validation complete");

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use neo4rs::ConfigBuilder;

    #[tokio::test]
    #[ignore] // Requires Neo4j running
    async fn test_schema_creation() {
        dotenv::dotenv().ok();

        let uri = std::env::var("NEO4J_URI").unwrap();
        let user = std::env::var("NEO4J_USER").unwrap();
        let password = std::env::var("NEO4J_PASSWORD").unwrap();

        let graph = Graph::connect(
            ConfigBuilder::default()
                .uri(&uri)
                .user(&user)
                .password(&password)
                .db("neo4j")
                .build()
                .unwrap()
        ).await.unwrap();

        let result = create_schema(&graph).await;
        assert!(result.is_ok(), "Failed to create schema");

        // Test idempotency
        let result2 = create_schema(&graph).await;
        assert!(result2.is_ok(), "Schema creation not idempotent");
    }
}
