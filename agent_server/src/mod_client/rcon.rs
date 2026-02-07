use anyhow::{Result, Context, bail};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;
use tracing::{debug, info};
use std::sync::Arc;
use std::time::Duration;
use tokio::sync::Mutex;

const PACKET_TYPE_AUTH: i32 = 3;
const PACKET_TYPE_COMMAND: i32 = 2;
const PACKET_TYPE_RESPONSE: i32 = 0;

/// Timeout for establishing the TCP connection
const CONNECT_TIMEOUT: Duration = Duration::from_secs(10);
/// Timeout for the RCON authentication handshake
const AUTH_TIMEOUT: Duration = Duration::from_secs(10);

pub struct RconClient {
    stream: Arc<Mutex<TcpStream>>,
    request_id: Arc<Mutex<i32>>,
}

impl RconClient {
    pub async fn connect(host: &str, port: u16, password: &str) -> Result<Self> {
        info!("Connecting to RCON at {}:{}", host, port);

        // Connect with timeout to avoid hanging forever
        let stream = tokio::time::timeout(
            CONNECT_TIMEOUT,
            TcpStream::connect((host, port)),
        )
        .await
        .map_err(|_| anyhow::anyhow!(
            "RCON TCP connection timed out after {:?} — is the Factorio server running and RCON enabled on {}:{}?",
            CONNECT_TIMEOUT, host, port
        ))?
        .context("Failed to connect to RCON")?;

        info!("TCP connection established, authenticating...");

        let mut client = Self {
            stream: Arc::new(Mutex::new(stream)),
            request_id: Arc::new(Mutex::new(1)),
        };

        // Authenticate with timeout
        tokio::time::timeout(AUTH_TIMEOUT, client.authenticate(password))
            .await
            .map_err(|_| anyhow::anyhow!(
                "RCON authentication timed out after {:?} — connected to {}:{} but server didn't respond to auth. \
                 Check that the RCON password is correct and no other client is connected.",
                AUTH_TIMEOUT, host, port
            ))??;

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
        // Build the Lua command for remote.call
        // Must use /silent-command prefix so Factorio executes it as Lua code
        // (without the prefix, RCON input is treated as chat text).
        // When args is non-empty, wrap it in Lua long-string syntax [==[...]==]
        // so JSON content (with quotes, braces, etc.) is passed as a string literal.
        // When args is empty, call with no extra arguments.
        let command = if args.is_empty() {
            format!(
                r#"/silent-command rcon.print(remote.call("{}", "{}"))"#,
                interface, function
            )
        } else {
            format!(
                r#"/silent-command rcon.print(remote.call("{}", "{}", [==[{}]==]))"#,
                interface, function, args
            )
        };

        self.execute(&command).await
    }

    async fn send_packet(&self, packet_type: i32, body: &str) -> Result<RconPacket> {
        let mut stream = self.stream.lock().await;
        let mut request_id = self.request_id.lock().await;

        *request_id += 1;
        let id = *request_id;

        // Build packet per Source RCON protocol:
        // Packet: [size:4][id:4][type:4][body:N][null:1][null:1]
        // Size field = id(4) + type(4) + body(N) + null(1) + null(1) = 10 + N
        let body_bytes = body.as_bytes();
        let packet_size = 10 + body_bytes.len(); // 4(id)+4(type)+N(body)+1(null)+1(null)

        let mut packet = Vec::new();
        packet.extend_from_slice(&(packet_size as i32).to_le_bytes());
        packet.extend_from_slice(&id.to_le_bytes());
        packet.extend_from_slice(&packet_type.to_le_bytes());
        packet.extend_from_slice(body_bytes);
        packet.push(0); // Body null terminator
        packet.push(0); // Packet null terminator

        // Send packet
        stream.write_all(&packet)
            .await
            .context("Failed to send RCON packet")?;

        // Read response
        let response = read_packet(&mut *stream)
            .await
            .context("Failed to read RCON response")?;

        // Validate response type
        let expected_type = if packet_type == PACKET_TYPE_AUTH {
            PACKET_TYPE_COMMAND // Auth responses use command type
        } else {
            PACKET_TYPE_RESPONSE
        };
        if response.packet_type != expected_type && response.packet_type != PACKET_TYPE_COMMAND {
            debug!("Unexpected RCON response type: {} (expected {})",
                response.packet_type, expected_type);
        }

        Ok(response)
    }
}

async fn read_packet(stream: &mut TcpStream) -> Result<RconPacket> {
    // Read packet length (4 bytes, little-endian)
    let mut length_bytes = [0u8; 4];
    stream.read_exact(&mut length_bytes).await?;
    let length = i32::from_le_bytes(length_bytes);

    if length < 10 {
        bail!("RCON packet too small: size={} (minimum 10)", length);
    }

    // Read packet data: id(4) + type(4) + body(N) + null(1) + null(1)
    let mut packet_data = vec![0u8; length as usize];
    stream.read_exact(&mut packet_data).await?;

    // Parse header fields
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

    // Body starts after the 8-byte header (id + type)
    // Search for null terminator only within the body portion
    let body_start = 8;
    let body_end = packet_data[body_start..]
        .iter()
        .position(|&b| b == 0)
        .map(|pos| body_start + pos)
        .unwrap_or(packet_data.len());
    let body = String::from_utf8_lossy(&packet_data[body_start..body_end]).to_string();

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
