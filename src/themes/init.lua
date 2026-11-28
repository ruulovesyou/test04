--!strict
-- src/themes/init.lua
-- Theme catalog and dynamic resolver for FrameworkV18

local original = require(script.original)
local obsidian = require(script.obsidian)
local midnight = require(script.midnight)
local porcelain = require(script.porcelain)

local themes = {
    Original = original,
    Obsidian = obsidian,
    Midnight = midnight,
    Porcelain = porcelain,
}

local themeManager = {}

function themeManager.get(name: string): { [string]: any }
    return themes[name] or themes.Original
end

function themeManager.resolve(themeOrName: (string | { [string]: any })?): { [string]: any }
    if typeof(themeOrName) == "string" then
        return themes[themeOrName] or themes.Original
    elseif typeof(themeOrName) == "table" then
        local base = table.clone(themes.Original)
        for k, v in pairs(themeOrName) do
            base[k] = v
        end
        return base
    end
    return themes.Original
end

function themeManager.list(): { string }
    return { "Original", "Obsidian", "Midnight", "Porcelain" }
end

return setmetatable(themeManager, {
    __index = themes,
})
