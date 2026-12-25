--!strict
-- src/themes/graphite.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Graphite",
    isLight = false,
    outer = fromHex("#181818"),
    main = fromHex("#202020"),
    sidebar = fromHex("#232323"),
    panel = fromHex("#2A2A2A"),
    notificationAction = fromHex("#343434"),
    notificationActionPrimary = fromHex("#3E3E3E"),
    notificationActionHover = fromHex("#4A4A4A"),
    notificationActionText = fromHex("#CCCCCC"),
    notificationActionPrimaryText = fromHex("#EEEEEE"),
    row = fromHex("#343434"),
    input = fromHex("#3A3A3A"),
    hover = fromHex("#434343"),
    selected = fromHex("#3E3E3E"),
    border = fromHex("#454545"),
    text = fromHex("#EFEFEF"),
    muted = fromHex("#A8A8A8"),
    accent = fromHex("#D8D8D8"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#1C1C1C"),
    pop = fromHex("#2C2C2C"),
    filledSection = fromHex("#2E2E2E"),
    overlayTrack = fromHex("#484848"),
    selectionChip = fromHex("#484848"),
    hairline = fromHex("#363636"),
    fill = fromHex("#D0D0D0"),
    rail = fromHex("#2E2E2E"),
}
