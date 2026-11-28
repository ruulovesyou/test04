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
    panel = fromHex("#292e30"),
    row = fromHex("#353b3e"),
    input = fromHex("#1e2224"),
    hover = fromHex("#454c50"),
    selected = fromHex("#3e4549"),
    text = fromHex("#e0e5e7"),
    muted = fromHex("#a0adb2"),
    accent = fromHex("#c8d1d5"),
    ink = fromHex("#293034"),
    pop = fromHex("#3a4246"),
    fill = fromHex("#8b989e"),
    rail = fromHex("#181c1d"),
}
