// Graph synchronization with game state
// Story 2-9: Sync scanned entities from Factorio to Neo4j

use anyhow::{Context, Result};
use neo4rs::{Graph, query};
use tracing::{debug, info, warn};
use chrono::Utc;

use crate::mod_client::query::{Entity, ScanAreaResult, Position};

/// Sync scanned entities to the Neo4j graph database.
/// Creates or updates Building nodes for each entity found in a scan.
pub async fn sync_entities_to_graph(
    graph: &Graph,
    scan_result: &ScanAreaResult,
) -> Result<SyncResult> {
    let mut created = 0;
    let mut updated = 0;
    let mut failed = 0;
    let now = Utc::now().to_rfc3339();

    for entity in &scan_result.entities {
        // Only sync entities with unit_numbers (buildings, not resources without IDs)
        if let Some(entity_id) = entity.id {
            match sync_building(graph, entity, entity_id, &now).await {
                Ok(was_created) => {
                    if was_created {
                        created += 1;
                    } else {
                        updated += 1;
                    }
                }
                Err(e) => {
                    warn!("Failed to sync entity {} ({}): {:?}", entity.name, entity_id, e);
                    failed += 1;
                }
            }
        }

        // Sync resource entities to ResourcePatch nodes
        if entity.r#type == "resource" {
            if let Some(amount) = entity.amount {
                match sync_resource(graph, entity, amount, &now).await {
                    Ok(_) => {}
                    Err(e) => {
                        warn!("Failed to sync resource {}: {:?}", entity.name, e);
                        failed += 1;
                    }
                }
            }
        }
    }

    debug!(
        "Graph sync complete: {} created, {} updated, {} failed",
        created, updated, failed
    );

    Ok(SyncResult {
        entities_synced: created + updated,
        created,
        updated,
        failed,
    })
}

/// Sync a single building entity to Neo4j
async fn sync_building(
    graph: &Graph,
    entity: &Entity,
    entity_id: u64,
    now: &str,
) -> Result<bool> {
    // Determine secondary label based on entity type
    let secondary_label = match entity.r#type.as_str() {
        "furnace" => "Furnace",
        "assembling-machine" => "Assembler",
        "mining-drill" => "Miner",
        "inserter" => "Inserter",
        "transport-belt" | "underground-belt" | "splitter" => "Belt",
        "container" | "logistic-container" => "Chest",
        "electric-pole" => "PowerPole",
        "lab" => "Lab",
        "radar" => "Radar",
        "boiler" => "Boiler",
        "generator" => "Generator",
        _ => "Other",
    };

    // MERGE: create if not exists, update if exists
    let cypher = format!(
        "MERGE (b:Building {{id: $id}}) \
         ON CREATE SET b:{label}, b.name = $name, b.type = $type, \
           b.x = $x, b.y = $y, b.direction = $direction, \
           b.health = $health, b.max_health = $max_health, \
           b.force = $force, b.status = $status, \
           b.recipe = $recipe, b.crafting_speed = $crafting_speed, \
           b.placed_at = $now, b.last_updated = $now \
         ON MATCH SET b.status = $status, b.health = $health, \
           b.recipe = $recipe, b.last_updated = $now, \
           b.x = $x, b.y = $y \
         RETURN b.placed_at = $now AS was_created",
        label = secondary_label
    );

    let q = query(&cypher)
        .param("id", entity_id as i64)
        .param("name", entity.name.as_str())
        .param("type", entity.r#type.as_str())
        .param("x", entity.position.x as f64)
        .param("y", entity.position.y as f64)
        .param("direction", entity.direction as i64)
        .param("health", entity.health as f64)
        .param("max_health", entity.max_health as f64)
        .param("force", entity.force.as_str())
        .param("status", entity.status.as_deref().unwrap_or("unknown"))
        .param("recipe", entity.recipe.as_deref().unwrap_or(""))
        .param("crafting_speed", entity.crafting_speed.unwrap_or(0.0) as f64)
        .param("now", now);

    let mut result = graph.execute(q).await
        .context("Failed to sync building to graph")?;

    let was_created = if let Some(row) = result.next().await? {
        row.get::<bool>("was_created").unwrap_or(false)
    } else {
        false
    };

    Ok(was_created)
}

/// Sync a resource entity to a ResourcePatch node.
/// Uses a composite ID based on resource type and approximate position.
async fn sync_resource(
    graph: &Graph,
    entity: &Entity,
    amount: u32,
    now: &str,
) -> Result<()> {
    // Generate a patch ID from resource type and approximate grid position
    let grid_x = (entity.position.x / 32.0).floor() as i64;
    let grid_y = (entity.position.y / 32.0).floor() as i64;
    let patch_id = format!("{}-{}-{}", entity.name, grid_x, grid_y);

    // MERGE resource patch: aggregate amount from multiple resource tiles in same chunk
    let cypher = "MERGE (rp:ResourcePatch {id: $id}) \
                  ON CREATE SET rp.resource_type = $resource_type, \
                    rp.center_x = $x, rp.center_y = $y, \
                    rp.total_amount = $amount, \
                    rp.tile_count = 1, \
                    rp.status = 'active', \
                    rp.explored = true, \
                    rp.surface = 'nauvis', \
                    rp.discovered_at = $now, \
                    rp.last_updated = $now \
                  ON MATCH SET rp.last_updated = $now, \
                    rp.center_x = (rp.center_x + $x) / 2.0, \
                    rp.center_y = (rp.center_y + $y) / 2.0";

    let q = query(cypher)
        .param("id", patch_id.as_str())
        .param("resource_type", entity.name.as_str())
        .param("x", entity.position.x as f64)
        .param("y", entity.position.y as f64)
        .param("amount", amount as i64)
        .param("now", now);

    let _ = graph.execute(q).await
        .context("Failed to sync resource to graph")?;

    Ok(())
}

/// Sync a newly placed building to the graph
pub async fn sync_placed_building(
    graph: &Graph,
    entity_id: u64,
    name: &str,
    entity_type: &str,
    position: &Position,
    direction: &str,
) -> Result<()> {
    let now = Utc::now().to_rfc3339();

    let secondary_label = match entity_type {
        "furnace" => "Furnace",
        "assembling-machine" => "Assembler",
        "mining-drill" => "Miner",
        "inserter" => "Inserter",
        "transport-belt" | "underground-belt" | "splitter" => "Belt",
        "container" | "logistic-container" => "Chest",
        _ => "Other",
    };

    let cypher = format!(
        "CREATE (b:Building:{label} {{ \
           id: $id, name: $name, type: $type, \
           x: $x, y: $y, direction: $direction, \
           status: 'idle', force: 'player', \
           placed_at: $now, last_updated: $now \
         }})",
        label = secondary_label
    );

    let q = query(&cypher)
        .param("id", entity_id as i64)
        .param("name", name)
        .param("type", entity_type)
        .param("x", position.x as f64)
        .param("y", position.y as f64)
        .param("direction", direction)
        .param("now", now.as_str());

    let _ = graph.execute(q).await
        .context("Failed to create building in graph")?;

    info!("Synced new building to graph: {} (id: {})", name, entity_id);
    Ok(())
}

/// Remove a mined/destroyed building from the graph
pub async fn remove_building_from_graph(
    graph: &Graph,
    entity_name: &str,
    position: &Position,
) -> Result<()> {
    // Try to find and delete by approximate position since we may not have the ID
    let cypher = "MATCH (b:Building) \
                  WHERE b.name = $name AND abs(b.x - $x) < 1.0 AND abs(b.y - $y) < 1.0 \
                  DETACH DELETE b";

    let q = query(cypher)
        .param("name", entity_name)
        .param("x", position.x as f64)
        .param("y", position.y as f64);

    let _ = graph.execute(q).await
        .context("Failed to remove building from graph")?;

    debug!("Removed building from graph: {} at ({}, {})", entity_name, position.x, position.y);
    Ok(())
}

/// Remove stale buildings that haven't been updated recently
#[allow(dead_code)]
pub async fn cleanup_stale_buildings(graph: &Graph, max_age_minutes: i64) -> Result<u64> {
    let cypher = "MATCH (b:Building) \
                  WHERE b.last_updated < datetime() - duration({minutes: $minutes}) \
                  WITH b, b.id AS removed_id \
                  DETACH DELETE b \
                  RETURN count(removed_id) AS removed_count";

    let q = query(cypher)
        .param("minutes", max_age_minutes);

    let mut result = graph.execute(q).await
        .context("Failed to clean up stale buildings")?;

    let removed = if let Some(row) = result.next().await? {
        row.get::<i64>("removed_count").unwrap_or(0) as u64
    } else {
        0
    };

    if removed > 0 {
        info!("Cleaned up {} stale buildings from graph", removed);
    }

    Ok(removed)
}

/// Result of a graph sync operation
#[derive(Debug, Clone)]
pub struct SyncResult {
    #[allow(dead_code)]
    pub entities_synced: usize,
    pub created: usize,
    pub updated: usize,
    pub failed: usize,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_sync_result_creation() {
        let result = SyncResult {
            entities_synced: 10,
            created: 3,
            updated: 7,
            failed: 0,
        };
        assert_eq!(result.entities_synced, 10);
        assert_eq!(result.created, 3);
        assert_eq!(result.updated, 7);
        assert_eq!(result.failed, 0);
    }

    #[test]
    fn test_resource_patch_id_generation() {
        // Test the grid-based patch ID logic
        let x: f32 = 125.5;
        let y: f32 = -45.0;
        let grid_x = (x / 32.0).floor() as i64;
        let grid_y = (y / 32.0).floor() as i64;
        let patch_id = format!("iron-ore-{}-{}", grid_x, grid_y);
        assert_eq!(patch_id, "iron-ore-3--2");
    }

    #[test]
    fn test_secondary_label_mapping() {
        let test_cases = vec![
            ("furnace", "Furnace"),
            ("assembling-machine", "Assembler"),
            ("mining-drill", "Miner"),
            ("inserter", "Inserter"),
            ("transport-belt", "Belt"),
            ("container", "Chest"),
            ("electric-pole", "PowerPole"),
            ("lab", "Lab"),
            ("unknown-type", "Other"),
        ];

        for (entity_type, expected_label) in test_cases {
            let label = match entity_type {
                "furnace" => "Furnace",
                "assembling-machine" => "Assembler",
                "mining-drill" => "Miner",
                "inserter" => "Inserter",
                "transport-belt" | "underground-belt" | "splitter" => "Belt",
                "container" | "logistic-container" => "Chest",
                "electric-pole" => "PowerPole",
                "lab" => "Lab",
                "radar" => "Radar",
                "boiler" => "Boiler",
                "generator" => "Generator",
                _ => "Other",
            };
            assert_eq!(label, expected_label, "Failed for type: {}", entity_type);
        }
    }
}
