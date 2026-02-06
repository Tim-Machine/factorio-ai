# Stories - Development Roadmap

This directory contains individual stories (tasks) for building the Factorio AI Agent. Each story is a self-contained unit of work with clear acceptance criteria and testing requirements.

---

## Story Format

**Naming**: `{phase}-{number}-{title}.md`
- Phase: 1, 2, 3, etc.
- Number: Sequential within phase
- Title: Kebab-case description

**Example**: `1-3-mod-skeleton.md`

---

## Story Structure

Each story includes:
- **Overview**: Quick summary
- **Description**: What and why
- **Tasks**: Checklist of work items
- **Acceptance Criteria**: Must have / Should have / Nice to have
- **Success Criteria**: Functional / Quality / Performance
- **Implementation Guide**: Code examples and patterns
- **Testing**: Manual and automated tests
- **Definition of Done**: Checklist
- **Notes**: Tips, edge cases, troubleshooting
- **References**: Links to relevant docs

---

## Phase 1: Foundation (Weeks 1-2)

**Goal**: Basic infrastructure and communication

| Story | Title | Status | Effort | Depends On |
|-------|-------|--------|--------|------------|
| 1-1 | [Project Setup](1-1-project-setup.md) | ⏳ Not Started | 2-4h | - |
| 1-2 | [Neo4j Setup](1-2-neo4j-setup.md) | ⏳ Not Started | 3-4h | 1-1 |
| 1-3 | [Mod Skeleton](1-3-mod-skeleton.md) | ⏳ Not Started | 2-3h | - |
| 1-4 | [HTTP API Foundation](1-4-http-api-foundation.md) | ⏳ Not Started | 4-6h | 1-3 |
| 1-5 | [get_player_info Tool](1-5-get-player-info-tool.md) | ⏳ Not Started | 3-4h | 1-3, 1-4 |
| 1-6 | [Rust RCON Client](1-6-rust-rcon-client.md) | ⏳ Not Started | 4-6h | 1-1, 1-4 |
| 1-7 | [Basic Agent Loop](1-7-basic-agent-loop.md) | ⏳ Not Started | 6-8h | 1-1, 1-2, 1-5, 1-6 |

**Deliverable**: Agent can connect to game, query player info, and run decision loop

**Total Estimated Effort**: 24-37 hours (3-5 days)

---

## Phase 2: Basic Actions (Weeks 3-4)

**Goal**: Agent can interact with game world

| Story | Title | Status | Effort | Depends On |
|-------|-------|--------|--------|------------|
| 2-1 | [scan_area Tool](2-1-scan-area-tool.md) | ⏳ Not Started | 4-5h | 1-5, 1-7 |
| 2-2 | [move_to Action](2-2-move-to-action.md) | ⏳ Not Started | 5-7h | 1-5, 1-7 |
| 2-3 | [mine_entity Action](2-3-mine-entity-action.md) | ⏳ Not Started | 4-6h | 2-2 |
| 2-4 | [place_entity Action](2-4-place-entity-action.md) | ⏳ Not Started | 6-8h | 2-1, 2-2 |
| 2-5 | [craft_item Action](2-5-craft-item-action.md) | ⏳ Not Started | 3-4h | 1-5 |
| 2-6 | [find_nearest_resource Tool](2-6-find-nearest-resource-tool.md) | ⏳ Not Started | 4-5h | 2-1 |
| 2-7 | [get_recipe Knowledge Tool](2-7-get-recipe-knowledge-tool.md) | ⏳ Not Started | 2-3h | 1-4 |
| 2-8 | [check_can_place Validation](2-8-check-can-place-validation.md) | ⏳ Not Started | 3-4h | 2-1 |
| 2-9 | [Basic Graph Sync](2-9-basic-graph-sync.md) | ⏳ Not Started | 6-8h | 1-2, 2-4 |
| 2-10 | [Test Scenario: Iron Plates](2-10-test-scenario-iron-plates.md) | ⏳ Not Started | 4-6h | All Phase 2 |

**Deliverable**: Agent can mine resources, craft items, and place buildings

**Total Estimated Effort**: 41-56 hours (5-7 days)

---

## Phase 3: First Production Chain (Weeks 5-7)

**Goal**: Automated iron plate production

| Story | Title | Status | Effort | Depends On |
|-------|-------|--------|--------|------------|
| 3-1 | [Zone Management (Graph)](3-1-zone-management.md) | ⏳ Not Started | 8-10h | 2-9 |
| 3-2 | [trace_production_chain Tool](3-2-trace-production-chain-tool.md) | ⏳ Not Started | 6-8h | 1-2 |
| 3-3 | [find_producers/consumers Tools](3-3-find-producers-consumers-tools.md) | ⏳ Not Started | 4-6h | 3-2 |
| 3-4 | [Production Planning Logic](3-4-production-planning-logic.md) | ⏳ Not Started | 10-12h | 3-2 |
| 3-5 | [Multi-Step Action Sequences](3-5-multi-step-action-sequences.md) | ⏳ Not Started | 6-8h | 2-2, 2-4 |
| 3-6 | [insert_item / take_item Actions](3-6-insert-take-item-actions.md) | ⏳ Not Started | 4-6h | 2-4 |
| 3-7 | [Production Rate Monitoring](3-7-production-rate-monitoring.md) | ⏳ Not Started | 5-7h | 3-1 |
| 3-8 | [Test Scenario: Iron Smelting](3-8-test-scenario-iron-smelting.md) | ⏳ Not Started | 6-8h | All Phase 3 |

**Deliverable**: Agent builds miner → furnace → chest setup autonomously

**Total Estimated Effort**: 49-65 hours (6-8 days)

---

## Phase 4: Green Science Automation (Weeks 8-10)

**Goal**: Multi-stage production (green science)

| Story | Title | Status | Effort |
|-------|-------|--------|--------|
| 4-1 | [Belt Placement Logic](4-1-belt-placement-logic.md) | ⏳ Not Started | 8-10h |
| 4-2 | [Inserter Placement (I/O positions)](4-2-inserter-placement.md) | ⏳ Not Started | 6-8h |
| 4-3 | [Multi-Zone Planning](4-3-multi-zone-planning.md) | ⏳ Not Started | 10-12h |
| 4-4 | [find_bottlenecks Tool](4-4-find-bottlenecks-tool.md) | ⏳ Not Started | 6-8h |
| 4-5 | [Bottleneck Resolution Logic](4-5-bottleneck-resolution-logic.md) | ⏳ Not Started | 8-10h |
| 4-6 | [set_recipe Action](4-6-set-recipe-action.md) | ⏳ Not Started | 3-4h |
| 4-7 | [Research Planning Tools](4-7-research-planning-tools.md) | ⏳ Not Started | 6-8h |
| 4-8 | [start_research Action](4-8-start-research-action.md) | ⏳ Not Started | 3-4h |
| 4-9 | [Test Scenario: Green Science](4-9-test-scenario-green-science.md) | ⏳ Not Started | 10-12h |

**Deliverable**: Agent automates complete green science production

**Total Estimated Effort**: 60-76 hours (8-10 days)

---

## Phase 5+: Advanced Features

**Goals**: Scaling, red science, oil processing, optimization

Stories TBD (will create as Phase 4 completes)

---

## How to Use Stories

### Starting a Story

1. **Read the story file** - Understand requirements
2. **Check dependencies** - Ensure prerequisite stories are complete
3. **Review references** - Read linked documentation
4. **Create branch**: `git checkout -b feature/1-3-mod-skeleton`
5. **Follow implementation guide** - Use code examples
6. **Test as you go** - Run manual tests
7. **Check acceptance criteria** - Ensure all requirements met
8. **Run automated tests** - Must pass
9. **Update status** - Mark story as complete
10. **Create PR** - For review

### Story Status

- ⏳ **Not Started** - Can be started if dependencies met
- 🔄 **In Progress** - Someone is working on this
- ✅ **Complete** - All acceptance criteria met, tests pass
- ⏸️ **Blocked** - Waiting on dependencies
- ❌ **Failed** - Attempted but didn't work (needs redesign)

### Updating Stories

If implementation differs from story:
1. Note differences in story file
2. Update acceptance criteria if needed
3. Document why changes were made
4. Update dependent stories if affected

---

## Story Dependencies Graph

```
Phase 1:
1-1 (Project Setup) ─┬─→ 1-2 (Neo4j) ───────────┐
                     └─→ 1-6 (RCON) ──┐         │
                                      │         │
1-3 (Mod Skeleton) ──→ 1-4 (HTTP API) ┤         │
                                      │         │
                                      └─→ 1-5 ──┤
                                        (Tool)  │
                                                │
                                                ▼
                                    1-7 (Agent Loop)
                                                │
                                                ▼
Phase 2:                                        │
2-1 (scan_area) ←───────────────────────────────┤
2-2 (move_to) ←─────────────────────────────────┤
2-3 (mine_entity) ←─── 2-2                      │
2-4 (place_entity) ←── 2-1, 2-2                 │
... etc
```

---

## Creating New Stories

### Story Template

Use this template when creating new stories:

```markdown
# Story X-Y: Title

## Overview
Brief description

**Phase**: X - Phase Name
**Estimated Effort**: X-Y hours
**Depends On**: X-Y (Story Title)
**Blocks**: X-Y (Story Title)

---

## Description

Detailed description of what needs to be done and why it matters.

---

## Tasks

- [ ] Task 1
- [ ] Task 2

---

## Acceptance Criteria

### Must Have
- ✅ Criteria 1
- ✅ Criteria 2

### Should Have
- ✅ Criteria 3

### Nice to Have
- ✅ Criteria 4

---

## Success Criteria

**Functional**:
- Works correctly

**Quality**:
- Code quality

**Performance**:
- Performance targets

---

## Implementation Guide

Code examples and patterns

---

## Testing

Manual and automated tests

---

## Definition of Done

Checklist of all requirements

---

## Notes

Additional context, tips, edge cases

---

## References

Links to relevant documentation
```

---

## Progress Tracking

### Current Progress: Planning Phase ✅

- ✅ All documentation complete
- ✅ Stories created for Phase 1, 2, 3, & 4 (all 33 stories!)
- ⏳ Ready to begin implementation

### Phase 1 Progress: 0/7 (0%)

- ⏳ 1-1: Project Setup
- ⏳ 1-2: Neo4j Setup
- ⏳ 1-3: Mod Skeleton
- ⏳ 1-4: HTTP API Foundation
- ⏳ 1-5: get_player_info Tool
- ⏳ 1-6: Rust RCON Client
- ⏳ 1-7: Basic Agent Loop

### Phase 2 Progress: 0/10 (0%)

All stories not started

### Phase 3 Progress: 0/8 (0%)

All stories not started

### Phase 4 Progress: 0/9 (0%)

All stories not started

---

## Recommended Order

### Week 1
1. 1-1 Project Setup (Day 1)
2. 1-3 Mod Skeleton (Day 1)
3. 1-2 Neo4j Setup (Day 2)
4. 1-4 HTTP API Foundation (Day 2-3)
5. 1-6 Rust RCON Client (Day 3-4)

### Week 2
6. 1-5 get_player_info Tool (Day 5)
7. 1-7 Basic Agent Loop (Day 6-7)

**Milestone**: Agent can query player info in a loop ✅

### Week 3
8. 2-1 scan_area Tool (Day 8)
9. 2-2 move_to Action (Day 9-10)
10. 2-7 get_recipe Tool (Day 10)

### Week 4
11. 2-6 find_nearest_resource (Day 11)
12. 2-3 mine_entity Action (Day 12)
13. 2-5 craft_item Action (Day 12-13)
14. 2-8 check_can_place (Day 13)
15. 2-4 place_entity Action (Day 14-15)

**Milestone**: Agent can mine, craft, and place buildings ✅

---

## Story Metrics

### Phase 1
- Stories: 7
- Total effort: 24-37 hours
- Average: 3.4-5.3 hours per story
- Estimated duration: 3-5 days (solo), 2-3 days (pair)

### Phase 2
- Stories: 10
- Total effort: 41-56 hours
- Average: 4.1-5.6 hours per story
- Estimated duration: 5-7 days (solo), 3-4 days (pair)

### Phases 1+2 Combined
- Stories: 17
- Total effort: 65-93 hours
- Duration: 8-12 days (solo), 5-7 days (pair)

---

## Notes

### Parallel Work
Some stories can be done in parallel:
- 1-1 + 1-3 (Rust and Lua setup)
- 2-1 + 2-7 (Query tool + Knowledge tool)
- Tools within same category

### Story Size
- **Small**: 2-4 hours (single tool, simple logic)
- **Medium**: 4-8 hours (complex tool, multi-component)
- **Large**: 8-12 hours (major feature, integration)

### When to Split Stories
If a story is taking > 12 hours, consider splitting into sub-stories.

### When to Merge Stories
If multiple stories are tightly coupled and total < 6 hours, consider merging.

---

## Creating More Stories

### Phase 3 Stories (To Be Created)
- Zone creation and management
- Production chain analysis
- Multi-step planning
- Graph synchronization
- Bottleneck detection
- Test scenarios

### Phase 4 Stories (To Be Created)
- Belt and inserter logic
- Multi-zone dependencies
- Research automation
- Complex production chains
- Green science end-to-end

### Phase 5+ Stories (To Be Created)
- Red science
- Power management
- Resource expansion
- Oil processing
- Advanced optimization

---

## References

- `README.md` - Project overview
- `ARCHITECTURE.md` - Technical architecture
- `TOOL_SPECIFICATION.md` - All tool specs
- `.claude.md` - Coding guidelines
- `.claude-rust.md` - Rust patterns
- `.claude-lua.md` - Lua patterns
