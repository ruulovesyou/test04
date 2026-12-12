--!strict
-- src/components/themeStudio.lua
-- Draft-based Theme Studio editor (#34) preserving immutable built-in themes

local utility = script.Parent.Parent.utility
local themeTools = require(utility.themeTools)

local themeStudio = {}

function themeStudio.open(window: any)
    local tb = window._themeBinder
    local origPalette = if tb and tb.palette then table.clone(tb:palette() or {}) else {}
    local draft = table.clone(origPalette)

    return {
        GetDraft = function() return table.clone(draft) end,
        SetToken = function(_, token: string, col: any)
            if token ~= "name" and token ~= "isLight" and draft[token] ~= nil then
                draft[token] = col
                if tb and tb.apply then
                    tb:apply(draft, false)
                end
            end
        end,
        GenerateHarmony = function(_, baseHex: string, mode: string)
            local h = themeTools.generateHarmony(baseHex, mode)
            return h
        end,
        AuditContrast = function()
            return themeTools.auditContrast(draft)
        end,
        Apply = function()
            if tb and tb.apply then
                tb:apply(draft, true)
            end
            window._customTheme = table.clone(draft)
            if window._configManager and typeof(window._configManager.SetCustomTheme) == "function" then
                window._configManager:SetCustomTheme({
                    name = tostring(draft.name or "Studio"),
                    base = tostring(origPalette.name or "Obsidian"),
                    tokens = {},
                })
            end
        end,
        Cancel = function()
            if tb and tb.apply then
                tb:apply(origPalette, true)
            end
        end,
    }
end

return themeStudio
