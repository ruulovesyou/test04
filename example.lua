-- SubUI V20.2 · A small workspace for planning a reading session
-- Pass the library to this chunk, or use the standalone Showcase.lua.
local SubUI = ...
assert(SubUI and SubUI.Version == "20.2", "Pass the matching SubUI library")
local win = SubUI:CreateWindow({
    Name = "Reading desk", Logo = "book-open", Theme = "Original",
    Keybind = Enum.KeyCode.RightShift, RolesByUserId = {}, Role = "Free",
    Updates = {
        Latest = "20.2",
        Releases = {
            {Version = "20.2", Date = "2026-12-13", Summary = "A cleaner update history and readable release notes.", Changes = {
                {Type = "Fixed", Scope = "Library", Title = "Release note formatting", Description = "Legacy Markdown markers are now removed from plain text notes."},
                {Type = "Improved", Scope = "Library", Title = "Version history dropdown", Description = "The release list stays within the Updates panel and scrolls when needed."},
            }},
            {Version = "20.1", Date = "2026-12-13", Summary = "Compact release overview.", Changes = {
                {Type = "Added", Scope = "Library", Title = "Priority Dropdown", Description = "Drag-to-reorder selections."},
                {Type = "Improved", Scope = "API", Title = "Update Overview", Description = "Structured release notes and filters."},
            }},
        },
    },
})
local desk = win:CreateCategory("Library", "library")
local home = desk:CreateTab("Today", "book-open")
local library = desk:CreateTab("Collection", "list")
local lab = win:CreateTab("Workspace", "layout-grid")
local review = win:CreateTab("Review", "history")
local setup = win:CreateTab("Preferences", "settings")

local function note(message)
    return win:Notify({Title = "Reading desk", Content = message})
end

local plan = home:CreateSection({Title = "Reading session", Id = "session", Column = "Left"})
local focus = plan:CreateToggle({
    Title = "Focus mode", Flag = "focus", Default = false,
    Description = "Use a quieter reading layout.", Tooltip = "Star this control to keep it in Favorites.",
    Settings = {Controls = {{type = "slider", flag = "shade", title = "Shade", min = 0, max = 100, default = 35}}},
})
local pages = plan:CreateSlider({Title = "Page goal", Flag = "pages", Min = 1, Max = 100, Default = 20})
plan:CreateDual({Title = "Page range", Flag = "range", Min = 1, Max = 200, Default = {12, 32}})
plan:CreateInput({Title = "Timer", Flag = "minutes", Mode = "number", Default = 25, Scrubbable = true,
    Units = {{Suffix = "min", Factor = 1}, {Suffix = "h", Factor = 60}}})
plan:CreateTextbox({Title = "Bookmark", Flag = "bookmark", Default = "Chapter one", Persist = true})
plan:CreateKeybind({Title = "Mark a page", Flag = "markKey", Default = {key = "F8", mode = "Press"},
    OnActivated = function() note("Page marked") end})
plan:CreateCheckbox({Title = "Take notes", Flag = "notes", Default = true})
plan:CreateColorPicker({Title = "Highlight color", Flag = "highlight", Default = Color3.fromRGB(136, 175, 163)})
local meter = home:CreateGroup({Title = "Session progress", Column = "Right", PanelId = "meter"})
local bar = meter:CreateProgressBar({Title = "Pages read", Flag = "read", Min = 0, Max = 100, Default = 0})
meter:CreateStatus({Title = "Reader", Flag = "reader", Text = "Ready", Active = true})
meter:CreateStat({Title = "Weekly goal", Value = 120, Unit = " pages"})
local badge = meter:CreateBadge({Title = "Session", Text = "Planned"})
local function advance()
    bar:Set(math.min(100, bar:Get() + 1))
    badge:Set(if bar:Get() >= pages:Get() then "Complete" else "Reading")
end
meter:CreateButton({ Title = "Log reading", ButtonText = "One page", Callback = advance,
    SecondaryActions = {{Title = "Finish goal", Callback = function() bar:Set(pages:Get()); badge:Set("Complete") end}},
})
meter:CreateInlineConfirm({Title = "Reset session", ButtonText = "Reset", Callback = function()
    bar:Set(0); badge:Set("Planned")
end})
meter:CreateButton({Title = "Distraction-free view", ButtonText = "Lock goal", Callback = function()
    if pages.Locked then pages:Unlock() else pages:Lock("Goal locked") end
end})
meter:CreateNote("Drag this section by its heading to float it. Drag it back to return.")
local titles = {"The Garden", "Field Notes", "Journeys", "The Night Sky", "Woodlands"}
library:CreateSearchableDropdown({Title = "Current book", Flag = "book", Options = titles, Default = titles[1]})
library:CreateMultiSelectDropdown({Title = "Reading list", Flag = "queue", Options = titles, Default = {titles[2]}})
library:CreateDropdown({Title = "Order by", Flag = "sort", Options = {"Author","Title"}})
library:CreateAutocomplete({Title = "Find a book", Flag = "lookup", Suggestions = titles})
library:CreateTagInput({Title = "Tags", Flag = "tags", Default = {"Summer", "Nature"}})
library:CreateFilterChips({Title = "Format", Flag = "formats", Options = {"Print","Digital","Audio"}})
local shelf = library:CreateGroup({Title = "Shelf", Column = "Right"})
shelf:CreateRadioGroup({Title = "Location", Flag = "location", Options = {"Home","Library"}})
shelf:CreateCheckboxGroup({Title = "Reminders", Flag = "alerts", Options = {"Morning","Evening"}})
shelf:CreateDropdown({Title = "Next up", Flag = "next", Priority = true, Options = titles, Default = table.clone(titles)})
shelf:CreateImageViewer({Title = "Cover preview", Asset = "rbxassetid://6031280882"})

local actions = lab:CreateGroup({Title = "Quick actions", Column = "Full"})
local mark = {Title = "Log page", Callback = advance}
local undo = {Title = "Undo", Callback = function() bar:Set(math.max(0, bar:Get()-1)) end}
win:RegisterCommand(mark)
win:RegisterCommand(undo)
actions:CreateBreadcrumbs({Items = {{Title="Today", Tab=home},{Title="Collection", Tab=library}}})
actions:CreateHotbar({Actions = {mark, undo}})
actions:CreateButton({Title="Commands", ButtonText="Search", Callback=function() win:OpenCommandPalette() end})
local grid = actions:CreateGrid({MinCellWidth=210, MaxColumns=2, CellHeight=52})
grid:AddToggle("wrap", "Wrap text", true)
grid:AddToggle("lines", "Line numbers", false)
local stack = actions:CreateContainer({Direction="Vertical"})
stack:CreateSegmented({Title="Page layout", Flag="layout", Options={"Single","Spread"}, Default="Single"})
local nested = actions:CreateNested({Title="Annotations", Tabs={"Notes","Quotes"}})
nested:GetTab("Notes"):AddInput("memo", "Note", "")
nested:GetTab("Quotes"):AddToggle("citation", "Include citation", true)
actions:CreateDivider()
actions:CreateLabel({Title="Keyboard",Text="Ctrl+K opens search. Type > to see commands."})
actions:CreateButton({Title="Float this page", ButtonText="Detach", Callback=function() lab:Detach() end})
actions:CreateButton({Title="Dock window", ButtonText="Left", Callback=function() win:Dock("Left") end,
    SecondaryActions={{Title="Center",Callback=function() win:Dock("Center") end},{Title="Restore",Callback=function() win:Undock() end}}})

local flags = {"focus","pages","read"}
local before = win:Snapshot()
review:CreateLivePreview({Title="Live progress", Flags=flags, Format=function(v)
    return tostring(v.read) .. " of " .. tostring(v.pages) .. " pages"
end})
review:CreateHistoryPanel({Title="Recent edits", Flags=flags})
review:CreateDiffViewer({Title="Proposed goal", Before={pages=pages:Get()}, After={pages=30}})
review:CreateSnapshotCompare({Title="Since opening", Before=before})
local log = review:CreateConsole({Title="Log", Height=96})
local stop = win:Subscribe(flags, function(_, changed) log:Append(table.concat(changed, ", ")) end)
local function preset()
    win:Transaction(function(tx) tx:Set("pages", 30); tx:Set("focus", true) end)
    win:Notify({Title="Goal updated",Content="30 pages",Actions={undo}})
end
review:CreateButton({Title="Reading preset", ButtonText="Apply", Callback=preset})
focus:Set(focus:Get(), true)
local options = setup:CreateSection({Title="Appearance", Column="Full"})
options:CreateDropdown({Title="Theme", Flag="appearance", Options={"Original","Obsidian","Graphite","Midnight","Titanium","Porcelain"},
    Default="Original", Persist=false, Callback=function(name) win:SetTheme(name) end})
options:CreateButton({Title="Theme Studio", ButtonText="Edit", Callback=function() win:OpenThemeStudio() end})
options:CreateButton({Title="Profiles", ButtonText="Manage", Callback=function() win:OpenSettings("Configs") end})
options:CreateButton({Title="Release notes", ButtonText="Open", Callback=function() win:OpenUpdates() end})
options:CreateButton({Title="Bookmark", ButtonText="Edit", Callback=function()
    win:CreateModal({Title="Bookmark", Input={Default=win:Get("bookmark")},
        OnConfirm=function(value) win:Set("bookmark", value) end})
end})
options:CreateParagraph({Title="Saved workspaces", Text="Open the settings gear to manage configs and autoload. Right-click a control for its context menu."})
options:CreateButton({Title="Accessibility", ButtonText="Check", Callback=function()
    local report = win:CollectUIDiagnostics({Layout=true, Contrast=true})
    note(tostring(#report.contrastIssues) .. " contrast findings")
end})
options:CreateButton({Title="Hide workspace", ButtonText="Hide", Callback=function() win:SetVisible(false) end})
options:CreateInlineConfirm({Title="Close workspace", ButtonText="Unload", Callback=function() stop(); win:Unload() end})
win:LoadConfiguration()
home:Select()
-- Notification examples initialize immediately so the showcase demonstrates each API state.
win:Notify({Title="Reading desk", Content="Your reading workspace is ready.", Type="Info", Duration=4})
win:Notify({Title="Confirm session reset", Content="Reset today's reading progress?", Type="Warning", Actions={
    {Title="Cancel", Callback=function() end},
    {Title="Reset", Primary=true, Callback=function() bar:Set(0); badge:Set("Planned") end},
}})
win:Notify({Title="Page goal updated", Content="The goal is now 30 pages.", Type="Success", Actions={undo}})
win:Notify({Title="Sync paused", Content="The reading list could not be refreshed.", Type="Error", Actions={
    {Title="Retry", Primary=true, Callback=function() note("Retry requested") end},
}})
local loadingNotice = win:Notify({Title="Loading collection", Content="Checking for saved books…", Type="Loading"})
task.delay(1.4, function()
    if loadingNotice and loadingNotice:IsActive() then
        loadingNotice:Update({Title="Collection ready", Content="Your saved books are up to date.", Type="Success", Duration=4})
    end
end)
local changingNotice = win:Notify({Title="Preparing export", Content="Gathering your reading notes…", Type="Loading"})
task.delay(0.7, function()
    if changingNotice and changingNotice:IsActive() then
        changingNotice:Update({Title="Export ready", Content="Your notes are ready to save.", Type="Success", Actions={{Title="Review", Callback=function() review:Select() end}}})
    end
end)
return win
