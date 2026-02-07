# Services Overview

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                     Factorio AI Agent                        │
│                    (Rust Application)                        │
│                  cargo run --release                         │
└───┬─────────────────┬─────────────────┬─────────────────┬───┘
    │                 │                 │                 │
    │ RCON            │ Bolt            │ REST API        │ (reads)
    │ localhost:27015 │ localhost:7687  │ localhost:6333  │
    │                 │                 │                 │
┌───▼──────────┐  ┌───▼──────────┐  ┌──▼──────────┐  ┌──▼──────────┐
│   Factorio   │  │    Neo4j     │  │   Qdrant    │  │   Factorio  │
│    Server    │  │    Graph     │  │   Vector    │  │     Mod     │
│   (Docker)   │  │  (Docker)    │  │  (Docker)   │  │  (mounted)  │
└──────────────┘  └──────────────┘  └─────────────┘  └─────────────┘
  Port: 34197 UDP   Port: 7474 HTTP   Port: 6333      (live files)
  RCON: 27015 TCP   Bolt: 7687        gRPC: 6334
```

## Services

### 1. Factorio Server (Docker)
- **Purpose**: Runs the game server with RCON enabled
- **Ports**:
  - 34197/UDP - Game port (connect your client here)
  - 27015/TCP - RCON port (agent communicates here)
- **Config**:
  - RCON password: `factorio`
  - Server settings: `factorio-server-settings.json`
  - Map settings: `factorio-map-gen-settings.json` + `factorio-map-settings.json`
- **Data**: Saves in Docker volume `factorio_saves`
- **Mod**: Mounted from `./factorio_mod` (live reload on restart)

### 2. Neo4j Graph Database (Docker)
- **Purpose**: Stores factory structure as a graph
- **Ports**:
  - 7474 - HTTP/Browser UI
  - 7687 - Bolt protocol (agent connection)
- **Auth**: `neo4j` / `factorio`
- **Data**: Stored in Docker volume `neo4j_data`
- **What it stores**:
  - Buildings (furnaces, assemblers, miners)
  - Resource patches (iron, copper, coal)
  - Production chains (flows between buildings)
  - Zones (organized areas)

### 3. Qdrant Vector Database (Docker)
- **Purpose**: Stores semantic memories for RAG
- **Ports**:
  - 6333 - REST API
  - 6334 - gRPC API
- **Dashboard**: http://localhost:6333/dashboard
- **Data**: Stored in Docker volume `qdrant_storage`
- **What it stores**:
  - Learned patterns ("1 miner feeds 2 furnaces")
  - Strategies ("build smelting near ore patches")
  - Problem solutions
  - Experience embeddings (searchable by similarity)

### 4. Agent Server (Rust)
- **Purpose**: The AI brain - orchestrates everything
- **Location**: `./agent_server/`
- **Run**: `cargo run --release`
- **Config**: `.env` file (copy from `.env.example`)
- **What it does**:
  - Runs decision loop (every 2 seconds)
  - Calls Claude API for reasoning
  - Executes tools via RCON
  - Updates Neo4j with factory state
  - Retrieves memories from Qdrant
  - Stores learned patterns

### 5. Factorio Mod (Mounted)
- **Purpose**: Provides HTTP API for game interaction
- **Location**: `./factorio_mod/`
- **Mounted**: Live into Docker container
- **Tools Provided**: 40+ tools (query, action, knowledge, validation)
- **RCON Interface**: Exposes `ai_agent.execute()` remote call

---

## Port Reference

| Service | Port | Protocol | Purpose |
|---------|------|----------|---------|
| **Neo4j HTTP** | 7474 | HTTP | Web browser UI |
| **Neo4j Bolt** | 7687 | TCP | Agent connection |
| **Qdrant REST** | 6333 | HTTP | Agent connection, Dashboard |
| **Qdrant gRPC** | 6334 | TCP | Alternative API |
| **Factorio RCON** | 27015 | TCP | Agent → Game commands |
| **Factorio Game** | 34197 | UDP | Game client connection |

---

## Docker Volumes

| Volume | Purpose | Size |
|--------|---------|------|
| `neo4j_data` | Graph database storage | ~100MB+ |
| `neo4j_logs` | Neo4j logs | ~10MB |
| `qdrant_storage` | Vector embeddings | ~10-100MB |
| `qdrant_snapshots` | Qdrant backups | Variable |
| `factorio_saves` | Game saves | ~50MB per save |
| `factorio_config` | Server config | <1MB |

---

## Starting Services

### Start Everything
```powershell
.\start-all-services.ps1
```

### Start Individual Services
```bash
# Neo4j only
docker-compose up -d neo4j

# Qdrant only
docker-compose up -d qdrant

# Factorio only
docker-compose up -d factorio

# Databases only (no Factorio)
docker-compose up -d neo4j qdrant
```

### Check Status
```bash
# View all services
docker-compose ps

# View logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f factorio
```

### Stop Services
```bash
# Stop all
docker-compose down

# Stop specific service
docker-compose stop factorio

# Remove everything INCLUDING DATA
docker-compose down -v  # ⚠️ Deletes volumes!
```

---

## Development Workflow

### 1. Start Infrastructure
```powershell
# Start databases and game server
.\start-all-services.ps1
```

### 2. Initialize Save (First Time)
```powershell
# Create save with proper settings
.\docker-init-save.ps1
```

### 3. Edit Mod (Optional)
```bash
# Edit files in ./factorio_mod/
# Changes are mounted live

# Restart to apply
docker-compose restart factorio
```

### 4. Configure Agent
```bash
cd agent_server

# Copy and edit .env
cp .env.example .env
# Add your CLAUDE_API_KEY
```

### 5. Run Agent
```bash
cd agent_server
cargo run --release
```

### 6. Connect Game Client (Optional)
```
Factorio → Multiplayer → Connect to Address
localhost:34197
Password: cheese
```

### 7. Monitor
```bash
# View agent logs
tail -f logs/factorio-agent.log

# View Factorio logs
docker-compose logs -f factorio

# View Neo4j data
# Open: http://localhost:7474

# View Qdrant data
# Open: http://localhost:6333/dashboard
```

---

## Resource Usage

Typical resource usage with all services running:

| Service | CPU | RAM | Disk I/O |
|---------|-----|-----|----------|
| Neo4j | 5-10% | 512MB-1GB | Low |
| Qdrant | 1-5% | 100-500MB | Low |
| Factorio | 20-40% | 500MB-1GB | Medium |
| **Total** | **~50%** | **~2GB** | **Medium** |

**Recommended**: 4+ CPU cores, 8GB+ RAM

---

## Troubleshooting

### All Services Won't Start
```bash
# Check Docker is running
docker info

# Check for port conflicts
netstat -ano | findstr "7474 7687 6333 27015 34197"

# View detailed logs
docker-compose logs
```

### Service is Unhealthy
```bash
# Check health status
docker-compose ps

# View service logs
docker-compose logs factorio

# Restart service
docker-compose restart factorio
```

### Data Corruption
```bash
# Stop all services
docker-compose down

# Remove corrupted volume
docker volume rm factorio-ai_neo4j_data

# Restart (fresh database)
docker-compose up -d
```

---

## Clean Slate

To completely reset everything:

```bash
# Stop and remove everything
docker-compose down -v

# Remove any remaining containers
docker container prune -f

# Remove unused volumes
docker volume prune -f

# Restart fresh
.\start-all-services.ps1
.\docker-init-save.ps1
```

**⚠️ Warning**: This deletes ALL data including:
- Neo4j graph (factory structure)
- Qdrant vectors (learned memories)
- Factorio saves

---

## See Also

- **[DOCKER_SETUP.md](DOCKER_SETUP.md)** - Detailed Docker documentation
- **[QDRANT_SETUP.md](QDRANT_SETUP.md)** - Qdrant vector database guide
- **[GAME_SETTINGS.md](GAME_SETTINGS.md)** - Factorio configuration explained
- **[README.md](README.md)** - Main project documentation
