-- Run with a local checkout and resize the window to inspect reflow.
local ui = assert(loadstring(readfile("dist/SubUI.lua"), "@SubUI"))()
local window = ui:CreateWindow({Name = "Group layout lab", ConfigName = "SubUI_NestedLab", ConfigFolder = "SubUI_Demos"})
local category = window:CreateCategory("Layouts")
local tab = category:CreateTab("Composition", {Layout = "Nested"})
local function toggle(group, title, id)
    group:CreateToggle({Title = title, Flag = "layout_lab." .. id})
end

local equal = tab:CreateGroup()
for i, title in ipairs({"General", "Appearance"}) do
    local panel = equal:CreateGroup({Title = title, Direction = "Vertical", Collapsible = true})
    toggle(panel, "Show labels", "labels" .. i)
    toggle(panel, "Enable preview", "preview" .. i)
end

local mixed = tab:CreateGroup({direction = "horizontal", align = "stretch"})
local wide = mixed:CreateGroup({title = "Three shares", weight = 3, direction = "column"})
local narrow = mixed:CreateGroup({surface = true, header = false, weight = 2, direction = "column"})
toggle(wide, "Highlight selection", "selection")
toggle(narrow, "Show hints", "hints")
local full = mixed:CreateGroup({width = "full", title = "Responsive layout", direction = "column"})
full:CreateParagraph({Title = "Try resizing", Text = "Narrow the window until the columns stack, then widen it. The toggle values stay with their panels."})
local deep = full:CreateGroup({direction = "row", gap = 8})
for i = 1, 3 do
    local column = deep:CreateGroup({direction = "column", surface = true, minWidth = 144})
    toggle(column, "Option " .. i, "deep" .. i)
end
local bottom = tab:CreateGroup({title = "Preferences", width = "full", collapsible = true, collapsed = true})
toggle(bottom, "Remember view", "remember")
tab:Select()
return window
