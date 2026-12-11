--!nocheck
--[[
    SubUI component-only playground.
    Clean 2-column group panels for visual inspection and redesign.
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
    Logo = "layout-grid",
    ToggleKey = Enum.KeyCode.RightShift,
    Scale = SubUI.Scale.Window,
    Theme = "Original",
})
Window:SetDensity("Compact")

local Components = Window:CreateTab("Components")

local GroupActions = Components:CreateGroup({ Title = "Actions", Icon = "sliders", Column = "Left" })
local lastStatus = GroupActions:CreateStatus({ Flag = "playground_status", Title = "Last callback", Default = "Ready", Icon = "activity" })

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

GroupActions:CreateButton({ Flag = "demo_button", Title = "Button", ButtonText = "Run", Icon = "play", Description = "Primary action with callback feedback.", Settings = settings, Callback = function() callback("Button", "clicked") end })
GroupActions:CreateButton({ Flag = "demo_split_button", Title = "Split Button", ButtonText = "Run", Icon = "zap", Description = "Primary action with secondary menu actions.", SecondaryActions = { { Title = "Duplicate", Icon = "copy", Callback = function() callback("Split Button", "duplicate") end }, { Title = "Delete", Icon = "trash-2", Danger = true, Confirm = true, Callback = function() callback("Split Button", "delete") end }, { Title = "Disabled action", Disabled = true, Callback = function() callback("Split Button", "unexpected") end } }, Callback = function() callback("Split Button", "primary") end })
GroupActions:CreateButton({ Flag = "demo_button_disabled", Title = "Disabled Button", ButtonText = "Unavailable", Disabled = true, Callback = function() callback("Disabled Button", "unexpected") end })

local GroupToggles = Components:CreateGroup({ Title = "Toggles & States", Icon = "toggle-left", Column = "Right" })
GroupToggles:CreateToggle({ Flag = "demo_toggle", Title = "Toggle", Default = true, Description = "Boolean state with a live callback.", Settings = settings, Callback = function(value) callback("Toggle", value) end })
GroupToggles:CreateToggle({ Flag = "demo_toggle_disabled", Title = "Disabled Toggle", Default = false, Disabled = true, Callback = function(value) callback("Disabled Toggle", value) end })
GroupToggles:CreateCheckbox({ Flag = "demo_checkbox", Title = "Checkbox", Default = false, Description = "Independent boolean selection.", Callback = function(value) callback("Checkbox", value) end })
GroupToggles:CreateSegmented({ Flag = "demo_segmented", Title = "Segmented", Options = { "Auto", "Manual", "Safe" }, Default = "Auto", Callback = function(value) callback("Segmented", value) end })

local GroupNumbers = Components:CreateGroup({ Title = "Numbers", Icon = "zap", Column = "Right" })
GroupNumbers:CreateSlider({ Flag = "demo_slider", Title = "Slider", Default = 40, Min = 0, Max = 100, Step = 5, Unit = "%", Description = "Single-value range with step and unit.", Settings = settings, Callback = function(value) callback("Slider", value) end })
GroupNumbers:CreateDual({ Flag = "demo_range", Title = "Range Slider", Default = { 20, 80 }, Min = 0, Max = 100, Step = 5, Unit = "%", Description = "Two-handle bounded range.", Callback = function(value) callback("Range Slider", value) end })
GroupNumbers:CreateSlider({ Flag = "demo_slider_disabled", Title = "Disabled Slider", Default = 25, Min = 0, Max = 100, Disabled = true, Callback = function(value) callback("Disabled Slider", value) end })

local GroupText = Components:CreateGroup({ Title = "Text Inputs", Icon = "text-cursor-input", Column = "Left" })
GroupText:CreateInput({ Flag = "demo_textbox", Title = "Textbox", Default = "Type here", Description = "Free-form text input.", Callback = function(value) callback("Textbox", value) end })
GroupText:CreateInput({ Flag = "demo_number", Title = "Number Input", Mode = "number", Default = 12, Min = 0, Max = 100, Step = 1, Unit = " px", Scrubbable = true, Callback = function(value) callback("Number Input", value) end })
GroupText:CreateInput({ Flag = "demo_stepper", Title = "Stepper", Mode = "stepper", Default = 2, Min = 1, Max = 10, Step = 1, Callback = function(value) callback("Stepper", value) end })
GroupText:CreateInput({ Flag = "demo_textbox_disabled", Title = "Disabled Textbox", Default = "Read only", Disabled = true })

local GroupSelect = Components:CreateGroup({ Title = "Selection & Lists", Icon = "palette", Column = "Left" })
GroupSelect:CreateDropdown({ Flag = "demo_dropdown", Title = "Dropdown", Default = "Balanced", Options = { "Balanced", "Fast", "Safe" }, Description = "Single selection with a tooltip description.", Settings = settings, Callback = function(value) callback("Dropdown", value) end })
GroupSelect:CreateMulti({ Flag = "demo_multi", Title = "Multi-Select", Default = { "Players", "Items" }, Options = { "Players", "Items", "NPCs", "Zones" }, Callback = function(value) callback("Multi-Select", value) end })
GroupSelect:CreateKeybind({ Flag = "demo_keybind", Title = "Keybind", Default = { key = "F8", mode = "Toggle" }, Description = "Keyboard shortcut with mode support.", Callback = function(value) callback("Keybind", value) end })
GroupSelect:CreateColorPicker({ Flag = "demo_color", Title = "Color Picker", Default = Color3.fromRGB(74, 144, 226), Description = "Custom color selection.", Callback = function(value) callback("Color Picker", value) end })
GroupSelect:CreateRadioGroup({ Flag = "demo_radio", Title = "Radio Group", Options = { { Id = "standard", Title = "Standard" }, { Id = "expert", Title = "Expert" } }, Default = "standard", Callback = function(value) callback("Radio Group", value) end })
GroupSelect:CreateCheckboxGroup({ Flag = "demo_checkbox_group", Title = "Checkbox Group", Options = { { Id = "logs", Title = "Logs" }, { Id = "metrics", Title = "Metrics" }, { Id = "alerts", Title = "Alerts" } }, Default = { "logs" }, MinSelected = 1, MaxSelected = 2, Callback = function(value) callback("Checkbox Group", value) end })
GroupSelect:CreatePriorityList({ Flag = "demo_priority", Title = "Priority List", Items = { { Id = "first", Title = "First" }, { Id = "second", Title = "Second" }, { Id = "third", Title = "Third" } }, Default = { "first", "second", "third" }, Callback = function(value) callback("Priority List", value) end })

local GroupDisplay = Components:CreateGroup({ Title = "Display & Modals", Icon = "info", Column = "Right" })
GroupDisplay:CreateParagraph({ Title = "Component playground", Text = "Every control is organized into clean 2-column group panels for visual inspection and redesign.", Icon = "info" })
GroupDisplay:CreateText({ Text = "Legacy Create*, Gen2 Add*, and V20 component factories." })
GroupDisplay:AddButton("demo_notify", "Notification", "Notify", function()
    Window:Notify({ Title = "Showcase", Content = "Live notification preview.", Duration = 3, Icon = "check" })
end, "bell")
GroupDisplay:AddButton("demo_modal", "Modal", "Open", function()
    Window:CreateModal({ Title = "Live modal", Body = "This is a component surface, not a system test.", ConfirmText = "Confirm", CancelText = "Cancel", OnConfirm = function() callback("Modal", "confirmed") end, OnCancel = function() callback("Modal", "cancelled") end })
end, "layers")
GroupDisplay:AddButton("demo_confirm", "Confirm", "Ask", function()
    Window:Confirm("Confirm action", "Continue?", function() callback("Confirm", "accepted") end)
end, "info")

print("SubUI Components playground loaded: Legacy, Gen2, and V20 components are live.")
