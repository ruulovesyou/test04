--!strict
-- src/themes/original.lua
-- SubUI V19 Obsidian Glass primary monochromatic dark palette

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Original",
    isLight = false,
    outer = fromHex("#111111"),
    main = fromHex("#161616"),
    sidebar = fromHex("#1E1E1E"),
    panel = fromHex("#272727"),
    row = fromHex("#313131"),
    input = fromHex("#2B2B2B"),
    hover = fromHex("#333333"),
    selected = fromHex("#3B3B3B"),
    border = fromHex("#4A4A4A"),
    text = fromHex("#F4F4F4"),
    muted = fromHex("#B0B0B0"),
    accent = fromHex("#E4E4E4"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#161616"),
    pop = fromHex("#222222"),
    filledSection = fromHex("#2D2D2D"),
    overlayTrack = fromHex("#505050"),
    selectionChip = fromHex("#505050"),
    hairline = fromHex("#353535"),
    fill = fromHex("#E4E4E4"),
    rail = fromHex("#2A2A2A"),
}
