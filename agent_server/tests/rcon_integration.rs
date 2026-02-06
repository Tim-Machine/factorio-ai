// Integration tests for RCON client and all Phase 2 tools
// These tests require a running Factorio server with RCON enabled and AI mod loaded.
// Run with: cargo test --test rcon_integration -- --ignored

use factorio_agent::mod_client::{
    ModClient,
    MoveToParams, MineEntityParams, PlaceEntityParams, CraftItemParams,
    FindNearestResourceParams, CheckCanPlaceParams,
    ScanAreaParams, ScanFilters, Position,
};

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
