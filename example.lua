--[[
    Sub UI / UI Framework V20.0 - Full Live Prototype Showcase
    Supports any Lucide icon name (https://lucide.dev/icons/) OR custom "rbxassetid://..."
]]

local source = game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua")
local chunk, compileError = loadstring(source, "@SubUI")
assert(chunk, compileError)
local SubUI = chunk()

-- 1. Create the main window (auto-scales cleanly for PC & Mobile when Scale = SubUI.Scale.Window or omitted)
local Window = SubUI:CreateWindow({
    Name = "SubUI V20",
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
GroupStatus:AddParagraph("about", "UI Framework V19", "Full Lucide icon set, 6 themes, live Favorites, Ctrl+K quick search, reactive depends, and toggle sub-settings.")

-- Gen2 Ergonomics Showcase (direct tab:Create*, Stat, stepped Progress, Console, Divider)
local TabGen2 = Window:CreateTab({ name = "Gen2 API", icon = "terminal" })
local genStat = TabGen2:CreateStat({ name = "Active FPS", value = 60, unit = " FPS", icon = "activity" })
local genSteps = TabGen2:CreateProgress({ name = "Pipeline Stage", steps = 4, value = 3, icon = "layers" })
TabGen2:CreateDivider({ rule = true })
local genConsole = TabGen2:CreateConsole({ name = "Runtime Console", height = 110, follow = true, timestamps = true, maxLines = 100 })
genConsole:Info("SubUI V19 Gen2 API initialized")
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

-- =========================================================================
-- 8. SubUI V20.0 Showcase (All New Components, Layout, State, Theme & SDK)
-- =========================================================================
local CatV20 = Window:CreateCategory("V20 Showcase", "sparkles")
local TabV20Widgets = CatV20:CreateTab("Widgets")
local TabV20Layout = CatV20:CreateTab("Layout & Panels")
local TabV20Tools = CatV20:CreateTab("State & DevTools")

-- 8A. New Components (#26-#30) + Extensions (#21-#25)
local GroupV20New = TabV20Widgets:CreateGroup({ Title = "New V20 Components", Icon = "layers", PanelId = "v20_widgets" })

GroupV20New:CreateRadioGroup({
    Flag = "v20_target_mode",
    Title = "Target Mode (Radio)",
    Options = {
        { Id = "nearest", Title = "Nearest" },
        { Id = "lowest", Title = "Lowest HP" },
        { Id = "boss", Title = "Boss Priority" },
    },
    Default = "nearest",
    Callback = function(v) print("[V20] Radio:", v) end,
})

GroupV20New:CreateCheckboxGroup({
    Flag = "v20_esp_layers",
    Title = "ESP Layers (Checkbox Group)",
    Options = {
        { Id = "box", Title = "Bounding Box" },
        { Id = "name", Title = "Nameplate" },
        { Id = "dist", Title = "Distance" },
    },
    Default = { "box", "name" },
    Callback = function(v) print("[V20] CheckboxGroup:", table.concat(v, ", ")) end,
})

GroupV20New:CreatePriorityList({
    Flag = "v20_loot_order",
    Title = "Loot Priority (Reorderable)",
    Items = {
        { Id = "mythic", Title = "Mythic Drops" },
        { Id = "gems", Title = "Gems & Currency" },
        { Id = "potions", Title = "Potions" },
    },
    Callback = function(order) print("[V20] Priority:", table.concat(order, " > ")) end,
})

GroupV20New:CreateAutocomplete({
    Flag = "v20_teleport_search",
    Title = "Teleport Zone (Autocomplete)",
    Placeholder = "Search zone...",
    Suggestions = { "Spawn Hub", "Volcano Raid", "Frost Citadel", "Sky Sanctum", "Abyssal Vault" },
    MaxResults = 4,
    Callback = function(v) print("[V20] Autocomplete:", v) end,
})

GroupV20New:CreateImageViewer({
    Title = "Map Preview (ImageViewer)",
    Asset = "rbxassetid://0",
    Height = 120,
    MaxZoom = 4,
})

local GroupV20Ext = TabV20Widgets:CreateGroup("V20 Extensions", "sliders")

local durationUnits = {
    { Suffix = "ms", Factor = 1 },
    { Suffix = "s", Factor = 1000 },
}

GroupV20Ext:CreateInput({
    Flag = "v20_delay_ms",
    Title = "Delay (Unit-Aware + Scrubbable)",
    Mode = "number",
    Default = 250,
    Min = 0,
    Max = 10000,
    Step = 50,
    Units = durationUnits,
    DefaultUnit = "ms",
    Scrubbable = true,
    ScrubSensitivity = 1,
    Callback = function(v) print("[V20] Canonical ms:", v) end,
})

GroupV20Ext:CreateSlider({
    Flag = "v20_slider_dur",
    Title = "Cooldown (Unit-Aware Slider)",
    Min = 0,
    Max = 5000,
    Default = 1000,
    Step = 100,
    Units = durationUnits,
    Unit = "ms",
})

local splitBtn = GroupV20Ext:CreateButton({
    Title = "Split Action Button",
    ButtonText = "Run",
    Callback = function()
        Window:Notify({
            Title = "Primary Action",
            Content = "Main button executed.",
            Actions = {
                { Title = "Undo", Callback = function() print("[V20] Actionable toast Undo clicked") end },
            },
        })
    end,
    SecondaryActions = {
        { Title = "Run Quietly", Icon = "volume-x", Callback = function() print("[V20] Secondary: Quiet") end },
        { Title = "Reset Defaults", Icon = "rotate-ccw", Danger = true, Callback = function() GroupV20Ext:ResetControls() end },
    },
})

-- 8B. Layout (#13-#16) & Detachable / Dockable Panels (#19-#20)
local GroupV20Layout = TabV20Layout:CreateGroup({ Title = "Stacks, Grid & Docking", Icon = "layout-grid", PanelId = "v20_dock_demo" })

local hStack = GroupV20Layout:CreateContainer({ Direction = "Horizontal", Gap = 6 })
hStack:AddButton("v20_stack_a", "HStack A", "A", function() print("[V20] HStack A") end)
hStack:AddButton("v20_stack_b", "HStack B", "B", function() print("[V20] HStack B") end)

local grid = GroupV20Layout:CreateGrid({ MinCellWidth = 140, MaxColumns = 2, CellHeight = 34, Gap = 6 })
grid:AddToggle("v20_grid_1", "Grid Cell 1", true)
grid:AddToggle("v20_grid_2", "Grid Cell 2", false)

local activePanel = nil
GroupV20Layout:CreateButton({
    Title = "Detach / Dock Panel",
    ButtonText = "Toggle Detach",
    Callback = function()
        if activePanel and activePanel:IsDetached() then
            activePanel:Reattach()
            activePanel = nil
        else
            activePanel = GroupV20Layout:Detach({ Title = "Detached Layout Panel" })
            if activePanel then
                Window:DockPanel(activePanel, "Right", 280)
            end
        end
    end,
})

-- 8C. State Transactions (#09-#11), Theme Studio (#34-#36), SDK (#38), Diagnostics (#39-#40), Tour (#25)
local GroupV20Dev = TabV20Tools:CreateGroup("State, Theme Studio & SDK", "wrench")

local computedSummary = Window:Computed({ "v20_delay_ms" }, function(vals)
    return "Delay = " .. tostring(vals.v20_delay_ms or 0) .. " ms"
end)

GroupV20Dev:CreateButton({
    Title = "Atomic Transaction",
    ButtonText = "Commit Batch",
    Callback = function()
        local ok, err = Window:Transaction(function(tx)
            tx:Set("v20_target_mode", "boss")
            tx:Set("v20_delay_ms", 500)
        end)
        print("[V20] Transaction:", ok, err, computedSummary:Get())
    end,
})

GroupV20Dev:CreateButton({
    Title = "Scoped Reset (Widgets Group)",
    ButtonText = "Reset Group",
    Callback = function()
        local n = GroupV20New:ResetControls()
        print("[V20] Scoped reset count:", n)
    end,
})

GroupV20Dev:CreateButton({
    Title = "Theme Studio (Draft Preview)",
    ButtonText = "Open Studio",
    Callback = function()
        local studio = Window:OpenThemeStudio()
        local harmony = studio:GenerateHarmony("#4A90E2", "complementary")
        local audit = studio:AuditContrast()
        print("[V20] Harmony accent:", harmony.accent, "| Contrast issues:", #audit.issues)
        studio:Cancel()
    end,
})

GroupV20Dev:CreateButton({
    Title = "UI Diagnostics & Issue Bundle",
    ButtonText = "Collect",
    Callback = function()
        local diag = Window:CollectUIDiagnostics({ Layout = true, Contrast = true, Resources = true })
        local okB, resB = Window:ExportIssueBundle({ PreviewOnly = true })
        print("[V20] Modality:", Window:GetInputModality(), "| Layout issues:", #diag.layoutIssues, "| Bundle ok:", okB, resB and #resB.json or 0)
    end,
})

GroupV20Dev:CreateButton({
    Title = "Contextual Onboarding Tour",
    ButtonText = "Start Tour",
    Callback = function()
        local tour = Window:StartTour({
            { Target = splitBtn._row, Title = "Split Button", Text = "Use the chevron for secondary actions." },
        }, {
            OnFinish = function(reason) print("[V20] Tour finished:", reason) end,
        })
        task.delay(2, function() tour.Next() end)
    end,
})

pcall(function()
    SubUI:RegisterComponent({
        kind = "ExampleBanner",
        mount = function(ctx)
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 0, 26)
            lbl.BackgroundTransparency = 1
            lbl.Text = "Custom SDK Component mounted via SubUI:RegisterComponent"
            lbl.TextSize = 11
            lbl.TextColor3 = ctx.theme:get("muted")
            lbl.Parent = ctx.parent
            return { root = lbl }
        end,
    })
    GroupV20Dev:CreateCustom("ExampleBanner", {})
end)

Window:Notify({
    Title = "SubUI V20.0",
    Content = "Obsidian Glass V20 loaded. RightShift to toggle, Ctrl+K to search.",
    Duration = 6,
    Icon = "sparkles",
    Actions = {
        { Title = "Open V20 Tab", Callback = function() Window:Navigate(TabV20Widgets) end },
    },
})
