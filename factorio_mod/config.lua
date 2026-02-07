-- config.lua
-- Configuration for Factorio AI Agent mod

local config = {
    -- HTTP API settings
    http_port = 8080,
    http_host = "localhost",
    max_requests_per_second = 10,

    -- Scan limits
    max_scan_radius = 100,
    default_scan_radius = 32,

    -- Action timeouts
    default_action_timeout = 30, -- seconds
    movement_timeout = 60,

    -- Debug settings
    enable_debug_rendering = true,
    log_all_requests = false,

    -- Performance
    entity_update_interval = 60, -- ticks (1 second)

    -- GUI settings
    gui_update_interval = 30,     -- ticks (~0.5 seconds)
    gui_max_history = 50,         -- max decision history entries
    gui_max_alerts = 50,          -- max alert entries
    gui_max_queue_display = 10,   -- max action queue items to display
    gui_stall_threshold = 1800,   -- ticks (30 seconds) before stall warning
}

return config
