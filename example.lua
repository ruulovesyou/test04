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
    ToggleKey = Enum.KeyCode.RightShift,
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

-- =========================================================================
-- 9. Definitive V20 Developer Showcase & Visual Testing Playground
-- Every section below is interactive and uses public APIs from src/.
-- =========================================================================
local CatShowcase = Window:CreateCategory("Developer Showcase", "scan-eye")
local TabInputs = CatShowcase:CreateTab("Inputs")
local TabControls = CatShowcase:CreateTab("Controls")
local TabLayouts = CatShowcase:CreateTab("Layouts")
local TabContainers = CatShowcase:CreateTab("Containers")
local TabNavigation = CatShowcase:CreateTab("Navigation")
local TabPopups = CatShowcase:CreateTab("Popups")
local TabNotifications = CatShowcase:CreateTab("Notifications")
local TabThemes = CatShowcase:CreateTab("Themes")
local TabConfigs = CatShowcase:CreateTab("Configs")
local TabPanels = CatShowcase:CreateTab("Panels")
local TabV20Features = CatShowcase:CreateTab("V20 Features")
local TabVisualQA = CatShowcase:CreateTab("Visual QA")

-- Inputs: text, numeric, selection, color, autocomplete, and image states.
local InputGroup = TabInputs:CreateGroup({ Title = "Input controls", Icon = "text-cursor-input" })
InputGroup:CreateInput({
    Flag = "showcase_text",
    Title = "Text input",
    Placeholder = "Type a long value to test truncation...",
    Default = "",
    Description = "Focused, empty, long-text, and validation behavior.",
    Validate = function(value)
        if #value > 48 then return false, "Keep the value under 48 characters" end
        return true
    end,
    Callback = function(value) print("[Showcase] text:", value) end,
})
InputGroup:CreateInput({
    Flag = "showcase_password",
    Title = "Password input",
    Placeholder = "Masked input",
    Password = true,
    Callback = function(value) print("[Showcase] password length:", #value) end,
})
InputGroup:CreateInput({
    Flag = "showcase_number",
    Title = "Unit-aware scrubbable number",
    Mode = "number",
    Default = 250,
    Min = 0,
    Max = 10000,
    Step = 50,
    Units = { { Suffix = "ms", Factor = 1 }, { Suffix = "s", Factor = 1000 } },
    DefaultUnit = "ms",
    Scrubbable = true,
    Callback = function(value) print("[Showcase] canonical milliseconds:", value) end,
})
InputGroup:CreateSlider({
    Flag = "showcase_slider",
    Title = "Unit-aware slider",
    Min = 0,
    Max = 5000,
    Default = 1000,
    Step = 100,
    Units = { { Suffix = "ms", Factor = 1 }, { Suffix = "s", Factor = 1000 } },
    DefaultUnit = "ms",
    Callback = function(value) print("[Showcase] slider:", value) end,
})
InputGroup:CreateDual({
    Flag = "showcase_dual",
    Title = "Dual range slider",
    Min = 0,
    Max = 100,
    Default = { 20, 80 },
    Step = 5,
    Unit = "%",
    Callback = function(value) print("[Showcase] range:", value[1], value[2]) end,
})

local SelectionGroup = TabInputs:CreateGroup("Selection inputs", "list-filter")
SelectionGroup:CreateDropdown({
    Flag = "showcase_dropdown",
    Title = "Searchable dropdown",
    Options = { "Short", "Balanced", "Long option with overflow text", "Disabled preview" },
    Default = "Balanced",
    Callback = function(value) print("[Showcase] dropdown:", value) end,
})
SelectionGroup:CreateMulti({
    Flag = "showcase_multi",
    Title = "Multi-select dropdown",
    Options = { "Players", "NPCs", "Items", "Objectives" },
    Default = { "Players", "Items" },
    Callback = function(value) print("[Showcase] multi:", table.concat(value, ", ")) end,
})
SelectionGroup:CreateColorPicker({
    Flag = "showcase_color",
    Title = "Color picker",
    Default = Color3.fromRGB(74, 222, 128),
    Callback = function(value) print("[Showcase] color:", value) end,
})
SelectionGroup:CreateAutocomplete({
    Flag = "showcase_autocomplete",
    Title = "Local autocomplete",
    Placeholder = "Search a location...",
    Suggestions = { "Spawn Hub", "Volcano Raid", "Frost Citadel", "Sky Sanctum", "Abyssal Vault" },
    MaxResults = 4,
    Callback = function(value) print("[Showcase] autocomplete:", value) end,
})
SelectionGroup:CreateImageViewer({
    Title = "Image viewer: valid asset",
    Asset = "rbxassetid://0",
    Height = 120,
})
SelectionGroup:CreateImageViewer({
    Title = "Image viewer: denied asset placeholder",
    Asset = "https://example.invalid/image.png",
    Height = 90,
})

-- Controls: all legacy control variants plus disabled, settings, tooltips, and actions.
local ControlGroup = TabControls:CreateGroup({ Title = "Legacy controls", Icon = "sliders-horizontal" })
ControlGroup:CreateButton({
    Flag = "showcase_button",
    Title = "Primary action",
    ButtonText = "Run action",
    Callback = function() print("[Showcase] primary button") end,
    SecondaryActions = {
        { Title = "Secondary", Icon = "copy", Callback = function() print("[Showcase] secondary action") end },
        { Title = "Danger action", Icon = "trash-2", Danger = true, Confirm = true, Callback = function() print("[Showcase] confirmed danger action") end },
    },
})
ControlGroup:CreateToggle({
    Flag = "showcase_toggle",
    Title = "Toggle with settings",
    Default = true,
    Settings = true,
    StatusDot = true,
    Tooltip = "Hover to inspect the tooltip state.",
    Callback = function(value) print("[Showcase] toggle:", value) end,
})
ControlGroup:CreateCheckbox({ Flag = "showcase_checkbox", Title = "Checkbox", Default = false, Callback = function(value) print("[Showcase] checkbox:", value) end })
ControlGroup:CreateSegmented({ Flag = "showcase_segment", Title = "Segmented control", Options = { "Auto", "Manual", "Safe" }, Default = "Auto", Callback = function(value) print("[Showcase] segment:", value) end })
ControlGroup:CreateKeybind({ Flag = "showcase_keybind", Title = "Keybind", Default = Enum.KeyCode.F, Callback = function(value) print("[Showcase] keybind:", value) end })
ControlGroup:CreateStatus({ Flag = "showcase_status", Title = "Status indicator", Default = "Ready" })
ControlGroup:CreateStat({ Title = "Stat", Value = "144", Unit = " FPS", Icon = "activity" })
ControlGroup:CreateProgress({ Title = "Progress", Value = 0.65 })
ControlGroup:CreateDivider({ rule = true })
ControlGroup:CreateText({ Text = "Plain text state with a long line for overflow inspection." })
ControlGroup:CreateParagraph({ Title = "Paragraph", Content = "A readable paragraph demonstrates wrapping, spacing, and muted content tokens." })

local Gen2Group = TabControls:CreateGroup("Gen2 positional API", "terminal")
Gen2Group:AddButton("showcase_gen2_button", "Gen2 button", "Append", function() print("[Showcase] Gen2 button") end)
Gen2Group:AddToggle("showcase_gen2_toggle", "Gen2 toggle", false, function(value) print("[Showcase] Gen2 toggle:", value) end)
Gen2Group:AddCheckbox("showcase_gen2_checkbox", "Gen2 checkbox", true, function(value) print("[Showcase] Gen2 checkbox:", value) end)
Gen2Group:AddSegment("showcase_gen2_segment", "Gen2 segment", "A", { "A", "B", "C" }, function(value) print("[Showcase] Gen2 segment:", value) end)
Gen2Group:AddDropdown("showcase_gen2_dropdown", "Gen2 dropdown", "One", { "One", "Two", "Three" }, function(value) print("[Showcase] Gen2 dropdown:", value) end)
Gen2Group:AddMulti("showcase_gen2_multi", "Gen2 multi", { "One" }, { "One", "Two", "Three" }, function(value) print("[Showcase] Gen2 multi:", table.concat(value, ", ")) end)
Gen2Group:AddInput("showcase_gen2_input", "Gen2 input", "Editable", function(value) print("[Showcase] Gen2 input:", value) end)
Gen2Group:AddNumber("showcase_gen2_number", "Gen2 number", 5, 0, 20, 1, function(value) print("[Showcase] Gen2 number:", value) end)
Gen2Group:AddStepper("showcase_gen2_stepper", "Gen2 stepper", 2, 1, 10, 1, function(value) print("[Showcase] Gen2 stepper:", value) end)
Gen2Group:AddSlider("showcase_gen2_slider", "Gen2 slider", 50, 0, 100, 5, function(value) print("[Showcase] Gen2 slider:", value) end, "%")
Gen2Group:AddDual("showcase_gen2_dual", "Gen2 dual", { 25, 75 }, 0, 100, 5, function(value) print("[Showcase] Gen2 dual:", value[1], value[2]) end, "%")
Gen2Group:AddColor("showcase_gen2_color", "Gen2 color", "#4ade80", function(value) print("[Showcase] Gen2 color:", value) end)
Gen2Group:AddKeybind("showcase_gen2_key", "Gen2 keybind", Enum.KeyCode.G, function(value) print("[Showcase] Gen2 keybind:", value) end)
Gen2Group:AddProgress("showcase_gen2_progress", "Gen2 progress", 40, 0, 100)
Gen2Group:AddStatus("showcase_gen2_status", "Gen2 status", "Live")
Gen2Group:AddParagraph("showcase_gen2_paragraph", "Gen2 paragraph", "Gen2 paragraph content", "info")
Gen2Group:AddRadio("showcase_gen2_radio", "Gen2 radio", "safe", { { Id = "safe", Title = "Safe" }, { Id = "fast", Title = "Fast" } }, function(value) print("[Showcase] Gen2 radio:", value) end)
Gen2Group:AddCheckboxGroup("showcase_gen2_checks", "Gen2 checkbox group", { "one" }, { { Id = "one", Title = "One" }, { Id = "two", Title = "Two" } }, function(value) print("[Showcase] Gen2 checks:", table.concat(value, ", ")) end)
Gen2Group:AddPriorityList("showcase_gen2_priority", "Gen2 priority", { { Id = "first", Title = "First" }, { Id = "second", Title = "Second" } }, function(value) print("[Showcase] Gen2 priority:", value) end)
Gen2Group:AddAutocomplete("showcase_gen2_auto", "Gen2 autocomplete", nil, { "Alpha", "Beta", "Gamma" }, function(value) print("[Showcase] Gen2 autocomplete:", value) end)
Gen2Group:AddImageViewer("Gen2 image viewer", "rbxassetid://0", { Height = 90 })

-- Layouts and containers: responsive, constrained, overflowing, and grid examples.
local LayoutGroup = TabLayouts:CreateGroup("Responsive layouts", "layout-grid")
local responsive = LayoutGroup:CreateContainer({ Direction = "Vertical", Gap = 8, MinSize = Vector2.new(240, 80), MaxSize = Vector2.new(900, 360), Overflow = "Scroll" })
responsive:AddParagraph("layout_note", "Responsive stack", "Resize the window to inspect the responsive stack and scroll behavior.")
responsive:AddButton("layout_action", "Stack action", "Activate", function() print("[Showcase] responsive stack action") end)
local constrained = LayoutGroup:CreateContainer({ Direction = "Horizontal", Gap = 6, AspectRatio = 3, Overflow = "Clip" })
constrained:AddButton("constraint_a", "Constraint A", "A", function() end)
constrained:AddButton("constraint_b", "Constraint B", "B", function() end)
local responsiveGrid = LayoutGroup:CreateGrid({ MinCellWidth = 130, MaxColumns = 3, CellHeight = 42, Gap = 6, Overflow = "Scroll" })
for i = 1, 6 do
    responsiveGrid:AddButton("responsive_grid_" .. tostring(i), "Grid " .. tostring(i), tostring(i), function() print("[Showcase] grid:", i) end)
end

local ContainerGroup = TabContainers:CreateGroup("Nested containers and overflow", "boxes")
local outer = ContainerGroup:CreateContainer({ Direction = "Vertical", Gap = 8, Overflow = "Scroll" })
local inner = outer:CreateContainer({ Direction = "Horizontal", Gap = 4 })
inner:AddToggle("nested_container_a", "Nested A", true)
inner:AddToggle("nested_container_b", "Nested B", false)
local containerGrid = outer:CreateGrid({ MinCellWidth = 120, MaxColumns = 2, Gap = 4 })
containerGrid:AddCheckbox("nested_grid_a", "Grid A", true)
containerGrid:AddCheckbox("nested_grid_b", "Grid B", false)
ContainerGroup:CreateText({ Text = "The surrounding ScrollingFrame is intentionally populated with long content to expose clipping and padding." })
for i = 1, 5 do ContainerGroup:CreateText({ Text = "Overflow sample line " .. tostring(i) .. " — inspect vertical scrolling." }) end

-- Navigation: categories, nested tabs, modality, density, touch, and direct selection.
local NavigationGroup = TabNavigation:CreateGroup("Navigation and modality", "compass")
local nested = NavigationGroup:CreateNested({ Title = "Nested navigation", Tabs = { "Overview", "Details", "Empty" } })
local nestedOverview = nested:GetTab("Overview")
nestedOverview:AddParagraph("nested_overview", "Nested tab overview", "This nested tab uses the Gen2 paragraph builder.")
nestedOverview:AddButton("nested_next", "Nested tab", "Open details", function() nested:GetTab("Details"):Select() end)
local nestedDetails = nested:GetTab("Details")
nestedDetails:AddParagraph("nested_details", "Details", "This nested tab is selected programmatically by a working Tab:Select call.")
local nestedEmpty = nested:GetTab("Empty")
nestedEmpty:AddParagraph("nested_empty", "Empty-state tab", "No controls beyond this label.")
NavigationGroup:CreateButton({ Title = "Navigate to Inputs", ButtonText = "Select Inputs", Callback = function() Window:Navigate(TabInputs) end })
local showcaseCollapsed = false
NavigationGroup:CreateButton({ Title = "Collapse categories", ButtonText = "Toggle collapsed", Callback = function() showcaseCollapsed = not showcaseCollapsed; Window:SetCollapsed(showcaseCollapsed) end })
NavigationGroup:CreateButton({ Title = "Cycle density", ButtonText = "Compact", Callback = function() Window:SetDensity("Compact") end })
NavigationGroup:CreateButton({ Title = "Restore standard density", ButtonText = "Standard", Callback = function() Window:SetDensity("Standard") end })
NavigationGroup:CreateButton({ Title = "Set scale", ButtonText = "Tablet scale", Callback = function() Window:SetScale(0.85) end })
NavigationGroup:CreateButton({ Title = "Auto scale", ButtonText = "Responsive", Callback = function() Window:SetScale(nil) end })
local modalityLabel = NavigationGroup:CreateStatus({ Flag = "showcase_modality", Title = "Input modality", Default = Window:GetInputModality() })
Window:OnInputModalityChanged(function(mode) modalityLabel:Set(mode) end)

-- Popups: modal, confirmation, settings/action menus, focus, and invalid input.
local PopupGroup = TabPopups:CreateGroup("Dialogs and popovers", "message-square-more")
PopupGroup:CreateButton({ Title = "Create modal", ButtonText = "Open modal", Callback = function()
    Window:CreateModal({
        Title = "Showcase modal",
        Body = "This modal demonstrates focus trapping, cancel, confirm, and validation.",
        Icon = "info",
        Input = { Placeholder = "Type CONFIRM", Default = "", Validate = function(value) return value == "CONFIRM", "Type CONFIRM to continue" end },
        ConfirmText = "Confirm",
        CancelText = "Cancel",
        OnConfirm = function(value) print("[Showcase] modal confirmed:", value) end,
        OnCancel = function() print("[Showcase] modal cancelled") end,
    })
end })
PopupGroup:CreateButton({ Title = "Confirm dialog", ButtonText = "Ask confirmation", Callback = function()
    Window:Confirm("Confirm action", "This is a real confirmation dialog.", function() print("[Showcase] confirmation accepted") end)
end })
PopupGroup:CreateButton({ Title = "Window-level modal", ButtonText = "Open SubUI modal", Callback = function()
    SubUI:CreateModal({ Title = "SubUI modal", Body = "Opened through the public SubUI:CreateModal API.", OnConfirm = function() print("[Showcase] SubUI modal accepted") end })
end })

-- Notifications: TTL, actions, destructive action, and callback isolation.
local NotificationGroup = TabNotifications:CreateGroup("Notification states", "bell-ring")
NotificationGroup:CreateButton({ Title = "Actionable notification", ButtonText = "Notify", Callback = function()
    Window:Notify({ Title = "Action required", Content = "Choose an action to test the toast buttons.", Duration = 6, Icon = "bell", Actions = {
        { Title = "Accept", Callback = function() print("[Showcase] notification accepted") end },
        { Title = "Dismiss", Callback = function() print("[Showcase] notification dismissed") end },
        { Title = "Delete", Danger = true, Confirm = true, Callback = function() print("[Showcase] notification delete confirmed") end },
    } })
end })
NotificationGroup:CreateButton({ Title = "Long notification", ButtonText = "Long content", Callback = function()
    Window:Notify({ Title = "Long content", Content = "A deliberately long notification tests wrapping, timeout, hover pause, and dismissal.", Duration = 10 })
end })
NotificationGroup:CreateButton({ Title = "Global notification", ButtonText = "SubUI notify", Callback = function() SubUI:Notify({ Title = "Global", Content = "Global notification route", Duration = 3 }) end })

-- Themes: all six palettes, global style reads, and draft Theme Studio.
local ThemeGroup = TabThemes:CreateGroup("Theme comparison", "palette")
local themeNames = { "Original", "Obsidian", "Graphite", "Midnight", "Titanium", "Porcelain" }
for _, themeName in ipairs(themeNames) do
    ThemeGroup:CreateButton({ Title = themeName, ButtonText = "Apply " .. themeName, Callback = function() Window:SetTheme(themeName) end })
end
ThemeGroup:CreateButton({ Title = "Theme Studio", ButtonText = "Open draft studio", Callback = function()
    local studio = Window:OpenThemeStudio()
    local harmony = studio:GenerateHarmony("#4A90E2", "triadic")
    local audit = studio:AuditContrast()
    print("[Showcase] theme harmony:", harmony.accent, "warnings:", #audit.issues)
    studio:Apply()
end })
ThemeGroup:CreateButton({ Title = "Read global style", ButtonText = "Print tokens", Callback = function() print("[Showcase] global style:", SubUI:GetGlobalStyle()) end })

-- Configs: flags, transactions, subscriptions, computed values, save/load, and autoload controls.
local ConfigGroup = TabConfigs:CreateGroup("State and configuration", "database")
local configStatus = ConfigGroup:CreateStatus({ Flag = "showcase_config_status", Title = "Config state", Default = "Ready" })
local unsubscribe = Window:Subscribe({ "showcase_toggle", "showcase_slider" }, function(values, changed)
    configStatus:Set("Changed: " .. table.concat(changed, ", "))
end)
local computed = Window:Computed({ "showcase_slider" }, function(values) return "Slider = " .. tostring(values.showcase_slider or 0) end)
ConfigGroup:CreateText({ Text = computed:Get() })
ConfigGroup:CreateButton({ Title = "Atomic transaction", ButtonText = "Commit batch", Callback = function()
    local ok, err = Window:Transaction(function(tx) tx:Set("showcase_toggle", true); tx:Set("showcase_slider", 75) end)
    print("[Showcase] transaction:", ok, err, computed:Get())
end })
ConfigGroup:CreateButton({ Title = "Save config", ButtonText = "Save", Callback = function() print("[Showcase] SaveConfig:", SubUI:SaveConfig("v20-showcase")) end })
ConfigGroup:CreateButton({ Title = "Load config", ButtonText = "Load", Callback = function() print("[Showcase] LoadConfig:", SubUI:LoadConfig("v20-showcase")) end })
ConfigGroup:CreateButton({ Title = "Reset controls", ButtonText = "Reset group", Callback = function() print("[Showcase] reset:", ControlGroup:ResetControls({ Confirm = true, ConfirmText = "Reset showcase controls?" })) end })
ConfigGroup:CreateButton({ Title = "Disconnect subscription", ButtonText = "Unsubscribe", Callback = function() unsubscribe(); computed:Destroy(); print("[Showcase] subscriptions disposed") end })

-- Panels: drag, resize, dock, undock, reattach, and repeated-detach behavior.
local PanelGroup = TabPanels:CreateGroup({ Title = "Detachable panel lifecycle", Icon = "panels-top-left", PanelId = "showcase_panel" })
local detachedPanel = nil
PanelGroup:CreateText({ Text = "Detach this group, drag its header, dock it to an edge, undock it, then reattach it." })
PanelGroup:CreateButton({ Title = "Toggle detach", ButtonText = "Detach / reattach", Callback = function()
    if detachedPanel and detachedPanel:IsDetached() then detachedPanel:Reattach(); detachedPanel = nil
    else detachedPanel = PanelGroup:Detach({ Title = "Showcase detached panel", Size = Vector2.new(420, 320), Position = Vector2.new(80, 90) }) end
end })
PanelGroup:CreateButton({ Title = "Dock right", ButtonText = "Dock", Callback = function() if detachedPanel then detachedPanel:Dock("Right", 280) end end })
PanelGroup:CreateButton({ Title = "Undock", ButtonText = "Float", Callback = function() if detachedPanel then detachedPanel:Undock() end end })
PanelGroup:CreateButton({ Title = "Repeated detach", ButtonText = "Call twice", Callback = function()
    local first = PanelGroup:Detach()
    local second = PanelGroup:Detach()
    print("[Showcase] same panel:", first == second)
    detachedPanel = first
end })

-- V20 features: SDK, diagnostics, tours, resources, assets, and input modality.
local FeatureGroup = TabV20Features:CreateGroup("Advanced V20 APIs", "sparkles")
FeatureGroup:CreateButton({ Title = "Collect diagnostics", ButtonText = "Inspect UI", Callback = function()
    local result = Window:CollectUIDiagnostics({ Layout = true, Contrast = true, Resources = true })
    print("[Showcase] diagnostics:", result)
end })
FeatureGroup:CreateButton({ Title = "Export issue bundle", ButtonText = "Preview bundle", Callback = function()
    local ok, result = Window:ExportIssueBundle({ PreviewOnly = true })
    print("[Showcase] bundle:", ok, result)
end })
FeatureGroup:CreateButton({ Title = "Resource counts", ButtonText = "Count resources", Callback = function() print("[Showcase] resources:", Window:GetResourceCounts()) end })
FeatureGroup:CreateButton({ Title = "Audit assets", ButtonText = "Audit", Callback = function() print("[Showcase] assets:", Window:AuditAssets()) end })
FeatureGroup:CreateButton({ Title = "Start tour", ButtonText = "Tour", Callback = function()
    Window:StartTour({ { Target = ControlGroup._panel, Title = "Controls", Text = "Inspect the interactive controls." }, { Target = PanelGroup._panel, Title = "Panels", Text = "Detach and dock this group." } }, { OnFinish = function(reason) print("[Showcase] tour:", reason) end })
end })
FeatureGroup:CreateButton({ Title = "Security diagnostics", ButtonText = "Inspect security", Callback = function() print("[Showcase] security:", SubUI:GetSecurityDiagnostics(Window)) end })

pcall(function()
    SubUI:RegisterComponent({
        kind = "ShowcaseBadge",
        mount = function(ctx)
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 0, 26)
            label.BackgroundTransparency = 1
            label.Text = "SDK component: mounted and interactive through the normal lifecycle"
            label.TextColor3 = ctx.theme:get("muted")
            label.Parent = ctx.parent
            return { root = label }
        end,
    })
    FeatureGroup:CreateCustom("ShowcaseBadge", {})
end)

-- Visual QA: deliberately long, disabled, empty, invalid, overflow, and selected states.
local QAGroup = TabVisualQA:CreateGroup("Interaction and edge cases", "bug")
QAGroup:CreateText({ Text = "Visual QA: hover every row, focus every input, open every menu, resize the window, and test keyboard/gamepad navigation." })
QAGroup:CreateButton({ Flag = "qa_disable", Title = "Disabled button", ButtonText = "Unavailable", Disabled = true, Callback = function() print("[QA] should not run") end })
QAGroup:CreateToggle({ Flag = "qa_disabled_toggle", Title = "Disabled toggle", Default = false, Disabled = true, Callback = function() print("[QA] should not run") end })
QAGroup:CreateInput({ Flag = "qa_invalid", Title = "Validation error", Default = "bad", Validate = function(value) return value == "valid", "Enter the word valid" end, Callback = function(value) print("[QA] valid:", value) end })
QAGroup:CreateDropdown({ Flag = "qa_empty_dropdown", Title = "Empty option list", Options = {}, Default = nil, Callback = function(value) print("[QA] empty selection:", value) end })
QAGroup:CreateParagraph({ Title = "Long wrapping content", Content = string.rep("Long content tests paragraph wrapping, panel height, scroll behavior, and text contrast. ", 5) })
local qaScroll = QAGroup:CreateContainer({ Direction = "Vertical", Gap = 4, Overflow = "Scroll", MinSize = Vector2.new(240, 110), MaxSize = Vector2.new(900, 220) })
for i = 1, 12 do qaScroll:AddParagraph("qa_scroll_" .. tostring(i), "Scrollable QA row " .. tostring(i), "Scroll row " .. tostring(i)) end
QAGroup:CreateRadioGroup({ Flag = "qa_radio", Title = "Allow none radio", AllowNone = true, Options = { { Id = "one", Title = "One" }, { Id = "two", Title = "Two" } }, Default = nil })
QAGroup:CreateCheckboxGroup({ Flag = "qa_limits", Title = "Selection limits", MinSelected = 1, MaxSelected = 1, Options = { "First", "Second", "Third" }, Default = { "First" } })
QAGroup:CreatePriorityList({ Flag = "qa_priority", Title = "Priority normalization", Items = { "Duplicate", "Duplicate", "Unknown" }, Callback = function(order) print("[QA] normalized order:", order) end })
QAGroup:CreateImageViewer({ Title = "Zero asset placeholder", Asset = "rbxassetid://0", Height = 90 })
QAGroup:CreateButton({ Title = "Hide/show window", ButtonText = "Toggle visibility", Callback = function() Window:SetVisible(not Window._mainFrame.Visible) end })
QAGroup:CreateButton({ Title = "Switch to QA tab", ButtonText = "Navigate", Callback = function() Window:Navigate("Visual QA") end })

print("SubUI V20 Developer Showcase loaded: Legacy, Gen2, V20, six themes, responsive layouts, panels, popups, configs, and Visual QA are ready.")
