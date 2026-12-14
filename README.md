<div align="center">

# SubUI V20.3

**A modular, borderless monochrome Roblox Luau UI library with a zero-asset mode.**

![Luau](https://img.shields.io/badge/Luau-Strict-1C1C1C?style=flat-square&logo=lua&logoColor=EEEEEE)
![Version](https://img.shields.io/badge/Version-20.3-1C1C1C?style=flat-square)
![Themes](https://img.shields.io/badge/Themes-6_Built--in-1C1C1C?style=flat-square)
![Icons](https://img.shields.io/badge/Lucide_Icons-1,835-1C1C1C?style=flat-square)
![SecureMode](https://img.shields.io/badge/SecureMode-V2_%2F_Zero--Asset-1C1C1C?style=flat-square)

[Component API V2](API.md) · [Documentation](Documentation.md) · [Full showcase](dist/Showcase.lua) · [Dist bundle](dist/SubUI.lua)

</div>

## Quick start

In a permitted environment with HTTP and Luau compilation, load a reviewed build. Replace `main` with a trusted commit ID to pin the version.

```luau
local url = "https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua?v=20.3"
local SubUI = assert(loadstring(game:HttpGet(url)))()
local window = SubUI:CreateWindow({
    Title = "SubUI V20.3",
    Size = UDim2.fromOffset(920, 590),
    ToggleKey = Enum.KeyCode.RightShift,
})
local tab = window:CreateTab({Title = "Configuration", Icon = "sliders"})
local group = tab:CreateGroup({Title = "Preferences", Icon = "zap"})
group:CreateToggle({Title = "Focus mode", Flag = "focus", Default = false,
    Callback = function(value) print("Focus", value) end})
window:LoadConfiguration()
window:Notify({Title = "SubUI V20.3", Content = "Loaded successfully."})
```

[Getting started](Documentation.md#getting-started) · [All elements](Documentation.md#interactive-elements) · [API index](docs/API-Index.md) · [Example](example.lua) · [Release audit](docs/RELEASE_AUDIT.md) · [QA report](QA_REPORT.md)

## Run the example

[Showcase.lua](dist/Showcase.lua) is the self-contained component gallery. [SubUI.lua](dist/SubUI.lua) returns the library alone. To run the example from reviewed local files in an environment that supports file access and Luau compilation, use this block.

```luau
local ui = assert(loadstring(readfile("dist/SubUI.lua")))()
local demo = assert(loadstring(readfile("example.lua")))(ui)
```

The [guide](Documentation.md) covers remote loading, the reopen button, notifications, controls and persistence. Without filesystem support, changes may only last for the session.

## Verify a checkout

With Node, Luau and luau-compile available, run `node bundle.mjs --no-qa`, `node tests/check-docs.mjs --write`, `node tests/run-qa.mjs` and `node bundle.mjs --check`. LUAU_BIN and LUAU_COMPILE can select the local tools. The headless tests cannot certify native rendering, host behavior or device input.

[Feature inventory](Features.md) · [Historical recovery notes](BUG_AUDIT.md) · [Earlier implementation report](SUBUI_V20_IMPLEMENTATION_REPORT.md)
