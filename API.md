# SubUI Component API V2

This reference describes SubUI V20.3 with the unified Component API V2 and always-on UI-only anti-detection protection.

## Getting started

```luau
local URL = "https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"
local SubUI = assert(loadstring(game:HttpGet(URL .. "?t=" .. os.time())))()

local Window = SubUI:CreateWindow({
    Name = "SubUI",
    Logo = "SubUI/logo.png", -- or Lucide name; use AllowRobloxAssets = true for built-in rbxassetid:// icons
    Theme = "Original",
    ToggleKey = Enum.KeyCode.RightShift,
})

local Tab = Window:CreateTab({ Title = "General", Icon = "settings" })
local Section = Tab:CreateSection({ Title = "Controls", Column = "Left" })
local Toggle = Section:CreateToggle({
    Flag = "feature_enabled",
    Title = "Enable feature",
    Default = false,
    Callback = function(Value, OldValue)
        print(OldValue, Value)
    end,
})
```

## Unified UI Security (Always On)

Every window runs in a single `"Protected"` mode focused strictly on hardening the UI footprint (never hooking game metamethods or interfering with user scripts):

- **Isolated mounting & `cloneref`:** Wraps Roblox services with `cloneref`, avoids probe `Folder`s, and mounts in order `gethui()` -> `CoreGui.RobloxGui` (`protect_gui`) -> `CoreGui` (`protect_gui`). `PlayerGui` fallback is permitted **only in Roblox Studio** (`failClosed = true` in live games).
- **100% DOM randomization & attribute isolation:** Every created `Instance.Name` is randomized; internal role lookups use weak-keyed Lua tables; zero `SubUI*` attributes are written to Instances; `ContextActionService` action names are randomized; `LogService` library warnings are muted; host keys (`__s_reg_v2_9f4c`, `__s_sg_v2_4a8e`) are opaque.
- **`ZeroAsset` by default + `getcustomasset()`:** Blocks `rbxassetid://`, `rbxthumb://`, and `http(s)://` URLs (including `Players:GetUserThumbnailAsync`) via a 3-layer guard. Automatically resolves local paths (`"SubUI/logo.png"`), `getcustomasset(...)` URIs, and `SubUI/icons/<name>.png` for Lucide names (falling back to Unicode glyphs if no local PNG exists).
- **Built-in Lucide `rbxassetid://` opt-in:** Pass `AllowRobloxAssets = true` in `CreateWindow` if you want all 1,835 built-in Lucide `rbxassetid://` icons rendered without local PNGs.
- **Diagnostics:** `Window:GetSecurityDiagnostics()`, `Window:AuditAssets()`, `SubUI:ProbeSecurityCapabilities()`.

## Ownership and navigation

- **Window:** `Name` or `Title`, `Logo` (local path, `getcustomasset` URI, or Lucide name), `Theme` (`Original`, `Obsidian`, `Graphite`, `Midnight`, `Titanium`, `Porcelain`), `Size` (`UDim2`), `Scale` (`number`), `ToggleKey` (`KeyCode`), `Animations` (`boolean`, `true`), `AllowRobloxAssets` (`boolean`, `false`), `ReexecutionPolicy` (`"replace" | "allow"`), `RespawnPersist` (`boolean`, `true`).
- **Categories & Tabs:** `Window:CreateCategory(name, icon?)` groups sub-tabs. `CreateTab({ Title, Icon, Id, Layout })` on a category or window creates a page (`Layout = "Legacy" | "Nested"`). `Window:Navigate(tabOrName)`, `Tab:Select()`, `Tab:Detach()`, `Tab:Remove()`.
- **Sections & Containers:** `Tab:CreateSection({ Title, Icon, Column, Folded, PanelId })` creates a panel (`Column = "Left" | "Right" | "Auto" | "Full"`). Direct `Create*` calls on a `Tab` target the active section (or auto-create one). Sections, `CreateContainer` proxies, and `Nested:GetTab(name)` expose the same V2 factories.
- **Window State:** `Window:GetFlag(flag)`, `SetFlag(flag, value, silent?)`, `Reset(flag)`, `Snapshot()`, `Restore(values)`, `Transaction(fn)`, `Subscribe(flags, fn)`, `LoadConfiguration()`, `GetConfigManager()`, `OpenSettings(page?)`, `OpenThemeStudio()`, `OpenUpdates()`, `OpenCommandPalette()`.

## Property contract

Pass one PascalCase table. Stateful controls (`Toggle`, `Checkbox`, `Slider`, `Dropdown`, `Selection`, `Input`, `Keybind`, `ColorPicker`, `TagInput`) always require a manual non-empty `Flag` (`*` is reserved).

| Property | Type and default | Meaning |
|---|---|---|
| `Flag` | nonempty string | Stable unique identity within a window |
| `Title` | string | Row or section label |
| `Description` | string, optional | Supporting text in description slot or tooltip |
| `Icon` | string or number, optional | Lucide name, local path, or `getcustomasset` URI |
| `Mode` | string, first mode below | Selects renderer variant at creation |
| `Default` | per factory | Initial value and target for `Reset()` |
| `Callback` | function, optional | Primary interaction or value-change callback |
| `Visible` / `Disabled` | boolean, `true` / `false` | Local visibility and interactivity |
| `Tooltip` | string, optional | Hover/click tooltip |
| `Persist` | boolean | Config persistence (defaults off for `Text` inputs and display controls) |
| `LayoutOrder` | integer | Explicit layout order |
| `Style` / `StyleOverrides` | table or string / table | Component style tokens |
| `Settings` / `Depends` | table | Accessory settings or conditional visibility |

## Canonical V2 Component Factories

| Factory | Modes | Properties and value format |
|---|---|---|
| `CreateButton` | `Standard`, `Split` | `ButtonText` (`"Run"`), `Callback()`, optional `Confirm`, `Destructive`, `InlineConfirm`. `Split` requires `SecondaryActions = { { Title, Icon?, Callback, Disabled?, Danger?, Confirm? } }`. |
| `CreateToggle` | `Standard` | Boolean `Default` (`false`). |
| `CreateCheckbox` | `Single`, `Group` | `Single`: boolean `false`. `Group`: `Options` list (strings or `{ Id, Title }`), `Default` list `{}` (`Chips = true` renders filter chips). |
| `CreateSlider` | `Single`, `Range` | `Min` (`0`), `Max` (`100`), `Step` (`1`), `Unit`, `Precision`. `Range` takes and returns `{ minVal, maxVal }`. |
| `CreateDropdown` | `Single`, `Multi`, `Priority` | `Options` string list, `Search` (`boolean`), `Placeholder`. `Single` returns string; `Multi` and `Priority` return ordered string lists. |
| `CreateSelection` | `Radio`, `Segmented`, `PriorityList` | `Radio` supports `AllowNone = true`. `Segmented` takes string options. `PriorityList` renders reorderable rows inline. |
| `CreateInput` | `Text`, `Number`, `Stepper`, `Autocomplete` | `Text`: `Default ""`, `Placeholder`, `Multiline`, `Sensitive`, `Password`. `Number`/`Stepper`: `Min`, `Max`, `Step`, `Validate(v)`. `Autocomplete`: `Suggestions` (list or function), `MaxResults`. |
| `CreateKeybind` | `Standard` | `Default` key name, `KeyCode`, or `{ key = "K", mode = "Press" }` (`Press`, `Hold`, `Toggle`). `OnActivated` fires on press. |
| `CreateColorPicker` | `Color` | `Default` (`Color3` or `"#RRGGBB"`), `Alpha` (`0..1`, default `1`), `OnAlphaChanged(a)`. `Get()` returns `Color3`. |
| `CreateTagInput` | `Standard` | `Default` string list `{}`, `MaxTags` (`24`), `Placeholder`. |
| `CreateParagraph` | `Paragraph`, `Text` | `Title`, `Text`, optional `Badge`. |
| `CreateProgress` | `Determinate`, `Indeterminate` | `Min` (`0`), `Max` (`100`), `Default`, `ShowReadout`, `Text`, `Format(v, min, max)`. |
| `CreateStatus` | `Standard` | `Default` / `Text` (`"Idle"`), `Active` (`boolean`). `Set(text, active?)`. |
| `CreateStat` | `Standard` | `Value` / `Default` (`0`), `Unit`, `Delta`, `Format(v)`. `Set(value, delta?)`. |
| `CreateConsole` | `Standard` | `Text`, `Height` (`120`), `MaxLines` (`200`), `Follow`, `Timestamps`. |
| `CreateImageViewer` | `Standard` | `Asset` (local path, `getcustomasset` URI, or `rbxassetid://` when `AllowRobloxAssets = true`), `Height` (`160`), `MinZoom`, `MaxZoom`, `Callback(zoom)`. |
| `CreateDivider` | `Standard` | Decorative divider rule. |
| `CreateContainer` | `Vertical`, `Horizontal`, `Grid` | `Gap` (`6`), `Overflow` (`"Clip" | "Scroll"`), `Align`. `Grid`: `MinCellWidth`, `MaxColumns`, `CellHeight`. |
| `CreateNested` | `Tabs` | `Tabs` list of unique names (default `{"General", "Advanced"}`). |
| `CreateSection` | `Standard` | `Title`, `Folded`, `Icon`, `Column`, `PanelId`. |

Additional review/navigation tools on `Section` and `Tab`: `CreateHotbar`, `CreateBreadcrumbs`, `CreateBadge`, `CreateLivePreview`, `CreateDiffViewer`, `CreateHistoryPanel`, `CreateSnapshotCompare`, `CreateNote`, and `CreateCustom`.

## Handles, Updates & Events

- **Common handle methods:** `GetProperties()`, `GetFlag()`, `GetType()`, `GetMode()`, `Update(patch)`, `Show()`, `Hide()`, `IsVisible()`, `Enable()`, `Disable()`, `IsDisabled()`, `MoveTo(i)`, `MoveUp()`, `MoveDown()`, `MoveToTop()`, `MoveToBottom()`, `Lock(reason?)`, `Unlock()`, `Destroy()`, `Remove()`.
- **Value handle methods:** `Get()`, `Set(value)`, `Reset()`.
- **Variant methods:** `Button:Click() / SetText() / SetLoading()`, `Dropdown:SetOptions() / GetOptions() / Clear() / Open() / Close() / SelectAll() / Reorder()`, `Slider:SetRange() / SetStep()`, `Input:Focus() / Blur() / Clear() / SetError() / GetSuggestions() / SetSuggestions()`, `ColorPicker:SetAlpha() / GetAlpha() / GetHex()`, `Progress:SetRange() / SetText() / SetIndeterminate()`, `Paragraph:SetTitle() / SetText() / SetBadge() / SetExpanded()`, `Console:Append() / Log() / Info() / Warn() / Error() / Success() / Clear() / Copy() / SetMaxLines() / SetHeight()`, `ImageViewer:SetImage() / SetZoom() / GetZoom() / IsPlaceholder()`, `Section/Container:GetChildren() / Clear() / SetFolded()`, `Section:ResetControls() / GetColumn() / SetColumn() / Detach()`, `Nested:GetTab() / SelectTab()`, `TagInput:RemoveTag()`.
- **Events (`Control:On(event, fn)` or `On<Event>(fn)`):** `Changed`, `Clicked`, `Submitted`, `Opened`, `Closed`, `Reordered`, `VisibilityChanged`, `DisabledChanged`, `Updated`, `Destroyed`.
- **Clearing optional fields:** Pass `SubUI.ClearProperty` in `Update({ Tooltip = SubUI.ClearProperty })`.

## Notifications

```luau
local Notice = Window:Notify({
    Type = "Info", -- Info | Success | Warning | Error | Loading
    Title = "Preferences",
    Content = "Show settings?",
    Duration = 3.5,
    Closable = true,
    Actions = {
        { Title = "Open", Primary = true, Callback = function() Window:OpenSettings() end },
    },
    OnDismiss = function(Reason) print(Reason) end,
})
```

Notice handles expose `Update(props)`, `IsActive()`, `Dismiss()`, and `Complete()`.
