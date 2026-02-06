# Story 1-2: Neo4j Setup and Schema Creation

## Overview
Set up Neo4j database and create the initial graph schema with constraints and indexes.

**Phase**: 1 - Foundation
**Estimated Effort**: 3-4 hours
**Depends On**: 1-1 (Project Setup)
**Blocks**: 1-7 (Agent Loop), all graph tools

---

## Description

Install Neo4j (via Docker), connect from Rust, and create the initial graph schema including node types, relationships, constraints, and indexes as defined in NEO4J_SCHEMA.md.

### Why This Matters
- Graph database is core to factory memory
- Constraints prevent data corruption
- Indexes ensure query performance
- Establishes schema early for all future development

---

## Tasks

- [ ] Set up Neo4j via Docker
- [ ] Create Rust connection module
- [ ] Implement schema creation script
- [ ] Create constraints (uniqueness)
- [ ] Create indexes (performance)
- [ ] Test connection and queries
- [ ] Add schema validation function
- [ ] Document schema setup process

---

## Acceptance Criteria

### Must Have
- ✅ Neo4j running in Docker on ports 7474 (HTTP) and 7687 (Bolt)
- ✅ Rust can connect to Neo4j successfully
- ✅ All constraints from NEO4J_SCHEMA.md are created
- ✅ All indexes from NEO4J_SCHEMA.md are created
- ✅ Can create and query a test Building node
- ✅ Schema validation function exists

### Should Have
- ✅ Docker Compose file for easy setup
- ✅ Schema creation is idempotent (can run multiple times)
- ✅ Connection error handling with retries

### Nice to Have
- ✅ Schema migration system for future changes
- ✅ Visual verification in Neo4j Browser

---

## Success Criteria

**Functional**:
- Connection to Neo4j succeeds
- All constraints are created
- All indexes are created
- Can perform CRUD operations on nodes

**Quality**:
- Connection has retry logic
- Errors are logged with context
- Schema creation is transactional

**Performance**:
- Initial connection < 1s
- Schema creation < 5s
- Test queries < 100ms

---

## Implementation Guide

### Docker Compose Setup

Create `docker-compose.yml`:
```yaml
version: '3.8'

services:
  neo4j:
    image: neo4j:5.15
    container_name: factorio-neo4j
    ports:
      - "7474:7474"  # HTTP
      - "7687:7687"  # Bolt
    environment:
      - NEO4J_AUTH=neo4j/factorio
      - NEO4J_PLUGINS=["apoc"]
    volumes:
      - neo4j_data:/data
      - neo4j_logs:/logs
    healthcheck:
      test: ["CMD-SHELL", "wget --no-verbose --tries=1 --spider localhost:7474 || exit 1"]
      interval: 10s
      timeout: 5s
      retries: 5

volumes:
  neo4j_data:
  neo4j_logs:
```

### Rust Connection Module

`src/graph/mod.rs`:
```rust
use anyhow::{Context, Result};
use neo4j::{Graph, ConfigBuilder};
use tracing::{info, debug};

pub mod sync;
pub mod queries;
pub mod schema;

pub struct GraphClient {
    graph: Graph,
}

impl GraphClient {
    pub async fn connect(uri: &str, user: &str, password: &str) -> Result<Self> {
        info!("Connecting to Neo4j at {}", uri);

        let config = ConfigBuilder::new()
            .uri(uri)
            .user(user)
            .password(password)
            .max_connections(10)
            .build()
            .context("Failed to build Neo4j config")?;

        let graph = Graph::new(config)
            .await
            .context("Failed to connect to Neo4j")?;

        // Test connection
        graph.run("RETURN 1", None)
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
```

### Schema Creation Module

`src/graph/schema.rs`:
```rust
use anyhow::{Result, Context};
use neo4j::Graph;
use tracing::{info, debug};

pub async fn create_schema(graph: &Graph) -> Result<()> {
    info!("Creating Neo4j schema...");

    // Create constraints
    create_constraints(graph).await?;

    // Create indexes
    create_indexes(graph).await?;

    info!("Schema creation complete");

    Ok(())
}

async fn create_constraints(graph: &Graph) -> Result<()> {
    info!("Creating constraints...");

    let constraints = vec![
        // Building ID uniqueness
        "CREATE CONSTRAINT building_id_unique IF NOT EXISTS
         FOR (b:Building) REQUIRE b.id IS UNIQUE",

        // Item name uniqueness
        "CREATE CONSTRAINT item_name_unique IF NOT EXISTS
         FOR (i:Item) REQUIRE i.name IS UNIQUE",

        // Recipe name uniqueness
        "CREATE CONSTRAINT recipe_name_unique IF NOT EXISTS
         FOR (r:Recipe) REQUIRE r.name IS UNIQUE",

        // Technology name uniqueness
        "CREATE CONSTRAINT tech_name_unique IF NOT EXISTS
         FOR (t:Technology) REQUIRE t.name IS UNIQUE",

        // Zone ID uniqueness
        "CREATE CONSTRAINT zone_id_unique IF NOT EXISTS
         FOR (z:Zone) REQUIRE z.id IS UNIQUE",

        // ResourcePatch ID uniqueness
        "CREATE CONSTRAINT resource_patch_id_unique IF NOT EXISTS
         FOR (rp:ResourcePatch) REQUIRE rp.id IS UNIQUE",

        // PowerNetwork ID uniqueness
        "CREATE CONSTRAINT power_network_id_unique IF NOT EXISTS
         FOR (pn:PowerNetwork) REQUIRE pn.id IS UNIQUE",
    ];

    for constraint in constraints {
        debug!("Creating constraint: {}", constraint);
        graph.run(constraint, None)
            .await
            .context(format!("Failed to create constraint: {}", constraint))?;
    }

    info!("Created {} constraints", constraints.len());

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
        "CREATE INDEX resource_patch_type IF NOT EXISTS
         FOR (rp:ResourcePatch) ON (rp.resource_type)",
        "CREATE INDEX resource_patch_status IF NOT EXISTS
         FOR (rp:ResourcePatch) ON (rp.status)",

        // Zone indexes
        "CREATE INDEX zone_category IF NOT EXISTS FOR (z:Zone) ON (z.category)",
        "CREATE INDEX zone_status IF NOT EXISTS FOR (z:Zone) ON (z.status)",

        // Technology indexes
        "CREATE INDEX tech_researched IF NOT EXISTS FOR (t:Technology) ON (t.researched)",
        "CREATE INDEX tech_available IF NOT EXISTS FOR (t:Technology) ON (t.available)",
    ];

    for index in indexes {
        debug!("Creating index: {}", index);
        graph.run(index, None)
            .await
            .context(format!("Failed to create index: {}", index))?;
    }

    info!("Created {} indexes", indexes.len());

    Ok(())
}

pub async fn validate_schema(graph: &Graph) -> Result<()> {
    info!("Validating schema...");

    // Check constraints exist
    let result = graph.run(
        "SHOW CONSTRAINTS",
        None
    ).await?;

    // TODO: Parse and validate constraints

    // Check indexes exist
    let result = graph.run(
        "SHOW INDEXES",
        None
    ).await?;

    // TODO: Parse and validate indexes

    info!("Schema validation complete");

    Ok(())
}
```

### Integration in main.rs

```rust
use anyhow::Result;
use tracing::info;

mod graph;

#[tokio::main]
async fn main() -> Result<()> {
    // Initialize logging
    tracing_subscriber::fmt()
        .with_max_level(tracing::Level::INFO)
        .init();

    // Load config
    dotenv::dotenv().ok();

    let neo4j_uri = std::env::var("NEO4J_URI")?;
    let neo4j_user = std::env::var("NEO4J_USER")?;
    let neo4j_password = std::env::var("NEO4J_PASSWORD")?;

    // Connect to Neo4j with retry
    let graph_client = graph::GraphClient::connect_with_retry(
        &neo4j_uri,
        &neo4j_user,
        &neo4j_password,
        5,
    ).await?;

    // Create schema
    graph::schema::create_schema(graph_client.graph()).await?;

    // Validate schema
    graph::schema::validate_schema(graph_client.graph()).await?;

    info!("Neo4j setup complete!");

    Ok(())
}
```

---

## Testing

### Manual Test

```bash
# 1. Start Neo4j
docker-compose up -d neo4j

# Wait for startup
sleep 10

# 2. Check Neo4j is running
curl http://localhost:7474

# Expected: HTML response
# ✅ PASS: Neo4j is running

# 3. Run schema creation
cargo run

# Expected: Logs showing constraints and indexes created
# ✅ PASS: Schema created without errors

# 4. Verify in Neo4j Browser
# Open http://localhost:7474
# Run: SHOW CONSTRAINTS
# Run: SHOW INDEXES

# Expected: 7 constraints, 11 indexes
# ✅ PASS: All constraints and indexes exist

# 5. Test creating a node
# In Neo4j Browser:
CREATE (b:Building {id: 999, name: "test-furnace", type: "furnace", x: 0.0, y: 0.0})

# Expected: Node created
# ✅ PASS: Can create Building node

# 6. Test constraint (should fail)
CREATE (b:Building {id: 999, name: "duplicate", type: "furnace", x: 1.0, y: 1.0})

# Expected: Error (duplicate ID)
# ✅ PASS: Constraint prevents duplicate IDs
```

### Automated Test

`tests/neo4j_test.rs`:
```rust
use factorio_agent::graph::{GraphClient, schema};

#[tokio::test]
async fn test_neo4j_connection() {
    dotenv::dotenv().ok();

    let uri = std::env::var("NEO4J_URI").unwrap();
    let user = std::env::var("NEO4J_USER").unwrap();
    let password = std::env::var("NEO4J_PASSWORD").unwrap();

    let client = GraphClient::connect(&uri, &user, &password).await;
    assert!(client.is_ok(), "Failed to connect to Neo4j");
}

#[tokio::test]
async fn test_schema_creation() {
    dotenv::dotenv().ok();

    let client = GraphClient::connect(/* ... */).await.unwrap();

    let result = schema::create_schema(client.graph()).await;
    assert!(result.is_ok(), "Failed to create schema");

    // Verify can run again (idempotent)
    let result2 = schema::create_schema(client.graph()).await;
    assert!(result2.is_ok(), "Schema creation not idempotent");
}
```

---

## Definition of Done

- [ ] Neo4j running in Docker
- [ ] Rust connects successfully
- [ ] All 7 constraints created
- [ ] All 11 indexes created
- [ ] Can create test Building node
- [ ] Constraint enforcement verified
- [ ] Schema creation is idempotent
- [ ] Validation function exists
- [ ] Tests pass
- [ ] Documentation updated

---

## Notes

### Neo4j Browser Access
- URL: http://localhost:7474
- Username: neo4j
- Password: factorio

### Useful Queries
```cypher
// Show all constraints
SHOW CONSTRAINTS

// Show all indexes
SHOW INDEXES

// Clear database (for testing)
MATCH (n) DETACH DELETE n

// Count nodes by label
MATCH (n:Building) RETURN count(n)
```

### Troubleshooting
- If connection fails, check Docker: `docker ps`
- Check logs: `docker logs factorio-neo4j`
- Restart: `docker-compose restart neo4j`

---

## References
- `NEO4J_SCHEMA.md` - Complete schema specification
- `.claude-rust.md` - Error handling patterns
- Neo4j Rust driver: https://docs.rs/neo4j/latest/neo4j/
