--!strict
-- src/themes/original.lua
-- SubUI V19 Obsidian Glass primary monochromatic dark palette

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Original",
    isLight = false,
    outer = fromHex("#202020"),
    main = fromHex("#202020"),
    sidebar = fromHex("#202020"),
    panel = fromHex("#2A2A2A"),
    row = fromHex("#3A3A3A"),
    input = fromHex("#3A3A3A"),
    hover = fromHex("#3D3D3D"),
    selected = fromHex("#3D3D3D"),
    border = fromHex("#2A2A2A"),
    text = fromHex("#ECECEC"),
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
