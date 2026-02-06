# Story 3-7: Implement Production Rate Monitoring

## Overview
Implement system to monitor and calculate production/consumption rates for items over time.

**Phase**: 3 - First Production Chain
**Estimated Effort**: 6-8 hours
**Depends On**: 3-3 (find_producers/consumers), 2-9 (Basic Graph Sync)
**Blocks**: 3-8 (Test Scenario: Iron Smelting)

---

## Description

Implement production rate monitoring that tracks item production and consumption over time, calculates rates (items per second/minute), detects trends, and identifies bottlenecks. This provides real-time visibility into factory performance and enables data-driven optimization decisions.

### Why This Matters
- AI needs to see "how fast are we making X?"
- Essential for capacity planning
- Identifies bottlenecks (production < consumption)
- Validates production goals are met
- Foundation for performance optimization
- Critical for autonomous decision-making

---

## Tasks

### Rate Tracking System
- [ ] Design rate tracking data structure
- [ ] Implement circular buffer for samples
- [ ] Calculate instantaneous rates
- [ ] Calculate moving averages (1m, 5m, 15m)
- [ ] Detect rate trends (increasing, stable, decreasing)
- [ ] Store rate history in Neo4j

### Lua (Mod)
- [ ] Track item production events
- [ ] Track item consumption events
- [ ] Aggregate production counts per tick
- [ ] Expose rate data via API endpoint
- [ ] Periodic rate calculation (every 60 ticks)

### Rust (Agent Server)
- [ ] Create ProductionRateMonitor struct
- [ ] Implement rate calculation logic
- [ ] Store time-series data
- [ ] Query rate history
- [ ] Create get_production_rate tool
- [ ] Add to tool registry

### Visualization Support
- [ ] Format rate data for graphs
- [ ] Calculate statistics (min, max, avg, stddev)
- [ ] Detect anomalies (sudden drops/spikes)

---

## Acceptance Criteria

### Must Have
- ✅ Tracks production rates for all items
- ✅ Tracks consumption rates for all items
- ✅ Calculates items per second/minute
- ✅ Stores rate history (last 15 minutes)
- ✅ Exposes rate query tool
- ✅ Updates rates periodically (every 1-5 seconds)
- ✅ Handles new items dynamically

### Should Have
- ✅ Calculates moving averages (smooth out spikes)
- ✅ Detects rate trends (up, down, stable)
- ✅ Identifies bottlenecks automatically
- ✅ Compares production vs consumption
- ✅ Per-building rate tracking

### Nice to Have
- ✅ Rate predictions (forecasting)
- ✅ Anomaly detection (unexpected changes)
- ✅ Historical rate analysis (longer periods)
- ✅ Export rate data (CSV, JSON)
- ✅ Visual charts/graphs

---

## Success Criteria

**Functional**:
- Rates accurate (match actual production)
- Updates timely (< 5 second lag)
- History preserved correctly
- Handles high production rates (1000+ items/min)

**Quality**:
- Clean time-series data
- Efficient storage
- Minimal performance impact
- Clear API design

**Performance**:
- Rate calculation < 10ms
- Minimal memory usage (circular buffer)
- Negligible game performance impact
- Query response < 50ms

---

## Implementation Guide

### Lua Implementation

`control.lua`:
```lua
-- Initialize rate tracking on mod load
script.on_init(function()
    global.production_rates = global.production_rates or {}
    global.production_samples = global.production_samples or {}
end)

-- Track production events
script.on_event(defines.events.on_player_mined_entity, function(event)
    if event.entity and event.entity.valid then
        -- Track items produced by mining
        local products = event.entity.prototype.mineable_properties.products
        for _, product in ipairs(products) do
            track_production(product.name, product.amount or 1)
        end
    end
end)

script.on_event(defines.events.on_entity_died, function(event)
    -- Track entity destruction
    -- (not production, but affects inventory)
end)

-- Track crafting completions
script.on_event(defines.events.on_player_crafted_item, function(event)
    track_production(event.item_stack.name, event.item_stack.count)
end)

-- Track machine production (polling approach)
script.on_nth_tick(60, function(event)  -- Every second
    calculate_production_rates()
    update_building_production_stats()
end)

function track_production(item_name, count)
    global.production_samples[item_name] = global.production_samples[item_name] or {
        total_produced = 0,
        samples = {},
        last_updated = game.tick
    }

    local data = global.production_samples[item_name]
    data.total_produced = data.total_produced + count
    data.last_updated = game.tick
end

function calculate_production_rates()
    for item_name, data in pairs(global.production_samples) do
        -- Calculate instantaneous rate (items per second)
        local elapsed_ticks = game.tick - data.last_updated
        local elapsed_seconds = elapsed_ticks / 60.0

        if elapsed_seconds > 0 then
            local rate = data.total_produced / elapsed_seconds

            -- Store sample
            table.insert(data.samples, {
                tick = game.tick,
                rate = rate,
                total = data.total_produced
            })

            -- Keep only last 900 samples (15 minutes at 1 sample/second)
            if #data.samples > 900 then
                table.remove(data.samples, 1)
            end

            -- Store in global rates
            global.production_rates[item_name] = {
                rate_per_second = rate,
                rate_per_minute = rate * 60,
                total_produced = data.total_produced,
                last_updated = game.tick
            }

            -- Reset for next period
            data.total_produced = 0
            data.last_updated = game.tick
        end
    end
end

function update_building_production_stats()
    -- Update production rates for all producing buildings
    for _, surface in pairs(game.surfaces) do
        local buildings = surface.find_entities_filtered{
            type = {"furnace", "assembling-machine", "mining-drill"}
        }

        for _, building in ipairs(buildings) do
            if building.valid and building.is_crafting() then
                -- Calculate production rate based on recipe
                local recipe = building.get_recipe()
                if recipe then
                    local progress_per_tick = building.crafting_speed / (recipe.energy * 60)
                    local items_per_second = progress_per_tick * 60

                    -- Update building stats in graph (via HTTP API)
                    -- This would be called via remote.call or similar
                end
            end
        end
    end
end
```

`api/query.lua`:
```lua
function query.get_production_rate(params)
    local item_name = params.item_name

    if not item_name then
        return {success = false, error = "Missing item_name parameter"}
    end

    local rate_data = global.production_rates[item_name]
    local sample_data = global.production_samples[item_name]

    if not rate_data then
        return {
            success = true,
            item_name = item_name,
            rate_per_second = 0,
            rate_per_minute = 0,
            total_produced = 0,
            samples = {}
        }
    end

    -- Calculate moving averages
    local samples = sample_data and sample_data.samples or {}
    local ma_1m = calculate_moving_average(samples, 60)   -- Last 1 minute
    local ma_5m = calculate_moving_average(samples, 300)  -- Last 5 minutes
    local ma_15m = calculate_moving_average(samples, 900) -- Last 15 minutes

    -- Detect trend
    local trend = detect_trend(samples)

    return {
        success = true,
        item_name = item_name,
        rate_per_second = rate_data.rate_per_second,
        rate_per_minute = rate_data.rate_per_minute,
        total_produced = rate_data.total_produced,
        moving_averages = {
            one_minute = ma_1m,
            five_minutes = ma_5m,
            fifteen_minutes = ma_15m
        },
        trend = trend,
        sample_count = #samples,
        last_updated = rate_data.last_updated
    }
end

function calculate_moving_average(samples, period)
    if #samples == 0 then
        return 0
    end

    local start_index = math.max(1, #samples - period + 1)
    local sum = 0
    local count = 0

    for i = start_index, #samples do
        sum = sum + samples[i].rate
        count = count + 1
    end

    return count > 0 and (sum / count) or 0
end

function detect_trend(samples)
    if #samples < 10 then
        return "insufficient_data"
    end

    -- Compare recent average to older average
    local recent_avg = calculate_moving_average(samples, 30)   -- Last 30 seconds
    local older_avg = calculate_moving_average(samples, 120)   -- 1-2 minutes ago

    local change = (recent_avg - older_avg) / (older_avg + 0.01)  -- Avoid div by zero

    if change > 0.1 then
        return "increasing"
    elseif change < -0.1 then
        return "decreasing"
    else
        return "stable"
    end
end

return query
```

### Rust Implementation

`agent_server/src/monitoring/production_rates.rs`:
```rust
use std::collections::{HashMap, VecDeque};
use std::time::{SystemTime, UNIX_EPOCH};

pub struct ProductionRateMonitor {
    mod_client: Arc<ModClient>,
    graph: Graph,
    sample_buffer_size: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionRateData {
    pub item_name: String,
    pub rate_per_second: f64,
    pub rate_per_minute: f64,
    pub total_produced: u64,
    pub moving_averages: MovingAverages,
    pub trend: String,
    pub last_updated: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MovingAverages {
    pub one_minute: f64,
    pub five_minutes: f64,
    pub fifteen_minutes: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RateSample {
    pub timestamp: u64,
    pub rate: f64,
    pub total: u64,
}

impl ProductionRateMonitor {
    pub fn new(mod_client: Arc<ModClient>, graph: Graph) -> Self {
        Self {
            mod_client,
            graph,
            sample_buffer_size: 900,  // 15 minutes at 1 sample/second
        }
    }

    /// Get current production rate for an item
    pub async fn get_production_rate(&self, item_name: &str) -> Result<ProductionRateData> {
        let response = self.mod_client
            .query("get_production_rate", serde_json::json!({
                "item_name": item_name
            }))
            .await?;

        let rate_data: ProductionRateData = serde_json::from_value(response)?;
        Ok(rate_data)
    }

    /// Get production rates for multiple items
    pub async fn get_multiple_rates(&self, items: &[String]) -> Result<HashMap<String, ProductionRateData>> {
        let mut rates = HashMap::new();

        for item in items {
            let rate = self.get_production_rate(item).await?;
            rates.insert(item.clone(), rate);
        }

        Ok(rates)
    }

    /// Compare production vs consumption for an item
    pub async fn get_production_balance(&self, item_name: &str) -> Result<ProductionBalance> {
        // Get production rate (from monitoring)
        let prod_rate = self.get_production_rate(item_name).await?;

        // Get consumption rate (from graph - sum of all CONSUMES relationships)
        let consumption_rate = self.get_consumption_rate(item_name).await?;

        let net_rate = prod_rate.rate_per_second - consumption_rate;
        let is_bottleneck = net_rate < -0.1;  // Consumption > Production
        let is_surplus = net_rate > 0.1;      // Production > Consumption

        Ok(ProductionBalance {
            item_name: item_name.to_string(),
            production_rate: prod_rate.rate_per_second,
            consumption_rate,
            net_rate,
            is_bottleneck,
            is_surplus,
            trend: prod_rate.trend,
        })
    }

    /// Get consumption rate from graph
    async fn get_consumption_rate(&self, item_name: &str) -> Result<f64> {
        let query = Query::new(
            r#"
            MATCH (b:Building)-[c:CONSUMES]->(i:Item {name: $item_name})
            RETURN sum(c.rate) as total_consumption_rate
            "#
        )
        .param("item_name", item_name);

        let mut result = self.graph.execute(query).await?;

        if let Some(row) = result.next().await? {
            let rate: f64 = row.get("total_consumption_rate").unwrap_or(0.0);
            Ok(rate)
        } else {
            Ok(0.0)
        }
    }

    /// Identify bottlenecks (items with consumption > production)
    pub async fn identify_bottlenecks(&self) -> Result<Vec<ProductionBalance>> {
        // Get all items being produced/consumed
        let items = self.get_all_tracked_items().await?;

        let mut bottlenecks = Vec::new();

        for item in items {
            let balance = self.get_production_balance(&item).await?;
            if balance.is_bottleneck {
                bottlenecks.push(balance);
            }
        }

        // Sort by severity (biggest deficit first)
        bottlenecks.sort_by(|a, b| {
            a.net_rate.partial_cmp(&b.net_rate).unwrap_or(std::cmp::Ordering::Equal)
        });

        Ok(bottlenecks)
    }

    /// Get all items being tracked
    async fn get_all_tracked_items(&self) -> Result<Vec<String>> {
        let query = Query::new(
            r#"
            MATCH (i:Item)
            WHERE i.total_production_rate > 0 OR i.total_consumption_rate > 0
            RETURN i.name as item_name
            ORDER BY i.name
            "#
        );

        let mut result = self.graph.execute(query).await?;
        let mut items = Vec::new();

        while let Some(row) = result.next().await? {
            items.push(row.get("item_name")?);
        }

        Ok(items)
    }

    /// Update production rate in graph (called periodically)
    pub async fn sync_rates_to_graph(&self) -> Result<()> {
        let items = self.get_all_tracked_items().await?;

        for item in items {
            let rate_data = self.get_production_rate(&item).await?;

            // Update Item node with latest rates
            let query = Query::new(
                r#"
                MATCH (i:Item {name: $item_name})
                SET i.total_production_rate = $production_rate,
                    i.last_updated = datetime()
                RETURN i
                "#
            )
            .param("item_name", &item)
            .param("production_rate", rate_data.rate_per_second);

            self.graph.run(query).await?;
        }

        Ok(())
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductionBalance {
    pub item_name: String,
    pub production_rate: f64,
    pub consumption_rate: f64,
    pub net_rate: f64,
    pub is_bottleneck: bool,
    pub is_surplus: bool,
    pub trend: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GetProductionRateParams {
    pub item_name: String,
}
```

---

## Testing

### Integration Test

`agent_server/tests/production_rate_test.rs`:
```rust
#[tokio::test]
async fn test_track_production_rate() {
    let mod_client = create_test_mod_client().await;
    let graph = create_test_graph().await;
    let monitor = ProductionRateMonitor::new(mod_client, graph);

    // Setup: Build some furnaces producing iron plates
    setup_iron_plate_production().await;

    // Wait for production to start
    tokio::time::sleep(Duration::from_secs(5)).await;

    // Query production rate
    let rate = monitor.get_production_rate("iron-plate").await.unwrap();

    assert!(rate.rate_per_second > 0.0);
    assert!(rate.rate_per_minute > 0.0);
    assert!(rate.total_produced > 0);
}

#[tokio::test]
async fn test_detect_bottleneck() {
    let mod_client = create_test_mod_client().await;
    let graph = create_test_graph().await;
    let monitor = ProductionRateMonitor::new(mod_client, graph);

    // Setup: More consumption than production
    setup_iron_bottleneck().await;

    let balance = monitor.get_production_balance("iron-plate").await.unwrap();

    assert!(balance.is_bottleneck);
    assert!(balance.consumption_rate > balance.production_rate);
    assert!(balance.net_rate < 0.0);
}

#[tokio::test]
async fn test_moving_averages() {
    let mod_client = create_test_mod_client().await;
    let graph = create_test_graph().await;
    let monitor = ProductionRateMonitor::new(mod_client, graph);

    setup_stable_production().await;

    // Wait for enough samples
    tokio::time::sleep(Duration::from_secs(120)).await;

    let rate = monitor.get_production_rate("iron-plate").await.unwrap();

    assert!(rate.moving_averages.one_minute > 0.0);
    assert!(rate.moving_averages.five_minutes > 0.0);
    // Averages should be similar for stable production
    let diff = (rate.moving_averages.one_minute - rate.moving_averages.five_minutes).abs();
    assert!(diff < 1.0);
}
```

---

## Definition of Done

- [ ] Production event tracking implemented (Lua)
- [ ] Rate calculation logic working (Lua)
- [ ] Moving averages calculated correctly
- [ ] Trend detection working
- [ ] Rust monitoring API implemented
- [ ] Production balance analysis working
- [ ] Bottleneck detection working
- [ ] Graph sync working
- [ ] Integration tests pass
- [ ] Performance acceptable (< 1% overhead)
- [ ] Code follows guidelines
- [ ] Documentation complete

---

## Notes

### Rate Calculation Methods
1. **Event-based**: Track each production/consumption event (accurate but high overhead)
2. **Polling**: Sample current state periodically (less accurate, lower overhead)
3. **Hybrid**: Events for small counts, polling for continuous production (best balance)

### Time Windows
- **Instantaneous**: Last 1 second (noisy, real-time)
- **1-minute average**: Smooths out short spikes
- **5-minute average**: Stable, good for planning
- **15-minute average**: Long-term trends

### Trend Detection
- **Increasing**: Recent rate > older rate by >10%
- **Decreasing**: Recent rate < older rate by >10%
- **Stable**: Within ±10% of older rate
- **Insufficient data**: Not enough samples

### Bottleneck Detection
- Compare production rate to consumption rate
- If consumption > production + threshold → bottleneck
- Threshold prevents false positives from noise (0.1 items/sec)
- Sort bottlenecks by severity (biggest deficit first)

### Storage Strategy
- **In-memory** (Lua global): Recent samples (15 minutes)
- **Neo4j** (graph): Aggregate rates (current values only)
- **Time-series DB** (optional future): Long-term history

### Performance Optimization
- Use circular buffer (fixed size, no growing)
- Sample at reasonable rate (1/second, not 60/second)
- Aggregate before storing (don't store every tick)
- Lazy calculation (only when queried)

### Edge Cases
- Zero production (new items, idle machines)
- Intermittent production (burner machines without fuel)
- Sudden spikes (large batch completions)
- Machine startup/shutdown (ramp up/down periods)
- Multiple producers with different rates

---

## References
- `3-3-find-producers-consumers-tools.md` - Production/consumption queries
- `NEO4J_SCHEMA.md` - Item node with rate properties
- `.claude-lua.md` - Event handling patterns
- `.claude-rust.md` - Time-series data patterns
- Moving Averages: https://en.wikipedia.org/wiki/Moving_average
