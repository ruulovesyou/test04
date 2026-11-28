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
    outer = fromHex("#202020"),
    main = fromHex("#292929"),
    panel = fromHex("#323232"),
    row = fromHex("#3e3e3e"),
    input = fromHex("#252525"),
    hover = fromHex("#4b4b4b"),
    selected = fromHex("#474747"),
    text = fromHex("#eeeeee"),
    muted = fromHex("#b0b0b0"),
    accent = fromHex("#d7d7d7"),
    ink = fromHex("#333333"),
    pop = fromHex("#424242"),
    fill = fromHex("#999999"),
    rail = fromHex("#202020"),
}
