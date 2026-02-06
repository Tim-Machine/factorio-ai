# Factorio AI Agent Server

Rust-based agent server that orchestrates the AI agent's interaction with Factorio.

## Quick Start

### Prerequisites
- Rust 1.70+ (`rustup` recommended)
- Neo4j 5.0+ running (see `../docker-compose.yml`)
- Factorio with RCON enabled
- Claude API key

### Setup

```bash
# 1. Copy environment template
cp .env.example .env

# 2. Edit .env with your API keys
# - Set CLAUDE_API_KEY
# - Set MOD_RCON_PASSWORD (must match Factorio)
# - Set NEO4J_PASSWORD (must match Neo4j)

# 3. Build project
cargo build

# 4. Run agent
cargo run
```

### Development

```bash
# Run with auto-reload
cargo watch -x run

# Run tests
cargo test

# Run with debug logging
RUST_LOG=debug cargo run

# Format code
cargo fmt

# Lint code
cargo clippy
```

## Architecture

See `../ARCHITECTURE.md` for complete architecture documentation.

**Components**:
- `agent/` - LLM integration and decision loop
- `mod_client/` - RCON client for Factorio communication
- `graph/` - Neo4j operations and schema management
- `memory/` - Memory systems (working, episodic, semantic)
- `tools/` - Tool implementations (graph tools, planning tools)
- `config.rs` - Configuration management

## Configuration

All configuration via `.env` file (see `.env.example`).

**Required**:
- `CLAUDE_API_KEY` - Get from https://console.anthropic.com/
- `MOD_RCON_PASSWORD` - Must match Factorio server password
- `NEO4J_PASSWORD` - Must match Neo4j password

**Optional**:
- `AGENT_TICK_RATE` - Seconds between decisions (default: 2.0)
- `LOG_LEVEL` - trace, debug, info, warn, error (default: info)

## Testing

```bash
# Unit tests
cargo test --lib

# Integration tests
cargo test --test '*'

# Specific test
cargo test test_mod_client_connection

# With logging
RUST_LOG=debug cargo test
```

## Troubleshooting

### "Failed to connect to Neo4j"
- Ensure Neo4j is running: `docker ps`
- Check connection: `curl http://localhost:7474`
- Verify credentials in `.env`

### "Failed to connect to RCON"
- Ensure Factorio is running with RCON enabled
- Check: `factorio --start-server save.zip --rcon-port 27015 --rcon-password factorio`
- Verify port and password in `.env`

### "CLAUDE_API_KEY must be set"
- Copy `.env.example` to `.env`
- Add your API key from https://console.anthropic.com/

## References

- Main README: `../README.md`
- Architecture: `../ARCHITECTURE.md`
- Rust Guidelines: `../.claude-rust.md`
- Tool Specs: `../TOOL_SPECIFICATION.md`
