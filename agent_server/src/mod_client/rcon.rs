use anyhow::{Result, Context, bail};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;
use tracing::{debug, info};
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
