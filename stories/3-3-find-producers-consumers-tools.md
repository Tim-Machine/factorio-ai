# Story 3-3: Implement find_producers and find_consumers Tools

## Overview
Implement graph tools to find all buildings producing or consuming specific items.

**Phase**: 3 - First Production Chain
**Estimated Effort**: 4-6 hours
**Depends On**: 3-2 (trace_production_chain)
**Blocks**: 3-4 (Production Planning Logic)

---

## Description

Implement `find_producers` and `find_consumers` tools that query the Neo4j graph to locate all buildings that produce or consume a specific item. These tools enable the AI to understand current production/consumption capacity, identify inefficiencies, and plan expansions.

### Why This Matters
- AI needs to find "where is X being made?"
- Critical for production capacity analysis
- Enables bottleneck identification (consumers > producers)
- Foundation for production balancing
- Helps locate specific machines for optimization

---

## Tasks

### Neo4j Query Development
- [ ] Design query for finding all producers
- [ ] Design query for finding all consumers
- [ ] Include production/consumption rates
- [ ] Filter by zone (optional)
- [ ] Include building status and efficiency
- [ ] Aggregate total rates

### Rust (Agent Server)
- [ ] Implement find_producers function
- [ ] Implement find_consumers function
- [ ] Create ProducerInfo and ConsumerInfo structs
- [ ] Calculate aggregate statistics
- [ ] Add zone filtering
- [ ] Add to tool registry

### Response Formatting
- [ ] List all relevant buildings
- [ ] Include position and zone
- [ ] Show current status
- [ ] Calculate totals and averages
- [ ] Sort by rate or efficiency

---

## Acceptance Criteria

### Must Have
- ✅ find_producers returns all buildings producing item
- ✅ find_consumers returns all buildings consuming item
- ✅ Includes production/consumption rates
- ✅ Shows building status (working, idle, no-input, etc.)
- ✅ Can filter by zone
- ✅ Calculates total and average rates
- ✅ Response matches TOOL_SPECIFICATION.md

### Should Have
- ✅ Shows efficiency for each building
- ✅ Shows input buffer levels (for consumers)
- ✅ Shows recipe being crafted
- ✅ Sorts by rate or efficiency
- ✅ Includes position data

### Nice to Have
- ✅ Shows connection graph (which producer feeds which consumer)
- ✅ Highlights bottlenecks (starved consumers)
- ✅ Shows idle buildings (no demand)
- ✅ Groups by zone

---

## Success Criteria

**Functional**:
- Accurately finds all producers/consumers
- Rates calculated correctly
- Zone filtering works properly
- Status information accurate

**Quality**:
- Clear, structured output
- Handles no results gracefully
- Consistent with graph state
- Idempotent queries

**Performance**:
- Query completes < 50ms
- Handles large factories (100+ buildings per item)
- Efficient aggregations
- Optimized with indexes

---

## Implementation Guide

### Neo4j Queries

`agent_server/src/graph/producers_consumers.rs`:
```cypher
// Find all producers of an item
MATCH (b:Building)-[p:PRODUCES]->(i:Item {name: $item_name})
WHERE b.status IN ['working', 'idle', 'no-input', 'no-fuel', 'output-full']
OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone)
OPTIONAL MATCH (b)-[:USES_RECIPE]->(r:Recipe)
RETURN b.id as entity_id,
       b.type as type,
       b.name as name,
       b.x as position_x,
       b.y as position_y,
       b.status as status,
       z.name as zone,
       r.name as recipe,
       p.rate as rate,
       p.efficiency as efficiency,
       b.uptime as uptime
ORDER BY p.rate DESC
```

```cypher
// Find all consumers of an item
MATCH (b:Building)-[c:CONSUMES]->(i:Item {name: $item_name})
WHERE b.status IN ['working', 'idle', 'no-input', 'no-fuel', 'output-full']
OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone)
OPTIONAL MATCH (b)-[:USES_RECIPE]->(r:Recipe)
RETURN b.id as entity_id,
       b.type as type,
       b.name as name,
       b.x as position_x,
       b.y as position_y,
       b.status as status,
       z.name as zone,
       r.name as recipe,
       c.rate as consumption_rate,
       c.required_rate as required_rate,
       c.satisfied as satisfied,
       b.input_count as input_buffer
ORDER BY c.rate DESC
```

### Rust Implementation

`agent_server/src/graph/producers_consumers.rs`:
```rust
use neo4rs::{Graph, Query};
use anyhow::Result;

pub struct ProducerConsumerQuery {
    graph: Graph,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindProducersResult {
    pub item_name: String,
    pub producers: Vec<ProducerInfo>,
    pub total_count: usize,
    pub total_rate: f64,
    pub average_efficiency: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProducerInfo {
    pub entity_id: u64,
    #[serde(rename = "type")]
    pub entity_type: String,
    pub name: String,
    pub position: Position,
    pub zone: Option<String>,
    pub status: String,
    pub recipe: Option<String>,
    pub rate: f64,
    pub efficiency: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindConsumersResult {
    pub item_name: String,
    pub consumers: Vec<ConsumerInfo>,
    pub total_count: usize,
    pub total_consumption_rate: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConsumerInfo {
    pub entity_id: u64,
    #[serde(rename = "type")]
    pub entity_type: String,
    pub name: String,
    pub recipe: String,
    pub position: Position,
    pub zone: Option<String>,
    pub status: String,
    pub consumption_rate: f64,
    pub required_rate: f64,
    pub satisfied: bool,
    pub input_buffer: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Position {
    pub x: f64,
    pub y: f64,
}

impl ProducerConsumerQuery {
    pub fn new(graph: Graph) -> Self {
        Self { graph }
    }

    /// Find all buildings producing a specific item
    pub async fn find_producers(
        &self,
        item_name: &str,
        zone: Option<&str>,
    ) -> Result<FindProducersResult> {
        let mut query_str = r#"
            MATCH (b:Building)-[p:PRODUCES]->(i:Item {name: $item_name})
            WHERE b.status IN ['working', 'idle', 'no-input', 'no-fuel', 'output-full']
        "#.to_string();

        // Add zone filter if specified
        if zone.is_some() {
            query_str.push_str(r#"
            MATCH (b)-[:LOCATED_IN]->(z:Zone {name: $zone})
            "#);
        } else {
            query_str.push_str(r#"
            OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone)
            "#);
        }

        query_str.push_str(r#"
            OPTIONAL MATCH (b)-[:USES_RECIPE]->(r:Recipe)
            RETURN b.id as entity_id,
                   b.type as type,
                   b.name as name,
                   b.x as position_x,
                   b.y as position_y,
                   b.status as status,
                   z.name as zone,
                   r.name as recipe,
                   p.rate as rate,
                   p.efficiency as efficiency
            ORDER BY p.rate DESC
        "#);

        let mut query = Query::new(query_str)
            .param("item_name", item_name);

        if let Some(zone_name) = zone {
            query = query.param("zone", zone_name);
        }

        let mut result = self.graph.execute(query).await?;
        let mut producers = Vec::new();

        while let Some(row) = result.next().await? {
            producers.push(ProducerInfo {
                entity_id: row.get::<i64>("entity_id")? as u64,
                entity_type: row.get("type")?,
                name: row.get("name")?,
                position: Position {
                    x: row.get("position_x")?,
                    y: row.get("position_y")?,
                },
                zone: row.get::<Option<String>>("zone")?,
                status: row.get("status")?,
                recipe: row.get::<Option<String>>("recipe")?,
                rate: row.get("rate")?,
                efficiency: row.get("efficiency")?,
            });
        }

        // Calculate aggregates
        let total_count = producers.len();
        let total_rate: f64 = producers.iter().map(|p| p.rate).sum();
        let average_efficiency = if total_count > 0 {
            producers.iter().map(|p| p.efficiency).sum::<f64>() / total_count as f64
        } else {
            0.0
        };

        Ok(FindProducersResult {
            item_name: item_name.to_string(),
            producers,
            total_count,
            total_rate,
            average_efficiency,
        })
    }

    /// Find all buildings consuming a specific item
    pub async fn find_consumers(
        &self,
        item_name: &str,
        zone: Option<&str>,
    ) -> Result<FindConsumersResult> {
        let mut query_str = r#"
            MATCH (b:Building)-[c:CONSUMES]->(i:Item {name: $item_name})
            WHERE b.status IN ['working', 'idle', 'no-input', 'no-fuel', 'output-full']
        "#.to_string();

        // Add zone filter if specified
        if zone.is_some() {
            query_str.push_str(r#"
            MATCH (b)-[:LOCATED_IN]->(z:Zone {name: $zone})
            "#);
        } else {
            query_str.push_str(r#"
            OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone)
            "#);
        }

        query_str.push_str(r#"
            OPTIONAL MATCH (b)-[:USES_RECIPE]->(r:Recipe)
            RETURN b.id as entity_id,
                   b.type as type,
                   b.name as name,
                   b.x as position_x,
                   b.y as position_y,
                   b.status as status,
                   z.name as zone,
                   r.name as recipe,
                   c.rate as consumption_rate,
                   c.required_rate as required_rate,
                   c.satisfied as satisfied,
                   b.input_count as input_buffer
            ORDER BY c.rate DESC
        "#);

        let mut query = Query::new(query_str)
            .param("item_name", item_name);

        if let Some(zone_name) = zone {
            query = query.param("zone", zone_name);
        }

        let mut result = self.graph.execute(query).await?;
        let mut consumers = Vec::new();

        while let Some(row) = result.next().await? {
            consumers.push(ConsumerInfo {
                entity_id: row.get::<i64>("entity_id")? as u64,
                entity_type: row.get("type")?,
                name: row.get("name")?,
                recipe: row.get::<Option<String>>("recipe")?.unwrap_or_default(),
                position: Position {
                    x: row.get("position_x")?,
                    y: row.get("position_y")?,
                },
                zone: row.get::<Option<String>>("zone")?,
                status: row.get("status")?,
                consumption_rate: row.get("consumption_rate")?,
                required_rate: row.get("required_rate")?,
                satisfied: row.get("satisfied")?,
                input_buffer: row.get::<i64>("input_buffer")? as u32,
            });
        }

        // Calculate aggregates
        let total_count = consumers.len();
        let total_consumption_rate: f64 = consumers.iter().map(|c| c.consumption_rate).sum();

        Ok(FindConsumersResult {
            item_name: item_name.to_string(),
            consumers,
            total_count,
            total_consumption_rate,
        })
    }

    /// Find production balance (producers vs consumers)
    pub async fn get_production_balance(
        &self,
        item_name: &str,
    ) -> Result<ProductionBalance> {
        let producers = self.find_producers(item_name, None).await?;
        let consumers = self.find_consumers(item_name, None).await?;

        let net_production = producers.total_rate - consumers.total_consumption_rate;
        let is_balanced = net_production.abs() < 0.1;  // Within 0.1 items/sec
        let is_shortage = net_production < -0.1;
        let is_surplus = net_production > 0.1;

        Ok(ProductionBalance {
            item_name: item_name.to_string(),
            production_rate: producers.total_rate,
            consumption_rate: consumers.total_consumption_rate,
            net_production,
            is_balanced,
            is_shortage,
            is_surplus,
        })
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionBalance {
    pub item_name: String,
    pub production_rate: f64,
    pub consumption_rate: f64,
    pub net_production: f64,
    pub is_balanced: bool,
    pub is_shortage: bool,
    pub is_surplus: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindProducersParams {
    pub item_name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub zone: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FindConsumersParams {
    pub item_name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub zone: Option<String>,
}
```

### Tool Registration

`agent_server/src/tools/mod.rs`:
```rust
pub async fn register_producer_consumer_tools(registry: &mut ToolRegistry, graph: Graph) {
    let query = Arc::new(ProducerConsumerQuery::new(graph));

    // find_producers tool
    registry.register_tool(Tool {
        name: "find_producers".to_string(),
        description: "Find all buildings currently producing a specific item".to_string(),
        parameters: serde_json::json!({
            "type": "object",
            "properties": {
                "item_name": {
                    "type": "string",
                    "description": "Item name (e.g., 'iron-plate')"
                },
                "zone": {
                    "type": "string",
                    "description": "Optional: Filter by zone name"
                }
            },
            "required": ["item_name"]
        }),
        handler: Arc::new({
            let query = query.clone();
            move |params| {
                let query = query.clone();
                Box::pin(async move {
                    let params: FindProducersParams = serde_json::from_value(params)?;
                    let result = query.find_producers(&params.item_name, params.zone.as_deref()).await?;
                    Ok(serde_json::to_value(result)?)
                })
            }
        }),
    });

    // find_consumers tool
    registry.register_tool(Tool {
        name: "find_consumers".to_string(),
        description: "Find all buildings currently consuming a specific item".to_string(),
        parameters: serde_json::json!({
            "type": "object",
            "properties": {
                "item_name": {
                    "type": "string",
                    "description": "Item name (e.g., 'iron-plate')"
                },
                "zone": {
                    "type": "string",
                    "description": "Optional: Filter by zone name"
                }
            },
            "required": ["item_name"]
        }),
        handler: Arc::new({
            let query = query.clone();
            move |params| {
                let query = query.clone();
                Box::pin(async move {
                    let params: FindConsumersParams = serde_json::from_value(params)?;
                    let result = query.find_consumers(&params.item_name, params.zone.as_deref()).await?;
                    Ok(serde_json::to_value(result)?)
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
// Create test data
CREATE (ironPlate:Item {name: 'iron-plate'})
CREATE (ironGear:Item {name: 'iron-gear-wheel'})

CREATE (furnace1:Building:Furnace {
    id: 1001, type: 'stone-furnace', name: 'stone-furnace',
    x: 100.0, y: 50.0, status: 'working'
})
CREATE (furnace2:Building:Furnace {
    id: 1002, type: 'stone-furnace', name: 'stone-furnace',
    x: 103.0, y: 50.0, status: 'no-fuel'
})
CREATE (assembler:Building:Assembler {
    id: 2001, type: 'assembling-machine-1', name: 'assembling-machine-1',
    x: 110.0, y: 55.0, status: 'working', input_count: 8
})

CREATE (zone:Zone {name: 'Iron Smelting'})
CREATE (furnace1)-[:LOCATED_IN]->(zone)
CREATE (furnace2)-[:LOCATED_IN]->(zone)

CREATE (furnace1)-[:PRODUCES {rate: 1.0, efficiency: 0.95}]->(ironPlate)
CREATE (furnace2)-[:PRODUCES {rate: 0.0, efficiency: 0.0}]->(ironPlate)
CREATE (assembler)-[:CONSUMES {rate: 4.0, required_rate: 4.0, satisfied: true}]->(ironPlate)

// Query producers
MATCH (b:Building)-[p:PRODUCES]->(i:Item {name: 'iron-plate'})
OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone)
RETURN b, p, z

// Query consumers
MATCH (b:Building)-[c:CONSUMES]->(i:Item {name: 'iron-plate'})
OPTIONAL MATCH (b)-[:LOCATED_IN]->(z:Zone)
RETURN b, c, z
```

### Integration Test

`agent_server/tests/producers_consumers_test.rs`:
```rust
#[tokio::test]
async fn test_find_producers() {
    let graph = create_test_graph().await;
    let query = ProducerConsumerQuery::new(graph.clone());

    // Create test data
    setup_iron_production_test_data(&graph).await;

    // Find all iron plate producers
    let result = query.find_producers("iron-plate", None)
        .await
        .unwrap();

    assert_eq!(result.item_name, "iron-plate");
    assert_eq!(result.total_count, 2);
    assert!(result.total_rate > 0.0);
    assert!(result.average_efficiency > 0.0);

    // Verify producer details
    let working = result.producers.iter()
        .find(|p| p.entity_id == 1001)
        .unwrap();
    assert_eq!(working.status, "working");
    assert!(working.rate > 0.0);

    let idle = result.producers.iter()
        .find(|p| p.entity_id == 1002)
        .unwrap();
    assert_eq!(idle.status, "no-fuel");
    assert_eq!(idle.rate, 0.0);
}

#[tokio::test]
async fn test_find_consumers() {
    let graph = create_test_graph().await;
    let query = ProducerConsumerQuery::new(graph.clone());

    // Create test data
    setup_iron_consumption_test_data(&graph).await;

    // Find all iron plate consumers
    let result = query.find_consumers("iron-plate", None)
        .await
        .unwrap();

    assert_eq!(result.item_name, "iron-plate");
    assert_eq!(result.total_count, 1);
    assert!(result.total_consumption_rate > 0.0);

    let consumer = &result.consumers[0];
    assert_eq!(consumer.entity_id, 2001);
    assert_eq!(consumer.recipe, "iron-gear-wheel");
    assert!(consumer.satisfied);
}

#[tokio::test]
async fn test_zone_filtering() {
    let graph = create_test_graph().await;
    let query = ProducerConsumerQuery::new(graph.clone());

    setup_multi_zone_test_data(&graph).await;

    // Find producers only in specific zone
    let result = query.find_producers("iron-plate", Some("Iron Smelting"))
        .await
        .unwrap();

    assert!(result.total_count > 0);
    for producer in &result.producers {
        assert_eq!(producer.zone.as_ref().unwrap(), "Iron Smelting");
    }
}

#[tokio::test]
async fn test_production_balance() {
    let graph = create_test_graph().await;
    let query = ProducerConsumerQuery::new(graph.clone());

    setup_balanced_production_test_data(&graph).await;

    let balance = query.get_production_balance("iron-plate")
        .await
        .unwrap();

    assert_eq!(balance.item_name, "iron-plate");
    assert!(balance.is_balanced || balance.is_surplus || balance.is_shortage);
    assert_eq!(balance.net_production, balance.production_rate - balance.consumption_rate);
}
```

---

## Definition of Done

- [ ] find_producers query works correctly
- [ ] find_consumers query works correctly
- [ ] Zone filtering works
- [ ] Aggregated statistics calculated correctly
- [ ] Rust implementation handles all fields
- [ ] Both tools registered and callable
- [ ] Response matches TOOL_SPECIFICATION.md format
- [ ] Manual tests pass
- [ ] Integration tests pass
- [ ] Performance < 50ms per query
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Producer Status Meanings
- **working**: Actively producing (has inputs, power, not backed up)
- **idle**: Can work but nothing to do
- **no-input**: Waiting for input items
- **no-fuel**: Needs fuel (burner machines)
- **output-full**: Output inventory full (backed up)
- **no-power**: Insufficient electricity

### Consumer Satisfaction
- **satisfied = true**: Getting enough input to run at full speed
- **satisfied = false**: Starved for input (bottleneck)
- **input_buffer**: Items waiting in input slots
- **consumption_rate**: Actual current consumption
- **required_rate**: Theoretical max consumption

### Zone Filtering Use Cases
- Analyze specific production area
- Check zone capacity
- Identify zone bottlenecks
- Plan zone expansions

### Performance Considerations
- Index on Item.name for fast item lookup
- Index on Building.status for filtering
- OPTIONAL MATCH for zones (not all buildings assigned)
- Limit results for very large factories

### Production Balance Analysis
- **Balanced**: Production ≈ Consumption (±0.1/s)
- **Surplus**: Production > Consumption (excess, may back up)
- **Shortage**: Production < Consumption (bottleneck, consumers starved)

### Edge Cases
- Item not produced anywhere (returns empty list)
- Item not consumed anywhere (returns empty list)
- All producers idle/offline (total_rate = 0)
- Buildings not assigned to zones (zone = null)
- Multiple recipes produce/consume same item

---

## References
- `TOOL_SPECIFICATION.md` - find_producers/consumers specification (offset 1112-1216)
- `NEO4J_SCHEMA.md` - Building, Item, PRODUCES, CONSUMES relationships
- `3-2-trace-production-chain-tool.md` - Related production chain analysis
- `.claude-rust.md` - Neo4j query patterns
- Neo4j Aggregation Docs: https://neo4j.com/docs/cypher-manual/current/functions/aggregating/
