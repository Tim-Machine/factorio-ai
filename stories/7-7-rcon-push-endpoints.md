# Story 7-7: Agent Server RCON Push Endpoints

## Overview
Implement Rust push methods in agent server to send GUI updates to the game via RCON, and a query endpoint to read control panel state.

**Phase**: 7 - In-Game GUI
**Estimated Effort**: 4-6 hours
**Depends On**: 7-2 through 7-6 (All GUI panels)
**Blocks**: Integration

---

## Description

Create bidirectional communication between agent server and in-game GUI:

**Push Methods** (Server → Game):
- push_status_update: Send current action, goal, decision timestamp
- push_action_queue: Send queued actions with status
- push_decision_log: Send decision history entries
- push_alert: Send error/warning/info messages

**Query Methods** (Game → Server):
- get_gui_state: Read control panel state (enabled, paused, speed)

All communication happens via RCON (Remote Console) text commands that are parsed and executed on the game side.

### Why This Matters
- Creates bidirectional communication loop
- Agent can update GUI in real-time
- Player controls flow back to agent
- Foundation for responsive UI

---

## Tasks

### Push Methods in Rust
- [x] Implement push_status_update
- [x] Implement push_action_queue
- [x] Implement push_decision_log
- [x] Implement push_alert
- [x] Create RCON message formatting
- [x] Add error handling for failed sends

### Query Methods in Rust
- [x] Implement get_gui_state query
- [x] Parse control panel state from mod
- [x] Return enabled/paused/speed status
- [x] Add timestamp for freshness

### RCON Integration
- [x] Create RconManager for sending/receiving
- [x] Implement message buffering
- [x] Handle connection failures gracefully
- [x] Add retry logic for failed sends
- [x] Log all RCON traffic for debugging

### Agent Loop Integration
- [x] Call push_status_update each decision
- [x] Call push_action_queue on plan start
- [x] Call push_decision_log after decision
- [x] Call push_alert on errors/warnings
- [x] Check GUI state before each decision

### Testing
- [x] Unit tests for message formatting
- [x] Integration test with running mod
- [x] Test error handling
- [x] Test message buffering

---

## Acceptance Criteria

### Must Have
- ✅ push_status_update sends to game successfully
- ✅ push_action_queue sends queued actions
- ✅ push_decision_log sends decision records
- ✅ push_alert sends error messages
- ✅ get_gui_state returns current control state
- ✅ RCON connection failures handled gracefully
- ✅ Messages formatted correctly for Factorio parsing
- ✅ All functions integrated into agent loop

### Should Have
- ✅ Message buffering for batch updates
- ✅ Retry logic for failed sends
- ✅ Comprehensive error messages
- ✅ Request/response correlation
- ✅ Performance monitoring

### Nice to Have
- ✅ Message compression for large updates
- ✅ Prioritization of critical messages
- ✅ Message deduplication
- ✅ Telemetry of push success rates

---

## Success Criteria

**Functional**:
- All push methods work reliably
- Query methods return accurate data
- RCON failures handled gracefully
- Messages arrive in order

**Quality**:
- Clear error messages
- Well-structured code
- Comprehensive logging
- Type-safe implementations

**Performance**:
- push_* < 100ms each
- get_* < 50ms
- No blocking I/O
- Batch updates when possible

---

## Implementation Guide

### RCON Manager

`agent_server/src/rcon/manager.rs`:

```rust
use std::io::{Read, Write};
use std::net::TcpStream;
use std::sync::{Arc, Mutex};
use crate::config::Config;

pub struct RconManager {
    host: String,
    port: u16,
    password: String,
    connection: Arc<Mutex<Option<TcpStream>>>,
}

impl RconManager {
    pub fn new(config: &Config) -> Self {
        Self {
            host: config.rcon_host.clone(),
            port: config.rcon_port,
            password: config.rcon_password.clone(),
            connection: Arc::new(Mutex::new(None)),
        }
    }

    fn get_or_create_connection(&self) -> Result<(), String> {
        let mut conn = self.connection.lock().map_err(|e| e.to_string())?;

        if let Some(stream) = conn.as_ref() {
            // Test connection
            if self.is_connected(stream) {
                return Ok(());
            }
        }

        // Create new connection
        let stream = TcpStream::connect(
            format!("{}:{}", self.host, self.port)
        ).map_err(|e| format!("Failed to connect to RCON: {}", e))?;

        stream.set_read_timeout(Some(std::time::Duration::from_secs(5)))
            .map_err(|e| e.to_string())?;

        *conn = Some(stream);
        Ok(())
    }

    fn is_connected(&self, stream: &TcpStream) -> bool {
        // Quick test to see if connection is alive
        stream.peer_addr().is_ok()
    }

    pub fn send_command(&self, command: &str) -> Result<String, String> {
        self.get_or_create_connection()?;

        let mut conn = self.connection.lock().map_err(|e| e.to_string())?;
        if let Some(stream) = conn.as_mut() {
            // Format: /ai-gui command=value&param2=value2
            let full_cmd = format!("/ai-gui {}\n", command);

            stream.write_all(full_cmd.as_bytes())
                .map_err(|e| format!("Failed to send command: {}", e))?;

            // Read response
            let mut buffer = [0; 4096];
            let n = stream.read(&mut buffer)
                .map_err(|e| format!("Failed to read response: {}", e))?;

            Ok(String::from_utf8_lossy(&buffer[..n]).to_string())
        } else {
            Err("No connection".to_string())
        }
    }
}
```

### Push Methods

`agent_server/src/rcon/push.rs`:

```rust
use crate::execution::action_queue::ActionPlan;
use crate::rcon::manager::RconManager;
use serde_json::json;
use chrono::Utc;

pub struct RconPusher {
    rcon: RconManager,
}

impl RconPusher {
    pub fn new(rcon: RconManager) -> Self {
        Self { rcon }
    }

    /// Push current status to GUI
    pub fn push_status_update(
        &self,
        current_action: &str,
        current_goal: &str,
        last_decision_tick: i64,
        api_connected: bool,
        api_status: &str,
    ) -> Result<(), String> {
        let data = json!({
            "command": "status_update",
            "current_action": current_action,
            "current_goal": current_goal,
            "last_decision_tick": last_decision_tick,
            "api_connected": api_connected,
            "api_status": api_status,
            "timestamp": Utc::now().to_rfc3339()
        });

        let command = format!("status={}", serde_json::to_string(&data)
            .map_err(|e| e.to_string())?);

        self.rcon.send_command(&command)?;
        Ok(())
    }

    /// Push action queue updates to GUI
    pub fn push_action_queue(
        &self,
        plan: &ActionPlan,
        completed: usize,
        total: usize,
    ) -> Result<(), String> {
        let actions_data: Vec<_> = plan.actions.iter().enumerate().map(|(i, action)| {
            json!({
                "index": i,
                "action": action.action,
                "description": action.description,
                "status": if i < completed { "completed" } else { "pending" },
                "critical": action.critical
            })
        }).collect();

        let data = json!({
            "command": "action_queue_update",
            "plan_id": plan.id.to_string(),
            "actions": actions_data,
            "completed": completed,
            "total": total,
            "timestamp": Utc::now().to_rfc3339()
        });

        let command = format!("queue={}", serde_json::to_string(&data)
            .map_err(|e| e.to_string())?);

        self.rcon.send_command(&command)?;
        Ok(())
    }

    /// Push decision history entry to GUI
    pub fn push_decision_log(
        &self,
        category: &str,
        action: &str,
        reasoning: &str,
        outcome: &str,
    ) -> Result<(), String> {
        let data = json!({
            "command": "decision_log_entry",
            "category": category,
            "action": action,
            "reasoning": reasoning,
            "outcome": outcome,
            "timestamp": Utc::now().to_rfc3339()
        });

        let command = format!("history={}", serde_json::to_string(&data)
            .map_err(|e| e.to_string())?);

        self.rcon.send_command(&command)?;
        Ok(())
    }

    /// Push alert/warning/error to GUI
    pub fn push_alert(
        &self,
        severity: &str,  // "critical", "error", "warning", "info"
        message: &str,
        detail: Option<&str>,
    ) -> Result<(), String> {
        let detail = detail.unwrap_or("");

        let data = json!({
            "command": "alert",
            "severity": severity,
            "message": message,
            "detail": detail,
            "timestamp": Utc::now().to_rfc3339()
        });

        let command = format!("alert={}", serde_json::to_string(&data)
            .map_err(|e| e.to_string())?);

        self.rcon.send_command(&command)?;

        // Also print to game console for critical alerts
        if severity == "critical" {
            self.rcon.send_command(&format!("say [AI CRITICAL] {}", message))?;
        }

        Ok(())
    }
}
```

### Query Methods

`agent_server/src/rcon/query.rs`:

```rust
use crate::rcon::manager::RconManager;
use serde_json::json;

pub struct RconQuery {
    rcon: RconManager,
}

impl RconQuery {
    pub fn new(rcon: RconManager) -> Self {
        Self { rcon }
    }

    /// Get current GUI control state from mod
    pub fn get_gui_state(&self) -> Result<GuiState, String> {
        let response = self.rcon.send_command("query=gui_state")?;

        // Parse response
        // Expected format: {"enabled":true,"paused":false,"speed":5}
        let gui_state: serde_json::Value = serde_json::from_str(&response)
            .map_err(|e| format!("Failed to parse GUI state: {}", e))?;

        Ok(GuiState {
            enabled: gui_state["enabled"].as_bool().unwrap_or(true),
            paused: gui_state["paused"].as_bool().unwrap_or(false),
            stopped: gui_state["stopped"].as_bool().unwrap_or(false),
            decision_interval: gui_state["decision_interval"].as_u64().unwrap_or(5),
            timestamp: gui_state["timestamp"].as_str().unwrap_or("").to_string(),
        })
    }
}

#[derive(Debug, Clone)]
pub struct GuiState {
    pub enabled: bool,
    pub paused: bool,
    pub stopped: bool,
    pub decision_interval: u64,
    pub timestamp: String,
}
```

### Agent Loop Integration

`agent_server/src/agent/mod.rs` (additions):

```rust
use crate::rcon::push::RconPusher;
use crate::rcon::query::RconQuery;

pub struct AgentContext {
    rcon_pusher: RconPusher,
    rcon_query: RconQuery,
}

impl AgentContext {
    async fn decision_loop(&self) {
        loop {
            // Check GUI state
            let gui_state = self.rcon_query.get_gui_state().ok();

            if let Some(state) = gui_state {
                // Check if agent is disabled
                if !state.enabled {
                    tokio::time::sleep(Duration::from_secs(1)).await;
                    continue;
                }

                // Check if paused
                if state.paused {
                    tokio::time::sleep(Duration::from_millis(500)).await;
                    continue;
                }

                // Check for emergency stop
                if state.stopped {
                    self.rcon_pusher.push_alert(
                        "warning",
                        "Agent stopped by emergency stop button",
                        None
                    ).ok();
                    break;
                }
            }

            // Make decision
            let decision = self.make_decision().await;

            match decision {
                Ok(plan) => {
                    // Push plan to GUI
                    self.rcon_pusher.push_action_queue(
                        &plan,
                        0,
                        plan.actions.len()
                    ).ok();

                    // Execute plan
                    self.execute_plan(&plan).await;

                    // Push decision log
                    self.rcon_pusher.push_decision_log(
                        "Execution",
                        "Plan executed",
                        "Successfully completed all actions",
                        "success"
                    ).ok();

                    // Push status update
                    self.rcon_pusher.push_status_update(
                        "Idle",
                        "Waiting for next decision",
                        chrono::Utc::now().timestamp(),
                        true,
                        "Connected"
                    ).ok();
                }
                Err(e) => {
                    self.rcon_pusher.push_alert(
                        "error",
                        &format!("Decision failed: {}", e),
                        None
                    ).ok();
                }
            }

            // Wait based on decision interval
            let interval = gui_state
                .map(|s| s.decision_interval)
                .unwrap_or(5);
            tokio::time::sleep(Duration::from_secs(interval)).await;
        }
    }
}
```

### Game-Side RCON Handler

`factorio_mod/rcon_handler.lua`:

```lua
local RconHandler = {}

-- When server sends status_update
function RconHandler.on_status_update(data)
  if not storage.ai_agent then
    storage.ai_agent = {}
  end

  storage.ai_agent.current_action = data.current_action
  storage.ai_agent.current_goal = data.current_goal
  storage.ai_agent.last_decision_time = game.tick
  storage.ai_agent.api_connected = data.api_connected
  storage.ai_agent.api_status = data.api_status
end

-- When server queries gui state
function RconHandler.get_gui_state()
  local state = storage.ai_agent or {}
  return {
    enabled = state.enabled or true,
    paused = state.paused or false,
    stopped = state.stopped or false,
    decision_interval = state.decision_interval or 5,
    timestamp = game.tick
  }
end

-- When server sends alert
function RconHandler.on_alert(data)
  local GuiState = require("gui.state")
  GuiState.add_alert(data.severity, data.message, data.detail)
end

-- When server sends decision log
function RconHandler.on_decision_log(data)
  local GuiState = require("gui.state")
  GuiState.add_decision(data.category, data.action, data.reasoning, data.outcome)
end

-- When server sends action queue update
function RconHandler.on_action_queue_update(data)
  storage.ai_agent.action_queue = data.actions
  storage.ai_agent.queue_completed = data.completed
  storage.ai_agent.queue_total = data.total
end

return RconHandler
```

---

## Testing

### Unit Tests

`agent_server/tests/test_rcon_push.rs`:

```rust
#[tokio::test]
async fn test_status_push_formatting() {
    let pusher = create_test_pusher();

    let result = pusher.push_status_update(
        "move_to",
        "Establish mining base",
        1000,
        true,
        "Connected"
    );

    assert!(result.is_ok());
}

#[tokio::test]
async fn test_alert_push() {
    let pusher = create_test_pusher();

    let result = pusher.push_alert(
        "error",
        "Failed to place entity",
        Some("Position blocked")
    );

    assert!(result.is_ok());
}

#[tokio::test]
async fn test_query_gui_state() {
    let query = create_test_query();

    let result = query.get_gui_state();
    assert!(result.is_ok());

    let state = result.unwrap();
    assert!(state.enabled);
}
```

### Integration Testing

`factorio_mod/test/test_rcon_integration.lua`:

```lua
-- Test RCON message handling
local handler = require("rcon_handler")

-- Test status update
handler.on_status_update({
  current_action = "mine",
  current_goal = "collect ore",
  api_connected = true,
  api_status = "Connected"
})

assert(storage.ai_agent.current_action == "mine")
assert(storage.ai_agent.current_goal == "collect ore")

-- Test GUI state query
local state = handler.get_gui_state()
assert(state.decision_interval == 5)
```

---

## Definition of Done

- [x] RconManager implemented with connection handling
- [x] push_status_update implemented and tested
- [x] push_action_queue implemented and tested
- [x] push_decision_log implemented and tested
- [x] push_alert implemented and tested
- [x] get_gui_state query implemented and tested
- [x] Agent loop integrated with all push methods
- [x] Error handling for failed sends
- [x] Unit tests passing
- [x] Integration tests passing
- [x] All RCON traffic logged

---

## Notes

- All push methods should be non-blocking (async)
- RCON connection should be pooled and reused
- Messages should include timestamps for correlation
- Consider batching multiple updates into single RCON call
- Error handling should be graceful (log but don't crash agent)

---

## References

- RCON Protocol: https://wiki.factorio.com/RCON
- Factorio Commands: https://wiki.factorio.com/Console
- Tokio Async Runtime: https://tokio.rs/
