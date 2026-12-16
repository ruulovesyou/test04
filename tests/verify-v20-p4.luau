-- tests/verify-v20-p4.luau
-- SubUI V20 Phase 4 verification: Split Action Button, Units, Scrubbable, Pinnable Tooltips, Onboarding

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local style = require("./src/utility/style")
local icons = SubUI.Icons
local motion = require("./src/utility/motionEngine")
local neutral = style.Material.Neutral
local function channel255(color) return math.round(color.R * 255) end
assertEq(channel255(neutral.Window), 32, "neutral window material")
assertEq(channel255(neutral.Group), 42, "neutral group material")
assertEq(channel255(neutral.Control), 58, "neutral control material")
assertEq(channel255(neutral.Selected), 61, "neutral selected material")
assertEq(channel255(neutral.PrimaryText), 236, "neutral primary text material")
assertEq(style.Radii.MaterialWindow, 7, "neutral window radius")
assertEq(style.Radii.MaterialInner, 5, "neutral inner radius")
assertEq(style.Alpha.MaterialSurface, 0, "neutral resting surface is opaque")
assertEq(style.Text.WindowTitle, 15, "compact window title token")
assertEq(style.Text.TabTitle, 12, "compact tab title token")
assertEq(style.Text.GroupTitle, 13, "compact group title token")
assertEq(style.Text.ComponentTitle, 11, "compact component title token")
assertEq(style.Text.Description, 10, "compact description token")
assertEq(style.Text.ComponentValue, 11, "compact value token")
assertEq(style.Text.NotificationTitle, 12, "compact notification title token")
assertEq(style.Text.Tooltip, 11, "compact tooltip token")
assertEq(icons.roleSize("chevron"), 12, "chevron icon role size")
assertEq(icons.roleSize("inlineAction"), 14, "inline icon role size")
assertEq(icons.roleSize("standard"), 16, "standard icon role size")
assertEq(icons.roleSize("prominent"), 20, "prominent icon role size")
assertEq(icons.roleSize("notification"), 24, "notification icon role size")
assertEq(motion.duration("WindowOpen"), 0.44, "window motion preset")
assertEq(motion.duration("TabSwitch"), 0.24, "tab motion preset")
assertEq(motion.duration("GroupReflow"), 0.28, "group motion preset")
assertEq(motion.duration("DockSnap"), 0.32, "dock motion preset")

assertEq(style.Layout.SettingsFieldWidth, 48, "Settings field")
assertEq(style.Layout.SettingsRowHeight, 36, "Settings row")
assertEq(style.Layout.SettingsPopupWidth, 280, "Settings popup")
assertEq(style.Text.PopupTitle, 13, "Settings title")
assertEq(style.Radii.SettingsPopup, 12, "Settings corners")
assertEq(style.Layout.AccessoryIcon, 14, "Accessories")
assertEq(style.Timing.Tab, 0.24, "Navigation duration")
assertEq(motion.MODAL_DURATION, 0.44, "Dialog duration")
local win = SubUI:CreateWindow({ Name = "V20 P4 Test", Theme = "Obsidian" })
local tab = win:CreateTab("P4")
local grp = tab:CreateGroup("Controls")
local groupLabel = grp._header:FindFirstChild("HeaderLabel")
assertEq(groupLabel.TextSize, style.Text.GroupTitle, "group title uses compact typography token")

-- 1. Split Action Button (#21)
local primaryCalls = 0
local secCalls = 0
local btn = grp:CreateButton({
    Title = "Save",
    Callback = function() primaryCalls += 1 end,
    SecondaryActions = {
        { Title = "Save As", Callback = function() secCalls += 1 end },
    },
})
assert(btn ~= nil, "Split button created")

-- 2. Units (#22) & Scrubbable Input (#23)
local units = require("./src/utility/units")
local defs = { { Suffix = "ms", Factor = 1 }, { Suffix = "s", Factor = 1000 } }
local okU, valU = units.parse("2.5s", defs)
assertEq(okU, true, "units.parse 2.5s")
assertEq(valU, 2500, "2.5s -> 2500ms")
local okBad, _, errBad = units.parse("2kg", defs)
assertEq(okBad, false, "unknown suffix rejected")
assertEq(errBad, "unknown_unit_suffix", "unknown suffix error")

local uInput = grp:CreateInput({
    Flag = "p4_dur",
    Title = "Duration",
    Mode = "number",
    Default = 500,
    Units = defs,
    Scrubbable = true,
    ScrubSensitivity = 1,
})
assertEq(uInput:Get(), 500, "Unit-aware Scrubbable input created")

local uSlider = grp:CreateSlider({
    Flag = "p4_s_dur",
    Title = "Slider Duration",
    Min = 0,
    Max = 5000,
    Default = 1000,
    Units = defs,
})
assertEq(uSlider:Get(), 1000, "Unit-aware slider created")

-- 3. Contextual Onboarding (#25)
local stepHits = 0
local finishReason = nil
local tour = win:StartTour({
    { Target = btn._row or grp._container, Title = "Step 1", Text = "Click here" },
}, {
    OnStep = function() stepHits += 1 end,
    OnFinish = function(r) finishReason = r end,
})
assertEq(tour.GetStep(), 1, "tour started at step 1")
assertEq(stepHits, 1, "OnStep fired")
tour.Next()
assertEq(finishReason, "completed", "tour completed")

win:Destroy()
print("ALL P4 VERIFICATION CHECKS PASSED!")
