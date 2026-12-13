# SubUI V20.0 Developer Reference

SubUI is a retained-mode Roblox Luau UI library with six built-in themes, legacy and Gen2 APIs, configuration persistence, SecureMode V3.0, and opt-in V20 features.

## Booting and creating a window

```lua
local SubUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"
))()

local Window = SubUI:CreateWindow({
    Name = "SubUI Hub",
    Subtitle = "V20.0",
    Theme = "Original", -- Original, Obsidian, Graphite, Midnight, Titanium, Porcelain
    Size = UDim2.fromOffset(980, 640),
    Scale = 1,
    ToggleKey = Enum.KeyCode.RightShift,
    Logo = "layout-grid",
    SecurityProfile = "Balanced", -- Standard, Balanced, Strict
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "SubUI",
        FileName = "main",
    },
})
```

`Theme`, `Scale`, `ToggleKey`, `Logo`, and `SecurityProfile` are optional window properties. There is no public `Breakpoints` creation option; responsive column reflow is automatic. Window methods include `SetTheme(themeNameOrTable)`, `SetScale(scale?)`, `SetCollapsed(collapsed)`, `Navigate(tabOrName)`, `Notify(props)`, `Get(flag)`, `Set(flag, value)`, `On(flag, callback)`, `LoadConfiguration()`, `GetSecurityDiagnostics()`, `Unload()`, and `Destroy()`.

## Categories, tabs, groups, and containers

```lua
local Category = Window:CreateCategory("Utilities", "wrench")
local Tab = Category:CreateTab("Tools")
local Group = Tab:CreateGroup("Actions", "play")

-- Direct tab builders lazily use a default group.
Tab:CreateButton({ Title = "Run", ButtonText = "Run", Callback = function() end })

local row = Group:CreateContainer({ Direction = "Horizontal", Gap = 6 })
row:AddButton("a", "A", "A", function() end)
row:AddButton("b", "B", "B", function() end)

local grid = Group:CreateGrid({ MinCellWidth = 160, MaxColumns = 3, Gap = 6 })
grid:AddToggle("one", "One", false, function() end)
```

Use `Window:Navigate(Tab)` or `Window:Navigate("Tools")` to select a tab. `CreateContainer` accepts `Direction = "Horizontal"` or `"Vertical"`; `CreateGrid` accepts grid sizing properties such as `MinCellWidth`, `MaxColumns`, and `Gap`.

Detachable panels are groups:

```lua
local panel = Group:Detach({
    Title = "Floating actions",
    Size = Vector2.new(360, 280),
    Position = Vector2.new(120, 120),
})
Window:DockPanel(panel, "Right", 320) -- Left, Right, Top, Bottom, Float
panel:Reattach()
```

`Group:Detach(opts?)` returns a panel. `Window:Detach()` is the legacy whole-window operation and is separate from group panels.

## Components

### Legacy and Gen2 controls

Legacy factories include `CreateButton`, `CreateToggle`, `CreateCheckbox`, `CreateSlider`, `CreateDual`, `CreateDropdown`, `CreateMulti`, `CreateSegmented`, `CreateInput`, `CreateKeybind`, `CreateColorPicker`, `CreateParagraph`, `CreateText`, `CreateStat`, `CreateProgress`, `CreateStatus`, `CreateConsole`, and `CreateDivider`.

Every legacy factory remains available through its corresponding `Group:Create*` and `Tab:Create*` API. Gen2 shorthand methods use positional arguments, for example:

```lua
Group:AddToggle("enabled", "Enabled", false, function(value) end)
Group:AddSlider("speed", "Speed", 16, 1, 100, 1, function(value) end)
Group:AddDropdown("mode", "Mode", "Default", { "Default", "Fast" }, function(value) end)
Group:AddInput("name", "Name", "Player", function(value) end)
```

Other Gen2 shorthands include `AddButton`, `AddCheckbox`, `AddDual`, `AddMulti`, `AddSegment`, `AddKeybind`, `AddColor`, `AddParagraph`, `AddProgress`, and `AddStatus`.

### V20 components and extensions

All V20 factories take an optional props table:

```lua
Group:CreateRadioGroup({ Flag = "mode", Title = "Mode", Options = {
    { Id = "safe", Title = "Safe" },
    { Id = "fast", Title = "Fast" },
}, Default = "safe", AllowNone = false, Callback = function(value) end })

Group:CreateCheckboxGroup({ Flag = "filters", Title = "Filters", Options = {
    { Id = "players", Title = "Players" },
    { Id = "items", Title = "Items" },
}, Default = { "players" }, MinSelected = 0, MaxSelected = 2 })

Group:CreateDropdown({ Flag = "order", Title = "Priority", Priority = true,
    Options = { "One", "Two", "Three" },
    Default = { "One", "Two" }, Persist = true,
    Callback = function(order) print(table.concat(order, " > ")) end,
})

Group:CreateAutocomplete({ Flag = "zone", Title = "Zone", Suggestions = {
    "Forest",
    "Cave",
}, MaxResults = 8 })

Group:CreateImageViewer({ Title = "Preview", Asset = "rbxassetid://123456" })
```

The matching Gen2 shorthands are `AddRadio`, `AddCheckboxGroup`, `AddAutocomplete`, and `AddImageViewer`. Priority ordering is a mode of `CreateDropdown` and has no standalone factory.

```lua
Group:AddRadio(flag, label, default?, options, callback?, icon?, extraProps?)
Group:AddCheckboxGroup(flag, label, default?, options, callback?, icon?, extraProps?)
Group:AddAutocomplete(flag, label, default?, suggestions, callback?, icon?, extraProps?)
Group:AddImageViewer(label, asset, extraProps?)
```

`Priority = true` extends the existing multi-selection dropdown. `Get()` returns a cloned ordered array, `Set(order)` accepts valid option names in priority order, and `Refresh(options)` keeps valid priorities in their previous relative order. Clicking appends or removes an option; selected rows can be dragged vertically to reorder. The closed trigger shows `Select`, the selected value, or `<count> selected`. Search, Select All, Clear All, Lock/Unlock, silent registry updates, and persisted configuration use the normal dropdown APIs.

The complete legacy shorthand set is:

```lua
Group:AddParagraph(flag, title, text, icon?, extraProps?)
Group:AddDropdown(flag, label, default, options, callback?, icon?, extraProps?)
Group:AddMulti(flag, label, default, options, callback?, icon?, extraProps?)
Group:AddToggle(flag, label, default, callback?, icon?, extraProps?)
Group:AddCheckbox(flag, label, default, callback?, icon?, extraProps?)
Group:AddSegment(flag, label, default, options, callback?, icon?, extraProps?)
Group:AddInput(flag, label, default, callback?, icon?, extraProps?)
Group:AddNumber(flag, label, default, min?, max?, step?, callback?, icon?, extraProps?)
Group:AddStepper(flag, label, default, min?, max?, step?, callback?, icon?, extraProps?)
Group:AddProgress(flag, label, default?, min?, max?, icon?, extraProps?)
Group:AddStatus(flag, label, defaultText?, icon?, extraProps?)
Group:AddSlider(flag, label, default, min, max, step?, callback?, unit?, icon?, extraProps?)
Group:AddDual(flag, label, default, min, max, step?, callback?, unit?, icon?, extraProps?)
Group:AddColor(flag, label, default, callback?, icon?, extraProps?)
Group:AddKeybind(flag, label, default, callback?, icon?, extraProps?)
Group:AddButton(flag, label, buttonText?, callback?, icon?, extraProps?)
```

Buttons accept `SecondaryActions = { { Title, Icon?, Callback, Danger?, Disabled?, Confirm? } }`. Inputs and sliders support `Units = { { Suffix, Factor } }`, `DefaultUnit`, and legacy display-only `Unit`; numeric inputs additionally support `Scrubbable = true`. Tooltips support `Pinnable = true` and `tooltip:Unpin()`.

Start a contextual tour with:

```lua
local tour = Window:StartTour({
    { Target = someGuiObject, Title = "Controls", Text = "Use these controls." },
}, {
    OnStep = function(index, step) end,
    OnFinish = function(reason) end, -- completed, skipped, destroyed
})
tour.Next()
tour.Back()
tour.Skip()
print(tour.GetStep())
tour.Destroy()
```

Notifications accept `Actions` (up to three actions):

```lua
Window:Notify({
    Title = "Ready",
    Content = "Choose an action.",
    Duration = 6,
    Actions = { { Title = "Open", Callback = function() end } },
})
```

## State and persistence

Controls register flags. Use `Window:Get`, `Window:Set`, and `Window:On` to read, change, and observe them:

```lua
Window:Set("speed", 32)
local speed = Window:Get("speed")
local disconnect = Window:On("speed", function(newValue, oldValue) end)
```

Atomic transactions stage multiple changes and return `success, error`:

```lua
local ok, err = Window:Transaction(function(tx)
    tx:Set("speed", 32)
    tx:Reset("mode")
end)
```

`Window:Subscribe(flags, fn)` calls `fn(values, changed)` and returns an unsubscribe function. `Window:Computed(deps, computeFn)` returns a presentation-only handle with `Get()`, `OnChanged(fn)`, and `Destroy()`.

`Group:ResetControls(opts?)` resets owned resettable flags in one transaction. Options are `IncludeNested`, `Confirm`, and `ConfirmText`; it returns the reset count.

Configuration saving uses `ConfigurationSaving = { Enabled, FolderName, FileName, Debounce? }`, plus `Window:LoadConfiguration()`. Library-level `SubUI:SaveConfig(filename?)` and `SubUI:LoadConfig(filename?)` operate on the active window. SubUI keeps configuration schema v2: workspace id, active profile, autoload state, workspace state, named profiles, and validated additive `customTheme` and `docks` workspace keys. File operations remain behind the storage and security layers.

## Themes and Theme Studio

The built-in themes are `Original`, `Obsidian`, `Graphite`, `Midnight`, `Titanium`, and `Porcelain`:

```lua
Window:SetTheme("Obsidian")
local studio = Window:OpenThemeStudio()
```

Theme Studio edits a draft. Its supported operations are `GetDraft()`, `SetToken(token, color)`, `GenerateHarmony(baseHex, mode)`, `AuditContrast()`, `Apply()`, and `Cancel()`. `GenerateHarmony` produces complementary, analogous, or triadic colors. `AuditContrast` reports contrast warnings without mutating the theme. Built-in theme tables remain unchanged.

## SecureMode V3.0

```lua
SubUI:SetSecurityProfile("Strict") -- Standard, Balanced, Strict
local diagnostics = SubUI:GetSecurityDiagnostics()
```

SecureMode obtains services through the security layer, validates assets and storage paths, redacts diagnostic output, and preserves the zero-trust policy. SubUI does not use hidden-property access, hook interception, anti-cheat bypasses, arbitrary asset URLs, or automatic remote code execution. `ImageViewer` accepts numeric `rbxassetid://` values only, and autocomplete is local-only.

## Component SDK

Register a local component descriptor, then create it from a group:

```lua
SubUI:RegisterComponent({
    kind = "Badge",
    mount = function(ctx, props)
        -- return a mounted view with root and optional update/destroy callbacks
    end,
    clone = function(ctx, props) end,
})

local badge = Group:CreateCustom("badge", { Text = "Custom" })
```

`SubUI:RegisterComponent(desc)` returns `(boolean, string?)` and rejects invalid or duplicate kinds. A descriptor requires a 2–48 character `kind`, a `mount(ctx, props)` function, and may provide `normalize`, `flagSpec`, `clone`, `searchText`, and `resettable`. The mount context includes `window`, `group`, `parent`, `scope`, `theme`, `registry`, `role`, `inputModality`, and `focusNavigator`. `Group:CreateCustom(kind, props?)` uses the existing security context and normal lifecycle disposal.

## On-demand diagnostics and navigation

```lua
local counts = Window:GetResourceCounts()
local modality = Window:GetInputModality() -- MouseKeyboard, Touch, Gamepad
local report = Window:CollectUIDiagnostics({
    Layout = true,
    Contrast = true,
    Resources = true,
})
local ok, bundle = Window:ExportIssueBundle({
    PreviewOnly = true,
    Filename = "subui-issue.json",
})
local stop = Window:OnInputModalityChanged(function(mode) end)
```

`GetResourceCounts()` reports connections, instances, timers, tweens, and child scopes. `CollectUIDiagnostics(opts?)` accepts `Layout`, `Contrast`, and `Resources` booleans and runs only when called. `ExportIssueBundle(opts?)` accepts `PreviewOnly` and `Filename`, returning `(boolean, result)`, and produces a redacted local issue bundle through the storage guardian.

## Live updates and cleanup

SubUI can display the repository's `liveupdate.md` release notes through its Updates modal. Update state is available from `SubUI.UpdateManager.getState()` and refreshes through `SubUI.UpdateManager.checkUpdates({ force = true })`.

Destroy a window when the host is finished with it:

```lua
Window:Unload() -- or Window:Destroy()
```

Unload disposes connections, timers, tweens, owned instances, panels, and diagnostic resources.

## Favorites workspace

The built-in Favorites navigation entry is a synchronized alternate view of pinned controls. It keeps the original flag registry as the source of truth, so callbacks, validation, resets, configuration loads, and programmatic `Window:Set` calls remain shared with the source control.

Favorites supports a pinned section above regular entries, mouse/touch drag reordering from the grip area, custom categories with All and Uncategorized views, and a responsive Grid/List preference. Category/order/layout state is stored additively in schema v2; old `favorites` arrays migrate to the new order without changing control values. Deleting a category moves its entries to Uncategorized.

## Updates and optional game feed

The title-bar Updates action uses the existing validated `SubUI.UpdateManager` workflow. It distinguishes checking, up-to-date, new release, cached, offline, and invalid states; cached release notes remain visible when a refresh fails. Requests are single-flight and downloaded Markdown is display-only.

An application may provide inert, local game metadata without adding network permissions or executable content:

```lua
SubUI.UpdateManager.setGameUpdates({
    Enabled = true,
    Entries = {
        {
            Id = "example-game",
            Name = "Example Game",
            Version = "1.0.0",
            Status = "Updated", -- New Support, Updated, Fixed, Maintenance
            Notes = { "Short validated release note." },
            -- Optional Thumbnail and PublishedAt fields are display metadata.
        },
    },
})
local feed = SubUI.UpdateManager.getGameUpdates()
```

Invalid entries are omitted, the feed is independent of the SubUI version, and an absent/disabled feed is not rendered.

## Material and global motion

The approved Neutral material is solid and borderless: window/sidebar `#202020`, groups `#2A2A2A`, controls `#3A3A3A`, selected surfaces `#3D3D3D`, primary text `#ECECEC`, with 7px outer and 5px inner rectangular corners. Other built-in and custom themes retain their own palette contracts.

UI Settings → Animations is the sole motion control. It gates the internal interaction presets for window, tabs, dropdowns, groups, toggles, buttons, overlays, tooltips, sidebar, docking, notifications, slider fills, and priority reordering. Turning it off settles decorative transitions immediately while input, callbacks, timers, dragging, progress, and persistence remain active.

