--!strict
-- src/themes/original.lua
-- SubUI V19 Obsidian Glass primary monochromatic dark palette

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Original",
    isLight = false,
    outer = fromHex("#101010"),
    main = fromHex("#191919"),
    sidebar = fromHex("#121212"),
    panel = fromHex("#222222"),
    notificationAction = fromHex("#303030"),
    notificationActionPrimary = fromHex("#373737"),
    notificationActionHover = fromHex("#484848"),
    notificationActionText = fromHex("#CCCCCC"),
    notificationActionPrimaryText = fromHex("#EEEEEE"),
    row = fromHex("#333333"),
    input = fromHex("#3A3A3A"),
    hover = fromHex("#434343"),
    selected = fromHex("#3D3D3D"),
    border = fromHex("#353535"),
    text = fromHex("#EEEEEE"),
    muted = fromHex("#A7A7A7"),
    accent = fromHex("#DDDDDD"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#171717"),
    pop = fromHex("#2C2C2C"),
    filledSection = fromHex("#252525"),
    overlayTrack = fromHex("#414141"),
    selectionChip = fromHex("#414141"),
    hairline = fromHex("#2A2A2A"),
    fill = fromHex("#DDDDDD"),
    rail = fromHex("#262626"),
}
