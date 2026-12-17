local failures = 0
local function check(name, callback)
    local ok, err = pcall(callback)
    print(if ok then "PASS" else "FAIL", name, err or "")
    if not ok then failures += 1 end
end
local win = SubUI:CreateWindow({Name="Recovery", Animations=false, ToggleKey=Enum.KeyCode.Q})
local tab = win:CreateTab("Tests")
local group = tab:CreateGroup("Form")
local input = group:CreateInput({ Flag="comment", Name="Comment" })
local box = input._textBox
local function key(code, gp)
    uisBegan:Fire({UserInputType=Enum.UserInputType.Keyboard, KeyCode=code},gp)
end
check("restore anchor survives hide/restore",function()
    win:SetVisible(false)
    win._reopenBtn.Position=UDim2.fromOffset(104,81)
    win:SetVisible(true)
    win:SetVisible(false)
    assert(win._reopenBtn.Position.X.Offset==104 and win._reopenBtn.Position.Y.Offset==81, "position reset")
end)
win:SetVisible(true)
check("drag and shrink viewport",function()
    win:SetVisible(false)
    local btn=win._reopenBtn
    local touch={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(104,81)}
    btn.InputBegan:Fire(touch)
    touch.Position=Vector2.new(505,300)
    uisChanged:Fire(touch)
    uisEnded:Fire(touch)
    assertEq(btn.Position.X.Offset,505,"dragged x")
    camera.ViewportSize=Vector2.new(320,180)
    assert(btn.Position.X.Offset+btn.Size.X.Offset/2<=320)
    assert(btn.Position.Y.Offset+btn.Size.Y.Offset<=180)
end)
check("cancel restores button, without committing movement",function()
    local btn = win._reopenBtn
    local start = btn.Position
    local input = {UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(200,80)}
    btn.InputBegan:Fire(input)
    input.Position=Vector2.new(95,22)
    uisChanged:Fire(input)
    assert(btn.Position.X.Offset~=start.X.Offset)
    services.UserInputService.WindowFocusReleased:Fire()
    assert(btn.Position.X.Offset==start.X.Offset and btn.Position.Y.Offset==start.Y.Offset)
end)
win:Destroy()
assert(failures==0,tostring(failures).." failed probes")
