--!strict
-- src/themes/titanium.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Titanium",
    isLight = false,
    outer = fromHex("#0F1517"),
    main = fromHex("#172023"),
    sidebar = fromHex("#121A1D"),
    panel = fromHex("#1F2B2F"),
    notificationAction = fromHex("#29393E"),
    notificationActionPrimary = fromHex("#214747"),
    notificationActionHover = fromHex("#2E5959"),
    notificationActionText = fromHex("#CEE3E6"),
    notificationActionPrimaryText = fromHex("#EDFAFA"),
    row = fromHex("#27363B"),
    input = fromHex("#304147"),
    hover = fromHex("#3B4F56"),
    selected = fromHex("#254A4A"),
    border = fromHex("#40575E"),
    text = fromHex("#EDF7F8"),
    muted = fromHex("#A0BDC2"),
    accent = fromHex("#2DD4BF"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#FBBF24"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C4B5FD"),
    rolePremium = fromHex("#F3C969"),
    ink = fromHex("#0C191A"),
    pop = fromHex("#233136"),
    filledSection = fromHex("#1B262A"),
    overlayTrack = fromHex("#425A62"),
    selectionChip = fromHex("#295454"),
    hairline = fromHex("#2C3D43"),
    fill = fromHex("#2DD4BF"),
    rail = fromHex("#212F34"),
}
