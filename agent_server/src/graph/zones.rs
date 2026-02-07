// Zone management for the factory graph
// Story 3-1: Spatial zone organization in Neo4j

use anyhow::{Context, Result};
use neo4rs::{Graph, query};
use serde::{Deserialize, Serialize};
use tracing::{debug, info};
use chrono::Utc;

/// A zone record from the graph
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GraphZone {
    pub id: String,
    pub name: String,
    pub purpose: String,
    pub category: String,
    pub status: String,
    pub center_x: f64,
    pub center_y: f64,
    pub min_x: f64,
    pub min_y: f64,
    pub max_x: f64,
    pub max_y: f64,
    pub building_count: i64,
}

/// Create or update a zone in the graph
pub async fn create_zone(
    graph: &Graph,
    id: &str,
    name: &str,
    purpose: &str,
    category: &str,
    center_x: f64,
    center_y: f64,
) -> Result<()> {
    let now = Utc::now().to_rfc3339();

    let cypher = "MERGE (z:Zone {id: $id}) \
                  ON CREATE SET z.name = $name, z.purpose = $purpose, \
                    z.category = $category, z.status = 'active', \
                    z.center_x = $center_x, z.center_y = $center_y, \
                    z.min_x = $center_x - 10, z.min_y = $center_y - 10, \
                    z.max_x = $center_x + 10, z.max_y = $center_y + 10, \
                    z.building_count = 0, z.surface = 'nauvis', \
                    z.created_at = $now, z.last_updated = $now \
                  ON MATCH SET z.name = $name, z.purpose = $purpose, \
                    z.category = $category, z.last_updated = $now";

    let q = query(cypher)
        .param("id", id)
        .param("name", name)
        .param("purpose", purpose)
        .param("category", category)
        .param("center_x", center_x)
        .param("center_y", center_y)
        .param("now", now.as_str());

    let _ = graph.execute(q).await
        .context("Failed to create zone")?;

    info!("Created/updated zone: {} ({})", name, id);
    Ok(())
}

/// Assign a building to a zone via LOCATED_IN relationship
pub async fn assign_building_to_zone(
    graph: &Graph,
    building_id: i64,
    zone_id: &str,
) -> Result<()> {
    let now = Utc::now().to_rfc3339();

    // Remove any existing LOCATED_IN relationship first
    let remove_cypher = "MATCH (b:Building {id: $building_id})-[r:LOCATED_IN]->() DELETE r";
    let _ = graph.execute(
        query(remove_cypher).param("building_id", building_id)
    ).await.context("Failed to remove old zone assignment")?;

    // Create new relationship
    let cypher = "MATCH (b:Building {id: $building_id}), (z:Zone {id: $zone_id}) \
                  CREATE (b)-[:LOCATED_IN {assigned_at: $now}]->(z)";

    let q = query(cypher)
        .param("building_id", building_id)
        .param("zone_id", zone_id)
        .param("now", now.as_str());

    let _ = graph.execute(q).await
        .context("Failed to assign building to zone")?;

    debug!("Assigned building {} to zone {}", building_id, zone_id);
    Ok(())
}

/// Auto-assign buildings to zones based on proximity
#[allow(dead_code)]
pub async fn auto_assign_buildings_to_zone(
    graph: &Graph,
    zone_id: &str,
    radius: f64,
) -> Result<u64> {
    let now = Utc::now().to_rfc3339();

    let cypher = "MATCH (z:Zone {id: $zone_id}) \
                  WITH z \
                  MATCH (b:Building) \
                  WHERE NOT (b)-[:LOCATED_IN]->(:Zone) \
                    AND abs(b.x - z.center_x) < $radius \
                    AND abs(b.y - z.center_y) < $radius \
                  CREATE (b)-[:LOCATED_IN {assigned_at: $now}]->(z) \
                  RETURN count(b) AS assigned_count";

    let q = query(cypher)
        .param("zone_id", zone_id)
        .param("radius", radius)
        .param("now", now.as_str());

    let mut result = graph.execute(q).await
        .context("Failed to auto-assign buildings")?;

    let count = if let Some(row) = result.next().await? {
        row.get::<i64>("assigned_count").unwrap_or(0) as u64
    } else {
        0
    };

    if count > 0 {
        info!("Auto-assigned {} buildings to zone {}", count, zone_id);
        // Update zone bounds
        update_zone_bounds(graph, zone_id).await?;
    }

    Ok(count)
}

/// Update zone bounding box based on buildings within it
#[allow(dead_code)]
pub async fn update_zone_bounds(graph: &Graph, zone_id: &str) -> Result<()> {
    let cypher = "MATCH (z:Zone {id: $zone_id})<-[:LOCATED_IN]-(b:Building) \
                  WITH z, min(b.x) AS min_x, max(b.x) AS max_x, \
                       min(b.y) AS min_y, max(b.y) AS max_y, \
                       count(b) AS building_count \
                  SET z.min_x = min_x - 2, z.max_x = max_x + 2, \
                      z.min_y = min_y - 2, z.max_y = max_y + 2, \
                      z.center_x = (min_x + max_x) / 2.0, \
                      z.center_y = (min_y + max_y) / 2.0, \
                      z.building_count = building_count, \
                      z.last_updated = datetime()";

    let q = query(cypher).param("zone_id", zone_id);
    let _ = graph.execute(q).await
        .context("Failed to update zone bounds")?;

    Ok(())
}

/// Get all zones
pub async fn get_all_zones(graph: &Graph) -> Result<Vec<GraphZone>> {
    let cypher = "MATCH (z:Zone) \
                  OPTIONAL MATCH (z)<-[:LOCATED_IN]-(b:Building) \
                  WITH z, count(b) AS actual_count \
                  RETURN z.id AS id, z.name AS name, z.purpose AS purpose, \
                         z.category AS category, z.status AS status, \
                         z.center_x AS center_x, z.center_y AS center_y, \
                         z.min_x AS min_x, z.min_y AS min_y, \
                         z.max_x AS max_x, z.max_y AS max_y, \
                         actual_count AS building_count \
                  ORDER BY z.name";

    let mut result = graph.execute(query(cypher)).await
        .context("Failed to query zones")?;

    let mut zones = Vec::new();
    while let Some(row) = result.next().await? {
        zones.push(GraphZone {
            id: row.get("id").unwrap_or_default(),
            name: row.get("name").unwrap_or_default(),
            purpose: row.get("purpose").unwrap_or_default(),
            category: row.get("category").unwrap_or_default(),
            status: row.get("status").unwrap_or_default(),
            center_x: row.get("center_x").unwrap_or(0.0),
            center_y: row.get("center_y").unwrap_or(0.0),
            min_x: row.get("min_x").unwrap_or(0.0),
            min_y: row.get("min_y").unwrap_or(0.0),
            max_x: row.get("max_x").unwrap_or(0.0),
            max_y: row.get("max_y").unwrap_or(0.0),
            building_count: row.get("building_count").unwrap_or(0),
        });
    }

    debug!("Retrieved {} zones from graph", zones.len());
    Ok(zones)
}

/// Get buildings in a specific zone
pub async fn get_zone_buildings(
    graph: &Graph,
    zone_id: &str,
) -> Result<Vec<super::queries::GraphBuilding>> {
    let cypher = "MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {id: $zone_id}) \
                  RETURN b.id AS id, b.name AS name, b.type AS building_type, \
                         b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe \
                  ORDER BY b.type, b.id";

    let mut result = graph.execute(
        query(cypher).param("zone_id", zone_id)
    ).await.context("Failed to query zone buildings")?;

    let mut buildings = Vec::new();
    while let Some(row) = result.next().await? {
        buildings.push(super::queries::GraphBuilding {
            id: row.get("id").unwrap_or(0),
            name: row.get("name").unwrap_or_default(),
            building_type: row.get("building_type").unwrap_or_default(),
            x: row.get("x").unwrap_or(0.0),
            y: row.get("y").unwrap_or(0.0),
            status: row.get("status").unwrap_or_default(),
            recipe: row.get("recipe").ok(),
        });
    }

    Ok(buildings)
}

/// Get zone by ID
pub async fn get_zone_by_id(graph: &Graph, zone_id: &str) -> Result<Option<GraphZone>> {
    let cypher = "MATCH (z:Zone {id: $zone_id}) \
                  OPTIONAL MATCH (z)<-[:LOCATED_IN]-(b:Building) \
                  WITH z, count(b) AS actual_count \
                  RETURN z.id AS id, z.name AS name, z.purpose AS purpose, \
                         z.category AS category, z.status AS status, \
                         z.center_x AS center_x, z.center_y AS center_y, \
                         z.min_x AS min_x, z.min_y AS min_y, \
                         z.max_x AS max_x, z.max_y AS max_y, \
                         actual_count AS building_count";

    let mut result = graph.execute(
        query(cypher).param("zone_id", zone_id)
    ).await.context("Failed to query zone by ID")?;

    if let Some(row) = result.next().await? {
        Ok(Some(GraphZone {
            id: row.get("id").unwrap_or_default(),
            name: row.get("name").unwrap_or_default(),
            purpose: row.get("purpose").unwrap_or_default(),
            category: row.get("category").unwrap_or_default(),
            status: row.get("status").unwrap_or_default(),
            center_x: row.get("center_x").unwrap_or(0.0),
            center_y: row.get("center_y").unwrap_or(0.0),
            min_x: row.get("min_x").unwrap_or(0.0),
            min_y: row.get("min_y").unwrap_or(0.0),
            max_x: row.get("max_x").unwrap_or(0.0),
            max_y: row.get("max_y").unwrap_or(0.0),
            building_count: row.get("building_count").unwrap_or(0),
        }))
    } else {
        Ok(None)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_graph_zone_serialization() {
        let zone = GraphZone {
            id: "iron-smelting".to_string(),
            name: "Iron Smelting".to_string(),
            purpose: "Smelt iron ore into iron plates".to_string(),
            category: "smelting".to_string(),
            status: "active".to_string(),
            center_x: 100.0,
            center_y: 50.0,
            min_x: 90.0,
            min_y: 40.0,
            max_x: 110.0,
            max_y: 60.0,
            building_count: 8,
        };
        let json = serde_json::to_value(&zone).unwrap();
        assert_eq!(json["id"], "iron-smelting");
        assert_eq!(json["building_count"], 8);
    }
}
