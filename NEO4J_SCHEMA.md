# Neo4j Graph Schema - Factorio Factory

This document defines the complete graph schema for representing a Factorio factory in Neo4j.

---

## Table of Contents

1. [Schema Overview](#schema-overview)
2. [Node Types](#node-types)
3. [Relationship Types](#relationship-types)
4. [Indexes & Constraints](#indexes--constraints)
5. [Common Queries](#common-queries)
6. [Schema Evolution](#schema-evolution)

---

## Schema Overview

### Design Principles

1. **Nodes represent entities**: Buildings, resources, items, zones, etc.
2. **Relationships represent connections**: Material flow, spatial proximity, dependencies
3. **Properties store state**: Position, status, rates, timestamps
4. **Labels enable querying**: Multiple labels per node (e.g., `:Building:Furnace`)
5. **Denormalization for performance**: Store computed values (rates, efficiency)

### Visual Overview

```
(ResourcePatch) -[SUPPLIES]→ (Zone)
                     ↓
(ResourcePatch) ←[MINES_FROM]- (Miner:Building) -[LOCATED_IN]→ (Zone)
                                    ↓
                               [FEEDS_INTO]
                                    ↓
              (Furnace:Building) -[CONSUMES]→ (Item:IronOre)
                    ↓              ↓
              [PRODUCES]      [USES_RECIPE]
                    ↓              ↓
              (Item:IronPlate)  (Recipe)
                    ↓
              [CONSUMED_BY]
                    ↓
         (Assembler:Building) -[PRODUCES]→ (Item:IronGear)
```

---

## Node Types

### 1. Building

**Purpose**: Represents any placed entity (machines, belts, inserters, power poles, etc.)

**Labels**:
- Primary: `:Building`
- Secondary (type-specific): `:Miner`, `:Furnace`, `:Assembler`, `:Inserter`, `:Belt`, `:Chest`, `:PowerPole`, `:Lab`, `:Radar`, etc.

**Properties**:
```cypher
{
  // Identity
  id: Integer,                    // Unique entity ID from game (REQUIRED)
  name: String,                   // Entity name (e.g., "stone-furnace") (REQUIRED)
  type: String,                   // Entity type category (REQUIRED)

  // Spatial
  x: Float,                       // Position X coordinate (REQUIRED)
  y: Float,                       // Position Y coordinate (REQUIRED)
  direction: String,              // Direction: "north", "east", "south", "west"
  surface: String,                // Surface name (default: "nauvis")

  // State
  status: String,                 // "working", "idle", "no-power", "no-fuel", "no-input", "output-full", etc.
  health: Float,                  // Current health
  max_health: Float,              // Maximum health

  // Production
  recipe: String,                 // Current recipe (for assemblers/furnaces)
  crafting_speed: Float,          // Base crafting speed
  productivity_bonus: Float,      // Productivity modifier (0.0 to 1.0+)
  consumption_bonus: Float,       // Energy consumption modifier
  crafting_progress: Float,       // Current crafting progress (0.0 to 1.0)

  // Performance metrics (computed)
  throughput: Float,              // Items per second (actual)
  expected_throughput: Float,     // Items per second (theoretical max)
  efficiency: Float,              // throughput / expected_throughput (0.0 to 1.0)
  uptime: Float,                  // Percentage of time working (0.0 to 1.0)

  // Power
  power_usage: Float,             // Current power draw (kW)
  max_power_usage: Float,         // Maximum power draw (kW)

  // Inventory (simplified - full details queried from game)
  input_count: Integer,           // Items in input slots
  output_count: Integer,          // Items in output slots
  fuel_count: Integer,            // Fuel items remaining

  // Metadata
  placed_at: DateTime,            // When entity was placed
  last_updated: DateTime,         // Last sync from game
  force: String                   // "player", "enemy", "neutral"
}
```

**Example**:
```cypher
CREATE (f:Building:Furnace {
  id: 12345,
  name: "stone-furnace",
  type: "furnace",
  x: 102.5,
  y: 51.5,
  direction: "north",
  surface: "nauvis",
  status: "working",
  health: 200.0,
  max_health: 200.0,
  recipe: "iron-plate",
  crafting_speed: 1.0,
  throughput: 0.94,
  expected_throughput: 1.0,
  efficiency: 0.94,
  power_usage: 90.0,
  placed_at: datetime('2026-02-06T10:30:00Z'),
  last_updated: datetime('2026-02-06T10:35:00Z'),
  force: "player"
})
```

---

### 2. ResourcePatch

**Purpose**: Represents ore/oil patches on the map

**Labels**: `:ResourcePatch`

**Properties**:
```cypher
{
  // Identity
  id: String,                     // Unique ID (generated: "iron-ore-125-45")
  resource_type: String,          // "iron-ore", "copper-ore", "coal", "stone", "crude-oil", "uranium-ore"

  // Spatial
  center_x: Float,                // Center of patch X
  center_y: Float,                // Center of patch Y
  surface: String,                // Surface name

  // Bounds (for visualization)
  min_x: Float,
  min_y: Float,
  max_x: Float,
  max_y: Float,

  // Resource data
  total_amount: Integer,          // Total resources remaining
  initial_amount: Integer,        // Resources when discovered
  tile_count: Integer,            // Number of tiles in patch
  richness: String,               // "low", "medium", "high", "very-high"
  average_yield: Float,           // Average resource per tile

  // State
  status: String,                 // "active", "depleting", "depleted", "unexplored"
  explored: Boolean,              // Has this area been revealed?
  occupied: Boolean,              // Are buildings on this patch?

  // Metadata
  discovered_at: DateTime,
  last_updated: DateTime,
  depletion_rate: Float           // Resources consumed per minute (computed)
}
```

**Example**:
```cypher
CREATE (rp:ResourcePatch {
  id: "iron-ore-125-45",
  resource_type: "iron-ore",
  center_x: 125.5,
  center_y: -45.0,
  surface: "nauvis",
  min_x: 118.0,
  min_y: -52.0,
  max_x: 133.0,
  max_y: -38.0,
  total_amount: 45000,
  initial_amount: 50000,
  tile_count: 250,
  richness: "medium",
  average_yield: 180.0,
  status: "active",
  explored: true,
  occupied: true,
  discovered_at: datetime('2026-02-06T09:00:00Z'),
  last_updated: datetime('2026-02-06T10:35:00Z'),
  depletion_rate: 50.0
})
```

---

### 3. Zone

**Purpose**: Conceptual grouping of buildings for organization and planning

**Labels**: `:Zone`

**Properties**:
```cypher
{
  // Identity
  id: String,                     // Unique ID (slug: "iron-smelting-area")
  name: String,                   // Human-readable name

  // Spatial
  center_x: Float,                // Approximate center
  center_y: Float,
  min_x: Float,                   // Bounding box
  min_y: Float,
  max_x: Float,
  max_y: Float,
  surface: String,

  // Purpose
  purpose: String,                // Description: "Iron plate production", "Green science assembly"
  category: String,               // "smelting", "assembly", "mining", "power", "science", "mall", etc.

  // State
  status: String,                 // "active", "idle", "planning", "upgrading", "deprecated"

  // Metrics (computed from buildings in zone)
  building_count: Integer,
  production_rate: Float,         // Total production rate
  consumption_rate: Float,        // Total consumption rate
  power_usage: Float,             // Total power draw
  efficiency: Float,              // Average efficiency of buildings

  // Metadata
  created_at: DateTime,
  last_updated: DateTime,
  priority: Integer               // For AI planning (higher = more important)
}
```

**Example**:
```cypher
CREATE (z:Zone {
  id: "iron-smelting-area",
  name: "Iron Smelting Area",
  center_x: 105.0,
  center_y: 50.0,
  min_x: 95.0,
  min_y: 45.0,
  max_x: 115.0,
  max_y: 55.0,
  surface: "nauvis",
  purpose: "Smelt iron ore into iron plates",
  category: "smelting",
  status: "active",
  building_count: 12,
  production_rate: 20.5,
  power_usage: 1080.0,
  efficiency: 0.87,
  created_at: datetime('2026-02-06T09:15:00Z'),
  last_updated: datetime('2026-02-06T10:35:00Z'),
  priority: 8
})
```

---

### 4. Item

**Purpose**: Represents item types (not instances, but the concept of "iron-plate")

**Labels**: `:Item` + category label (`:Ore`, `:Plate`, `:Intermediate`, `:SciencePack`, `:Fluid`, etc.)

**Properties**:
```cypher
{
  // Identity
  name: String,                   // Item name (e.g., "iron-plate") (REQUIRED, UNIQUE)
  localised_name: String,         // Display name ("Iron plate")

  // Classification
  category: String,               // "resource", "intermediate", "science", "tool", etc.
  subgroup: String,               // Factorio subgroup

  // Properties
  stack_size: Integer,            // Max stack size
  fuel_value: Float,              // Energy value if usable as fuel (MJ)

  // Production stats (aggregated from all producers)
  total_production_rate: Float,   // Items per second (all sources)
  total_consumption_rate: Float,  // Items per second (all sinks)
  net_production: Float,          // production - consumption

  // Storage (computed from scanning)
  total_stored: Integer,          // Items in all chests/machines

  // Metadata
  first_produced: DateTime,       // When first produced in this save
  last_updated: DateTime
}
```

**Example**:
```cypher
CREATE (i:Item:Plate {
  name: "iron-plate",
  localised_name: "Iron plate",
  category: "intermediate",
  subgroup: "raw-material",
  stack_size: 100,
  fuel_value: 0.0,
  total_production_rate: 20.5,
  total_consumption_rate: 18.3,
  net_production: 2.2,
  total_stored: 8500,
  first_produced: datetime('2026-02-06T09:20:00Z'),
  last_updated: datetime('2026-02-06T10:35:00Z')
})
```

---

### 5. Recipe

**Purpose**: Represents crafting recipes (static game data)

**Labels**: `:Recipe`

**Properties**:
```cypher
{
  // Identity
  name: String,                   // Recipe name (REQUIRED, UNIQUE)
  localised_name: String,         // Display name

  // Recipe data (stored as JSON strings for complex data)
  ingredients: String,            // JSON: [{"name": "iron-plate", "amount": 2}]
  products: String,               // JSON: [{"name": "iron-gear-wheel", "amount": 1, "probability": 1.0}]

  // Crafting
  energy_required: Float,         // Seconds to craft (at speed 1.0)
  category: String,               // "crafting", "smelting", "chemistry", etc.

  // Machine compatibility
  allowed_in: String,             // JSON: ["assembling-machine-1", "assembling-machine-2", ...]

  // State
  enabled: Boolean,               // Is recipe available?

  // Metadata
  unlocked_by: String             // Technology name (null if default)
}
```

**Example**:
```cypher
CREATE (r:Recipe {
  name: "iron-gear-wheel",
  localised_name: "Iron gear wheel",
  ingredients: '[{"name":"iron-plate","amount":2}]',
  products: '[{"name":"iron-gear-wheel","amount":1,"probability":1.0}]',
  energy_required: 0.5,
  category: "crafting",
  allowed_in: '["assembling-machine-1","assembling-machine-2","assembling-machine-3","player"]',
  enabled: true,
  unlocked_by: "automation"
})
```

---

### 6. Technology

**Purpose**: Represents research technologies

**Labels**: `:Technology`

**Properties**:
```cypher
{
  // Identity
  name: String,                   // Tech name (REQUIRED, UNIQUE)
  localised_name: String,         // Display name

  // Research data
  level: Integer,                 // Current level (for infinite research)
  max_level: Integer,             // Max level (null for infinite)

  // Requirements (stored as JSON)
  prerequisites: String,          // JSON: ["automation", "steel-processing"]
  research_ingredients: String,   // JSON: [{"name":"automation-science-pack","amount":40}]

  // Research time
  research_unit_count: Integer,   // Number of research units
  research_unit_energy: Float,    // Seconds per unit (at lab speed 1.0)

  // Effects (stored as JSON)
  effects: String,                // JSON: [{"type":"unlock-recipe","recipe":"assembling-machine-2"}]

  // State
  researched: Boolean,            // Has this been researched?
  available: Boolean,             // Can be researched now?

  // Metadata
  researched_at: DateTime,        // When research completed (null if not researched)
  category: String                // "production", "logistics", "combat", etc.
}
```

**Example**:
```cypher
CREATE (t:Technology {
  name: "automation-2",
  localised_name: "Automation 2",
  level: 1,
  max_level: 1,
  prerequisites: '["automation","steel-processing"]',
  research_ingredients: '[{"name":"automation-science-pack","amount":40}]',
  research_unit_count: 40,
  research_unit_energy: 60.0,
  effects: '[{"type":"unlock-recipe","recipe":"assembling-machine-2"}]',
  researched: false,
  available: true,
  category: "production"
})
```

---

### 7. PowerNetwork

**Purpose**: Represents electrical networks (groups of connected power poles)

**Labels**: `:PowerNetwork`

**Properties**:
```cypher
{
  // Identity
  id: Integer,                    // Network ID from game (REQUIRED)

  // Production
  current_production: Float,      // Current kW produced
  max_production: Float,          // Maximum kW capacity

  // Consumption
  current_consumption: Float,     // Current kW consumed
  max_consumption: Float,         // Maximum kW if all machines running

  // Satisfaction
  satisfaction: Float,            // 0.0 to 1.0 (how well demand is met)

  // Storage (accumulators)
  battery_capacity: Float,        // Total kJ storage
  battery_charge: Float,          // Current kJ stored

  // State
  status: String,                 // "satisfied", "brownout", "blackout"

  // Metadata
  last_updated: DateTime
}
```

**Example**:
```cypher
CREATE (pn:PowerNetwork {
  id: 1,
  current_production: 2400.0,
  max_production: 3600.0,
  current_consumption: 2350.0,
  max_consumption: 5200.0,
  satisfaction: 0.98,
  battery_capacity: 50000.0,
  battery_charge: 42000.0,
  status: "satisfied",
  last_updated: datetime('2026-02-06T10:35:00Z')
})
```

---

## Relationship Types

### 1. PRODUCES

**Purpose**: Building produces an item

**Direction**: `(Building)-[:PRODUCES]->(Item)`

**Properties**:
```cypher
{
  rate: Float,                    // Items per second
  efficiency: Float,              // 0.0 to 1.0 (actual vs theoretical)
  last_updated: DateTime
}
```

**Example**:
```cypher
MATCH (f:Furnace {id: 12345}), (i:Item {name: "iron-plate"})
CREATE (f)-[:PRODUCES {rate: 0.94, efficiency: 0.94, last_updated: datetime()}]->(i)
```

---

### 2. CONSUMES

**Purpose**: Building consumes an item

**Direction**: `(Building)-[:CONSUMES]->(Item)`

**Properties**:
```cypher
{
  rate: Float,                    // Items per second
  required_rate: Float,           // Items per second needed for full operation
  satisfied: Boolean,             // Is demand being met?
  last_updated: DateTime
}
```

**Example**:
```cypher
MATCH (a:Assembler {id: 12348}), (i:Item {name: "iron-plate"})
CREATE (a)-[:CONSUMES {rate: 4.0, required_rate: 4.0, satisfied: true, last_updated: datetime()}]->(i)
```

---

### 3. FEEDS_INTO

**Purpose**: Material flow from one building to another (via belts/inserters)

**Direction**: `(Building)-[:FEEDS_INTO]->(Building)`

**Properties**:
```cypher
{
  item: String,                   // Item being transferred
  connection_type: String,        // "belt", "inserter", "pipe", "direct"
  throughput: Float,              // Items per second
  max_throughput: Float,          // Maximum possible throughput
  distance: Float,                // Tiles between buildings
  intermediates: String,          // JSON: IDs of belts/inserters in between
  last_updated: DateTime
}
```

**Example**:
```cypher
MATCH (f:Furnace {id: 12330}), (a:Assembler {id: 12348})
CREATE (f)-[:FEEDS_INTO {
  item: "iron-plate",
  connection_type: "belt",
  throughput: 4.0,
  max_throughput: 15.0,
  distance: 12.5,
  intermediates: '[12335,12336,12337]',
  last_updated: datetime()
}]->(a)
```

---

### 4. LOCATED_IN

**Purpose**: Building is part of a zone

**Direction**: `(Building)-[:LOCATED_IN]->(Zone)`

**Properties**:
```cypher
{
  assigned_at: DateTime
}
```

**Example**:
```cypher
MATCH (f:Furnace {id: 12330}), (z:Zone {id: "iron-smelting-area"})
CREATE (f)-[:LOCATED_IN {assigned_at: datetime()}]->(z)
```

---

### 5. MINES_FROM

**Purpose**: Miner extracts from resource patch

**Direction**: `(Building:Miner)-[:MINES_FROM]->(ResourcePatch)`

**Properties**:
```cypher
{
  rate: Float,                    // Resources per second
  efficiency: Float,              // 0.0 to 1.0
  started_at: DateTime
}
```

**Example**:
```cypher
MATCH (m:Miner {id: 12320}), (rp:ResourcePatch {id: "iron-ore-125-45"})
CREATE (m)-[:MINES_FROM {rate: 0.525, efficiency: 1.0, started_at: datetime()}]->(rp)
```

---

### 6. ADJACENT_TO

**Purpose**: Buildings are spatially close (for layout analysis)

**Direction**: `(Building)-[:ADJACENT_TO]-(Building)` (bidirectional)

**Properties**:
```cypher
{
  distance: Float,                // Euclidean distance in tiles
  direction: String               // "north", "south", "east", "west", "diagonal"
}
```

**Example**:
```cypher
MATCH (b1:Building {id: 12330}), (b2:Building {id: 12331})
CREATE (b1)-[:ADJACENT_TO {distance: 3.0, direction: "east"}]->(b2)
CREATE (b2)-[:ADJACENT_TO {distance: 3.0, direction: "west"}]->(b1)
```

---

### 7. POWERED_BY

**Purpose**: Building is connected to power network

**Direction**: `(Building)-[:POWERED_BY]->(PowerNetwork)`

**Properties**:
```cypher
{
  connected_at: DateTime
}
```

**Example**:
```cypher
MATCH (b:Building {id: 12330}), (pn:PowerNetwork {id: 1})
CREATE (b)-[:POWERED_BY {connected_at: datetime()}]->(pn)
```

---

### 8. USES_RECIPE

**Purpose**: Building is configured to craft a specific recipe

**Direction**: `(Building)-[:USES_RECIPE]->(Recipe)`

**Properties**:
```cypher
{
  set_at: DateTime
}
```

**Example**:
```cypher
MATCH (a:Assembler {id: 12348}), (r:Recipe {name: "iron-gear-wheel"})
CREATE (a)-[:USES_RECIPE {set_at: datetime()}]->(r)
```

---

### 9. RECIPE_PRODUCES / RECIPE_CONSUMES

**Purpose**: Recipe produces/consumes items (static recipe data)

**Direction**:
- `(Recipe)-[:RECIPE_PRODUCES]->(Item)`
- `(Recipe)-[:RECIPE_CONSUMES]->(Item)`

**Properties**:
```cypher
{
  amount: Float,                  // Quantity per craft
  probability: Float              // For probabilistic outputs (default 1.0)
}
```

**Example**:
```cypher
MATCH (r:Recipe {name: "iron-gear-wheel"}), (i:Item {name: "iron-plate"})
CREATE (r)-[:RECIPE_CONSUMES {amount: 2.0}]->(i)

MATCH (r:Recipe {name: "iron-gear-wheel"}), (i:Item {name: "iron-gear-wheel"})
CREATE (r)-[:RECIPE_PRODUCES {amount: 1.0, probability: 1.0}]->(i)
```

---

### 10. UNLOCKS_RECIPE / UNLOCKS_ENTITY

**Purpose**: Technology unlocks recipes or entities

**Direction**:
- `(Technology)-[:UNLOCKS_RECIPE]->(Recipe)`
- `(Technology)-[:UNLOCKS_ENTITY]->(Item)` (for buildings)

**Properties**: None

**Example**:
```cypher
MATCH (t:Technology {name: "automation"}), (r:Recipe {name: "assembling-machine-1"})
CREATE (t)-[:UNLOCKS_RECIPE]->(r)
```

---

### 11. REQUIRES_TECH

**Purpose**: Technology prerequisites

**Direction**: `(Technology)-[:REQUIRES_TECH]->(Technology)`

**Properties**: None

**Example**:
```cypher
MATCH (t1:Technology {name: "automation-2"}), (t2:Technology {name: "automation"})
CREATE (t1)-[:REQUIRES_TECH]->(t2)
```

---

### 12. DEPENDS_ON

**Purpose**: Zone depends on another zone (for high-level planning)

**Direction**: `(Zone)-[:DEPENDS_ON]->(Zone)`

**Properties**:
```cypher
{
  dependency_type: String,        // "input", "power", "logistics"
  reason: String                  // Human-readable explanation
}
```

**Example**:
```cypher
MATCH (z1:Zone {id: "green-science"}), (z2:Zone {id: "iron-smelting-area"})
CREATE (z1)-[:DEPENDS_ON {
  dependency_type: "input",
  reason: "Green science requires iron gears, which need iron plates"
}]->(z2)
```

---

### 13. SUPPLIES

**Purpose**: Resource patch supplies a zone

**Direction**: `(ResourcePatch)-[:SUPPLIES]->(Zone)`

**Properties**:
```cypher
{
  assigned_at: DateTime
}
```

**Example**:
```cypher
MATCH (rp:ResourcePatch {id: "iron-ore-125-45"}), (z:Zone {id: "iron-smelting-area"})
CREATE (rp)-[:SUPPLIES {assigned_at: datetime()}]->(z)
```

---

### 14. CONNECTED_TO (Circuit Network)

**Purpose**: Circuit network wire connections

**Direction**: `(Building)-[:CONNECTED_TO]-(Building)` (bidirectional)

**Properties**:
```cypher
{
  wire_type: String,              // "red", "green"
  connection_id: Integer
}
```

**Example**:
```cypher
MATCH (b1:Building {id: 12350}), (b2:Building {id: 12351})
CREATE (b1)-[:CONNECTED_TO {wire_type: "red", connection_id: 1}]->(b2)
CREATE (b2)-[:CONNECTED_TO {wire_type: "red", connection_id: 1}]->(b1)
```

---

## Indexes & Constraints

### Constraints (Uniqueness + Existence)

```cypher
// Building: Unique ID
CREATE CONSTRAINT building_id_unique IF NOT EXISTS
FOR (b:Building) REQUIRE b.id IS UNIQUE;

CREATE CONSTRAINT building_id_exists IF NOT EXISTS
FOR (b:Building) REQUIRE b.id IS NOT NULL;

// Item: Unique name
CREATE CONSTRAINT item_name_unique IF NOT EXISTS
FOR (i:Item) REQUIRE i.name IS UNIQUE;

// Recipe: Unique name
CREATE CONSTRAINT recipe_name_unique IF NOT EXISTS
FOR (r:Recipe) REQUIRE r.name IS UNIQUE;

// Technology: Unique name
CREATE CONSTRAINT tech_name_unique IF NOT EXISTS
FOR (t:Technology) REQUIRE t.name IS UNIQUE;

// Zone: Unique ID
CREATE CONSTRAINT zone_id_unique IF NOT EXISTS
FOR (z:Zone) REQUIRE z.id IS UNIQUE;

// ResourcePatch: Unique ID
CREATE CONSTRAINT resource_patch_id_unique IF NOT EXISTS
FOR (rp:ResourcePatch) REQUIRE rp.id IS UNIQUE;

// PowerNetwork: Unique ID
CREATE CONSTRAINT power_network_id_unique IF NOT EXISTS
FOR (pn:PowerNetwork) REQUIRE pn.id IS UNIQUE;
```

### Indexes (Performance)

```cypher
// Building queries
CREATE INDEX building_type IF NOT EXISTS FOR (b:Building) ON (b.type);
CREATE INDEX building_status IF NOT EXISTS FOR (b:Building) ON (b.status);
CREATE INDEX building_position IF NOT EXISTS FOR (b:Building) ON (b.x, b.y);
CREATE INDEX building_recipe IF NOT EXISTS FOR (b:Building) ON (b.recipe);

// Item queries
CREATE INDEX item_category IF NOT EXISTS FOR (i:Item) ON (i.category);

// ResourcePatch queries
CREATE INDEX resource_patch_type IF NOT EXISTS FOR (rp:ResourcePatch) ON (rp.resource_type);
CREATE INDEX resource_patch_status IF NOT EXISTS FOR (rp:ResourcePatch) ON (rp.status);
CREATE INDEX resource_patch_position IF NOT EXISTS FOR (rp:ResourcePatch) ON (rp.center_x, rp.center_y);

// Zone queries
CREATE INDEX zone_category IF NOT EXISTS FOR (z:Zone) ON (z.category);
CREATE INDEX zone_status IF NOT EXISTS FOR (z:Zone) ON (z.status);

// Technology queries
CREATE INDEX tech_researched IF NOT EXISTS FOR (t:Technology) ON (t.researched);
CREATE INDEX tech_available IF NOT EXISTS FOR (t:Technology) ON (t.available);
```

---

## Common Queries

### 1. Find all buildings producing an item

```cypher
MATCH (b:Building)-[p:PRODUCES]->(i:Item {name: $item_name})
RETURN b.id, b.type, b.name, b.x, b.y, b.status, p.rate, p.efficiency
ORDER BY p.rate DESC
```

### 2. Trace complete production chain

```cypher
MATCH path = (rp:ResourcePatch)-[:SUPPLIES|MINES_FROM|FEEDS_INTO|PRODUCES*]->(i:Item {name: $target_item})
RETURN path
LIMIT 10
```

### 3. Find bottlenecks (low efficiency buildings)

```cypher
MATCH (b:Building)
WHERE b.efficiency < $threshold AND b.status <> "idle"
OPTIONAL MATCH (b)-[c:CONSUMES]->(i:Item)
WHERE c.satisfied = false
RETURN b.id, b.type, b.recipe, b.efficiency, b.status, collect(i.name) as missing_inputs
ORDER BY b.efficiency ASC
LIMIT 20
```

### 4. Get all buildings in a zone

```cypher
MATCH (b:Building)-[:LOCATED_IN]->(z:Zone {id: $zone_id})
RETURN b.id, b.type, b.name, b.x, b.y, b.status
ORDER BY b.type, b.id
```

### 5. Find zone dependencies

```cypher
MATCH path = (z1:Zone {id: $zone_id})-[:DEPENDS_ON*]->(z2:Zone)
RETURN z2.id, z2.name, z2.category, length(path) as depth
ORDER BY depth
```

### 6. Find available research

```cypher
MATCH (t:Technology {available: true, researched: false})
OPTIONAL MATCH (t)-[:REQUIRES_TECH]->(prereq:Technology)
WHERE prereq.researched = false
WITH t, count(prereq) as missing_prereqs
WHERE missing_prereqs = 0
RETURN t.name, t.localised_name, t.research_ingredients
```

### 7. Analyze power network

```cypher
MATCH (pn:PowerNetwork {id: $network_id})
OPTIONAL MATCH (b:Building)-[:POWERED_BY]->(pn)
RETURN pn.current_production, pn.max_production,
       pn.current_consumption, pn.max_consumption,
       pn.satisfaction, count(b) as connected_buildings
```

### 8. Find underutilized resource patches

```cypher
MATCH (rp:ResourcePatch)
WHERE rp.status = "active" AND rp.occupied = false
OPTIONAL MATCH (rp)-[:SUPPLIES]->(z:Zone)
WHERE z IS NULL
RETURN rp.id, rp.resource_type, rp.center_x, rp.center_y,
       rp.total_amount, rp.richness
ORDER BY rp.total_amount DESC
```

### 9. Find items with negative net production (shortages)

```cypher
MATCH (i:Item)
WHERE i.net_production < 0
RETURN i.name, i.total_production_rate, i.total_consumption_rate,
       i.net_production, i.total_stored
ORDER BY i.net_production ASC
```

### 10. Get production chain for specific building

```cypher
MATCH path = (upstream:Building)-[:FEEDS_INTO*1..5]->(b:Building {id: $building_id})
RETURN path
UNION
MATCH path = (b:Building {id: $building_id})-[:FEEDS_INTO*1..5]->(downstream:Building)
RETURN path
```

---

## Schema Evolution by Phase

### Phase 1: Foundation
**Nodes**: Building (basic), ResourcePatch (basic), Item (basic)
**Relationships**: PRODUCES, CONSUMES, MINES_FROM
**Purpose**: Track what exists and basic production

### Phase 2: Basic Actions
**Nodes**: Add more Building subtypes (Inserter, Belt, Chest)
**Relationships**: FEEDS_INTO (basic)
**Purpose**: Understand material flow

### Phase 3: Production Chain
**Nodes**: Zone (basic), Recipe
**Relationships**: LOCATED_IN, USES_RECIPE, RECIPE_PRODUCES, RECIPE_CONSUMES
**Purpose**: Organize factory into zones, understand recipes

### Phase 4: Advanced
**Nodes**: Technology, PowerNetwork
**Relationships**: POWERED_BY, UNLOCKS_RECIPE, REQUIRES_TECH, DEPENDS_ON
**Purpose**: Research planning, power management, zone dependencies

### Phase 5+: Optimization
**Nodes**: Add computed metrics (efficiency, throughput, uptime)
**Relationships**: ADJACENT_TO (for layout optimization), CONNECTED_TO (circuits)
**Purpose**: Performance analysis and optimization

---

## Data Lifecycle

### Creation
- **Building placed** → Create Building node + relationships
- **Resource discovered** → Create ResourcePatch node
- **Zone created** → Create Zone node, assign buildings
- **Recipe unlocked** → Create Recipe node + relationships

### Updates
- **Every agent loop** (1-5 seconds): Update building status, rates, efficiency
- **Every 30 seconds**: Update zone metrics (aggregate from buildings)
- **Every 60 seconds**: Update item production/consumption stats
- **On change**: Update relationships (new FEEDS_INTO when belt placed)

### Deletion
- **Building destroyed** → Delete Building node + relationships
- **Resource depleted** → Update ResourcePatch status (don't delete - history)
- **Zone deprecated** → Update Zone status (don't delete - can reactivate)

---

## Graph Maintenance

### Periodic Cleanup

```cypher
// Remove orphaned buildings (no longer exist in game)
MATCH (b:Building)
WHERE b.last_updated < datetime() - duration('PT5M')
DETACH DELETE b

// Remove stale FEEDS_INTO relationships
MATCH (b1:Building)-[f:FEEDS_INTO]->(b2:Building)
WHERE f.last_updated < datetime() - duration('PT2M')
DELETE f

// Update zone bounds based on buildings
MATCH (z:Zone)<-[:LOCATED_IN]-(b:Building)
WITH z, min(b.x) as min_x, max(b.x) as max_x,
     min(b.y) as min_y, max(b.y) as max_y,
     count(b) as building_count
SET z.min_x = min_x, z.max_x = max_x,
    z.min_y = min_y, z.max_y = max_y,
    z.building_count = building_count,
    z.center_x = (min_x + max_x) / 2.0,
    z.center_y = (min_y + max_y) / 2.0
```

---

## Schema Statistics (Estimated for medium factory)

| Node Type | Estimated Count | Properties | Relationships |
|-----------|----------------|------------|---------------|
| Building | 500-2000 | 25 | 5-10 each |
| ResourcePatch | 20-50 | 18 | 2-5 each |
| Zone | 10-30 | 17 | 2-10 each |
| Item | 50-150 | 10 | 10-50 each |
| Recipe | 100-300 | 8 | 3-10 each |
| Technology | 100-200 | 11 | 2-5 each |
| PowerNetwork | 1-5 | 10 | 50-500 each |

**Total Nodes**: ~800-2700
**Total Relationships**: ~2000-10000

**Database Size**: 10-50 MB (depending on factory size)

---

## Visualization Examples

### Neo4j Browser Queries for Visualization

**Visualize iron production chain:**
```cypher
MATCH path = (:ResourcePatch {resource_type: "iron-ore"})-[*..10]->(:Item {name: "automation-science-pack"})
RETURN path LIMIT 5
```

**Visualize a zone:**
```cypher
MATCH (z:Zone {id: "iron-smelting-area"})<-[:LOCATED_IN]-(b:Building)
OPTIONAL MATCH (b)-[r:FEEDS_INTO|PRODUCES|CONSUMES]-(other)
RETURN z, b, r, other
```

**Visualize power network:**
```cypher
MATCH (pn:PowerNetwork {id: 1})<-[:POWERED_BY]-(b:Building)
RETURN pn, b LIMIT 50
```

---

*This schema provides a complete foundation for representing and analyzing a Factorio factory as a graph.*
