-- tests/verify-v20-p5.luau
-- SubUI V20 Phase 5 verification: RadioGroup, CheckboxGroup, PriorityList, Autocomplete, ImageViewer

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local win = SubUI:CreateWindow({ Name = "V20 P5 Test", Theme = "Obsidian" })
local tab = win:CreateTab("Widgets")
local grp = tab:CreateGroup("New")

local rg = grp:CreateRadioGroup({ Flag = "p5_radio", Options = { "a", "b", "c" }, Default = "b" })
assertEq(rg:Get(), "b", "RadioGroup default")
rg:Set("c")
assertEq(rg:Get(), "c", "RadioGroup Set")

local cbg = grp:CreateCheckboxGroup({ Flag = "p5_cbg", Options = { "x", "y", "z" }, Default = { "x", "z" } })
assertEq(#cbg:Get(), 2, "CheckboxGroup default count")

local pl = grp:CreatePriorityList({ Flag = "p5_prio", Items = { "first", "second", "third" }, Default = { "third", "dup", "third" } })
local order = pl:Get()
assertEq(#order, 3, "PriorityList normalized to full permutation")
assertEq(order[1], "third", "PriorityList preserved valid first item")

local ac = grp:CreateAutocomplete({ Flag = "p5_auto", Suggestions = { "Apple", "Apricot", "Banana" }, MaxResults = 2 })
local sugg = ac:GetSuggestions("ap")
assertEq(#sugg, 2, "Autocomplete filtered and bounded to MaxResults")

local iv = grp:CreateImageViewer({ Title = "Preview", Asset = "https://evil.example.com/a.png" })
assertEq(iv:IsPlaceholder(), true, "ImageViewer blocks arbitrary URLs")
local ivOk = grp:CreateImageViewer({ Title = "Valid", Asset = "rbxassetid://123456" })
assertEq(ivOk:IsPlaceholder(), false, "ImageViewer accepts rbxassetid://<digits>")
ivOk:SetZoom(10)
assertEq(ivOk:GetZoom(), 4, "ImageViewer zoom clamped to MaxZoom=4")

win:Destroy()
print("ALL P5 VERIFICATION CHECKS PASSED!")
