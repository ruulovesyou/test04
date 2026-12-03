--[[
    Sub UI / UI Framework V19 - Full Live Prototype Showcase
    Supports any Lucide icon name (https://lucide.dev/icons/) OR custom "rbxassetid://..."
]]

local source = game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua")
local chunk, compileError = loadstring(source, "@SubUI")
assert(chunk, compileError)
local SubUI = chunk()

-- 1. Create the main window (auto-scales cleanly for PC & Mobile when Scale = SubUI.Scale.Window or omitted)
local Window = SubUI:CreateWindow({
    Name = "SubUI V19",
    Logo = "layout-grid",
    Keybind = Enum.KeyCode.RightShift,
    Scale = SubUI.Scale.Window,
    TextSize = 14,
    Theme = "Original",
})

-- 2. Categories carry Lucide icons while sub-tabs show the clean V19 double-dot indicator
local CatFarming = Window:CreateCategory("Farming", "zap")
local TabGeneral = CatFarming:CreateTab("General")
local TabFeatures = CatFarming:CreateTab("Features")
local TabAdv = CatFarming:CreateTab("Advanced")

local CatPlayer = Window:CreateCategory("Player", "user")
local TabPrefs = CatPlayer:CreateTab("Preferences")
local TabControls = CatPlayer:CreateTab("Controls")

local CatUtils = Window:CreateCategory("Utilities", "wrench")
local TabTools = CatUtils:CreateTab("Tools")
local TabNested = CatUtils:CreateTab("Nested")

local CatMisc = Window:CreateCategory("Miscellaneous", "sparkles")
local TabStatus = CatMisc:CreateTab("Status")

-- 3. General tab (2-column layout with rich control variety)
local GroupConfig = TabGeneral:CreateGroup("Configuration", "sliders")

GroupConfig:AddDropdown("mode", "Mode", "Default", { "Default", "Automatic", "Manual", "Custom" }, function(val)
    print("Mode changed to:", val)
end)

GroupConfig:AddToggle("autofarm", "Autofarm", false, function(val)
    print("Autofarm:", val)
end, nil, {
    Tooltip = "Automates target collection when enabled. Click the gear for sub-settings.",
    Settings = true,
    StatusDot = true,
})

GroupConfig:AddToggle("feature_b", "Feature B", false, function(val)
    print("Feature B:", val)
end, nil, {
    Tooltip = "Secondary automation pass with configurable adjustment.",
    Settings = true,
})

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
end, nil, {
    Settings = true,
})

GroupAdd:AddSlider("adjustment", "Adjustment", 65, 0, 100, 1, function(val)
    print("Adjustment:", val .. "%")
end, "%")

GroupAdd:AddDual("range", "Range", { 20, 80 }, 0, 100, 1, function(val)
    print("Range set to:", val[1], "to", val[2])
end)

GroupAdd:AddNumber("value", "Value", 10, 0, 1000, 1, function(val)
    print("Value:", val)
end)

local GroupPrefs = TabGeneral:CreateGroup("Preferences", "palette")

GroupPrefs:AddCheckbox("indicators", "Show indicators", true, function(val)
    print("Indicators:", val)
end)

GroupPrefs:AddDropdown("display", "Display", "Standard", { "Standard", "Minimal" }, function(val)
    print("Display mode:", val)
end)

GroupPrefs:AddSegment("layout", "Layout", "Grid", { "Grid", "List" }, function(val)
    print("Layout:", val)
end)

GroupPrefs:AddColor("display_color", "Display color", "#bbbbbb", function(val)
    print("Color changed to:", val)
end)

local GroupInfo = TabGeneral:CreateGroup("Information", "info")

GroupInfo:AddParagraph(
    "info",
    "Configuration overview",
    "Customize individual features and their behavior. Right-click any control to pin it to Favorites, or press Ctrl+K to search."
)

-- 4. Features & Advanced tabs (with live reactive Depends reveal)
local GroupFeatExtra = TabFeatures:CreateGroup("Extended options", "sparkles")
GroupFeatExtra:AddToggle("feat_extra", "Enable extended automation", false, function(val)
    print("Extended automation:", val)
end, nil, {
    Tooltip = "Unlocks extended multi-target scanning.",
})

local GroupAdv = TabAdv:CreateGroup("Advanced", "wrench")

GroupAdv:AddToggle("advanced", "Advanced option", false, function(val)
    print("Advanced option:", val)
end, nil, {
    Tooltip = "Reveals Delay, Intensity and Range below",
    Settings = true,
})

GroupAdv:AddSlider("delay", "Delay", 250, 0, 1000, 25, function(val)
    print("Delay:", val .. "ms")
end, "ms", nil, {
    Depends = { flag = "advanced", equals = true },
})

GroupAdv:AddSlider("intensity", "Intensity", 3, 1, 5, 1, function(val)
    print("Intensity:", val)
end, "", nil, {
    Depends = { flag = "advanced", equals = true },
})

GroupAdv:AddDual("delay_range", "Range", { 150, 750 }, 0, 1000, 25, function(val)
    print("Range:", val[1], "-", val[2])
end, "ms", nil, {
    Depends = { flag = "advanced", equals = true },
})

-- 5. Player -> Preferences & Controls
local GroupPlayerPrefs = TabPrefs:CreateGroup("Display", "sliders-horizontal")
GroupPlayerPrefs:AddCheckbox("notif_enabled", "Show notifications", true, function(val)
    print("Notifications enabled:", val)
end)
GroupPlayerPrefs:AddStepper("quantity", "Quantity", 10, 1, 100, 1, function(val)
    print("Quantity:", val)
end)

local GroupInputs = TabControls:CreateGroup("Input bindings", "keyboard")
GroupInputs:AddSegment("input_mode", "Input mode", "Auto", { "Auto", "Manual" }, function(val)
    print("Input mode:", val)
end)
local shortcutStatus = GroupInputs:AddStatus("shortcut_status", "Shortcut status", "Idle")
GroupInputs:AddKeybind("hotkey", "Action shortcut", { key = "F8", mode = "Toggle" }, nil, nil, {
    OnActivated = function(active)
        shortcutStatus:Set(if active then "Active" else "Idle", active)
        print("Hotkey triggered! Active:", active)
    end,
})

-- 6. Utilities -> Tools (live animated progress bar) & Nested inline sub-tabs
local GroupTools = TabTools:CreateGroup("Actions", "play")
local demoProgress = GroupTools:AddProgress("demo_progress", "Processing", 0, 0, 100)
local demoRunning = false
GroupTools:AddButton("run_demo", "Demo task", "Run demo", function()
    if demoRunning then return end
    demoRunning = true
    demoProgress:Set(0)
    task.spawn(function()
        for pct = 0, 100, 10 do
            demoProgress:Set(pct)
            task.wait(0.08)
        end
        demoRunning = false
        SubUI:Notify({
            Title = "Demo complete",
            Content = "Processing reached 100%.",
            Duration = 3,
            Icon = "check",
        })
    end)
end)
GroupTools:AddButton("reset_all", "Restore defaults", "Reset", function()
    Window:Confirm("Reset configuration?", "This restores default values for the active session.", function()
        SubUI:Notify("Defaults restored")
    end)
end)

local GroupNested = TabNested:CreateGroup("Inline Sub-Tabs", "layers")
local nestedCard = GroupNested:CreateNested({ Title = "Sections", Tabs = { "General", "Advanced" } })
local nestedGen = nestedCard:GetTab("General")
nestedGen:AddToggle("nested_enable", "Enable sub-module", true, function(v) print("Nested enable:", v) end)
nestedGen:AddInput("nested_label", "Profile tag", "v18-live", function(v) print("Profile tag:", v) end)
local nestedAdv = nestedCard:GetTab("Advanced")
nestedAdv:AddStepper("nested_threads", "Worker count", 4, 1, 16, 1, function(v) print("Workers:", v) end)

-- 7. Miscellaneous -> Status
local GroupStatus = TabStatus:CreateGroup("System", "activity")
GroupStatus:AddStatus("ui_state", "Framework state", "Live", true)
GroupStatus:AddParagraph("about", "UI Framework V19", "Full Lucide icon set, 6 themes, live Favorites, Ctrl+K quick search, reactive depends, and toggle sub-settings.")

SubUI.Notifier.new({
    Title = "SubUI V19",
    Content = "Obsidian Glass loaded. Press RightShift to toggle, Ctrl+K to search.",
    Duration = 5,
    Icon = "sparkles",
})
