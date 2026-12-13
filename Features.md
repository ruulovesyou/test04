# Why SubUI V20.0?

SubUI V20.0 is an executor-first, retained-mode Luau UI library for Roblox. You describe windows, tabs, groups, and controls once; the library owns the retained UI tree, event connections, lifecycle scopes, state synchronization, and cleanup.

- **Executor-first architecture:** the library mounts through validated GUI containers and keeps legacy positional APIs alongside the Gen2 table API.
- **Zero-asset and SecureMode V3.0:** capability negotiation, profile-based mounting, external-asset auditing, attribute isolation, and pure-code glyph fallbacks are built into the security layer.
- **Six monochrome/light themes:** Original, Obsidian, Graphite, Midnight, Titanium, and Porcelain share one theme-binding system.
- **Smooth interaction:** scale-aware dragging, resizing, hover feedback, tweens, touch handling, and virtual focus keep interactions consistent across supported input modes.
- **No idle polling loops:** work is scoped to events, lifecycle timers, and active interaction; components do not need permanent per-frame polling to remain synchronized.

## What We Offer

### 1. Core UI and Six Built-In Themes

Build windows with categories, tabs, groups, two-column reflow, density controls, explicit or automatic scale, and configurable security profiles. Switch themes at runtime with `Window:SetTheme(themeNameOrTable)` or use `Window:ChangeTheme(themeNameOrTable)` through the Gen2 surface.

The built-in themes are:

- Original
- Obsidian
- Graphite
- Midnight
- Titanium
- Porcelain

Theme Studio edits a draft palette without mutating the built-in theme tables. `Window:OpenThemeStudio()` exposes `GetDraft()`, `SetToken(token, color)`, `GenerateHarmony(baseHex, mode)`, `AuditContrast()`, `Apply()`, and `Cancel()`. Harmony generation supports palette relationships such as complementary, analogous, and triadic; the contrast auditor reports WCAG-style contrast findings.

### 2. Complete Component Library

SubUI includes the original controls and their Gen2 table forms: Button, Toggle, Checkbox, Segmented, Input, Slider, Dual Slider, Dropdown, Multi-select, Color Picker, Keybind, Paragraph/Text, Progress, Status, Stat, Console, Divider, and Nested sections.

V20 adds:

- **RadioGroup** and **CheckboxGroup** for single- and multi-selection.
- **Priority Dropdown** (`CreateDropdown({ Priority = true, ... })`) for ordered multi-selection with drag-to-reorder.
- **Autocomplete** with local suggestions, result limits, and stale-query cancellation.
- **ImageViewer** with constrained asset validation, zoom bounds, and zero-asset placeholders.
- **Split Action Button** through `SecondaryActions`, including danger, disabled, and confirmation metadata.
- **Unit-aware inputs and sliders** through `Units` and `DefaultUnit`, with canonical numeric values.
- **Scrubbable numeric inputs** through `Scrubbable` and `ScrubSensitivity`.
- **Pinnable tooltips** and contextual onboarding tours through `Window:StartTour(steps, opts?)`.
- **Actionable toast notifications** through `Window:Notify({ Actions = { { Title, Callback } } })`, with up to three actions and one-shot dismissal.

Legacy positional shorthands remain available through `Group:Add*` and container proxies. V20 shorthands include `AddRadio`, `AddCheckboxGroup`, `AddAutocomplete`, and `AddImageViewer`.

### 3. Layout and Workspace

- **HStack/VStack containers:** `Group:CreateContainer({ Direction, Gap, Align, Overflow, Wrap, MinSize, MaxSize, AspectRatio })` uses a native `UIListLayout` and tolerates clients without `UIListLayout.Wraps`.
- **Grid layout:** `Group:CreateGrid({ MinCellWidth, MaxColumns, CellHeight, Gap, Overflow })` reflows cells as the available width changes.
- **Responsive breakpoint behavior:** tabs automatically reflow between one and two columns; the internal breakpoint evaluator uses ordered thresholds with hysteresis.
- **Detachable and dockable panels:** `Group:Detach(opts?)`, `panel:Reattach()`, and `Window:DockPanel(panelOrId, edge, sizePx?)` support floating and edge-docked group panels.
- **Favorites:** controls can be pinned into a synchronized Favorites workspace; clones continue to reflect registry values.
- **Ctrl+K Search:** the object-pooled search portal finds registered controls and focuses the selected result.
- **Live GitHub updates:** the update manager reads display-only `liveupdate.md` release notes with cached state and an explicit refresh operation.

### 4. State, Persistence, and Reliability

- **Atomic transactions:** `Window:Transaction(fn)` stages `tx:Set(flag, value)` and `tx:Reset(flag)` and commits valid changes together.
- **Reactive state:** `Window:Subscribe(flags, fn)` reports changed flags once per transaction; `Window:Computed(deps, computeFn)` exposes derived `Get`, `OnChanged`, and `Destroy` handles.
- **Scoped reset:** `Group:ResetControls({ IncludeNested, Confirm, ConfirmText })` resets owned resettable controls and returns the reset count.
- **Schema v2 configurations:** profiles, active profile, autoload state, workspace state, custom theme data, and docking preferences are validated and migrated within schema version 2.
- **Backup recovery:** configuration writes preserve a valid backup and recover from corrupt or unavailable primary data through the storage and security layers.
- **Error boundaries:** registered custom components mount behind an error boundary with redacted reporting and a single automatic recovery attempt.
- **Lazy mounting:** custom components can opt into lazy mounting, while view scopes and cleanup remain lifecycle-owned.

### 5. Input, Accessibility, and DevTooling

- **Input modality:** `Window:GetInputModality()` reports `MouseKeyboard`, `Touch`, or `Gamepad`; `OnInputModalityChanged(fn)` observes changes.
- **Virtual focus navigator:** keyboard and gamepad navigation use virtual focus, a shared `SubUIFocusRing`, and input sinking through ContextActionService with a UserInputService fallback.
- **Component SDK:** `SubUI:RegisterComponent(desc)` registers local descriptors; `Group:CreateCustom(kind, props?)` mounts them with window, group, theme, registry, scope, and focus context.
- **Layout Inspector:** `Window:CollectUIDiagnostics({ Layout = true })` finds visible zero-size GUI objects and reports redacted names.
- **Contrast diagnostics:** the same on-demand report can include theme contrast issues and uncertain results.
- **Redacted issue bundle:** `Window:ExportIssueBundle({ PreviewOnly, Filename })` produces a local bundle containing diagnostic counts, redacted issue records, resources, and security profile data.
- **SecureMode V3.0:** security profiles are Standard, Balanced, and Strict, with validated mounting, zero-asset enforcement, capability probing, bounded failures, and no hidden-property access or anti-cheat bypasses.

## V20.0 in one setup

~~~lua
local SubUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"
))()

local Window = SubUI:CreateWindow({
    Name = "V20 Showcase",
    Theme = "Obsidian",
    SecurityProfile = "Balanced",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "SubUI",
        FileName = "showcase",
    },
})

local Category = Window:CreateCategory("Workspace", "layout-grid")
local Tab = Category:CreateTab("Controls")
local Group = Tab:CreateGroup("Examples")
Group:CreateRadioGroup({
    Flag = "mode",
    Title = "Mode",
    Options = { "Safe", "Fast", "Custom" },
    Default = "Safe",
})

local panel = Group:Detach({ Title = "Detached Examples" })
if panel then
    Window:DockPanel(panel, "Right", 280)
end
~~~
