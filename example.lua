--[[
    Sub UI / UI Framework V19.1 - Full Live Prototype Showcase
    Supports any Lucide icon name (https://lucide.dev/icons/) OR custom "rbxassetid://..."
]]

local source = game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua")
local chunk, compileError = loadstring(source, "@SubUI")
assert(chunk, compileError)
local SubUI = chunk()

-- 1. Create the main window (auto-scales cleanly for PC & Mobile when Scale = SubUI.Scale.Window or omitted)
local Window = SubUI:CreateWindow({
    Name = "SubUI V19.1",
    Logo = "layout-grid",
    Keybind = Enum.KeyCode.RightShift,
    Scale = SubUI.Scale.Window,
    TextSize = 14,
    Theme = "Original",
})

-- 2. Categories carry Lucide icons while sub-tabs show the clean V19.1 double-dot indicator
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

-- 3. General tab (2-column layout showcasing upgraded monochrome components)
local GroupConfig = TabGeneral:CreateGroup("Configuration", "sliders")

GroupConfig:AddDropdown("mode", "Mode", "Default", { "Default", "Automatic", "Manual", "Balanced", "Precision", "Stealth", "Custom" }, function(val)
    print("Mode changed to:", val)
end, nil, {
    Description = "More than 6 options automatically enables live search inside the dropdown.",
})

GroupConfig:AddToggle("autofarm", "Autofarm", false, function(val)
    print("Autofarm:", val)
end, nil, {
    Description = "Automates target collection when enabled. Click + to expand or use the gear icon for sub-settings.",
    Tooltip = "Automates target collection when enabled.",
    Shortcut = "RightShift",
    Settings = true,
    StatusDot = true,
})

GroupConfig:AddToggle("feature_b", "Feature B", false, function(val)
    print("Feature B:", val)
end, nil, {
    Description = "Secondary automation pass with configurable adjustment.",
    Settings = true,
})

GroupConfig:AddMulti(
    "selection",
    "Selection",
    { "Option A", "Option C" },
    { "Option A", "Option B", "Option C", "Option D" },
    function(val)
        print("Selection updated:", table.concat(val, ", "))
    end,
    nil,
    {
        Description = "Select multiple targets or use Select All / Clear All.",
    }
)

local GroupAdd = TabGeneral:CreateGroup("Additional features", "zap")

GroupAdd:AddToggle("feature_c", "Feature C", true, function(val)
    print("Feature C:", val)
end, nil, {
    Settings = true,
})

GroupAdd:AddSlider("adjustment", "Adjustment", 65, 0, 100, 1, function(val)
    print("Adjustment:", val .. "%")
end, "%", nil, {
    Description = "Hover the slider to reveal min/max limits and the reset button.",
})

GroupAdd:AddDual("range", "Range", { 20, 80 }, 0, 100, 1, function(val)
    print("Range set to:", val[1], "to", val[2])
end)

GroupAdd:AddInput("profile_tag", "Profile tag", "", function(val)
    print("Profile tag:", val)
end, nil, {
    Description = "Uses element name as dim italic placeholder; hover to clear.",
    Validate = function(v)
        if #v > 24 then return false, "Keep under 24 characters" end
        return true
    end,
})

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
end, nil, {
    Description = "Click swatch for 240px floating HSV/RGB/HEX & opacity picker with recent colors.",
})

GroupPrefs:AddInput("api_token", "Access token", "", function(val)
    print("Token updated (length):", #val)
end, nil, {
    Password = true,
    Description = "Password values are masked with a visibility toggle and excluded from saved configs.",
})

local GroupInfo = TabGeneral:CreateGroup("Information", "info")

GroupInfo:AddParagraph(
    "info",
    "Configuration overview",
    "Customize individual features and their behavior across all six themes. Click the star icon on any control to pin it to Favorites, or click the gear icon to open its dedicated settings popup. Press Ctrl+K at any time to jump directly to any control.",
    "info",
    {
        Badge = "New",
    }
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
    SubUI:Notify("Defaults restored")
end, nil, {
    Destructive = true,
    Confirm = {
        Title = "Reset configuration?",
        Body = "This restores default values for the active session.",
        ConfirmText = "Reset",
        CancelText = "Cancel",
    },
})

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
GroupStatus:AddParagraph("about", "UI Framework V19.1", "Full Lucide icon set, 6 themes, live Favorites, Ctrl+K quick search, reactive depends, and toggle sub-settings.")

-- Gen2 Ergonomics Showcase (direct tab:Create*, Stat, stepped Progress, Console, Divider)
local TabGen2 = Window:CreateTab({ name = "Gen2 API", icon = "terminal" })
local genStat = TabGen2:CreateStat({ name = "Active FPS", value = 60, unit = " FPS", icon = "activity" })
local genSteps = TabGen2:CreateProgress({ name = "Pipeline Stage", steps = 4, value = 3, icon = "layers" })
TabGen2:CreateDivider({ rule = true })
local genConsole = TabGen2:CreateConsole({ name = "Runtime Console", height = 110, follow = true, timestamps = true, maxLines = 100 })
genConsole:Info("SubUI V19.1 Gen2 API initialized")
genConsole:Success("Zero-Asset & SecureMode V2 ready")
TabGen2:CreateButton({
    name = "Log Test Event",
    buttonText = "Append",
    callback = function()
        genStat:Set(math.round(SubUI.Utility.Runtime.getFPS()))
        genSteps:Set(4)
        genConsole:Info("Button triggered via direct tab:CreateButton")
    end,
})

SubUI.Notifier.new({
    Title = "SubUI V19.1",
    Content = "Obsidian Glass loaded. Press RightShift to toggle, Ctrl+K to search.",
    Duration = 5,
    Icon = "sparkles",
})
