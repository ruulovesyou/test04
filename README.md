# SubUI (FrameworkV18 Modular)

Modular Roblox UI library structured like Rayfield Gen2, with 818 verified Lucide icons, 4 themes (`Original`, `Obsidian`, `Midnight`, `Porcelain`), and a single-file bundler for GitHub `loadstring` distribution.

## Quick Start (GitHub Raw)

```lua
local SubUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test_subject03/main/dist/SubUI.lua"))()

local Window = SubUI:CreateWindow({
    Title = "UI Framework V18",
    Size = UDim2.fromOffset(920, 590),
    ToggleKey = Enum.KeyCode.RightShift,
})

local Tab = Window:CreateTab("Configuration", "sliders")
local Group = Tab:CreateGroup("Configuration")

Group:AddToggle("autofarm", "Autofarm", false, function(val)
    print("Autofarm:", val)
end)

SubUI:Notify("UI Framework V18 loaded successfully.")
```

See [example.lua](example.lua) for a full showcase.

## Rebuilding `dist/SubUI.lua`

After editing files inside `src/`, regenerate the single-file bundle:

```bash
node bundle.mjs
```

## Project Layout

- `src/init.lua`: Entrypoint returning `SubUI` (`CreateWindow`, `Notify`, `SetFlag`, `GetFlag`, `SaveConfig`, `LoadConfig`).
- `src/utility/`: Instance helpers, Signal, Registry, Runtime (`gethui`/`CoreGui`/`PlayerGui` fallback), ThemeBinder, Drag, and Lucide Icons (`icons.lua`).
- `src/themes/`: `original.lua`, `obsidian.lua`, `midnight.lua`, `porcelain.lua`.
- `src/components/`: `window.lua`, `tab.lua`, `group.lua`, `paragraph.lua`, `toggle.lua`, `slider.lua`, `dualSlider.lua`, `dropdown.lua`, `colorpicker.lua`, `keybind.lua`, `button.lua`, `notification.lua`.
- `dist/SubUI.lua`: Generated single-file build for `loadstring(game:HttpGet(...))()`.
