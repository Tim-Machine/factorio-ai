# Qdrant Vector Database Setup

Qdrant is the vector database used for **semantic memory** - allowing the AI agent to store and retrieve learned patterns, strategies, and experiences using similarity search.

## What is Qdrant Used For?

In the Factorio AI Agent, Qdrant stores:

- **Learned patterns**: "1 miner feeds 2 furnaces efficiently"
- **Problem solutions**: "When iron runs low, expand mining area"
- **Strategy memories**: "Build smelting near ore patches to reduce transport"
- **Experience embeddings**: Searchable by semantic similarity

When the agent faces a problem, it can query Qdrant for similar past experiences using vector similarity search (RAG - Retrieval Augmented Generation).

---

## Quick Start

### Start Qdrant

**With all services:**
```powershell
.\start-all-services.ps1
```

**Qdrant only:**
```bash
docker-compose up -d qdrant
```

### Access Qdrant

- **REST API**: http://localhost:6333
- **gRPC API**: localhost:6334
- **Web Dashboard**: http://localhost:6333/dashboard

### Verify it's Running

```bash
# Check status
docker-compose ps qdrant

# Test API
curl http://localhost:6333/health

# Or in PowerShell
Invoke-WebRequest -Uri http://localhost:6333/health
```

---

## Configuration

### Connection Settings

In `agent_server/.env`:
```env
QDRANT_URL=http://localhost:6333
# Optional: QDRANT_API_KEY=your-key-here
```

### Docker Configuration

In `docker-compose.yml`:
```yaml
qdrant:
  image: qdrant/qdrant:latest
  ports:
    - "6333:6333"  # REST API
    - "6334:6334"  # gRPC API
  volumes:
    - qdrant_storage:/qdrant/storage    # Data persistence
    - qdrant_snapshots:/qdrant/snapshots  # Backup snapshots
```

---

## Using the Web Dashboard

Open http://localhost:6333/dashboard in your browser.

The dashboard lets you:
- **Browse collections** (databases of vectors)
- **Inspect vectors** (view stored embeddings)
- **Run searches** (test similarity queries)
- **View stats** (collection sizes, memory usage)
- **Manage data** (create/delete collections)

---

## API Examples

### Health Check

```bash
curl http://localhost:6333/health
```

Response:
```json
{
  "title": "qdrant - vector search engine",
  "version": "1.x.x"
}
```

### List Collections

```bash
curl http://localhost:6333/collections
```

### Create Collection

```bash
curl -X PUT http://localhost:6333/collections/factorio_memories \
  -H 'Content-Type: application/json' \
  -d '{
    "vectors": {
      "size": 1536,
      "distance": "Cosine"
    }
  }'
```

### Insert Vector

```bash
curl -X PUT http://localhost:6333/collections/factorio_memories/points \
  -H 'Content-Type: application/json' \
  -d '{
    "points": [
      {
        "id": 1,
        "vector": [0.1, 0.2, ...],
        "payload": {
          "text": "Build smelting near ore patches",
          "type": "strategy",
          "success": true
        }
      }
    ]
  }'
```

### Search Similar Vectors

```bash
curl -X POST http://localhost:6333/collections/factorio_memories/points/search \
  -H 'Content-Type: application/json' \
  -d '{
    "vector": [0.1, 0.2, ...],
    "limit": 5
  }'
```

---

## Data Persistence

Qdrant data is stored in Docker volumes:

```bash
# View volumes
docker volume ls | grep qdrant

# Inspect volume
docker volume inspect factorio-ai_qdrant_storage

# Backup data (export volume)
docker run --rm -v factorio-ai_qdrant_storage:/data -v $(pwd):/backup alpine tar czf /backup/qdrant-backup.tar.gz /data

# Restore data
docker run --rm -v factorio-ai_qdrant_storage:/data -v $(pwd):/backup alpine tar xzf /backup/qdrant-backup.tar.gz -C /
```

---

## Security (Optional)

### Enable API Key Authentication

Edit `docker-compose.yml`:

```yaml
qdrant:
  environment:
    - QDRANT__SERVICE__API_KEY=your-secure-key-here
```

Then in `agent_server/.env`:
```env
QDRANT_URL=http://localhost:6333
QDRANT_API_KEY=your-secure-key-here
```

**Note**: For local development, API key is optional. Enable for production.

---

## Memory Usage

Qdrant stores vectors in memory for fast searches. Typical usage:

| Memories | Vector Size | RAM Usage |
|----------|-------------|-----------|
| 1,000 | 1536 dims | ~6 MB |
| 10,000 | 1536 dims | ~60 MB |
| 100,000 | 1536 dims | ~600 MB |

**For AI agent development**: 10,000-100,000 memories should be plenty.

---

## Troubleshooting

### "Connection refused" Error

**Check if Qdrant is running:**
```bash
docker-compose ps qdrant
```

**View logs:**
```bash
docker-compose logs qdrant
```

**Restart service:**
```bash
docker-compose restart qdrant
```

### "Collection not found"

The agent needs to create collections on first run. This is normal.

Check existing collections:
```bash
curl http://localhost:6333/collections
```

### Slow Searches

Qdrant searches should be very fast (<10ms). If slow:

1. **Check memory**: `docker stats factorio-qdrant`
2. **Index status**: Vectors must be indexed (automatic after insert)
3. **Collection size**: Very large collections (>1M vectors) may need optimization

### Clear All Data

```bash
# Stop Qdrant
docker-compose stop qdrant

# Remove data volumes
docker volume rm factorio-ai_qdrant_storage factorio-ai_qdrant_snapshots

# Restart (fresh database)
docker-compose up -d qdrant
```

**⚠️ Warning**: This deletes ALL stored memories!

---

## Integration with Agent

The agent will use Qdrant through the `rs-graph-llm` library:

```rust
// Example: Store a memory
let memory = Memory {
    text: "Build iron smelters near ore patches",
    embedding: claude_api.embed(text).await?,
    metadata: json!({
        "type": "strategy",
        "success": true,
        "timestamp": now()
    })
};
qdrant_client.insert("factorio_memories", memory).await?;

// Example: Retrieve similar memories
let similar = qdrant_client.search(
    "factorio_memories",
    query_embedding,
    limit: 5
).await?;
```

---

## Monitoring

### View Stats

```bash
# Collection stats
curl http://localhost:6333/collections/factorio_memories

# Cluster info
curl http://localhost:6333/cluster

# Metrics
curl http://localhost:6333/metrics
```

### Dashboard Monitoring

Open http://localhost:6333/dashboard and monitor:
- Collection sizes
- Query performance
- Memory usage
- Index status

---

## Comparing Vector Databases

| Feature | Qdrant | Pinecone | Weaviate |
|---------|--------|----------|----------|
| **Deployment** | Self-hosted | Cloud | Both |
| **Cost** | Free | Paid | Free tier |
| **Performance** | Very fast | Fast | Fast |
| **Setup** | Docker | API key | Docker/Cloud |
| **Rust Support** | ✅ Excellent | ⚠️ Limited | ⚠️ Limited |

**Why Qdrant for this project:**
- Self-hosted (no external dependencies)
- Excellent Rust client library
- Fast and efficient
- Free and open source
- Great documentation

---

## Next Steps

- Start all services: `.\start-all-services.ps1`
- View Qdrant dashboard: http://localhost:6333/dashboard
- Run agent and watch it create collections automatically
- See [TODOS_AND_MEMORY.md](docs/operations/TODOS_AND_MEMORY.md) for memory architecture

---

## Resources

- **Qdrant Documentation**: https://qdrant.tech/documentation/
- **API Reference**: https://qdrant.github.io/qdrant/redoc/index.html
- **Rust Client**: https://github.com/qdrant/rust-client
- **Examples**: https://qdrant.tech/documentation/examples/
