--!strict
-- src/themes/obsidian.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Obsidian",
    isLight = false,
    outer = fromHex("#080808"),
    main = fromHex("#202020"),
    sidebar = fromHex("#202020"),
    panel = fromHex("#2A2A2A"),
    notificationAction = fromHex("#333333"),
    notificationActionPrimary = fromHex("#3D3D3D"),
    notificationActionHover = fromHex("#484848"),
    notificationActionText = fromHex("#CCCCCC"),
    notificationActionPrimaryText = fromHex("#EEEEEE"),
    row = fromHex("#333333"),
    input = fromHex("#3A3A3A"),
    hover = fromHex("#434343"),
    selected = fromHex("#3D3D3D"),
    border = fromHex("#303030"),
    text = fromHex("#ECECEC"),
    muted = fromHex("#A7A7A7"),
    accent = fromHex("#D4D4D4"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#0B0B0B"),
    pop = fromHex("#2C2C2C"),
    filledSection = fromHex("#1F1F1F"),
    overlayTrack = fromHex("#383838"),
    selectionChip = fromHex("#383838"),
    hairline = fromHex("#252525"),
    fill = fromHex("#CFCFCF"),
    rail = fromHex("#1E1E1E"),
}
