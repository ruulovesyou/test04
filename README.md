# SubUI (FrameworkV19 Modular)

Modular Roblox UI library structured like Rayfield Gen2, with 1,835 verified Lucide icons, 6 themes (`Original`, `Obsidian`, `Graphite`, `Midnight`, `Titanium`, `Porcelain`), and a single-file bundler for GitHub `loadstring` distribution.

## Quick Start (GitHub Raw)

```lua
local source = game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua")
local chunk, compileError = loadstring(source, "@SubUI")
assert(chunk, compileError)
local SubUI = chunk()

local Window = SubUI:CreateWindow({
    Title = "UI Framework V19",
    Size = UDim2.fromOffset(920, 590),
    ToggleKey = Enum.KeyCode.RightShift,
})

local Tab = Window:CreateTab("Configuration", "sliders")
local Group = Tab:CreateGroup("Configuration")

Group:AddToggle("autofarm", "Autofarm", false, function(val)
    print("Autofarm:", val)
end)

SubUI:Notify("UI Framework V19 loaded successfully.")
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
