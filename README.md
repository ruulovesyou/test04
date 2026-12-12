# SubUI V20.0

A client-side Luau interface library with movable windows, searchable controls, themes and saved profiles.

[API reference](Documentation.md) · [Feature index](Features.md) · [Bug audit](BUG_AUDIT.md) · [QA results](QA_REPORT.md)

## V20.0 recovery

[Showcase.lua](dist/Showcase.lua) contains the library and reading desk. [SubUI.lua](dist/SubUI.lua) returns the library alone. Use a reviewed local copy. The upstream branch may still contain an older build.

```lua
local ui = assert(loadstring(readfile("dist/SubUI.lua")))()
local demo = assert(loadstring(readfile("example.lua")))(ui)
```

The example accepts the library as its first argument. The standalone showcase needs no file reads to load its source. Runtime parenting and optional storage depend on client capabilities. Without filesystem support, changes can remain session-only. Live rendering and executor behavior require separate verification.

Use `node bundle.mjs` with Luau and luau-compile available. Set LUAU_BIN and LUAU_COMPILE to select local binaries. `node bundle.mjs --check` verifies canonical LF sources, resolved dependencies, version markers and both generated artifacts. Run `node tests/run-qa.mjs` to regenerate the reports.

## Basic usage

```lua
local window = ui:CreateWindow({Name = "Reader", Theme = "Original"})
local tab = window:CreateTab("Today")
tab:CreateToggle({Title = "Focus mode", Flag = "focus", Default = false})
```
