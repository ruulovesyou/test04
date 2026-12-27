--!strict
-- src/themes/midnight.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Midnight",
    isLight = false,
    outer = fromHex("#090E1A"),
    main = fromHex("#101829"),
    sidebar = fromHex("#0C1322"),
    panel = fromHex("#172238"),
    notificationAction = fromHex("#21304D"),
    notificationActionPrimary = fromHex("#253D66"),
    notificationActionHover = fromHex("#2F4B7C"),
    notificationActionText = fromHex("#CFDDF5"),
    notificationActionPrimaryText = fromHex("#EFF5FF"),
    row = fromHex("#1E2C47"),
    input = fromHex("#253555"),
    hover = fromHex("#2F4369"),
    selected = fromHex("#26416E"),
    border = fromHex("#344B75"),
    text = fromHex("#EEF4FF"),
    muted = fromHex("#9DB3D6"),
    accent = fromHex("#60A5FA"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#FBBF24"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C4B5FD"),
    rolePremium = fromHex("#F3C969"),
    ink = fromHex("#0A1324"),
    pop = fromHex("#1B2842"),
    filledSection = fromHex("#131D32"),
    overlayTrack = fromHex("#374E78"),
    selectionChip = fromHex("#2B497A"),
    hairline = fromHex("#243554"),
    fill = fromHex("#60A5FA"),
    rail = fromHex("#18253D"),
}
