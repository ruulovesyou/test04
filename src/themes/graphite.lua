--!strict
-- src/themes/graphite.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Graphite",
    isLight = false,
    outer = fromHex("#1A1A1A"),
    main = fromHex("#202020"),
    sidebar = fromHex("#282828"),
    panel = fromHex("#303030"),
    row = fromHex("#3A3A3A"),
    input = fromHex("#353535"),
    hover = fromHex("#3D3D3D"),
    selected = fromHex("#464646"),
    border = fromHex("#515151"),
    text = fromHex("#F5F5F5"),
    muted = fromHex("#B8B8B8"),
    accent = fromHex("#E0E0E0"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#202020"),
    pop = fromHex("#2A2A2A"),
    filledSection = fromHex("#353535"),
    overlayTrack = fromHex("#555555"),
    selectionChip = fromHex("#555555"),
    hairline = fromHex("#3D3D3D"),
    fill = fromHex("#E0E0E0"),
    rail = fromHex("#353535"),
}
