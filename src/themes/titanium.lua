--!strict
-- src/themes/titanium.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Titanium",
    isLight = false,
    outer = fromHex("#0F0F10"),
    main = fromHex("#19191B"),
    sidebar = fromHex("#131315"),
    panel = fromHex("#222225"),
    notificationAction = fromHex("#343439"),
    notificationActionPrimary = fromHex("#43434A"),
    notificationActionHover = fromHex("#39393F"),
    notificationActionText = fromHex("#F2F2F4"),
    notificationActionPrimaryText = fromHex("#F2F2F4"),
    row = fromHex("#29292D"),
    input = fromHex("#343439"),
    hover = fromHex("#39393F"),
    selected = fromHex("#43434A"),
    border = fromHex("#404046"),
    text = fromHex("#F2F2F4"),
    muted = fromHex("#AEAEB4"),
    accent = fromHex("#D0D0D6"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#18181A"),
    pop = fromHex("#2B2B2F"),
    filledSection = fromHex("#222225"),
    overlayTrack = fromHex("#4E4E56"),
    selectionChip = fromHex("#43434A"),
    hairline = fromHex("#343438"),
    fill = fromHex("#D0D0D6"),
    rail = fromHex("#29292D"),
}
