--!strict
-- src/themes/porcelain.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Porcelain",
    isLight = true,
    outer = fromHex("#D8D7D4"),
    main = fromHex("#ECEBE7"),
    sidebar = fromHex("#E4E3DF"),
    panel = fromHex("#FAFAF8"),
    notificationAction = fromHex("#ECEBE6"),
    notificationActionPrimary = fromHex("#DEDDD4"),
    notificationActionHover = fromHex("#E3E2DB"),
    notificationActionText = fromHex("#22221E"),
    notificationActionPrimaryText = fromHex("#22221E"),
    row = fromHex("#F3F2ED"),
    input = fromHex("#ECEBE6"),
    hover = fromHex("#E3E2DB"),
    selected = fromHex("#DEDDD4"),
    border = fromHex("#CCCBC4"),
    text = fromHex("#22221E"),
    muted = fromHex("#5B5A55"),
    accent = fromHex("#373732"),
    statusActive = fromHex("#16A34A"),
    statusWarning = fromHex("#B45309"),
    statusError = fromHex("#DC2626"),
    roleDeveloper = fromHex("#7C3AED"),
    rolePremium = fromHex("#B45309"),
    ink = fromHex("#FFFFFF"),
    pop = fromHex("#FFFFFF"),
    filledSection = fromHex("#FAFAF8"),
    overlayTrack = fromHex("#CAC9C1"),
    selectionChip = fromHex("#DEDDD4"),
    hairline = fromHex("#E5E4DD"),
    fill = fromHex("#373732"),
    rail = fromHex("#F3F2ED"),
}
