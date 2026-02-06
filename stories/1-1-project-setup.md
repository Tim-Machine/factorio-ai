# Story 1-1: Project Setup

## Overview
Set up the Rust workspace with all necessary dependencies and project structure.

**Phase**: 1 - Foundation
**Estimated Effort**: 2-4 hours
**Depends On**: None (first story)
**Blocks**: All other Rust stories

---

## Description

Initialize the Rust project with Cargo workspace, configure dependencies, and set up the basic project structure. This establishes the foundation for all Rust development.

### Why This Matters
- Ensures consistent dependency versions across modules
- Sets up proper project organization from the start
- Configures tooling (formatting, linting, logging)
- Prevents dependency conflicts later

---

## Tasks

- [ ] Create Cargo workspace
- [ ] Add core dependencies (tokio, anyhow, tracing, serde, etc.)
- [ ] Add rs-graph-llm dependency
- [ ] Add Neo4j driver dependency
- [ ] Add Qdrant client dependency
- [ ] Configure build settings
- [ ] Set up .env.example for configuration
- [ ] Create basic module structure
- [ ] Configure rust-toolchain file
- [ ] Add .gitignore for Rust

---

## Acceptance Criteria

### Must Have
- ✅ Cargo workspace compiles successfully
- ✅ All Phase 1 dependencies are included
- ✅ Project structure follows `.claude.md` organization
- ✅ `.env.example` exists with required variables
- ✅ `cargo fmt` and `cargo clippy` run without errors
- ✅ `.gitignore` excludes target/, .env, logs/

### Should Have
- ✅ README in agent_server/ with setup instructions
- ✅ Basic logging initialized in main.rs
- ✅ Config loading from .env works

### Nice to Have
- ✅ GitHub Actions CI/CD skeleton (optional)
- ✅ Pre-commit hooks for formatting

---

## Success Criteria

**Functional**:
- `cargo build` completes successfully
- `cargo run` starts without errors (even if it does nothing yet)
- All dependencies resolve without conflicts

**Quality**:
- No clippy warnings
- All files formatted with rustfmt
- Dependencies are minimal (no unnecessary crates)

**Documentation**:
- Cargo.toml has package metadata
- README explains how to set up

---

## Implementation Guide

### Directory Structure
```
factorio-ai/
├── agent_server/
│   ├── Cargo.toml
│   ├── .env.example
│   ├── src/
│   │   ├── main.rs
│   │   ├── agent/
│   │   │   └── mod.rs
│   │   ├── mod_client/
│   │   │   └── mod.rs
│   │   ├── graph/
│   │   │   └── mod.rs
│   │   ├── memory/
│   │   │   └── mod.rs
│   │   ├── tools/
│   │   │   └── mod.rs
│   │   ├── config.rs
│   │   └── lib.rs
│   └── tests/
│       └── integration_test.rs
└── .gitignore
```

### Cargo.toml (Workspace)
```toml
[workspace]
members = ["agent_server"]
resolver = "2"

[workspace.package]
version = "0.1.0"
edition = "2021"
authors = ["Your Name"]
license = "MIT"

[workspace.dependencies]
# Async runtime
tokio = { version = "1.35", features = ["full"] }

# Error handling
anyhow = "1.0"
thiserror = "1.0"

# Logging
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter"] }

# Serialization
serde = { version = "1.0", features = ["derive"] }
serde_json = "1.0"

# HTTP client
reqwest = { version = "0.11", features = ["json"] }

# LLM + Graph
rs-graph-llm = "0.1"  # Update with actual version

# Neo4j
neo4j = "0.8"

# Vector DB
qdrant-client = "1.7"

# Time
chrono = { version = "0.4", features = ["serde"] }

# UUID
uuid = { version = "1.6", features = ["v4", "serde"] }

# Config
dotenv = "0.15"

# Testing
mockito = "1.2"
```

### agent_server/Cargo.toml
```toml
[package]
name = "factorio-agent"
version.workspace = true
edition.workspace = true

[dependencies]
tokio.workspace = true
anyhow.workspace = true
thiserror.workspace = true
tracing.workspace = true
tracing-subscriber.workspace = true
serde.workspace = true
serde_json.workspace = true
reqwest.workspace = true
rs-graph-llm.workspace = true
neo4j.workspace = true
qdrant-client.workspace = true
chrono.workspace = true
uuid.workspace = true
dotenv.workspace = true

[dev-dependencies]
mockito.workspace = true
```

### main.rs (Minimal)
```rust
use anyhow::Result;
use tracing::{info, Level};
use tracing_subscriber;

#[tokio::main]
async fn main() -> Result<()> {
    // Initialize logging
    tracing_subscriber::fmt()
        .with_max_level(Level::INFO)
        .init();

    // Load config
    dotenv::dotenv().ok();

    info!("Factorio AI Agent starting...");

    // TODO: Initialize components

    info!("Initialization complete");

    Ok(())
}
```

### .env.example
```env
# Factorio Mod API
MOD_API_URL=http://localhost:8080
MOD_API_TIMEOUT=30

# Neo4j
NEO4J_URI=bolt://localhost:7687
NEO4J_USER=neo4j
NEO4J_PASSWORD=factorio

# Claude API
CLAUDE_API_KEY=your-api-key-here

# Qdrant (Vector DB)
QDRANT_URL=http://localhost:6333

# Agent
AGENT_TICK_RATE=2.0
LOG_LEVEL=info
```

### .gitignore
```
# Rust
target/
Cargo.lock

# Environment
.env

# Logs
logs/
*.log

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Data
data/
*.db
*.sqlite
```

---

## Testing

### Manual Test
```bash
# 1. Create project structure
cd agent_server
cargo init

# 2. Add dependencies to Cargo.toml

# 3. Build project
cargo build

# Expected: Successful build
# ✅ PASS: No compilation errors

# 4. Run formatting check
cargo fmt -- --check

# Expected: All files formatted
# ✅ PASS: No formatting issues

# 5. Run linter
cargo clippy -- -D warnings

# Expected: No warnings
# ✅ PASS: Clippy is happy

# 6. Run project
cargo run

# Expected: Logs "Factorio AI Agent starting..."
# ✅ PASS: Application starts and logs appear
```

### Automated Test
```bash
# All tests should pass (even if no tests yet)
cargo test

# Expected: 0 tests, 0 failures
# ✅ PASS: Test framework works
```

---

## Definition of Done

- [ ] Code compiles without errors
- [ ] `cargo fmt` passes
- [ ] `cargo clippy` passes with no warnings
- [ ] `.env.example` exists and is documented
- [ ] README.md in agent_server/ explains setup
- [ ] Project structure matches specification
- [ ] Can run `cargo run` and see log output
- [ ] All dependencies resolve correctly
- [ ] .gitignore properly excludes build artifacts

---

## Notes

### Dependencies Note
- `rs-graph-llm` may need to be added from git if not on crates.io yet:
  ```toml
  rs-graph-llm = { git = "https://github.com/a-agmon/rs-graph-llm" }
  ```

### Development Tools
Install these for optimal development:
```bash
# Formatter
rustup component add rustfmt

# Linter
rustup component add clippy

# Watch for changes (optional)
cargo install cargo-watch
```

### Next Steps
After this story:
1. Story 1-2: Set up Neo4j and create schema
2. Story 1-3: Create Factorio mod skeleton
3. Story 1-6: Implement Rust mod client

---

## References
- `.claude-rust.md` - Rust coding guidelines
- `ARCHITECTURE.md` - Component structure
- Rust book: https://doc.rust-lang.org/book/
