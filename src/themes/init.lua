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

local lowerLookup: { [string]: any } = {}
for name, pal in pairs(themes) do
    lowerLookup[string.lower(name)] = pal
end
lowerLookup["carbon"] = original
lowerLookup["blue hour"] = midnight
lowerLookup["bluehour"] = midnight
lowerLookup["chalk"] = porcelain

local function computeIsLight(main: any): boolean
    if typeof(main) ~= "Color3" then
        return false
    end
    local function lin(v: number): number
        return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
    end
    local lum = 0.2126 * lin(main.R) + 0.7152 * lin(main.G) + 0.0722 * lin(main.B)
    return lum > 0.45
end

local themeManager = {}

function themeManager.get(name: string): { [string]: any }
    local found = themes[name]
    if not found and typeof(name) == "string" then
        found = lowerLookup[string.lower(name)]
    end
    return table.clone(found or themes.Original)
end

function themeManager.resolve(themeOrName: (string | { [string]: any })?): { [string]: any }
    if typeof(themeOrName) == "string" then
        return themeManager.get(themeOrName)
    elseif typeof(themeOrName) == "table" then
        local base = table.clone(themes.Original)
        for k, v in pairs(themeOrName) do
            base[k] = v
        end
        if themeOrName.isLight == nil and typeof(themeOrName.main) == "Color3" then
            base.isLight = computeIsLight(themeOrName.main)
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
