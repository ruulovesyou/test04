# SubUI V19 — Complete Documentation

**SubUI V19** is a modular, code-built Roblox Luau UI library featuring a borderless monochrome design, 6 built-in themes, 1,835 Lucide icons (with a pure-code Zero-Asset mode), persistent configuration management, 30–60 FPS adaptive animations, and **SecureMode V2**.

---

## 1. Quick Start

Load the self-contained single-file bundle directly from `dist/SubUI.lua`:

```lua
-- Optional: enable SecureMode V2 (Zero-Asset pure-code icons, randomized names, isolated mounting, silent logs)
getgenv().SecureMode = true

local SubUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"))()

local window = SubUI:CreateWindow({
    name = "Example Hub",
    theme = "Original",
    toggleKey = Enum.KeyCode.RightShift,
    configurationSaving = {
        enabled = true,
        folderName = "ExampleHub",
        fileName = "Config",
    },
})

local tab = window:CreateTab({ name = "Home", icon = "house" })

tab:CreateButton({
    name = "Say Hello",
    buttonText = "Run",
    callback = function()
        window:Notify({ title = "Hello", content = "SubUI V19 is working!" })
    end,
})

tab:CreateToggle({
    name = "Auto Sprint",
    flag = "auto_sprint",
    default = false,
    callback = function(value)
        -- handle toggle state
    end,
})
```

### Core Highlights
- **Zero Marketplace Models:** 100% code-built UI (`dist/SubUI.lua`, 50 modules).
- **Borderless Monochrome UI:** Clean spacing and tonal contrast without cluttering borders or visible scrollbars in dropdowns, consoles, or component settings.
- **Auto-Replace on Re-execution:** Running another SubUI script automatically destroys the previous loaded UI transactionally (after the new one mounts cleanly). Pass `AllowMultiple = true` to keep multiple windows open.
- **Dual API Style:** Supports both Rayfield Gen2–style `tab:Create*(props)` and SubUI's two-column `tab:CreateGroup(...)` + `group:Add*(...)` / `group:Create*(props)` APIs, in both `camelCase` and `PascalCase`.

---

## 2. Library Entry (`SubUI`)

| Property / Method | Description |
| :--- | :--- |
| `SubUI.Version` | `"19.0"` |
| `SubUI.ZeroAssetFootprint` | `true` |
| `SubUI.Flags` *(via `window.Flags`)* | Per-window live flag read/write proxy |
| `SubUI:CreateWindow(props)` | Creates and mounts a new window |
| `SubUI:Notify(props)` | Shows a toast notification on the active window |
| `SubUI:SetFlag(flag, val)` / `GetFlag(flag)` | Reads/writes a flag on the active window |
| `SubUI:SaveConfig(filename?)` / `LoadConfig(filename?)` | Saves or loads configuration on the active window |
| `SubUI:SetSecureMode(bool \| profile)` | Sets global SecureMode (`true`, `false`, `"Strict"`, `"Balanced"`, `"Standard"`) |
| `SubUI:SetSecurityProfile(profile)` / `GetSecurityProfile()` | Sets/gets `"Strict"`, `"Balanced"`, or `"Standard"` |
| `SubUI:SetZeroAsset(bool)` / `IsZeroAsset()` | Toggles pure-code Unicode glyph icons globally |
| `SubUI:ProbeSecurityCapabilities(forceRefresh?)` | Returns validated runtime capability report |
| `SubUI:GetSecurityDiagnostics(win?)` | Returns deep-cloned SecureMode V2 diagnostics snapshot |
| `SubUI:SetGlobalStyle(tokens)` / `GetGlobalStyle()` | Sets/gets global component style overrides |
| `SubUI:SetComponentStyle(name, overrides)` | Sets per-component style overrides |
| `SubUI:RegisterStyle(name, styleDef)` | Registers a reusable named style |
| `SubUI:SetStorageAdapter(adapter)` | Injects a custom persistence storage adapter |

---

## 3. Windows (`SubUI:CreateWindow`)

### Properties (`props`)

| Property | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` / `Name` | `string` | `"UI Framework V19"` | Window title |
| `Theme` | `string \| table` | `"Original"` | Built-in theme name or custom palette table |
| `Size` | `UDim2` | `UDim2.fromOffset(980, 640)` | Initial window dimensions (min `380x280`) |
| `Scale` | `number?` | `nil` (auto) | Fixed `UIScale` (`0.5`–`1.5`); `nil` auto-scales to viewport |
| `TextSize` | `number` | `14` | Base text size (`11`–`20`) |
| `ToggleKey` / `Keybind` | `Enum.KeyCode?` | `nil` | Keybind to hide/restore the window |
| `Logo` / `Icon` | `string \| number` | `"layout-grid"` | Lucide icon name or custom asset ID |
| `Plan` | `string` | `"Active"` | Subtitle label in the sidebar profile card |
| `ConfigurationSaving` | `table?` | `nil` | Persistence settings (`Enabled`, `FolderName`, `FileName`) |
| `SecureMode` | `boolean \| string?` | `nil` | `true` (`Balanced`), `"Strict"`, `"Balanced"`, or `"Standard"` |
| `SecurityProfile` | `string?` | `nil` | Explicit profile override |
| `ZeroAsset` | `boolean?` | `false` (`true` in SecureMode) | Forces pure-code Unicode glyph icons |
| `FailClosed` | `boolean?` | `false` (`true` in `Strict`) | Aborts initialization if isolated mount/audit fails |
| `AllowMultiple` | `boolean?` | `false` | Keeps previous SubUI windows alive instead of replacing |
| `InstanceId` | `string?` | `"subui_primary"` | Custom slot key for re-execution replacement |
| `RespawnPersist` | `boolean?` | `true` | Preserves GUI across `CharacterAdded` / `PlayerGui` respawns |

### Window Handle Methods & Fields

| Member | Description |
| :--- | :--- |
| `window.Flags[flag]` | Read or write any registered flag (`window.Flags.my_flag = true`) |
| `window.Unloaded` | `true` after `Destroy()` / `Unload()` completes |
| `window:CreateTab(propsOrTitle, icon?)` | Adds a navigation tab (first tab opens automatically) |
| `window:CreateCategory(propsOrTitle, icon?)` / `CreateSection(...)` | Creates a collapsible sidebar category |
| `window:Navigate(tabOrName)` | Selects a tab by handle, name, or id |
| `window:SetTheme(theme)` / `ChangeTheme(theme)` | Switches theme live with smooth color tweens |
| `window:SetVisible(visible)` / `ToggleHide()` | Shows/hides window (minimizes to draggable `ReopenPill`) |
| `window:SetScale(scale?)` | Updates window `UIScale` (`nil` restores auto-scale) |
| `window:SetDensity("Standard" \| "Compact")` | Switches row density |
| `window:SetCollapsed(collapsed)` | Collapses/expands the sidebar |
| `window:Notify(props)` | Displays a toast notification |
| `window:Confirm(title, text, onConfirm)` | Opens a modal confirmation dialog |
| `window:Get(flag)` / `GetFlag(flag)` | Reads a flag value |
| `window:Set(flag, value)` / `SetFlag(flag, value)` | Writes a flag value and updates UI |
| `window:On(flag, callback)` | Subscribes to flag changes |
| `window:Reset(flag)` | Resets a flag to its default |
| `window:Snapshot()` / `Restore(data)` | Captures/restores all flag values |
| `window:GetSecurityDiagnostics()` | Returns SecureMode V2 diagnostics for this window |
| `window:AuditAssets()` | Audits the window tree for external assets |
| `window:Detach()` | Intentionally unparents GUI without triggering respawn recovery |
| `window:Destroy()` / `Unload()` | Idempotent full teardown of instances, connections, timers, and tweens |

---

## 4. Tabs, Sections & Groups

### Tabs (`window:CreateTab`)
- `tab:Select(noAnimation?)` / `tab:Deselect(noAnimation?)` / `tab:Remove()`
- `tab:CreateSection({ name = "Section", icon = "zap" })` (alias for `tab:CreateGroup`) — sets the active section for subsequent `tab:Create*` calls.
- Direct element creation on `tab` (`tab:CreateButton`, `tab:CreateToggle`, `tab:CreateSlider`, `tab:CreateDropdown`, `tab:CreateInput`, `tab:CreateKeybind`, `tab:CreateColorPicker`, `tab:CreateCheckbox`, `tab:CreateSegmented`, `tab:CreateNested`, `tab:CreateProgress`, `tab:CreateStatus`, `tab:CreateStat`, `tab:CreateConsole`, `tab:CreateParagraph`, `tab:CreateText`, `tab:CreateDivider`, `tab:CreateMulti`, `tab:CreateDual`) lazily creates a default group if no section is active.

### Groups (`tab:CreateGroup`)
- Two-column responsive layout (automatically collapses to single column on narrow viewports).
- Supports `Column = "Left" | "Right"`, `Folded` toggle via header click, and both `Create*(props)` and positional `Add*(flag, label, ...)` constructors.

---

## 5. Elements Reference

Every interactive row uses the shared **Favorite Star (fixed left) → Element Name → Settings Gear → Primary Control** layout.

### Interactive Controls
- **Button (`CreateButton` / `AddButton`):** `Title`/`Name`, `ButtonText`, `Callback`, `Destructive`, `Confirm`, `Disabled`, `Settings`. Methods: `SetText`, `SetLoading`, `SetDisabled`, `Fire`.
- **Toggle (`CreateToggle` / `AddToggle`):** `Flag`, `Title`, `Default`, `Callback`, `Description`, `StatusDot`, `Settings`. Methods: `Set(val)`, `Get()`.
- **Checkbox (`CreateCheckbox` / `AddCheckbox`):** `Flag`, `Title`, `Default`, `Callback`, `Settings`. Methods: `Set(val)`, `Get()`.
- **Slider (`CreateSlider` / `AddSlider`):** `Flag`, `Title`, `Min`, `Max`, `Step`, `Default`, `Unit`, `Precision`, `Callback`, `Settings`. Methods: `Set(val)`, `Get()`.
- **Dual Slider (`CreateDual` / `AddDual`):** `Flag`, `Title`, `Min`, `Max`, `Step`, `Default = { a, b }`, `Callback`. Methods: `Set({ a, b })`, `Get()`.
- **Dropdown (`CreateDropdown` / `CreateMulti` / `AddDropdown` / `AddMulti`):** `Flag`, `Title`, `Options`, `Default`, `Multi`, `Callback`, `Settings`. Automatically displays search on **4+ options** and uses an invisible scrollbar. Methods: `Set(val)`, `Get()`, `Refresh(newOptions)`.
- **Input (`CreateInput` / `AddInput` / `AddNumber` / `AddStepper`):** `Flag`, `Title`, `Mode = "text"|"number"|"stepper"`, `Placeholder`, `Default`, `Sensitive`/`Password`, `Min`, `Max`, `Step`, `Callback`. Methods: `Set(val)`, `Get()`.
- **Keybind (`CreateKeybind` / `AddKeybind`):** `Flag`, `Title`, `Default`, `Mode = "Toggle"|"Hold"|"Always"`, `Callback`. Methods: `Set(val)`, `Get()`.
- **Color Picker (`CreateColorPicker` / `AddColor`):** `Flag`, `Title`, `Default` (`Color3` or hex string), `Callback`, `OnAlphaChanged`. Methods: `Set(color)`, `Get()`.
- **Segmented (`CreateSegmented` / `AddSegment`) & Nested (`CreateNested`):** Inline pill switcher or nested sub-tab container.

### Display & Utility Elements
- **Stat (`CreateStat`):** Read-only metric row (`Title`, `Value`, `Unit`, `Format`, `Delta`, `Icon`). Methods: `Set(value, delta?)`, `Get()`, `.value`.
- **Progress (`CreateProgress` / `AddProgress`):** `Range = { min, max }` (or `Min`/`Max`), `Value`/`Default`, `Steps` (`>= 2` segmented stage track), `Indeterminate`, `Text`, `Format`, `ShowReadout`. Methods: `Set(val)`, `Get()`, `SetRange(min, max)`, `SetText(txt?)`, `SetIndeterminate(bool)`.
- **Status (`CreateStatus` / `AddStatus`):** Live status pill with indicator dot. Methods: `Set(text, active?)`, `Get()`.
- **Console (`CreateConsole`):** Fixed-height scrolling monospaced output (`Text`/`Code`, `Height` min `48`, `Follow`, `Timestamps`, `MaxLines` default `200`). Methods: `Set(text)`, `Append(text, level?)`, `Info(text)`, `Log(text)`, `Warn(text)`, `Error(text)`, `Success(text)`, `Clear()`, `Get()`, `Copy()`, `SetHeight(px)`, `SetMaxLines(n)`.
- **Paragraph / Text (`CreateParagraph` / `CreateText` / `AddParagraph`):** Expandable RichText block with optional icon and badge.
- **Divider (`CreateDivider`):** Clean spacer (`Height`) with optional subtle tonal rule (`Rule = true`).

### Shared Handle Methods (All Elements)
- **Locking:** `elem:Lock(reason?)`, `elem:Unlock()`, `elem.Locked` (blocks user input while allowing programmatic `Set()`).
- **Reordering:** `elem:MoveTo(index)`, `elem:MoveToTop()`, `elem:MoveToBottom()`, `elem:MoveUp()`, `elem:MoveDown()`.

---

## 6. Themes & Icons

- **6 Built-in Themes:** `"Original"` (Obsidian Glass), `"Obsidian"`, `"Graphite"`, `"Midnight"`, `"Titanium"`, `"Porcelain"` (light theme).
- **Icons (`src/utility/icons.lua`):** 1,835 Lucide icon names (kebab-case or PascalCase, e.g. `"zap"`, `"ChevronDown"`, `"house"`), plus raw `rbxassetid://` / `rbxthumb://` / numeric IDs when not in `ZeroAsset` mode.

---

## 7. Configuration Saving

```lua
local window = SubUI:CreateWindow({
    Title = "My Hub",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "MyHub",
        FileName = "MainConfig",
    },
})
```
- Automatic debounced saving on control changes, `.bak.json` fallback recovery if primary JSON is corrupted, multi-profile management + autoload in the UI Settings modal (`Configs` tab), and fallback to in-memory session storage when filesystem APIs are unavailable.

---

## 8. SecureMode V2 & Adaptive FPS

### Compatibility Profiles

| Feature | `Standard` | `Balanced` (`SecureMode = true`) | `Strict` (`SecureMode = "Strict"`) |
| :--- | :--- | :--- | :--- |
| **Zero-Asset Icons** | Opt-in (`ZeroAsset = true`) | Enabled (Unicode glyphs + 3-layer block) | Enforced (blocks `ForceAsset`, fails closed on violation) |
| **Name Randomization** | Off | On | On |
| **Attribute Isolation** | Legacy attributes | Weak Lua tables (0 `SubUI*` attributes) | Weak Lua tables (0 `SubUI*` attributes) |
| **Mount Order** | Studio → `gethui` → `CoreGui` → `PlayerGui` | `gethui` → Protected `RobloxGui` → `CoreGui` → `PlayerGui` (degraded) | `gethui` → Protected `RobloxGui` → `CoreGui` (refuses `PlayerGui`) |
| **Fail-Closed Gate** | Off | Off | On |
| **Silent Internal Logs** | Off | On | On |
| **Re-execution Policy** | Replace (opt-out `AllowMultiple`) | Replace | Replace |

> **Scope Note:** SecureMode V2 eliminates external asset requests, instance name/attribute fingerprinting, and routine `LogService` warnings, and validates runtime APIs dynamically. However, if `Balanced`/`Standard` falls back to `PlayerGui`, game `LocalScript`s can still inspect `PlayerGui` descendants.

### 30–60 FPS Adaptive Animations
`runtime.lua` tracks frame time via a passive `RenderStepped` EMA (`60 FPS → 1.0x`, `45 FPS → 0.825x`, `30 FPS → 0.65x`, `0.05s` minimum floor) with zero allocation at 60 FPS:
- `SubUI.Utility.Runtime.setAdaptiveFPS(enabled)`
- `SubUI.Utility.Runtime.getFPS()`
- `SubUI.Utility.Runtime.getAnimationTimeScale()`
