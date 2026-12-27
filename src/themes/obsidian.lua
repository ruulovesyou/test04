--!strict
-- src/themes/obsidian.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Obsidian",
    isLight = false,
    outer = fromHex("#050505"),
    main = fromHex("#0C0C0C"),
    sidebar = fromHex("#080808"),
    panel = fromHex("#141414"),
    notificationAction = fromHex("#242424"),
    notificationActionPrimary = fromHex("#333333"),
    notificationActionHover = fromHex("#2B2B2B"),
    notificationActionText = fromHex("#F0F0F0"),
    notificationActionPrimaryText = fromHex("#F0F0F0"),
    row = fromHex("#1B1B1B"),
    input = fromHex("#242424"),
    hover = fromHex("#2B2B2B"),
    selected = fromHex("#333333"),
    border = fromHex("#303030"),
    text = fromHex("#F0F0F0"),
    muted = fromHex("#A6A6A6"),
    accent = fromHex("#D6D6D6"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#111111"),
    pop = fromHex("#1E1E1E"),
    filledSection = fromHex("#141414"),
    overlayTrack = fromHex("#3D3D3D"),
    selectionChip = fromHex("#333333"),
    hairline = fromHex("#262626"),
    fill = fromHex("#D6D6D6"),
    rail = fromHex("#1C1C1C"),
}
