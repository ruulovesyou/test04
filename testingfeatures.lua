--!nocheck
-- SubUI Component Explorer. Public API only; unsupported source modules are called out.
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

local chunk, compileError = loadstring(source, "@SubUI-testingfeatures")
assert(chunk, compileError)
local SubUI = chunk()

local Window = SubUI:CreateWindow({
    Name = "SubUI Component Explorer",
    Subtitle = "Interactive public API playground",
    Logo = "layout-grid",
    ToggleKey = Enum.KeyCode.RightShift,
    Scale = SubUI.Scale.Window,
    Theme = "Original",
})
Window:SetDensity("Compact")

local Home = Window:CreateTab({ Title = "Explorer", Icon = "layout-grid" })
local pages = {}
local rendered = {}
local lastStatus = Home:CreateGroup({ Title = "Component Explorer", Icon = "compass", Column = "Left" }):CreateStatus({
    Flag = "explorer_status", Title = "Last interaction", Default = "Choose a category", Icon = "activity",
})

local function report(name, value)
    lastStatus:Set(name .. ": " .. tostring(value))
    print("[SubUI explorer]", name, value)
end

local function props(flag, title, extra)
    local p = extra or {}
    p.Flag = flag
    p.Title = title
    return p
end

local categories = {
    { "Buttons", "mouse-pointer-2" }, { "Toggles", "toggle-left" },
    { "Sliders", "sliders-horizontal" }, { "Dropdowns", "list-filter" },
    { "Text Inputs", "text-cursor-input" }, { "Keybinds", "keyboard" },
    { "Color Pickers", "palette" }, { "Selection Controls", "list-checks" },
    { "Containers & Layouts", "panels-top-left" }, { "Navigation", "compass" },
    { "Notifications", "bell" }, { "Overlays & Modals", "layers-2" },
    { "Data & Display", "chart-no-axes-combined" }, { "Window Management", "app-window" },
    { "Configuration", "settings-2" }, { "Diagnostics", "activity" },
}
for _, spec in ipairs(categories) do
    pages[spec[1]] = Window:CreateTab({ Title = spec[1], Icon = spec[2] })
end

local function addGroup(page, title, icon, column)
    return page:CreateGroup({ Title = title, Icon = icon, Column = column or "Left" })
end
local function unsupported(group, title, detail)
    group:CreateParagraph({ Title = title, Text = detail, Icon = "circle-alert" })
end

local function buildPage(name)
    if rendered[name] then return end
    rendered[name] = true
    local page = pages[name]
    if name == "Buttons" then
        local g = addGroup(page, "Button variants", "mouse-pointer-2")
        g:CreateButton(props("ex_button", "Primary action", { ButtonText = "Run", Icon = "play", Callback = function() report("Button", "clicked") end }))
        g:CreateButton(props("ex_split", "Split action", { ButtonText = "Run", Icon = "zap", SecondaryActions = { { Title = "Duplicate", Icon = "copy", Callback = function() report("Split", "duplicate") end }, { Title = "Delete", Icon = "trash-2", Danger = true, Confirm = true, Callback = function() report("Split", "delete") end } }, Callback = function() report("Split", "primary") end }))
        g:CreateButton(props("ex_disabled_button", "Disabled button", { ButtonText = "Unavailable", Disabled = true }))
    elseif name == "Toggles" then
        local g = addGroup(page, "Boolean controls", "toggle-left")
        g:CreateToggle(props("ex_toggle", "Toggle", { Default = true, Callback = function(v) report("Toggle", v) end }))
        g:CreateCheckbox(props("ex_checkbox", "Checkbox", { Default = false, Callback = function(v) report("Checkbox", v) end }))
        g:CreateSegmented(props("ex_segment", "Segmented", { Options = { "Auto", "Manual", "Safe" }, Default = "Auto", Callback = function(v) report("Segmented", v) end }))
        g:CreateToggle(props("ex_disabled_toggle", "Disabled toggle", { Disabled = true }))
    elseif name == "Sliders" then
        local g = addGroup(page, "Numeric controls", "sliders-horizontal")
        g:CreateSlider(props("ex_slider", "Slider", { Default = 40, Min = 0, Max = 100, Step = 5, Unit = "%", Callback = function(v) report("Slider", v) end }))
        g:CreateDual(props("ex_dual", "Range slider", { Default = { 20, 80 }, Min = 0, Max = 100, Step = 5, Unit = "%", Callback = function(v) report("Dual", v) end }))
        g:CreateProgress(props("ex_progress", "Progress", { Default = 65, Min = 0, Max = 100, Unit = "%" }))
    elseif name == "Dropdowns" then
        local g = addGroup(page, "Menus and lists", "list-filter")
        g:CreateDropdown(props("ex_dropdown", "Dropdown", { Options = { "Balanced", "Fast", "Safe" }, Default = "Balanced", Callback = function(v) report("Dropdown", v) end }))
        g:CreateMulti(props("ex_multi", "Multi-select", { Options = { "Players", "Items", "NPCs" }, Default = { "Players" }, Callback = function(v) report("Multi", v) end }))
        unsupported(g, "Autocomplete", "Source module exists, but no public Group:CreateAutocomplete factory is exported.")
    elseif name == "Text Inputs" then
        local g = addGroup(page, "Input modes", "text-cursor-input")
        g:CreateInput(props("ex_text", "Text input", { Default = "Type here", Callback = function(v) report("Text", v) end }))
        g:CreateInput(props("ex_number", "Unit-aware number", { Mode = "number", Default = 12, Min = 0, Max = 100, Step = 1, Unit = " px", Scrubbable = true, Callback = function(v) report("Number", v) end }))
        g:CreateInput(props("ex_stepper", "Stepper", { Mode = "stepper", Default = 2, Min = 1, Max = 10, Step = 1, Callback = function(v) report("Stepper", v) end }))
    elseif name == "Keybinds" then
        addGroup(page, "Keyboard interaction", "keyboard"):CreateKeybind(props("ex_keybind", "Keybind", { Default = { key = "F8", mode = "Toggle" }, Callback = function(v) report("Keybind", v) end }))
    elseif name == "Color Pickers" then
        addGroup(page, "Color input", "palette"):CreateColorPicker(props("ex_color", "Color picker", { Default = Color3.fromRGB(74, 144, 226), Callback = function(v) report("Color", v) end }))
    elseif name == "Selection Controls" then
        local g = addGroup(page, "Selection inventory", "list-checks")
        g:CreateCheckbox(props("ex_selection_checkbox", "Checkbox selection", { Default = true }))
        g:CreateSegmented(props("ex_selection_segment", "Mode selection", { Options = { "One", "Two", "Three" }, Default = "One" }))
        unsupported(g, "RadioGroup / CheckboxGroup / PriorityList", "Standalone source modules exist, but these factories are not part of the public Group API.")
    elseif name == "Containers & Layouts" then
        local g = addGroup(page, "Native layout containers", "panels-top-left")
        g:CreateNested(props("ex_nested", "Nested group", { Description = "Native nested content container." }))
        g:CreateParagraph({ Title = "HStack / VStack / Grid", Text = "Container modules are present in source and are exposed by the internal container layer; no public Group factory is exported in this baseline.", Icon = "columns-3" })
    elseif name == "Navigation" then
        local g = addGroup(page, "Navigation behavior", "compass")
        g:CreateParagraph({ Title = "Responsive pages", Text = "Every category is a native Tab. The library reflows groups between columns as the viewport changes.", Icon = "panel-left" })
        g:CreateButton(props("ex_back", "Return to explorer", { ButtonText = "Back", Icon = "arrow-left", Callback = function() Window:Navigate(Home) end }))
    elseif name == "Notifications" then
        local g = addGroup(page, "Feedback surfaces", "bell")
        g:CreateButton(props("ex_notify", "Notification", { ButtonText = "Notify", Icon = "bell", Callback = function() Window:Notify({ Title = "Explorer", Content = "Notification preview.", Duration = 3, Icon = "check" }) end }))
        g:CreateStatus(props("ex_status", "Live status", { Default = "Ready", Icon = "activity" }))
    elseif name == "Overlays & Modals" then
        local g = addGroup(page, "Overlay actions", "layers-2")
        g:CreateButton(props("ex_modal", "Modal", { ButtonText = "Open", Icon = "layers", Callback = function() Window:CreateModal({ Title = "Explorer modal", Body = "Native modal preview.", ConfirmText = "Confirm", CancelText = "Cancel", OnConfirm = function() report("Modal", "confirmed") end }) end }))
        g:CreateButton(props("ex_confirm", "Confirm dialog", { ButtonText = "Ask", Icon = "circle-help", Callback = function() Window:Confirm("Confirm action", "Continue?", function() report("Confirm", "accepted") end) end }))
        unsupported(g, "ImageViewer / Popover / Tooltip", "Popover and tooltip services are internal window services; ImageViewer has no public Group factory in this baseline.")
    elseif name == "Data & Display" then
        local g = addGroup(page, "Display components", "chart-no-axes-combined")
        g:CreateParagraph({ Title = "Paragraph", Text = "Readable supporting copy for a component showcase.", Icon = "text" })
        g:CreateText({ Text = "Text is the compact legacy alias for CreateParagraph." })
        g:CreateStat(props("ex_stat", "Stat", { Default = 42, Unit = " ms", Icon = "gauge" }))
        g:CreateConsole(props("ex_console", "Console", { Height = 120, Text = "Explorer ready", MaxLines = 20 }))
        g:CreateDivider({})
    elseif name == "Window Management" then
        local g = addGroup(page, "Window lifecycle", "app-window")
        g:CreateButton(props("ex_detach", "Detach window", { ButtonText = "Detach", Icon = "panels-top-left", Callback = function() Window:Detach(); report("Window", "detached") end }))
        g:CreateParagraph({ Title = "Responsive sizing", Text = "The host window owns minimize, detach, dock, scale, density, touch, and viewport reflow behavior.", Icon = "maximize-2" })
    elseif name == "Configuration" then
        local g = addGroup(page, "Flags and persistence", "settings-2")
        g:CreateButton(props("ex_snapshot", "Snapshot flags", { ButtonText = "Print", Icon = "database", Callback = function() print("[SubUI explorer snapshot]", Window:Snapshot()) end }))
        g:CreateButton(props("ex_reset", "Reset example", { ButtonText = "Reset", Icon = "rotate-ccw", Callback = function() Window:Reset("ex_toggle"); report("Config", "reset") end }))
        g:CreateParagraph({ Title = "Public configuration API", Text = "Flags, Snapshot, Restore, On, Reset, SaveConfig, and LoadConfig are available on the public window/framework APIs.", Icon = "save" })
    elseif name == "Diagnostics" then
        local g = addGroup(page, "Inspection", "activity")
        g:CreateButton(props("ex_security", "Security diagnostics", { ButtonText = "Inspect", Icon = "shield-check", Callback = function() print("[SubUI security]", Window:GetSecurityDiagnostics()) end }))
        g:CreateButton(props("ex_assets", "Audit assets", { ButtonText = "Audit", Icon = "scan-search", Callback = function() print("[SubUI assets]", Window:AuditAssets()) end }))
        g:CreateParagraph({ Title = "Coverage note", Text = "Advanced source modules without public factories are called out on their category pages so regressions remain visible without invented API calls.", Icon = "info" })
    end
end

local left = Home:CreateGroup({ Title = "Categories", Icon = "layout-grid", Column = "Left" })
local right = Home:CreateGroup({ Title = "Categories", Icon = "layout-grid", Column = "Right" })
for index, spec in ipairs(categories) do
    local target = if index % 2 == 1 then left else right
    target:CreateButton({
        Flag = "category_" .. tostring(index), Title = spec[1], ButtonText = "Open", Icon = spec[2],
        Description = "Open the " .. spec[1] .. " showcase.",
        Callback = function()
            buildPage(spec[1])
            Window:Navigate(pages[spec[1]])
            report("Category", spec[1])
        end,
    })
end
Home:CreateGroup({ Title = "Inventory", Icon = "scan-search", Column = "Right" }):CreateParagraph({
    Title = "Public API coverage",
    Text = "Pages lazy-load once, reuse native SubUI controls, preserve flags while navigating, and use the library's responsive two-column tab layout.",
    Icon = "check-check",
})

print("SubUI Component Explorer loaded: " .. tostring(#categories) .. " categories")

