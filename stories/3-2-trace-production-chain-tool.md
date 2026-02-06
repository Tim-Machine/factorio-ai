# Story 3-2: Implement trace_production_chain Tool

## Overview
Implement graph tool to trace complete production chain from raw resources to target item.

**Phase**: 3 - First Production Chain
**Estimated Effort**: 8-10 hours
**Depends On**: 3-1 (Zone Management)
**Blocks**: 3-3 (find_producers/consumers), 3-4 (Production Planning)

---

## Description

Implement the `trace_production_chain` tool that traverses the Neo4j graph to discover the complete dependency chain for producing any item. The tool follows PRODUCES, CONSUMES, USES_RECIPE, and RECIPE_PRODUCES/CONSUMES relationships to build a multi-level production tree from raw resources (ore, oil) up to the target item.

### Why This Matters
- AI needs to understand "what's required to make X"
- Foundation for production planning
- Enables dependency analysis (missing production steps)
- Critical for identifying bottlenecks
- Allows production rate calculations across chains

---

## Tasks

### Neo4j Query Development
- [ ] Design recursive Cypher query for production chain
- [ ] Handle cyclic dependencies (modules requiring modules)
- [ ] Calculate production rates at each level
- [ ] Identify missing producers (gaps in chain)
- [ ] Optimize query performance

### Rust (Agent Server)
- [ ] Implement ProductionChainTracer struct
- [ ] Implement trace_production_chain function
- [ ] Parse chain into structured levels
- [ ] Calculate aggregate production rates
- [ ] Detect completeness (all dependencies satisfied)
- [ ] Add to tool registry

### Data Structures
- [ ] ChainLevel struct (items at same dependency depth)
- [ ] ProducerInfo struct (buildings producing item)
- [ ] ProductionChain struct (complete chain data)
- [ ] Handle probabilistic recipes (mining, oil processing)

---

## Acceptance Criteria

### Must Have
- ✅ Traces complete chain from resources to target item
- ✅ Returns structured levels (0=target, increasing depth=more upstream)
- ✅ Lists all buildings producing each item
- ✅ Includes production rates at each stage
- ✅ Identifies missing production (items with no producers)
- ✅ Handles cyclic dependencies gracefully
- ✅ Works for all craftable items
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Calculates bottleneck risk (production < consumption)
- ✅ Shows recipe efficiency (productivity modules)
- ✅ Filters by zone (only trace within specific areas)
- ✅ Respects max_depth parameter

### Nice to Have
- ✅ Visual ASCII tree representation
- ✅ Estimated time to produce N items
- ✅ Alternative production paths
- ✅ Resource requirements summary

---

## Success Criteria

**Functional**:
- Chain accurately represents production dependencies
- All producers correctly identified
- Production rates calculated correctly
- Missing production detected accurately

**Quality**:
- Clean, readable chain structure
- Handles edge cases (no producers, circular deps)
- Clear error messages
- Idempotent queries

**Performance**:
- Query completes < 100ms for typical chains
- Handles deep chains (10+ levels) efficiently
- Memory efficient for large factories
- Optimized Cypher queries

---

## Implementation Guide

### Neo4j Cypher Query

`agent_server/src/graph/production_chain.rs`:
```cypher
// Trace production chain for an item
MATCH (target:Item {name: $item_name})

// Find all recipes that produce this item
OPTIONAL MATCH (recipe:Recipe)-[rp:RECIPE_PRODUCES]->(target)

// Find buildings using these recipes
OPTIONAL MATCH (building:Building)-[:USES_RECIPE]->(recipe)
WHERE building.status IN ['working', 'idle', 'no-input', 'output-full']

// Get production rates
OPTIONAL MATCH (building)-[prod:PRODUCES]->(target)

WITH target, recipe, building, prod,
     collect(DISTINCT {
         recipe: recipe.name,
         machine_type: building.type,
         building_id: building.id,
         rate: prod.rate,
         efficiency: prod.efficiency
     }) as producers

// Now trace ingredients recursively
OPTIONAL MATCH (recipe)-[rc:RECIPE_CONSUMES]->(ingredient:Item)

RETURN target.name as item,
       producers,
       collect(DISTINCT ingredient.name) as ingredients
```

### Rust Implementation

`agent_server/src/graph/production_chain.rs`:
```rust
use neo4rs::{Graph, Query};
use anyhow::Result;
use std::collections::{HashMap, HashSet, VecDeque};

pub struct ProductionChainTracer {
    graph: Graph,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionChain {
    pub item_name: String,
    pub chain: Vec<ChainLevel>,
    pub complete: bool,
    pub missing_production: Vec<String>,
    pub total_depth: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ChainLevel {
    pub level: usize,
    pub item: String,
    pub produced_by: Vec<ProducerInfo>,
    pub requires: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProducerInfo {
    pub recipe: Option<String>,
    pub machine_type: String,
    pub buildings: Vec<u64>,
    pub rate: f64,  // Items per second (sum of all buildings)
}

impl ProductionChainTracer {
    pub fn new(graph: Graph) -> Self {
        Self { graph }
    }

    /// Trace complete production chain for an item
    pub async fn trace_production_chain(
        &self,
        item_name: &str,
        max_depth: Option<usize>,
    ) -> Result<ProductionChain> {
        let max_depth = max_depth.unwrap_or(10);

        let mut chain: Vec<ChainLevel> = Vec::new();
        let mut missing_production: Vec<String> = Vec::new();
        let mut visited: HashSet<String> = HashSet::new();
        let mut queue: VecDeque<(String, usize)> = VecDeque::new();

        // Start with target item at level 0
        queue.push_back((item_name.to_string(), 0));

        while let Some((current_item, level)) = queue.pop_front() {
            if level > max_depth {
                continue;
            }

            if visited.contains(&current_item) {
                continue;
            }
            visited.insert(current_item.clone());

            // Get production info for this item
            let level_data = self.get_item_production_info(&current_item).await?;

            // Check if item has any producers
            if level_data.produced_by.is_empty() {
                // Check if it's a raw resource (mined)
                let is_raw = self.is_raw_resource(&current_item).await?;
                if !is_raw {
                    missing_production.push(current_item.clone());
                }
            }

            // Add ingredients to queue (next level)
            for ingredient in &level_data.requires {
                if !visited.contains(ingredient) {
                    queue.push_back((ingredient.clone(), level + 1));
                }
            }

            chain.push(level_data);
        }

        // Sort chain by level
        chain.sort_by_key(|cl| cl.level);

        let complete = missing_production.is_empty();
        let total_depth = chain.iter().map(|cl| cl.level).max().unwrap_or(0);

        Ok(ProductionChain {
            item_name: item_name.to_string(),
            chain,
            complete,
            missing_production,
            total_depth,
        })
    }

    /// Get production info for a specific item
    async fn get_item_production_info(&self, item_name: &str) -> Result<ChainLevel> {
        let query = Query::new(
            r#"
            MATCH (item:Item {name: $item_name})

            // Find all buildings producing this item
            OPTIONAL MATCH (building:Building)-[p:PRODUCES]->(item)
            WHERE building.status IN ['working', 'idle', 'no-input', 'output-full']

            // Get recipe if exists
            OPTIONAL MATCH (building)-[:USES_RECIPE]->(recipe:Recipe)

            WITH item, building, recipe, p

            // Group by recipe and machine type
            WITH item,
                 recipe.name as recipe_name,
                 building.type as machine_type,
                 collect(building.id) as building_ids,
                 sum(p.rate) as total_rate
            WHERE recipe_name IS NOT NULL OR machine_type IS NOT NULL

            // Get ingredients for recipes
            OPTIONAL MATCH (recipe:Recipe {name: recipe_name})-[:RECIPE_CONSUMES]->(ingredient:Item)

            RETURN item.name as item_name,
                   collect(DISTINCT {
                       recipe: recipe_name,
                       machine_type: machine_type,
                       buildings: building_ids,
                       rate: total_rate
                   }) as producers,
                   collect(DISTINCT ingredient.name) as ingredients
            "#
        )
        .param("item_name", item_name);

        let mut result = self.graph.execute(query).await?;

        if let Some(row) = result.next().await? {
            let item: String = row.get("item_name")?;
            let producers: Vec<ProducerInfo> = row.get("producers")
                .unwrap_or_else(|_| Vec::new());
            let ingredients: Vec<String> = row.get("ingredients")
                .unwrap_or_else(|_| Vec::new())
                .into_iter()
                .filter(|s: &String| !s.is_empty())
                .collect();

            Ok(ChainLevel {
                level: 0,  // Will be set later
                item,
                produced_by: producers,
                requires: ingredients,
            })
        } else {
            // Item not in graph, return empty
            Ok(ChainLevel {
                level: 0,
                item: item_name.to_string(),
                produced_by: Vec::new(),
                requires: Vec::new(),
            })
        }
    }

    /// Check if item is a raw resource (ore, oil)
    async fn is_raw_resource(&self, item_name: &str) -> Result<bool> {
        let raw_resources = vec![
            "iron-ore", "copper-ore", "coal", "stone", "uranium-ore",
            "crude-oil", "water", "wood"
        ];
        Ok(raw_resources.contains(&item_name))
    }

    /// Get alternative production paths
    pub async fn get_alternative_recipes(
        &self,
        item_name: &str,
    ) -> Result<Vec<String>> {
        let query = Query::new(
            r#"
            MATCH (recipe:Recipe)-[:RECIPE_PRODUCES]->(item:Item {name: $item_name})
            RETURN recipe.name as recipe_name
            "#
        )
        .param("item_name", item_name);

        let mut result = self.graph.execute(query).await?;
        let mut recipes = Vec::new();

        while let Some(row) = result.next().await? {
            let recipe: String = row.get("recipe_name")?;
            recipes.push(recipe);
        }

        Ok(recipes)
    }

    /// Calculate total resource requirements
    pub fn calculate_resource_requirements(
        &self,
        chain: &ProductionChain,
        target_quantity: f64,
    ) -> HashMap<String, f64> {
        let mut requirements: HashMap<String, f64> = HashMap::new();

        // Start with target item
        requirements.insert(chain.item_name.clone(), target_quantity);

        // Work backwards through chain
        for level in &chain.chain {
            if let Some(needed) = requirements.get(&level.item).copied() {
                // Calculate ingredients needed
                for ingredient in &level.requires {
                    // Get recipe ratio (simplified - assumes 1:1 for now)
                    let ingredient_needed = needed;
                    *requirements.entry(ingredient.clone()).or_insert(0.0) += ingredient_needed;
                }
            }
        }

        requirements
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TraceProductionChainParams {
    pub item_name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub max_depth: Option<usize>,
}
```

### Tool Registration

`agent_server/src/tools/mod.rs`:
```rust
pub async fn register_production_chain_tools(registry: &mut ToolRegistry, graph: Graph) {
    let tracer = Arc::new(ProductionChainTracer::new(graph));

    registry.register_tool(Tool {
        name: "trace_production_chain".to_string(),
        description: "Trace complete production chain from resources to target item".to_string(),
        parameters: serde_json::json!({
            "type": "object",
            "properties": {
                "item_name": {
                    "type": "string",
                    "description": "Target item to trace (e.g., 'automation-science-pack')"
                },
                "max_depth": {
                    "type": "integer",
                    "description": "Maximum recursion depth (default: 10)"
                }
            },
            "required": ["item_name"]
        }),
        handler: Arc::new({
            let tracer = tracer.clone();
            move |params| {
                let tracer = tracer.clone();
                Box::pin(async move {
                    let params: TraceProductionChainParams = serde_json::from_value(params)?;
                    let chain = tracer.trace_production_chain(&params.item_name, params.max_depth).await?;
                    Ok(serde_json::to_value(chain)?)
                })
            }
        }),
    });
}
```

---

## Testing

### Manual Test in Neo4j Browser

```cypher
// Create test data for iron gear wheel production
CREATE (ironOre:Item:Ore {name: 'iron-ore'})
CREATE (ironPlate:Item:Plate {name: 'iron-plate'})
CREATE (ironGear:Item:Intermediate {name: 'iron-gear-wheel'})

CREATE (smeltRecipe:Recipe {name: 'iron-plate', energy_required: 3.2})
CREATE (gearRecipe:Recipe {name: 'iron-gear-wheel', energy_required: 0.5})

CREATE (smeltRecipe)-[:RECIPE_CONSUMES {amount: 1}]->(ironOre)
CREATE (smeltRecipe)-[:RECIPE_PRODUCES {amount: 1}]->(ironPlate)
CREATE (gearRecipe)-[:RECIPE_CONSUMES {amount: 2}]->(ironPlate)
CREATE (gearRecipe)-[:RECIPE_PRODUCES {amount: 1}]->(ironGear)

CREATE (furnace:Building:Furnace {id: 1001, type: 'stone-furnace'})
CREATE (assembler:Building:Assembler {id: 1002, type: 'assembling-machine-1'})

CREATE (furnace)-[:USES_RECIPE]->(smeltRecipe)
CREATE (assembler)-[:USES_RECIPE]->(gearRecipe)

CREATE (furnace)-[:PRODUCES {rate: 1.0, efficiency: 0.95}]->(ironPlate)
CREATE (assembler)-[:PRODUCES {rate: 2.0, efficiency: 1.0}]->(ironGear)

// Query production chain
MATCH (target:Item {name: 'iron-gear-wheel'})
OPTIONAL MATCH path = (target)<-[:RECIPE_PRODUCES*..10]-(upstream)
RETURN path
```

### Integration Test

`agent_server/tests/production_chain_test.rs`:
```rust
#[tokio::test]
async fn test_trace_iron_gear_production_chain() {
    let graph = create_test_graph().await;
    let tracer = ProductionChainTracer::new(graph);

    // Create test data (setup omitted for brevity)
    setup_iron_gear_test_data(&graph).await;

    // Trace production chain
    let chain = tracer.trace_production_chain("iron-gear-wheel", None)
        .await
        .unwrap();

    // Verify chain structure
    assert_eq!(chain.item_name, "iron-gear-wheel");
    assert!(chain.complete);
    assert_eq!(chain.missing_production.len(), 0);

    // Verify levels
    assert!(chain.chain.len() >= 3);  // gear -> plate -> ore

    // Level 0: iron-gear-wheel
    let level0 = chain.chain.iter().find(|l| l.level == 0).unwrap();
    assert_eq!(level0.item, "iron-gear-wheel");
    assert!(level0.produced_by.len() > 0);
    assert!(level0.requires.contains(&"iron-plate".to_string()));

    // Level 1: iron-plate
    let level1 = chain.chain.iter().find(|l| l.item == "iron-plate").unwrap();
    assert!(level1.requires.contains(&"iron-ore".to_string()));

    // Level 2: iron-ore (raw resource)
    let level2 = chain.chain.iter().find(|l| l.item == "iron-ore").unwrap();
    assert_eq!(level2.requires.len(), 0);  // No further dependencies
}

#[tokio::test]
async fn test_detect_missing_production() {
    let graph = create_test_graph().await;
    let tracer = ProductionChainTracer::new(graph);

    // Create item with missing producer
    setup_incomplete_chain(&graph).await;

    let chain = tracer.trace_production_chain("automation-science-pack", None)
        .await
        .unwrap();

    assert!(!chain.complete);
    assert!(chain.missing_production.len() > 0);
}
```

---

## Definition of Done

- [ ] Cypher query traces complete chain
- [ ] Handles cyclic dependencies
- [ ] Calculates production rates correctly
- [ ] Identifies missing producers
- [ ] Rust implementation parses chain correctly
- [ ] Tool registered and callable
- [ ] Response matches TOOL_SPECIFICATION.md format
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance < 100ms for typical chains
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Chain Levels
- **Level 0**: Target item (what we want to produce)
- **Level 1**: Direct ingredients
- **Level 2**: Ingredients of ingredients
- **Level N**: Raw resources (ore, oil, water)

### Cyclic Dependencies
- Some recipes require their own output (modules)
- Use visited set to prevent infinite loops
- Mark cycles in chain structure

### Production Rate Calculations
- Sum rates from all buildings producing item
- Account for efficiency (working vs max)
- Consider productivity modules (bonus output)
- Handle probabilistic outputs (mining, oil)

### Missing Production Detection
- Item has no PRODUCES relationships
- Item is not a raw resource
- Critical for planning (need to build producers)

### Edge Cases
- Item not in graph (never produced/unlocked)
- Multiple recipes produce same item (alternative paths)
- Recipes with multiple outputs (e.g., oil processing)
- Fluid vs item distinction
- Recipe requires items from different zones

### Performance Optimization
- Use indexes on Item.name
- Limit recursion depth (max_depth parameter)
- Cache frequently queried chains
- Batch queries where possible

---

## References
- `TOOL_SPECIFICATION.md` - trace_production_chain specification (offset 998-1109)
- `NEO4J_SCHEMA.md` - Recipe and Item schema
- `GOAL_LIFECYCLE.md` - Production planning workflows
- `.claude-rust.md` - Graph traversal patterns
- Neo4j Cypher Manual: https://neo4j.com/docs/cypher-manual/
