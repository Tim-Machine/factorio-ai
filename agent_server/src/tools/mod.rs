// Tool implementations - Graph tools and planning tools
// Phase 3: Production chain analysis, producers/consumers, planning

use anyhow::{Context, Result};
use neo4rs::{Graph, query};
use serde::{Deserialize, Serialize};
use tracing::debug;

// ============================================================================
// trace_production_chain
// Story 3-2: Production chain graph traversal
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionChainLevel {
    pub level: u32,
    pub item: String,
    pub produced_by: Vec<ProducerInfo>,
    pub requires: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProducerInfo {
    pub recipe: Option<String>,
    pub machine_type: String,
    pub buildings: Vec<i64>,
    pub rate: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionChainResult {
    pub item_name: String,
    pub chain: Vec<ProductionChainLevel>,
    pub complete: bool,
    pub missing_production: Vec<String>,
}

/// Trace the production chain for an item by querying the graph.
/// Follows Recipe -> Item relationships to build the dependency tree.
pub async fn trace_production_chain(
    graph: &Graph,
    item_name: &str,
    max_depth: u32,
) -> Result<ProductionChainResult> {
    let mut chain = Vec::new();
    let mut missing = Vec::new();
    let mut visited = std::collections::HashSet::new();
    let mut queue = vec![(item_name.to_string(), 0u32)];

    while let Some((current_item, level)) = queue.pop() {
        if level > max_depth || visited.contains(&current_item) {
            continue;
        }
        visited.insert(current_item.clone());

        // Find buildings producing this item (by recipe output)
        let cypher = "MATCH (b:Building) \
                      WHERE b.recipe IS NOT NULL \
                      WITH b \
                      OPTIONAL MATCH (r:Recipe {name: b.recipe}) \
                      WHERE r IS NOT NULL \
                      RETURN b.id AS id, b.name AS name, b.type AS btype, \
                             b.recipe AS recipe, b.status AS status";

        let mut result = graph.execute(query(cypher)).await
            .context("Failed to query producers")?;

        let mut producers_map: std::collections::HashMap<String, Vec<i64>> = std::collections::HashMap::new();
        let mut machine_types: std::collections::HashMap<String, String> = std::collections::HashMap::new();

        while let Some(row) = result.next().await? {
            let recipe: String = row.get("recipe").unwrap_or_default();
            let id: i64 = row.get("id").unwrap_or(0);
            let btype: String = row.get("btype").unwrap_or_default();

            // Check if this recipe produces the target item
            // For common Factorio recipes, the recipe name often matches the product
            if recipe == current_item || recipe_produces_item(&recipe, &current_item) {
                producers_map.entry(recipe.clone()).or_default().push(id);
                machine_types.entry(recipe.clone()).or_insert(btype);
            }
        }

        // Also check for miners producing ore (no explicit recipe)
        if current_item.ends_with("-ore") || current_item == "coal" || current_item == "stone" {
            let miner_cypher = "MATCH (b:Building:Miner) RETURN b.id AS id, b.type AS btype";
            let mut miner_result = graph.execute(query(miner_cypher)).await
                .context("Failed to query miners")?;

            let mut miner_ids = Vec::new();
            while let Some(row) = miner_result.next().await? {
                let id: i64 = row.get("id").unwrap_or(0);
                miner_ids.push(id);
            }

            if !miner_ids.is_empty() {
                let producer = ProducerInfo {
                    recipe: None,
                    machine_type: "mining-drill".to_string(),
                    buildings: miner_ids,
                    rate: 0.0, // Would need live data
                };
                chain.push(ProductionChainLevel {
                    level,
                    item: current_item.clone(),
                    produced_by: vec![producer],
                    requires: vec![],
                });
                continue;
            }
        }

        // Build the producers list
        let mut producers = Vec::new();
        for (recipe, building_ids) in &producers_map {
            let mtype = machine_types.get(recipe).cloned().unwrap_or_default();
            producers.push(ProducerInfo {
                recipe: Some(recipe.clone()),
                machine_type: mtype,
                buildings: building_ids.clone(),
                rate: 0.0,
            });
        }

        // Get recipe requirements from known mappings
        // (Graph Recipe nodes may not exist yet - known mappings are the primary source)
        let known_requires = get_known_recipe_ingredients(&current_item);
        let requires;
        if !known_requires.is_empty() {
            requires = known_requires.clone();
            for req in &known_requires {
                if !visited.contains(req) {
                    queue.push((req.clone(), level + 1));
                }
            }
        } else {
            requires = vec![];
        }

        if producers.is_empty() && !current_item.ends_with("-ore") && current_item != "coal" && current_item != "stone" {
            missing.push(current_item.clone());
        }

        chain.push(ProductionChainLevel {
            level,
            item: current_item,
            produced_by: producers,
            requires,
        });
    }

    // Sort by level
    chain.sort_by_key(|l| l.level);

    Ok(ProductionChainResult {
        item_name: item_name.to_string(),
        chain,
        complete: missing.is_empty(),
        missing_production: missing,
    })
}

/// Check if a recipe produces a given item (common Factorio mappings)
fn recipe_produces_item(recipe: &str, item: &str) -> bool {
    // In Factorio, most recipes have the same name as their primary product
    recipe == item
}

/// Get known recipe ingredients for common items (fallback when graph doesn't have Recipe nodes yet)
fn get_known_recipe_ingredients(item: &str) -> Vec<String> {
    match item {
        "iron-plate" => vec!["iron-ore".to_string()],
        "copper-plate" => vec!["copper-ore".to_string()],
        "steel-plate" => vec!["iron-plate".to_string()],
        "stone-brick" => vec!["stone".to_string()],
        "iron-gear-wheel" => vec!["iron-plate".to_string()],
        "copper-cable" => vec!["copper-plate".to_string()],
        "electronic-circuit" => vec!["iron-plate".to_string(), "copper-cable".to_string()],
        "automation-science-pack" => vec!["copper-plate".to_string(), "iron-gear-wheel".to_string()],
        "logistic-science-pack" => vec!["transport-belt".to_string(), "inserter".to_string()],
        "transport-belt" => vec!["iron-plate".to_string(), "iron-gear-wheel".to_string()],
        "inserter" => vec!["iron-plate".to_string(), "iron-gear-wheel".to_string(), "electronic-circuit".to_string()],
        "stone-furnace" => vec!["stone".to_string()],
        "burner-mining-drill" => vec!["iron-plate".to_string(), "iron-gear-wheel".to_string(), "stone-furnace".to_string()],
        _ => vec![],
    }
}

// ============================================================================
// find_producers / find_consumers
// Story 3-3: Building discovery by item flow
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProducerRecord {
    pub entity_id: i64,
    pub building_type: String,
    pub building_name: String,
    pub position: (f64, f64),
    pub zone: Option<String>,
    pub status: String,
    pub recipe: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindProducersResult {
    pub item_name: String,
    pub producers: Vec<ProducerRecord>,
    pub total_count: usize,
}

/// Find all buildings currently producing a specific item
pub async fn find_producers(
    graph: &Graph,
    item_name: &str,
    zone_filter: Option<&str>,
) -> Result<FindProducersResult> {
    // Find buildings whose recipe produces this item
    // For smelting: recipe name matches product (iron-plate recipe -> iron-plate)
    // For assembly: recipe name matches product
    let cypher = if zone_filter.is_some() {
        "MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {id: $zone_id}) \
         WHERE b.recipe = $item_name \
         RETURN b.id AS id, b.name AS name, b.type AS btype, \
                b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe, \
                z.name AS zone_name \
         ORDER BY b.id"
    } else {
        "MATCH (b:Building) \
         WHERE b.recipe = $item_name \
         OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone) \
         RETURN b.id AS id, b.name AS name, b.type AS btype, \
                b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe, \
                z.name AS zone_name \
         ORDER BY b.id"
    };

    let q = if let Some(zone_id) = zone_filter {
        query(cypher)
            .param("item_name", item_name)
            .param("zone_id", zone_id)
    } else {
        query(cypher)
            .param("item_name", item_name)
    };

    let mut result = graph.execute(q).await
        .context("Failed to find producers")?;

    let mut producers = Vec::new();
    while let Some(row) = result.next().await? {
        producers.push(ProducerRecord {
            entity_id: row.get("id").unwrap_or(0),
            building_type: row.get("btype").unwrap_or_default(),
            building_name: row.get("name").unwrap_or_default(),
            position: (
                row.get::<f64>("x").unwrap_or(0.0),
                row.get::<f64>("y").unwrap_or(0.0),
            ),
            zone: row.get("zone_name").ok(),
            status: row.get("status").unwrap_or_default(),
            recipe: row.get("recipe").ok(),
        });
    }

    let total_count = producers.len();

    Ok(FindProducersResult {
        item_name: item_name.to_string(),
        producers,
        total_count,
    })
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConsumerRecord {
    pub entity_id: i64,
    pub building_type: String,
    pub building_name: String,
    pub recipe: Option<String>,
    pub position: (f64, f64),
    pub zone: Option<String>,
    pub status: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindConsumersResult {
    pub item_name: String,
    pub consumers: Vec<ConsumerRecord>,
    pub total_count: usize,
}

/// Find all buildings currently consuming a specific item.
/// Matches buildings whose recipe requires this item as an ingredient.
pub async fn find_consumers(
    graph: &Graph,
    item_name: &str,
    zone_filter: Option<&str>,
) -> Result<FindConsumersResult> {
    // We need to find buildings whose recipe consumes this item
    // Since we may not have full Recipe nodes, use known recipe mappings
    let consuming_recipes = get_recipes_consuming_item(item_name);

    if consuming_recipes.is_empty() {
        return Ok(FindConsumersResult {
            item_name: item_name.to_string(),
            consumers: vec![],
            total_count: 0,
        });
    }

    // Build a Cypher query to find buildings with any of these recipes
    let cypher = if zone_filter.is_some() {
        "MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {id: $zone_id}) \
         WHERE b.recipe IN $recipes \
         RETURN b.id AS id, b.name AS name, b.type AS btype, \
                b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe, \
                z.name AS zone_name \
         ORDER BY b.id"
    } else {
        "MATCH (b:Building) \
         WHERE b.recipe IN $recipes \
         OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone) \
         RETURN b.id AS id, b.name AS name, b.type AS btype, \
                b.x AS x, b.y AS y, b.status AS status, b.recipe AS recipe, \
                z.name AS zone_name \
         ORDER BY b.id"
    };

    let recipes_value: Vec<&str> = consuming_recipes.iter().map(|s| s.as_str()).collect();

    let q = if let Some(zone_id) = zone_filter {
        query(cypher)
            .param("recipes", recipes_value.clone())
            .param("zone_id", zone_id)
    } else {
        query(cypher)
            .param("recipes", recipes_value)
    };

    let mut result = graph.execute(q).await
        .context("Failed to find consumers")?;

    let mut consumers = Vec::new();
    while let Some(row) = result.next().await? {
        consumers.push(ConsumerRecord {
            entity_id: row.get("id").unwrap_or(0),
            building_type: row.get("btype").unwrap_or_default(),
            building_name: row.get("name").unwrap_or_default(),
            recipe: row.get("recipe").ok(),
            position: (
                row.get::<f64>("x").unwrap_or(0.0),
                row.get::<f64>("y").unwrap_or(0.0),
            ),
            zone: row.get("zone_name").ok(),
            status: row.get("status").unwrap_or_default(),
        });
    }

    let total_count = consumers.len();

    Ok(FindConsumersResult {
        item_name: item_name.to_string(),
        consumers,
        total_count,
    })
}

/// Get recipes that consume a given item (known Factorio mappings)
fn get_recipes_consuming_item(item: &str) -> Vec<String> {
    match item {
        "iron-ore" => vec!["iron-plate".to_string()],
        "copper-ore" => vec!["copper-plate".to_string()],
        "coal" => vec![], // fuel, not a recipe ingredient typically
        "stone" => vec!["stone-brick".to_string(), "stone-furnace".to_string()],
        "iron-plate" => vec![
            "iron-gear-wheel".to_string(),
            "iron-stick".to_string(),
            "electronic-circuit".to_string(),
            "transport-belt".to_string(),
            "inserter".to_string(),
            "steel-plate".to_string(),
        ],
        "copper-plate" => vec![
            "copper-cable".to_string(),
            "automation-science-pack".to_string(),
        ],
        "copper-cable" => vec!["electronic-circuit".to_string()],
        "iron-gear-wheel" => vec![
            "automation-science-pack".to_string(),
            "transport-belt".to_string(),
            "inserter".to_string(),
            "burner-mining-drill".to_string(),
            "assembling-machine-1".to_string(),
        ],
        "electronic-circuit" => vec![
            "inserter".to_string(),
            "logistic-science-pack".to_string(),
            "assembling-machine-1".to_string(),
        ],
        "transport-belt" => vec!["logistic-science-pack".to_string()],
        _ => vec![],
    }
}

// ============================================================================
// Production Planning Logic
// Story 3-4: Capacity analysis & build plans
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionPlan {
    pub target_item: String,
    pub target_rate: f64,
    pub steps: Vec<PlanStep>,
    pub total_buildings_needed: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlanStep {
    pub item: String,
    pub recipe: String,
    pub machine_type: String,
    pub machines_needed: u32,
    pub input_rate: f64,
    pub output_rate: f64,
}

/// Calculate a production plan for a target item at a desired rate.
/// Uses known Factorio recipe data to compute required buildings.
pub fn calculate_production_plan(
    target_item: &str,
    target_rate: f64, // items per second
) -> ProductionPlan {
    let mut steps = Vec::new();
    let mut queue: Vec<(String, f64)> = vec![(target_item.to_string(), target_rate)];
    let mut visited = std::collections::HashSet::new();

    while let Some((item, rate)) = queue.pop() {
        if visited.contains(&item) {
            continue;
        }
        visited.insert(item.clone());

        if let Some(recipe_info) = get_recipe_info(&item) {
            // Calculate machines needed
            let output_per_craft = recipe_info.output_count as f64;
            let crafts_per_second = 1.0 / recipe_info.craft_time;
            let machine_output = output_per_craft * crafts_per_second * recipe_info.machine_speed;
            let machines_needed = (rate / machine_output).ceil() as u32;
            let actual_output = machines_needed as f64 * machine_output;

            steps.push(PlanStep {
                item: item.clone(),
                recipe: recipe_info.recipe_name.clone(),
                machine_type: recipe_info.machine_type.clone(),
                machines_needed,
                input_rate: rate,
                output_rate: actual_output,
            });

            // Queue up ingredients
            for (ingredient, amount) in &recipe_info.ingredients {
                let ingredient_rate = (*amount as f64 / output_per_craft) * rate;
                if !visited.contains(ingredient) {
                    queue.push((ingredient.clone(), ingredient_rate));
                }
            }
        }
    }

    let total_buildings: u32 = steps.iter().map(|s| s.machines_needed).sum();

    ProductionPlan {
        target_item: target_item.to_string(),
        target_rate,
        steps,
        total_buildings_needed: total_buildings,
    }
}

struct RecipeData {
    recipe_name: String,
    machine_type: String,
    machine_speed: f64,
    craft_time: f64,
    output_count: u32,
    ingredients: Vec<(String, u32)>,
}

fn get_recipe_info(item: &str) -> Option<RecipeData> {
    match item {
        "iron-plate" => Some(RecipeData {
            recipe_name: "iron-plate".to_string(),
            machine_type: "stone-furnace".to_string(),
            machine_speed: 1.0, // stone furnace speed
            craft_time: 3.2,    // iron plate smelting time
            output_count: 1,
            ingredients: vec![("iron-ore".to_string(), 1)],
        }),
        "copper-plate" => Some(RecipeData {
            recipe_name: "copper-plate".to_string(),
            machine_type: "stone-furnace".to_string(),
            machine_speed: 1.0,
            craft_time: 3.2,
            output_count: 1,
            ingredients: vec![("copper-ore".to_string(), 1)],
        }),
        "steel-plate" => Some(RecipeData {
            recipe_name: "steel-plate".to_string(),
            machine_type: "stone-furnace".to_string(),
            machine_speed: 1.0,
            craft_time: 16.0,
            output_count: 1,
            ingredients: vec![("iron-plate".to_string(), 5)],
        }),
        "iron-gear-wheel" => Some(RecipeData {
            recipe_name: "iron-gear-wheel".to_string(),
            machine_type: "assembling-machine-1".to_string(),
            machine_speed: 0.5,
            craft_time: 0.5,
            output_count: 1,
            ingredients: vec![("iron-plate".to_string(), 2)],
        }),
        "copper-cable" => Some(RecipeData {
            recipe_name: "copper-cable".to_string(),
            machine_type: "assembling-machine-1".to_string(),
            machine_speed: 0.5,
            craft_time: 0.5,
            output_count: 2,
            ingredients: vec![("copper-plate".to_string(), 1)],
        }),
        "electronic-circuit" => Some(RecipeData {
            recipe_name: "electronic-circuit".to_string(),
            machine_type: "assembling-machine-1".to_string(),
            machine_speed: 0.5,
            craft_time: 0.5,
            output_count: 1,
            ingredients: vec![
                ("iron-plate".to_string(), 1),
                ("copper-cable".to_string(), 3),
            ],
        }),
        "automation-science-pack" => Some(RecipeData {
            recipe_name: "automation-science-pack".to_string(),
            machine_type: "assembling-machine-1".to_string(),
            machine_speed: 0.5,
            craft_time: 5.0,
            output_count: 1,
            ingredients: vec![
                ("copper-plate".to_string(), 1),
                ("iron-gear-wheel".to_string(), 1),
            ],
        }),
        _ => None,
    }
}

// ============================================================================
// Tests
// ============================================================================

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_production_plan_iron_plate() {
        let plan = calculate_production_plan("iron-plate", 1.0);
        assert_eq!(plan.target_item, "iron-plate");
        assert!(!plan.steps.is_empty());

        // Should have iron-plate step
        let iron_step = plan.steps.iter().find(|s| s.item == "iron-plate");
        assert!(iron_step.is_some());
        let step = iron_step.unwrap();
        assert_eq!(step.machine_type, "stone-furnace");
        // 1 iron plate/s with stone furnace (1.0 speed, 3.2s craft time) = ~3.2 furnaces
        assert!(step.machines_needed >= 3);
    }

    #[test]
    fn test_production_plan_gear() {
        let plan = calculate_production_plan("iron-gear-wheel", 1.0);
        assert!(!plan.steps.is_empty());

        // Should have both gear and iron plate steps
        let gear_step = plan.steps.iter().find(|s| s.item == "iron-gear-wheel");
        assert!(gear_step.is_some());
    }

    #[test]
    fn test_known_recipe_ingredients() {
        assert_eq!(
            get_known_recipe_ingredients("iron-plate"),
            vec!["iron-ore".to_string()]
        );
        assert_eq!(
            get_known_recipe_ingredients("iron-gear-wheel"),
            vec!["iron-plate".to_string()]
        );
        assert!(get_known_recipe_ingredients("unknown-item").is_empty());
    }

    #[test]
    fn test_recipes_consuming_item() {
        let consumers = get_recipes_consuming_item("iron-plate");
        assert!(consumers.contains(&"iron-gear-wheel".to_string()));
        assert!(consumers.contains(&"electronic-circuit".to_string()));
    }

    #[test]
    fn test_production_chain_result_serialization() {
        let result = ProductionChainResult {
            item_name: "iron-plate".to_string(),
            chain: vec![ProductionChainLevel {
                level: 0,
                item: "iron-plate".to_string(),
                produced_by: vec![],
                requires: vec!["iron-ore".to_string()],
            }],
            complete: false,
            missing_production: vec!["iron-plate".to_string()],
        };
        let json = serde_json::to_value(&result).unwrap();
        assert_eq!(json["item_name"], "iron-plate");
        assert!(!json["complete"].as_bool().unwrap());
    }

    #[test]
    fn test_find_producers_result_serialization() {
        let result = FindProducersResult {
            item_name: "iron-plate".to_string(),
            producers: vec![ProducerRecord {
                entity_id: 123,
                building_type: "furnace".to_string(),
                building_name: "stone-furnace".to_string(),
                position: (100.0, 50.0),
                zone: Some("Iron Smelting".to_string()),
                status: "working".to_string(),
                recipe: Some("iron-plate".to_string()),
            }],
            total_count: 1,
        };
        let json = serde_json::to_value(&result).unwrap();
        assert_eq!(json["total_count"], 1);
    }
}
