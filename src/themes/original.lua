--!strict
-- src/themes/original.lua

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
    main = fromHex("#191919"),
    panel = fromHex("#222222"),
    row = fromHex("#2c2c2c"),
    input = fromHex("#1d1d1d"),
    hover = fromHex("#383838"),
    selected = fromHex("#303030"),
    text = fromHex("#dddddd"),
    muted = fromHex("#999999"),
    accent = fromHex("#cccccc"),
    ink = fromHex("#292929"),
    pop = fromHex("#303030"),
    fill = fromHex("#888888"),
    rail = fromHex("#171717"),
}
