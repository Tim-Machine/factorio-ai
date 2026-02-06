# Story 4-8: Implement start_research Action

## Overview
Implement `start_research` action to begin researching technologies programmatically.

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 3-4 hours
**Depends On**: 4-7 (Research Planning Tools), 1-4 (HTTP API Foundation)
**Blocks**: 4-9 (Test Scenario: Green Science)

---

## Description

Implement `start_research` action that allows the AI to start researching a technology. Validates prerequisites are met, checks technology is unlocked, and starts the research. Optionally queues research if another is in progress.

### Why This Matters
- Essential for autonomous technology progression
- Enables AI to unlock new capabilities
- Required for accessing advanced recipes
- Foundation for long-term factory development
- Critical for green science (requires automation tech)
- Enables goal-driven research execution

---

## Tasks

### Lua (Mod)
- [ ] Implement start_research handler in `api/action.lua`
- [ ] Validate technology exists
- [ ] Check prerequisites met
- [ ] Check not already researched
- [ ] Handle queue parameter
- [ ] Start research
- [ ] Handle errors gracefully

### Rust (Agent Server)
- [ ] Create StartResearchParams struct
- [ ] Create StartResearchResult struct
- [ ] Implement wrapper function
- [ ] Add to action registry
- [ ] Add integration test

---

## Acceptance Criteria

### Must Have
- ✅ Successfully starts research if prerequisites met
- ✅ Fails if prerequisites not met
- ✅ Fails if already researched (unless infinite research)
- ✅ Can queue research if another in progress
- ✅ Works for all technologies including infinite
- ✅ Response matches TOOL_SPECIFICATION.md format
- ✅ Performance < 20ms

### Should Have
- ✅ Returns current research status
- ✅ Validates technology exists
- ✅ Handles infinite research (repeatable)
- ✅ Clear error messages

### Nice to Have
- ✅ Research progress tracking
- ✅ Estimated completion time
- ✅ Auto-queue next research

---

## Success Criteria

**Functional**:
- Research starts correctly
- Prerequisite validation works
- Queue functionality works
- All error cases handled

**Quality**:
- Clean error messages
- Robust validation
- Handles edge cases
- Well-tested

**Performance**:
- < 20ms per spec
- No game lag
- Efficient API calls

---

## Implementation Guide

### Lua Implementation

`factorio-ai-mod/api/action.lua`:
```lua
function action.start_research(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    -- Get parameters
    local tech_name = params.technology
    local queue = params.queue or false

    if not tech_name then
        return {success = false, error = "InvalidParams", message = "technology is required"}
    end

    local force = player.force

    -- Check technology exists
    local tech = force.technologies[tech_name]
    if not tech then
        return {
            success = false,
            error = "TechnologyNotFound",
            message = string.format("Technology '%s' not found", tech_name)
        }
    end

    -- Check already researched (unless infinite research)
    if tech.researched and tech.level >= tech.prototype.max_level then
        return {
            success = false,
            error = "AlreadyResearched",
            message = string.format("Technology '%s' is already fully researched", tech_name)
        }
    end

    -- Check prerequisites met
    if not tech.enabled then
        local missing_prereqs = {}
        for _, prereq in pairs(tech.prerequisites) do
            if not prereq.researched then
                table.insert(missing_prereqs, prereq.name)
            end
        end

        return {
            success = false,
            error = "PrerequisitesNotMet",
            message = string.format("Prerequisites not met: %s", table.concat(missing_prereqs, ", ")),
            missing_prerequisites = missing_prereqs
        }
    end

    -- Check if research already in progress
    local current_research = force.current_research
    if current_research then
        if queue then
            -- Add to research queue
            force.add_research(tech_name)
            return {
                success = true,
                result = {
                    technology = tech_name,
                    prerequisites_met = true,
                    already_researched = tech.researched,
                    started = false,
                    queued = true,
                    current_research = current_research.name
                }
            }
        else
            -- Cannot start, another research in progress
            return {
                success = false,
                error = "ResearchInProgress",
                message = string.format("Already researching '%s'. Use queue=true to queue this research.", current_research.name),
                current_research = current_research.name
            }
        end
    end

    -- Start research
    force.research_queue = {tech}
    force.research_queue_enabled = true

    return {
        success = true,
        result = {
            technology = tech_name,
            prerequisites_met = true,
            already_researched = false,
            started = true,
            queued = false
        }
    }
end
```

### Rust Implementation

`agent_server/src/mod_client/action.rs`:
```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StartResearchParams {
    pub technology: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub queue: Option<bool>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StartResearchResult {
    pub technology: String,
    pub prerequisites_met: bool,
    pub already_researched: bool,
    pub started: bool,
    pub queued: bool,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub current_research: Option<String>,
}

impl ModClient {
    pub async fn start_research(
        &self,
        params: StartResearchParams,
    ) -> Result<StartResearchResult> {
        let response = self
            .action("start_research", serde_json::to_value(params)?)
            .await?;

        let result: StartResearchResult = serde_json::from_value(response)?;

        Ok(result)
    }
}
```

### Tool Integration

`agent_server/src/tools/research.rs`:
```rust
/// Start researching a technology
pub async fn tool_start_research(params: serde_json::Value) -> Result<serde_json::Value> {
    let research_params: StartResearchParams = serde_json::from_value(params)?;

    let mod_client = get_mod_client();
    let result = mod_client.start_research(research_params).await?;

    Ok(serde_json::to_value(result)?)
}
```

---

## Testing

### Manual Test (Lua)

```
# In Factorio console:
# Test start_research
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"action/start_research","params":{"technology":"automation"}}')
/c rcon.print(result)

# Expected: Research started
# ✅ PASS: Research started successfully

# Test prerequisite check
/c local result = remote.call("ai_agent", "execute", '{"endpoint":"action/start_research","params":{"technology":"advanced-electronics"}}')
/c rcon.print(result)

# Expected: Error - prerequisites not met
# ✅ PASS: Prerequisite validation works
```

### Integration Test (Rust)

`agent_server/tests/start_research_test.rs`:
```rust
#[tokio::test]
async fn test_start_research_basic() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Start automation research
    let result = mod_client.start_research(StartResearchParams {
        technology: "automation".to_string(),
        queue: None,
    }).await.unwrap();

    assert!(result.started);
    assert!(result.prerequisites_met);
    assert!(!result.already_researched);
    assert_eq!(result.technology, "automation");
}

#[tokio::test]
async fn test_start_research_prerequisites_not_met() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Try to start advanced tech without prerequisites
    let result = mod_client.start_research(StartResearchParams {
        technology: "advanced-electronics".to_string(),
        queue: None,
    }).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("PrerequisitesNotMet"));
}

#[tokio::test]
async fn test_start_research_already_researched() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Research automation
    mod_client.start_research(StartResearchParams {
        technology: "automation".to_string(),
        queue: None,
    }).await.unwrap();

    // Wait for research to complete (or cheat to complete it)
    complete_current_research().await;

    // Try to start again
    let result = mod_client.start_research(StartResearchParams {
        technology: "automation".to_string(),
        queue: None,
    }).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("AlreadyResearched"));
}

#[tokio::test]
async fn test_start_research_with_queue() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Start first research
    mod_client.start_research(StartResearchParams {
        technology: "automation".to_string(),
        queue: None,
    }).await.unwrap();

    // Queue second research
    let result = mod_client.start_research(StartResearchParams {
        technology: "logistics".to_string(),
        queue: Some(true),
    }).await.unwrap();

    assert!(!result.started);
    assert!(result.queued);
    assert_eq!(result.current_research, Some("automation".to_string()));
}

#[tokio::test]
async fn test_start_research_while_busy_without_queue() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Start first research
    mod_client.start_research(StartResearchParams {
        technology: "automation".to_string(),
        queue: None,
    }).await.unwrap();

    // Try to start second without queue
    let result = mod_client.start_research(StartResearchParams {
        technology: "logistics".to_string(),
        queue: None,
    }).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("ResearchInProgress"));
}

#[tokio::test]
async fn test_start_research_invalid_technology() {
    let mod_client = ModClient::connect(/* ... */).await.unwrap();

    // Try to start non-existent tech
    let result = mod_client.start_research(StartResearchParams {
        technology: "invalid-tech-9999".to_string(),
        queue: None,
    }).await;

    assert!(result.is_err());
    assert!(result.unwrap_err().to_string().contains("TechnologyNotFound"));
}
```

---

## Definition of Done

- [ ] Lua handler implemented
- [ ] Research starting works
- [ ] Prerequisite validation works
- [ ] Queue functionality works
- [ ] Error handling complete
- [ ] Rust data structures created
- [ ] Rust wrapper function works
- [ ] Tool registered
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance < 20ms
- [ ] Documentation complete

---

## Notes

### Research Mechanics
- **Prerequisites**: All prerequisite techs must be researched first
- **Cost**: Consumes science packs (automation, logistic, military, etc.)
- **Time**: Research takes time (can be sped up with labs)
- **Queue**: Can queue multiple researches (processed in order)
- **Infinite**: Some techs can be researched infinitely (mining productivity)

### Research States
- **Available**: Prerequisites met, can be researched
- **Locked**: Prerequisites not met
- **In Progress**: Currently being researched
- **Researched**: Completed (unlocked effects)
- **Queued**: Waiting in research queue

### Common Technologies
- **automation**: Unlocks assembling machines, automation science
- **logistics**: Unlocks inserters, belts, logistic science
- **military**: Unlocks turrets, walls, military science
- **advanced-electronics**: Unlocks advanced circuits
- **oil-processing**: Unlocks oil refineries, chemical plants

### Edge Cases
- Technology doesn't exist
- Prerequisites not met
- Already researched (non-infinite)
- Another research in progress
- No labs built (research won't progress)
- Insufficient science pack production

### Future Enhancements
- Auto-produce required science packs
- Research queue management (reorder, cancel)
- Research progress monitoring
- Priority research (boost specific tech)

---

## References
- `TOOL_SPECIFICATION.md` - start_research specification (offset 895-925)
- `4-7-research-planning-tools.md` - Research planning
- Factorio API: https://lua-api.factorio.com/latest/LuaForce.html#LuaForce.start_research
