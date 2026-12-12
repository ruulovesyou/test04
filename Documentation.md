# SubUI V20.0 Documentation

## V20.0 recovery

[Showcase.lua](dist/Showcase.lua) contains the library and reading desk. [SubUI.lua](dist/SubUI.lua) returns the library alone. Use a reviewed local copy. The upstream branch may still contain an older build.

```lua
local ui = assert(loadstring(readfile("dist/SubUI.lua")))()
local demo = assert(loadstring(readfile("example.lua")))(ui)
```

The example accepts the library as its first argument. The standalone showcase needs no file reads to load its source. Runtime parenting and optional storage depend on client capabilities. Without filesystem support, changes can remain session-only. Live rendering and executor behavior require separate verification.

Use `node bundle.mjs` with Luau and luau-compile available. Set LUAU_BIN and LUAU_COMPILE to select local binaries. `node bundle.mjs --check` verifies canonical LF sources, resolved dependencies, version markers and both generated artifacts. Run `node tests/run-qa.mjs` to regenerate the reports.

### API conventions

Use `tab:CreateToggle({Flag="focus", Title="Focus", Default=false})` for named options. The positional form is `group:AddToggle("focus", "Focus", false)`. Direct tab methods create a group when needed. These are SubUI APIs with Gen2-style conveniences. Use unique flags, `Persist=false` for transient controls, `Lock()` and `Unlock()` for interaction, and `Remove()` to dispose of a row. The full library supports `Destroy()`, and individual windows support `Unload()`.

Ctrl+K focuses search. Type > for registered commands. Drag group headers out and back to change panel ownership. Assign a stable PanelId to persist docking. The window property RolesByUserId maps numeric IDs to Developer, Premium, Tester or Free for display only. Use the settings gear to manage profiles. See [the feature index](Features.md) for additions.

### Legacy reference

Complete reference for booting SubUI V20.0, building windows, tabs, sections, and components, managing flags and configurations, configuring `SecureMode V3.0`, and using live GitHub updates.

---

## Booting the Library

```lua
local SubUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"))()
```

---

## Creating a Window

```lua
local Window = SubUI:CreateWindow({
    Name = "SubUI Hub",
    Subtitle = "V20.0",
    Theme = "Original", -- Original, Obsidian, Graphite, Midnight, Titanium, Porcelain
    Size = UDim2.fromOffset(980, 640),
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

### Window Methods
- `Window:SetTheme(themeName)` — Switch between `"Original"`, `"Obsidian"`, `"Graphite"`, `"Midnight"`, `"Titanium"`, `"Porcelain"`.
- `Window:Notify({ Title, Content, Duration, Icon })` — Display a toast notification.
- `Window:Get(flag)` / `Window:Set(flag, value)` — Read or update a registered flag.
- `Window:On(flag, callback)` — Subscribe to flag changes (`(newVal, oldVal)`).
- `Window:LoadConfiguration()` — Load saved configuration from disk/session.
- `Window:GetSecurityDiagnostics()` — Return a read-only `SecureMode V2` diagnostics snapshot.
- `Window:AuditAssets()` — Audit the UI tree for external asset URIs.
- `Window:Unload()` / `Window:Destroy()` — Cleanly dispose all connections, timers, tweens, and instances.

---

## Creating a Tab

```lua
local MainTab = Window:CreateTab("Main", "zap")
-- Gen2 lowercase table syntax also supported:
-- local MainTab = Window:CreateTab({ name = "Main", icon = "zap" })
```

---

## Creating a Section (Group)

You can create explicit groups or call element builders directly on `MainTab` (which lazily creates a default section):

```lua
local Section = MainTab:CreateGroup("Combat", "crosshair")
```

---

## Components

### Button

```lua
local Btn = Section:CreateButton({
    Flag = "btn_test",
    Title = "Run Action",
    ButtonText = "Execute",
    Callback = function()
        Window:Notify({ Title = "Done", Content = "Button clicked.", Duration = 3 })
    end,
})
```

### Toggle

```lua
local Tog = Section:CreateToggle({
    Flag = "auto_farm",
    Title = "Auto Farm",
    Default = false,
    Callback = function(value)
        print("Auto Farm:", value)
    end,
})
Tog:Set(true)
```

### Checkbox

```lua
local Chk = Section:CreateCheckbox({
    Flag = "esp_boxes",
    Title = "ESP Boxes",
    Default = true,
    Callback = function(value)
        print("ESP:", value)
    end,
})
```

### Slider

```lua
local Sld = Section:CreateSlider({
    Flag = "walk_speed",
    Title = "WalkSpeed",
    Min = 16,
    Max = 100,
    Default = 16,
    Step = 1,
    Unit = " studs/s",
    Callback = function(value)
        print("Speed:", value)
    end,
})
Sld:Set(50)
```

### Dual Slider

```lua
local Dual = Section:CreateDual({
    Flag = "fov_range",
    Title = "Target Range",
    Min = 0,
    Max = 500,
    Default = { 50, 250 },
    Step = 5,
    Callback = function(range)
        print("Min:", range[1], "Max:", range[2])
    end,
})
```

### Dropdown (Single & Multi)

```lua
local Drop = Section:CreateDropdown({
    Flag = "target_part",
    Title = "Target Part",
    Options = { "Head", "Torso", "HumanoidRootPart" },
    Default = "Head",
    Callback = function(selected)
        print("Selected:", selected)
    end,
})
Drop:Refresh({ "Head", "UpperTorso" })

local Multi = Section:CreateMulti({
    Flag = "filters",
    Title = "Filters",
    Options = { "Players", "NPCs", "Chests" },
    Default = { "Players" },
    Callback = function(selectedList)
        print("Count:", #selectedList)
    end,
})
```

### Segmented Control

```lua
local Seg = Section:CreateSegmented({
    Flag = "aim_mode",
    Title = "Aim Mode",
    Options = { "Legit", "Silent", "Rage" },
    Default = "Legit",
    Callback = function(mode)
        print("Mode:", mode)
    end,
})
```

### Input (Textbox)

```lua
local Inp = Section:CreateInput({
    Flag = "target_name",
    Title = "Target Player",
    Placeholder = "Enter username...",
    Default = "",
    Callback = function(text)
        print("Input:", text)
    end,
})
```

### Keybind

```lua
local Bind = Section:CreateKeybind({
    Flag = "fly_key",
    Title = "Fly Keybind",
    Default = Enum.KeyCode.F,
    Callback = function(key)
        print("Pressed:", key)
    end,
})
```

### Color Picker

```lua
local Picker = Section:CreateColorPicker({
    Flag = "esp_color",
    Title = "ESP Color",
    Default = Color3.fromRGB(74, 222, 128),
    Callback = function(color)
        print("Color:", color)
    end,
})
```

### Paragraph, Text, Stat, Progress, Status & Divider

```lua
Section:CreateParagraph({
    Title = "Information",
    Content = "SubUI V20.0 uses a borderless monochrome Obsidian Glass design.",
})

Section:CreateText({ Text = "Plain status line" })

local FpsStat = Section:CreateStat({ Title = "FPS", Value = "60" })
FpsStat:Set("144")

local Prog = Section:CreateProgress({ Title = "Loading", Value = 0.5 })
Prog:Set(1.0)

local Stat = Section:CreateStatus({ Title = "Connection", Default = "Connected" })
Stat:Set("Idle")

Section:CreateDivider()
```

### Console

```lua
local Con = Section:CreateConsole({
    Title = "Runtime Logs",
    MaxLines = 100,
})
Con:Log("Initialized", "info")
Con:Log("Warning example", "warn")
Con:Clear()
```

---

## Notifications

```lua
Window:Notify({
    Title = "SubUI V19",
    Content = "Configuration loaded.",
    Duration = 4,
    Icon = "bell",
})
```

---

## Flags & Configuration

```lua
-- Read / write any flag
local speed = Window:Get("walk_speed")
Window:Set("walk_speed", 32)

-- Listen to changes
Window:On("auto_farm", function(newVal, oldVal)
    print("Changed:", oldVal, "->", newVal)
end)

-- Save / Load active profile
SubUI:SaveConfig()
SubUI:LoadConfig()
```

---

## Security (`SecureMode V3.0`)

```lua
SubUI:SetSecurityProfile("Strict") -- "Standard", "Balanced", "Strict"
local diag = SubUI:GetSecurityDiagnostics()
print(diag.securityVersion, diag.profile, diag.mount.tier, diag.integrity.ok)
```

---

## Live GitHub Updates

SubUI asynchronously fetches [`liveupdate.md`](https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md) on startup as display-only Markdown and populates the **Updates** modal with offline caching.

```lua
local state = SubUI.UpdateManager.getState()
print(state.status, state.remoteVersion, state.lastRefreshedAt)
SubUI.UpdateManager.checkUpdates({ force = true })
```

---

## Destroying the UI

```lua
Window:Unload()
```
