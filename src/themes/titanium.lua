--!strict
-- src/themes/titanium.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Titanium",
    isLight = false,
    outer = fromHex("#16191a"),
    main = fromHex("#202426"),
    sidebar = fromHex("#24292B"),
    panel = fromHex("#2A2F31"),
    notificationAction = fromHex("#353B3E"),
    notificationActionPrimary = fromHex("#41484C"),
    notificationActionHover = fromHex("#4B5357"),
    notificationActionText = fromHex("#D5DDE0"),
    notificationActionPrimaryText = fromHex("#EFF3F4"),
    row = fromHex("#353B3E"),
    input = fromHex("#3A3F42"),
    hover = fromHex("#434A4D"),
    selected = fromHex("#41484C"),
    border = fromHex("#485054"),
    text = fromHex("#ECF1F3"),
    muted = fromHex("#A7B4B9"),
    accent = fromHex("#c8d1d5"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#202426"),
    pop = fromHex("#2C3133"),
    filledSection = fromHex("#31373a"),
    overlayTrack = fromHex("#4b5357"),
    selectionChip = fromHex("#4b5357"),
    hairline = fromHex("#394043"),
    fill = fromHex("#c8d1d5"),
    rail = fromHex("#2e3336"),
}
