// Integration tests for RCON client
// These tests require a running Factorio server with RCON enabled
// Run with: cargo test --test rcon_integration -- --ignored

use factorio_agent::mod_client::ModClient;

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_rcon_connection() {
    let result = ModClient::connect("localhost", 27015, "factorio").await;
    assert!(result.is_ok(), "Failed to connect to RCON: {:?}", result.err());
}

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_health_check() {
    let client = ModClient::connect("localhost", 27015, "factorio")
        .await
        .expect("Failed to connect");

    let health = client.health_check().await;
    assert!(health.is_ok(), "Health check failed: {:?}", health.err());

    let health_data = health.unwrap();
    assert!(health_data.get("success").is_some());
}

#[tokio::test]
#[ignore] // Requires running Factorio server
async fn test_get_player_info() {
    let client = ModClient::connect("localhost", 27015, "factorio")
        .await
        .expect("Failed to connect");

    let player_info = client.get_player_info().await;
    assert!(player_info.is_ok(), "get_player_info failed: {:?}", player_info.err());

    let info = player_info.unwrap();
    assert!(info.position.x.is_finite());
    assert!(info.position.y.is_finite());
    assert!(info.health > 0.0);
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
    // Try to connect to a port that's not running
    let result = ModClient::connect("localhost", 27099, "factorio").await;
    assert!(result.is_err(), "Should fail when server is not running");
}
