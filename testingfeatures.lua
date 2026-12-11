--!nocheck
--[[
    SubUI component-only playground.
    One tab, one scrollable component surface, no system or layout demos.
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

local chunk, compileError = loadstring(source, "@SubUI-testingfeatures")
assert(chunk, compileError)
local SubUI = chunk()

local Window = SubUI:CreateWindow({
    Name = "SubUI Components",
    Subtitle = "Legacy, Gen2, and V20 live component playground",
    Logo = "blocks",
    ToggleKey = Enum.KeyCode.RightShift,
    Scale = SubUI.Scale.Window,
    Theme = "Original",
})
Window:SetDensity("Compact")

-- The tab's native content scroller is the only layout surface in this file.
local Components = Window:CreateTab("Components")
local lastStatus = Components:CreateStatus({ Flag = "playground_status", Title = "Last callback", Default = "Ready", Icon = "activity" })

local function callback(name, value)
    lastStatus:Set(name .. ": " .. tostring(value))
    print("[SubUI components]", name, value)
end

local settings = {
    Title = "Component settings",
    Controls = {
        { type = "toggle", flag = "demo_option", title = "Extra option", default = false },
        { type = "slider", flag = "demo_amount", title = "Amount", default = 50, min = 0, max = 100, step = 5, unit = "%" },
        { type = "dropdown", flag = "demo_mode", title = "Mode", default = "Standard", options = { "Standard", "Fast", "Safe" } },
    },
}

Components:CreateParagraph({ Title = "Component playground", Text = "Every control below is mounted directly in this single scrollable Components tab. Use the favorite stars and settings gears on rows that expose them.", Icon = "book-open" })
Components:CreateText({ Text = "Legacy Create*, Gen2 Add*, and V20 component factories are represented below." })

-- Core controls ------------------------------------------------------------
Components:CreateButton({ Flag = "demo_button", Title = "Button", ButtonText = "Run", Icon = "play", Description = "Primary action with callback feedback.", Settings = settings, Callback = function() callback("Button", "clicked") end })
Components:CreateButton({ Flag = "demo_split_button", Title = "Split Button", ButtonText = "Run", Icon = "split", Description = "Primary action with secondary menu actions.", SecondaryActions = { { Title = "Duplicate", Icon = "copy", Callback = function() callback("Split Button", "duplicate") end }, { Title = "Delete", Icon = "trash-2", Danger = true, Confirm = true, Callback = function() callback("Split Button", "delete") end }, { Title = "Disabled action", Disabled = true, Callback = function() callback("Split Button", "unexpected") end } }, Callback = function() callback("Split Button", "primary") end })
Components:CreateButton({ Flag = "demo_button_disabled", Title = "Disabled Button", ButtonText = "Unavailable", Disabled = true, Callback = function() callback("Disabled Button", "unexpected") end })

Components:CreateToggle({ Flag = "demo_toggle", Title = "Toggle", Default = true, Description = "Boolean state with a live callback.", Settings = settings, Callback = function(value) callback("Toggle", value) end })
Components:CreateToggle({ Flag = "demo_toggle_disabled", Title = "Disabled Toggle", Default = false, Disabled = true, Callback = function(value) callback("Disabled Toggle", value) end })
Components:CreateCheckbox({ Flag = "demo_checkbox", Title = "Checkbox", Default = false, Description = "Independent boolean selection.", Callback = function(value) callback("Checkbox", value) end })
Components:CreateSegmented({ Flag = "demo_segmented", Title = "Segmented", Options = { "Auto", "Manual", "Safe" }, Default = "Auto", Callback = function(value) callback("Segmented", value) end })

Components:CreateSlider({ Flag = "demo_slider", Title = "Slider", Default = 40, Min = 0, Max = 100, Step = 5, Unit = "%", Description = "Single-value range with step and unit.", Settings = settings, Callback = function(value) callback("Slider", value) end })
Components:CreateDual({ Flag = "demo_range", Title = "Range Slider", Default = { 20, 80 }, Min = 0, Max = 100, Step = 5, Unit = "%", Description = "Two-handle bounded range.", Callback = function(value) callback("Range Slider", value) end })
Components:CreateSlider({ Flag = "demo_slider_disabled", Title = "Disabled Slider", Default = 25, Min = 0, Max = 100, Disabled = true, Callback = function(value) callback("Disabled Slider", value) end })

Components:CreateDropdown({ Flag = "demo_dropdown", Title = "Dropdown", Default = "Balanced", Options = { "Balanced", "Fast", "Safe" }, Description = "Single selection with a tooltip description.", Settings = settings, Callback = function(value) callback("Dropdown", value) end })
Components:CreateMulti({ Flag = "demo_multi", Title = "Multi-Select", Default = { "Players", "Items" }, Options = { "Players", "Items", "NPCs", "Zones" }, Callback = function(value) callback("Multi-Select", value) end })
Components:CreateInput({ Flag = "demo_textbox", Title = "Textbox", Default = "Type here", Description = "Free-form text input.", Callback = function(value) callback("Textbox", value) end })
Components:CreateInput({ Flag = "demo_number", Title = "Number Input", Mode = "number", Default = 12, Min = 0, Max = 100, Step = 1, Unit = " px", Scrubbable = true, Callback = function(value) callback("Number Input", value) end })
Components:CreateInput({ Flag = "demo_stepper", Title = "Stepper", Mode = "stepper", Default = 2, Min = 1, Max = 10, Step = 1, Callback = function(value) callback("Stepper", value) end })
Components:CreateInput({ Flag = "demo_textbox_disabled", Title = "Disabled Textbox", Default = "Read only", Disabled = true })

Components:CreateKeybind({ Flag = "demo_keybind", Title = "Keybind", Default = { key = "F8", mode = "Toggle" }, Description = "Keyboard shortcut with mode support.", Callback = function(value) callback("Keybind", value) end })
Components:CreateColorPicker({ Flag = "demo_color", Title = "Color Picker", Default = Color3.fromRGB(74, 144, 226), Description = "Custom color selection.", Callback = function(value) callback("Color Picker", value) end })

-- V20 selectors ------------------------------------------------------------
Components:CreateRadioGroup({ Flag = "demo_radio", Title = "Radio Group", Options = { { Id = "standard", Title = "Standard" }, { Id = "expert", Title = "Expert" } }, Default = "standard", Callback = function(value) callback("Radio Group", value) end })
Components:CreateCheckboxGroup({ Flag = "demo_checkbox_group", Title = "Checkbox Group", Options = { { Id = "logs", Title = "Logs" }, { Id = "metrics", Title = "Metrics" }, { Id = "alerts", Title = "Alerts" } }, Default = { "logs" }, MinSelected = 1, MaxSelected = 2, Callback = function(value) callback("Checkbox Group", value) end })
Components:CreatePriorityList({ Flag = "demo_priority", Title = "Priority List", Items = { { Id = "first", Title = "First" }, { Id = "second", Title = "Second" }, { Id = "third", Title = "Third" } }, Default = { "first", "second", "third" }, Callback = function(value) callback("Priority List", value) end })
Components:CreateAutocomplete({ Flag = "demo_autocomplete", Title = "Autocomplete", Default = "Forest", Suggestions = { "Forest", "Cave", "City", "Factory" }, MaxResults = 3, Callback = function(value) callback("Autocomplete", value) end })

-- Display and layout components -------------------------------------------
Components:CreateProgress({ Flag = "demo_progress", Title = "Progress", Value = 65, Min = 0, Max = 100, Icon = "gauge" })
Components:CreateStatus({ Flag = "demo_status", Title = "Status", Default = "Ready", Icon = "circle-check" })
Components:CreateStat({ Flag = "demo_stat", Title = "Stat", Value = 144, Unit = " FPS", Icon = "activity" })
Components:CreateDivider({ Rule = true })
local console = Components:CreateConsole({ Flag = "demo_console", Name = "Console", Height = 110, Follow = true, Timestamps = true, MaxLines = 40, Description = "Live log surface with copy and line management." })
console:Info("Console ready")
Components:CreateImageViewer({ Title = "Image Viewer", Asset = "rbxassetid://0", Height = 100 })

-- Gen2 shorthands, kept direct and compact --------------------------------
Components:AddButton("gen2_button", "Gen2 Button", "Run", function() callback("AddButton", "clicked") end)
Components:AddToggle("gen2_toggle", "Gen2 Toggle", false, function(value) callback("AddToggle", value) end)
Components:AddCheckbox("gen2_checkbox", "Gen2 Checkbox", true, function(value) callback("AddCheckbox", value) end)
Components:AddSlider("gen2_slider", "Gen2 Slider", 25, 0, 100, 5, function(value) callback("AddSlider", value) end, "%")
Components:AddDual("gen2_dual", "Gen2 Range", { 25, 75 }, 0, 100, 5, function(value) callback("AddDual", value) end, "%")
Components:AddDropdown("gen2_dropdown", "Gen2 Dropdown", "One", { "One", "Two", "Three" }, function(value) callback("AddDropdown", value) end)
Components:AddMulti("gen2_multi", "Gen2 Multi-Select", { "One" }, { "One", "Two", "Three" }, function(value) callback("AddMulti", value) end)
Components:AddSegment("gen2_segment", "Gen2 Segment", "A", { "A", "B" }, function(value) callback("AddSegment", value) end)
Components:AddInput("gen2_input", "Gen2 Textbox", "Text", function(value) callback("AddInput", value) end)
Components:AddNumber("gen2_number", "Gen2 Number", 5, 0, 20, 1, function(value) callback("AddNumber", value) end)
Components:AddStepper("gen2_stepper", "Gen2 Stepper", 2, 1, 10, 1, function(value) callback("AddStepper", value) end)
Components:AddKeybind("gen2_keybind", "Gen2 Keybind", { key = "F9", mode = "Toggle" }, function(value) callback("AddKeybind", value) end)
Components:AddColor("gen2_color", "Gen2 Color", "#4ADE80", function(value) callback("AddColor", value) end)
Components:AddRadio("gen2_radio", "Gen2 Radio", "one", { { Id = "one", Title = "One" }, { Id = "two", Title = "Two" } }, function(value) callback("AddRadio", value) end)
Components:AddCheckboxGroup("gen2_checks", "Gen2 Checkbox Group", { "one" }, { { Id = "one", Title = "One" }, { Id = "two", Title = "Two" } }, function(value) callback("AddCheckboxGroup", value) end)
Components:AddPriorityList("gen2_priority", "Gen2 Priority List", { { Id = "one", Title = "One" }, { Id = "two", Title = "Two" } }, function(value) callback("AddPriorityList", value) end)
Components:AddAutocomplete("gen2_autocomplete", "Gen2 Autocomplete", "One", { "One", "Two", "Three" }, function(value) callback("AddAutocomplete", value) end)
Components:AddImageViewer("Gen2 Image Viewer", "rbxassetid://0", { Height = 80 })

-- Direct V20 actions, without a second tab or system showcase --------------
Components:AddButton("demo_notification", "Notification", "Show", function()
    Window:Notify({ Title = "Live notification", Content = "Triggered from the Components tab.", Duration = 5, Actions = { { Title = "Acknowledge", Callback = function() callback("Notification", "acknowledged") end }, { Title = "Dismiss", Callback = function() callback("Notification", "dismissed") end } } })
end, "bell")
Components:AddButton("demo_modal", "Modal", "Open", function()
    Window:CreateModal({ Title = "Live modal", Body = "This is a component surface, not a system test.", ConfirmText = "Confirm", CancelText = "Cancel", OnConfirm = function() callback("Modal", "confirmed") end, OnCancel = function() callback("Modal", "cancelled") end })
end, "square-stack")
Components:AddButton("demo_confirm", "Confirm", "Ask", function() Window:Confirm("Confirm action", "Continue?", function() callback("Confirm", "accepted") end) end, "circle-help")

print("SubUI Components playground loaded: Legacy, Gen2, and V20 components are live.")
