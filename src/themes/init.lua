--!strict
-- src/themes/init.lua
-- Complete 6-theme catalog from UI Framework V19

local original = require(script.original)
local obsidian = require(script.obsidian)
local graphite = require(script.graphite)
local midnight = require(script.midnight)
local titanium = require(script.titanium)
local porcelain = require(script.porcelain)

local order = { "Original", "Obsidian", "Graphite", "Midnight", "Titanium", "Porcelain" }

local themes: { [string]: any } = {
    Original = original,
    Obsidian = obsidian,
    Graphite = graphite,
    Midnight = midnight,
    Titanium = titanium,
    Porcelain = porcelain,
}

local themeManager = {}

function themeManager.get(name: string): { [string]: any }
    return table.clone(themes[name] or themes.Original)
end

function themeManager.resolve(themeOrName: (string | { [string]: any })?): { [string]: any }
    if typeof(themeOrName) == "string" then
        return themeManager.get(themeOrName)
    elseif typeof(themeOrName) == "table" then
        local base = table.clone(themes.Original)
        for k, v in pairs(themeOrName) do
            base[k] = v
        end
        return base
    end
    return table.clone(themes.Original)
end

function themeManager.list(): { string }
    return table.clone(order)
end

return setmetatable(themeManager, {
    __index = function(_, key)
        return if themes[key] then table.clone(themes[key]) else nil
    end,
})
