-- SubUI V20.3 · Component API V2
-- Pass the matching library as the first argument, or run dist/Showcase.lua.
local SubUI = ...
assert(SubUI and SubUI.Version == "20.3", "Pass the matching SubUI library")
local Window = SubUI:CreateWindow({
    Name = "SubUI Component Gallery", Logo = "layout-grid", Theme = "Original",
    ToggleKey = Enum.KeyCode.RightShift, ComponentAPI = 2,
})

local Actions = Window:CreateTab({Title = "Actions", Icon = "mouse-pointer-click"})
local Boolean = Window:CreateTab({Title = "Boolean", Icon = "check-square"})
local Numbers = Window:CreateTab({Title = "Numeric", Icon = "sliders"})
local Choices = Window:CreateTab({Title = "Selection", Icon = "list-checks"})
local Inputs = Window:CreateTab({Title = "Inputs", Icon = "keyboard"})
local Display = Window:CreateTab({Title = "Display", Icon = "monitor"})
local Layout = Window:CreateTab({Title = "Layout", Icon = "columns"})
local Feedback = Window:CreateTab({Title = "Notifications", Icon = "bell"})

local Log = Display:CreateConsole({
    Flag = "gallery.log", Title = "Events", Text = "Component gallery", Height = 150, MaxLines = 50,
})
local function Record(Value)
    Log:Append(if type(Value) == "table" then table.concat(Value, ", ") else tostring(Value))
end

local Direct = Actions:CreateButton({
    Flag = "actions.hello", Title = "Write a message", Mode = "Standard", ButtonText = "Write",
    Callback = function() Log:Success("Hello from SubUI") end,
})
Direct:OnClicked(function(Context) Log:Info(Context.Source) end)
Actions:CreateButton({
    Flag = "actions.log", Title = "Event log", Mode = "Split", ButtonText = "View",
    Callback = function() Window:Navigate(Display) end,
    SecondaryActions = {
        {Title = "Clear log", Callback = function() Log:Clear() end},
        {Title = "Add a line", Callback = function() Record("New line") end},
    },
})

local Switches = Boolean:CreateSection({Title = "Preferences", Column = "Left"})
local Toggle = Switches:CreateToggle({
    Flag = "preferences.focus", Title = "Focus", Default = false,
    Description = "Log changes to the focus preference.", Tooltip = "A local example", Callback = Record,
})
local Listener = Toggle:OnChanged(function(Value, OldValue, Context)
    Log:Append(Context.Source .. " " .. tostring(OldValue) .. " → " .. tostring(Value))
end)
Toggle:On("Updated", function(Patch) Record(Patch.Title or "Preferences updated") end)
Toggle:Update({Title = "Focus mode"})
Switches:CreateButton({Flag = "preferences.flip", Title = "Change via Set", ButtonText = "Flip",
    Callback = function() Toggle:Set(not Toggle:Get()) end})
Switches:CreateButton({Flag = "preferences.reset", Title = "Restore default", ButtonText = "Reset",
    Callback = function() Toggle:Reset() end})
Switches:CreateButton({Flag = "preferences.unsubscribe", Title = "Change listener", ButtonText = "Disconnect",
    Callback = function() Listener:Disconnect() end})
local Checks = Boolean:CreateSection({Title = "Checklists", Column = "Right"})
Checks:CreateCheckbox({Flag = "checks.one", Title = "Show tips", Mode = "Single", Default = true})
Checks:CreateCheckbox({Flag = "checks.group", Title = "Include", Mode = "Group",
    Options = {{Id = "notes", Title = "Notes"}, {Id = "tasks", Title = "Tasks"}}, Default = {"notes"}, Callback = Record})

local Single = Numbers:CreateSlider({Flag = "numeric.single", Title = "Volume", Mode = "Single",
    Min = 0, Max = 100, Step = 5, Default = 40, Unit = "%", Callback = Record})
Numbers:CreateSlider({Flag = "numeric.range", Title = "Interval", Mode = "Range",
    Min = 0, Max = 100, Step = 1, Default = {20, 80}, Callback = Record})
Numbers:CreateButton({Flag = "numeric.step", Title = "Fine adjustment", ButtonText = "Step by 1",
    Callback = function() Single:SetStep(1) end})

local Menus = Choices:CreateSection({Title = "Dropdowns", Column = "Left"})
local Options = {"One", "Two", "Three", "Four"}
Menus:CreateDropdown({Flag = "dropdown.single", Title = "Favorite", Mode = "Single",
    Options = Options, Default = "Two", Search = true, Callback = Record})
local Multi = Menus:CreateDropdown({Flag = "dropdown.multi", Title = "Include", Mode = "Multi",
    Options = Options, Default = {"One"}, Callback = Record})
Menus:CreateButton({Flag = "dropdown.all", Title = "Select all options", ButtonText = "All",
    Callback = function() Multi:SelectAll() end})
local Priority = Menus:CreateDropdown({Flag = "dropdown.priority", Title = "Drag to rank", Mode = "Priority",
    Options = Options, Default = {"Three", "One", "Two"}, Callback = Record})
Priority:On("Reordered", function(Order) Log:Info(table.concat(Order, " → ")) end)
local Lists = Choices:CreateSection({Title = "Inline choices", Column = "Right"})
Lists:CreateSelection({Flag = "selection.radio", Title = "Radio", Mode = "Radio",
    Options = {"First", "Last"}, AllowNone = true, Default = "First"})
Lists:CreateSelection({Flag = "selection.segment", Title = "View", Mode = "Segmented",
    Options = {"List", "Grid"}, Default = "Grid"})
Lists:CreateSelection({Flag = "selection.priority", Title = "Priority list", Mode = "PriorityList",
    Options = {"Read", "Write", "Review"}, Default = {"Read", "Review", "Write"}, Callback = Record})

local Fields = Inputs:CreateSection({Title = "Fields"})
local Text = Fields:CreateInput({Flag = "input.text", Title = "Name", Mode = "Text", Default = "Sample", Persist = false})
Text:OnSubmitted(function(Value) Record(Value) end)
Fields:CreateInput({Flag = "input.number", Title = "Quantity", Mode = "Number", Min = 1, Max = 99, Default = 3})
Fields:CreateInput({Flag = "input.step", Title = "Copies", Mode = "Stepper", Min = 1, Max = 20, Step = 1, Default = 2})
Fields:CreateInput({Flag = "input.match", Title = "Find a color", Mode = "Autocomplete",
    Suggestions = {"Blue", "Green", "Teal", "Violet"}, Default = ""})
local Tools = Inputs:CreateSection({Title = "Shortcuts and color"})
Tools:CreateKeybind({Flag = "input.key", Title = "Shortcut", Default = "K", OnActivated = function() Record("Shortcut") end})
Tools:CreateColorPicker({Flag = "input.color", Title = "Highlight", Mode = "Color", Default = "#82ABC9", Alpha = 0.8})
Tools:CreateTagInput({Flag = "input.tags", Title = "Tags", Default = {"Example"}})

local Readout = Display:CreateSection({Title = "Readouts"})
Readout:CreateParagraph({Title = "Text", Mode = "Text", Text = "The console collects interactions from every page."})
Readout:CreateDivider({})
Readout:CreateParagraph({Title = "Paragraph", Mode = "Paragraph", Badge = "V2",
    Text = "Each tab is ready immediately. Try changing a preference, reordering selected items, or choosing an action from a split button."})
Readout:CreateProgress({Flag = "display.progress", Title = "Progress", Mode = "Determinate", Default = 65, Max = 100})
Readout:CreateProgress({Flag = "display.wait", Title = "Working", Mode = "Indeterminate"})
Readout:CreateStatus({Flag = "display.status", Title = "Status", Default = "Ready", Active = true})
Readout:CreateStat({Flag = "display.stat", Title = "Pages", Default = 8})
Readout:CreateImageViewer({Flag = "display.image", Title = "Image preview", Asset = SubUI.Icons.get("image"), Height = 96})

local Stacks = Layout:CreateSection({Title = "Containers"})
local Vertical = Stacks:CreateContainer({Mode = "Vertical", Gap = 6})
Vertical:CreateToggle({Flag = "layout.vertical", Title = "Vertical row", Default = true})
local Horizontal = Stacks:CreateContainer({Mode = "Horizontal", Gap = 6})
Horizontal:CreateCheckbox({Flag = "layout.left", Title = "Left"})
Horizontal:CreateCheckbox({Flag = "layout.right", Title = "Right"})
local Grid = Stacks:CreateContainer({Mode = "Grid", MaxColumns = 2, MinCellWidth = 120, CellHeight = 44})
Grid:CreateToggle({Flag = "layout.a", Title = "Cell A"})
Grid:CreateToggle({Flag = "layout.b", Title = "Cell B"})
local Pages = Layout:CreateSection({Title = "Nested pages"}):CreateNested({Tabs = {"General", "Notes"}})
Pages:GetTab("General"):CreateInput({Flag = "nested.name", Title = "Page title", Default = "General"})
Pages:GetTab("Notes"):CreateParagraph({Title = "Notes", Text = "This page was constructed at startup."})
Pages:SelectTab("General")

for _, Kind in ipairs({"Info", "Success", "Warning", "Error", "Loading"}) do
    Feedback:CreateButton({Flag = "notice." .. Kind, Title = Kind, ButtonText = "Notify", Callback = function()
        local Notice = Window:Notify({Type = Kind, Title = Kind, Content = "Sample notification", Duration = 4,
            Closable = true, OnDismiss = function(Reason) Record(Reason) end})
        if Kind == "Loading" and Notice then
            task.delay(1, function()
                if Notice:IsActive() then Notice:Update({Type = "Success", Title = "Complete", Content = "Finished", Duration = 2}) end
            end)
        end
    end})
end
Feedback:CreateButton({Flag = "notice.actions", Title = "Action notification", ButtonText = "Notify",
    Callback = function()
        Window:Notify({Title = "Event log", Content = "Open the display tab?", Actions = {
            {Title = "View", Primary = true, Callback = function() Window:Navigate(Display) end},
            {Title = "Dismiss", Callback = function() Record("Dismissed") end},
        }})
    end})
Window:Notify({Type = "Info", Title = "Components ready", Content = "Try the controls and view the event log in Display."})
return Window
