# Story 4-7: Implement Research Planning Tools

## Overview
Implement tools for planning and querying technology research progression based on goals.

**Phase**: 4 - Multi-Stage Production (Green Science)
**Estimated Effort**: 6-8 hours
**Depends On**: 1-5 (get_player_info), 2-7 (get_recipe_knowledge)
**Blocks**: 4-8 (start_research Action), 4-9 (Test Scenario: Green Science)

---

## Description

Implement research planning tools that allow the AI to query technology state, identify required technologies for goals, and plan research progression. Includes technology prerequisite analysis, research cost calculation, and dependency resolution.

### Why This Matters
- Essential for technology progression
- Enables AI to plan research path to goals
- Required for unlocking advanced recipes
- Foundation for autonomous research management
- Critical for long-term factory progression
- Enables goal-driven research planning

---

## Tasks

### Tool Implementation
- [ ] get_technology_status tool (query tech state)
- [ ] get_technology_prerequisites tool (get dependencies)
- [ ] get_technology_cost tool (research requirements)
- [ ] plan_research_path tool (path to unlock recipe/goal)
- [ ] get_available_technologies tool (what can be researched now)

### Rust (Agent Server)
- [ ] Create TechnologyPlanner struct
- [ ] Implement technology graph traversal
- [ ] Implement research path planning
- [ ] Calculate research costs
- [ ] Add integration tests

### Planning Logic
- [ ] Build technology dependency graph
- [ ] Identify required technologies for goal
- [ ] Calculate optimal research order
- [ ] Validate research path feasibility
- [ ] Estimate time and cost

---

## Acceptance Criteria

### Must Have
- ✅ Query technology status (researched, available, locked)
- ✅ Query technology prerequisites (dependencies)
- ✅ Query technology cost (science packs, time)
- ✅ Plan research path to unlock specific technology
- ✅ Plan research path to unlock specific recipe
- ✅ List currently available technologies
- ✅ Handle infinite research (repeatable techs)

### Should Have
- ✅ Calculate total research cost for path
- ✅ Estimate total research time
- ✅ Optimize research order (shortest path)
- ✅ Handle multiple research paths (choose best)
- ✅ Validate science pack availability

### Nice to Have
- ✅ Research priority recommendations
- ✅ Cost-benefit analysis for techs
- ✅ Alternative research paths
- ✅ Tech tree visualization data

---

## Success Criteria

**Functional**:
- All tools return accurate data
- Research paths are valid
- Dependency resolution correct
- Works with all technologies

**Quality**:
- Clean, maintainable code
- Efficient graph algorithms
- Clear error messages
- Comprehensive validation

**Performance**:
- Queries < 50ms
- Path planning < 200ms
- Scales to full tech tree (100+ techs)
- Efficient graph traversal

---

## Implementation Guide

### Technology Data Structures

```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Technology {
    pub name: String,
    pub researched: bool,
    pub available: bool,  // Prerequisites met
    pub level: Option<u32>,  // For infinite research
    pub prerequisites: Vec<String>,
    pub cost: ResearchCost,
    pub time: f64,  // Seconds
    pub effects: Vec<TechnologyEffect>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResearchCost {
    pub science_packs: Vec<SciencePack>,
    pub count: u32,  // Number of packs per type
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SciencePack {
    pub name: String,  // "automation-science-pack", etc.
    pub count: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TechnologyEffect {
    pub effect_type: String,  // "unlock-recipe", "modifier", etc.
    pub recipe: Option<String>,
    pub modifier: Option<ModifierEffect>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResearchPath {
    pub target: String,  // Target technology or recipe
    pub technologies: Vec<String>,  // Ordered list of techs to research
    pub total_cost: ResearchCost,
    pub total_time: f64,
    pub already_researched: Vec<String>,
    pub needs_research: Vec<String>,
    pub feasible: bool,
    pub warnings: Vec<String>,
}
```

### Lua Implementation

`factorio-ai-mod/api/query.lua`:
```lua
-- Get technology status
function query.get_technology_status(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    local tech_name = params.technology
    if not tech_name then
        return {success = false, error = "InvalidParams", message = "technology is required"}
    end

    local tech = player.force.technologies[tech_name]
    if not tech then
        return {
            success = false,
            error = "TechnologyNotFound",
            message = string.format("Technology '%s' not found", tech_name)
        }
    end

    -- Get prerequisites
    local prerequisites = {}
    for _, prereq in pairs(tech.prerequisites) do
        table.insert(prerequisites, prereq.name)
    end

    -- Get cost
    local science_packs = {}
    if tech.research_unit_ingredients then
        for _, ingredient in pairs(tech.research_unit_ingredients) do
            table.insert(science_packs, {
                name = ingredient.name or ingredient[1],
                count = ingredient.amount or ingredient[2]
            })
        end
    end

    -- Get effects
    local effects = {}
    if tech.effects then
        for _, effect in pairs(tech.effects) do
            local effect_data = {type = effect.type}
            if effect.type == "unlock-recipe" then
                effect_data.recipe = effect.recipe
            end
            table.insert(effects, effect_data)
        end
    end

    return {
        success = true,
        result = {
            name = tech.name,
            researched = tech.researched,
            available = tech.enabled,  -- Prerequisites met
            level = tech.level,
            prerequisites = prerequisites,
            cost = {
                science_packs = science_packs,
                count = tech.research_unit_count
            },
            time = tech.research_unit_energy / 60.0,  -- Convert to seconds
            effects = effects
        }
    }
end

-- Get available technologies (can research now)
function query.get_available_technologies(params)
    local player_index = global.ai_agent.player_index
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "Player not found"}
    end

    local available = {}

    for name, tech in pairs(player.force.technologies) do
        if tech.enabled and not tech.researched then
            table.insert(available, {
                name = tech.name,
                level = tech.level,
                cost_count = tech.research_unit_count,
                time = tech.research_unit_energy / 60.0
            })
        end
    end

    -- Sort by cost (cheapest first)
    table.sort(available, function(a, b)
        return a.cost_count < b.cost_count
    end)

    return {
        success = true,
        result = {
            technologies = available,
            count = #available
        }
    }
end
```

### Rust Implementation

`agent_server/src/research/technology_planner.rs`:
```rust
use std::collections::{HashMap, HashSet, VecDeque};
use anyhow::{Result, bail};

pub struct TechnologyPlanner {
    mod_client: Arc<ModClient>,
    tech_graph: HashMap<String, Technology>,
}

impl TechnologyPlanner {
    pub fn new(mod_client: Arc<ModClient>) -> Self {
        Self {
            mod_client,
            tech_graph: HashMap::new(),
        }
    }

    /// Build technology dependency graph
    pub async fn build_tech_graph(&mut self) -> Result<()> {
        // Query all technologies from game
        // (Would need a get_all_technologies tool)
        // For now, hardcode core technologies

        self.tech_graph.insert("automation".to_string(), Technology {
            name: "automation".to_string(),
            researched: false,
            available: true,
            level: None,
            prerequisites: Vec::new(),
            cost: ResearchCost {
                science_packs: vec![SciencePack {
                    name: "automation-science-pack".to_string(),
                    count: 1,
                }],
                count: 10,
            },
            time: 5.0,
            effects: vec![],
        });

        // ... more technologies

        Ok(())
    }

    /// Plan research path to unlock specific technology
    pub async fn plan_research_path_to_tech(
        &self,
        target_tech: &str,
    ) -> Result<ResearchPath> {
        // Get current tech status
        let tech_status = self.mod_client
            .get_technology_status(target_tech)
            .await?;

        if tech_status.researched {
            return Ok(ResearchPath {
                target: target_tech.to_string(),
                technologies: Vec::new(),
                total_cost: ResearchCost {
                    science_packs: Vec::new(),
                    count: 0,
                },
                total_time: 0.0,
                already_researched: vec![target_tech.to_string()],
                needs_research: Vec::new(),
                feasible: true,
                warnings: vec!["Technology already researched".to_string()],
            });
        }

        // Build path through prerequisites
        let path = self.find_tech_path(target_tech).await?;

        // Calculate total cost
        let (total_cost, total_time) = self.calculate_path_cost(&path).await?;

        // Separate already researched vs. needs research
        let (already_researched, needs_research) = self.partition_researched(&path).await?;

        Ok(ResearchPath {
            target: target_tech.to_string(),
            technologies: path,
            total_cost,
            total_time,
            already_researched,
            needs_research,
            feasible: true,
            warnings: Vec::new(),
        })
    }

    /// Plan research path to unlock specific recipe
    pub async fn plan_research_path_to_recipe(
        &self,
        recipe_name: &str,
    ) -> Result<ResearchPath> {
        // Find which technology unlocks this recipe
        let unlocking_tech = self.find_tech_for_recipe(recipe_name).await?;

        if let Some(tech_name) = unlocking_tech {
            self.plan_research_path_to_tech(&tech_name).await
        } else {
            // Recipe has no tech requirement (available from start)
            Ok(ResearchPath {
                target: recipe_name.to_string(),
                technologies: Vec::new(),
                total_cost: ResearchCost {
                    science_packs: Vec::new(),
                    count: 0,
                },
                total_time: 0.0,
                already_researched: Vec::new(),
                needs_research: Vec::new(),
                feasible: true,
                warnings: vec!["Recipe available without research".to_string()],
            })
        }
    }

    /// Find research path using BFS
    async fn find_tech_path(&self, target: &str) -> Result<Vec<String>> {
        let mut path = Vec::new();
        let mut visited = HashSet::new();
        let mut queue = VecDeque::new();

        queue.push_back((target.to_string(), vec![target.to_string()]));
        visited.insert(target.to_string());

        while let Some((current, current_path)) = queue.pop_front() {
            let tech_status = self.mod_client
                .get_technology_status(&current)
                .await?;

            if tech_status.researched {
                // Found researched tech, this path is complete
                continue;
            }

            // Add prerequisites to queue
            for prereq in &tech_status.prerequisites {
                if !visited.contains(prereq) {
                    visited.insert(prereq.clone());
                    let mut new_path = vec![prereq.clone()];
                    new_path.extend(current_path.clone());
                    queue.push_back((prereq.clone(), new_path));
                }
            }

            if tech_status.prerequisites.is_empty() {
                // Reached root, this is complete path
                path = current_path;
                break;
            }
        }

        // Reverse to get correct order (root to target)
        path.reverse();

        Ok(path)
    }

    /// Find which technology unlocks a recipe
    async fn find_tech_for_recipe(&self, recipe_name: &str) -> Result<Option<String>> {
        // Would query all technologies and check their effects
        // For now, hardcode common recipes

        let recipe_tech_map: HashMap<&str, &str> = [
            ("automation-science-pack", "automation"),
            ("iron-gear-wheel", "none"),  // No tech required
            ("electronic-circuit", "electronics"),
        ].iter().cloned().collect();

        Ok(recipe_tech_map.get(recipe_name).map(|s| s.to_string()))
    }

    /// Calculate total cost for research path
    async fn calculate_path_cost(
        &self,
        path: &[String],
    ) -> Result<(ResearchCost, f64)> {
        let mut total_packs: HashMap<String, u32> = HashMap::new();
        let mut total_time = 0.0;

        for tech_name in path {
            let tech_status = self.mod_client
                .get_technology_status(tech_name)
                .await?;

            // Skip if already researched
            if tech_status.researched {
                continue;
            }

            // Add costs
            for pack in &tech_status.cost.science_packs {
                *total_packs.entry(pack.name.clone()).or_insert(0) +=
                    pack.count * tech_status.cost.count;
            }

            total_time += tech_status.time * tech_status.cost.count as f64;
        }

        let science_packs: Vec<SciencePack> = total_packs
            .into_iter()
            .map(|(name, count)| SciencePack { name, count })
            .collect();

        Ok((
            ResearchCost {
                science_packs,
                count: 0,  // Total count already in science_packs
            },
            total_time,
        ))
    }

    /// Partition path into researched vs. needs research
    async fn partition_researched(
        &self,
        path: &[String],
    ) -> Result<(Vec<String>, Vec<String>)> {
        let mut already_researched = Vec::new();
        let mut needs_research = Vec::new();

        for tech_name in path {
            let tech_status = self.mod_client
                .get_technology_status(tech_name)
                .await?;

            if tech_status.researched {
                already_researched.push(tech_name.clone());
            } else {
                needs_research.push(tech_name.clone());
            }
        }

        Ok((already_researched, needs_research))
    }

    /// Get currently available technologies
    pub async fn get_available_technologies(&self) -> Result<Vec<Technology>> {
        let result = self.mod_client
            .get_available_technologies()
            .await?;

        // Convert to Technology structs
        let mut technologies = Vec::new();
        for tech_data in result.technologies {
            // Would query full details for each
            // For now, just return basic info
        }

        Ok(technologies)
    }
}

/// ModClient extensions for research tools
impl ModClient {
    pub async fn get_technology_status(&self, tech_name: &str) -> Result<Technology> {
        let response = self
            .query("get_technology_status", serde_json::json!({
                "technology": tech_name
            }))
            .await?;

        let tech: Technology = serde_json::from_value(response)?;
        Ok(tech)
    }

    pub async fn get_available_technologies(&self) -> Result<AvailableTechnologies> {
        let response = self
            .query("get_available_technologies", serde_json::json!({}))
            .await?;

        let result: AvailableTechnologies = serde_json::from_value(response)?;
        Ok(result)
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AvailableTechnologies {
    pub technologies: Vec<TechnologySummary>,
    pub count: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TechnologySummary {
    pub name: String,
    pub level: Option<u32>,
    pub cost_count: u32,
    pub time: f64,
}
```

---

## Testing

### Integration Test

```rust
#[tokio::test]
async fn test_plan_research_path() {
    let planner = create_test_planner().await;

    // Plan path to automation
    let path = planner.plan_research_path_to_tech("automation").await.unwrap();

    assert!(path.technologies.len() > 0);
    assert_eq!(path.target, "automation");
    assert!(path.feasible);
}

#[tokio::test]
async fn test_plan_research_for_recipe() {
    let planner = create_test_planner().await;

    // Plan path to unlock automation science pack
    let path = planner.plan_research_path_to_recipe("automation-science-pack")
        .await
        .unwrap();

    assert!(path.technologies.contains(&"automation".to_string()));
}

#[tokio::test]
async fn test_get_available_technologies() {
    let planner = create_test_planner().await;

    let available = planner.get_available_technologies().await.unwrap();

    // At game start, should have some available techs
    assert!(available.len() > 0);
}
```

---

## Definition of Done

- [ ] All research query tools implemented
- [ ] Technology graph traversal working
- [ ] Research path planning working
- [ ] Cost calculation accurate
- [ ] Prerequisite resolution correct
- [ ] Integration tests passing
- [ ] Works with all technologies
- [ ] Performance acceptable
- [ ] Documentation complete

---

## Notes

### Technology Categories
- **Core**: Automation, logistics, military
- **Production**: Advanced electronics, chemical processing
- **Modules**: Productivity, speed, efficiency
- **Infinite**: Mining productivity, research speed

### Research Planning Strategies
- **Goal-driven**: Research what's needed for current goal
- **Breadth-first**: Research all cheap techs first
- **Depth-first**: Rush specific high-value tech
- **Balanced**: Mix of exploration and exploitation

### Common Research Paths
- **Green Science**: automation → logistic-science-pack
- **Red Circuits**: electronics → advanced-electronics
- **Nuclear**: advanced-electronics → nuclear-power
- **Robots**: construction-robotics, logistic-robotics

---

## References
- `TOOL_SPECIFICATION.md` - Research tools
- `2-7-get-recipe-knowledge-tool.md` - Recipe queries
- Factorio Wiki: https://wiki.factorio.com/Technologies
