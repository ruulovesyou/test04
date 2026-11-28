--[[
    Sub UI / Rayfield V2 - Example Implementation
    Place this file in your executor and run it.
]]

local SubUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test_subject03/main/dist/SubUI.lua"))()

-- 1. Create the main window
local Window = SubUI:CreateWindow({
    Title = "UI Framework V18",
    Size = UDim2.fromOffset(920, 590),
    ToggleKey = Enum.KeyCode.RightShift,
})

-- 2. Create tabs
local TabConfig = Window:CreateTab("Configuration", "sliders")
local TabFeatures = Window:CreateTab("Additional features", "zap")
local TabPrefs = Window:CreateTab("Preferences", "settings")
local TabAdv = Window:CreateTab("Advanced", "wrench")

-- 3. Build the Configuration tab
local GroupConfig = TabConfig:CreateGroup("Configuration")

GroupConfig:AddParagraph(
    "info",
    "Configuration overview",
    "Customize individual features and their behavior. Changes apply to the current configuration profile."
)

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

-- 4. Build the Additional features tab
local GroupAdd = TabFeatures:CreateGroup("Additional features")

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

-- 5. Build the Preferences tab
local GroupPrefs = TabPrefs:CreateGroup("Preferences")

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

-- 6. Build the Advanced tab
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

-- 7. Notifications and runtime API
task.wait(1)
SubUI:Notify("UI Framework V18 loaded successfully.")

-- Programmatic flag access:
-- SubUI:SetFlag("autofarm", true)
-- local currentMode = SubUI:GetFlag("mode")

-- Save/load configs (when executor supports writefile/readfile):
-- SubUI:SaveConfig("my_config.json")
