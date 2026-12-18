# SubUI V20.3

[Overview](#overview) · [Getting started](#getting-started) · [Interactive elements](#interactive-elements) · [Keybinds](#keybinds) · [Text and display](#text-and-display) · [Layout and containers](#layout-and-containers) · [Popovers and advanced controls](#popovers-and-advanced-controls) · [State](#state) · [Configuration](#configuration) · [Themes](#themes) · [Security](#security) · [Signature index](docs/API-Index.md)

## Overview

SubUI builds client-side Luau windows, tabs, controls and saved profiles. This guide follows the [Rayfield documentation](https://docs.sirius.menu/rayfield) sequence. The method names here belong to SubUI. [Component API V2](API.md) · [Open the component gallery](example.lua) or [inspect the release checks](QA_REPORT.md).

Use a permitted client environment with Roblox GUI and input services. Remote loading requires HTTP access and `loadstring`. File loading requires `readfile`. Storage may fall back to memory. Clipboard, disk, asset rendering and input support depend on the host. There is no verified executor compatibility list.

## Getting started

### Load the library and create a window

Run this block once, then append any element example. They share `SubUI`, `Window`, `Tab` and `Group`. Choose a unique config filename for your project. The main URL changes over time. For a release, review the bundle and replace `main` with a trusted commit ID.

```luau
local url = "https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"
local SubUI = assert(loadstring(game:HttpGet(url)))()
local Window = SubUI:CreateWindow({
    Title = "Reading desk", Theme = "Original", ToggleKey = Enum.KeyCode.RightShift,
    ConfigurationSaving = {Enabled = true, FolderName = "SubUI", FileName = "ReadingGuide"},
})
local Category = Window:CreateCategory({Title = "Library", Icon = "book-open"})
local Tab = Category:CreateTab({Title = "Today", Id = "today"})
local Group = Tab:CreateGroup({Title = "Session", Column = "Left"})
local focus = Group:CreateToggle({Title = "Focus", Flag = "focus", Default = false})
Window:LoadConfiguration()
```

For a local copy replace the first two lines with `local SubUI = assert(loadstring(readfile("dist/SubUI.lua")))()`. [SubUI.lua](dist/SubUI.lua) returns the library. [Showcase.lua](dist/Showcase.lua) runs the demo by itself. Loading a fresh library can dispose the previous shared session. For your own complete UI, call `Window:LoadConfiguration()` after constructing all controls.

**SubUI:CreateWindow(props: table?) → Window**

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title / Name` | string | SubUI | No |
| `Logo / Icon` | string or number | layout-grid | No |
| `Theme` | name or token table | Original | No |
| `Size` | UDim2 | 980 × 640 offset | No |
| `Parent` | Instance | host selection | No |
| `ToggleKey / Keybind` | Enum.KeyCode | none | No |
| `Scale` | number | auto | No |
| `TextSize` | number | 14 (11–20) | No |
| `Animations` | boolean | true | No |
| `Role / Plan` | string | Free | No |
| `RolesByUserId / UserRoles` | map | {} | No |
| `PrivacyMode` | boolean | false | No |
| `Persist` | boolean | true | No |
| `ConfigurationSaving` | table | see Configuration | No |
| `Storage` | adapter | library or host | No |
| `SecurityProfile` | string | resolved by policy | No |
| `SecureMode` | boolean or string | inherited | No |
| `ZeroAsset` | boolean | profile default | No |

### Show or toggle the UI

`Window:SetVisible(false)` hides the window and exposes its built-in reopen button. Use that button, the configured key or `Window:SetVisible(true)` to restore it. There is no separate show-button constructor. `Window:ToggleHide()` flips visibility. `Window:Unload()` and `Window:Destroy()` tear down one window. `SubUI:Destroy()` tears down all windows. `Window:Detach()` unparents the GUI.

```luau
Group:CreateButton({Title = "Hide window", ButtonText = "Hide", Callback = function()
    Window:ToggleHide()
end})
Window:SetVisible(true)
```

### Notifications

`Window:Notify(props: string or table)` and `Window:Toast(props)` return a toast handle, including when queued. `SubUI:Notify(props)` and `SubUI.Notifier.new(props)` use the active window and return nil without one.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | none | No |
| `Content / Message` | string | empty | No |
| `Icon` | icon | variant or check | No |
| `Variant` | string | empty | No |
| `Duration` | seconds | 3.5 (minimum 0.5) | No |
| `Persistent` | boolean | false | No |
| `Animated` | boolean | true if enabled | No |
| `ShowClose` | boolean | true | No |
| `Actions` | array of {Title, OnClick or Callback, DismissOnClick?} | {} | No |
| `ProgressBar` | boolean | true for progress | No |
| `Progress / Value` | number | 0 | No |
| `Max` | number | 1 | No |

Variants include success, warning, error, progress, action, grouped and paragraph. Actions receive no arguments and dismiss by default. Four slots can be active or closing at once. Up to 64 additional notifications wait in order. Excess notifications return an inactive handle and invoke `OnDismiss("queue_full")` when provided. Queued handles retain progress and completion state. Use `:SetProgress(fraction)` with 0–1, `:IsActive()`, `:Complete()` or `:Dismiss()`.

```luau
local toast = Window:Toast({Title = "Import", Content = "Reading list", Variant = "progress", Persistent = true})
toast:SetProgress(0.5)
toast:Complete()
```

## Interactive elements

Call each `Create…` factory on a group or directly on a tab. Tab methods choose a group for you. `CreateNote` and positional `Add…` shortcuts belong to groups. For a given factory use the common fields that apply and its specific table. Use the spelling shown. Many older controls also accept lower camel case.

### Shared row options

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | control label shown below | No |
| `Flag` | string | derived for stateful controls | No |
| `Default` | control value | per control | No |
| `Persist` | boolean | true for state controls except text and sensitive inputs | No |
| `Callback` | function(newValue, oldValue) | none | No |
| `Disabled` | boolean | false | No |
| `Tooltip` | string | none | No |
| `Shortcut` | string | none | No |
| `Depends` | {flag: string, equals?: value, notEquals?: value} | none | No |
| `ContextActions` | array of {label, onClick} | {} | No |
| `ContextMenu` | boolean | false | No |

Give each saved control a unique, stable `Flag`. Classic controls use `Name` as a fallback for title and flag, then the control kind for the flag. Repeated automatic flags gain numeric suffixes. Newer widgets derive a path from tab, group and control. `Title` alone is not a stable identifier. Display-only controls and buttons have no saved value.

**Row methods** include `:Lock(reason?: string)`, `:Unlock()`, `.Locked`, `:MoveTo(index)`, `:MoveUp()`, `:MoveDown()`, `:MoveToTop()`, `:MoveToBottom()`, `:Destroy()` and `:Remove()`. These apply to registered rows. Layout proxies, custom views and modal handles have separate contracts.

**Value row** means the row methods plus `:Get() → value` and `:Set(value, silent?: boolean)`. Silent defaults to false. Passing true skips the component callback. Registry subscribers still see updates. Classic button, toggle, checkbox, slider, dual, dropdown, segmented, color picker, keybind and input rows accept `Settings` (alias `SubSettings`, absent by default) and `HideAccessories` (boolean, false).

### Settings and units

Use `Settings = {Title = "Options", Controls = {{type = "slider", flag = "shade", title = "Shade", min = 0, max = 100, default = 35}}}`. Title defaults to the parent title plus “ settings”. Controls defaults to a mode, adjustment and checkbox. `ResetPrimary` defaults to false. The [settings builder](src/components/componentSettings.lua) defines the supported child types. Numeric `Units` entries contain a string Suffix and positive finite Factor (the first valid entry is the default if none has Factor 1), for example `{{Suffix = "min", Factor = 1}, {Suffix = "h", Factor = 60}}`.

### CreateButton

`Group:CreateButton(props: table?)` · Run a command.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Button | No |
| `ButtonText` | string | Run | No |
| `Callback` | function() | none | No |
| `Radius` | style radius | 6 | No |
| `Destructive` | boolean | false | No |
| `Confirm` | table with Title, Body, Icon, ConfirmText, CancelText | style dependent | No |
| `InlineConfirm` | boolean | false | No |
| `ConfirmText` | string | Confirm? | No |
| `SecondaryActions` | array of {Title, Icon?, Danger?, Disabled?, Callback} | {} | No |

**Returns** a row with `:SetText(text)`, `:SetLoading(boolean)` and `:SetDisabled(boolean)`.

```luau
local run = Group:CreateButton({Title = "Start", Callback = function() Window:Notify("Started") end})
run:SetText("Begin")
```

### Inline Confirm Button (`InlineConfirm = true`)

`Group:CreateButton({ InlineConfirm = true, ... })` · Two clicks confirm the action. The prompt expires after four seconds or on pointer exit.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `InlineConfirm` | boolean | false | No |
| `ConfirmText` | string | Confirm? | No |

**Returns** the same button handle and options as `CreateButton`.

```luau
Group:CreateButton({Title = "Clear selection", InlineConfirm = true, Callback = function() focus:Set(false) end})
```

### CreateToggle

`Group:CreateToggle(props: table?)` · Two-state switch.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Toggle | No |
| `Default` | boolean | false | No |
| `Description` | string | none | No |
| `StatusDot` | boolean | false | No |

**Returns** a boolean value row.

```luau
local t = Group:CreateToggle({Flag = "sound", Title = "Sound", Callback = function(on, old) print(on, old) end})
t:Set(true, true)
assert(t:Get())
```

### CreateCheckbox

`Group:CreateCheckbox(props: table?)` · Boolean check mark.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Checkbox | No |
| `Default` | boolean | false | No |

**Returns** a boolean value row.

```luau
local box = Group:CreateCheckbox({Title = "Read later", Flag = "later"})
box:Lock("Busy")
box:Unlock()
```

### CreateSlider

`Group:CreateSlider(props: table?)` · Set a numeric value.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Slider | No |
| `Default` | number | Min | No |
| `Min` | number | 0 | No |
| `Max` | number | 100 | No |
| `Step` | number | 1 | No |
| `Unit` | string | empty | No |
| `Precision` | number | style or fractional step | No |
| `Description` | string | none | No |
| `Units` | unit definitions | none | No |

**Returns** a number value row.

```luau
local volume = Group:CreateSlider({Title = "Volume", Flag = "volume", Default = 30, Unit = "%"})
volume:Set(60)
```

### Range Slider (`Mode = "Range"`)

`Group:CreateSlider({ Mode = "Range", ... })` · Select both ends of an interval.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Range | No |
| `Default` | {number, number} | {Min, Max} | No |
| `Min` | number | 0 | No |
| `Max` | number | 100 | No |
| `Step` | number | 1 | No |
| `Unit` | string | empty | No |

**Returns** a value row for an ordered pair.

```luau
local span = Group:CreateSlider({Title = "Pages", Flag = "pages", Mode = "Range", Min = 1, Max = 80})
span:Set({10, 30})
```

### CreateInput

`Group:CreateInput(props: table?)` · Text box or numeric editor.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Input | No |
| `Mode` | text, number or stepper | text | No |
| `Default` | string or number | empty or clamped 0 | No |
| `Min` | number | -1e9 | No |
| `Max` | number | 1e9 | No |
| `Step` | number | 1 | No |
| `Description` | string | none | No |
| `Placeholder` | string | style, empty or 0 | No |
| `Multiline / MultiLine` | boolean | false | No |
| `Sensitive / Password` | boolean | false | No |
| `Validate` | function(value) → boolean, message? | none | No |
| `Units` | unit definitions | none | No |
| `DefaultUnit` | string | none | No |
| `Scrubbable` | boolean | false | No |
| `ScrubSensitivity` | number | 1 | No |
| `ScrubPrecision` | number | positive step or 1 | No |

**Returns** a string or number value row with `:SetError(message?: string)`. Sensitive disables persistence. Avoid entering secrets.

```luau
local count = Group:CreateInput({Title = "Minutes", Flag = "minutes", Mode = "stepper", Min = 1, Max = 60})
count:Set(20)
Group:CreateInput({Title = "Note", Flag = "note", Mode = "Text", Validate = function(s) return #s <= 80, "Too long" end})
```

`CreateInput` supports `Mode = "Text" | "Number" | "Stepper" | "Autocomplete"`.

### CreateDropdown

`Group:CreateDropdown(props: table?)` · Single choice or multiple selections.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Dropdown | No |
| `Options` | string[] | {} | No |
| `Multi` | boolean | false | No |
| `Default` | string or string[] | first option or empty string, {} for multi | No |
| `Search / Searchable` | boolean | true from four options | No |
| `Placeholder` | string | Select option | No |
| `Description` | string | none | No |

**Returns** a value row with `:Refresh(options: string[])`. The three convenience constructors below take these same parameters and return this same handle.

```luau
local menu = Group:CreateDropdown({Flag = "sort", Options = {"Title", "Date"}})
menu:Refresh({"Title", "Author"})
menu:Set("Author")
local genres = {"Art", "Science", "History"}
Group:CreateDropdown({Flag = "genres", Mode = "Multi", Options = genres})
Group:CreateDropdown({Flag = "pinned", Mode = "Multi", Options = genres})
Group:CreateDropdown({Flag = "browse", Mode = "Single", Search = true, Options = genres})
```

### Segmented Selection (`Mode = "Segmented"`)

`Group:CreateSelection({ Mode = "Segmented", ... })` · Choose one segment.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Segment | No |
| `Options` | string[] | Option A, Option B | No |
| `Default` | string | first option | No |

**Returns** a string value row.

```luau
Group:CreateSelection({Flag = "period", Mode = "Segmented", Options = {"Day", "Week"}}):Set("Week")
```

For radio groups and checkbox groups, an **option** is a string or `{Id = "key", Title = "Label"}`. Values and callbacks use IDs. Selection, checkbox, and autocomplete controls also support `:SetVisible(boolean)`.

### Radio Group (`Mode = "Radio"`)

`Group:CreateSelection({ Mode = "Radio", ... })` · Choose one ID.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Radio Group | No |
| `Options` | option[] | {} | No |
| `Default` | string | first ID unless AllowNone | No |
| `AllowNone` | boolean | false | No |
| `HideAccessories` | boolean | false | No |

**Returns** a value row for one ID or nil.

```luau
Group:CreateSelection({Flag = "direction", Mode = "Radio", Options = {"Up", "Down"}}):Set("Down")
```

### Checkbox Group & Filter Chips (`Mode = "Group"`)

`Group:CreateCheckbox({ Mode = "Group", ... })` · Choose multiple IDs.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Checkbox Group | No |
| `Options` | option[] | {} | No |
| `Default` | string[] | {} | No |
| `Chips` | boolean | false | No |

**Returns** a value row for an array of IDs.

```luau
Group:CreateCheckbox({Flag = "days", Mode = "Group", Options = {"Sat", "Sun"}}):Set({"Sat"})
Group:CreateCheckbox({Flag = "filters", Mode = "Group", Chips = true, Options = {"New", "Read"}})
```

Setting `Chips = true` renders the checkbox group as wrapping filter chips.

### Priority Dropdown

Set `Priority = true` on CreateDropdown to select ordered strings. Click to append or remove, then drag selected rows to change rank. Search keeps hidden ranks fixed. Select All appends missing options. Get returns a copy. Set(order, true) suppresses the callback. Refresh retains valid ranks in order.

```luau
Group:CreateDropdown({Flag = "order", Priority = true, Options = {"First", "Second"}, Default = {"Second"}}):Set({"Second", "First"})
```

### Autocomplete Input (`Mode = "Autocomplete"`)

`Group:CreateInput({ Mode = "Autocomplete", ... })` · Filter suggestions while typing.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Autocomplete | No |
| `Default` | string | empty | No |
| `Suggestions` | string[] or function(query) → string[] | {} | No |
| `MaxResults` | number | 8 | No |
| `Placeholder` | string | Type to search... | No |

**Returns** a string value row with `:GetSuggestions(query: string)`.

```luau
local lookup = Group:CreateInput({Flag = "book", Mode = "Autocomplete", Suggestions = {"Atlas", "Memoir"}})
lookup:GetSuggestions("at")
```

### CreateTagInput

`Group:CreateTagInput(props: table?)` · Enter a tag and press Enter. A blank, duplicate or over-limit entry stays in the editor for correction.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Tags | No |
| `Default` | string[] | {} | No |
| `MaxTags` | positive number | 24 | No |
| `Placeholder` | string | Add a tag with Enter | No |

**Returns** an array value row with `:RemoveTag(tag: string)`.

```luau
local tags = Group:CreateTagInput({Flag = "tags", Default = {"short", "new"}})
tags:RemoveTag("new")
```

### CreateColorPicker

`Group:CreateColorPicker(props: table?)` · Edit color and alpha separately.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Display color | No |
| `Default` | Color3 or hex string | #BBBBBB | No |
| `Alpha` | number | 1 | No |
| `Description` | string | none | No |
| `Callback` | function(color, oldColor) | none | No |
| `OnAlphaChanged` | function(alpha) | none | No |

**Returns** a row with `:Set(color, alpha?)`, `:Get() → Color3`, `:GetHex()`, `:SetAlpha(number)` and `:GetAlpha()`. The second Set argument is opacity from 0 to 1.

```luau
local tint = Group:CreateColorPicker({Flag = "tint", Default = "#78ABCD"})
tint:Set("#446688", 0.8)
print(tint:GetHex())
```

## Keybinds

### CreateKeybind

`Group:CreateKeybind(props: table?)` · Capture a shortcut.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Keybind | No |
| `Default` | string, KeyCode or {key, mode} | empty key with style mode Press | No |
| `Description` | string | none | No |
| `Callback` | function(binding, oldBinding) | none | No |
| `OnActivated` | function(active: boolean) | none | No |

**Returns** a value row. `:Get()` returns `{key: string, mode: string}`. Pass a string or a binding table to `:Set`. Press sends true, Toggle alternates, Hold sends true then false on release.

```luau
local bind = Group:CreateKeybind({Flag = "shortcut", Title = "Preview",
    Default = {key = "F8", mode = "Hold"}, OnActivated = function(active) print(active) end})
bind:Set({key = "F7", mode = "Press"}, true)
```

## Text and display

Console output keeps up to 16,384 UTF-8 bytes per line, including a truncation mark, and 262,144 bytes total including line breaks. Oldest lines are evicted first. The configured line limit still applies.

### CreateParagraph

`Group:CreateParagraph(props: table?)` · Display explanatory text.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Information | No |
| `Text / Description` | string | empty | No |
| `Badge` | string | none | No |
| `Icon` | icon | none | No |

**Returns** a row with `:SetTitle(text)`, `:SetText(text)`, `:SetBadge(text)` and `:SetExpanded(boolean)`. `Mode = "Text"` shares this contract. `Group:CreateNote(text: string)` fixes the title to Note.

```luau
local help = Group:CreateParagraph({Title = "Help", Text = "Choose your pace."})
help:SetBadge("Tip")
Group:CreateParagraph({Title = "Reading", Mode = "Text", Text = "Chapter 1"})
Group:CreateParagraph({Title = "Notes", Mode = "Text", Text = "Notes"})
Group:CreateNote("All changes stay local.")
```

### CreateProgress

`Group:CreateProgress(props: table?)` · Display completion (`Mode = "Determinate"` or `"Indeterminate"`).

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Progress | No |
| `Icon` | icon | none | No |
| `Range` | {min, max} | uses Min and Max | No |
| `Min` | number | 0 | No |
| `Max` | number | Steps if ≥2, otherwise 100 | No |
| `Steps` | finite number | 0, up to 128 visual segments. The readout and range use the full step count. | No |
| `Value / Default` | number | Min | No |
| `ShowReadout` | boolean | true | No |
| `Indeterminate` | boolean | false | No |
| `Text` | string | none | No |
| `Format` | function(value, min, max) → string | built in | No |

**Returns** a row with `:Set(number)`, `:Get() → number`, `:SetRange(min,max)`, `:SetText(text?)` and `:SetIndeterminate(boolean)`.

```luau
local progress = Group:CreateProgress({Flag = "progress", Title = "Chapter"})
progress:SetRange(0, 12)
progress:Set(3)
Group:CreateProgress({Flag = "pending", Mode = "Indeterminate"})
```

### CreateStatus

`Group:CreateStatus(props: table?)` · Display a label and state dot.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Status | No |
| `Icon` | icon | none | No |
| `Default / Text` | string | Idle | No |
| `Active` | boolean | automatic | No |

**Returns** a row with `:Set(text, active?)` and `:Get() → string`.

```luau
Group:CreateStatus({Flag = "state", Text = "Waiting"}):Set("Ready", true)
```

### CreateStat

`Group:CreateStat(props: table?)` · Show a metric and optional change.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Stat | No |
| `Icon` | icon | none | No |
| `Value / Default` | any | 0 | No |
| `Unit` | string | empty | No |
| `Delta` | string | none | No |
| `Format` | function(value) → string | tostring | No |

**Returns** a row with `:Get()` and `:Set(value, delta?: string)`.

```luau
Group:CreateStat({Title = "Total", Unit = " pages"}):Set(31, "+3")
```

### CreateConsole

`Group:CreateConsole(props: table?)` · Bounded log.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | none | No |
| `Description` | string | none | No |
| `Height` | number | 120, minimum 48 | No |
| `MaxLines` | number | 200, minimum 10 | No |
| `Text / Code` | string | empty | No |
| `Follow` | boolean | false | No |
| `Timestamps` | boolean | false | No |

**Returns** a row with `:Set(text)`, `:Append(text, level?)`, `:Log(text)`, `:Info(text)`, `:Warn(text)`, `:Error(text)`, `:Success(text)`, `:Get() → string`, `:Clear()`, `:Copy() → boolean`, `:SetHeight(px)` and `:SetMaxLines(limit)`.

```luau
local log = Group:CreateConsole({Title = "Activity", Follow = true})
log:Info("Session opened")
```

### CreateImageViewer

`Group:CreateImageViewer(props: table?)` · Preview an allowed asset. When the client exposes `IsLoaded`, a pending image falls back to a placeholder after eight seconds. Set the image again to retry.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Image Preview | No |
| `Asset` | asset ID or string | none | No |
| `Height` | number | 160 (60–420) | No |
| `MinZoom` | number | 1, minimum 0.5 | No |
| `MaxZoom` | number | 4 | No |
| `Callback` | function(zoom) | none | No |

**Returns** a row with `:GetZoom()`, `:SetZoom(number)`, `:IsPlaceholder()` and `:SetVisible(boolean)`.

```luau
local cover = Group:CreateImageViewer({Title = "Cover", Height = 120})
cover:SetZoom(1.5)
```

### CreateBadge

`Group:CreateBadge(props: table?)` · Update the badge on a paragraph.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Status | No |
| `Text` | string | New | No |
| `Description` | string | empty | No |
| `Callback` | function(text) | none | No |

**Returns** a paragraph with `:Get()` and `:Set(text, silent?)`.

```luau
Group:CreateBadge({Title = "Edition"}):Set("Revised")
```

## Layout and containers

### Categories, tabs and groups

All accept `(title: string, icon?: string or number)` or an options table.

| Factory | Options with defaults | Result |
|---|---|---|
| `Window:CreateCategory` | Title or Name = Category, Icon = folder | Category with `:CreateTab` |
| `Window:CreateTab`, `Category:CreateTab` | Title or Name = Tab, Icon optional, Id = qualified title, Layout = Legacy or opt into Nested | Tab |
| `Tab:CreateGroup`, `Tab:CreateSection` | Title or Name = Group, Icon optional, Column = Legacy, Folded = false, PanelId or Id optional | Group |

`Window:Navigate(tabOrTitleOrId)` returns success. Tabs support `:Select(noAnimation?)`, `:Deselect(noAnimation?)`, `:GetBreakpoint()`, `:Reflow()`, `:Detach(options?)`, `:IsDetached()` and `:Remove()`. Groups support `:GetColumn()`, `:SetColumn("Left" | "Right" | "Full")`, `:SetFolded(boolean)`, `:Detach(options?)` and `:ResetControls({IncludeNested = false, Confirm = false, ConfirmText = "…"})`. Reset returns the count or zero when awaiting confirmation. It skips display rows.

```luau
local extras = Window:CreateCategory("Extras", "list")
local pages = extras:CreateTab("Pages")
pages:CreateSection({Title = "Index", Column = "Full"}):CreateButton({Title = "Back", Callback = function()
    Window:Navigate(Tab)
end})
local other = Window:CreateTab({Title = "Separate", Layout = "Nested"})
other:CreateGroup("Details"):SetFolded(true)
```

`Window:SetCollapsed(boolean)` controls the sidebar. `:SetDensity("Compact" | "Standard")`, `:SetTouch(boolean)` and `:SetScale(number?)` update layout. Scale clamps to 0.5–1.5 and nil restores auto sizing. `SubUI.Scale.Compact`, `.Standard`, `.Large` are 0.85, 1, 1.15. `Window:Dock(edge)` accepts Left, Right, Top or Bottom. Use `:Undock()` to release. `Window:DetachGroup(group, options?)` accepts optional Title, Position and Size (Vector2). `Window:DockPanel(panel, edge, size?)` positions a detached panel.

### CreateNested

`Group:CreateNested(props: table?)` · Add a page strip.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Nested | No |
| `Tabs` | string[] | General, Advanced | No |

**Returns** a handle with `:GetTab(name) → group proxy` and `:Destroy()`. A missing name selects the first proxy.

```luau
local sub = Group:CreateNested({Title = "Details", Tabs = {"Time", "Notes"}})
sub:GetTab("Time"):CreateCheckbox({Title = "Alarm", Flag = "alarm"})
```

### CreateContainer

`Group:CreateContainer(props: table?)` · Stack child controls.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Name` | string | SubUIStack | No |
| `Direction` | Vertical or Horizontal | Vertical | No |
| `Gap` | pixels | 6 | No |
| `Align` | Start, Center or End | Start | No |
| `Overflow` | Clip or Scroll | Clip | No |
| `Wrap` | boolean | false | No |
| `MinSize / MaxSize` | Vector2 | none | No |
| `AspectRatio` | number | none | No |

**Returns** a group proxy with element factories, `:ResetControls(options?)`, `:Destroy()` and `:Remove()`.

```luau
local row = Group:CreateContainer({Direction = "Horizontal", Gap = 4})
row:CreateButton({Title = "A"})
row:CreateButton({Title = "B"})
```

### Grid Container (`Mode = "Grid"`)

`Group:CreateContainer({ Mode = "Grid", ... })` · Fit columns to available width.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Name` | string | SubUIGrid | No |
| `MinCellWidth` | pixels | 160 | No |
| `MaxColumns` | number | 3 | No |
| `CellHeight` | pixels | 36 | No |
| `Gap` | pixels | 6 | No |
| `Overflow` | Clip or Scroll | Clip | No |

**Returns** a group proxy like `CreateContainer`.

```luau
Group:CreateContainer({Mode = "Grid", MaxColumns = 2}):CreateButton({Title = "Tile"})
```

### CreateDivider

`Group:CreateDivider(props: table?)` · Separate rows.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Height` | pixels | 10, minimum 4 | No |
| `Rule` | boolean | false | No |

**Returns** a row with the shared row methods.

```luau
Group:CreateDivider({Rule = true})
```

Detached panels expose `:IsDetached()`, `:SetPosition(Vector2)`, `:SetSize(Vector2)`, `:Reattach()`, `:SnapBack()`, `:Dock(edge, size?)`, `:Undock()` and `:Destroy()`.

## Popovers and advanced controls

### Modals

`Window:CreateModal(options: table)` returns a modal with `:SetError(message?)`, `:Close(invokeCancel?)` and `:Destroy()`. `SubUI:CreateModal(options)` targets the active window. `Window:Confirm(title, text, onConfirm)` is the simple confirmation shortcut.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title / Body` | string | empty | No |
| `Icon` | string | none | No |
| `Input` | table | none | No |
| `Input.Default` | string | empty | No |
| `Input.Placeholder` | string | Config name | No |
| `Input.AutoFocus` | boolean | true | No |
| `Input.Validate` | function(text) → valid, normalizedTextOrError | none | No |
| `OnConfirm` | function(value?: string) | none | No |
| `OnCancel` | function() | none | No |
| `ConfirmText` | string | Confirm | No |
| `CancelText` | string | Cancel | No |
| `Width` | pixels | 260 (240–320) | No |
| `CornerRadius` | pixels | 12 | No |
| `AnchorTarget` | GuiObject | current panel or window | No |
| `Duration` | seconds | 0.44 | No |
| `EasingStyle / EasingDirection` | enum | modal preset | No |

Return false from OnConfirm to keep the dialog open. `Window:OpenSettings(page?)` opens Themes, UI Settings or Configs. `Window:OpenUpdates()` and `Window:ShowUpdates()` open the updates panel; `Window:HideUpdates()` closes it. Structured release data can be supplied as `Updates = { Latest = "20.1", Releases = {{Version = "20.1", Date = "2026-12-13", Summary = "...", Changes = {{Type = "Added", Scope = "Library", Title = "Priority Dropdown", Description = "Drag-to-reorder selections."}}}} }` in `CreateWindow`, or later with `Window:SetUpdates(data)`. The manager also accepts `UpdateManager.setStructuredUrl(url, cacheLifetime)` and keeps a cached fallback when a trusted feed is unavailable.

```luau
local dialog = Window:CreateModal({
    Title = "Rename", Input = {Default = "Today", Validate = function(text)
        return #text > 0, if #text > 0 then text else "Enter a name"
    end},
    OnConfirm = function(value) print(value) end,
})
dialog:SetError(nil)
dialog:Close(false)
Group:CreateButton({Title = "Profiles", Callback = function() Window:OpenSettings("Configs") end})
```

### CreateHotbar

`Group:CreateHotbar(props: table?)` · Add horizontal actions.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Actions` | array of {Title: string, Tab?: tab or ID, Callback?: function()} | {} | No |

**Returns** an object with `.Buttons` and `:Destroy()`. Navigation occurs before the callback.

```luau
local bar = Group:CreateHotbar({Actions = {{Title = "Home", Tab = Tab}, {Title = "News", Callback = function() Window:OpenUpdates() end}}})
bar.Buttons[1]:SetText("Today")
```

### CreateBreadcrumbs

`Group:CreateBreadcrumbs(props: table?)` · Add navigation steps.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Items` | array of hotbar actions | {} | No |

**Returns** an object with `.Buttons` and `:Destroy()`.

```luau
Group:CreateBreadcrumbs({Items = {{Title = "Library", Tab = Tab}, {Title = "Today", Tab = "today"}}})
```

The following four review views are paragraphs with `:Display(text)` and an optional `Callback(value)` called after display, including initialization. Their `:Get()` methods return the displayed text or records as described below.

### CreateLivePreview

`Group:CreateLivePreview(props: table?)` · Follow selected flags.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Preview | No |
| `Flags` | string[] | {} | No |
| `Format` | function(valuesByFlag) → string | built in | No |

**Returns** a preview with `:Get() → string`.

```luau
Group:CreateLivePreview({Flags = {"focus"}, Format = function(values) return values.focus and "Focused" or "Idle" end})
```

### CreateHistoryPanel

`Group:CreateHistoryPanel(props: table?)` · Keep recent changes.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | History | No |
| `Flags` | string[] | {} | No |
| `Limit` | number | 8 | No |

**Returns** history with `:Get() → array` and `:Clear()`.

```luau
Group:CreateHistoryPanel({Flags = {"focus"}, Limit = 5}):Clear()
```

### CreateDiffViewer

`Group:CreateDiffViewer(props: table?)` · Compare maps.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Changes | No |
| `Before / After` | table | {} | No |

**Returns** a diff with `:Get() → changes` and `:Set(before, after)`.

```luau
Group:CreateDiffViewer({Before = {focus = false}, After = {focus = true}})
```

### CreateSnapshotCompare

`Group:CreateSnapshotCompare(props: table?)` · Compare the current snapshot with a baseline.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `Title` | string | Changes | No |
| `Before` | table | current snapshot | No |

**Returns** a diff with `:Capture(reset?: boolean)`. Pass true to replace the baseline.

```luau
Group:CreateSnapshotCompare({Title = "Since launch"}):Capture()
```

### Commands, tours and keyboard navigation

`Window:RegisterCommand({Title: string, Callback: function()})` requires both fields and returns an unregister function. `:OpenCommandPalette(query?: string)` returns whether it opened. `:StartTour(steps, options?)` uses an array of {Title?, Text?} and optional OnStep(index, step) and OnFinish(reason). The tour has `:GetStep()`, `:Previous()`, `:Next()` and `:Cancel()`. Completion sends completed or cancelled once.

`Window:EnableKeyboardNavigation()` returns the navigator, including `:GetCandidates()`, `:SetFocus(target?)` and `:GetFocused()`. `:GetInputModality()` reads the current mode and `:OnInputModalityChanged(fn)` subscribes to changes.

```luau
local unregister = Window:RegisterCommand({Title = "Home", Callback = function() Window:Navigate(Tab) end})
local tour = Window:StartTour({{Title = "Welcome", Text = "Select Today."}})
tour:Next()
Window:EnableKeyboardNavigation():GetCandidates()
unregister()
```

### CreateCustom

`SubUI:RegisterComponent(descriptor)` requires a unique kind and a mount function. Invalid or duplicate descriptors raise an error. `Group:CreateCustom(kind: string, props?: table)` and `Tab:CreateCustom(kind, props?)` return a custom handle. Its methods are `:Set(value)`, `:Get()`, `:OnChanged(fn)`, `:SetVisible(boolean)` and `:Destroy()`. Stateful views receive their initial value and later registry changes.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `kind` | string | — | Yes |
| `mount` | function(ctx, props) → {root, update?, destroy?, focusables?} | — | Yes |
| `normalize` | function(rawProps) → props | shallow copy | No |
| `flagSpec` | function(props) → {flag, type, default, persist?} | unbound | No |
| `props.Lazy` | boolean | false | No |
| `searchText` | function(props) → string | title or kind | No |
| `clone` | function(ctx, props) → view or `"navigate"` | navigate | No |
| `resettable` | boolean | false | No |

Parent the returned root under `ctx.parent` and register resources with `ctx.scope`. Lazy rows mount when their ancestor chain becomes visible. Custom flags have one owner. Group clear, ordering and destruction include custom rows. Failed views retry once and keep their visibility setting. A favorite clone receives the current state and subsequent changes.

```luau
SubUI:RegisterComponent({
    kind = "GuideLabel",
    flagSpec = function(p) return {flag = p.Flag, type = "text", default = "Ready"} end,
    mount = function(ctx)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0, 32)
        label.Parent = ctx.parent
        return {root = label, update = function(value) label.Text = value end}
    end,
})
local custom = Group:CreateCustom("GuideLabel", {Flag = "custom"})
custom:Set("Reading")
assert(custom:Get() == "Reading")
custom:Destroy()
```

## State

| Window method | Behavior |
|---|---|
| `Get(flag)`, `GetFlag(flag)` | Read a value. Treat returned lists as snapshots. |
| `Set(flag,value,silent?)`, `SetFlag(flag,value,silent?)` | Update the registry. Silent defaults to false. |
| `Reset(flag)` | Restore the registered default. |
| `SetControlVisible(flag,visible)`, `SetControlDisabled(flag,disabled)` | Change the registered row. |
| `Snapshot()`, `Restore(data)` | Capture or restore a map of flags. Password and sensitive values are omitted by default and excluded from review tools and persistence. Use `Get(flag)` or explicitly call `Snapshot({IncludeSensitive = true})` for private application use. |
| `On(flag,fn)` | Connect a listener for value, old value and optional metadata. Disconnect the returned connection. |
| `Subscribe(flags,fn)` | Receive a values map and the changed flags. Returns an unsubscribe function. |
| `Transaction(fn)` | Stage tx:Set(flag,value) and tx:Reset(flag). Use only the transaction object for writes inside this non-yielding function. Returns success and optional error. |
| `Computed(deps,fn)` | Derive a value from the dependency map. Handle has Get, OnChanged and Destroy. |

Writes from change callbacks run after the current notification cycle in FIFO order. Subscribers cannot write back to the flags currently being delivered. Each observer receives its own mutable values. Failed group resets return zero and an error.

`SubUI:GetFlag(flag)` and `SubUI:SetFlag(flag,value)` target the active window. In a multi-window project use the specific window.

```luau
local stop = Window:Subscribe({"focus"}, function(values, changed) print(values.focus, #changed) end)
local ok, err = Window:Transaction(function(tx) tx:Set("focus", true) end)
assert(ok, err)
local status = Window:Computed({"focus"}, function(v) return v.focus and "On" or "Off" end)
print(status:Get())
status:Destroy()
stop()
```

### Window ownership and component factories

The global flag, configuration, modal and notification helpers use the most recently created live window. Selecting a different window leaves that target unchanged. Call methods on a window directly when more than one is open.

Use the table factories with explicit flags for stateful components. For autocomplete, list suggestions filter immediately. Function providers run after a 120 ms pause in typing. Direct `:GetSuggestions(query)` calls are independent of the editor.

```luau
Group:CreateSlider({Flag = "brightness", Title = "Brightness", Default = 50, Min = 0, Max = 100, Step = 1, Unit = "%", Callback = function(value) print(value) end})
Group:CreateInput({Flag = "goal", Title = "Goal", Mode = "Number", Default = 5, Min = 1, Max = 10, Step = 1})
```

## Configuration

`Window:GetConfigManager()` returns the manager for this window. Configure storage in CreateWindow. A new workspace has no saved profiles. The fallback profile name is Default. Use different file names for independent windows. Test `cm:IsPersistent()` before relying on files after a restart.

| Parameter | Type | Default | Required |
|---|---|---|---|
| `ConfigurationSaving.Enabled` | boolean | true unless Persist is false | No |
| `ConfigurationSaving.FolderName / ConfigFolder` | string | SubUI | No |
| `ConfigurationSaving.FileName / ConfigName / AppId` | string | title_placeId | No |
| `ConfigurationSaving.Debounce` | seconds | 0.40, minimum 0.05 | No |
| `Storage` | adapter | SubUI:SetStorageAdapter(adapter) or host | No |

### Save, load and autoload

`SubUI:SaveConfig(filename?)` and `SubUI:LoadConfig(filename?)` return a boolean. Without a filename they save or reload the active profile. A filename selects file export or import. Use the manager for named profiles. Check the first return value of write operations before reporting success.

| Manager method | Behavior |
|---|---|
| `IsEnabled()`, `IsPersistent()`, `GetLastError()` | Check storage status. |
| `GetActiveProfile()`, `ListConfigs()`, `ListProfiles()`, `HasConfig(name)`, `HasSavedProfile(name)` | Inspect names and existence. |
| `ValidateConfigName(name)` | Return success and normalized name or error. |
| `CreateConfig(name,allowOverwrite?)` | Copy current state to a new active profile. Overwrite defaults to false. |
| `OverwriteConfig(name)`, `RenameConfig(old,new,allowOverwrite?)`, `DeleteConfig(name)` | Change a saved profile. |
| `LoadConfigByName(name,opts?)` | Load a profile. Set opts.silentCallback to true to suppress callbacks. Default false. |
| `GetAutoload()` | Read {enabled: boolean, config: string?}. |
| `SetAutoloadConfig(name?)`, `SetAutoloadEnabled(enabled)` | Select and enable startup loading. |
| `SaveNow(force?,expectedSeq?)`, `MarkDirty()`, `Flush()` | Save, schedule or flush a pending write. |
| `OnSaved(fn)` | Register a no-argument callback and return a removal function. |
| `RefreshConfigs()`, `ReloadProfile(name?)`, `ApplyProfile(name,persistSelection?)` | Refresh storage, reload or apply a named profile. |
| `DeleteProfile(name?)`, `ResetDefaults()` | Remove a profile or restore defaults. |
| `SetDockPreference(id,edge,size)`, `GetDockPreference(id)` | Store and read dock state. |
| `SetCustomTheme(value)` | Store a custom theme with base and token values. |

The window owns initialization and destruction. Leave `LoadInitial`, `ApplyAutoloadIfEnabled`, `FinishInit` and `Destroy` on the manager to the window.

```luau
local cm = Window:GetConfigManager()
if not cm:HasConfig("Morning") then assert(cm:CreateConfig("Morning")) end
assert(cm:LoadConfigByName("Morning", {silentCallback = true}))
assert(cm:SetAutoloadConfig("Morning"))
assert(cm:SetAutoloadEnabled(true))
assert(cm:SaveNow(true))
```

### Import and export

The session adapter shares a 4 MiB and 256 file limit. An over-budget write returns `session_capacity` and preserves current files. Custom adapters may set `_useSelf = true` for methods or `false` for plain functions. Successful reads must return a string. A missing remove method returns `remove_unsupported`. Use `SubUI.Utility.Storage.refreshCapabilities()` after host storage becomes available, before creating another window.

Names changed by sanitizing or truncation get a deterministic suffix. When no new file exists, old names are tried for reading. Legacy collisions cannot be disambiguated from old data alone. Check the selected profile before saving. The old file stays in place. A failed backup blocks replacement of a valid primary file.

`cm:ExportConfigJson(name)` returns success, JSON and destination or error. Pass `{Clipboard = false, File = false}` as the second argument for JSON only. A pending profile save still flushes before export. It can copy to the clipboard and write an export file when those features are available. `cm:ValidateConfigJson(raw)` returns success, profile and error. `cm:ImportConfigJson(targetName,raw)` can replace the target. Importing the active name also applies the values. `cm:ExportToFile(filename)` and `cm:ImportFromFile(filename)` use storage paths.

```luau
local cm = Window:GetConfigManager()
assert(cm:SaveNow(true))
local ok, raw, info = cm:ExportConfigJson(cm:GetActiveProfile())
assert(ok, info)
assert(cm:ValidateConfigJson(raw))
if not cm:HasConfig("Preview") then assert(cm:ImportConfigJson("Preview", raw)) end
```

## Themes

### Icons

The asset and glyph catalogs are read-only. An existing icon keeps the representation chosen at creation. Updating a glyph changes its text, and updating an image uses a permitted image source. Create a new icon to change representation.

`SubUI.Icons.list()` returns names. `SubUI.Icons.has(name)`, `.get(name)` and `.getGlyph(name)` inspect availability, assets and text fallbacks. `.create(icon, props?)` builds an icon. `Role` is sizing metadata and explicit Size takes precedence. Use `.setColor(instance, color)` and `.setIcon(instance, icon)` with the returned object.

```luau
local icon = SubUI.Icons.create("settings", {Role = "prominent"})
SubUI.Icons.setColor(icon, Color3.fromRGB(210, 210, 210))
icon:Destroy()
```

### Palettes

`SubUI.Themes.list()` lists Original, Obsidian, Graphite, Midnight, Titanium and Porcelain. `SubUI.Themes.get(name)` falls back to Original. `SubUI.Themes.resolve(nameOrTable)` resolves a palette. Apply it with `Window:SetTheme(nameOrTable)` or `:ChangeTheme(nameOrTable)`.

`Window:OpenThemeStudio()` returns a session with Tab, `:GetDraft()`, `:SetToken(key,value)`, `:GenerateHarmony(baseHex,mode)`, `:AuditContrast()`, `:Apply()` and `:Cancel()`. Apply stores the draft. Cancel restores the earlier colors only while the draft still owns the preview. Choosing another theme invalidates that draft. Contrast results are palette estimates (`estimateOnly = true`) and exclude glass compositing, opacity and rendered font size.

```luau
Window:ChangeTheme("Graphite")
local studio = Window:OpenThemeStudio()
assert(studio:SetToken("text", "#EEEEEE"))
studio:AuditContrast()
studio:Cancel()
Window:SetTheme("Original")
```

Use `Style` (a name or table) and `StyleOverrides` (a table) on styled rows to override defaults locally. Both are optional. Use `SubUI:SetGlobalStyle(tokens?)` and `:GetGlobalStyle()` for defaults. `:SetComponentStyle(componentName,overrides?)` and `:GetComponentStyle(componentName)` target a component. `:RegisterStyle(name,styleDef)` and `:GetStyle(name)` manage named styles. See the [component style defaults](src/utility/componentStyle.lua). The library also exposes Components, Utility, Style, ComponentStyle, Icons, Themes, Security and UpdateManager. Use the [module index](docs/API-Index.md) for lower-level declarations and [entry point](src/init.lua) for the actual exports.

## Security

Update feeds supply display data only. Metadata checks validate structure and version syntax. They cannot authenticate the publisher. The 65,536-byte body limit applies after a string transport returns and allocates its response. `game:HttpGet` supplies no final URL, so redirects remain unverified. Structured responses with a final URL undergo an allowlist check. `getStructuredUpdates()` exposes `Loading` and `Error` alongside the last successful releases. A timeout expires the request’s authority to update the UI and cannot abort a blocking host download.

### Secure mode and anti-detection limits

There is no guarantee that a client UI is undetectable. This library does not grant permission to run scripts or protect secrets. Use it only in environments where you are authorized. Role labels and PrivacyMode are presentation settings.

SubUI uses a unified always-on `"Protected"` UI security layer (isolated mount, randomized DOM names, weak-table role registry, zero `SubUI*` attributes, and Studio-only `PlayerGui` fallback). Configure asset policy with `SubUI:SetZeroAsset(boolean?)` or window props `ZeroAsset`, `AllowRobloxAssets`, `SingletonKey`, and `ReexecutionPolicy`.

`SubUI:GetSecurityDiagnostics(window?)`, `Window:GetSecurityDiagnostics()`, `:AuditAssets()`, `:GetResourceCounts()`, `:CollectUIDiagnostics(options?)` and `:ExportIssueBundle(options?)` support troubleshooting. Host capability probes report availability only. A client cannot establish the authenticity of its own host. Callback diagnostics stay local. Review diagnostic output before sharing. The layout inspector reports up to 64 locally visible, zero-size GUI descendants in the main frame, excluding scrolling frames and intentional overlays. Check clipping, overlaps, scroll bounds and detached windows in a client. Issue exports include a `fields` list. If JSON encoding fails, `partial = true` indicates that only the version and two counts were exported.

```luau
local counts = Window:GetResourceCounts()
print(SubUI:IsZeroAsset(), counts.connections)
Window:GetSecurityDiagnostics()
```

## Verification

Run `node bundle.mjs` to test a staged candidate before promotion. `--no-qa` publishes a local unverified candidate. `--check` compares bytes only. An interrupted directory swap recovers from `.subui-previous-dist` on the next build. For a source-only review archive use `git archive --format=zip --output=SubUI-source.zip HEAD src tests docs bundle.mjs module-graph.mjs promote.mjs README.md Documentation.md API.md example.lua testingfeatures.lua testingfeatures_tabs_groups.lua liveupdate.md updates.json`. This excludes Git history, local progress files and generated bundles.

Run `node bundle.mjs --no-qa`, `node tests/check-docs.mjs`, `node tests/run-qa.mjs` and `node bundle.mjs --check`. The examples run in order against the local library with simulated Roblox services and storage. The loader verifies the URL and substitutes that library. It never fetches live code. See [QA results](QA_REPORT.md) for live checks that still need a real client.
