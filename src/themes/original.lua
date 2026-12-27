--!strict
-- src/themes/original.lua
-- SubUI V19 Obsidian Glass primary monochromatic dark palette

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Original",
    isLight = false,
    outer = fromHex("#0D0D0F"),
    main = fromHex("#161619"),
    sidebar = fromHex("#101013"),
    panel = fromHex("#1E1E22"),
    notificationAction = fromHex("#2A2A30"),
    notificationActionPrimary = fromHex("#35353C"),
    notificationActionHover = fromHex("#43434C"),
    notificationActionText = fromHex("#D4D4DC"),
    notificationActionPrimaryText = fromHex("#F4F4F6"),
    row = fromHex("#27272C"),
    input = fromHex("#2F2F36"),
    hover = fromHex("#393942"),
    selected = fromHex("#34343D"),
    border = fromHex("#3A3A44"),
    text = fromHex("#F4F4F6"),
    muted = fromHex("#A9A9B5"),
    accent = fromHex("#E4E4EA"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#111114"),
    pop = fromHex("#232328"),
    filledSection = fromHex("#1A1A1E"),
    overlayTrack = fromHex("#3F3F49"),
    selectionChip = fromHex("#3D3D48"),
    hairline = fromHex("#28282E"),
    fill = fromHex("#E4E4EA"),
    rail = fromHex("#25252B"),
}
