--[[
    Sub UI / UI Framework V18 - Exact HTML Layout Showcase
    Place this file in your executor and run it.
]]

local SubUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test_subject03/main/dist/SubUI.lua"))()

-- 1. Create the main window (exact 920x590 V18 layout)
local Window = SubUI:CreateWindow({
    Title = "UI Framework V18",
    Size = UDim2.fromOffset(920, 590),
    Theme = "Original",
    ToggleKey = Enum.KeyCode.RightShift,
})

-- 2. Create accordion sidebar categories (matches HTML sidebar)
local CatFarming = Window:CreateCategory("Farming", "zap")
local TabGeneral = CatFarming:CreateTab("General")
local TabFeatures = CatFarming:CreateTab("Features")
local TabAdv = CatFarming:CreateTab("Advanced")

local CatPlayer = Window:CreateCategory("Player", "user")
local TabPrefs = CatPlayer:CreateTab("Preferences")
local TabControls = CatPlayer:CreateTab("Controls")

-- 3. General tab (2-column layout: Configuration + Additional features + Preferences + Information)
local GroupConfig = TabGeneral:CreateGroup("Configuration")

GroupConfig:AddDropdown("mode", "Mode", "Default", { "Default", "Automatic", "Manual", "Custom" }, function(val)
    print("Mode changed to:", val)
end)

GroupConfig:AddToggle("autofarm", "Autofarm", false, function(val)
    print("Autofarm:", val)
end)

GroupConfig:AddToggle("feature_b", "Feature B", false, function(val)
    print("Feature B:", val)
end)

GroupConfig:AddMulti(
    "selection",
    "Selection",
    { "Option A", "Option C" },
    { "Option A", "Option B", "Option C", "Option D" },
    function(val)
        print("Selection updated:", table.concat(val, ", "))
    end
)

local GroupAdd = TabGeneral:CreateGroup("Additional features")

GroupAdd:AddToggle("feature_c", "Feature C", true, function(val)
    print("Feature C:", val)
end)

GroupAdd:AddSlider("adjustment", "Adjustment", 65, 0, 100, 1, function(val)
    print("Adjustment:", val .. "%")
end, "%")

GroupAdd:AddDual("range", "Range", { 20, 80 }, 0, 100, 1, function(val)
    print("Range set to:", val[1], "to", val[2])
end)

GroupAdd:AddSlider("value", "Value", 10, 0, 1000, 1, function(val)
    print("Value:", val)
end)

local GroupPrefs = TabGeneral:CreateGroup("Preferences")

GroupPrefs:AddToggle("indicators", "Show indicators", true, function(val)
    print("Indicators:", val)
end)

GroupPrefs:AddDropdown("display", "Display", "Standard", { "Standard", "Minimal" }, function(val)
    print("Display mode:", val)
end)

GroupPrefs:AddDropdown("layout", "Layout", "Grid", { "Grid", "List" }, function(val)
    print("Layout:", val)
end)

GroupPrefs:AddColor("display_color", "Display color", "#bbbbbb", function(val)
    print("Color changed to:", val)
end)

local GroupInfo = TabGeneral:CreateGroup("Information")

GroupInfo:AddParagraph(
    "info",
    "Configuration overview",
    "Customize individual features and their behavior. Changes apply to the current configuration profile."
)

-- 4. Features & Advanced tabs
local GroupFeatExtra = TabFeatures:CreateGroup("Additional features")
GroupFeatExtra:AddToggle("feat_extra", "Enable extended automation", false, function(val)
    print("Extended automation:", val)
end)

local GroupAdv = TabAdv:CreateGroup("Advanced")

GroupAdv:AddToggle("advanced", "Advanced option", false, function(val)
    print("Advanced option:", val)
end)

GroupAdv:AddSlider("delay", "Delay", 250, 0, 1000, 25, function(val)
    print("Delay:", val .. "ms")
end, "ms")

GroupAdv:AddSlider("intensity", "Intensity", 3, 1, 5, 1, function(val)
    print("Intensity:", val)
end)

GroupAdv:AddDual("delay_range", "Delay range", { 150, 750 }, 0, 1000, 25, function(val)
    print("Delay range:", val[1], "-", val[2])
end, "ms")

-- 5. Player -> Preferences & Controls tabs
local GroupPlayerPrefs = TabPrefs:CreateGroup("Display Preferences")
GroupPlayerPrefs:AddColor("accent_preview", "Preview tint", "#cccccc", function(val)
    print("Preview tint:", val)
end)

local GroupControls = TabControls:CreateGroup("Controls")
GroupControls:AddToggle("shortcuts", "Enable shortcuts", true, function(val)
    print("Shortcuts:", val)
end)
GroupControls:AddKeybind("interface_key", "Interface key", { key = "RightShift", mode = "Toggle" }, function(val)
    print("Keybind changed:", val.key, val.mode)
end)

-- 6. Notifications & Runtime API
task.wait(1)
SubUI:Notify("UI Framework V18 loaded successfully.")
