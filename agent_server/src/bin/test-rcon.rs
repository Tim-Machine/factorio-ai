use anyhow::Result;
use factorio_agent::mod_client::ModClient;

#[tokio::main]
async fn main() -> Result<()> {
    dotenv::dotenv().ok();
    tracing_subscriber::fmt::init();

    println!("Testing RCON connection...");

    let client = ModClient::connect("localhost", 27015, "factorio").await?;
    println!("✅ Connected and authenticated");

    let health = client.health_check().await?;
    println!("✅ Health check: {:?}", health);

    let player_info = client.get_player_info().await?;
    println!("✅ Player info: {:?}", player_info);

    println!("\n🎉 All tests passed!");

    Ok(())
}
