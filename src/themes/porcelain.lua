--!strict
-- src/themes/porcelain.lua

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
    name = "Porcelain",
    isLight = true,
    outer = fromHex("#dcdcdc"),
    main = fromHex("#f2f2f2"),
    sidebar = fromHex("#eaeaea"),
    panel = fromHex("#e3e3e3"),
    row = fromHex("#d8d8d8"),
    input = fromHex("#dcdcdc"),
    hover = fromHex("#d2d2d2"),
    selected = fromHex("#c8c8c8"),
    border = fromHex("#bfbfbf"),
    text = fromHex("#181818"),
    muted = fromHex("#5c5c5c"),
    accent = fromHex("#3a3a3a"),
    statusActive = fromHex("#22C55E"),
    ink = fromHex("#f2f2f2"),
    pop = fromHex("#efefef"),
    filledSection = fromHex("#e2e2e2"),
    overlayTrack = fromHex("#c5c5c5"),
    selectionChip = fromHex("#c5c5c5"),
    hairline = fromHex("#d2d2d2"),
    fill = fromHex("#404040"),
    rail = fromHex("#cfcfcf"),
}
