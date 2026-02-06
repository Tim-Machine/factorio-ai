# Mod Client - RCON Communication

This module provides the client-side implementation for communicating with the Factorio mod via RCON (Remote Console).

## Architecture

```
Agent Server (Rust)                    Factorio Server
┌──────────────────┐                  ┌─────────────────┐
│                  │                  │                 │
│  ModClient       │  ───RCON───>    │  ai-agent mod   │
│  ├─ rcon.rs      │  TCP 27015      │  remote.call()  │
│  ├─ query.rs     │  <───JSON───    │                 │
│  └─ mod.rs       │                  │                 │
│                  │                  │                 │
└──────────────────┘                  └─────────────────┘
```

## Components

### `rcon.rs` - RCON Protocol Implementation

Low-level RCON client that handles:
- TCP connection to Factorio server
- Binary packet encoding/decoding
- Authentication
- Command execution

**Key types:**
- `RconClient` - Main client struct with connection pooling
- `RconPacket` - Internal packet structure

**Protocol details:**
- Packet format: `[length: i32][id: i32][type: i32][body: string][null: u8]`
- Packet types:
  - `0` - Response
  - `2` - Command (execute Lua)
  - `3` - Auth

### `query.rs` - Data Structures

Type definitions for tool responses:
- `PlayerInfo` - Complete player state
- `Position` - 2D coordinates
- `Inventory` - Player inventory (main + quickbar)
- `InventoryItem` - Item stack
- `CraftingQueueItem` - Crafting queue entry

### `mod.rs` - High-Level Client API

Public API for calling mod tools:
- `ModClient::connect()` - Connect and authenticate
- `query()` - Generic tool call with JSON params
- `health_check()` - Verify mod is running
- `get_player_info()` - Get complete player state

## Usage

### Basic Connection

```rust
use factorio_agent::mod_client::ModClient;

let client = ModClient::connect("localhost", 27015, "factorio").await?;
```

### Health Check

```rust
let health = client.health_check().await?;
println!("Mod status: {:?}", health);
```

### Get Player Info

```rust
let player = client.get_player_info().await?;
println!("Player at ({}, {})", player.position.x, player.position.y);
println!("Health: {}/{}", player.health, player.max_health);
```

### Generic Tool Call

```rust
let params = serde_json::json!({
    "radius": 10
});

let result = client.query("scan_area", params).await?;
```

## Testing

### Unit Tests

```bash
cargo test --lib mod_client
```

### Integration Tests (requires running Factorio server)

```bash
# Start Factorio with RCON enabled
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio

# Run tests
cargo test --test rcon_integration -- --ignored
```

### Manual Test Binary

```bash
cargo run --bin test-rcon
```

## Error Handling

The client handles various error conditions:

- **Connection refused** - Server not running
- **Authentication failed** - Wrong password
- **Timeout** - No response from server
- **Invalid JSON** - Mod returned malformed response
- **Tool error** - Mod returned error response

All errors are propagated as `anyhow::Result` with context.

## Performance

- Connection reuse: Single TCP connection per client instance
- Request overhead: ~5-10ms per request
- Thread-safe: Uses `Arc<Mutex<>>` for shared state
- Async: Built on Tokio for non-blocking I/O

## Configuration

RCON connection is configured via environment variables:

```env
RCON_HOST=localhost
RCON_PORT=27015
RCON_PASSWORD=factorio
```

Or passed directly to `ModClient::connect()`.

## Future Enhancements

- Connection pooling for parallel requests
- Automatic reconnection on disconnect
- Request queueing and batching
- Metrics (latency, request count)
- Keep-alive mechanism
