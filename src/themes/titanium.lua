--!strict
-- src/themes/titanium.lua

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
    name = "Titanium",
    isLight = false,
    outer = fromHex("#16191a"),
    main = fromHex("#202426"),
    sidebar = fromHex("#24292b"),
    panel = fromHex("#292e30"),
    row = fromHex("#353b3e"),
    input = fromHex("#2e3336"),
    hover = fromHex("#394043"),
    selected = fromHex("#41484c"),
    border = fromHex("#485054"),
    text = fromHex("#e0e5e7"),
    muted = fromHex("#a0adb2"),
    accent = fromHex("#c8d1d5"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#202426"),
    pop = fromHex("#272c2e"),
    filledSection = fromHex("#31373a"),
    overlayTrack = fromHex("#4b5357"),
    selectionChip = fromHex("#4b5357"),
    hairline = fromHex("#394043"),
    fill = fromHex("#c8d1d5"),
    rail = fromHex("#2e3336"),
}
