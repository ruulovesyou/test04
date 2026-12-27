--!strict
-- src/themes/porcelain.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Porcelain",
    isLight = true,
    outer = fromHex("#DCE2EA"),
    main = fromHex("#F4F6F9"),
    sidebar = fromHex("#E9EEF4"),
    panel = fromHex("#FFFFFF"),
    notificationAction = fromHex("#E2E8F0"),
    notificationActionPrimary = fromHex("#DBEAFE"),
    notificationActionHover = fromHex("#CBD5E1"),
    notificationActionText = fromHex("#334155"),
    notificationActionPrimaryText = fromHex("#1E3A8A"),
    row = fromHex("#ECF0F5"),
    input = fromHex("#E3E8EF"),
    hover = fromHex("#D8E0EA"),
    selected = fromHex("#DBEAFE"),
    border = fromHex("#C5CEDB"),
    text = fromHex("#111827"),
    muted = fromHex("#526071"),
    accent = fromHex("#2563EB"),
    statusActive = fromHex("#16A34A"),
    statusWarning = fromHex("#B45309"),
    statusError = fromHex("#DC2626"),
    roleDeveloper = fromHex("#7C3AED"),
    rolePremium = fromHex("#B45309"),
    ink = fromHex("#FFFFFF"),
    pop = fromHex("#FFFFFF"),
    filledSection = fromHex("#EDF1F6"),
    overlayTrack = fromHex("#CBD5E1"),
    selectionChip = fromHex("#BFDBFE"),
    hairline = fromHex("#D8DFE9"),
    fill = fromHex("#2563EB"),
    rail = fromHex("#D5DDE8"),
}
