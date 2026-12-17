local runtime = fixtureRequire("src/utility/runtime")
local motion = fixtureRequire("src/utility/motionEngine")
local a = SubUI:CreateWindow({Name="A", Animations=false, SingletonKey="a"})
local b = SubUI:CreateWindow({Name="B", Animations=true, SingletonKey="b"})
assert(not runtime._motionEnabled(a._mainFrame) and runtime._motionEnabled(b._mainFrame), "window isolation")
local calls = 0
local off = runtime._observeMotion(function() calls += 1 end, b._mainFrame)
a:SetAnimations(true)
a:SetAnimations(false)
assert(calls == 0)
b:SetAnimations(false)
assert(calls == 1)
off()
for _=1,40 do renderStepped:Fire(0.05) end
local info = runtime.adaptTweenInfo(TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 3, true, 0.2))
assert(info.Time < 1 and info.RepeatCount == 3 and info.Reverses and info.DelayTime == 0.2, "adaptive contract")
a:Destroy()
b:Destroy()
runtime.setAdaptiveFPS(false)
assert(runtime.Presets.Button.Time == 0.16 and runtime.Presets.Slider.Time == 0.1)
assert(runtime.Presets.Glide.Time == 0.24 and runtime.Presets.Tooltip.Time == 0.44)

local advance, count = controlledTime()
local created, create = 0, services.TweenService.Create
function services.TweenService:Create(...)
    created += 1
    return create(self, ...)
end
local panel, scale = Instance.new("Frame"), Instance.new("UIScale")
panel.Parent = Instance.new("ScreenGui")
scale.Parent = panel
local label = Instance.new("TextLabel")
label.Parent, label.TextTransparency, label.BackgroundTransparency = panel, 0.2, 0
local one = TweenInfo.new(1)
for _=1,1000 do runtime.tween(label, one, {TextTransparency=0.2}, true) end
assertEq(created,0,"unchanged allocations")
runtime.tween(label, info, {TextTransparency=0.2}, true)
assert(created == 1, "intentional repeats")
runtime.cancelTweens(label)
local first = runtime.tween(label, one, {BackgroundTransparency=0.5, TextTransparency=0.8}, true)
advance(0.5)
assert(runtime.tween(label, one, {TextTransparency=0.8}, true) == first, "same target restart")
runtime.tween(label, one, {TextTransparency=0.2}, true)
assert(label.BackgroundTransparency == 0.5, "unrelated goal stranded")
advance(1)
local closed = 0
local function token() return 1 end
local function close(animated)
    motion.closeScaleFade(panel,scale,animated,function() closed += 1 end,1,token,1)
end
local function open(animated) motion.openScaleFade(panel,scale,0.3,animated,1,token,1) end
open(true)
advance(0.5)
assert(math.abs(label.TextTransparency - 0.6) < 0.0001)
close(true)
advance(0.3)
open(true)
advance(1.1)
assert(closed == 0 and label.TextTransparency == 0.2, "interrupted resting target")
label.TextTransparency = 0.4
close(true)
advance(0.4)
open(false)
advance(1)
assert(panel.Visible and label.TextTransparency == 0.4 and closed == 0, "stale close")
open(true)
advance(0.5)
close(false)
assert(not panel.Visible and not runtime.hasActiveTweens(label) and label.TextTransparency == 0.4)
advance(2)
assert(scale.Scale == 1 and closed == 1 and count() == 0)
panel.Parent:Destroy()
print("PASS window motion, mixed goals, adaptation, fade interruption, 0/1000 idle allocations")
