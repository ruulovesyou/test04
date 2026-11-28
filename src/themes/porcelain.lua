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
    outer = fromHex("#d5d5d5"),
    main = fromHex("#eeeeee"),
    panel = fromHex("#e1e1e1"),
    row = fromHex("#d5d5d5"),
    input = fromHex("#f5f5f5"),
    hover = fromHex("#c4c4c4"),
    selected = fromHex("#c9c9c9"),
    text = fromHex("#222222"),
    muted = fromHex("#595959"),
    accent = fromHex("#454545"),
    ink = fromHex("#eeeeee"),
    pop = fromHex("#e7e7e7"),
    fill = fromHex("#777777"),
    rail = fromHex("#b4b4b4"),
}
