--!strict
-- src/themes/porcelain.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Porcelain",
    isLight = true,
    outer = fromHex("#dcdcdc"),
    main = fromHex("#F2F2F2"),
    sidebar = fromHex("#EAEAEA"),
    panel = fromHex("#E3E3E3"),
    notificationAction = fromHex("#D8D8D8"),
    notificationActionPrimary = fromHex("#C8C8C8"),
    notificationActionHover = fromHex("#BFBFBF"),
    notificationActionText = fromHex("#404040"),
    notificationActionPrimaryText = fromHex("#181818"),
    row = fromHex("#D8D8D8"),
    input = fromHex("#DCDCDC"),
    hover = fromHex("#D2D2D2"),
    selected = fromHex("#C8C8C8"),
    border = fromHex("#bfbfbf"),
    text = fromHex("#181818"),
    muted = fromHex("#5C5C5C"),
    accent = fromHex("#3a3a3a"),
    statusActive = fromHex("#22C55E"),
    statusWarning = fromHex("#B45309"),
    statusError = fromHex("#DC2626"),
    roleDeveloper = fromHex("#7C3AED"),
    rolePremium = fromHex("#B45309"),
    ink = fromHex("#f2f2f2"),
    pop = fromHex("#EFEFEF"),
    filledSection = fromHex("#e2e2e2"),
    overlayTrack = fromHex("#c5c5c5"),
    selectionChip = fromHex("#c5c5c5"),
    hairline = fromHex("#d2d2d2"),
    fill = fromHex("#404040"),
    rail = fromHex("#cfcfcf"),
}
