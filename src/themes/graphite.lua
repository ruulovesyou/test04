--!strict
-- src/themes/graphite.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Graphite",
    isLight = false,
    outer = fromHex("#141414"),
    main = fromHex("#1E1E1E"),
    sidebar = fromHex("#181818"),
    panel = fromHex("#272727"),
    notificationAction = fromHex("#383838"),
    notificationActionPrimary = fromHex("#474747"),
    notificationActionHover = fromHex("#3E3E3E"),
    notificationActionText = fromHex("#F5F5F5"),
    notificationActionPrimaryText = fromHex("#F5F5F5"),
    row = fromHex("#2E2E2E"),
    input = fromHex("#383838"),
    hover = fromHex("#3E3E3E"),
    selected = fromHex("#474747"),
    border = fromHex("#454545"),
    text = fromHex("#F5F5F5"),
    muted = fromHex("#B4B4B4"),
    accent = fromHex("#DCDCDC"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#1A1A1A"),
    pop = fromHex("#303030"),
    filledSection = fromHex("#272727"),
    overlayTrack = fromHex("#525252"),
    selectionChip = fromHex("#474747"),
    hairline = fromHex("#383838"),
    fill = fromHex("#DCDCDC"),
    rail = fromHex("#2E2E2E"),
}
