// Common Cypher queries for the factory graph
// Phase 2: Basic queries for buildings and resources
// These are general-purpose graph query utilities available for use by
// zone management, production chain analysis, and future monitoring tools.

use anyhow::{Context, Result};
use neo4rs::{Graph, query};
use serde::{Deserialize, Serialize};
use tracing::debug;

/// A building record retrieved from the graph
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GraphBuilding {
    pub id: i64,
    pub name: String,
    pub building_type: String,
    pub x: f64,
    pub y: f64,
    pub status: String,
    pub recipe: Option<String>,
}

/// A resource patch record from the graph
#[allow(dead_code)]
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GraphResourcePatch {
    pub id: String,
    pub resource_type: String,
    pub center_x: f64,
    pub center_y: f64,
    pub total_amount: i64,
    pub status: String,
}

/// Get all buildings from the graph
#[allow(dead_code)]
pub async fn get_all_buildings(graph: &Graph) -> Result<Vec<GraphBuilding>> {
    let cypher = "MATCH (b:Building) \
                  RETURN b.id AS id, b.name AS name, b.type AS building_type, \
                         b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe \
                  ORDER BY b.type, b.id";

    let mut result = graph.execute(query(cypher)).await
        .context("Failed to query buildings")?;

    let mut buildings = Vec::new();
    while let Some(row) = result.next().await? {
        buildings.push(GraphBuilding {
            id: row.get("id").unwrap_or(0),
            name: row.get("name").unwrap_or_default(),
            building_type: row.get("building_type").unwrap_or_default(),
            x: row.get("x").unwrap_or(0.0),
            y: row.get("y").unwrap_or(0.0),
            status: row.get("status").unwrap_or_default(),
            recipe: row.get("recipe").ok(),
        });
    }

    debug!("Retrieved {} buildings from graph", buildings.len());
    Ok(buildings)
}

/// Get buildings by type
#[allow(dead_code)]
pub async fn get_buildings_by_type(graph: &Graph, building_type: &str) -> Result<Vec<GraphBuilding>> {
    let cypher = "MATCH (b:Building {type: $type}) \
                  RETURN b.id AS id, b.name AS name, b.type AS building_type, \
                         b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe \
                  ORDER BY b.id";

    let mut result = graph.execute(
        query(cypher).param("type", building_type)
    ).await.context("Failed to query buildings by type")?;

    let mut buildings = Vec::new();
    while let Some(row) = result.next().await? {
        buildings.push(GraphBuilding {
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

/// Get all resource patches from the graph
#[allow(dead_code)]
pub async fn get_all_resource_patches(graph: &Graph) -> Result<Vec<GraphResourcePatch>> {
    let cypher = "MATCH (rp:ResourcePatch) \
                  RETURN rp.id AS id, rp.resource_type AS resource_type, \
                         rp.center_x AS center_x, rp.center_y AS center_y, \
                         rp.total_amount AS total_amount, rp.status AS status \
                  ORDER BY rp.resource_type, rp.total_amount DESC";

    let mut result = graph.execute(query(cypher)).await
        .context("Failed to query resource patches")?;

    let mut patches = Vec::new();
    while let Some(row) = result.next().await? {
        patches.push(GraphResourcePatch {
            id: row.get("id").unwrap_or_default(),
            resource_type: row.get("resource_type").unwrap_or_default(),
            center_x: row.get("center_x").unwrap_or(0.0),
            center_y: row.get("center_y").unwrap_or(0.0),
            total_amount: row.get("total_amount").unwrap_or(0),
            status: row.get("status").unwrap_or_default(),
        });
    }

    debug!("Retrieved {} resource patches from graph", patches.len());
    Ok(patches)
}

/// Get building count by type (summary)
#[allow(dead_code)]
pub async fn get_building_count_by_type(graph: &Graph) -> Result<Vec<(String, i64)>> {
    let cypher = "MATCH (b:Building) \
                  RETURN b.type AS building_type, count(b) AS count \
                  ORDER BY count DESC";

    let mut result = graph.execute(query(cypher)).await
        .context("Failed to query building counts")?;

    let mut counts = Vec::new();
    while let Some(row) = result.next().await? {
        let building_type: String = row.get("building_type").unwrap_or_default();
        let count: i64 = row.get("count").unwrap_or(0);
        counts.push((building_type, count));
    }

    Ok(counts)
}

/// Get building by ID
#[allow(dead_code)]
pub async fn get_building_by_id(graph: &Graph, building_id: i64) -> Result<Option<GraphBuilding>> {
    let cypher = "MATCH (b:Building {id: $id}) \
                  RETURN b.id AS id, b.name AS name, b.type AS building_type, \
                         b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe";

    let mut result = graph.execute(
        query(cypher).param("id", building_id)
    ).await.context("Failed to query building by ID")?;

    if let Some(row) = result.next().await? {
        Ok(Some(GraphBuilding {
            id: row.get("id").unwrap_or(0),
            name: row.get("name").unwrap_or_default(),
            building_type: row.get("building_type").unwrap_or_default(),
            x: row.get("x").unwrap_or(0.0),
            y: row.get("y").unwrap_or(0.0),
            status: row.get("status").unwrap_or_default(),
            recipe: row.get("recipe").ok(),
        }))
    } else {
        Ok(None)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_graph_building_serialization() {
        let building = GraphBuilding {
            id: 12345,
            name: "stone-furnace".to_string(),
            building_type: "furnace".to_string(),
            x: 100.5,
            y: 50.5,
            status: "working".to_string(),
            recipe: Some("iron-plate".to_string()),
        };
        let json = serde_json::to_value(&building).unwrap();
        assert_eq!(json["id"], 12345);
        assert_eq!(json["name"], "stone-furnace");
        assert_eq!(json["recipe"], "iron-plate");
    }

    #[test]
    fn test_graph_resource_patch_serialization() {
        let patch = GraphResourcePatch {
            id: "iron-ore-3--2".to_string(),
            resource_type: "iron-ore".to_string(),
            center_x: 125.5,
            center_y: -45.0,
            total_amount: 45000,
            status: "active".to_string(),
        };
        let json = serde_json::to_value(&patch).unwrap();
        assert_eq!(json["id"], "iron-ore-3--2");
        assert_eq!(json["total_amount"], 45000);
    }
}
