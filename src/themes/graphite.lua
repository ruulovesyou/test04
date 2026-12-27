--!strict
-- src/themes/graphite.lua

local fromHex = (if script and script.Parent then require(script.Parent.color) else require("./color")).fromHex

return {
    name = "Graphite",
    isLight = false,
    outer = fromHex("#161614"),
    main = fromHex("#212124"),
    sidebar = fromHex("#1B1B1E"),
    panel = fromHex("#2B2B2F"),
    notificationAction = fromHex("#36363B"),
    notificationActionPrimary = fromHex("#453F2B"),
    notificationActionHover = fromHex("#4E4832"),
    notificationActionText = fromHex("#DEDCD2"),
    notificationActionPrimaryText = fromHex("#F7F5EE"),
    row = fromHex("#34343A"),
    input = fromHex("#3D3D44"),
    hover = fromHex("#474750"),
    selected = fromHex("#46412D"),
    border = fromHex("#4E4E56"),
    text = fromHex("#F5F4F0"),
    muted = fromHex("#B4B3A9"),
    accent = fromHex("#F0B429"),
    statusActive = fromHex("#4ADE80"),
    statusWarning = fromHex("#F59E0B"),
    statusError = fromHex("#F87171"),
    roleDeveloper = fromHex("#C4B5FD"),
    rolePremium = fromHex("#FCD34D"),
    ink = fromHex("#1A170D"),
    pop = fromHex("#303036"),
    filledSection = fromHex("#26262A"),
    overlayTrack = fromHex("#4F4F58"),
    selectionChip = fromHex("#544A2B"),
    hairline = fromHex("#38383F"),
    fill = fromHex("#F0B429"),
    rail = fromHex("#2E2E34"),
}
