--!strict
-- src/themes/obsidian.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Obsidian",
    isLight = false,
    outer = fromHex("#080808"),
    main = fromHex("#0B0B0B"),
    sidebar = fromHex("#121212"),
    panel = fromHex("#171717"),
    row = fromHex("#222222"),
    input = fromHex("#1C1C1C"),
    hover = fromHex("#252525"),
    selected = fromHex("#2C2C2C"),
    border = fromHex("#303030"),
    text = fromHex("#ECECEC"),
    muted = fromHex("#9E9E9E"),
    accent = fromHex("#D4D4D4"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#0B0B0B"),
    pop = fromHex("#141414"),
    filledSection = fromHex("#1F1F1F"),
    overlayTrack = fromHex("#383838"),
    selectionChip = fromHex("#383838"),
    hairline = fromHex("#252525"),
    fill = fromHex("#CFCFCF"),
    rail = fromHex("#1E1E1E"),
}
