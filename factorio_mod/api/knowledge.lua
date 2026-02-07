-- api/knowledge.lua
-- Knowledge handlers for game information and reference data

local util = require("lib.util")
local knowledge = {}

-- Get detailed recipe information
function knowledge.get_recipe(params)
    if not params.recipe_name then
        return {success = false, error = "InvalidParams", message = "Must provide recipe_name"}
    end

    local player_index = storage.ai_agent.player_index or 1
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    -- Get recipe prototype
    local recipe_proto = prototypes.recipe[params.recipe_name]
    if not recipe_proto then
        return {
            success = false,
            error = "RecipeNotFound",
            message = string.format("Recipe '%s' not found", params.recipe_name)
        }
    end

    -- Get force recipe for enabled status
    local force_recipe = player.force.recipes[params.recipe_name]
    local enabled = force_recipe and force_recipe.enabled or false

    -- Build ingredients list
    local ingredients = {}
    for _, ingredient in pairs(recipe_proto.ingredients) do
        table.insert(ingredients, {
            name = ingredient.name,
            type = ingredient.type or "item",
            amount = ingredient.amount
        })
    end

    -- Build products list
    local products = {}
    for _, product in pairs(recipe_proto.products) do
        table.insert(products, {
            name = product.name,
            type = product.type or "item",
            amount = product.amount,
            probability = product.probability or 1.0
        })
    end

    -- Find compatible crafting machines
    local crafting_machines = {}
    local recipe_category = recipe_proto.category or "crafting"

    -- Check common machine types
    local machine_protos = {
        "assembling-machine-1", "assembling-machine-2", "assembling-machine-3",
        "stone-furnace", "steel-furnace", "electric-furnace",
        "chemical-plant", "oil-refinery", "centrifuge"
    }

    for _, machine_name in pairs(machine_protos) do
        local machine_proto = prototypes.entity[machine_name]
        if machine_proto and machine_proto.crafting_categories then
            for cat_name, _ in pairs(machine_proto.crafting_categories) do
                if cat_name == recipe_category then
                    table.insert(crafting_machines, machine_name)
                    break
                end
            end
        end
    end

    -- Check if player can hand-craft
    if recipe_category == "crafting" or recipe_category == "advanced-crafting" then
        table.insert(crafting_machines, "player")
    end

    -- Determine which technology unlocks this recipe
    local unlocked_by = nil
    for _, tech in pairs(prototypes.technology) do
        if tech.effects then
            for _, effect in pairs(tech.effects) do
                if effect.type == "unlock-recipe" and effect.recipe == params.recipe_name then
                    unlocked_by = tech.name
                    break
                end
            end
        end
        if unlocked_by then break end
    end

    return {
        success = true,
        result = {
            name = recipe_proto.name,
            enabled = enabled,
            category = recipe_category,
            ingredients = ingredients,
            products = products,
            energy_required = recipe_proto.energy,
            crafting_machines = crafting_machines,
            unlocked_by = unlocked_by
        }
    }
end

-- Get detailed information about a specific technology
function knowledge.get_technology_info(params)
    if not params.technology_name then
        return {success = false, error = "InvalidParams", message = "Must provide technology_name"}
    end

    local player_index = storage.ai_agent.player_index or 1
    local player = game.players[player_index]

    if not player or not player.valid then
        return {success = false, error = "PlayerNotFound", message = "Player not found"}
    end

    local force = player.force
    local tech = force.technologies[params.technology_name]

    if not tech then
        return {
            success = false,
            error = "TechNotFound",
            message = string.format("Technology '%s' not found", params.technology_name)
        }
    end

    -- Get prerequisites
    local prerequisites = {}
    for _, prereq in pairs(tech.prerequisites) do
        table.insert(prerequisites, {
            name = prereq.name,
            researched = prereq.researched
        })
    end

    -- Get research ingredients
    local research_ingredients = {}
    for _, ingredient in pairs(tech.research_unit_ingredients) do
        table.insert(research_ingredients, {
            name = ingredient.name,
            amount = ingredient.amount * tech.research_unit_count
        })
    end

    -- Get effects (unlocks)
    local effects = {}
    if tech.effects then
        for _, effect in pairs(tech.effects) do
            if effect.type == "unlock-recipe" then
                table.insert(effects, {
                    type = "unlock-recipe",
                    recipe = effect.recipe
                })
            elseif effect.modifier then
                table.insert(effects, {
                    type = effect.type,
                    modifier = effect.modifier
                })
            end
        end
    end

    -- Check if can research now
    local can_research_now = not tech.researched and tech.enabled
    if can_research_now then
        for _, prereq in pairs(tech.prerequisites) do
            if not prereq.researched then
                can_research_now = false
                break
            end
        end
    end

    return {
        success = true,
        result = {
            name = tech.name,
            level = tech.level or 1,
            researched = tech.researched,
            enabled = tech.enabled,
            prerequisites = prerequisites,
            research_unit_ingredients = research_ingredients,
            research_unit_count = tech.research_unit_count,
            research_unit_energy = tech.research_unit_energy,
            effects = effects,
            can_research_now = can_research_now
        }
    }
end

return knowledge
