--!strict
-- src/themes/midnight.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Midnight",
    isLight = false,
    outer = fromHex("#0e1117"),
    main = fromHex("#20242C"),
    sidebar = fromHex("#20252E"),
    panel = fromHex("#2A2F38"),
    notificationAction = fromHex("#333A45"),
    notificationActionPrimary = fromHex("#3D4655"),
    notificationActionHover = fromHex("#4A5360"),
    notificationActionText = fromHex("#D6DCE5"),
    notificationActionPrimaryText = fromHex("#F0F3F8"),
    row = fromHex("#333A45"),
    input = fromHex("#3A404B"),
    hover = fromHex("#434B59"),
    selected = fromHex("#3D4655"),
    border = fromHex("#3a4454"),
    text = fromHex("#ECF1F9"),
    muted = fromHex("#A7B2C2"),
    accent = fromHex("#c3cbd8"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F5BE4B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C0A0EF"),
    rolePremium = fromHex("#E7C36B"),
    ink = fromHex("#141820"),
    pop = fromHex("#2C313B"),
    filledSection = fromHex("#252c38"),
    overlayTrack = fromHex("#3c4657"),
    selectionChip = fromHex("#3c4657"),
    hairline = fromHex("#2c3442"),
    fill = fromHex("#b5becb"),
    rail = fromHex("#202631"),
}
