# Factorio AI Agent - Tool Specification

This document defines all tools available to the LLM agent for interacting with Factorio. Tools are organized by category and include detailed specifications for implementation.

---

## Table of Contents

1. [Query Tools](#query-tools) - Read game state
2. [Action Tools](#action-tools) - Modify game state
3. [Graph Tools](#graph-tools) - Query factory graph database
4. [Knowledge Tools](#knowledge-tools) - Static game information
5. [Validation Tools](#validation-tools) - Check action feasibility

---

# Query Tools

Query tools allow the agent to inspect the current game state without modifying it.

---

## get_player_info

**Description**: Get comprehensive information about the player character.

**Parameters**: None

**Returns**:
```json
{
  "position": {"x": 0.5, "y": 0.5},
  "surface": "nauvis",
  "health": 250,
  "max_health": 250,
  "inventory": {
    "main": [
      {"name": "iron-plate", "count": 50},
      {"name": "copper-plate", "count": 30}
    ],
    "quickbar": [
      {"name": "burner-mining-drill", "count": 5}
    ]
  },
  "armor": "light-armor",
  "equipment_grid": [],
  "walking_state": "walking",  // or "standing", "mining", "crafting"
  "mining_target": null,  // entity_id if currently mining
  "selected_entity": null,  // entity_id if hovering/selected
  "build_distance": 10,
  "reach_distance": 10,
  "crafting_queue": [
    {"recipe": "iron-gear-wheel", "count": 10, "progress": 0.3}
  ]
}
```

**Acceptance Criteria**:
- Returns current position with sub-tile precision
- Inventory accurately reflects all slots (main, quickbar, armor, trash, ammo)
- Health values are correct
- Crafting queue shows all queued items with progress
- Returns immediately (< 10ms)
- Works across all game surfaces (nauvis, other planets if modded)

---

## scan_area

**Description**: Get all entities (buildings, resources, items on ground) within a specified area.

**Parameters**:
```json
{
  "center": {"x": 100, "y": 50},  // optional, defaults to player position
  "radius": 32,  // optional, defaults to player reach distance
  "filters": {
    "type": ["assembling-machine", "furnace"],  // optional, filter by entity type
    "name": ["iron-ore"],  // optional, filter by specific entity name
    "force": "player",  // optional, filter by force (player, enemy, neutral)
    "include_items": false  // optional, include items on ground (default false)
  }
}
```

**Returns**:
```json
{
  "entities": [
    {
      "id": 12345,
      "name": "stone-furnace",
      "type": "furnace",
      "position": {"x": 102.5, "y": 51.5},
      "direction": "north",  // north, east, south, west
      "health": 200,
      "max_health": 200,
      "force": "player",
      "status": "working",  // working, no-power, no-fuel, no-input, etc.
      "recipe": "iron-plate",  // for crafting machines
      "inventory": {
        "fuel": [{"name": "coal", "count": 10}],
        "input": [{"name": "iron-ore", "count": 5}],
        "output": [{"name": "iron-plate", "count": 12}]
      },
      "power_usage": 90,  // kW, current usage
      "crafting_progress": 0.75  // 0.0 to 1.0
    },
    {
      "id": 12346,
      "name": "iron-ore",
      "type": "resource",
      "position": {"x": 105.0, "y": 48.0},
      "amount": 2500  // resource amount remaining
    }
  ],
  "area_scanned": {
    "center": {"x": 100, "y": 50},
    "radius": 32,
    "entity_count": 2
  }
}
```

**Acceptance Criteria**:
- Returns all entities matching filters within radius
- Position coordinates are accurate
- Entity status reflects actual game state
- Inventory contents are current
- Works with large scan areas (radius up to 100)
- Performance: < 50ms for radius 32, < 200ms for radius 100
- Respects force visibility (can't see enemy buildings in fog of war)
- Optional filters correctly exclude non-matching entities

---

## get_entity_details

**Description**: Get detailed information about a specific entity by ID or position.

**Parameters**:
```json
{
  "entity_id": 12345,  // optional if position provided
  "position": {"x": 102.5, "y": 51.5}  // optional if entity_id provided
}
```

**Returns**:
```json
{
  "id": 12345,
  "name": "assembling-machine-1",
  "type": "assembling-machine",
  "position": {"x": 102.5, "y": 51.5},
  "direction": "north",
  "health": 350,
  "max_health": 350,
  "force": "player",
  "status": "low-power",
  "recipe": {
    "name": "iron-gear-wheel",
    "ingredients": [{"name": "iron-plate", "count": 2}],
    "products": [{"name": "iron-gear-wheel", "count": 1}],
    "energy_required": 0.5
  },
  "crafting_speed": 0.5,
  "crafting_progress": 0.25,
  "productivity_bonus": 0.0,
  "consumption_bonus": 0.0,
  "pollution": 4,  // pollution per minute
  "inventory": {
    "input": [{"name": "iron-plate", "count": 8}],
    "output": [{"name": "iron-gear-wheel", "count": 3}],
    "fuel": [],
    "burnt_result": []
  },
  "connections": {
    "power": true,
    "circuit_red": [{"entity_id": 12350, "wire_id": 1}],
    "circuit_green": []
  },
  "bounding_box": {
    "left_top": {"x": 101.5, "y": 50.5},
    "right_bottom": {"x": 103.5, "y": 52.5}
  },
  "prototype_info": {
    "size": {"width": 3, "height": 3},
    "energy_source": "electric",
    "energy_usage": "90kW",
    "crafting_categories": ["crafting"],
    "ingredient_count": 2
  }
}
```

**Acceptance Criteria**:
- Returns null if entity doesn't exist
- All fields accurately reflect current entity state
- Recipe information includes full details (ingredients, products, time)
- Inventory shows exact contents of all slots
- Connection information shows all wire and power connections
- Prototype info provides static entity properties
- Performance: < 20ms per entity
- Works for all entity types (buildings, resources, units, items on ground)

---

## find_nearest_resource

**Description**: Locate the nearest resource patch of a specific type.

**Parameters**:
```json
{
  "resource_type": "iron-ore",  // iron-ore, copper-ore, coal, stone, crude-oil, uranium-ore
  "origin": {"x": 0, "y": 0},  // optional, defaults to player position
  "max_distance": 500,  // optional, defaults to 500
  "min_amount": 1000,  // optional, minimum total resources in patch
  "unexplored_ok": false  // optional, include patches in unexplored areas
}
```

**Returns**:
```json
{
  "found": true,
  "resource_type": "iron-ore",
  "patch": {
    "center": {"x": 125.5, "y": -45.0},
    "distance": 134.5,
    "total_amount": 45000,
    "tile_count": 250,
    "richness": "medium",  // low, medium, high, very-high
    "bounding_box": {
      "left_top": {"x": 118, "y": -52},
      "right_bottom": {"x": 133, "y": -38}
    },
    "explored": true,
    "occupied": false  // true if buildings already on patch
  }
}
```

**Acceptance Criteria**:
- Returns nearest patch matching criteria
- Returns `found: false` if no patches within max_distance
- Distance calculation is accurate (Euclidean distance from origin to patch center)
- Total amount is sum of all resource tiles in patch
- Richness categorization is accurate
- Explored flag correctly indicates if area has been revealed
- Occupied flag true if any buildings overlap patch
- Performance: < 100ms for max_distance 500
- Can find patches in unexplored areas if unexplored_ok is true

---

## get_power_stats

**Description**: Get comprehensive information about the electrical power network.

**Parameters**:
```json
{
  "network_id": 1  // optional, defaults to player's current network
}
```

**Returns**:
```json
{
  "network_id": 1,
  "production": {
    "current": 2400,  // kW currently being produced
    "maximum": 3600,  // kW maximum capacity
    "sources": [
      {
        "type": "boiler",
        "count": 8,
        "output": 1800,
        "capacity": 1800,
        "efficiency": 1.0
      },
      {
        "type": "steam-engine",
        "count": 4,
        "output": 600,
        "capacity": 1800,
        "efficiency": 0.33
      }
    ]
  },
  "consumption": {
    "current": 2350,  // kW currently being consumed
    "maximum": 5200,  // kW if all machines running
    "consumers": [
      {
        "type": "assembling-machine",
        "count": 12,
        "usage": 1080,
        "max_usage": 1080
      },
      {
        "type": "mining-drill",
        "count": 20,
        "usage": 1800,
        "max_usage": 1800
      },
      {
        "type": "lab",
        "count": 5,
        "usage": 300,
        "max_usage": 300
      }
    ]
  },
  "satisfaction": 0.98,  // 0.0 to 1.0, how well demand is being met
  "storage": {
    "total_capacity": 50000,  // kJ (from accumulators)
    "current_charge": 42000,  // kJ
    "percent_charged": 0.84
  },
  "status": "satisfied"  // satisfied, brownout, blackout
}
```

**Acceptance Criteria**:
- Accurate real-time production and consumption values
- Breaks down by entity type (assemblers, miners, etc.)
- Satisfaction accurately reflects power availability
- Storage includes all accumulators on network
- Status correctly indicates power issues
- Performance: < 30ms
- Works with multiple separate power networks
- Returns empty/default values if no power network exists yet

---

## get_production_stats

**Description**: Get production and consumption statistics for a specific item.

**Parameters**:
```json
{
  "item_name": "iron-plate",
  "timeframe": "1m",  // 1m, 5m, 10m, 1h, 10h, 50h, 250h, all
  "force": "player"  // optional, defaults to player
}
```

**Returns**:
```json
{
  "item_name": "iron-plate",
  "timeframe": "1m",
  "production": {
    "total": 1250,  // items produced in timeframe
    "rate": 20.83,  // items per second
    "sources": [
      {
        "recipe": "iron-plate",
        "machine_type": "stone-furnace",
        "count": 8,
        "output": 1250,
        "rate": 20.83
      }
    ]
  },
  "consumption": {
    "total": 980,  // items consumed in timeframe
    "rate": 16.33,  // items per second
    "sinks": [
      {
        "recipe": "iron-gear-wheel",
        "machine_type": "assembling-machine-1",
        "count": 4,
        "input": 720,
        "rate": 12.0
      },
      {
        "recipe": "iron-stick",
        "machine_type": "assembling-machine-1",
        "count": 2,
        "input": 260,
        "rate": 4.33
      }
    ]
  },
  "net_rate": 4.5,  // production - consumption (per second)
  "current_storage": 8500,  // items currently in chests/machines
  "trend": "increasing"  // increasing, stable, decreasing
}
```

**Acceptance Criteria**:
- Accurate counts for specified timeframe
- Rates calculated correctly (items per second)
- Breaks down by recipe and machine type
- Net rate correctly calculated
- Current storage scans all chests, belts, machines
- Trend analysis based on recent history
- Performance: < 50ms
- Works for all item types (items, fluids, science packs)
- Returns zeros for items never produced/consumed

---

## get_research_status

**Description**: Get information about technology research progress and availability.

**Parameters**: None

**Returns**:
```json
{
  "current_research": {
    "name": "automation-2",
    "progress": 0.65,  // 0.0 to 1.0
    "level": 1,  // for infinite research
    "required_science": [
      {"name": "automation-science-pack", "count": 40}
    ],
    "science_consumed": [
      {"name": "automation-science-pack", "count": 26}
    ],
    "labs_working": 3,
    "labs_idle": 2,  // labs without science packs
    "estimated_time_remaining": 45.5  // seconds
  },
  "completed_research": [
    "automation",
    "logistics",
    "steel-processing",
    "electronics"
  ],
  "available_research": [
    {
      "name": "automation-2",
      "can_research": true,
      "required_science": [
        {"name": "automation-science-pack", "count": 40}
      ],
      "prerequisites": ["automation"],
      "unlocks": ["assembling-machine-2"]
    },
    {
      "name": "oil-processing",
      "can_research": false,  // missing prerequisites
      "required_science": [
        {"name": "automation-science-pack", "count": 75},
        {"name": "logistic-science-pack", "count": 75}
      ],
      "prerequisites": ["fluid-handling", "logistics-2"],
      "unlocks": ["oil-refinery", "pumpjack", "chemical-plant"]
    }
  ],
  "research_queue": []  // if research queue is enabled
}
```

**Acceptance Criteria**:
- Current research progress is accurate
- Science consumption counts are correct
- Lists all completed technologies
- Available research correctly identifies missing prerequisites
- Can_research flag accurately reflects ability to start
- Unlocks list shows all recipes/entities unlocked
- Estimated time based on current lab count and science production
- Performance: < 40ms
- Works with modded technologies

---

## get_surface_info

**Description**: Get information about the game surface (map, terrain, pollution, etc.).

**Parameters**:
```json
{
  "surface": "nauvis",  // optional, defaults to player's current surface
  "position": {"x": 0, "y": 0},  // optional, point of interest
  "radius": 32  // optional, area to analyze around position
}
```

**Returns**:
```json
{
  "surface": "nauvis",
  "time": {
    "tick": 324567,
    "day": 2,
    "hour": 15,
    "minute": 30,
    "is_day": true
  },
  "spawn_position": {"x": 0, "y": 0},
  "pollution": {
    "at_position": 45.5,  // pollution at specified position
    "total_map": 125000,  // total pollution on surface
    "cloud_radius": 85  // approximate radius of pollution cloud from spawn
  },
  "terrain": {
    "at_position": "grass-1",
    "tiles_in_radius": {
      "grass-1": 1250,
      "grass-2": 800,
      "water": 180
    }
  },
  "explored_percentage": 0.15,  // 0.0 to 1.0
  "enemy_bases_found": 8,
  "evolution_factor": 0.12  // 0.0 to 1.0, enemy difficulty
}
```

**Acceptance Criteria**:
- Time values accurately reflect game time
- Pollution values are current
- Terrain tile counts are accurate for specified radius
- Explored percentage calculated from revealed chunks
- Enemy base count includes all discovered bases
- Evolution factor matches game calculation
- Performance: < 60ms
- Works on all surfaces (nauvis, space platforms, other planets)

---

## get_inventory

**Description**: Get contents of a specific inventory (chest, machine, car, etc.).

**Parameters**:
```json
{
  "entity_id": 12345,  // entity with inventory
  "inventory_type": "chest"  // optional: chest, fuel, input, output, burnt_result
}
```

**Returns**:
```json
{
  "entity_id": 12345,
  "entity_name": "iron-chest",
  "inventories": {
    "main": {
      "size": 32,
      "item_count": 3,
      "items": [
        {"name": "iron-plate", "count": 450},
        {"name": "copper-plate", "count": 200},
        {"name": "coal", "count": 50}
      ],
      "empty_slots": 29
    }
  }
}
```

**Acceptance Criteria**:
- Returns all inventory types for entity
- Item counts are exact
- Empty slots calculated correctly
- Works for all container types (chests, machines, cars, trains)
- Returns null if entity doesn't exist or has no inventory
- Performance: < 15ms per entity

---

# Action Tools

Action tools allow the agent to modify the game state by performing actions.

---

## move_to

**Description**: Move the player character to a specified position using pathfinding.

**Parameters**:
```json
{
  "position": {"x": 125.5, "y": -45.0},
  "radius": 2.0,  // optional, how close to get (default 0.5)
  "timeout": 30.0  // optional, seconds before giving up (default 30)
}
```

**Returns**:
```json
{
  "success": true,
  "final_position": {"x": 125.3, "y": -44.8},
  "distance_traveled": 134.5,
  "time_taken": 12.3,  // seconds
  "path_blocked": false,
  "obstacles_encountered": []
}
```

**Acceptance Criteria**:
- Successfully navigates around obstacles (trees, rocks, water, buildings)
- Stops when within radius of target
- Returns false if path impossible (water, no path exists)
- Timeout prevents infinite pathfinding
- Final position within radius of target if success
- Distance traveled reasonably close to optimal path
- Handles moving targets (if entity moved during travel)
- Performance: Pathfinding < 100ms, execution time varies by distance
- Does not get stuck on obstacles or in loops

---

## mine_entity

**Description**: Mine a resource or deconstruct a building.

**Parameters**:
```json
{
  "entity_id": 12345,  // optional if position provided
  "position": {"x": 102.5, "y": 51.5},  // optional if entity_id provided
  "count": 1  // optional, for resources (how much to mine)
}
```

**Returns**:
```json
{
  "success": true,
  "entity_mined": "iron-ore",
  "amount_mined": 25,
  "items_received": [
    {"name": "iron-ore", "count": 25}
  ],
  "entity_destroyed": false,  // true if building was deconstructed
  "time_taken": 2.5,  // seconds
  "mining_progress": 1.0,  // 0.0 to 1.0
  "interrupted": false  // true if mining was interrupted
}
```

**Acceptance Criteria**:
- Successfully mines resources until count reached or patch depleted
- Deconstructing buildings returns items to inventory
- Handles insufficient inventory space (stops mining)
- Returns items to correct inventory slots
- Time taken matches mining speed (affected by tools, research)
- Can be interrupted by damage or other events
- Mining progress accurate for partial completion
- Works for all minable entities (ore, trees, rocks, buildings)
- Performance: Execution time varies by entity, typically 1-5 seconds
- Automatically moves to entity if not in range

---

## craft_item

**Description**: Manually craft items using the player's crafting queue.

**Parameters**:
```json
{
  "recipe": "iron-gear-wheel",
  "count": 10
}
```

**Returns**:
```json
{
  "success": true,
  "recipe": "iron-gear-wheel",
  "count_queued": 10,
  "ingredients_consumed": [
    {"name": "iron-plate", "count": 20}
  ],
  "crafting_time": 5.0,  // seconds for all items
  "can_craft": true,
  "missing_ingredients": []
}
```

**Acceptance Criteria**:
- Adds items to crafting queue
- Consumes ingredients from inventory
- Can_craft correctly checks ingredient availability
- Missing_ingredients lists what's needed if can_craft is false
- Crafting time calculated based on player speed bonuses
- Works for all craftable recipes
- Handles partial crafting (craft 5 if only enough ingredients for 5 of 10)
- Performance: < 20ms to queue
- Returns immediately (doesn't wait for crafting to complete)

---

## place_entity

**Description**: Place a building, belt, inserter, or other entity.

**Parameters**:
```json
{
  "name": "stone-furnace",
  "position": {"x": 102.5, "y": 51.5},
  "direction": "north",  // optional: north, east, south, west
  "recipe": "iron-plate",  // optional, for crafting machines
  "filters": [],  // optional, for inserters/chests with filters
  "override_check": false  // optional, force placement even if validation fails
}
```

**Returns**:
```json
{
  "success": true,
  "entity_id": 12347,
  "name": "stone-furnace",
  "position": {"x": 102.5, "y": 51.5},
  "direction": "north",
  "item_consumed": true,
  "collisions_removed": [
    {"type": "tree", "position": {"x": 103, "y": 51}}
  ],
  "warnings": []
}
```

**Acceptance Criteria**:
- Successfully places entity at position
- Consumes item from player inventory
- Fails if not enough items in inventory
- Fails if location blocked (unless override_check)
- Removes trees/rocks if necessary (and player has mining capability)
- Direction correctly applied for directional entities
- Recipe automatically set for crafting machines if provided
- Returns entity_id for newly placed entity
- Handles snap-to-grid for entities that require it
- Works for all placeable entity types
- Performance: < 30ms
- Automatically moves player to location if not in reach

---

## rotate_entity

**Description**: Rotate a building to change its direction.

**Parameters**:
```json
{
  "entity_id": 12345,
  "direction": "east",  // or "clockwise", "counter-clockwise" for relative rotation
  "reverse": false  // optional, for underground belts/pipes to reverse direction
}
```

**Returns**:
```json
{
  "success": true,
  "entity_id": 12345,
  "old_direction": "north",
  "new_direction": "east",
  "connections_updated": true
}
```

**Acceptance Criteria**:
- Successfully rotates entity to specified direction
- Fails if entity cannot be rotated (e.g., electric poles)
- Updates belt/inserter connections automatically
- Handles underground belts/pipes reverse functionality
- Works for all rotatable entities
- Performance: < 20ms

---

## insert_item

**Description**: Insert items into an entity's inventory (chest, machine, car, etc.).

**Parameters**:
```json
{
  "entity_id": 12345,
  "items": [
    {"name": "iron-plate", "count": 50}
  ],
  "inventory_type": "input"  // optional: input, fuel, main
}
```

**Returns**:
```json
{
  "success": true,
  "entity_id": 12345,
  "items_inserted": [
    {"name": "iron-plate", "count": 50}
  ],
  "items_remaining": [],
  "inventory_full": false
}
```

**Acceptance Criteria**:
- Successfully inserts items from player inventory to entity
- Handles partial insertion if inventory becomes full
- Consumes items from player inventory
- Fails if player doesn't have items
- Works for all valid inventory types
- Performance: < 20ms

---

## take_item

**Description**: Remove items from an entity's inventory.

**Parameters**:
```json
{
  "entity_id": 12345,
  "items": [
    {"name": "iron-plate", "count": 50}
  ],
  "inventory_type": "output"  // optional: output, main
}
```

**Returns**:
```json
{
  "success": true,
  "entity_id": 12345,
  "items_taken": [
    {"name": "iron-plate", "count": 50}
  ],
  "items_remaining_in_entity": [
    {"name": "iron-plate", "count": 25}
  ],
  "player_inventory_full": false
}
```

**Acceptance Criteria**:
- Successfully removes items from entity and adds to player inventory
- Handles partial removal if player inventory becomes full
- Fails if entity doesn't have requested items
- Works for all inventory types
- Performance: < 20ms

---

## set_recipe

**Description**: Set or change the recipe for a crafting machine.

**Parameters**:
```json
{
  "entity_id": 12345,
  "recipe": "iron-gear-wheel"
}
```

**Returns**:
```json
{
  "success": true,
  "entity_id": 12345,
  "old_recipe": "iron-stick",
  "new_recipe": "iron-gear-wheel",
  "items_returned": [
    {"name": "iron-plate", "count": 3}
  ]
}
```

**Acceptance Criteria**:
- Successfully changes recipe on assembler/furnace/chemical plant
- Returns ingredients from previous recipe to player inventory
- Fails if recipe not unlocked or incompatible with machine
- Clears crafting progress when recipe changed
- Works for all crafting machine types
- Performance: < 20ms

---

## start_research

**Description**: Begin researching a technology.

**Parameters**:
```json
{
  "technology": "automation-2",
  "queue": false  // optional, add to queue instead of starting immediately
}
```

**Returns**:
```json
{
  "success": true,
  "technology": "automation-2",
  "prerequisites_met": true,
  "already_researched": false,
  "started": true
}
```

**Acceptance Criteria**:
- Successfully starts research if prerequisites met
- Fails if prerequisites not met
- Fails if already researched (unless infinite research)
- Can queue research if queue enabled
- Works for all technologies including infinite research
- Performance: < 20ms

---

## connect_wire

**Description**: Connect two entities with circuit network wire (red or green).

**Parameters**:
```json
{
  "from_entity_id": 12345,
  "to_entity_id": 12346,
  "wire_type": "red"  // red or green
}
```

**Returns**:
```json
{
  "success": true,
  "from_entity_id": 12345,
  "to_entity_id": 12346,
  "wire_type": "red",
  "connection_id": 1
}
```

**Acceptance Criteria**:
- Successfully connects entities with specified wire type
- Fails if entities don't support circuit network
- Fails if entities too far apart
- Consumes wire from player inventory if required
- Works for all circuit-connectable entities
- Performance: < 25ms

---

## disconnect_wire

**Description**: Remove circuit network wire connection between entities.

**Parameters**:
```json
{
  "from_entity_id": 12345,
  "to_entity_id": 12346,
  "wire_type": "red"  // optional, removes both if not specified
}
```

**Returns**:
```json
{
  "success": true,
  "wires_removed": ["red"]
}
```

**Acceptance Criteria**:
- Successfully removes wire connections
- Can remove specific wire type or all wires
- Returns wire to player inventory if applicable
- Works even if connection doesn't exist (idempotent)
- Performance: < 20ms

---

# Graph Tools

Graph tools query the Neo4j database to understand factory structure and relationships.

---

## trace_production_chain

**Description**: Follow the complete production chain from raw resources to a target item.

**Parameters**:
```json
{
  "item_name": "automation-science-pack",
  "max_depth": 10  // optional, prevent infinite recursion
}
```

**Returns**:
```json
{
  "item_name": "automation-science-pack",
  "chain": [
    {
      "level": 0,
      "item": "automation-science-pack",
      "produced_by": [
        {
          "recipe": "automation-science-pack",
          "machine_type": "assembling-machine-1",
          "buildings": [12350, 12351],
          "rate": 5.0  // items per second
        }
      ],
      "requires": ["copper-plate", "iron-gear-wheel"]
    },
    {
      "level": 1,
      "item": "iron-gear-wheel",
      "produced_by": [
        {
          "recipe": "iron-gear-wheel",
          "machine_type": "assembling-machine-1",
          "buildings": [12348],
          "rate": 10.0
        }
      ],
      "requires": ["iron-plate"]
    },
    {
      "level": 1,
      "item": "copper-plate",
      "produced_by": [
        {
          "recipe": "copper-plate",
          "machine_type": "stone-furnace",
          "buildings": [12340, 12341, 12342],
          "rate": 15.0
        }
      ],
      "requires": ["copper-ore"]
    },
    {
      "level": 2,
      "item": "iron-plate",
      "produced_by": [
        {
          "recipe": "iron-plate",
          "machine_type": "stone-furnace",
          "buildings": [12330, 12331, 12332, 12333],
          "rate": 20.0
        }
      ],
      "requires": ["iron-ore"]
    },
    {
      "level": 3,
      "item": "iron-ore",
      "produced_by": [
        {
          "recipe": null,
          "machine_type": "burner-mining-drill",
          "buildings": [12320, 12321],
          "rate": 25.0
        }
      ],
      "requires": []
    },
    {
      "level": 3,
      "item": "copper-ore",
      "produced_by": [
        {
          "recipe": null,
          "machine_type": "burner-mining-drill",
          "buildings": [12310],
          "rate": 15.0
        }
      ],
      "requires": []
    }
  ],
  "complete": true,
  "missing_production": []
}
```

**Acceptance Criteria**:
- Returns complete production chain from resources to target
- Levels indicate dependency depth (0 = target, higher = more upstream)
- Lists all buildings currently producing each item
- Includes production rates for each stage
- Complete flag indicates if all dependencies satisfied
- Missing_production lists items with no producers
- Handles cyclic dependencies (e.g., modules requiring modules)
- Performance: < 100ms for typical chains
- Works for all craftable items

---

## find_producers

**Description**: Find all buildings currently producing a specific item.

**Parameters**:
```json
{
  "item_name": "iron-plate",
  "zone": "Iron Smelting"  // optional, filter by zone
}
```

**Returns**:
```json
{
  "item_name": "iron-plate",
  "producers": [
    {
      "entity_id": 12330,
      "type": "stone-furnace",
      "position": {"x": 100, "y": 50},
      "zone": "Iron Smelting",
      "status": "working",
      "rate": 5.0,  // items per second
      "efficiency": 0.95
    },
    {
      "entity_id": 12331,
      "type": "stone-furnace",
      "position": {"x": 103, "y": 50},
      "zone": "Iron Smelting",
      "status": "no-fuel",
      "rate": 0.0,
      "efficiency": 0.0
    }
  ],
  "total_count": 2,
  "total_rate": 5.0,
  "average_efficiency": 0.475
}
```

**Acceptance Criteria**:
- Returns all buildings producing the specified item
- Includes current status and production rate
- Can filter by zone if specified
- Efficiency calculated from actual vs maximum production
- Total rate is sum of all producers
- Performance: < 50ms
- Works for all item types

---

## find_consumers

**Description**: Find all buildings currently consuming a specific item.

**Parameters**:
```json
{
  "item_name": "iron-plate",
  "zone": "Green Science"  // optional, filter by zone
}
```

**Returns**:
```json
{
  "item_name": "iron-plate",
  "consumers": [
    {
      "entity_id": 12348,
      "type": "assembling-machine-1",
      "recipe": "iron-gear-wheel",
      "position": {"x": 110, "y": 55},
      "zone": "Green Science",
      "status": "working",
      "consumption_rate": 4.0,  // items per second
      "input_buffer": 8  // items currently in input
    },
    {
      "entity_id": 12349,
      "type": "assembling-machine-1",
      "recipe": "iron-stick",
      "position": {"x": 115, "y": 55},
      "zone": "Green Science",
      "status": "no-input",
      "consumption_rate": 0.0,
      "input_buffer": 0
    }
  ],
  "total_count": 2,
  "total_consumption_rate": 4.0
}
```

**Acceptance Criteria**:
- Returns all buildings consuming the specified item
- Includes recipe being crafted
- Shows current consumption rate
- Can filter by zone if specified
- Input buffer shows items waiting to be processed
- Performance: < 50ms
- Works for all item types

---

## get_zone_buildings

**Description**: List all buildings within a specific zone.

**Parameters**:
```json
{
  "zone_name": "Iron Smelting"
}
```

**Returns**:
```json
{
  "zone_name": "Iron Smelting",
  "buildings": [
    {
      "entity_id": 12330,
      "type": "stone-furnace",
      "name": "stone-furnace",
      "position": {"x": 100, "y": 50},
      "status": "working",
      "recipe": "iron-plate"
    },
    {
      "entity_id": 12331,
      "type": "stone-furnace",
      "name": "stone-furnace",
      "position": {"x": 103, "y": 50},
      "status": "no-fuel",
      "recipe": "iron-plate"
    },
    {
      "entity_id": 12320,
      "type": "mining-drill",
      "name": "burner-mining-drill",
      "position": {"x": 95, "y": 50},
      "status": "working",
      "recipe": null
    }
  ],
  "count_by_type": {
    "stone-furnace": 2,
    "burner-mining-drill": 1
  },
  "total_count": 3,
  "zone_bounds": {
    "left_top": {"x": 90, "y": 45},
    "right_bottom": {"x": 110, "y": 55}
  }
}
```

**Acceptance Criteria**:
- Returns all buildings in specified zone
- Includes current status for each building
- Count_by_type provides summary
- Zone_bounds shows spatial extent
- Returns empty if zone doesn't exist
- Performance: < 60ms
- Ordered by position (for easier reading)

---

## find_bottlenecks

**Description**: Identify production bottlenecks - buildings that are starved for input or backed up on output.

**Parameters**:
```json
{
  "zone": "Iron Smelting",  // optional, analyze specific zone
  "threshold": 0.5  // optional, efficiency threshold (default 0.5)
}
```

**Returns**:
```json
{
  "bottlenecks": [
    {
      "entity_id": 12348,
      "type": "assembling-machine-1",
      "recipe": "iron-gear-wheel",
      "position": {"x": 110, "y": 55},
      "zone": "Green Science",
      "issue": "no-input",
      "efficiency": 0.2,
      "missing_items": ["iron-plate"],
      "blocked_items": [],
      "recommendation": "Increase iron-plate production or add direct feed"
    },
    {
      "entity_id": 12331,
      "type": "stone-furnace",
      "recipe": "iron-plate",
      "position": {"x": 103, "y": 50},
      "zone": "Iron Smelting",
      "issue": "output-full",
      "efficiency": 0.3,
      "missing_items": [],
      "blocked_items": ["iron-plate"],
      "recommendation": "Add more output capacity or increase consumption"
    }
  ],
  "total_found": 2,
  "zones_affected": ["Iron Smelting", "Green Science"]
}
```

**Acceptance Criteria**:
- Identifies buildings with efficiency below threshold
- Categorizes issue type (no-input, output-full, no-fuel, no-power, etc.)
- Lists specific missing or blocked items
- Provides actionable recommendations
- Can analyze specific zone or entire factory
- Performance: < 150ms for full factory scan
- Sorted by severity (lowest efficiency first)

---

## get_building_relationships

**Description**: Get all connections and relationships for a specific building.

**Parameters**:
```json
{
  "entity_id": 12348
}
```

**Returns**:
```json
{
  "entity_id": 12348,
  "type": "assembling-machine-1",
  "recipe": "iron-gear-wheel",
  "zone": "Green Science",
  "inputs": [
    {
      "item": "iron-plate",
      "from_buildings": [
        {"entity_id": 12330, "type": "stone-furnace", "connection_type": "belt"}
      ],
      "from_zone": "Iron Smelting"
    }
  ],
  "outputs": [
    {
      "item": "iron-gear-wheel",
      "to_buildings": [
        {"entity_id": 12350, "type": "assembling-machine-1", "connection_type": "inserter"},
        {"entity_id": 12360, "type": "iron-chest", "connection_type": "inserter"}
      ],
      "to_zones": ["Green Science"]
    }
  ],
  "power": {
    "network_id": 1,
    "connected": true
  },
  "adjacent_buildings": [
    {"entity_id": 12349, "type": "assembling-machine-1", "distance": 3.0}
  ]
}
```

**Acceptance Criteria**:
- Shows all input sources (what feeds this building)
- Shows all output destinations (what this building feeds)
- Includes connection types (belt, inserter, pipe, direct)
- Shows power network connection
- Lists adjacent buildings
- Performance: < 40ms
- Works for all building types

---

## query_graph

**Description**: Execute a raw Cypher query against the factory graph database. (Advanced tool)

**Parameters**:
```json
{
  "cypher": "MATCH (b:Building)-[:PRODUCES]->(i:Item {name: 'iron-plate'}) RETURN b",
  "parameters": {}  // optional, query parameters
}
```

**Returns**:
```json
{
  "success": true,
  "results": [
    {
      "b": {
        "id": 12330,
        "type": "stone-furnace",
        "position": {"x": 100, "y": 50}
      }
    },
    {
      "b": {
        "id": 12331,
        "type": "stone-furnace",
        "position": {"x": 103, "y": 50}
      }
    }
  ],
  "result_count": 2,
  "execution_time": 15  // milliseconds
}
```

**Acceptance Criteria**:
- Executes valid Cypher queries
- Returns results in structured format
- Handles query parameters safely (prevent injection)
- Returns error message for invalid queries
- Read-only (prevents WRITE operations)
- Performance: Varies by query complexity
- Useful for complex analysis not covered by other tools

---

# Knowledge Tools

Knowledge tools provide static information about game mechanics, recipes, and entities.

---

## get_recipe

**Description**: Get detailed information about a recipe (ingredients, products, crafting time, etc.).

**Parameters**:
```json
{
  "recipe_name": "iron-gear-wheel"
}
```

**Returns**:
```json
{
  "name": "iron-gear-wheel",
  "enabled": true,
  "category": "crafting",
  "ingredients": [
    {"name": "iron-plate", "type": "item", "amount": 2}
  ],
  "products": [
    {"name": "iron-gear-wheel", "type": "item", "amount": 1, "probability": 1.0}
  ],
  "energy_required": 0.5,  // seconds
  "crafting_machines": [
    "assembling-machine-1",
    "assembling-machine-2",
    "assembling-machine-3",
    "player"  // manually craftable
  ],
  "unlocked_by": "automation",  // technology required
  "crafting_speed_modifier": 1.0,
  "emissions_multiplier": 1.0
}
```

**Acceptance Criteria**:
- Returns complete recipe information
- Lists all ingredients with exact amounts
- Lists all products (handles probabilistic outputs like uranium processing)
- Enabled flag indicates if currently available
- Lists compatible crafting machines
- Shows technology requirement
- Returns null if recipe doesn't exist
- Performance: < 10ms
- Works for all recipes including modded ones

---

## get_entity_info

**Description**: Get static information about an entity type (building, item, etc.).

**Parameters**:
```json
{
  "entity_name": "assembling-machine-1"
}
```

**Returns**:
```json
{
  "name": "assembling-machine-1",
  "type": "assembling-machine",
  "localised_name": "Assembling machine 1",
  "crafting_speed": 0.5,
  "module_slots": 2,
  "energy_usage": "90kW",
  "energy_source": "electric",
  "crafting_categories": ["crafting", "advanced-crafting"],
  "ingredient_count": 4,
  "dimensions": {"width": 3, "height": 3},
  "health": 350,
  "minable": {
    "mining_time": 0.2,
    "results": [{"name": "assembling-machine-1", "amount": 1}]
  },
  "placeable": true,
  "collision_box": {
    "left_top": {"x": -1.2, "y": -1.2},
    "right_bottom": {"x": 1.2, "y": 1.2}
  },
  "selection_box": {
    "left_top": {"x": -1.5, "y": -1.5},
    "right_bottom": {"x": 1.5, "y": 1.5}
  },
  "io_positions": {
    "input": [
      {"x": 0, "y": -1.5},  // top
      {"x": 0, "y": 1.5}    // bottom
    ],
    "output": [
      {"x": -1.5, "y": 0},  // left
      {"x": 1.5, "y": 0}    // right
    ]
  },
  "rotatable": true,
  "unlocked_by": "automation"
}
```

**Acceptance Criteria**:
- Returns complete static entity information
- Dimensions and collision boxes accurate
- IO_positions show where inserters should be placed
- Works for all entity types (buildings, items, fluids, etc.)
- Returns null if entity doesn't exist
- Performance: < 10ms
- Includes modded entities

---

## list_available_recipes

**Description**: List all recipes currently available to the player (unlocked by research).

**Parameters**:
```json
{
  "category": "crafting",  // optional, filter by crafting category
  "machine_type": "assembling-machine-1"  // optional, filter by machine
}
```

**Returns**:
```json
{
  "recipes": [
    {
      "name": "iron-gear-wheel",
      "category": "crafting",
      "energy_required": 0.5,
      "ingredients": [{"name": "iron-plate", "amount": 2}],
      "products": [{"name": "iron-gear-wheel", "amount": 1}]
    },
    {
      "name": "copper-cable",
      "category": "crafting",
      "energy_required": 0.5,
      "ingredients": [{"name": "copper-plate", "amount": 1}],
      "products": [{"name": "copper-cable", "amount": 2}]
    }
  ],
  "total_count": 2,
  "filtered_by": {
    "category": "crafting",
    "machine_type": "assembling-machine-1"
  }
}
```

**Acceptance Criteria**:
- Returns only recipes currently unlocked
- Can filter by crafting category
- Can filter by compatible machine
- Ordered alphabetically or by unlock order
- Performance: < 30ms
- Updates when new research completed

---

## list_available_entities

**Description**: List all entities (buildings, items) currently available to the player.

**Parameters**:
```json
{
  "type": "assembling-machine",  // optional, filter by entity type
  "unlocked_only": true  // optional, only show unlocked entities
}
```

**Returns**:
```json
{
  "entities": [
    {
      "name": "assembling-machine-1",
      "type": "assembling-machine",
      "unlocked": true,
      "in_inventory": 5
    },
    {
      "name": "assembling-machine-2",
      "type": "assembling-machine",
      "unlocked": false,
      "requires_technology": "automation-2"
    }
  ],
  "total_count": 2
}
```

**Acceptance Criteria**:
- Returns entities based on filters
- Shows unlock status
- Shows inventory count if player has items
- Can filter by type
- Performance: < 40ms
- Includes modded entities

---

## get_technology_info

**Description**: Get detailed information about a technology.

**Parameters**:
```json
{
  "technology_name": "automation-2"
}
```

**Returns**:
```json
{
  "name": "automation-2",
  "localised_name": "Automation 2",
  "level": 1,
  "max_level": 1,  // infinite for infinite research
  "researched": false,
  "enabled": true,
  "prerequisites": [
    {"name": "automation", "researched": true},
    {"name": "steel-processing", "researched": true}
  ],
  "research_unit_ingredients": [
    {"name": "automation-science-pack", "amount": 40}
  ],
  "research_unit_count": 40,
  "research_unit_energy": 60,  // seconds per research unit
  "effects": [
    {
      "type": "unlock-recipe",
      "recipe": "assembling-machine-2"
    },
    {
      "type": "unlock-recipe",
      "recipe": "fast-inserter"
    }
  ],
  "can_research_now": true
}
```

**Acceptance Criteria**:
- Returns complete technology information
- Lists all prerequisites with their status
- Shows all unlocks (recipes, entities, bonuses)
- Can_research_now accurately checks prerequisites
- Works for infinite research (shows current level)
- Performance: < 15ms
- Includes modded technologies

---

# Validation Tools

Validation tools check if actions are possible before attempting them.

---

## check_can_place

**Description**: Validate if an entity can be placed at a specific location.

**Parameters**:
```json
{
  "entity_name": "stone-furnace",
  "position": {"x": 102.5, "y": 51.5},
  "direction": "north",
  "check_inventory": true  // optional, verify player has item
}
```

**Returns**:
```json
{
  "can_place": true,
  "position": {"x": 102.5, "y": 51.5},
  "direction": "north",
  "collisions": [],
  "in_inventory": true,
  "inventory_count": 8,
  "in_reach": true,
  "warnings": [
    "Will remove 1 tree at (103, 51)"
  ]
}
```

**Acceptance Criteria**:
- Accurately detects collisions with other entities
- Checks if position is valid for entity type
- Verifies player has item if check_inventory true
- Checks if position is within player reach
- Lists entities that would be removed (trees, rocks)
- Returns reasons if can_place is false
- Performance: < 20ms
- Handles all entity types

---

## check_can_craft

**Description**: Validate if a recipe can be crafted with current inventory.

**Parameters**:
```json
{
  "recipe": "iron-gear-wheel",
  "count": 10
}
```

**Returns**:
```json
{
  "can_craft": true,
  "recipe": "iron-gear-wheel",
  "count_requested": 10,
  "count_possible": 25,
  "ingredients_available": [
    {"name": "iron-plate", "required": 20, "available": 50}
  ],
  "missing_ingredients": [],
  "recipe_unlocked": true
}
```

**Acceptance Criteria**:
- Accurately checks ingredient availability
- Count_possible shows maximum craftable with current materials
- Lists missing ingredients if can_craft is false
- Checks if recipe is unlocked
- Performance: < 15ms
- Works for all recipes

---

## check_can_research

**Description**: Validate if a technology can be researched.

**Parameters**:
```json
{
  "technology": "automation-2"
}
```

**Returns**:
```json
{
  "can_research": true,
  "technology": "automation-2",
  "already_researched": false,
  "prerequisites_met": true,
  "missing_prerequisites": [],
  "required_science": [
    {"name": "automation-science-pack", "amount": 40}
  ],
  "available_science": [
    {"name": "automation-science-pack", "amount": 120}
  ],
  "labs_available": 3,
  "estimated_time": 45.5  // seconds
}
```

**Acceptance Criteria**:
- Checks all prerequisites are completed
- Lists missing prerequisites if not met
- Checks if already researched
- Shows available science packs vs required
- Estimates research time based on current lab count
- Performance: < 20ms
- Works for all technologies

---

## check_path_exists

**Description**: Validate if a path exists from current position to target.

**Parameters**:
```json
{
  "from": {"x": 0, "y": 0},  // optional, defaults to player position
  "to": {"x": 125.5, "y": -45.0},
  "max_distance": 1000  // optional, give up if path longer than this
}
```

**Returns**:
```json
{
  "path_exists": true,
  "from": {"x": 0, "y": 0},
  "to": {"x": 125.5, "y": -45.0},
  "estimated_distance": 134.5,
  "estimated_time": 12.3,  // seconds
  "obstacles": [],
  "requires_landfill": false,  // true if water blocks path
  "path_preview": [
    {"x": 0, "y": 0},
    {"x": 10, "y": -5},
    {"x": 25, "y": -12}
    // ... simplified path waypoints
  ]
}
```

**Acceptance Criteria**:
- Accurately determines if path exists
- Considers water, cliffs, and other obstacles
- Estimated distance close to actual path length
- Requires_landfill flag if water must be filled
- Path_preview shows simplified waypoints
- Performance: < 80ms for typical distances
- Returns false if path impossible or too long

---

## Tool Implementation Priority

### Phase 1 (Foundation):
- get_player_info
- scan_area
- move_to
- mine_entity

### Phase 2 (Basic Actions):
- craft_item
- place_entity
- get_entity_details
- find_nearest_resource
- check_can_place
- check_can_craft

### Phase 3 (Production Chain):
- get_recipe
- get_entity_info
- list_available_recipes
- get_inventory
- insert_item
- take_item
- set_recipe
- trace_production_chain (graph)
- find_producers (graph)
- get_zone_buildings (graph)

### Phase 4 (Advanced):
- get_power_stats
- get_production_stats
- get_research_status
- start_research
- find_consumers (graph)
- find_bottlenecks (graph)
- get_building_relationships (graph)

### Phase 5+ (Optional):
- connect_wire
- disconnect_wire
- rotate_entity
- get_surface_info
- check_path_exists
- query_graph (advanced)

---

## Notes on Tool Design

### Consistency:
- All tools return JSON objects
- Success/failure indicated by boolean flags
- Error messages included when operations fail
- Null values for missing data (not errors)

### Performance:
- Tools designed to be fast (< 100ms typical)
- Expensive operations noted in acceptance criteria
- Batch operations preferred over repeated single calls

### Extensibility:
- Optional parameters for future expansion
- Filter parameters for narrowing results
- All tools work with modded content

### LLM-Friendly:
- Clear return structures
- Semantic naming (what the tool does)
- Rich context (not just IDs, include names/types)
- Recommendations where applicable

---

*This specification will evolve as development progresses.*
