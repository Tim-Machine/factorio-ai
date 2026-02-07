---@meta

--- Factorio Runtime API: global objects and functions (generated from runtime-api.json).


---@type LuaCommandProcessor
--- Allows registration of custom commands for the in-game console.
commands = nil

---@type LuaGameScript
--- The main scripting interface through which most of the API is accessed.
game = nil

---@type LuaHelpers
--- Provides access to various helper and utility functions.
helpers = nil

---@type LuaPrototypes
--- Allows read-only access to prototypes.
prototypes = nil

---@type LuaRCON
--- Allows printing messages to the calling RCON instance, if any.
rcon = nil

---@type LuaRemote
--- Allows registration and use of functions to communicate between mods.
remote = nil

---@type LuaRendering
--- Allows rendering of geometric shapes, text and sprites in the game world.
rendering = nil

---@type LuaBootstrap
--- Provides an interface for registering game event handlers.
script = nil

---@type LuaSettings
--- Provides access to the current mod settings.
settings = nil

---@param string LocalisedString
---@return any
function localised_print() end

---@param string LocalisedString
---@return any
function log() end

---@param table table
---@return number
function table_size() end

