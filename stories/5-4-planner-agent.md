# Story 5-4: Planner Agent Implementation

## Overview
Implement the Planner agent - creates detailed, actionable plans to achieve goals.

**Phase**: 5 - Multi-Agent Architecture Retrofit
**Estimated Effort**: 8-10 hours
**Depends On**: 5-2 (SharedState & Tool Registry)
**Blocks**: 5-7 (Workflow Orchestration)

---

## Description

Implement the Planner agent with comprehensive planning capabilities:
1. Analyze current game state
2. Break down goals into concrete steps
3. Query graph for production chains and dependencies
4. Calculate resource requirements
5. Create step-by-step execution plans
6. Respond to feedback and revise plans

The Planner translates high-level goals into detailed, executable plans.

### Why This Matters
- Planner creates the blueprint for achievement
- Must query extensively before planning
- Plans must be precise enough for Executor to follow
- Handles revision cycles based on critic feedback
- Critical for workflow success

---

## Tasks

### Agent Implementation
- [ ] Create Planner agent structure
- [ ] Load persona from AGENT_PERSONAS.md
- [ ] Integrate with SharedState
- [ ] Add tool access (Query + Graph + Knowledge + Validation)
- [ ] Implement LLM integration

### State Analysis
- [ ] Query player info, inventory, position
- [ ] Check research status and tech tree
- [ ] Scan existing infrastructure (graph queries)
- [ ] Identify gaps between current and goal state
- [ ] Calculate what's needed

### Plan Creation
- [ ] Break goal into concrete steps
- [ ] Establish step dependencies
- [ ] Calculate resource requirements
- [ ] Determine optimal locations
- [ ] Estimate time and cost
- [ ] Generate step-by-step plan structure

### Graph Integration
- [ ] Query production chains (trace_production_chain)
- [ ] Find existing producers/consumers
- [ ] Check zone information
- [ ] Identify bottlenecks
- [ ] Optimize based on graph data

### Revision Handling
- [ ] Receive feedback from Overseer
- [ ] Understand what needs changing
- [ ] Query additional data if needed
- [ ] Revise specific parts of plan
- [ ] Track plan versions

---

## Acceptance Criteria

### Must Have
- ✅ Planner agent can be instantiated
- ✅ Receives goals from Overseer correctly
- ✅ Queries game state extensively before planning
- ✅ Creates well-structured plans with steps
- ✅ Plans have clear dependencies
- ✅ Resource requirements calculated accurately
- ✅ Can revise plans based on feedback
- ✅ All tools accessible and working

### Should Have
- ✅ Plans are specific and executable
- ✅ State assumptions clearly documented
- ✅ Alternative approaches considered
- ✅ Reasoning is clear and logged
- ✅ Handles edge cases gracefully

### Nice to Have
- ✅ Learns from past plans
- ✅ Optimizes based on historical data
- ✅ Provides multiple plan options

---

## Success Criteria

**Functional**:
- Plans are actionable and complete
- All prerequisites identified
- Dependencies correctly established
- Resource calculations accurate

**Quality**:
- Clear step descriptions
- Explicit assumptions
- Good reasoning documented
- Proper error handling

**Performance**:
- Planning < 30 seconds (with LLM)
- Efficient state queries
- Minimal redundant queries (use cache)

---

## Implementation Guide

### Planner Agent Structure

`multi_agent/agents/planner.rs`:
```rust
use std::sync::Arc;
use rs_graph_llm::Agent as LLMAgent;
use crate::multi_agent::state::SharedState;
use crate::multi_agent::messages::*;
use anyhow::{Result, bail};

/// Planner Agent - Creates detailed plans
pub struct PlannerAgent {
    /// rs-graph-llm agent
    llm_agent: LLMAgent,

    /// Shared state
    state: Arc<SharedState>,

    /// Plan history (for learning)
    plan_history: Vec<PlanRecord>,
}

impl PlannerAgent {
    pub fn new(state: Arc<SharedState>) -> Result<Self> {
        // Load system prompt from AGENT_PERSONAS.md
        let system_prompt = load_planner_prompt()?;

        // Get tools from registry
        let tools = state.tools.get_planner_tools();

        // Create LLM agent
        let llm_agent = LLMAgent::builder()
            .with_name("planner")
            .with_model("claude-sonnet-4.5")
            .with_system_prompt(&system_prompt)
            .with_tools(tools)
            .with_temperature(1.0)
            .build()?;

        Ok(Self {
            llm_agent,
            state,
            plan_history: Vec::new(),
        })
    }

    /// Create plan for goal
    pub async fn create_plan(&mut self, goal: &Goal) -> Result<Plan> {
        info!("Planner creating plan for: {}", goal.description);

        // Phase 1: Analyze current state
        let analysis = self.analyze_state(goal).await?;

        // Phase 2: Query dependencies and requirements
        let requirements = self.calculate_requirements(goal, &analysis).await?;

        // Phase 3: Design plan
        let plan = self.design_plan(goal, &analysis, &requirements).await?;

        // Store in shared state
        self.state.set_plan(plan.clone()).await?;

        // Record in history
        self.plan_history.push(PlanRecord {
            plan: plan.clone(),
            goal: goal.clone(),
            timestamp: chrono::Utc::now(),
            outcome: None,
        });

        info!("Planner created plan with {} steps", plan.steps.len());
        self.state.telemetry.record_plan_created(&plan).await;

        Ok(plan)
    }

    /// Analyze current game state
    async fn analyze_state(&self, goal: &Goal) -> Result<StateAnalysis> {
        info!("Planner analyzing state...");

        // Query current state
        let player_info = self.state.get_player_info().await?;
        let research_status = self.state.get_research_status().await?;

        // Query graph for existing infrastructure
        let existing_zones = self.query_existing_zones().await?;
        let existing_production = self.query_existing_production(goal).await?;

        // Identify gaps
        let gaps = self.identify_gaps(goal, &player_info, &existing_production)?;

        Ok(StateAnalysis {
            player_info,
            research_status,
            existing_zones,
            existing_production,
            gaps,
        })
    }

    /// Calculate requirements for goal
    async fn calculate_requirements(
        &self,
        goal: &Goal,
        analysis: &StateAnalysis,
    ) -> Result<Requirements> {
        info!("Planner calculating requirements...");

        // Parse goal to identify what's needed
        let target_item = self.extract_target_item(goal)?;

        // Query production chain
        let chain = if let Some(item) = &target_item {
            Some(self.trace_production_chain(item).await?)
        } else {
            None
        };

        // Calculate materials needed
        let materials = self.calculate_materials(goal, &chain)?;

        // Identify technologies needed
        let technologies = self.identify_required_techs(goal, &materials).await?;

        // Find suitable locations
        let locations = self.find_suitable_locations(goal, analysis).await?;

        Ok(Requirements {
            materials,
            technologies,
            locations,
            production_chain: chain,
        })
    }

    /// Design the plan
    async fn design_plan(
        &self,
        goal: &Goal,
        analysis: &StateAnalysis,
        requirements: &Requirements,
    ) -> Result<Plan> {
        info!("Planner designing plan...");

        // Build prompt for LLM
        let prompt = self.build_planning_prompt(goal, analysis, requirements);

        // Call LLM to generate plan
        let response = self.llm_agent.execute(&prompt).await?;

        // Parse plan from response
        let plan = self.parse_plan(&response, goal)?;

        // Validate plan
        self.validate_plan(&plan).await?;

        Ok(plan)
    }

    /// Build planning prompt for LLM
    fn build_planning_prompt(
        &self,
        goal: &Goal,
        analysis: &StateAnalysis,
        requirements: &Requirements,
    ) -> String {
        format!(
            r#"You are the Planner. Create a detailed plan to achieve this goal.

GOAL:
{}

CURRENT STATE:
Player Position: {:?}
Inventory: {} items
Research Status: {} technologies unlocked
Existing Zones: {}
Existing Production: {}

REQUIREMENTS:
Materials needed: {:?}
Technologies needed: {:?}
Suitable locations: {:?}

PRODUCTION CHAIN:
{}

YOUR TASK:
Create a step-by-step plan to achieve the goal.

Each step should have:
- id: Unique step number
- action: What to do
- tool: Which tool to use
- parameters: Tool parameters
- dependencies: Which steps must complete first
- reason: Why this step is needed

Respond with JSON:
{{
  "plan": {{
    "id": "plan_XXX",
    "goal": "...",
    "approach": "High-level strategy (2-3 sentences)",
    "steps": [
      {{
        "id": 1,
        "action": "Action name",
        "tool": "tool_name",
        "parameters": {{}},
        "dependencies": [],
        "reason": "Why needed"
      }},
      ...
    ],
    "resources_required": {{}},
    "expected_time": 180,
    "reasoning": "Your reasoning (2-3 sentences)"
  }},
  "assumptions": [
    "Assumption 1",
    "Assumption 2"
  ],
  "alternatives_considered": "Brief mention of other approaches"
}}
"#,
            goal.description,
            analysis.player_info.position,
            analysis.player_info.inventory.len(),
            analysis.research_status.completed.len(),
            analysis.existing_zones.len(),
            analysis.existing_production.len(),
            requirements.materials.len(),
            requirements.technologies.len(),
            requirements.locations.len(),
            self.format_production_chain(&requirements.production_chain),
        )
    }

    /// Parse plan from LLM response
    fn parse_plan(&self, response: &str, goal: &Goal) -> Result<Plan> {
        // Extract JSON from response
        let json_str = if let Some(start) = response.find('{') {
            if let Some(end) = response.rfind('}') {
                &response[start..=end]
            } else {
                bail!("Invalid JSON in response");
            }
        } else {
            bail!("No JSON found in response");
        };

        let parsed: serde_json::Value = serde_json::from_str(json_str)?;

        // Extract plan
        let plan_data = &parsed["plan"];

        let steps: Vec<PlanStep> = plan_data["steps"]
            .as_array()
            .ok_or_else(|| anyhow!("Steps must be array"))?
            .iter()
            .map(|s| self.parse_step(s))
            .collect::<Result<Vec<_>>>()?;

        let resources_required: std::collections::HashMap<String, u32> = plan_data["resources_required"]
            .as_object()
            .map(|obj| {
                obj.iter()
                    .filter_map(|(k, v)| Some((k.clone(), v.as_u64()? as u32)))
                    .collect()
            })
            .unwrap_or_default();

        Ok(Plan {
            id: plan_data["id"].as_str().unwrap_or("plan_unknown").to_string(),
            goal: goal.description.clone(),
            approach: plan_data["approach"].as_str().unwrap_or("").to_string(),
            steps,
            resources_required,
            expected_time: plan_data["expected_time"].as_u64().unwrap_or(300) as u32,
            reasoning: plan_data["reasoning"].as_str().unwrap_or("").to_string(),
            assumptions: parsed["assumptions"]
                .as_array()
                .map(|arr| {
                    arr.iter()
                        .filter_map(|v| v.as_str().map(String::from))
                        .collect()
                })
                .unwrap_or_default(),
        })
    }

    /// Parse individual step
    fn parse_step(&self, step_data: &serde_json::Value) -> Result<PlanStep> {
        Ok(PlanStep {
            id: step_data["id"].as_u64().ok_or_else(|| anyhow!("Step needs id"))? as u32,
            action: step_data["action"].as_str().ok_or_else(|| anyhow!("Step needs action"))?.to_string(),
            tool: step_data["tool"].as_str().ok_or_else(|| anyhow!("Step needs tool"))?.to_string(),
            parameters: step_data["parameters"].clone(),
            dependencies: step_data["dependencies"]
                .as_array()
                .map(|arr| {
                    arr.iter()
                        .filter_map(|v| v.as_u64().map(|n| n as u32))
                        .collect()
                })
                .unwrap_or_default(),
            reason: step_data["reason"].as_str().unwrap_or("").to_string(),
        })
    }

    /// Validate plan before submitting
    async fn validate_plan(&self, plan: &Plan) -> Result<()> {
        // Check that all dependencies are valid
        for step in &plan.steps {
            for dep_id in &step.dependencies {
                if !plan.steps.iter().any(|s| s.id == *dep_id) {
                    bail!("Step {} depends on non-existent step {}", step.id, dep_id);
                }
            }
        }

        // Check that steps form a valid DAG (no cycles)
        self.check_no_cycles(plan)?;

        Ok(())
    }

    /// Check for dependency cycles
    fn check_no_cycles(&self, plan: &Plan) -> Result<()> {
        // Simple DFS-based cycle detection
        // (In real implementation, use proper graph algorithm)

        for step in &plan.steps {
            let mut visited = std::collections::HashSet::new();
            let mut stack = std::collections::HashSet::new();

            if self.has_cycle(step.id, plan, &mut visited, &mut stack) {
                bail!("Plan has dependency cycle involving step {}", step.id);
            }
        }

        Ok(())
    }

    fn has_cycle(
        &self,
        step_id: u32,
        plan: &Plan,
        visited: &mut std::collections::HashSet<u32>,
        stack: &mut std::collections::HashSet<u32>,
    ) -> bool {
        if stack.contains(&step_id) {
            return true;
        }
        if visited.contains(&step_id) {
            return false;
        }

        visited.insert(step_id);
        stack.insert(step_id);

        if let Some(step) = plan.steps.iter().find(|s| s.id == step_id) {
            for dep_id in &step.dependencies {
                if self.has_cycle(*dep_id, plan, visited, stack) {
                    return true;
                }
            }
        }

        stack.remove(&step_id);
        false
    }

    /// Revise plan based on feedback
    pub async fn revise_plan(&mut self, feedback: &str) -> Result<Plan> {
        let current_plan = self.state.get_plan().await
            .ok_or_else(|| anyhow!("No plan to revise"))?;

        let goal = self.state.get_goal().await
            .ok_or_else(|| anyhow!("No goal"))?;

        info!("Planner revising plan based on feedback: {}", feedback);

        // Build revision prompt
        let prompt = format!(
            r#"You are the Planner. Revise the plan based on feedback.

CURRENT PLAN:
{}

FEEDBACK FROM OVERSEER:
{}

YOUR TASK:
1. Understand the specific issue
2. Query additional data if needed
3. Revise the plan to address concerns
4. Explain what changed and why

Respond with the revised plan in the same JSON format as before,
plus a "changes" field explaining what was modified.
"#,
            serde_json::to_string_pretty(&current_plan).unwrap(),
            feedback,
        );

        // Call LLM
        let response = self.llm_agent.execute(&prompt).await?;

        // Parse revised plan
        let mut revised_plan = self.parse_plan(&response, &goal)?;
        revised_plan.id = format!("{}_v2", current_plan.id);

        // Validate
        self.validate_plan(&revised_plan).await?;

        // Update shared state
        self.state.set_plan(revised_plan.clone()).await?;

        info!("Planner revised plan: {}", revised_plan.id);

        Ok(revised_plan)
    }

    // Helper methods for state analysis

    async fn query_existing_zones(&self) -> Result<Vec<Zone>> {
        // Query Neo4j for existing zones
        // (Use graph tools)
        Ok(vec![])
    }

    async fn query_existing_production(&self, goal: &Goal) -> Result<Vec<String>> {
        // Query what's already producing
        Ok(vec![])
    }

    fn identify_gaps(
        &self,
        goal: &Goal,
        player_info: &PlayerInfo,
        existing: &[String],
    ) -> Result<Vec<String>> {
        // Identify what's missing
        Ok(vec![])
    }

    async fn trace_production_chain(&self, item: &str) -> Result<ProductionChain> {
        // Query graph for production chain
        let chain = self.state.graph.trace_production_chain(item).await?;
        Ok(chain)
    }

    fn calculate_materials(
        &self,
        goal: &Goal,
        chain: &Option<ProductionChain>,
    ) -> Result<Vec<MaterialRequirement>> {
        // Calculate what materials are needed
        Ok(vec![])
    }

    async fn identify_required_techs(
        &self,
        goal: &Goal,
        materials: &[MaterialRequirement],
    ) -> Result<Vec<String>> {
        // Check which technologies are needed
        Ok(vec![])
    }

    async fn find_suitable_locations(
        &self,
        goal: &Goal,
        analysis: &StateAnalysis,
    ) -> Result<Vec<Location>> {
        // Find good locations for building
        Ok(vec![])
    }

    fn extract_target_item(&self, goal: &Goal) -> Result<Option<String>> {
        // Parse goal to find target item (if any)
        // Example: "Automate iron plate production" → "iron-plate"
        Ok(None)
    }

    fn format_production_chain(&self, chain: &Option<ProductionChain>) -> String {
        if let Some(chain) = chain {
            format!("{:?}", chain)
        } else {
            "No production chain".to_string()
        }
    }
}

#[derive(Debug, Clone)]
struct StateAnalysis {
    player_info: PlayerInfo,
    research_status: ResearchStatus,
    existing_zones: Vec<Zone>,
    existing_production: Vec<String>,
    gaps: Vec<String>,
}

#[derive(Debug, Clone)]
struct Requirements {
    materials: Vec<MaterialRequirement>,
    technologies: Vec<String>,
    locations: Vec<Location>,
    production_chain: Option<ProductionChain>,
}

#[derive(Debug, Clone)]
struct PlanRecord {
    plan: Plan,
    goal: Goal,
    timestamp: chrono::DateTime<chrono::Utc>,
    outcome: Option<PlanOutcome>,
}

#[derive(Debug, Clone)]
enum PlanOutcome {
    Approved,
    Rejected { reason: String },
    Revised { revision_count: u32 },
}

/// Load planner system prompt
fn load_planner_prompt() -> Result<String> {
    // Load from AGENT_PERSONAS.md
    Ok(include_str!("../../../docs/guides/AGENT_PERSONAS.md")
        .lines()
        .skip_while(|line| !line.contains("## Agent 2: Planner Agent"))
        .skip(1)
        .take_while(|line| !line.contains("## Agent 3:"))
        .collect::<Vec<_>>()
        .join("\n"))
}
```

---

## Testing

### Unit Tests

```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_planner_creation() {
        let state = create_test_shared_state().await;
        let planner = PlannerAgent::new(state).unwrap();

        assert_eq!(planner.llm_agent.name(), "planner");
    }

    #[tokio::test]
    async fn test_plan_validation_catches_invalid_dependency() {
        let state = create_test_shared_state().await;
        let planner = PlannerAgent::new(state).unwrap();

        let mut plan = create_test_plan();
        plan.steps.push(PlanStep {
            id: 3,
            action: "test".to_string(),
            tool: "test".to_string(),
            parameters: json!({}),
            dependencies: vec![999], // Invalid dependency
            reason: "test".to_string(),
        });

        let result = planner.validate_plan(&plan).await;
        assert!(result.is_err());
    }

    #[tokio::test]
    async fn test_plan_validation_catches_cycle() {
        let state = create_test_shared_state().await;
        let planner = PlannerAgent::new(state).unwrap();

        let plan = Plan {
            id: "test".to_string(),
            goal: "test".to_string(),
            approach: "test".to_string(),
            steps: vec![
                PlanStep {
                    id: 1,
                    action: "step1".to_string(),
                    tool: "test".to_string(),
                    parameters: json!({}),
                    dependencies: vec![2], // Depends on 2
                    reason: "test".to_string(),
                },
                PlanStep {
                    id: 2,
                    action: "step2".to_string(),
                    tool: "test".to_string(),
                    parameters: json!({}),
                    dependencies: vec![1], // Depends on 1 (cycle!)
                    reason: "test".to_string(),
                },
            ],
            resources_required: std::collections::HashMap::new(),
            expected_time: 60,
            reasoning: "test".to_string(),
            assumptions: vec![],
        };

        let result = planner.validate_plan(&plan).await;
        assert!(result.is_err());
    }
}
```

---

## Definition of Done

- [ ] Planner agent structure implemented
- [ ] System prompt loaded from AGENT_PERSONAS.md
- [ ] State analysis works (queries game state)
- [ ] Requirement calculation works
- [ ] Plan creation generates valid plans
- [ ] Plan validation catches errors
- [ ] Revision handling works
- [ ] Integration with SharedState complete
- [ ] Tool access verified
- [ ] All unit tests pass
- [ ] Integration tests pass
- [ ] Documentation complete
- [ ] Code follows guidelines

---

## Notes

### Plan Quality

Good plans are:
- **Specific**: "Place 8 stone furnaces at (100,50)" not "Build furnaces"
- **Complete**: All prerequisites included
- **Practical**: Can be executed with current tech
- **Clear**: Executor can follow without guessing

### State Analysis is Critical

Planner MUST query before planning:
- Don't assume items in inventory
- Don't assume tech is unlocked
- Don't assume locations are clear
- Verify everything

### Handling Revisions

When revising:
- Understand the specific issue
- Query additional data if needed
- Make targeted changes (not complete rewrite)
- Explain what changed

---

## References
- `docs/guides/AGENT_PERSONAS.md` - Planner persona
- `docs/guides/MULTI_AGENT_WORKFLOW.md` - Workflow details
- `5-2-shared-state-tool-registry.md` - Tool access
- `5-3-overseer-agent.md` - Overseer interface
- `5-6-executor-agent.md` - Executor requirements
