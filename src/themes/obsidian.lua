--!strict
-- src/themes/obsidian.lua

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
    name = "Obsidian",
    isLight = false,
    outer = fromHex("#030303"),
    main = fromHex("#0b0b0b"),
    panel = fromHex("#141414"),
    row = fromHex("#202020"),
    input = fromHex("#0c0c0c"),
    hover = fromHex("#2d2d2d"),
    selected = fromHex("#282828"),
    text = fromHex("#eeeeee"),
    muted = fromHex("#929292"),
    accent = fromHex("#dddddd"),
    ink = fromHex("#111111"),
    pop = fromHex("#242424"),
    fill = fromHex("#777777"),
    rail = fromHex("#080808"),
}
