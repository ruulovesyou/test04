--!strict
-- src/themes/midnight.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Midnight",
    isLight = false,
    outer = fromHex("#090F16"),
    main = fromHex("#121922"),
    sidebar = fromHex("#0D131B"),
    panel = fromHex("#1A2430"),
    notificationAction = fromHex("#283649"),
    notificationActionPrimary = fromHex("#314866"),
    notificationActionHover = fromHex("#2A3C52"),
    notificationActionText = fromHex("#EAF2FE"),
    notificationActionPrimaryText = fromHex("#EAF2FE"),
    row = fromHex("#202C3A"),
    input = fromHex("#283649"),
    hover = fromHex("#2A3C52"),
    selected = fromHex("#314866"),
    border = fromHex("#33465C"),
    text = fromHex("#EAF2FE"),
    muted = fromHex("#AEC1D8"),
    accent = fromHex("#A6CEFF"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#101C2B"),
    pop = fromHex("#202D3E"),
    filledSection = fromHex("#1A2430"),
    overlayTrack = fromHex("#41526A"),
    selectionChip = fromHex("#314866"),
    hairline = fromHex("#28384A"),
    fill = fromHex("#A6CEFF"),
    rail = fromHex("#202C3A"),
}
