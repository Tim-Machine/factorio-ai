// Tool implementations - Graph tools and planning tools
// Phase 3: Production chain analysis, producers/consumers, planning

use anyhow::{Context, Result};
use neo4rs::{Graph, query};
use serde::{Deserialize, Serialize};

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
// Belt Placement Logic
// Story 4-1: Intelligent belt routing between buildings
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BeltPlan {
    pub from_position: (f64, f64),
    pub to_position: (f64, f64),
    pub belt_type: String,
    pub segments: Vec<BeltSegment>,
    pub total_belts: u32,
    pub estimated_throughput: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BeltSegment {
    pub position: (f64, f64),
    pub direction: String,
    pub belt_type: String,
}

/// Plan a belt path between two positions using simple L-shaped routing.
/// Returns a list of belt segments that connect the two positions.
pub fn plan_belt_route(
    from_x: f64,
    from_y: f64,
    to_x: f64,
    to_y: f64,
    belt_type: &str,
) -> BeltPlan {
    let mut segments = Vec::new();
    let dx = to_x - from_x;
    let dy = to_y - from_y;

    // Use L-shaped routing: go horizontal first, then vertical
    // Determine directions
    let h_direction = if dx > 0.0 { "east" } else { "west" };
    let v_direction = if dy > 0.0 { "south" } else { "north" };

    let steps_x = dx.abs().round() as i32;
    let steps_y = dy.abs().round() as i32;

    // Horizontal segment
    for i in 0..steps_x {
        let x = from_x + (i as f64 + 0.5) * dx.signum();
        let y = from_y;
        segments.push(BeltSegment {
            position: (x, y),
            direction: h_direction.to_string(),
            belt_type: belt_type.to_string(),
        });
    }

    // Corner piece (if both horizontal and vertical segments exist)
    if steps_x > 0 && steps_y > 0 {
        let corner_x = from_x + dx;
        let corner_y = from_y;
        // The corner belt faces the vertical direction
        segments.push(BeltSegment {
            position: (corner_x, corner_y),
            direction: v_direction.to_string(),
            belt_type: belt_type.to_string(),
        });
    }

    // Vertical segment
    let start_x = if steps_x > 0 { from_x + dx } else { from_x };
    for i in 0..steps_y {
        let x = start_x;
        let y = from_y + (i as f64 + 0.5) * dy.signum();
        // Skip the corner position if already placed
        if steps_x > 0 && i == 0 {
            continue;
        }
        segments.push(BeltSegment {
            position: (x, y),
            direction: v_direction.to_string(),
            belt_type: belt_type.to_string(),
        });
    }

    let total_belts = segments.len() as u32;
    let throughput = match belt_type {
        "transport-belt" => 15.0,       // items/s (one side 7.5)
        "fast-transport-belt" => 30.0,
        "express-transport-belt" => 45.0,
        _ => 15.0,
    };

    BeltPlan {
        from_position: (from_x, from_y),
        to_position: (to_x, to_y),
        belt_type: belt_type.to_string(),
        segments,
        total_belts,
        estimated_throughput: throughput,
    }
}

// ============================================================================
// Inserter Placement Logic
// Story 4-2: Auto-connect buildings with inserters
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InserterPlacement {
    pub position: (f64, f64),
    pub direction: String,
    pub inserter_type: String,
    pub pickup_entity: String,
    pub drop_entity: String,
}

/// Calculate where to place an inserter between two adjacent buildings.
/// The inserter picks up from one building and drops into the adjacent one.
/// In Factorio, inserters face the entity they insert INTO (drop target).
pub fn plan_inserter_placement(
    source_x: f64,
    source_y: f64,
    target_x: f64,
    target_y: f64,
    inserter_type: &str,
) -> Option<InserterPlacement> {
    let dx = target_x - source_x;
    let dy = target_y - source_y;

    // Inserters work between adjacent tiles (distance ~1-2 tiles)
    let distance = (dx * dx + dy * dy).sqrt();
    if distance < 0.5 || distance > 4.0 {
        return None; // Too close or too far for standard inserters
    }

    // Place inserter between the two buildings
    let ins_x = (source_x + target_x) / 2.0;
    let ins_y = (source_y + target_y) / 2.0;

    // Inserter faces the direction of the drop target
    let direction = if dx.abs() > dy.abs() {
        if dx > 0.0 { "east" } else { "west" }
    } else {
        if dy > 0.0 { "south" } else { "north" }
    };

    Some(InserterPlacement {
        position: (ins_x, ins_y),
        direction: direction.to_string(),
        inserter_type: inserter_type.to_string(),
        pickup_entity: format!("source@({:.1},{:.1})", source_x, source_y),
        drop_entity: format!("target@({:.1},{:.1})", target_x, target_y),
    })
}

/// Calculate inserter throughput based on type
#[allow(dead_code)]
pub fn inserter_throughput(inserter_type: &str) -> f64 {
    match inserter_type {
        "burner-inserter" => 0.6,       // items/s
        "inserter" => 0.83,
        "long-handed-inserter" => 1.2,
        "fast-inserter" => 2.31,
        "stack-inserter" => 4.62,       // With stack size research
        "filter-inserter" => 2.31,
        _ => 0.83,
    }
}

// ============================================================================
// find_bottlenecks Tool
// Story 4-4: Bottleneck detection via graph
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Bottleneck {
    pub entity_id: i64,
    pub building_type: String,
    pub recipe: Option<String>,
    pub position: (f64, f64),
    pub zone: Option<String>,
    pub issue: String,
    pub efficiency: f64,
    pub recommendation: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BottleneckResult {
    pub bottlenecks: Vec<Bottleneck>,
    pub total_found: usize,
    pub zones_affected: Vec<String>,
}

/// Find production bottlenecks by querying the graph for buildings with issues.
pub async fn find_bottlenecks(
    graph: &Graph,
    zone_filter: Option<&str>,
    threshold: f64,
) -> Result<BottleneckResult> {
    let cypher = if zone_filter.is_some() {
        "MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {id: $zone_id}) \
         WHERE b.status IN ['no-fuel', 'no-input', 'output-full', 'no-power'] \
            OR (b.efficiency IS NOT NULL AND b.efficiency < $threshold) \
         RETURN b.id AS id, b.type AS btype, b.recipe AS recipe, \
                b.x AS x, b.y AS y, b.status AS status, \
                b.efficiency AS efficiency, z.name AS zone_name \
         ORDER BY COALESCE(b.efficiency, 0) ASC"
    } else {
        "MATCH (b:Building) \
         OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone) \
         WHERE b.status IN ['no-fuel', 'no-input', 'output-full', 'no-power'] \
            OR (b.efficiency IS NOT NULL AND b.efficiency < $threshold) \
         RETURN b.id AS id, b.type AS btype, b.recipe AS recipe, \
                b.x AS x, b.y AS y, b.status AS status, \
                b.efficiency AS efficiency, z.name AS zone_name \
         ORDER BY COALESCE(b.efficiency, 0) ASC"
    };

    let q = if let Some(zone_id) = zone_filter {
        query(cypher)
            .param("zone_id", zone_id)
            .param("threshold", threshold)
    } else {
        query(cypher)
            .param("threshold", threshold)
    };

    let mut result = graph.execute(q).await
        .context("Failed to find bottlenecks")?;

    let mut bottlenecks = Vec::new();
    let mut zones_affected = std::collections::HashSet::new();

    while let Some(row) = result.next().await? {
        let status: String = row.get("status").unwrap_or_default();
        let efficiency: f64 = row.get("efficiency").unwrap_or(0.0);
        let recipe: Option<String> = row.get("recipe").ok();
        let zone: Option<String> = row.get("zone_name").ok();

        let (issue, recommendation) = match status.as_str() {
            "no-fuel" => (
                "no-fuel".to_string(),
                "Add fuel (coal, wood) to the building or switch to electric power".to_string(),
            ),
            "no-input" | "no-ingredients" => (
                "no-input".to_string(),
                format!(
                    "Increase input supply for recipe '{}'. Add more producers or belt connections.",
                    recipe.as_deref().unwrap_or("unknown")
                ),
            ),
            "output-full" => (
                "output-full".to_string(),
                "Output inventory is full. Add more output capacity (chests, belts) or increase downstream consumption.".to_string(),
            ),
            "no-power" => (
                "no-power".to_string(),
                "Building has no electrical power. Connect to power network or add more power generation.".to_string(),
            ),
            _ => (
                format!("low-efficiency ({:.0}%)", efficiency * 100.0),
                "Building running below capacity. Check input supply and output clearance.".to_string(),
            ),
        };

        if let Some(ref z) = zone {
            zones_affected.insert(z.clone());
        }

        bottlenecks.push(Bottleneck {
            entity_id: row.get("id").unwrap_or(0),
            building_type: row.get("btype").unwrap_or_default(),
            recipe,
            position: (
                row.get::<f64>("x").unwrap_or(0.0),
                row.get::<f64>("y").unwrap_or(0.0),
            ),
            zone,
            issue,
            efficiency,
            recommendation,
        });
    }

    let total_found = bottlenecks.len();
    let zones_list: Vec<String> = zones_affected.into_iter().collect();

    Ok(BottleneckResult {
        bottlenecks,
        total_found,
        zones_affected: zones_list,
    })
}

// ============================================================================
// Multi-Zone Planning
// Story 4-3: Cross-zone production coordination
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ZoneDependency {
    pub from_zone: String,
    pub to_zone: String,
    pub dependency_type: String,
    pub items: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MultiZonePlan {
    pub target_item: String,
    pub zones_needed: Vec<PlannedZone>,
    pub dependencies: Vec<ZoneDependency>,
    pub total_zones: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlannedZone {
    pub id: String,
    pub name: String,
    pub category: String,
    pub produces: Vec<String>,
    pub consumes: Vec<String>,
    pub buildings: Vec<PlanStep>,
}

/// Plan a multi-zone production layout for a target item.
/// Creates zone assignments and inter-zone dependencies.
pub fn plan_multi_zone_production(target_item: &str) -> MultiZonePlan {
    let mut zones = Vec::new();
    let mut dependencies = Vec::new();

    // Use extended plan for green science, standard for others
    let plan = if target_item == "logistic-science-pack" || target_item == "green-science" {
        plan_green_science_production(1.0)
    } else {
        calculate_production_plan(target_item, 1.0)
    };

    // Group steps into zones by category
    let mut mining_steps = Vec::new();
    let mut smelting_steps = Vec::new();
    let mut assembly_steps = Vec::new();

    for step in &plan.steps {
        match step.machine_type.as_str() {
            "stone-furnace" | "steel-furnace" | "electric-furnace" => {
                smelting_steps.push(step.clone());
            }
            "burner-mining-drill" | "electric-mining-drill" => {
                mining_steps.push(step.clone());
            }
            _ => {
                assembly_steps.push(step.clone());
            }
        }
    }

    // Create mining zone if needed
    if !mining_steps.is_empty() {
        let produces: Vec<String> = mining_steps.iter().map(|s| s.item.clone()).collect();
        zones.push(PlannedZone {
            id: "mining-zone".to_string(),
            name: "Mining Zone".to_string(),
            category: "mining".to_string(),
            produces: produces.clone(),
            consumes: vec![],
            buildings: mining_steps,
        });
    }

    // Create smelting zone if needed
    if !smelting_steps.is_empty() {
        let produces: Vec<String> = smelting_steps.iter().map(|s| s.item.clone()).collect();
        let consumes: Vec<String> = smelting_steps.iter()
            .flat_map(|s| {
                get_known_recipe_ingredients(&s.item)
            })
            .collect::<std::collections::HashSet<_>>()
            .into_iter()
            .collect();

        // Dependency from mining to smelting
        let ore_items: Vec<String> = consumes.iter()
            .filter(|i| i.ends_with("-ore") || *i == "coal" || *i == "stone")
            .cloned()
            .collect();
        if !ore_items.is_empty() {
            dependencies.push(ZoneDependency {
                from_zone: "mining-zone".to_string(),
                to_zone: "smelting-zone".to_string(),
                dependency_type: "input".to_string(),
                items: ore_items,
            });
        }

        zones.push(PlannedZone {
            id: "smelting-zone".to_string(),
            name: "Smelting Zone".to_string(),
            category: "smelting".to_string(),
            produces,
            consumes,
            buildings: smelting_steps,
        });
    }

    // Create assembly zone if needed
    if !assembly_steps.is_empty() {
        let produces: Vec<String> = assembly_steps.iter().map(|s| s.item.clone()).collect();
        let consumes: Vec<String> = assembly_steps.iter()
            .flat_map(|s| get_known_recipe_ingredients(&s.item))
            .collect::<std::collections::HashSet<_>>()
            .into_iter()
            .collect();

        // Dependencies from smelting/mining to assembly
        let plate_items: Vec<String> = consumes.iter()
            .filter(|i| i.ends_with("-plate") || i.ends_with("-cable"))
            .cloned()
            .collect();
        if !plate_items.is_empty() {
            dependencies.push(ZoneDependency {
                from_zone: "smelting-zone".to_string(),
                to_zone: "assembly-zone".to_string(),
                dependency_type: "input".to_string(),
                items: plate_items,
            });
        }

        zones.push(PlannedZone {
            id: "assembly-zone".to_string(),
            name: "Assembly Zone".to_string(),
            category: "assembly".to_string(),
            produces,
            consumes,
            buildings: assembly_steps,
        });
    }

    let total_zones = zones.len();

    MultiZonePlan {
        target_item: target_item.to_string(),
        zones_needed: zones,
        dependencies,
        total_zones,
    }
}

// ============================================================================
// Bottleneck Resolution Logic
// Story 4-5: Auto-resolve production issues
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResolutionAction {
    pub action_type: String,
    pub description: String,
    pub tool: String,
    pub params: serde_json::Value,
    pub priority: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BottleneckResolution {
    pub bottleneck_entity_id: i64,
    pub issue: String,
    pub resolution_actions: Vec<ResolutionAction>,
}

/// Generate resolution actions for a bottleneck.
pub fn resolve_bottleneck(bottleneck: &Bottleneck) -> BottleneckResolution {
    let mut actions = Vec::new();

    match bottleneck.issue.as_str() {
        "no-fuel" => {
            actions.push(ResolutionAction {
                action_type: "insert_fuel".to_string(),
                description: "Insert coal into the building".to_string(),
                tool: "insert_item".to_string(),
                params: serde_json::json!({
                    "entity_id": bottleneck.entity_id,
                    "items": [{"name": "coal", "count": 50}],
                    "inventory_type": "fuel"
                }),
                priority: 1,
            });
        }
        "no-input" => {
            if let Some(ref recipe) = bottleneck.recipe {
                let ingredients = get_known_recipe_ingredients(recipe);
                for ingredient in ingredients {
                    actions.push(ResolutionAction {
                        action_type: "supply_input".to_string(),
                        description: format!("Supply {} to the building", ingredient),
                        tool: "insert_item".to_string(),
                        params: serde_json::json!({
                            "entity_id": bottleneck.entity_id,
                            "items": [{"name": ingredient, "count": 50}],
                            "inventory_type": "input"
                        }),
                        priority: 2,
                    });
                }
                // Also suggest adding more producers
                actions.push(ResolutionAction {
                    action_type: "increase_production".to_string(),
                    description: format!("Build more producers for {} inputs", recipe),
                    tool: "calculate_production_plan".to_string(),
                    params: serde_json::json!({
                        "target_item": recipe,
                        "target_rate": 1.0
                    }),
                    priority: 3,
                });
            }
        }
        "output-full" => {
            actions.push(ResolutionAction {
                action_type: "clear_output".to_string(),
                description: "Take items from the building output".to_string(),
                tool: "take_item".to_string(),
                params: serde_json::json!({
                    "entity_id": bottleneck.entity_id,
                    "items": [{"name": bottleneck.recipe.as_deref().unwrap_or("unknown"), "count": 100}],
                    "inventory_type": "output"
                }),
                priority: 1,
            });
            // Suggest adding a chest or belt
            actions.push(ResolutionAction {
                action_type: "add_output_chest".to_string(),
                description: "Place a chest near the building to collect output".to_string(),
                tool: "place_entity".to_string(),
                params: serde_json::json!({
                    "name": "iron-chest",
                    "position": {
                        "x": bottleneck.position.0 + 2.0,
                        "y": bottleneck.position.1
                    }
                }),
                priority: 2,
            });
        }
        "no-power" => {
            actions.push(ResolutionAction {
                action_type: "build_power".to_string(),
                description: "Place an electric pole near the building".to_string(),
                tool: "place_entity".to_string(),
                params: serde_json::json!({
                    "name": "small-electric-pole",
                    "position": {
                        "x": bottleneck.position.0 + 3.0,
                        "y": bottleneck.position.1
                    }
                }),
                priority: 1,
            });
        }
        _ => {
            // Generic low-efficiency resolution
            actions.push(ResolutionAction {
                action_type: "investigate".to_string(),
                description: "Scan the area to understand the issue".to_string(),
                tool: "scan_area".to_string(),
                params: serde_json::json!({
                    "center": {
                        "x": bottleneck.position.0,
                        "y": bottleneck.position.1
                    },
                    "radius": 10
                }),
                priority: 3,
            });
        }
    }

    BottleneckResolution {
        bottleneck_entity_id: bottleneck.entity_id,
        issue: bottleneck.issue.clone(),
        resolution_actions: actions,
    }
}

// ============================================================================
// Research Planning (Rust-native)
// Story 4-7: Tech tree analysis tools
// ============================================================================

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResearchRecommendation {
    pub technology: String,
    pub reason: String,
    pub priority: u32,
    pub unlocks: Vec<String>,
}

/// Recommend next research based on current production goals
pub fn recommend_research_for_goal(goal: &str) -> Vec<ResearchRecommendation> {
    let mut recommendations = Vec::new();

    match goal {
        "green-science" | "logistic-science-pack" => {
            recommendations.push(ResearchRecommendation {
                technology: "automation".to_string(),
                reason: "Unlocks assembling machines needed for green science".to_string(),
                priority: 1,
                unlocks: vec!["assembling-machine-1".to_string()],
            });
            recommendations.push(ResearchRecommendation {
                technology: "logistics".to_string(),
                reason: "Unlocks transport belts and inserters for logistics".to_string(),
                priority: 2,
                unlocks: vec!["transport-belt".to_string(), "inserter".to_string()],
            });
            recommendations.push(ResearchRecommendation {
                technology: "electronics".to_string(),
                reason: "Enables electronic circuit production".to_string(),
                priority: 3,
                unlocks: vec!["electronic-circuit".to_string()],
            });
        }
        "automation-science" | "automation-science-pack" => {
            recommendations.push(ResearchRecommendation {
                technology: "automation".to_string(),
                reason: "Unlocks assembling machine for science pack crafting".to_string(),
                priority: 1,
                unlocks: vec!["assembling-machine-1".to_string()],
            });
        }
        _ => {
            // Generic: recommend automation first
            recommendations.push(ResearchRecommendation {
                technology: "automation".to_string(),
                reason: "Fundamental technology for factory automation".to_string(),
                priority: 1,
                unlocks: vec!["assembling-machine-1".to_string()],
            });
        }
    }

    recommendations
}

// ============================================================================
// Green Science Production Plan
// Story 4-9: Specific plan for green science automation
// ============================================================================

/// Generate a complete production plan for green science (logistic-science-pack).
/// Green science = transport-belt + inserter (each per pack)
/// transport-belt = iron-plate + iron-gear-wheel
/// inserter = iron-plate + iron-gear-wheel + electronic-circuit
/// electronic-circuit = iron-plate + copper-cable(3)
/// copper-cable = copper-plate
pub fn plan_green_science_production(target_rate: f64) -> ProductionPlan {
    // Add logistic-science-pack recipe info
    let mut steps = Vec::new();
    let mut queue: Vec<(String, f64)> = vec![("logistic-science-pack".to_string(), target_rate)];
    let mut visited = std::collections::HashSet::new();

    // Extended recipe database including green science components
    while let Some((item, rate)) = queue.pop() {
        if visited.contains(&item) {
            continue;
        }
        visited.insert(item.clone());

        if let Some(recipe_info) = get_recipe_info_extended(&item) {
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
        target_item: "logistic-science-pack".to_string(),
        target_rate,
        steps,
        total_buildings_needed: total_buildings,
    }
}

/// Extended recipe database that includes green science and its full chain
fn get_recipe_info_extended(item: &str) -> Option<RecipeData> {
    match item {
        "logistic-science-pack" => Some(RecipeData {
            recipe_name: "logistic-science-pack".to_string(),
            machine_type: "assembling-machine-1".to_string(),
            machine_speed: 0.5,
            craft_time: 6.0,
            output_count: 1,
            ingredients: vec![
                ("transport-belt".to_string(), 1),
                ("inserter".to_string(), 1),
            ],
        }),
        "transport-belt" => Some(RecipeData {
            recipe_name: "transport-belt".to_string(),
            machine_type: "assembling-machine-1".to_string(),
            machine_speed: 0.5,
            craft_time: 0.5,
            output_count: 2,
            ingredients: vec![
                ("iron-plate".to_string(), 1),
                ("iron-gear-wheel".to_string(), 1),
            ],
        }),
        "inserter" => Some(RecipeData {
            recipe_name: "inserter".to_string(),
            machine_type: "assembling-machine-1".to_string(),
            machine_speed: 0.5,
            craft_time: 0.5,
            output_count: 1,
            ingredients: vec![
                ("iron-plate".to_string(), 1),
                ("iron-gear-wheel".to_string(), 1),
                ("electronic-circuit".to_string(), 1),
            ],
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
        // Fallback to standard recipes
        _ => get_recipe_info(item),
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

    // Phase 4 tests

    #[test]
    fn test_belt_plan_horizontal() {
        let plan = plan_belt_route(0.0, 0.0, 5.0, 0.0, "transport-belt");
        assert_eq!(plan.belt_type, "transport-belt");
        assert!(plan.total_belts > 0);
        assert_eq!(plan.estimated_throughput, 15.0);
        // All segments should face east
        for seg in &plan.segments {
            assert_eq!(seg.direction, "east");
        }
    }

    #[test]
    fn test_belt_plan_l_shaped() {
        let plan = plan_belt_route(0.0, 0.0, 5.0, 5.0, "transport-belt");
        assert!(plan.total_belts > 0);
        // Should have both horizontal and vertical segments
        let directions: Vec<&str> = plan.segments.iter().map(|s| s.direction.as_str()).collect();
        assert!(directions.contains(&"east") || directions.contains(&"west"));
        assert!(directions.contains(&"south") || directions.contains(&"north"));
    }

    #[test]
    fn test_inserter_placement() {
        let placement = plan_inserter_placement(0.0, 0.0, 2.0, 0.0, "inserter");
        assert!(placement.is_some());
        let p = placement.unwrap();
        assert_eq!(p.direction, "east");
        assert_eq!(p.position, (1.0, 0.0));
    }

    #[test]
    fn test_inserter_placement_too_far() {
        let placement = plan_inserter_placement(0.0, 0.0, 100.0, 0.0, "inserter");
        assert!(placement.is_none());
    }

    #[test]
    fn test_inserter_throughput() {
        assert!(inserter_throughput("inserter") > 0.0);
        assert!(inserter_throughput("fast-inserter") > inserter_throughput("inserter"));
    }

    #[test]
    fn test_bottleneck_resolution_no_fuel() {
        let bottleneck = Bottleneck {
            entity_id: 123,
            building_type: "furnace".to_string(),
            recipe: Some("iron-plate".to_string()),
            position: (100.0, 50.0),
            zone: Some("Smelting".to_string()),
            issue: "no-fuel".to_string(),
            efficiency: 0.0,
            recommendation: String::new(),
        };
        let resolution = resolve_bottleneck(&bottleneck);
        assert!(!resolution.resolution_actions.is_empty());
        assert_eq!(resolution.resolution_actions[0].tool, "insert_item");
    }

    #[test]
    fn test_bottleneck_resolution_output_full() {
        let bottleneck = Bottleneck {
            entity_id: 456,
            building_type: "assembling-machine".to_string(),
            recipe: Some("iron-gear-wheel".to_string()),
            position: (110.0, 55.0),
            zone: None,
            issue: "output-full".to_string(),
            efficiency: 0.3,
            recommendation: String::new(),
        };
        let resolution = resolve_bottleneck(&bottleneck);
        assert!(resolution.resolution_actions.len() >= 2);
    }

    #[test]
    fn test_multi_zone_plan_green_science() {
        let plan = plan_multi_zone_production("logistic-science-pack");
        assert!(plan.total_zones > 0);
        assert!(!plan.zones_needed.is_empty());
        // Should have dependencies between zones
        assert!(!plan.dependencies.is_empty());
    }

    #[test]
    fn test_multi_zone_plan_iron_plate() {
        let plan = plan_multi_zone_production("iron-plate");
        assert!(plan.total_zones >= 1); // At least smelting zone
    }

    #[test]
    fn test_research_recommendations() {
        let recs = recommend_research_for_goal("green-science");
        assert!(!recs.is_empty());
        assert_eq!(recs[0].technology, "automation");
    }

    #[test]
    fn test_green_science_plan() {
        let plan = plan_green_science_production(0.5);
        assert!(!plan.steps.is_empty());
        assert!(plan.total_buildings_needed > 0);
        // Should include logistic-science-pack, transport-belt, inserter, electronic-circuit, etc.
        let items: Vec<&str> = plan.steps.iter().map(|s| s.item.as_str()).collect();
        assert!(items.contains(&"logistic-science-pack"));
    }
}
