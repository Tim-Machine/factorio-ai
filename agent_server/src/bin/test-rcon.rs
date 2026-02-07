use anyhow::Result;
use factorio_agent::Config;
use factorio_agent::mod_client::ModClient;

#[tokio::main]
async fn main() -> Result<()> {
    // Load .env for config
    if dotenv::dotenv().is_err() {
        let manifest_dir = std::path::PathBuf::from(env!("CARGO_MANIFEST_DIR"));
        let env_path = manifest_dir.join(".env");
        if env_path.exists() {
            dotenv::from_path(&env_path).ok();
        }
    }
    tracing_subscriber::fmt::init();

    let config = Config::from_env()?;

    println!("Testing RCON connection to {}:{}...", config.mod_rcon_host, config.mod_rcon_port);

    let client = ModClient::connect_with_timeout(
        &config.mod_rcon_host,
        config.mod_rcon_port,
        &config.mod_rcon_password,
        config.mod_api_timeout,
    ).await?;
    println!("✅ Connected and authenticated");

    let health = client.health_check().await?;
    println!("✅ Health check: {:?}", health);

    let player_info = client.get_player_info().await?;
    println!("✅ Player info: {:?}", player_info);

    println!("\n🎉 All tests passed!");

    Ok(())
}
