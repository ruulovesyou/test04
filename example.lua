--[[
    Sub UI / UI Framework V18 - Responsive Desktop & Mobile Showcase
    Supports any Lucide icon name (https://lucide.dev/icons/) OR custom "rbxassetid://..."
]]

local SubUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"))()

-- 1. Create the main window (auto-scales cleanly for PC & Mobile when Scale = SubUI.Scale.Window or omitted)
local Window = SubUI:CreateWindow({
    Name = "UI Framework V18",
    Logo = "layout-grid", -- Accepts any Lucide name OR "rbxassetid://120245531583106"
    Keybind = Enum.KeyCode.RightShift,
    Scale = SubUI.Scale.Window, -- Leave blank for automatic PC/Mobile scale
    TextSize = 14,
    Theme = "Original",
})

-- 2. Create accordion sidebar categories (any Lucide icon name OR rbxassetid://)
local CatFarming = Window:CreateCategory("Farming", "zap")
local TabGeneral = CatFarming:CreateTab("General", "home")
local TabFeatures = CatFarming:CreateTab("Features", "sparkles")
local TabAdv = CatFarming:CreateTab("Advanced", "sliders")

local CatPlayer = Window:CreateCategory("Player", "user")
local TabPrefs = CatPlayer:CreateTab("Preferences", "palette")
local TabControls = CatPlayer:CreateTab("Controls", "keyboard")

-- 3. General tab (2-column layout)
local GroupConfig = TabGeneral:CreateGroup("Configuration", "sliders")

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

local GroupAdd = TabGeneral:CreateGroup("Additional features", "zap")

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

local GroupPrefs = TabGeneral:CreateGroup("Preferences", "palette")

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

local GroupInfo = TabGeneral:CreateGroup("Information", "info")

GroupInfo:AddParagraph(
    "info",
    "Configuration overview",
    "Customize individual features and their behavior. Changes apply to the current configuration profile."
)

-- 4. Features & Advanced tabs
local GroupFeatExtra = TabFeatures:CreateGroup("Additional features", "sparkles")
GroupFeatExtra:AddToggle("feat_extra", "Enable extended automation", false, function(val)
    print("Extended automation:", val)
end)

local GroupAdv = TabAdv:CreateGroup("Advanced", "wrench")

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

-- 5. Player tabs
local GroupPlayerPrefs = TabPrefs:CreateGroup("Display Preferences", "palette")
GroupPlayerPrefs:AddColor("accent_preview", "Preview tint", "#cccccc", function(val)
    print("Preview tint:", val)
end)

local GroupControls = TabControls:CreateGroup("Controls", "keyboard")
GroupControls:AddToggle("shortcuts", "Enable shortcuts", true, function(val)
    print("Shortcuts:", val)
end)
GroupControls:AddKeybind("interface_key", "Interface key", { key = "RightShift", mode = "Toggle" }, function(val)
    print("Keybind changed:", val.key, val.mode)
end)

-- 6. Notifier (supports Lucide icon names OR custom rbxassetid://)
task.wait(1)
SubUI.Notifier.new({
    Title = "Notification",
    Content = "UI Framework V18 loaded successfully!",
    Duration = 5,
    Icon = "zap", -- Or "rbxassetid://120245531583106"
})
