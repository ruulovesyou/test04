--!strict
-- src/themes/titanium.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Titanium",
    isLight = false,
    outer = fromHex("#1A1E20"),
    main = fromHex("#252A2D"),
    sidebar = fromHex("#2A3033"),
    panel = fromHex("#30373A"),
    row = fromHex("#3C4448"),
    input = fromHex("#353D40"),
    hover = fromHex("#414A4E"),
    selected = fromHex("#4A5459"),
    border = fromHex("#566166"),
    text = fromHex("#EEF2F3"),
    muted = fromHex("#B2BEC2"),
    accent = fromHex("#D6DEE1"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#252A2D"),
    pop = fromHex("#2D3437"),
    filledSection = fromHex("#384044"),
    overlayTrack = fromHex("#59656A"),
    selectionChip = fromHex("#59656A"),
    hairline = fromHex("#414A4E"),
    fill = fromHex("#D6DEE1"),
    rail = fromHex("#353D40"),
}
