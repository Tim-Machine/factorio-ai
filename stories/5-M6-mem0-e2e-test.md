# Story 5-M6: Mem0 End-to-End Test & Degradation Validation

## Overview

Validate the full Mem0 long-term memory integration with happy-path tests, degradation tests, and latency measurements.

**Phase**: 5 - Multi-Agent Preparation (Memory Integration)
**Estimated Effort**: 5-7 hours
**Depends On**: 5-M1 through 5-M5

---

## Prerequisites

1. Docker Compose stack running: `docker compose up -d`
   - Verify: `curl http://localhost:8080/docs` returns Mem0 OpenAPI page
   - Verify: `curl http://localhost:11434/api/tags` returns Ollama model list
   - Verify: `curl http://localhost:6333/health` returns Qdrant health

2. Agent server compiled: `cargo build`

3. `.env` configured with `MEM0_ENABLED=true`

---

## Test Scenarios

### Test 1: Happy Path - Memory Storage & Retrieval

**Steps:**
1. Start full stack (Docker Compose + Factorio + agent server)
2. Set `MEM0_ENABLED=true` in `.env`
3. Run agent with iron smelting goal
4. Wait for `goal_complete` to fire
5. Verify memory was stored:
   ```bash
   cargo run --bin mem0-admin -- list
   ```
   - Should show at least one memory with `category: goal_outcome`
6. Set a new goal (e.g., "Build 5 stone furnaces near coal")
7. Verify retrieved memories appear in initial prompt:
   - Check `logs/llm_step1_round1_request.json` (with `LLM_DEBUG_LOG=true`)
   - The initial user message should contain "PAST EXPERIENCE" section

**Expected:**
- Memory stored after goal completion
- Memory retrieved and injected into next goal's prompt
- Agent behavior informed by past experience

### Test 2: Resource Discovery Storage

**Steps:**
1. Run agent with a goal that requires resource finding
2. Check stored memories after `find_nearest_resource` calls:
   ```bash
   cargo run --bin mem0-admin -- search "iron ore"
   ```
   - Should find memories with `category: resource_location`
   - Should include position coordinates in metadata

**Expected:**
- Resource discoveries stored with position metadata
- Searchable by resource type

### Test 3: Plan Failure Storage

**Steps:**
1. Trigger a plan failure (e.g., place buildings in an obstructed area)
2. Check stored memories:
   ```bash
   cargo run --bin mem0-admin -- search "failed"
   ```
   - Should find memories with `category: failure`

**Expected:**
- Failure context stored for future avoidance
- Error details preserved

### Test 4: Degradation - Mem0 Unavailable at Startup

**Steps:**
1. Stop Mem0 container: `docker compose stop mem0`
2. Start agent with `MEM0_ENABLED=true`
3. Verify log message: "Mem0 not reachable ... continuing without long-term memory"
4. Verify agent runs normally (no crashes, no errors)
5. Run a complete goal cycle
6. Verify `goal_complete` fires without memory storage errors

**Expected:**
- Agent starts and runs identically to `MEM0_ENABLED=false`
- No panics, no blocking, no error propagation

### Test 5: Degradation - Mem0 Goes Down Mid-Session

**Steps:**
1. Start agent with Mem0 running and `MEM0_ENABLED=true`
2. Verify initial memory search succeeds (check logs)
3. Kill Mem0 container: `docker compose kill mem0`
4. Continue running agent
5. Trigger `goal_complete` and `find_nearest_resource`
6. Verify warnings in logs but no crashes

**Expected:**
- Fire-and-forget stores log warnings but don't affect agent
- Agent continues its goal without interruption

### Test 6: Latency Measurement

**Steps:**
1. Store 20+ memories via repeated goal completions or manual `add_text` calls
2. Measure search latency:
   ```bash
   time cargo run --bin mem0-admin -- search "iron ore smelting"
   ```
3. Measure add latency by timing the Mem0 REST call in debug logs

**Expected:**
- Search: < 500ms (including network overhead)
- Add: < 3s (includes LLM fact extraction + embedding + storage)

### Test 7: Deduplication

**Steps:**
1. Run the same goal twice (e.g., iron smelting)
2. Check memory store:
   ```bash
   cargo run --bin mem0-admin -- list
   ```
3. Verify no exact duplicate memories (Mem0 should merge/update similar facts)

**Expected:**
- Mem0's built-in deduplication prevents identical memories
- Similar facts may be updated rather than duplicated

---

## Dev CLI Reference

```bash
# Check Mem0 is reachable
cargo run --bin mem0-admin -- health

# List all stored memories
cargo run --bin mem0-admin -- list

# Search by semantic query
cargo run --bin mem0-admin -- search "iron ore locations"

# Delete all memories (with confirmation)
cargo run --bin mem0-admin -- clear

# Delete a specific memory
cargo run --bin mem0-admin -- delete <memory_id>
```

---

## Acceptance Criteria

### Must Have
- Agent stores memories on goal completion
- Agent retrieves memories at goal start
- Agent works normally with `MEM0_ENABLED=false`
- Agent works normally if Mem0 is unreachable
- `mem0-admin` CLI can list, search, clear memories
- Search latency < 500ms

### Should Have
- Resource discoveries stored with position metadata
- Plan failures stored with error context
- No duplicate memories for repeated identical goals

### Nice to Have
- Latency metrics logged for each Mem0 call
- Memory count shown in agent startup banner

---

## Definition of Done

- [ ] All 7 test scenarios executed and passing
- [ ] Dev CLI functional (health, list, search, clear, delete)
- [ ] Degradation tests confirm no crashes/hangs
- [ ] Latency within targets
- [ ] All existing tests still pass (`cargo test`)
