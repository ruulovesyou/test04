--!strict
-- src/themes/obsidian.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Obsidian",
    isLight = false,
    outer = fromHex("#0D0D0D"),
    main = fromHex("#121212"),
    sidebar = fromHex("#1A1A1A"),
    panel = fromHex("#222222"),
    row = fromHex("#2D2D2D"),
    input = fromHex("#272727"),
    hover = fromHex("#303030"),
    selected = fromHex("#383838"),
    border = fromHex("#464646"),
    text = fromHex("#F2F2F2"),
    muted = fromHex("#B0B0B0"),
    accent = fromHex("#DCDCDC"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#121212"),
    pop = fromHex("#1D1D1D"),
    filledSection = fromHex("#292929"),
    overlayTrack = fromHex("#4B4B4B"),
    selectionChip = fromHex("#4B4B4B"),
    hairline = fromHex("#303030"),
    fill = fromHex("#D8D8D8"),
    rail = fromHex("#252525"),
}
