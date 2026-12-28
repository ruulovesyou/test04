--!strict
-- src/themes/original.lua
-- SubUI V19 Obsidian Glass primary monochromatic dark palette

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Original",
    isLight = false,
    outer = fromHex("#0B0B0B"),
    main = fromHex("#151515"),
    sidebar = fromHex("#101010"),
    panel = fromHex("#202020"),
    notificationAction = fromHex("#323232"),
    notificationActionPrimary = fromHex("#3D3D3D"),
    notificationActionHover = fromHex("#343434"),
    notificationActionText = fromHex("#F4F4F4"),
    notificationActionPrimaryText = fromHex("#F4F4F4"),
    row = fromHex("#252525"),
    input = fromHex("#323232"),
    hover = fromHex("#343434"),
    selected = fromHex("#3D3D3D"),
    border = fromHex("#393939"),
    text = fromHex("#F4F4F4"),
    muted = fromHex("#B0B0B0"),
    accent = fromHex("#E2E2E2"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    roleFree = fromHex("#7FA8D9"),
    ink = fromHex("#161616"),
    pop = fromHex("#262626"),
    filledSection = fromHex("#202020"),
    overlayTrack = fromHex("#484848"),
    selectionChip = fromHex("#3D3D3D"),
    hairline = fromHex("#303030"),
    fill = fromHex("#E2E2E2"),
    rail = fromHex("#252525"),
}
