-- data.lua
-- Data stage: prototype definitions for the Factorio AI Agent mod

-- Custom input for toggling the AI GUI panel
data:extend({
    {
        type = "custom-input",
        name = "ai-toggle-gui",
        key_sequence = "SHIFT + A",
        consuming = "none",
    }
})
