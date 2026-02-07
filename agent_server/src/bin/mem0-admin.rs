// Dev CLI for managing Mem0 long-term memories.
//
// Usage:
//   cargo run --bin mem0-admin -- list          # List all memories
//   cargo run --bin mem0-admin -- search <query> # Search memories
//   cargo run --bin mem0-admin -- clear          # Delete all memories
//   cargo run --bin mem0-admin -- health         # Check Mem0 health
//   cargo run --bin mem0-admin -- delete <id>    # Delete a single memory

use anyhow::Result;
use factorio_agent::Config;
use factorio_agent::long_term_memory::Mem0Client;
use std::time::Duration;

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

    let config = Config::from_env()?;
    let client = Mem0Client::new(
        &config.mem0_url,
        &config.mem0_agent_id,
        Duration::from_secs(config.mem0_timeout),
        config.mem0_max_tokens,
        config.mem0_search_limit,
    );

    let args: Vec<String> = std::env::args().collect();
    let command = args.get(1).map(|s| s.as_str()).unwrap_or("help");

    match command {
        "health" => {
            println!("Checking Mem0 at {}...", config.mem0_url);
            match client.health_check().await {
                Ok(true) => println!("OK - Mem0 is reachable"),
                Ok(false) => println!("FAIL - Mem0 is not reachable"),
                Err(e) => println!("ERROR - {}", e),
            }
        }

        "list" => {
            println!("Listing all memories for agent '{}'...\n", config.mem0_agent_id);
            let memories = client.list().await?;
            if memories.is_empty() {
                println!("(no memories found)");
            } else {
                println!("{} memories found:\n", memories.len());
                for (i, mem) in memories.iter().enumerate() {
                    println!("  [{}] {}", i + 1, mem.id);
                    println!("      {}", mem.memory);
                    if let Some(meta) = &mem.metadata {
                        if let Some(cat) = meta.get("category").and_then(|v| v.as_str()) {
                            print!("      category: {}", cat);
                        }
                        if let Some(tick) = meta.get("game_tick").and_then(|v| v.as_u64()) {
                            if tick > 0 {
                                print!("  tick: {}", tick);
                            }
                        }
                        if let (Some(px), Some(py)) = (
                            meta.get("position_x").and_then(|v| v.as_f64()),
                            meta.get("position_y").and_then(|v| v.as_f64()),
                        ) {
                            print!("  pos: ({:.0}, {:.0})", px, py);
                        }
                        println!();
                    }
                    if let Some(created) = &mem.created_at {
                        println!("      created: {}", created);
                    }
                    println!();
                }
            }
        }

        "search" => {
            let query = args.get(2).map(|s| s.as_str()).unwrap_or_else(|| {
                eprintln!("Usage: mem0-admin search <query>");
                std::process::exit(1);
            });
            println!("Searching for: '{}'\n", query);
            let memories = client.search(query, client.search_limit()).await?;
            if memories.is_empty() {
                println!("(no matching memories)");
            } else {
                println!("{} results:\n", memories.len());
                for (i, mem) in memories.iter().enumerate() {
                    let score = mem.score.map(|s| format!("{:.3}", s)).unwrap_or_else(|| "?".into());
                    println!("  [{}] (score: {}) {}", i + 1, score, mem.memory);
                    if let Some(meta) = &mem.metadata {
                        if let Some(cat) = meta.get("category").and_then(|v| v.as_str()) {
                            println!("      category: {}", cat);
                        }
                    }
                }
            }
        }

        "clear" => {
            println!("Deleting ALL memories for agent '{}'...", config.mem0_agent_id);
            print!("Are you sure? This cannot be undone. [y/N] ");

            // Read confirmation
            let mut input = String::new();
            std::io::stdin().read_line(&mut input)?;
            if input.trim().to_lowercase() == "y" {
                client.delete_all().await?;
                println!("All memories deleted.");
            } else {
                println!("Aborted.");
            }
        }

        "delete" => {
            let id = args.get(2).map(|s| s.as_str()).unwrap_or_else(|| {
                eprintln!("Usage: mem0-admin delete <memory_id>");
                std::process::exit(1);
            });
            println!("Deleting memory {}...", id);
            client.delete(id).await?;
            println!("Deleted.");
        }

        "help" | _ => {
            println!("Mem0 Admin CLI - Manage long-term memories\n");
            println!("Usage: cargo run --bin mem0-admin -- <command>\n");
            println!("Commands:");
            println!("  health            Check Mem0 server health");
            println!("  list              List all memories");
            println!("  search <query>    Search memories by query");
            println!("  clear             Delete all memories (with confirmation)");
            println!("  delete <id>       Delete a single memory by ID");
            println!("  help              Show this help");
            println!("\nConfig (from .env):");
            println!("  MEM0_URL={}  MEM0_AGENT_ID={}", config.mem0_url, config.mem0_agent_id);
        }
    }

    Ok(())
}
