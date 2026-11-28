--!strict
-- src/themes/midnight.lua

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
    name = "Midnight",
    isLight = false,
    outer = fromHex("#0e1117"),
    main = fromHex("#141820"),
    panel = fromHex("#1b2029"),
    row = fromHex("#252c37"),
    input = fromHex("#151a22"),
    hover = fromHex("#343e4c"),
    selected = fromHex("#2e3745"),
    text = fromHex("#dee3eb"),
    muted = fromHex("#9aa5b5"),
    accent = fromHex("#c3cbd8"),
    ink = fromHex("#202632"),
    pop = fromHex("#2a323f"),
    fill = fromHex("#7c899c"),
    rail = fromHex("#11151c"),
}
