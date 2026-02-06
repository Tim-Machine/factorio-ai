# Research & Technology Planning Tools

Additional tools focused on technology research planning and unlocks.

---

## list_all_technologies

**Description**: Get a complete list of all technologies in the game with their current status.

**Parameters**:
```json
{
  "filter": {
    "available_only": false,  // optional, only show researchable now
    "unlocked_only": false,   // optional, only show already researched
    "category": "production"  // optional, filter by category
  }
}
```

**Returns**:
```json
{
  "technologies": [
    {
      "name": "automation",
      "localised_name": "Automation",
      "level": 1,
      "researched": true,
      "available": false,  // already researched
      "category": "production",
      "order": "a-b-a"
    },
    {
      "name": "automation-2",
      "localised_name": "Automation 2",
      "level": 1,
      "researched": false,
      "available": true,  // can research now
      "category": "production",
      "order": "a-b-b",
      "prerequisites_met": true
    },
    {
      "name": "oil-processing",
      "localised_name": "Oil processing",
      "level": 1,
      "researched": false,
      "available": false,  // prerequisites not met
      "category": "production",
      "order": "d-a-a",
      "prerequisites_met": false
    }
  ],
  "total_count": 150,
  "researched_count": 12,
  "available_count": 8
}
```

**Acceptance Criteria**:
- Returns all technologies in the game
- Correctly identifies researched vs available vs locked
- Can filter by availability, research status, category
- Ordered logically (by tech tree order or alphabetically)
- Performance: < 40ms
- Works with modded technologies

---

## find_research_path

**Description**: Find the sequence of technologies needed to unlock a specific recipe or entity.

**Parameters**:
```json
{
  "target_type": "recipe",  // or "entity"
  "target_name": "assembling-machine-2",
  "include_researched": false  // optional, include already-researched techs in path
}
```

**Returns**:
```json
{
  "target_type": "recipe",
  "target_name": "assembling-machine-2",
  "already_unlocked": false,
  "research_path": [
    {
      "name": "automation",
      "researched": true,
      "science_packs": [
        {"name": "automation-science-pack", "count": 10}
      ],
      "research_time": 5.0
    },
    {
      "name": "steel-processing",
      "researched": true,
      "science_packs": [
        {"name": "automation-science-pack", "count": 50}
      ],
      "research_time": 30.0
    },
    {
      "name": "automation-2",
      "researched": false,
      "science_packs": [
        {"name": "automation-science-pack", "count": 40}
      ],
      "research_time": 24.0
    }
  ],
  "path_complete": true,
  "total_science_required": {
    "automation-science-pack": 40  // only unresearched techs
  },
  "estimated_time": 24.0,  // seconds, only unresearched
  "missing_prerequisites": []
}
```

**Acceptance Criteria**:
- Returns shortest path from current state to target
- Correctly handles already-researched prerequisites
- Can include or exclude researched techs from path
- Total science required only counts unresearched techs
- Returns empty path if already unlocked
- Returns missing prerequisites if path impossible (e.g., modded content)
- Performance: < 60ms
- Handles infinite research correctly

---

## get_technology_tree

**Description**: Get the full technology dependency tree (or subtree) for visualization/planning.

**Parameters**:
```json
{
  "root_technology": "automation",  // optional, get subtree from this tech
  "max_depth": 5,  // optional, limit tree depth
  "include_researched": true  // optional, include already-researched techs
}
```

**Returns**:
```json
{
  "root": "automation",
  "tree": [
    {
      "name": "automation",
      "level": 0,
      "researched": true,
      "dependencies": [],
      "unlocks": [
        "assembling-machine-1",
        "long-handed-inserter"
      ]
    },
    {
      "name": "automation-2",
      "level": 1,
      "researched": false,
      "dependencies": ["automation", "steel-processing"],
      "unlocks": [
        "assembling-machine-2"
      ]
    },
    {
      "name": "automation-3",
      "level": 2,
      "researched": false,
      "dependencies": ["automation-2", "production-science-pack"],
      "unlocks": [
        "assembling-machine-3"
      ]
    }
  ],
  "total_nodes": 3,
  "max_depth_reached": 2
}
```

**Acceptance Criteria**:
- Returns hierarchical tree structure
- Level indicates dependency depth from root
- Can start from any technology or show full tree
- Max_depth prevents returning entire tree if not needed
- Shows what each tech unlocks
- Performance: < 100ms for full tree, < 40ms for subtree
- Works with circular dependencies (some mods)

---

## recommend_next_research

**Description**: AI-powered recommendation for what to research next based on current goals and factory state.

**Parameters**:
```json
{
  "goal": "green-science-automation",  // optional context about current objective
  "prioritize": "production-speed",  // optional: production-speed, unlock-recipes, military, etc.
  "available_science": {  // optional, what science packs we can produce
    "automation-science-pack": true,
    "logistic-science-pack": false
  }
}
```

**Returns**:
```json
{
  "recommendations": [
    {
      "technology": "automation-2",
      "priority": "high",
      "reasoning": "Unlocks assembling-machine-2 which doubles production speed, aligns with goal",
      "science_required": [
        {"name": "automation-science-pack", "count": 40}
      ],
      "estimated_time": 24.0,
      "unlocks": ["assembling-machine-2"],
      "blockers": [],
      "value_score": 0.95  // 0.0 to 1.0
    },
    {
      "technology": "steel-processing",
      "priority": "medium",
      "reasoning": "Prerequisite for automation-2, unlocks steel production",
      "science_required": [
        {"name": "automation-science-pack", "count": 50}
      ],
      "estimated_time": 30.0,
      "unlocks": ["steel-plate"],
      "blockers": [],
      "value_score": 0.75
    },
    {
      "technology": "oil-processing",
      "priority": "low",
      "reasoning": "Not relevant to current goal, requires logistic science which isn't available",
      "science_required": [
        {"name": "automation-science-pack", "count": 75},
        {"name": "logistic-science-pack", "count": 75}
      ],
      "estimated_time": null,  // can't research yet
      "unlocks": ["oil-refinery", "chemical-plant", "pumpjack"],
      "blockers": ["Missing logistic-science-pack production"],
      "value_score": 0.30
    }
  ],
  "current_research": {
    "name": "logistics",
    "progress": 0.65,
    "should_continue": true  // or false if better option available
  }
}
```

**Acceptance Criteria**:
- Returns ranked list of research recommendations
- Reasoning explains why each is recommended
- Considers current goal context
- Identifies blockers (missing science production)
- Value score helps prioritize
- Can recommend canceling current research if better option exists
- Performance: < 150ms (may involve graph queries)
- Adapts to available science packs

---

## get_unlock_dependencies

**Description**: For a specific recipe or entity, get everything needed to unlock it (research, intermediate recipes, etc.).

**Parameters**:
```json
{
  "target_type": "recipe",  // or "entity"
  "target_name": "automation-science-pack"
}
```

**Returns**:
```json
{
  "target_type": "recipe",
  "target_name": "automation-science-pack",
  "unlocked": true,
  "research_required": [
    {
      "name": "automation",
      "researched": true
    }
  ],
  "recipe_dependencies": [
    {
      "recipe": "copper-plate",
      "unlocked": true,
      "depth": 1
    },
    {
      "recipe": "iron-gear-wheel",
      "unlocked": true,
      "depth": 1
    },
    {
      "recipe": "iron-plate",
      "unlocked": true,
      "depth": 2
    }
  ],
  "entity_dependencies": [
    {
      "entity": "assembling-machine-1",
      "unlocked": true,
      "required_for": "crafting automation-science-pack"
    },
    {
      "entity": "stone-furnace",
      "unlocked": true,
      "required_for": "smelting copper-plate and iron-plate"
    }
  ],
  "all_dependencies_met": true,
  "blocking_research": [],
  "blocking_recipes": []
}
```

**Acceptance Criteria**:
- Returns complete dependency tree (research + recipes + entities)
- Depth indicates recipe chain depth
- Identifies what's blocking if not all dependencies met
- All_dependencies_met flag is accurate
- Performance: < 80ms
- Handles circular dependencies gracefully

---

## get_science_pack_requirements

**Description**: Calculate total science packs needed to reach a specific technology or set of technologies.

**Parameters**:
```json
{
  "target_technologies": ["automation-2", "logistics-2", "military"],
  "exclude_researched": true  // don't count already-researched techs
}
```

**Returns**:
```json
{
  "target_technologies": ["automation-2", "logistics-2", "military"],
  "total_science_required": {
    "automation-science-pack": 165,
    "logistic-science-pack": 90,
    "military-science-pack": 50
  },
  "by_technology": [
    {
      "name": "automation-2",
      "science": {
        "automation-science-pack": 40
      },
      "prerequisites_included": ["steel-processing"]
    },
    {
      "name": "logistics-2",
      "science": {
        "automation-science-pack": 75,
        "logistic-science-pack": 75
      },
      "prerequisites_included": ["logistics"]
    },
    {
      "name": "military",
      "science": {
        "automation-science-pack": 50,
        "military-science-pack": 50
      },
      "prerequisites_included": []
    }
  ],
  "estimated_total_time": 195.0,  // seconds with current lab setup
  "missing_science_production": ["military-science-pack"]
}
```

**Acceptance Criteria**:
- Accurately sums science requirements including all prerequisites
- Excludes already-researched techs if requested
- Breaks down by technology
- Lists prerequisite techs included in calculation
- Estimates time based on current lab count
- Identifies science packs not currently being produced
- Performance: < 70ms
- Handles infinite research correctly

---

## Tool Location

**Location**: Mod (Lua)

All research tools query Factorio's technology system directly and should be implemented in the mod.

**Access Method**:
- Rust agent server calls mod via HTTP API
- Endpoint: `POST /research/{tool_name}`
- Returns JSON as specified above

---

## Implementation Priority

### Phase 3-4:
- list_all_technologies
- get_technology_info (already in main spec)
- find_research_path

### Phase 4-5:
- get_unlock_dependencies
- get_science_pack_requirements

### Phase 5+:
- get_technology_tree
- recommend_next_research (may require graph integration)

---

*These tools complete the research/technology planning capabilities.*
