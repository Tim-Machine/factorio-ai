# Docker Setup for Factorio Server

This guide explains how to run the Factorio server in a Docker container for development.

## Benefits of Docker Setup

- ✅ Run Factorio server separately from game client
- ✅ No need to install Factorio headless server
- ✅ Mod directory mounted live (edit without rebuilding)
- ✅ Saves persist in Docker volume
- ✅ Easy to start/stop/restart
- ✅ Consistent environment across machines

## Prerequisites

- **Docker Desktop** installed and running
  - Download: https://www.docker.com/products/docker-desktop/
  - Make sure Docker is running (check system tray/menu bar)

## Quick Start

### 1. Start All Services

**All services (Neo4j + Qdrant + Factorio):**
```powershell
# PowerShell
.\start-all-services.ps1

# Or Batch
start-all-services.bat

# Or directly
docker-compose up -d
```

**Factorio server only:**
```powershell
.\start-docker-server.ps1
# or
docker-compose up -d factorio
```

### 2. View Logs

```bash
# Follow logs in real-time
docker-compose logs -f factorio

# View last 100 lines
docker-compose logs --tail=100 factorio
```

### 3. Connect Your Game Client

1. Open Factorio (non-Docker, regular installation)
2. Go to Multiplayer → Connect to Address
3. Enter: `localhost:34197`
4. Play and watch the AI!

### 4. Connect the Agent

The agent will connect via RCON on `localhost:27015` (same as before).

```bash
cd agent_server
cargo run
```

## First-Time Setup: Creating a Save File

The Docker container needs a save file to load. You have two options:

### Option A: Create New Save in Container

```bash
# Create a new save file
docker-compose exec factorio /bin/bash -c "factorio --create ./saves/ai-test-world.zip"

# Restart the server to load it
docker-compose restart factorio
```

### Option B: Copy Existing Save

```bash
# Copy your existing save into the container
docker cp "C:\Users\tsmit\AppData\Roaming\Factorio\saves\AI Test World.zip" factorio-server:/factorio/saves/ai-test-world.zip

# Restart the server
docker-compose restart factorio
```

## Configuration

### Server Settings

Edit `factorio-server-settings.json` to change:
- Max players
- Autosave interval
- Admin settings
- etc.

After editing, restart the server:
```bash
docker-compose restart factorio
```

### RCON Settings

RCON is configured in `docker-compose.yml`:
```yaml
environment:
  - RCON_PORT=27015
  - RCON_PASSWORD=factorio
```

These match the settings in `agent_server/.env.example`.

### Mod Development

The `factorio_mod` directory is mounted live into the container:
```yaml
volumes:
  - ./factorio_mod:/factorio/mods/factorio-ai-agent:ro
```

When you edit mod files:
1. Edit files in `./factorio_mod/`
2. Restart the container: `docker-compose restart factorio`
3. Your changes are immediately available!

**Note**: Mounted as read-only (`:ro`) for safety. Remove `:ro` if you want to edit from inside the container.

## Common Commands

### Start/Stop/Restart

```bash
# Start Factorio server
docker-compose up -d factorio

# Stop server (saves progress)
docker-compose stop factorio

# Restart server
docker-compose restart factorio

# Stop and remove container (saves persist in volume)
docker-compose down
```

### Logs and Debugging

```bash
# View logs
docker-compose logs factorio

# Follow logs in real-time
docker-compose logs -f factorio

# Execute command in container
docker-compose exec factorio /bin/bash

# Check if server is running
docker-compose ps
```

### Save Management

```bash
# List saves in container
docker-compose exec factorio ls -lh /factorio/saves/

# Copy save FROM container to local
docker cp factorio-server:/factorio/saves/ai-test-world.zip ./saves/

# Copy save TO container from local
docker cp ./saves/my-save.zip factorio-server:/factorio/saves/
```

### Complete Cleanup

```bash
# Remove everything (INCLUDING SAVES!)
docker-compose down -v

# Remove just the Factorio service
docker-compose rm -f factorio
```

**⚠️ Warning**: `docker-compose down -v` removes volumes, which **deletes your saves**!

## Troubleshooting

### "Error: Cannot start service factorio"

**Check if Docker is running:**
```bash
docker info
```

**Check if port is already in use:**
```bash
# Windows PowerShell
Get-NetTCPConnection -LocalPort 27015
Get-NetUDPEndpoint -LocalPort 34197
```

### "Save file not found"

The container needs a save file. Create one:
```bash
docker-compose exec factorio /bin/bash -c "factorio --create ./saves/ai-test-world.zip"
docker-compose restart factorio
```

### "Mod not loading"

1. Check mod files exist:
```bash
docker-compose exec factorio ls -lh /factorio/mods/factorio-ai-agent/
```

2. Check mod syntax:
```bash
docker-compose logs factorio | grep -i error
```

3. Restart container after mod changes:
```bash
docker-compose restart factorio
```

### "RCON connection refused"

1. Check if server is running:
```bash
docker-compose ps
```

2. Check RCON port is exposed:
```bash
docker-compose port factorio 27015
```

3. Check logs for errors:
```bash
docker-compose logs factorio
```

## Architecture

### Ports

- **34197/UDP**: Game port (for connecting Factorio client)
- **27015/TCP**: RCON port (for agent communication)

### Volumes

- `factorio_saves`: Persistent save files
- `factorio_config`: Server configuration
- `./factorio_mod`: Your mod directory (mounted live)

### Network

The Factorio container runs on the default Docker network and can communicate with:
- Neo4j container (if running)
- Host machine (for agent connection)

## Development Workflow

1. **Start services:**
   ```bash
   docker-compose up -d neo4j factorio
   ```

2. **Edit mod code:**
   - Make changes to files in `./factorio_mod/`
   - Files are instantly available in container

3. **Restart to apply changes:**
   ```bash
   docker-compose restart factorio
   ```

4. **Run agent:**
   ```bash
   cd agent_server
   cargo run
   ```

5. **View logs:**
   ```bash
   docker-compose logs -f factorio
   ```

## Comparing Docker vs Local

| Feature | Docker Server | Local Server |
|---------|--------------|--------------|
| Installation | Uses Docker image | Requires Factorio install |
| Game + Server | ✅ Can run both | ❌ Conflicts (same ports) |
| Mod Development | ✅ Live mounting | Must copy manually |
| Save Files | In Docker volume | In AppData/Roaming |
| Performance | Slight overhead | Native performance |
| Portability | ✅ Works anywhere | OS-specific |

## Next Steps

- See main [README.md](README.md) for full setup
- Configure agent in `agent_server/.env`
- Start developing!
