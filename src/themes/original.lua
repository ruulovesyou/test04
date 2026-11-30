--!strict
-- src/themes/original.lua
-- SubUI V19 Obsidian Glass primary monochromatic dark palette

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
    name = "Original",
    isLight = false,
    outer = fromHex("#101010"),
    main = fromHex("#101010"),
    sidebar = fromHex("#191919"),
    panel = fromHex("#202020"),
    row = fromHex("#2A2A2A"),
    input = fromHex("#262626"),
    hover = fromHex("#2A2A2A"),
    selected = fromHex("#303030"),
    border = fromHex("#353535"),
    text = fromHex("#EEEEEE"),
    muted = fromHex("#9A9A9A"),
    accent = fromHex("#DDDDDD"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#171717"),
    pop = fromHex("#191919"),
    filledSection = fromHex("#252525"),
    overlayTrack = fromHex("#414141"),
    selectionChip = fromHex("#414141"),
    hairline = fromHex("#2A2A2A"),
    fill = fromHex("#DDDDDD"),
    rail = fromHex("#262626"),
}
