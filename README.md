# SubUI V19.1 (FrameworkV19 Modular)

Modular, code-built Roblox Luau UI library with a borderless monochrome design, 1,835 Lucide icons (plus pure-code Zero-Asset mode), 6 themes (`Original`, `Obsidian`, `Graphite`, `Midnight`, `Titanium`, `Porcelain`), persistent configs, 30–60 FPS adaptive animations, and SecureMode V3.0 (Zero Trust).

- **Complete Documentation:** [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md)
- **Full Showcase:** [example.lua](example.lua)

## Quick Start (GitHub Raw)

```lua
getgenv().SecureMode = true -- Optional: Zero-Asset, randomized names, isolated mount, silent logs
local SubUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"))()

local window = SubUI:CreateWindow({
    name = "UI Framework V19",
    size = UDim2.fromOffset(920, 590),
    toggleKey = Enum.KeyCode.RightShift,
})

local tab = window:CreateTab({ name = "Configuration", icon = "sliders" })

tab:CreateToggle({
    name = "Autofarm",
    flag = "autofarm",
    default = false,
    callback = function(val)
        -- handle value
    end,
})

window:Notify({ title = "SubUI V19", content = "Loaded successfully." })
```

See [example.lua](example.lua) for a full showcase.

## Rebuilding `dist/SubUI.lua`

After editing files inside `src/`, regenerate the single-file bundle:

```bash
node bundle.mjs
```

Before publishing, run `tests/verify-loadstring.luau` in a Roblox client with
`loadstring` available, passing the bundle source to its returned function. It
compiles the bundle, creates and destroys a test window, and checks toggle state
and interrupted theme changes. The PowerShell contract checks do not compile Luau.

## Project Layout

- `src/init.lua`: Entrypoint returning `SubUI` (`CreateWindow`, `Notify`, `SetFlag`, `GetFlag`, `SaveConfig`, `LoadConfig`, `SetStorageAdapter`).
- `src/utility/`: Instance helpers, Signal, Registry, Runtime (`gethui`/`CoreGui`/`PlayerGui`), Storage (`StorageAdapter`), ConfigManager (debounced auto-save, schema v2, profiles), Lifecycle, ThemeBinder, Drag, PositionEngine, MotionEngine, Style, and Lucide Icons (`icons.lua`).
- `src/themes/`: `original.lua`, `obsidian.lua`, `graphite.lua`, `midnight.lua`, `titanium.lua`, `porcelain.lua`, `color.lua`.
- `src/components/`: `window.lua`, `tab.lua`, `group.lua`, `favoritesView.lua`, `paragraph.lua`, `toggle.lua`, `checkbox.lua`, `segmented.lua`, `input.lua`, `display.lua`, `slider.lua`, `dualSlider.lua`, `dropdown.lua`, `colorpicker.lua`, `keybind.lua`, `button.lua`, `popover.lua`, `tooltip.lua`, `notification.lua`.
- `dist/SubUI.lua`: Generated single-file build for `loadstring(game:HttpGet(...))()`.
