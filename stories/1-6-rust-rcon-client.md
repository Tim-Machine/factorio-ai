# Story 1-6: Rust RCON Client

## Overview
Implement RCON protocol client in Rust to communicate with Factorio's remote console.

**Phase**: 1 - Foundation
**Estimated Effort**: 4-6 hours
**Depends On**: 1-1 (Project Setup), 1-4 (HTTP API)
**Blocks**: 1-5 (get_player_info), all tool calls

---

## Description

Create a Rust client that can connect to Factorio's RCON (Remote Console) interface and execute Lua commands remotely. This enables the Rust agent server to call the mod's remote interface and receive responses.

### Why This Matters
- Critical communication bridge
- All tool calls will use this
- Must be reliable and fast
- Handles network errors gracefully

---

## Tasks

- [ ] Research RCON protocol specification
- [ ] Implement RCON packet encoding/decoding
- [ ] Create RCON client struct
- [ ] Implement connect with authentication
- [ ] Implement command execution
- [ ] Add response parsing
- [ ] Add connection pooling (optional)
- [ ] Add retry logic
- [ ] Test with Factorio server
- [ ] Create integration tests

---

## Acceptance Criteria

### Must Have
- ✅ Connects to Factorio RCON server
- ✅ Authenticates successfully
- ✅ Can execute Lua commands
- ✅ Receives and parses responses
- ✅ Can call remote interface (`remote.call`)
- ✅ Returns structured data (JSON parsed)
- ✅ Handles connection failures gracefully
- ✅ Handles authentication failures

### Should Have
- ✅ Automatic reconnection on disconnect
- ✅ Connection timeout handling
- ✅ Keep-alive mechanism
- ✅ Thread-safe (can call from multiple tasks)

### Nice to Have
- ✅ Connection pooling
- ✅ Request queueing
- ✅ Metrics (request count, latency)

---

## Success Criteria

**Functional**:
- Successfully connects to RCON
- Can execute remote.call commands
- Parses JSON responses correctly
- Reconnects after connection loss

**Quality**:
- Error messages are descriptive
- Logs connection events
- Handles edge cases (timeout, invalid JSON)

**Performance**:
- < 10ms overhead per request
- Can handle 10+ requests/second
- Connection reuse (not recreated each request)

---

## Implementation Guide

### RCON Protocol

Factorio RCON uses a simple packet-based protocol:

**Packet Structure**:
```
[4 bytes] - Length (int32, little-endian)
[4 bytes] - Request ID (int32)
[4 bytes] - Type (int32)
[N bytes] - Body (null-terminated string)
[1 byte]  - Null terminator
```

**Packet Types**:
- 0: Response
- 2: Command (execute Lua)
- 3: Auth

### Rust Implementation

`src/mod_client/rcon.rs`:
```rust
use anyhow::{Result, Context, bail};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;
use tracing::{debug, info, warn};
use std::sync::Arc;
use tokio::sync::Mutex;

const PACKET_TYPE_AUTH: i32 = 3;
const PACKET_TYPE_COMMAND: i32 = 2;
const PACKET_TYPE_RESPONSE: i32 = 0;

pub struct RconClient {
    stream: Arc<Mutex<TcpStream>>,
    request_id: Arc<Mutex<i32>>,
}

impl RconClient {
    pub async fn connect(host: &str, port: u16, password: &str) -> Result<Self> {
        info!("Connecting to RCON at {}:{}", host, port);

        let stream = TcpStream::connect((host, port))
            .await
            .context("Failed to connect to RCON")?;

        let mut client = Self {
            stream: Arc::new(Mutex::new(stream)),
            request_id: Arc::new(Mutex::new(1)),
        };

        // Authenticate
        client.authenticate(password).await?;

        info!("RCON authentication successful");

        Ok(client)
    }

    async fn authenticate(&mut self, password: &str) -> Result<()> {
        debug!("Authenticating...");

        let response = self
            .send_packet(PACKET_TYPE_AUTH, password)
            .await?;

        if response.request_id == -1 {
            bail!("Authentication failed: invalid password");
        }

        Ok(())
    }

    pub async fn execute(&self, command: &str) -> Result<String> {
        debug!("Executing command: {}", command);

        let response = self
            .send_packet(PACKET_TYPE_COMMAND, command)
            .await?;

        Ok(response.body)
    }

    pub async fn call_remote(&self, interface: &str, function: &str, args: &str) -> Result<String> {
        let command = format!(
            r#"rcon.print(remote.call("{}", "{}", {}))"#,
            interface, function, args
        );

        self.execute(&command).await
    }

    async fn send_packet(&self, packet_type: i32, body: &str) -> Result<RconPacket> {
        let mut stream = self.stream.lock().await;
        let mut request_id = self.request_id.lock().await;

        *request_id += 1;
        let id = *request_id;

        // Build packet
        let body_bytes = body.as_bytes();
        let packet_size = 10 + body_bytes.len(); // 4+4+N+1+1

        let mut packet = Vec::new();
        packet.extend_from_slice(&(packet_size as i32).to_le_bytes());
        packet.extend_from_slice(&id.to_le_bytes());
        packet.extend_from_slice(&packet_type.to_le_bytes());
        packet.extend_from_slice(body_bytes);
        packet.push(0); // Null terminator

        // Send packet
        stream.write_all(&packet)
            .await
            .context("Failed to send RCON packet")?;

        // Read response
        let response = read_packet(&mut *stream)
            .await
            .context("Failed to read RCON response")?;

        Ok(response)
    }
}

async fn read_packet(stream: &mut TcpStream) -> Result<RconPacket> {
    // Read packet length
    let mut length_bytes = [0u8; 4];
    stream.read_exact(&mut length_bytes).await?;
    let length = i32::from_le_bytes(length_bytes);

    // Read packet data
    let mut packet_data = vec![0u8; length as usize];
    stream.read_exact(&mut packet_data).await?;

    // Parse packet
    let request_id = i32::from_le_bytes([
        packet_data[0],
        packet_data[1],
        packet_data[2],
        packet_data[3],
    ]);

    let packet_type = i32::from_le_bytes([
        packet_data[4],
        packet_data[5],
        packet_data[6],
        packet_data[7],
    ]);

    // Body is everything after header until null terminator
    let body_end = packet_data.iter().position(|&b| b == 0).unwrap_or(packet_data.len());
    let body = String::from_utf8_lossy(&packet_data[8..body_end]).to_string();

    Ok(RconPacket {
        request_id,
        packet_type,
        body,
    })
}

#[derive(Debug)]
struct RconPacket {
    request_id: i32,
    packet_type: i32,
    body: String,
}
```

### ModClient Integration

`src/mod_client/mod.rs`:
```rust
use anyhow::Result;
use serde_json::Value;

mod rcon;
pub mod query;

pub use query::PlayerInfo;

pub struct ModClient {
    rcon: rcon::RconClient,
}

impl ModClient {
    pub async fn connect(rcon_host: &str, rcon_port: u16, rcon_password: &str) -> Result<Self> {
        let rcon = rcon::RconClient::connect(rcon_host, rcon_port, rcon_password).await?;

        Ok(Self { rcon })
    }

    pub async fn query(&self, tool_name: &str, params: Value) -> Result<Value> {
        let params_json = serde_json::to_string(&params)?;

        let request = serde_json::json!({
            "endpoint": format!("query/{}", tool_name),
            "params": params
        });

        let request_json = serde_json::to_string(&request)?;

        // Call via RCON
        let response_str = self.rcon
            .call_remote("ai_agent", "execute", &request_json)
            .await?;

        // Parse JSON response
        let response: Value = serde_json::from_str(&response_str)?;

        // Check success
        if let Some(false) = response.get("success").and_then(|v| v.as_bool()) {
            let error = response.get("error")
                .and_then(|v| v.as_str())
                .unwrap_or("Unknown error");

            bail!("Tool call failed: {}", error);
        }

        // Extract result field
        let result = response.get("result")
            .ok_or_else(|| anyhow!("Response missing result field"))?
            .clone();

        Ok(result)
    }

    pub async fn health_check(&self) -> Result<Value> {
        let response_str = self.rcon
            .call_remote("ai_agent", "health", "")
            .await?;

        let response: Value = serde_json::from_str(&response_str)?;
        Ok(response)
    }
}
```

---

## Testing

### Manual Test

```bash
# 1. Start Factorio with RCON enabled
factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio

# 2. Run test program
cargo run --bin test-rcon

# Expected: Connects, authenticates, executes command
# ✅ PASS: RCON connection works

# 3. Test health check
cargo test test_health_check

# Expected: Returns health status JSON
# ✅ PASS: Can call remote interface

# 4. Test get_player_info via RCON
cargo test test_get_player_info

# Expected: Returns player info with position, inventory, etc.
# ✅ PASS: Complete tool call works
```

### Test Binary

Create `src/bin/test-rcon.rs`:
```rust
use anyhow::Result;
use factorio_agent::mod_client::ModClient;

#[tokio::main]
async fn main() -> Result<()> {
    dotenv::dotenv().ok();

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
```

---

## Definition of Done

- [ ] RCON client implemented
- [ ] Packet encoding/decoding works
- [ ] Authentication works
- [ ] Can execute Lua commands
- [ ] Can call remote interface
- [ ] Can parse JSON responses
- [ ] Error handling for connection failures
- [ ] Error handling for authentication failures
- [ ] Integration with ModClient
- [ ] Test binary works
- [ ] Integration tests pass
- [ ] Connection can be reused (not created per request)

---

## Notes

### RCON Protocol Details
- Port: 27015 (default, configurable)
- Password: Set via --rcon-password flag
- Protocol: Custom binary protocol
- Documentation: https://developer.valvesoftware.com/wiki/Source_RCON_Protocol

### Alternative Approaches
If RCON proves too complex:
1. **File-based IPC**: Write request files, mod writes response files
2. **HTTP proxy**: External process that translates HTTP → RCON
3. **WebSocket**: If we can add WebSocket library to mod

### Performance Notes
- RCON has minimal overhead (< 5ms)
- Connection should be reused (not created per request)
- Consider connection pooling for parallel requests

---

## References
- `ARCHITECTURE.md` - Communication architecture
- `.claude-rust.md` - Async patterns, error handling
- RCON spec: https://developer.valvesoftware.com/wiki/Source_RCON_Protocol
- Example implementation: https://github.com/panicbit/rust-rcon
