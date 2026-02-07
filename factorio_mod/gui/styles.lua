-- gui/styles.lua
-- Factorio GUI style definitions for the AI panel

local styles = {}

-- Color definitions
styles.colors = {
    green = {r = 0.2, g = 0.8, b = 0.2},
    yellow = {r = 0.9, g = 0.8, b = 0.1},
    red = {r = 0.9, g = 0.2, b = 0.2},
    orange = {r = 0.9, g = 0.5, b = 0.1},
    blue = {r = 0.3, g = 0.5, b = 0.9},
    gray = {r = 0.5, g = 0.5, b = 0.5},
    white = {r = 1.0, g = 1.0, b = 1.0},
    dark = {r = 0.15, g = 0.15, b = 0.15},
    light_gray = {r = 0.7, g = 0.7, b = 0.7},
}

-- Status dot characters (Unicode)
styles.status_dots = {
    green = "●",   -- green dot
    yellow = "●",  -- yellow dot
    red = "●",     -- red dot
    blue = "●",    -- blue dot
    gray = "●",    -- gray dot
}

-- Action queue status symbols
styles.queue_symbols = {
    executing = "▶",
    queued = "☐",
    blocked = "!",
    failed = "✗",
    completed = "✓",
}

-- Severity icons for alerts
styles.severity_icons = {
    critical = "⚠",
    error = "✗",
    warning = "⚡",
    info = "ℹ",
}

-- Category filter labels
styles.decision_categories = {
    "All",
    "Build",
    "Research",
    "Logistics",
}

--- Apply status color to a label element
function styles.apply_status_color(label, color_name)
    local color = styles.colors[color_name] or styles.colors.gray
    label.style.font_color = color
end

--- Get a colored rich text string for status dot
function styles.colored_dot(color_name)
    local colors = {
        green = "[color=0.2,0.8,0.2]●[/color]",
        yellow = "[color=0.9,0.8,0.1]●[/color]",
        red = "[color=0.9,0.2,0.2]●[/color]",
        orange = "[color=0.9,0.5,0.1]●[/color]",
        blue = "[color=0.3,0.5,0.9]●[/color]",
        gray = "[color=0.5,0.5,0.5]●[/color]",
    }
    return colors[color_name] or colors.gray
end

--- Get rich text for severity
function styles.severity_text(severity)
    local map = {
        critical = "[color=0.9,0.2,0.2]⚠ CRITICAL[/color]",
        error = "[color=0.9,0.5,0.1]✗ ERROR[/color]",
        warning = "[color=0.9,0.8,0.1]⚡ WARNING[/color]",
        info = "[color=0.3,0.5,0.9]ℹ INFO[/color]",
    }
    return map[severity] or map.info
end

--- Get rich text color wrapper for decision outcome
function styles.outcome_text(outcome)
    if outcome == "success" then
        return "[color=0.2,0.8,0.2]✓ Success[/color]"
    elseif outcome == "failure" then
        return "[color=0.9,0.2,0.2]✗ Failed[/color]"
    elseif outcome == "pending" then
        return "[color=0.9,0.8,0.1]… Pending[/color]"
    else
        return outcome or "unknown"
    end
end

return styles
