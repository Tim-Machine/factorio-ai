-- lib/util.lua
-- Utility functions for Factorio AI Agent mod

local util = {}

-- Logging function
function util.log(message, level)
    level = level or "INFO"
    local formatted = string.format("[AI Agent] [%s] %s", level, message)

    -- Always log to file
    log(formatted)

    -- Only print to game if we have players (safe for headless mode)
    if game and game.players and #game.players > 0 then
        game.print(formatted)
    end
end

-- Calculate distance between two positions
function util.calculate_distance(p1, p2)
    local dx = p2.x - p1.x
    local dy = p2.y - p1.y
    return math.sqrt(dx * dx + dy * dy)
end

-- Serialize entity to JSON-compatible table
function util.serialize_entity(entity)
    if not entity or not entity.valid then
        return nil
    end

    return {
        id = entity.unit_number,
        name = entity.name,
        type = entity.type,
        position = {x = entity.position.x, y = entity.position.y},
        direction = entity.direction,
        health = entity.health,
        force = entity.force.name
    }
end

-- Serialize inventory by iterating slots directly.
-- Avoids get_contents() whose return type changed in Factorio 2.0
-- (now returns ItemWithQualityCounts instead of a simple name→count dictionary).
function util.serialize_inventory(inventory)
    if not inventory or not inventory.valid then
        return {}
    end

    -- Aggregate counts by item name across all slots
    local counts = {}
    for i = 1, #inventory do
        local stack = inventory[i]
        if stack and stack.valid and stack.valid_for_read then
            local name = stack.name
            counts[name] = (counts[name] or 0) + stack.count
        end
    end

    -- Convert to array of {name, count} for JSON serialization
    local items = {}
    for name, count in pairs(counts) do
        table.insert(items, {name = name, count = count})
    end

    return items
end

-- Convert Factorio 2.0 get_contents() result (ItemWithQualityCounts) to a {name = count} dictionary.
-- In 2.0, get_contents() returns an array of {name, quality, count} tables instead of {name = count}.
-- This helper aggregates counts across different qualities for the same item.
function util.contents_to_dict(contents)
    local dict = {}
    if contents then
        for _, item in pairs(contents) do
            dict[item.name] = (dict[item.name] or 0) + item.count
        end
    end
    return dict
end

-- Validate position parameter
function util.validate_position(position)
    if not position then
        return false, "Missing position parameter"
    end

    if type(position) ~= "table" then
        return false, "Position must be a table"
    end

    if not position.x or not position.y then
        return false, "Position must have x and y fields"
    end

    if type(position.x) ~= "number" or type(position.y) ~= "number" then
        return false, "Position x and y must be numbers"
    end

    return true
end

-- Get table size (number of key-value pairs)
function util.table_size(tbl)
    if not tbl or type(tbl) ~= "table" then
        return 0
    end

    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

-- Calculate direction from one position to another (0-7, Factorio direction enum)
function util.calculate_direction(from, to)
    local dx = to.x - from.x
    local dy = to.y - from.y

    -- Calculate angle in radians
    local angle = math.atan2(dy, dx)

    -- Convert to Factorio direction (0 = north, increases clockwise)
    -- Factorio uses: 0=N, 1=NE, 2=E, 3=SE, 4=S, 5=SW, 6=W, 7=NW
    -- atan2 gives: 0=E, increases counter-clockwise

    -- Adjust to match Factorio's coordinate system
    -- In Factorio: North is negative Y, East is positive X
    local factorio_angle = math.atan2(dx, -dy)

    -- Convert to 0-8 range (8 directions)
    local direction = math.floor((factorio_angle / (2 * math.pi) * 8) + 0.5) % 8

    return direction
end

return util
