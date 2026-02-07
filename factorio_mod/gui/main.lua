-- gui/main.lua
-- GUI lifecycle: create, destroy, toggle, update

local gui_state = require("gui.state")
local styles = require("gui.styles")
local control_panel = require("gui.sections.control_panel")
local status_display = require("gui.sections.status_display")
local action_queue_section = require("gui.sections.action_queue")
local decision_history = require("gui.sections.decision_history")
local alerts_section = require("gui.sections.alerts")

local gui_main = {}

local PANEL_WIDTH = 350

--- Create the AI GUI for a player
function gui_main.create(player)
    -- Don't create if already exists
    if player.gui.left.ai_panel_frame then
        return
    end

    local prefs = gui_state.get_player_prefs(player.index)

    -- If not visible, don't create
    if not prefs.visible then
        return
    end

    -- Check if minimized - show minimal status bar instead
    if prefs.minimized then
        gui_main.create_minimal(player)
        return
    end

    -- Main frame (left side panel)
    local frame = player.gui.left.add{
        type = "frame",
        name = "ai_panel_frame",
        direction = "vertical",
        caption = "AI Agent",
    }
    frame.style.maximal_width = PANEL_WIDTH
    frame.style.minimal_width = 280

    -- Minimize button in titlebar area
    local titlebar = frame.add{
        type = "flow",
        direction = "horizontal",
        name = "ai_titlebar",
    }
    titlebar.style.horizontally_stretchable = true
    titlebar.add{type = "empty-widget", style = "filler_widget"}
    titlebar.add{
        type = "sprite-button",
        sprite = "utility/collapse",
        name = "ai_btn_minimize",
        style = "mini_button",
        tooltip = "Minimize to status bar",
    }
    titlebar.add{
        type = "sprite-button",
        sprite = "utility/close",
        name = "ai_btn_close_panel",
        style = "mini_button",
        tooltip = "Close panel (Shift+A to reopen)",
    }

    -- Scroll pane for all sections
    local scroll = frame.add{
        type = "scroll-pane",
        name = "ai_sections_scroll",
        direction = "vertical",
    }
    scroll.style.horizontally_stretchable = true
    scroll.style.maximal_height = 600

    -- Build each section
    local sections_flow = scroll.add{
        type = "flow",
        direction = "vertical",
        name = "ai_sections_flow",
    }
    sections_flow.style.horizontally_stretchable = true
    sections_flow.style.vertical_spacing = 6

    control_panel.build(sections_flow, player.index)
    status_display.build(sections_flow, player.index)
    action_queue_section.build(sections_flow, player.index)
    decision_history.build(sections_flow, player.index)
    alerts_section.build(sections_flow, player.index)
end

--- Create minimal status bar view
function gui_main.create_minimal(player)
    if player.gui.left.ai_panel_frame then
        return
    end

    local color = gui_state.get_status_color()
    local status_text = gui_state.get_status_text()

    local frame = player.gui.left.add{
        type = "frame",
        name = "ai_panel_frame",
        direction = "horizontal",
    }
    frame.style.maximal_width = PANEL_WIDTH

    frame.add{
        type = "label",
        caption = "AI: " .. styles.colored_dot(color) .. " " .. status_text,
        name = "ai_minimal_status",
    }

    frame.add{type = "empty-widget", style = "filler_widget"}

    frame.add{
        type = "sprite-button",
        sprite = "utility/expand",
        name = "ai_btn_expand",
        style = "mini_button",
        tooltip = "Expand panel",
    }
end

--- Destroy the AI GUI for a player
function gui_main.destroy(player)
    if player.gui.left.ai_panel_frame then
        player.gui.left.ai_panel_frame.destroy()
    end
end

--- Toggle panel visibility
function gui_main.toggle(player)
    local prefs = gui_state.get_player_prefs(player.index)
    prefs.visible = not prefs.visible

    if prefs.visible then
        gui_main.create(player)
    else
        gui_main.destroy(player)
    end
end

--- Minimize/expand panel
function gui_main.set_minimized(player, minimized)
    local prefs = gui_state.get_player_prefs(player.index)
    prefs.minimized = minimized

    -- Rebuild
    gui_main.destroy(player)
    if prefs.visible then
        gui_main.create(player)
    end
end

--- Rebuild entire panel (e.g., after collapse/expand)
function gui_main.rebuild(player)
    local prefs = gui_state.get_player_prefs(player.index)
    gui_main.destroy(player)
    if prefs.visible then
        gui_main.create(player)
    end
end

--- Update all sections (called on nth_tick)
function gui_main.update(player)
    local panel = player.gui.left.ai_panel_frame
    if not panel or not panel.valid then return end

    local prefs = gui_state.get_player_prefs(player.index)

    -- Minimal view - just update the status text
    if prefs.minimized then
        local status_label = panel.ai_minimal_status
        if status_label and status_label.valid then
            local color = gui_state.get_status_color()
            local status_text = gui_state.get_status_text()
            status_label.caption = "AI: " .. styles.colored_dot(color) .. " " .. status_text
        end
        return
    end

    -- Full view - update each section
    local scroll = panel.ai_sections_scroll
    if not scroll or not scroll.valid then return end
    local sections = scroll.ai_sections_flow
    if not sections or not sections.valid then return end

    -- Only update non-collapsed sections
    if not prefs.collapsed.control_panel then
        control_panel.update(sections, player.index)
    end
    if not prefs.collapsed.status_display then
        status_display.update(sections, player.index)
    end
    -- Action queue and decision history are rebuilt rather than patched
    -- (they change structure on each update)
    if not prefs.collapsed.action_queue then
        action_queue_section.update(sections, player.index)
    end
    if not prefs.collapsed.decision_history then
        decision_history.update(sections, player.index)
    end
    if not prefs.collapsed.alerts then
        alerts_section.update(sections, player.index)
    end
end

--- Update all players' GUIs
function gui_main.update_all()
    for _, player in pairs(game.players) do
        if player.valid and player.connected then
            gui_main.update(player)
        end
    end
end

--- Create GUI for all connected players (e.g., on load)
function gui_main.create_all()
    for _, player in pairs(game.players) do
        if player.valid and player.connected then
            local prefs = gui_state.get_player_prefs(player.index)
            if prefs.visible then
                gui_main.destroy(player)
                gui_main.create(player)
            end
        end
    end
end

return gui_main
