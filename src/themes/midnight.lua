--!strict
-- src/themes/midnight.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Midnight",
    isLight = false,
    outer = fromHex("#0e1117"),
    main = fromHex("#141820"),
    sidebar = fromHex("#181d26"),
    panel = fromHex("#1b2029"),
    row = fromHex("#252c37"),
    input = fromHex("#202631"),
    hover = fromHex("#2c3442"),
    selected = fromHex("#333c4b"),
    border = fromHex("#3a4454"),
    text = fromHex("#dee3eb"),
    muted = fromHex("#9aa5b5"),
    accent = fromHex("#c3cbd8"),
    statusActive = fromHex("#4ADE80"),
    ink = fromHex("#141820"),
    pop = fromHex("#1c212b"),
    filledSection = fromHex("#252c38"),
    overlayTrack = fromHex("#3c4657"),
    selectionChip = fromHex("#3c4657"),
    hairline = fromHex("#2c3442"),
    fill = fromHex("#b5becb"),
    rail = fromHex("#202631"),
}
