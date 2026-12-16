-- tests/verify.luau
-- Unit test suite for FrameworkV19 pure modules (Signal, Registry, Themes)

local function assertEq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("Assertion failed: %s (got %s, expected %s)", msg or "", tostring(actual), tostring(expected)), 2)
    end
end

print("[1/3] Testing Signal module...")
local Signal = require("../src/utility/signal")
local sig = Signal.new()
local count = 0
local conn = sig:Connect(function(val)
    count = count + val
end)

sig:Fire(5)
assertEq(count, 5, "Signal:Fire should invoke listener")

conn:Disconnect()
sig:Fire(10)
assertEq(count, 5, "Disconnected signal should not fire")
sig:Destroy()
print("  ✓ Signal tests passed!")

print("[2/5] Testing Themes module...")
local original = require("../src/themes/original")
local obsidian = require("../src/themes/obsidian")
local graphite = require("../src/themes/graphite")
local midnight = require("../src/themes/midnight")
local titanium = require("../src/themes/titanium")
local porcelain = require("../src/themes/porcelain")

assertEq(original.name, "Original", "Original theme should be loaded")
assertEq(original.border ~= nil, true, "V19 border token present")
assertEq(original.sidebar ~= nil, true, "V19 sidebar token present")
assertEq(original.statusActive ~= nil, true, "V19 statusActive token present")
assertEq(original.filledSection ~= nil, true, "V19 filledSection token present")
assertEq(original.overlayTrack ~= nil, true, "V19 overlayTrack token present")
assertEq(original.selectionChip ~= nil, true, "V19 selectionChip token present")
assertEq(original.hairline ~= nil, true, "V19 hairline token present")
assertEq(obsidian.name, "Obsidian", "Obsidian theme should be loaded")
assertEq(obsidian.muted.R >= 0x9A / 255 - 0.002, true, "Obsidian muted >= #9A9A9A")
assertEq(graphite.name, "Graphite", "Graphite theme should be loaded")
assertEq(midnight.name, "Midnight", "Midnight theme should be loaded")
assertEq(titanium.name, "Titanium", "Titanium theme should be loaded")
assertEq(porcelain.name, "Porcelain", "Porcelain theme should be loaded")
assertEq(porcelain.isLight, true, "Porcelain should be light theme")
print("  ✓ All 6 V19 themes passed!")

print("[3/3] Testing Registry module...")
local Registry = require("../src/utility/registry")
local reg = Registry.new()

reg:register({
    flag = "TestToggle",
    type = "toggle",
    default = false,
})
assertEq(reg:get("TestToggle"), false, "Default toggle value")

reg:set("TestToggle", true)
assertEq(reg:get("TestToggle"), true, "Updated toggle value")

reg:register({
    flag = "TestSlider",
    type = "range",
    default = 50,
    min = 0,
    max = 100,
    step = 5,
})
reg:set("TestSlider", 42)
assertEq(reg:get("TestSlider"), 40, "Slider stepping and clamping (42 -> 40)")

local snap = reg:snapshot()
assertEq(snap.TestToggle, true, "Snapshot state")
assertEq(snap.TestSlider, 40, "Snapshot state")

reg:reset("TestToggle")
assertEq(reg:get("TestToggle"), false, "Reset default")

reg:restore(snap)
assertEq(reg:get("TestToggle"), true, "Restore snapshot")

reg:register({ flag = "DualTest", type = "dual", default = { 10, 90 }, min = 0, max = 100, step = 1 })
local dualFires = 0
reg:on("DualTest", function() dualFires += 1 end)
reg:set("DualTest", { 10, 90 })
assertEq(dualFires, 0, "Deep equality suppresses duplicate table signal")
reg:set("DualTest", { 20, 80 })
assertEq(dualFires, 1, "Different table value fires signal once")

reg:register({ flag = "StepZero", type = "range", default = 5, min = 10, max = 2, step = 0 })
assertEq(reg:get("StepZero"), 5, "min>max & step=0 safely clamped without NaN")

reg:destroy()
print("  ✓ Registry tests passed!")

print("[4/5] Testing Icons module...")
local Icons = require("../src/utility/icons")
assertEq(Icons.has("settings"), true, "settings icon exists")
assertEq(Icons.has("zap"), true, "zap icon exists (lucide.dev)")
assertEq(Icons.has("sparkles"), true, "sparkles icon exists (lucide.dev)")
assertEq(Icons.has("home"), true, "home alias resolves")
assertEq(Icons.has("sliders"), true, "sliders alias resolves")
assertEq(Icons.has("ChevronDown"), true, "PascalCase icon normalization")
assertEq(Icons.has("lucide-layout-grid"), true, "lucide- prefix normalization")
assertEq(Icons.get("chevron-down"), Icons.get("ChevronDown"), "kebab and PascalCase resolve identically")
assertEq(Icons.get("rbxassetid://120245531583106"), "rbxassetid://120245531583106", "raw rbxassetid passthrough")
assertEq(Icons.isCustomAsset("rbxassetid://120245531583106"), true, "custom rbxassetid detected")
assertEq(Icons.isCustomAsset("zap"), false, "lucide glyph not marked custom")
assertEq(Icons.get(987654), "rbxassetid://987654", "numeric asset id formatting")
assertEq(Icons.get("non-existent-icon-xyz"), nil, "unknown icon returns nil")
assert(#Icons.list() >= 1700, "Expected 1,700+ Lucide icons")
print(string.format("  ✓ Icons tests passed (%d icons loaded)!", #Icons.list()))

print("[5/5] Testing bundled dist/SubUI.lua...")
local SubUI = require("../dist/SubUI")
    assertEq(SubUI.Version, "20.3", "Bundle version")
assertEq(SubUI.Style ~= nil, true, "Centralized Style constants exported")
assertEq(SubUI.Style.Text.PageTitle, 18, "PageTitle = 18px")
assertEq(SubUI.Style.Text.CardTitle, 14, "CardTitle = 14px")
assertEq(SubUI.Style.Text.Label, 13, "Label = 13px")
assertEq(SubUI.Style.Text.Meta, 11, "Meta = 11px")
assertEq(SubUI.Style.Layout.CompactRowHeight >= 36, true, "Row height floor >= 36px")
assertEq(typeof(SubUI.CreateWindow), "function", "CreateWindow exported")
assertEq(typeof(SubUI.Notify), "function", "Notify exported")
assertEq(typeof(SubUI.Notifier.new), "function", "Notifier.new exported")
assertEq(typeof(SubUI.Scale), "table", "Scale presets exported")
assertEq(typeof(SubUI.SetFlag), "function", "SetFlag exported")
assertEq(typeof(SubUI.GetFlag), "function", "GetFlag exported")
assertEq(typeof(SubUI.SaveConfig), "function", "SaveConfig exported")
assertEq(typeof(SubUI.LoadConfig), "function", "LoadConfig exported")
assertEq(SubUI.Themes.get("Porcelain").isLight, true, "Bundle themes resolved")
assertEq(#SubUI.Themes.list(), 6, "All 6 themes present in bundle")
assertEq(SubUI.Icons.has("zap"), true, "Bundle zap icon resolved")
assertEq(SubUI.Components.Popover ~= nil, true, "Popover component present in bundle")
assertEq(SubUI.Components.Checkbox ~= nil, true, "Checkbox component present in bundle")
assertEq(SubUI.Components.Segmented ~= nil, true, "Segmented component present in bundle")
assertEq(SubUI.Components.Input ~= nil, true, "Input component present in bundle")
assertEq(SubUI.Components.Display ~= nil, true, "Display component present in bundle")
assertEq(SubUI.Components.Tooltip ~= nil, true, "Tooltip component present in bundle")
assertEq(typeof(SubUI.Utility.PositionEngine.compute), "function", "PositionEngine exported")
assertEq(typeof(SubUI.Utility.MotionEngine.open), "function", "MotionEngine exported")
assertEq(typeof(SubUI.Utility.Storage.sanitizeKey), "function", "Storage exported")
assertEq(typeof(SubUI.Utility.ConfigManager.new), "function", "ConfigManager exported")
assertEq(typeof(SubUI.Utility.Lifecycle.new), "function", "Lifecycle exported")
assertEq(typeof(SubUI.SetStorageAdapter), "function", "SetStorageAdapter exported")
assertEq(SubUI.Utility.Storage.sanitizeKey("../bad/path"), "bad_path", "Storage.sanitizeKey strips traversal")
assertEq(SubUI.Utility.Runtime.escapeRichText("<b>hi</b>"), "&lt;b&gt;hi&lt;/b&gt;", "RichText escaping works")
print("  ✓ Bundled dist/SubUI.lua loaded and verified!")

print("\nAll unit tests completed successfully!")
