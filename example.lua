--[[
    SubUI V20.0 Component & Design Documentation Showcase
    Each tab is a small, interactive reference for one public API family.
]]

local source
local remoteOk, remoteSource = pcall(function()
    return game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua")
end)
if remoteOk and type(remoteSource) == "string" then
    source = remoteSource
elseif type(readfile) == "function" then
    source = readfile("dist/SubUI.lua")
else
    error("SubUI could not be loaded from the main URL or local dist/SubUI.lua")
end

local chunk, compileError = loadstring(source, "@SubUI")
assert(chunk, compileError)
local SubUI = chunk()

local Window = SubUI:CreateWindow({
    Name = "SubUI V20 Component Lab",
    Subtitle = "Interactive API and design reference",
    Logo = "layout-grid",
    ToggleKey = Enum.KeyCode.RightShift,
    Scale = SubUI.Scale.Window,
    TextSize = 14,
    Theme = "Original",
})

local function note(group, title, content)
    group:AddParagraph("note_" .. title:gsub("%W", "_"), title, content, "info")
end

-- 1. Overview & API ---------------------------------------------------------
local OverviewCategory = Window:CreateCategory("Overview & API", "book-open")
local WelcomeTab = OverviewCategory:CreateTab("Welcome")
local PatternsTab = OverviewCategory:CreateTab("Window / Tab / Group")
local ShorthandTab = OverviewCategory:CreateTab("Legacy vs Gen2")

local WelcomeGroup = WelcomeTab:CreateGroup("Read this first", "sparkles")
note(WelcomeGroup, "Component Lab", "This window is organized by public component family. Every control below is live: change values, open menus, drag panels, switch themes, and use the callbacks to inspect behavior.")
WelcomeGroup:AddStatus("lab_status", "Showcase status", "Ready", "activity")
WelcomeGroup:AddParagraph("coverage", "Coverage map", "Inputs, selection, display, layout, state, themes, persistence, SecureMode V3.0, Component SDK, diagnostics, notifications, dialogs, and tours are represented in the sidebar.", "map")
WelcomeGroup:AddButton("welcome_notify", "Quick notification", "Notify", function()
    Window:Notify({ Title = "Showcase ready", Content = "Use the sidebar to inspect a component family.", Duration = 4, Icon = "check" })
end, "bell")

local PatternGroup = PatternsTab:CreateGroup("Composition pattern", "layers")
note(PatternGroup, "Window → Category → Tab → Group", "Categories organize the sidebar. Tabs are navigable pages. Groups provide labeled panels, while direct Tab:Create* calls use a default group.")
PatternGroup:AddButton("pattern_nav", "Navigate by object", "Open Legacy vs Gen2", function()
    Window:Navigate(ShorthandTab)
end)
PatternGroup:AddButton("pattern_name", "Navigate by name", "Open Welcome", function()
    Window:Navigate("Welcome")
end)
local patternGrid = PatternGroup:CreateGrid({ MinCellWidth = 150, MaxColumns = 2, Gap = 6 })
patternGrid:AddStatus("pattern_category", "Category", "Overview & API")
patternGrid:AddStatus("pattern_tab", "Tab", "Window / Tab / Group")

local ShorthandGroup = ShorthandTab:CreateGroup("Same design, two APIs", "code-2")
note(ShorthandGroup, "Legacy Create* and Gen2 Add*", "Create* takes a props table and is ideal for named configuration. Add* keeps the compact positional syntax used by older scripts. Both render through the same themed components.")
ShorthandGroup:CreateButton({ Flag = "api_create_button", Title = "CreateButton", ButtonText = "Props table", Callback = function() print("CreateButton callback") end })
ShorthandGroup:AddButton("api_add_button", "AddButton", "Positional", function() print("AddButton callback") end)
ShorthandGroup:CreateToggle({ Flag = "api_create_toggle", Title = "CreateToggle", Default = true, Callback = function(value) print("CreateToggle:", value) end })
ShorthandGroup:AddToggle("api_add_toggle", "AddToggle", false, function(value) print("AddToggle:", value) end)
ShorthandGroup:CreateParagraph({ Title = "API note", Text = "All flags in this showcase are unique so state and persistence can be inspected independently." })

-- 2. Core Inputs ------------------------------------------------------------
local InputsCategory = Window:CreateCategory("Core Inputs", "sliders-horizontal")
local ActionsTab = InputsCategory:CreateTab("Buttons & Toggles")
local NumericTab = InputsCategory:CreateTab("Numbers & Text")
local KeybindTab = InputsCategory:CreateTab("Keybind & Color")

local ActionsGroup = ActionsTab:CreateGroup("Actions", "mouse-pointer-click")
note(ActionsGroup, "Button + SecondaryActions", "Buttons expose a primary callback plus optional secondary menu actions. The danger action demonstrates confirmation without changing the layout.")
ActionsGroup:CreateButton({
    Flag = "input_primary_action",
    Title = "Primary action",
    ButtonText = "Run",
    Callback = function() print("Primary action") end,
    SecondaryActions = {
        { Title = "Duplicate", Icon = "copy", Callback = function() print("Duplicate action") end },
        { Title = "Delete", Icon = "trash-2", Danger = true, Confirm = true, Callback = function() print("Delete confirmed") end },
    },
})
ActionsGroup:CreateToggle({ Flag = "input_toggle", Title = "Toggle with settings", Default = true, Settings = true, StatusDot = true, Tooltip = "A toggle can expose settings and a status dot.", Pinnable = true, Callback = function(value) print("Toggle:", value) end })
ActionsGroup:CreateCheckbox({ Flag = "input_checkbox", Title = "Checkbox", Default = false, Callback = function(value) print("Checkbox:", value) end })
ActionsGroup:CreateSegmented({ Flag = "input_segment", Title = "Segmented mode", Options = { "Auto", "Manual", "Safe" }, Default = "Auto", Callback = function(value) print("Segment:", value) end })
ActionsGroup:CreateProgress({ Title = "Progress", Value = 64, Min = 0, Max = 100, Icon = "bar-chart-3" })

local NumericGroup = NumericTab:CreateGroup("Numeric and text inputs", "text-cursor-input")
note(NumericGroup, "Units, validation, and scrubbing", "Inputs may define unit conversion metadata. Numeric inputs can be scrubbed by dragging, while Validate returns a boolean and an inline error message.")
NumericGroup:AddSlider("input_slider", "Slider", 42, 0, 100, 1, function(value) print("Slider:", value) end, "%", nil, { Units = { { Suffix = "%", Factor = 1 }, { Suffix = " fraction", Factor = 0.01 } }, DefaultUnit = "%" })
NumericGroup:AddDual("input_range", "Range slider", { 25, 75 }, 0, 100, 5, function(value) print("Range:", value[1], value[2]) end, "%")
NumericGroup:AddInput("input_text", "Textbox", "Design review", function(value) print("Textbox:", value) end, nil, { Description = "Editable text with a realistic default." })
NumericGroup:AddInput("input_unit_text", "Unit-aware input", "1500", function(value) print("Unit input:", value) end, nil, { Units = { { Suffix = " ms", Factor = 1 }, { Suffix = " s", Factor = 0.001 } }, DefaultUnit = " ms" })
NumericGroup:AddNumber("input_scrubbable", "Scrubbable number", 24, 0, 120, 1, function(value) print("Scrubbable:", value) end, nil, { Scrubbable = true, Unit = " px" })
NumericGroup:AddStepper("input_stepper", "Stepper", 2, 1, 8, 1, function(value) print("Stepper:", value) end)
NumericGroup:CreateInput({ Flag = "input_validated", Title = "Validated input", Default = "ready", Validate = function(value) return #value >= 4, "Use at least four characters" end, Callback = function(value) print("Validated:", value) end })

local KeybindGroup = KeybindTab:CreateGroup("Keyboard and color", "keyboard")
note(KeybindGroup, "Keybind and color picker", "Keybinds can use a key and activation mode. The color picker accepts a Color3 default and exposes the themed picker surface.")
KeybindGroup:AddKeybind("input_keybind", "Action key", { key = "F8", mode = "Toggle" }, function(value) print("Keybind:", value) end, nil, { Tooltip = "Press the configured key to inspect activation." })
KeybindGroup:AddColor("input_color", "Accent color", "#4ADE80", function(value) print("Color:", value) end)
KeybindGroup:AddStatus("input_feedback", "Callback feedback", "Waiting", "activity")

-- 3. Selection & Lists -----------------------------------------------------
local SelectionCategory = Window:CreateCategory("Selection & Lists", "list-filter")
local SelectTab = SelectionCategory:CreateTab("Dropdowns")
local ListTab = SelectionCategory:CreateTab("Groups & Ordering")

local DropdownGroup = SelectTab:CreateGroup("Selection controls", "list-check")
note(DropdownGroup, "Single, multi, and searchable selection", "The single dropdown has enough options to reveal live search. Multi-selection keeps a list of selected values and exposes Select All / Clear All behavior.")
DropdownGroup:AddDropdown("select_single", "Single dropdown", "Default", { "Default", "Automatic", "Manual", "Balanced", "Precision", "Stealth", "Custom", "Experimental" }, function(value) print("Single:", value) end)
DropdownGroup:AddMulti("select_multi", "Multi-select", { "Players", "Items" }, { "Players", "Items", "NPCs", "Zones" }, function(value) print("Multi:", table.concat(value, ", ")) end)
DropdownGroup:AddSegment("select_segment", "Compact selection", "Grid", { "Grid", "List" }, function(value) print("Compact:", value) end)
DropdownGroup:CreateAutocomplete({ Flag = "select_autocomplete", Title = "Autocomplete", Placeholder = "Search a local zone", Suggestions = { "Spawn Hub", "Frost Citadel", "Sky Sanctum", "Abyssal Vault", "Volcano Raid" }, MaxResults = 4, Callback = function(value) print("Autocomplete:", value) end })

local ListGroup = ListTab:CreateGroup("V20 selection lists", "list-ordered")
note(ListGroup, "RadioGroup, CheckboxGroup, PriorityList", "RadioGroup selects one option, CheckboxGroup enforces selection bounds, and PriorityList lets users reorder local items. All three persist through flags.")
ListGroup:CreateRadioGroup({ Flag = "list_radio", Title = "Radio group", Options = { { Id = "safe", Title = "Safe" }, { Id = "fast", Title = "Fast" }, { Id = "custom", Title = "Custom" } }, Default = "safe", AllowNone = false, Callback = function(value) print("Radio:", value) end })
ListGroup:CreateCheckboxGroup({ Flag = "list_checks", Title = "Checkbox group", Options = { { Id = "players", Title = "Players" }, { Id = "items", Title = "Items" }, { Id = "zones", Title = "Zones" } }, Default = { "players" }, MinSelected = 1, MaxSelected = 2, Callback = function(value) print("Checkbox group:", table.concat(value, ", ")) end })
ListGroup:CreatePriorityList({ Flag = "list_priority", Title = "Priority list", Items = { { Id = "latency", Title = "Low latency" }, { Id = "quality", Title = "High quality" }, { Id = "battery", Title = "Battery saver" } }, Default = { "latency", "quality", "battery" }, Callback = function(value) print("Priority changed:", value) end })

-- 4. Display & Media -------------------------------------------------------
local DisplayCategory = Window:CreateCategory("Display & Media", "panels-top-left")
local TextTab = DisplayCategory:CreateTab("Text & Status")
local MediaTab = DisplayCategory:CreateTab("Console & Image")
local TooltipTab = DisplayCategory:CreateTab("Tooltips")

local TextGroup = TextTab:CreateGroup("Text primitives", "type")
note(TextGroup, "Label, Paragraph, Divider, StatusBadge", "Text primitives establish hierarchy without adding interaction. Status and stat rows make compact state readable at a glance.")
TextGroup:CreateText({ Text = "Label: a short, single-line design reference." })
TextGroup:CreateParagraph({ Title = "Paragraph", Text = "Paragraph content wraps naturally and is useful for API descriptions, empty-state guidance, and long copy inspection." })
TextGroup:CreateDivider({ rule = true })
TextGroup:AddStatus("display_status", "Status badge", "Operational", "circle-check")
TextGroup:CreateStat({ Title = "Stat", Value = 144, Unit = " FPS", Icon = "activity" })
TextGroup:CreateProgress({ Title = "Progress state", Value = 72, Min = 0, Max = 100, Icon = "gauge" })

local MediaGroup = MediaTab:CreateGroup("Media components", "image")
note(MediaGroup, "Console and ImageViewer", "Console is a compact log surface. ImageViewer accepts numeric rbxassetid assets only; the placeholder asset keeps this example safe and local.")
MediaGroup:CreateConsole({ name = "Runtime console", height = 120, follow = true, timestamps = true, maxLines = 80 })
MediaGroup:CreateImageViewer({ Title = "Image viewer", Asset = "rbxassetid://0", Height = 120 })
MediaGroup:AddButton("media_log", "Console interaction", "Write callback", function() print("Console showcase callback") end)

local TooltipGroup = TooltipTab:CreateGroup("Tooltip behavior", "message-circle")
note(TooltipGroup, "Pinnable tooltip", "Hover the controls to inspect tooltip placement. Pinnable tooltips remain available until explicitly unpinned by the component lifecycle.")
TooltipGroup:CreateToggle({ Flag = "tooltip_pinnable", Title = "Pinnable tooltip", Default = true, Tooltip = "This tooltip is configured as pinnable.", Pinnable = true })
TooltipGroup:CreateButton({ Flag = "tooltip_long", Title = "Long tooltip copy", ButtonText = "Hover me", Tooltip = "Long tooltip content checks wrapping, contrast, placement, and the pin affordance across themes.", Pinnable = true, Callback = function() print("Tooltip button") end })

-- 5. Layout & Panels --------------------------------------------------------
local LayoutCategory = Window:CreateCategory("Layout & Panels", "layout-grid")
local ContainersTab = LayoutCategory:CreateTab("Containers & Grid")
local PanelsTab = LayoutCategory:CreateTab("Detachable Panels")

local LayoutGroup = ContainersTab:CreateGroup("Responsive layout", "rows-3")
note(LayoutGroup, "HStack / VStack / Grid", "CreateContainer supports Horizontal and Vertical direction. CreateGrid supports minimum cell width, maximum columns, and gaps; resize the window to inspect reflow.")
local hStack = LayoutGroup:CreateContainer({ Direction = "Horizontal", Gap = 6 })
hStack:AddButton("layout_h_a", "HStack A", "A", function() print("HStack A") end)
hStack:AddButton("layout_h_b", "HStack B", "B", function() print("HStack B") end)
local vStack = LayoutGroup:CreateContainer({ Direction = "Vertical", Gap = 6, Overflow = "Scroll", MinSize = Vector2.new(240, 100), MaxSize = Vector2.new(900, 220) })
vStack:AddParagraph("layout_v_note", "VStack", "Vertical content demonstrates readable spacing and scrollable overflow.")
vStack:AddToggle("layout_v_toggle", "Stack toggle", true)
local grid = LayoutGroup:CreateGrid({ MinCellWidth = 140, MaxColumns = 3, Gap = 6, Overflow = "Scroll" })
for index = 1, 6 do
    grid:AddButton("layout_grid_" .. tostring(index), "Grid item " .. tostring(index), "Inspect", function() print("Grid item", index) end)
end
LayoutGroup:AddParagraph("layout_breakpoints", "Breakpoints", "There is no separate Breakpoints constructor. Responsive column reflow is automatic as the window changes size, so this tab is the breakpoint inspection surface.")

local PanelGroup = PanelsTab:CreateGroup("Detachable group panel", "panels-top-left")
note(PanelGroup, "Detach → DockPanel → Undock → Reattach", "The panel preserves its group contents and original order. Drag its header outside the main frame to detach, then drag it back to the original location to preview and snap it home.")
PanelGroup:AddStatus("panel_state", "Panel state", "Attached", "panels-top-left")
local panelHandle
PanelGroup:AddButton("panel_detach", "Detach this group", "Detach", function()
    panelHandle = PanelGroup:Detach({ Title = "Showcase panel", Size = Vector2.new(380, 280), Position = Vector2.new(120, 120) })
    print("Detached panel:", panelHandle)
end)
PanelGroup:AddButton("panel_dock", "Dock right", "Dock", function()
    if panelHandle then panelHandle:Dock("Right", 300) end
end)
PanelGroup:AddButton("panel_float", "Undock", "Float", function()
    if panelHandle then panelHandle:Undock() end
end)
PanelGroup:AddButton("panel_reattach", "Reattach", "Restore", function()
    if panelHandle then panelHandle:Reattach(); panelHandle = nil end
end)
PanelGroup:AddButton("panel_repeat", "Repeated detach check", "Call twice", function()
    local first = PanelGroup:Detach({ Title = "Repeated-detach check" })
    local second = PanelGroup:Detach({ Title = "Repeated-detach check" })
    panelHandle = first
    print("Same panel returned:", first == second)
end)
PanelGroup:CreateParagraph({ Title = "Manual drag test", Text = "Use the group header itself to test mouse and touch detachment, drop-zone preview, snap animation, and scroll preservation." })

-- 6. State, Modals & Themes -----------------------------------------------
local StateCategory = Window:CreateCategory("State, Modals & Themes", "settings-2")
local StateTab = StateCategory:CreateTab("State & Config")
local ModalTab = StateCategory:CreateTab("Modals & Tour")
local ThemeTab = StateCategory:CreateTab("Themes")
local AdvancedTab = StateCategory:CreateTab("V20 SDK & Diagnostics")

local StateGroup = StateTab:CreateGroup("Flags and persistence", "database")
note(StateGroup, "Transaction, Subscribe, Computed, ResetControls", "Flags can be read and changed directly, observed as a group, derived into presentation-only values, or reset atomically. Configuration saving uses the window's schema-v2 storage layer.")
StateGroup:AddSlider("state_speed", "Shared speed", 32, 1, 100, 1, function(value) print("Speed:", value) end, " px/s")
StateGroup:AddToggle("state_enabled", "Enabled", true, function(value) print("Enabled:", value) end)
local stateStatus = StateGroup:AddStatus("state_status", "State events", "Ready", "activity")
local unsubscribe = Window:Subscribe({ "state_speed", "state_enabled" }, function(values, changed)
    stateStatus:Set("Changed: " .. table.concat(changed, ", "))
end)
local computed = Window:Computed({ "state_speed" }, function(values)
    return "Speed = " .. tostring(values.state_speed or 0) .. " px/s"
end)
StateGroup:AddParagraph("computed_value", "Computed presentation", computed:Get(), "calculator")
StateGroup:AddButton("state_transaction", "Atomic transaction", "Apply batch", function()
    local ok, err = Window:Transaction(function(tx)
        tx:Set("state_enabled", true)
        tx:Set("state_speed", 48)
    end)
    print("Transaction:", ok, err)
end)
StateGroup:AddButton("state_reset", "Reset owned controls", "Reset", function()
    print("Reset count:", StateGroup:ResetControls({ Confirm = true, ConfirmText = "Reset state controls?" }))
end)
StateGroup:AddButton("state_save", "Save / load config", "Save", function() print("Save:", SubUI:SaveConfig("subui-v20-showcase")) end)
StateGroup:AddButton("state_load", "Load config", "Load", function() print("Load:", SubUI:LoadConfig("subui-v20-showcase")) end)
StateGroup:AddButton("state_unsubscribe", "Dispose observers", "Unsubscribe", function() unsubscribe(); computed:Destroy() end)

local ModalGroup = ModalTab:CreateGroup("Dialogs and contextual tour", "message-square-more")
note(ModalGroup, "Modal, Notify, Actions, StartTour", "These actions open real modal surfaces and callbacks. The tour targets mounted showcase groups so its highlight can be inspected in context.")
ModalGroup:CreateButton({ Flag = "modal_open", Title = "Dialog", ButtonText = "Open modal", Callback = function()
    Window:CreateModal({ Title = "Showcase dialog", Body = "This modal demonstrates confirmation and cancel behavior.", Icon = "info", ConfirmText = "Continue", CancelText = "Cancel", OnConfirm = function() print("Modal confirmed") end, OnCancel = function() print("Modal cancelled") end })
end })
ModalGroup:CreateButton({ Flag = "modal_confirm", Title = "Confirmation", ButtonText = "Ask confirmation", Callback = function()
    Window:Confirm("Confirm action", "This is a real confirmation dialog.", function() print("Confirmation accepted") end)
end })
ModalGroup:CreateButton({ Flag = "modal_notify", Title = "Actionable notification", ButtonText = "Notify", Callback = function()
    Window:Notify({ Title = "Action required", Content = "Choose an action to inspect toast buttons.", Duration = 6, Actions = { { Title = "Accept", Callback = function() print("Notification accepted") end }, { Title = "Dismiss", Callback = function() print("Notification dismissed") end } } })
end })
ModalGroup:CreateButton({ Flag = "modal_tour", Title = "Contextual onboarding tour", ButtonText = "Start tour", Callback = function()
    local tour = Window:StartTour({ { Target = ActionsGroup._panel, Title = "Controls", Text = "Inspect the interactive controls." }, { Target = PanelGroup._panel, Title = "Panels", Text = "Detach and dock this group." } }, { OnFinish = function(reason) print("Tour finished:", reason) end })
    print("Tour step:", tour.GetStep())
end })

local ThemeGroup = ThemeTab:CreateGroup("Six built-in themes", "palette")
note(ThemeGroup, "Theme switcher and Theme Studio", "Built-in themes are Original, Obsidian, Graphite, Midnight, Titanium, and Porcelain. Theme Studio edits a draft until Apply or Cancel.")
local themes = { "Original", "Obsidian", "Graphite", "Midnight", "Titanium", "Porcelain" }
for _, themeName in ipairs(themes) do
    ThemeGroup:AddButton("theme_" .. themeName:lower(), themeName, "Apply", function() Window:SetTheme(themeName) end)
end
ThemeGroup:AddButton("theme_studio", "OpenThemeStudio", "Open", function()
    local studio = Window:OpenThemeStudio()
    local harmony = studio:GenerateHarmony("#4A90E2", "triadic")
    local audit = studio:AuditContrast()
    print("Harmony:", harmony, "Contrast audit:", audit)
    studio:Cancel()
end)
ThemeGroup:AddButton("theme_security", "SecureMode profile", "Balanced", function()
    SubUI:SetSecurityProfile("Balanced")
    print("Security:", SubUI:GetSecurityDiagnostics())
end)

local AdvancedGroup = AdvancedTab:CreateGroup("SDK and diagnostics", "wrench")
note(AdvancedGroup, "Component SDK, input modality, diagnostics", "RegisterComponent adds a local descriptor to the normal lifecycle. Diagnostics are on-demand and return redacted UI/resource information.")
local registered = false
local registerOk, registerMessage = SubUI:RegisterComponent({
    kind = "ShowcaseBadge",
    mount = function(ctx)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0, 24)
        label.BackgroundTransparency = 1
        label.Text = "Custom component mounted through the Component SDK"
        label.TextColor3 = ctx.theme:get("muted")
        label.Parent = ctx.parent
        return { root = label }
    end,
})
registered = registerOk == true
AdvancedGroup:AddStatus("sdk_register", "RegisterComponent", registered and "Registered" or tostring(registerMessage), "blocks")
if registered then
    AdvancedGroup:CreateCustom("ShowcaseBadge", { Text = "SDK badge" })
end
AdvancedGroup:AddButton("diag_collect", "CollectUIDiagnostics", "Collect", function()
    print("Diagnostics:", Window:CollectUIDiagnostics({ Layout = true, Contrast = true, Resources = true }))
end)
AdvancedGroup:AddButton("diag_export", "ExportIssueBundle", "Preview", function()
    local ok, result = Window:ExportIssueBundle({ PreviewOnly = true, Filename = "subui-v20-showcase.json" })
    print("Issue bundle:", ok, result)
end)
AdvancedGroup:AddButton("diag_resources", "Resource counts", "Inspect", function() print("Resources:", Window:GetResourceCounts()) end)
AdvancedGroup:AddStatus("diag_modality", "Input modality", Window:GetInputModality(), "smartphone")
Window:OnInputModalityChanged(function(mode) print("Input modality:", mode) end)

-- 7. Updates, material, and motion -----------------------------------------
local UpdatesCategory = Window:CreateCategory("Updates & Material", "refresh-cw")
local UpdatesTab = UpdatesCategory:CreateTab("Updates")
local UpdatesGroup = UpdatesTab:CreateGroup("Release feeds", "package")
note(UpdatesGroup, "Library and optional game feed", "The Updates button in the title bar opens the validated library feed. This local game feed is inert display metadata and is independent from the library version.")
if SubUI.UpdateManager and SubUI.UpdateManager.setGameUpdates then
    SubUI.UpdateManager.setGameUpdates({
        Enabled = true,
        Entries = {
            { Id = "showcase-game", Name = "Showcase Game", Version = "1.2.0", Status = "Updated", Notes = { "Local metadata example for the expandable game update row." } },
            { Id = "showcase-support", Name = "New Support Example", Version = "1.0.0", Status = "New Support", Notes = { "Demonstrates a second validated status." } },
        },
    })
end
UpdatesGroup:AddButton("updates_refresh", "Refresh library feed", "Check", function()
    if SubUI.UpdateManager then print("Update check started:", SubUI.UpdateManager.checkUpdates({ force = true })) end
end)
UpdatesGroup:AddStatus("updates_status", "Current state", "Open Updates from the title bar", "refresh-cw")
UpdatesGroup:AddParagraph("material_reference", "Material 01B / Solid Neutral", "Neutral surfaces use #202020 window/sidebar, #2A2A2A groups, #3A3A3A controls, #3D3D3D selected, #ECECEC primary text, 7px outer corners, and 5px inner corners. Other themes remain selectable above.")
UpdatesGroup:AddParagraph("motion_reference", "Global motion", "UI Settings → Animations is the only motion switch. Disable it to settle decorative transitions immediately while callbacks, input, dragging, timers, and progress remain functional.")

print("SubUI V20 Component Lab loaded: every documented component family is ready for visual inspection.")
