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
    sidebar = fromHex("#181d26"),
    panel = fromHex("#1b2029"),
    row = fromHex("#252c37"),
    input = fromHex("#202631"),
    hover = fromHex("#2c3442"),
    selected = fromHex("#333c4b"),
    border = fromHex("#3a4454"),
    text = fromHex("#dee3eb"),
    muted = fromHex("#9aa5b5"),
    accent = fromHex("#c3cbd8"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#141820"),
    pop = fromHex("#1c212b"),
    filledSection = fromHex("#252c38"),
    overlayTrack = fromHex("#3c4657"),
    selectionChip = fromHex("#3c4657"),
    hairline = fromHex("#2c3442"),
    fill = fromHex("#b5becb"),
    rail = fromHex("#202631"),
}
