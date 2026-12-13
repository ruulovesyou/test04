# SubUI V19.1

Modular, code-built Roblox Luau UI library with a borderless monochrome interface, 1,835 Lucide icons, Zero-Asset mode, 6 built-in themes, persistent config profiles, and SecureMode (`Standard` / `Balanced` / `Strict`).

- **Documentation:** [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md)
- **Full Showcase:** [example.lua](example.lua)

---

## Quick Start

```lua
getgenv().SecureMode = true -- Optional: Zero-Asset, randomized names, isolated mount, silent logs
local SubUI = loadstring(game:HttpGet("[https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua](https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua)"))()

local window = SubUI:CreateWindow({
    Title = "SubUI V19",
    Size = UDim2.fromOffset(920, 590),
    ToggleKey = Enum.KeyCode.RightShift,
})

local tab = window:CreateTab({ Title = "Configuration", Icon = "sliders" })
local group = tab:CreateGroup({ Title = "Automation", Icon = "zap" })

group:CreateToggle({
    Title = "Autofarm",
    Flag = "autofarm",
    Default = false,
    Callback = function(val)
        -- handle state change
    end,
})

window:Notify({ Title = "SubUI V19", Content = "Loaded successfully." })
