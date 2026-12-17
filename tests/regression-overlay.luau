local win = SubUI:CreateWindow({Name="Stack"})
local pop = win._popover
local advance = controlledTime()
local function confirm(modal)
    for _, child in ipairs(modal._card:GetDescendants()) do
        if child:IsA("TextButton") and child.Text == "Confirm" then return child.MouseButton1Click end
    end
    error("missing confirm")
end
for _, plain in ipairs({false,true}) do
    local old = if plain then pop:ConfirmTextOnly("Old","Text", function() end) else pop:CreateModal({Title="Old"})
    advance(0.1)
    old:Close(false)
    local current = pop:CreateModal({Title="New"})
    advance(1)
    assert(not old._mask.Parent and current._mask.Parent and pop._activeModal == current, "prior modal leaked")
    win:SetVisible(true)
    assert(pop._activeModal == current, "redundant show")
    current:Destroy()
    assert(not pop._dimmer.Visible, "dimmer orphan")
end
local calls, cancelled = 0, 0
local modal = pop:CreateModal({Input={Validate=function(value)
    task.wait(0.3)
    return true, value
end},OnConfirm=function() calls += 1 end, OnCancel=function() cancelled += 1 end})
local signal = confirm(modal)
task.spawn(function() signal:Fire() end)
task.spawn(function() signal:Fire() end)
modal:Close(true)
advance(1)
assert(calls == 0 and cancelled == 1, "cancel during validation")
modal = pop:CreateModal({OnConfirm=function()
    calls += 1
    task.wait(0.2)
    if calls == 1 then error("failure") end
end})
signal = confirm(modal)
task.spawn(function() signal:Fire() end)
task.spawn(function() signal:Fire() end)
advance(0.3)
assert(calls == 1 and not modal._closed)
task.spawn(function() signal:Fire() end)
advance(1)
assert(calls == 2 and not modal._mask.Parent)

local seen = false
local anchor = win._mainFrame
local function build() end
pop:Open("One",anchor,"first",220,160,build)
pop._stack[1].apiOwner = {open=true,emit=function()
    seen = pop._pop == nil and pop._anchor == nil and pop._kind == "" and #pop._closing == 1
    pop:Open("Two",anchor,"second",220,160,build)
end}
pop:CloseTop()
advance(1)
assert(seen and pop._kind == "second" and #pop._stack == 1 and #pop._closing == 0)
pop:Close()
local pos = fixtureRequire("src/utility/positionEngine")
local a, b, gui, child = Instance.new("Frame"), Instance.new("Frame"), Instance.new("ScreenGui"), Instance.new("Frame")
a.Parent, b.Parent, gui.Enabled, child.Parent = gui, gui, true, a
local invalid, moves = 0,0
local cleanup = pos.bindAnchorLifecycle(child, function() moves += 1 end, function() invalid += 1 end)
child.Parent = b
a.Visible = false
assert(invalid == 0 and moves > 0 and a:GetPropertyChangedSignal("Visible"):Count() == 0)
gui.Enabled = false
assert(invalid == 1 and b:GetPropertyChangedSignal("Visible"):Count() == 0)
cleanup()
gui:Destroy()
local exit = pop:CreateModal({Title="Exit"})
exit:Close()
win:Destroy()
assert(not exit._mask.Parent)
advance(1)
print("PASS overlapping modal lifetimes, submission, visibility, reentrant observers, ancestry")
