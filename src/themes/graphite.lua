--!strict
-- src/themes/graphite.lua

local function fromHex(hexStr: string): Color3
    if typeof(Color3) == "table" and (Color3 :: any).fromHex then
        return (Color3 :: any).fromHex(hexStr)
    end
    local clean = hexStr:gsub("#", "")
    local r = tonumber(clean:sub(1, 2), 16) or 255
    local g = tonumber(clean:sub(3, 4), 16) or 255
    local b = tonumber(clean:sub(5, 6), 16) or 255
    if typeof(Color3) == "table" and (Color3 :: any).fromRGB then
        return (Color3 :: any).fromRGB(r, g, b)
    end
    return { R = r / 255, G = g / 255, B = b / 255 } :: any
end

return {
    name = "Graphite",
    isLight = false,
    outer = fromHex("#181818"),
    main = fromHex("#1C1C1C"),
    sidebar = fromHex("#232323"),
    panel = fromHex("#292929"),
    row = fromHex("#343434"),
    input = fromHex("#2E2E2E"),
    hover = fromHex("#363636"),
    selected = fromHex("#3E3E3E"),
    border = fromHex("#454545"),
    text = fromHex("#EFEFEF"),
    muted = fromHex("#A8A8A8"),
    accent = fromHex("#D8D8D8"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#1C1C1C"),
    pop = fromHex("#242424"),
    filledSection = fromHex("#2E2E2E"),
    overlayTrack = fromHex("#484848"),
    selectionChip = fromHex("#484848"),
    hairline = fromHex("#363636"),
    fill = fromHex("#D0D0D0"),
    rail = fromHex("#2E2E2E"),
}
