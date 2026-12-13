<div align="center">

# SubUI V19.1

**Borderless monochrome Roblox Luau UI library — modular, zero-asset capable, and built for real-time workflows.**

![Luau](https://img.shields.io/badge/Luau-Strict-1C1C1C?style=flat-square&logo=lua&logoColor=EEEEEE)
![Version](https://img.shields.io/badge/Version-19.1-1C1C1C?style=flat-square)
![Themes](https://img.shields.io/badge/Themes-6_Built--in-1C1C1C?style=flat-square)
![Icons](https://img.shields.io/badge/Lucide_Icons-1,835-1C1C1C?style=flat-square)
![SecureMode](https://img.shields.io/badge/SecureMode-V2_%2F_Zero--Asset-1C1C1C?style=flat-square)

[Documentation](docs/DOCUMENTATION.md) · [Full Showcase](example.lua) · [Dist Bundle](dist/SubUI.lua)

</div>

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
