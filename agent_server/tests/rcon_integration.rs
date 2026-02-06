// Integration tests for RCON client and all Phase 2+3 tools
// These tests require a running Factorio server with RCON enabled and AI mod loaded.
// Run with: cargo test --test rcon_integration -- --ignored

use factorio_agent::mod_client::{
    ModClient,
    MoveToParams, MineEntityParams, PlaceEntityParams, CraftItemParams,
    FindNearestResourceParams, CheckCanPlaceParams,
    ScanAreaParams, ScanFilters, Position,
    InsertItemParams, TakeItemParams, GetInventoryParams, GetProductionStatsParams,
    SetRecipeParams, RotateEntityParams, StartResearchParams,
};
use factorio_agent::mod_client::query::InventoryItem;

// ============================================================================
// Helper: connect to running Factorio
// ============================================================================

async fn connect() -> ModClient {
    ModClient::connect("localhost", 27015, "factorio")
        .await
        .expect("Failed to connect to RCON - is Factorio running?")
}

// ============================================================================
// Phase 1 tests (connection, health, player info)
// ============================================================================

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_rcon_connection() {
    let result = ModClient::connect("localhost", 27015, "factorio").await;
    assert!(result.is_ok(), "Failed to connect to RCON: {:?}", result.err());
}

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_health_check() {
    let client = connect().await;

    let health = client.health_check().await;
    assert!(health.is_ok(), "Health check failed: {:?}", health.err());

    let health_data = health.unwrap();
    assert!(health_data.get("success").is_some());
}

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_get_player_info() {
    let client = connect().await;

    let player_info = client.get_player_info().await;
    assert!(player_info.is_ok(), "get_player_info failed: {:?}", player_info.err());

    let info = player_info.unwrap();
    assert!(info.position.x.is_finite());
    assert!(info.position.y.is_finite());
    assert!(info.health > 0.0);
    assert!(!info.surface.is_empty());
    assert!(info.build_distance > 0.0);
    assert!(info.reach_distance > 0.0);
}

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_invalid_password() {
    let result = ModClient::connect("localhost", 27015, "wrong_password").await;
    assert!(result.is_err(), "Should fail with wrong password");

    if let Err(e) = result {
        let err_msg = e.to_string();
        assert!(err_msg.contains("Authentication failed") || err_msg.contains("invalid password"));
    }
}

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_connection_refused() {
    let result = ModClient::connect("localhost", 27099, "factorio").await;
    assert!(result.is_err(), "Should fail when server is not running");
}

// ============================================================================
// Phase 2 - Story 2-1: scan_area
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_scan_area_default() {
    let client = connect().await;

    let params = ScanAreaParams {
        center: None,
        radius: Some(20.0),
        filters: None,
    };

    let result = client.scan_area(params).await;
    assert!(result.is_ok(), "scan_area failed: {:?}", result.err());

    let scan = result.unwrap();
    assert!(scan.area_scanned.radius > 0.0);
    // We may or may not find entities, but the call should succeed
}

#[tokio::test]
#[ignore]
async fn test_scan_area_with_resource_filter() {
    let client = connect().await;

    let params = ScanAreaParams {
        center: None,
        radius: Some(50.0),
        filters: Some(ScanFilters {
            r#type: Some(vec!["resource".to_string()]),
            name: None,
            force: None,
        }),
    };

    let result = client.scan_area(params).await;
    assert!(result.is_ok(), "scan_area with filter failed: {:?}", result.err());

    let scan = result.unwrap();
    // All entities should be resources
    for entity in &scan.entities {
        assert_eq!(entity.r#type, "resource", "Non-resource entity found with resource filter");
    }
}

// ============================================================================
// Phase 2 - Story 2-3: mine_entity
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_mine_entity_by_position() {
    let client = connect().await;

    // First find a resource to mine
    let scan_params = ScanAreaParams {
        center: None,
        radius: Some(30.0),
        filters: Some(ScanFilters {
            r#type: Some(vec!["resource".to_string()]),
            name: None,
            force: None,
        }),
    };

    let scan = client.scan_area(scan_params).await
        .expect("scan_area failed");

    if scan.entities.is_empty() {
        println!("No resources nearby to mine - skipping test");
        return;
    }

    let target = &scan.entities[0];
    let params = MineEntityParams {
        entity_id: None,
        position: Some(Position {
            x: target.position.x,
            y: target.position.y,
        }),
        count: None,
    };

    let result = client.mine_entity(params).await;
    // May fail if out of reach, but should not panic
    match result {
        Ok(mine_result) => {
            assert!(!mine_result.entity_mined.is_empty());
            assert!(!mine_result.items_received.is_empty());
        }
        Err(e) => {
            let err = e.to_string();
            assert!(
                err.contains("OutOfReach") || err.contains("EntityNotFound"),
                "Unexpected error: {}",
                err
            );
        }
    }
}

// ============================================================================
// Phase 2 - Story 2-4: place_entity
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_place_entity_no_item() {
    let client = connect().await;

    // Try to place something we almost certainly don't have
    let params = PlaceEntityParams {
        name: "nuclear-reactor".to_string(),
        position: Position { x: 5.0, y: 5.0 },
        direction: Some("north".to_string()),
        recipe: None,
    };

    let result = client.place_entity(params).await;
    assert!(result.is_err(), "Should fail when player doesn't have the item");
}

// ============================================================================
// Phase 2 - Story 2-5: craft_item
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_craft_item_missing_recipe() {
    let client = connect().await;

    let params = CraftItemParams {
        recipe: "nonexistent-recipe-xyz".to_string(),
        count: Some(1),
    };

    let result = client.craft_item(params).await;
    assert!(result.is_err(), "Should fail for nonexistent recipe");
}

#[tokio::test]
#[ignore]
async fn test_craft_item_basic() {
    let client = connect().await;

    // Try to craft something simple (wooden chest)
    let params = CraftItemParams {
        recipe: "wooden-chest".to_string(),
        count: Some(1),
    };

    let result = client.craft_item(params).await;
    // This will succeed or fail based on whether player has wood
    match result {
        Ok(craft_result) => {
            assert_eq!(craft_result.recipe, "wooden-chest");
            // can_craft depends on inventory
        }
        Err(e) => {
            let err = e.to_string();
            // Should be a meaningful error about ingredients or recipe
            assert!(
                err.contains("RecipeNotFound") || err.contains("RecipeNotUnlocked") || err.contains("Action failed"),
                "Unexpected error: {}",
                err
            );
        }
    }
}

// ============================================================================
// Phase 2 - Story 2-6: find_nearest_resource
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_find_nearest_resource_iron() {
    let client = connect().await;

    let params = FindNearestResourceParams {
        resource_type: "iron-ore".to_string(),
        origin: None,
        max_distance: Some(200.0),
        min_amount: None,
    };

    let result = client.find_nearest_resource(params).await;
    assert!(result.is_ok(), "find_nearest_resource failed: {:?}", result.err());

    let resource_result = result.unwrap();
    assert_eq!(resource_result.resource_type, "iron-ore");
    // In a new game, iron ore should be nearby
    if resource_result.found {
        let patch = resource_result.patch.unwrap();
        assert!(patch.total_amount > 0);
        assert!(patch.distance >= 0.0);
        assert!(!patch.richness.is_empty());
    }
}

#[tokio::test]
#[ignore]
async fn test_find_nearest_resource_nonexistent() {
    let client = connect().await;

    let params = FindNearestResourceParams {
        resource_type: "uranium-ore".to_string(),
        origin: None,
        max_distance: Some(50.0),  // Very small radius
        min_amount: None,
    };

    let result = client.find_nearest_resource(params).await;
    assert!(result.is_ok());
    // Uranium is usually far from spawn
    // Either found=false or found=true, but call should succeed
}

// ============================================================================
// Phase 2 - Story 2-7: get_recipe
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_get_recipe_iron_gear() {
    let client = connect().await;

    let result = client.get_recipe("iron-gear-wheel").await;
    assert!(result.is_ok(), "get_recipe failed: {:?}", result.err());

    let recipe = result.unwrap();
    assert_eq!(recipe.name, "iron-gear-wheel");
    assert_eq!(recipe.category, "crafting");
    assert!(!recipe.ingredients.is_empty());
    assert!(!recipe.products.is_empty());
    assert!(recipe.energy_required > 0.0);
}

#[tokio::test]
#[ignore]
async fn test_get_recipe_iron_plate() {
    let client = connect().await;

    let result = client.get_recipe("iron-plate").await;
    assert!(result.is_ok(), "get_recipe for iron-plate failed: {:?}", result.err());

    let recipe = result.unwrap();
    assert_eq!(recipe.name, "iron-plate");
    // Iron plate is a smelting recipe
    assert!(recipe.ingredients.iter().any(|i| i.name == "iron-ore"));
    assert!(recipe.products.iter().any(|p| p.name == "iron-plate"));
}

#[tokio::test]
#[ignore]
async fn test_get_recipe_nonexistent() {
    let client = connect().await;

    let result = client.get_recipe("nonexistent-recipe-xyz").await;
    assert!(result.is_err(), "Should fail for nonexistent recipe");
}

// ============================================================================
// Phase 2 - Story 2-8: check_can_place
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_check_can_place_nearby() {
    let client = connect().await;

    // Get player position first
    let info = client.get_player_info().await.expect("get_player_info failed");

    let params = CheckCanPlaceParams {
        entity_name: "stone-furnace".to_string(),
        position: Position {
            x: info.position.x + 3.0,
            y: info.position.y,
        },
        direction: Some("north".to_string()),
        check_inventory: Some(true),
    };

    let result = client.check_can_place(params).await;
    assert!(result.is_ok(), "check_can_place failed: {:?}", result.err());

    let check = result.unwrap();
    // Position should be in reach
    assert!(check.in_reach);
    // Direction should be set
    assert_eq!(check.direction, "north");
}

#[tokio::test]
#[ignore]
async fn test_check_can_place_far_away() {
    let client = connect().await;

    let params = CheckCanPlaceParams {
        entity_name: "stone-furnace".to_string(),
        position: Position { x: 9999.0, y: 9999.0 },
        direction: None,
        check_inventory: Some(true),
    };

    let result = client.check_can_place(params).await;
    assert!(result.is_ok());

    let check = result.unwrap();
    assert!(!check.in_reach, "Position at 9999,9999 should not be in reach");
}

// ============================================================================
// End-to-end scenario test: Basic exploration
// ============================================================================

#[tokio::test]
#[ignore]
async fn test_scenario_basic_exploration() {
    let client = connect().await;

    // Step 1: Get player info
    let info = client.get_player_info().await
        .expect("Step 1: get_player_info failed");
    println!("Player at ({:.1}, {:.1}), health: {}/{}",
        info.position.x, info.position.y, info.health, info.max_health);

    // Step 2: Scan nearby area
    let scan = client.scan_area(ScanAreaParams {
        center: None,
        radius: Some(30.0),
        filters: None,
    }).await.expect("Step 2: scan_area failed");
    println!("Found {} entities nearby", scan.entities.len());

    // Step 3: Find nearest iron ore
    let iron = client.find_nearest_resource(FindNearestResourceParams {
        resource_type: "iron-ore".to_string(),
        origin: None,
        max_distance: Some(200.0),
        min_amount: None,
    }).await.expect("Step 3: find_nearest_resource failed");

    if iron.found {
        let patch = iron.patch.as_ref().unwrap();
        println!("Found iron ore at ({:.1}, {:.1}), amount: {}, distance: {:.1}",
            patch.center.x, patch.center.y, patch.total_amount, patch.distance);
    } else {
        println!("No iron ore found within 200 tiles");
    }

    // Step 4: Look up iron plate recipe
    let recipe = client.get_recipe("iron-plate").await
        .expect("Step 4: get_recipe failed");
    println!("Iron plate recipe: {} ingredients, {:.1}s crafting time",
        recipe.ingredients.len(), recipe.energy_required);

    println!("\n✅ Basic exploration scenario complete!");
}

// ============================================================================
// Phase 3 Integration Tests
// ============================================================================

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_insert_item() {
    let client = connect().await;

    // First, scan for entities with inventories
    let scan = client.scan_area(ScanAreaParams {
        center: None,
        radius: Some(20.0),
        filters: Some(ScanFilters {
            r#type: Some(vec!["furnace".to_string(), "container".to_string()]),
            name: None,
            force: None,
        }),
    }).await.expect("scan_area failed");

    if scan.entities.is_empty() {
        println!("No furnaces/chests found - skipping insert_item test");
        return;
    }

    let entity = &scan.entities[0];
    let entity_id = entity.id.expect("Entity has no ID");
    println!("Testing insert_item on {} (id: {})", entity.name, entity_id);

    let result = client.insert_item(InsertItemParams {
        entity_id,
        items: vec![InventoryItem { name: "coal".to_string(), count: 1 }],
        inventory_type: Some("fuel".to_string()),
    }).await;

    println!("Insert result: {:?}", result);
    // May fail if player has no coal, that's okay
}

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_take_item() {
    let client = connect().await;

    let scan = client.scan_area(ScanAreaParams {
        center: None,
        radius: Some(20.0),
        filters: Some(ScanFilters {
            r#type: Some(vec!["furnace".to_string(), "container".to_string()]),
            name: None,
            force: None,
        }),
    }).await.expect("scan_area failed");

    if scan.entities.is_empty() {
        println!("No furnaces/chests found - skipping take_item test");
        return;
    }

    let entity = &scan.entities[0];
    let entity_id = entity.id.expect("Entity has no ID");
    println!("Testing take_item from {} (id: {})", entity.name, entity_id);

    let result = client.take_item(TakeItemParams {
        entity_id,
        items: vec![InventoryItem { name: "iron-plate".to_string(), count: 50 }],
        inventory_type: Some("output".to_string()),
    }).await;

    println!("Take result: {:?}", result);
}

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_get_inventory() {
    let client = connect().await;

    let scan = client.scan_area(ScanAreaParams {
        center: None,
        radius: Some(20.0),
        filters: None,
    }).await.expect("scan_area failed");

    // Find first entity with an ID
    let entity = scan.entities.iter().find(|e| e.id.is_some());
    if entity.is_none() {
        println!("No entities with IDs found - skipping get_inventory test");
        return;
    }

    let entity = entity.unwrap();
    let entity_id = entity.id.unwrap();
    println!("Testing get_inventory on {} (id: {})", entity.name, entity_id);

    let result = client.get_inventory(GetInventoryParams {
        entity_id,
    }).await;

    match result {
        Ok(inv) => {
            println!("Entity: {} has {} inventory types", inv.entity_name, inv.inventories.len());
            for (inv_type, slot) in &inv.inventories {
                println!("  {}: {} items, {} empty slots", inv_type, slot.items.len(), slot.empty_slots);
            }
        }
        Err(e) => println!("Get inventory failed (expected for some entity types): {}", e),
    }
}

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_get_production_stats() {
    let client = connect().await;

    let result = client.get_production_stats(GetProductionStatsParams {
        item_name: "iron-plate".to_string(),
    }).await.expect("get_production_stats failed");

    println!("Iron plate production stats:");
    println!("  Production: {} total, {:.2}/s", result.production.total, result.production.rate);
    println!("  Consumption: {} total, {:.2}/s", result.consumption.total, result.consumption.rate);
    println!("  Net rate: {:.2}/s", result.net_rate);
    println!("  Storage: {}", result.current_storage);
    println!("  Trend: {}", result.trend);
}

// ============================================================================
// Production Planning Tests (no server required)
// ============================================================================

#[test]
fn test_production_plan_iron_smelting() {
    let plan = factorio_agent::tools::calculate_production_plan("iron-plate", 1.0);
    println!("Production plan for 1.0 iron-plate/s:");
    for step in &plan.steps {
        println!("  {} x{} {} -> {:.2}/s output",
            step.machines_needed, step.machine_type, step.item, step.output_rate);
    }
    assert!(!plan.steps.is_empty());
    assert!(plan.total_buildings_needed > 0);
}

#[test]
fn test_production_plan_science() {
    let plan = factorio_agent::tools::calculate_production_plan("automation-science-pack", 0.5);
    println!("Production plan for 0.5 automation-science-pack/s:");
    for step in &plan.steps {
        println!("  {} x{} {} -> {:.2}/s output",
            step.machines_needed, step.machine_type, step.item, step.output_rate);
    }
    assert!(plan.steps.len() >= 3); // science + gear + iron plate + ores
}

// ============================================================================
// End-to-End Scenario: Iron Smelting Setup (Story 3-8)
// ============================================================================

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_scenario_iron_smelting() {
    let client = connect().await;
    println!("\n🏭 Starting Iron Smelting Scenario...\n");

    // Step 1: Check player state
    let player = client.get_player_info().await
        .expect("Step 1: get_player_info failed");
    println!("Player at ({:.1}, {:.1})", player.position.x, player.position.y);
    println!("Inventory: {} item types", player.inventory.main.len());

    // Step 2: Find iron ore
    let iron = client.find_nearest_resource(FindNearestResourceParams {
        resource_type: "iron-ore".to_string(),
        origin: None,
        max_distance: Some(200.0),
        min_amount: Some(100),
    }).await.expect("Step 2: find_nearest_resource failed");

    assert!(iron.found, "No iron ore found!");
    let patch = iron.patch.unwrap();
    println!("Found iron ore at ({:.1}, {:.1}), amount: {}",
        patch.center.x, patch.center.y, patch.total_amount);

    // Step 3: Check what we have for smelting
    let recipe = client.get_recipe("iron-plate").await
        .expect("Step 3: get_recipe failed");
    println!("Iron plate recipe: {:?}", recipe.ingredients);

    // Step 4: Check placement near the ore
    let furnace_pos = Position {
        x: patch.center.x + 5.0,
        y: patch.center.y,
    };
    let can_place = client.check_can_place(CheckCanPlaceParams {
        entity_name: "stone-furnace".to_string(),
        position: furnace_pos.clone(),
        direction: None,
        check_inventory: Some(true),
    }).await.expect("Step 4: check_can_place failed");
    println!("Can place furnace: {}, in inventory: {}", can_place.can_place, can_place.in_inventory);

    // Step 5: Get production stats
    let stats = client.get_production_stats(GetProductionStatsParams {
        item_name: "iron-plate".to_string(),
    }).await.expect("Step 5: get_production_stats failed");
    println!("Current iron plate production rate: {:.2}/s, trend: {}",
        stats.production.rate, stats.trend);

    // Step 6: Calculate what we'd need
    let plan = factorio_agent::tools::calculate_production_plan("iron-plate", 1.0);
    println!("To produce 1 iron-plate/s, need {} total buildings:", plan.total_buildings_needed);
    for step in &plan.steps {
        println!("  {} x {}", step.machines_needed, step.machine_type);
    }

    println!("\n✅ Iron smelting scenario complete!");
}

// ============================================================================
// Phase 4 Integration Tests
// ============================================================================

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_set_recipe() {
    let client = connect().await;

    // Find an assembling machine
    let scan = client.scan_area(ScanAreaParams {
        center: None,
        radius: Some(30.0),
        filters: Some(ScanFilters {
            r#type: Some(vec!["assembling-machine".to_string()]),
            name: None,
            force: None,
        }),
    }).await.expect("scan_area failed");

    if scan.entities.is_empty() {
        println!("No assembling machines found - skipping set_recipe test");
        return;
    }

    let entity = &scan.entities[0];
    let entity_id = entity.id.expect("Entity has no ID");
    println!("Setting recipe on assembler {} (id: {})", entity.name, entity_id);

    let result = client.set_recipe(SetRecipeParams {
        entity_id,
        recipe: "iron-gear-wheel".to_string(),
    }).await;

    match result {
        Ok(r) => {
            println!("Set recipe: {} -> {}", r.old_recipe.unwrap_or_default(), r.new_recipe);
            assert_eq!(r.new_recipe, "iron-gear-wheel");
        }
        Err(e) => println!("set_recipe failed (may be expected): {}", e),
    }
}

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_rotate_entity() {
    let client = connect().await;

    let scan = client.scan_area(ScanAreaParams {
        center: None,
        radius: Some(20.0),
        filters: Some(ScanFilters {
            r#type: Some(vec!["inserter".to_string(), "transport-belt".to_string()]),
            name: None,
            force: None,
        }),
    }).await.expect("scan_area failed");

    if scan.entities.is_empty() {
        println!("No rotatable entities found - skipping rotate_entity test");
        return;
    }

    let entity = &scan.entities[0];
    let entity_id = entity.id.expect("Entity has no ID");
    println!("Rotating {} (id: {})", entity.name, entity_id);

    let result = client.rotate_entity(RotateEntityParams {
        entity_id,
        direction: Some("east".to_string()),
        reverse: None,
    }).await;

    match result {
        Ok(r) => println!("Rotated: {} -> {}", r.old_direction, r.new_direction),
        Err(e) => println!("rotate_entity failed (may be expected): {}", e),
    }
}

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_start_research() {
    let client = connect().await;

    let result = client.start_research(StartResearchParams {
        technology: "automation".to_string(),
    }).await;

    match result {
        Ok(r) => {
            println!("Start research: {}, started: {}, already_researched: {}",
                r.technology, r.started, r.already_researched);
        }
        Err(e) => println!("start_research failed: {}", e),
    }
}

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_get_research_status() {
    let client = connect().await;

    let result = client.get_research_status().await;
    assert!(result.is_ok(), "get_research_status failed: {:?}", result.err());

    let status = result.unwrap();
    println!("Research status:");
    if let Some(ref current) = status.current_research {
        println!("  Current: {} ({:.0}% done)", current.name, current.progress * 100.0);
    } else {
        println!("  No active research");
    }
    println!("  Completed: {} technologies", status.completed_research.len());
    println!("  Available: {} technologies", status.available_research.len());
}

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_get_technology_info() {
    let client = connect().await;

    let result = client.get_technology_info("automation").await;
    assert!(result.is_ok(), "get_technology_info failed: {:?}", result.err());

    let tech = result.unwrap();
    println!("Technology: {}", tech.name);
    println!("  Researched: {}", tech.researched);
    println!("  Can research now: {}", tech.can_research_now);
    println!("  Prerequisites: {} items", tech.prerequisites.len());
    println!("  Effects: {} items", tech.effects.len());
}

// ============================================================================
// Phase 4 Production Planning Tests (no server required)
// ============================================================================

#[test]
fn test_green_science_production_plan() {
    let plan = factorio_agent::tools::plan_green_science_production(0.5);
    println!("Green science plan for 0.5/s:");
    for step in &plan.steps {
        println!("  {} x{} {} -> {:.2}/s",
            step.machines_needed, step.machine_type, step.item, step.output_rate);
    }
    assert!(!plan.steps.is_empty());
    assert!(plan.total_buildings_needed > 0);
    // Should include all intermediates
    let items: Vec<&str> = plan.steps.iter().map(|s| s.item.as_str()).collect();
    assert!(items.contains(&"logistic-science-pack"));
    assert!(items.contains(&"transport-belt") || items.contains(&"inserter"));
}

#[test]
fn test_multi_zone_plan() {
    let plan = factorio_agent::tools::plan_multi_zone_production("logistic-science-pack");
    println!("Multi-zone plan for logistic-science-pack:");
    for zone in &plan.zones_needed {
        println!("  Zone: {} ({}) - {} buildings", zone.name, zone.category, zone.buildings.len());
        println!("    Produces: {:?}", zone.produces);
        println!("    Consumes: {:?}", zone.consumes);
    }
    assert!(plan.total_zones > 0);
}

#[test]
fn test_belt_route_planning() {
    let plan = factorio_agent::tools::plan_belt_route(0.0, 0.0, 10.0, 5.0, "transport-belt");
    println!("Belt route: {} segments, throughput: {}/s",
        plan.total_belts, plan.estimated_throughput);
    assert!(plan.total_belts > 0);
    assert_eq!(plan.estimated_throughput, 15.0);
}

#[test]
fn test_inserter_between_buildings() {
    let placement = factorio_agent::tools::plan_inserter_placement(0.0, 0.0, 2.0, 0.0, "inserter");
    assert!(placement.is_some());
    let p = placement.unwrap();
    println!("Inserter at ({:.1}, {:.1}) facing {}", p.position.0, p.position.1, p.direction);
}

#[test]
fn test_research_recommendations() {
    let recs = factorio_agent::tools::recommend_research_for_goal("green-science");
    assert!(!recs.is_empty());
    println!("Research recommendations for green science:");
    for rec in &recs {
        println!("  {} (priority {}) - {}", rec.technology, rec.priority, rec.reason);
    }
}

// ============================================================================
// End-to-End Scenario: Green Science Setup (Story 4-9)
// ============================================================================

#[tokio::test]
#[ignore] // Requires running Factorio
async fn test_scenario_green_science() {
    let client = connect().await;
    println!("\n🔬 Starting Green Science Scenario...\n");

    // Step 1: Check player state
    let player = client.get_player_info().await
        .expect("Step 1: get_player_info failed");
    println!("Player at ({:.1}, {:.1})", player.position.x, player.position.y);

    // Step 2: Check research status
    let research = client.get_research_status().await
        .expect("Step 2: get_research_status failed");
    println!("Completed research: {} technologies", research.completed_research.len());
    println!("Available research: {} technologies", research.available_research.len());

    // Step 3: Get technology info for automation
    let auto_tech = client.get_technology_info("automation").await
        .expect("Step 3: get_technology_info failed");
    println!("Automation tech: researched={}, can_research_now={}", auto_tech.researched, auto_tech.can_research_now);

    // Step 4: Plan green science production
    let green_plan = factorio_agent::tools::plan_green_science_production(0.5);
    println!("\nGreen science plan for 0.5/s needs {} buildings:", green_plan.total_buildings_needed);
    for step in &green_plan.steps {
        println!("  {} x {} ({}) -> {:.2}/s",
            step.machines_needed, step.machine_type, step.item, step.output_rate);
    }

    // Step 5: Plan multi-zone layout
    let zone_plan = factorio_agent::tools::plan_multi_zone_production("logistic-science-pack");
    println!("\nZone layout ({} zones):", zone_plan.total_zones);
    for zone in &zone_plan.zones_needed {
        println!("  {} ({}) - {} buildings", zone.name, zone.category, zone.buildings.len());
    }
    println!("Dependencies:");
    for dep in &zone_plan.dependencies {
        println!("  {} -> {}: {:?}", dep.from_zone, dep.to_zone, dep.items);
    }

    // Step 6: Plan belt routing between zones
    let belt_plan = factorio_agent::tools::plan_belt_route(0.0, 0.0, 10.0, 0.0, "transport-belt");
    println!("\nBelt route: {} belts needed, {:.0} items/s throughput",
        belt_plan.total_belts, belt_plan.estimated_throughput);

    // Step 7: Find resources needed
    let iron = client.find_nearest_resource(FindNearestResourceParams {
        resource_type: "iron-ore".to_string(),
        origin: None,
        max_distance: Some(200.0),
        min_amount: None,
    }).await.expect("Step 7: find_nearest_resource (iron) failed");
    if iron.found {
        let patch = iron.patch.unwrap();
        println!("\nIron ore: ({:.1}, {:.1}), {} amount", patch.center.x, patch.center.y, patch.total_amount);
    }

    let copper = client.find_nearest_resource(FindNearestResourceParams {
        resource_type: "copper-ore".to_string(),
        origin: None,
        max_distance: Some(200.0),
        min_amount: None,
    }).await.expect("Step 7: find_nearest_resource (copper) failed");
    if copper.found {
        let patch = copper.patch.unwrap();
        println!("Copper ore: ({:.1}, {:.1}), {} amount", patch.center.x, patch.center.y, patch.total_amount);
    }

    // Step 8: Research recommendations
    let recs = factorio_agent::tools::recommend_research_for_goal("green-science");
    println!("\nResearch recommendations:");
    for rec in &recs {
        println!("  {} (priority {}) - {}", rec.technology, rec.priority, rec.reason);
    }

    println!("\n✅ Green science scenario complete!");
}
