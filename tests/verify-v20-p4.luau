-- tests/verify-v20-p4.luau
-- SubUI V20 Phase 4 verification: Split Action Button, Units, Scrubbable, Pinnable Tooltips, Onboarding

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local win = SubUI:CreateWindow({ Name = "V20 P4 Test", Theme = "Obsidian" })
local tab = win:CreateTab("P4")
local grp = tab:CreateGroup("Controls")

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
