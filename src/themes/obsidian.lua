--!strict
-- src/themes/obsidian.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Obsidian",
    isLight = false,
    outer = fromHex("#050508"),
    main = fromHex("#0B0B11"),
    sidebar = fromHex("#07070C"),
    panel = fromHex("#13131C"),
    notificationAction = fromHex("#1F1F2E"),
    notificationActionPrimary = fromHex("#2E2845"),
    notificationActionHover = fromHex("#393357"),
    notificationActionText = fromHex("#D5D2EA"),
    notificationActionPrimaryText = fromHex("#F4F2FC"),
    row = fromHex("#1B1B27"),
    input = fromHex("#222232"),
    hover = fromHex("#2D2D42"),
    selected = fromHex("#31294E"),
    border = fromHex("#32324A"),
    text = fromHex("#F3F2FA"),
    muted = fromHex("#A6A4BE"),
    accent = fromHex("#A78BFA"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#FBBF24"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C4B5FD"),
    rolePremium = fromHex("#F3C969"),
    ink = fromHex("#0F0C1C"),
    pop = fromHex("#181824"),
    filledSection = fromHex("#101018"),
    overlayTrack = fromHex("#363550"),
    selectionChip = fromHex("#382F5C"),
    hairline = fromHex("#1F1F2F"),
    fill = fromHex("#A78BFA"),
    rail = fromHex("#191926"),
}
