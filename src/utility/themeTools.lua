--!strict
-- src/utility/themeTools.lua
-- On-demand Color Harmony Generator (#35) and WCAG 2.1 Theme Contrast Auditor (#36)

local themeTools = {}

local function hexToRgb(hex: string): (number, number, number)
    local h = string.gsub(hex, "^#", "")
    local r = tonumber(string.sub(h, 1, 2), 16) or 0
    local g = tonumber(string.sub(h, 3, 4), 16) or 0
    local b = tonumber(string.sub(h, 5, 6), 16) or 0
    return r / 255, g / 255, b / 255
end

local function rgbToHex(r: number, g: number, b: number): string
    return string.format("#%02X%02X%02X",
        math.clamp(math.round(r * 255), 0, 255),
        math.clamp(math.round(g * 255), 0, 255),
        math.clamp(math.round(b * 255), 0, 255)
    )
end

local function rgbToHsv(r: number, g: number, b: number): (number, number, number)
    local maxC = math.max(r, g, b)
    local minC = math.min(r, g, b)
    local d = maxC - minC
    local h = 0
    if d > 0 then
        if maxC == r then h = ((g - b) / d) % 6
        elseif maxC == g then h = (b - r) / d + 2
        else h = (r - g) / d + 4 end
        h = h / 6
    end
    local s = if maxC == 0 then 0 else d / maxC
    return h, s, maxC
end

local function hsvToRgb(h: number, s: number, v: number): (number, number, number)
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    local m = i % 6
    if m == 0 then return v, t, p
    elseif m == 1 then return q, v, p
    elseif m == 2 then return p, v, t
    elseif m == 3 then return p, q, v
    elseif m == 4 then return t, p, v
    else return v, p, q end
end

function themeTools.generateHarmony(baseHex: string, mode: string): { accent: string, hover: string, selected: string, border: string }
    local r, g, b = hexToRgb(baseHex)
    local h, s, v = rgbToHsv(r, g, b)
    s = math.clamp(s, 0.12, 0.55)
    v = math.clamp(v, 0.25, 0.85)
    local shift = if mode == "complementary" then 0.5
        elseif mode == "triadic" then 1 / 3
        else 1 / 12 -- analogous
    local h2 = (h + shift) % 1
    local r1, g1, b1 = hsvToRgb(h2, s, v)
    local r2, g2, b2 = hsvToRgb(h2, s * 0.7, math.clamp(v * 0.45, 0.14, 0.4))
    local r3, g3, b3 = hsvToRgb(h2, s * 0.8, math.clamp(v * 0.55, 0.18, 0.5))
    local r4, g4, b4 = hsvToRgb(h2, s * 0.5, math.clamp(v * 0.35, 0.15, 0.45))
    return {
        accent = rgbToHex(r1, g1, b1),
        hover = rgbToHex(r2, g2, b2),
        selected = rgbToHex(r3, g3, b3),
        border = rgbToHex(r4, g4, b4),
    }
end

local function colorToRgb(col: any): (number?, number?, number?)
    if typeof(col) == "string" and col:match("^#?%x%x%x%x%x%x$") then
        return hexToRgb(col)
    elseif typeof(col) == "Color3" or typeof(col) == "table" then
        for _, key in ipairs({"R", "G", "B"}) do
            local v = col[key]
            if typeof(v) ~= "number" or not (v >= 0 and v <= 1) then return nil end
        end
        return col.R, col.G, col.B
    end
    return nil
end

local function relLum(r: number, g: number, b: number): number
    local function lin(c: number): number
        return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
end

function themeTools.relativeLuminance(col: any): number?
    local r, g, b = colorToRgb(col)
    if not r or not g or not b then return nil end
    return relLum(r, g, b)
end

function themeTools.isLightColor(col: any, threshold: number?): boolean
    local lum = themeTools.relativeLuminance(col)
    if lum == nil then return false end
    return lum > (threshold or 0.45)
end

function themeTools.contrastRatio(fg: any, bg: any): number?
    local fr, fgG, fb = colorToRgb(fg)
    local br, bgG, bb = colorToRgb(bg)
    if not fr or not br then return nil end
    local l1 = relLum(fr, fgG, fb)
    local l2 = relLum(br, bgG, bb)
    local hi = math.max(l1, l2)
    local lo = math.min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)
end

local PAIRS = {
    { fg = "text", bg = "panel", min = 4.5 },
    { fg = "text", bg = "main", min = 4.5 },
    { fg = "muted", bg = "panel", min = 4.5 },
    { fg = "text", bg = "input", min = 4.5 },
    { fg = "ink", bg = "accent", min = 4.5 },
    { fg = "text", bg = "selected", min = 4.5 },
}

function themeTools.auditContrast(palette: { [string]: any }): { issues: { any }, uncertain: { any }, estimateOnly: boolean }
    local issues = {}
    local uncertain = {}
    for _, pair in ipairs(PAIRS) do
        local ratio = themeTools.contrastRatio(palette[pair.fg], palette[pair.bg])
        if ratio == nil then
            table.insert(uncertain, { code = "contrast_uncertain", pair = pair.fg .. "/" .. pair.bg })
        elseif ratio < pair.min then
            table.insert(issues, {
                code = "low_contrast",
                pair = pair.fg .. "/" .. pair.bg,
                ratio = math.floor(ratio * 100) / 100,
                required = pair.min,
            })
        end
    end
    return { issues = issues, uncertain = uncertain, estimateOnly = true }
end

return themeTools
