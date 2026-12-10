--!strict
-- src/themes/midnight.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Midnight",
    isLight = false,
    outer = fromHex("#11151D"),
    main = fromHex("#171C25"),
    sidebar = fromHex("#202632"),
    panel = fromHex("#262D38"),
    row = fromHex("#303A46"),
    input = fromHex("#2B3440"),
    hover = fromHex("#35404D"),
    selected = fromHex("#3D4858"),
    border = fromHex("#4B5868"),
    text = fromHex("#EEF2F6"),
    muted = fromHex("#B0BAC6"),
    accent = fromHex("#D0D8E0"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#171C25"),
    pop = fromHex("#212832"),
    filledSection = fromHex("#303A46"),
    overlayTrack = fromHex("#4E5B6B"),
    selectionChip = fromHex("#4E5B6B"),
    hairline = fromHex("#35404D"),
    fill = fromHex("#D0D8E0"),
    rail = fromHex("#2B3440"),
}
