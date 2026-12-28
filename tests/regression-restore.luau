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
check("reopen pill adaptive sizing, centered persistence, drag dead-zone, and click suppression",function()
    local fresh = SubUI:CreateWindow({Name="Longer Window Title Name", Animations=false, ToggleKey=Enum.KeyCode.P})
    local btn = fresh._reopenBtn
    local surface = fresh._reopenSurface
    assert(btn.Size.X.Offset >= 116 and btn.Size.X.Offset <= 240, "adaptive width bounds")
    assertEq(btn.Size.Y.Offset, 32, "height 32px")
    assert(surface ~= nil and surface.Size.Y.Offset == 32, "shadow capsule surface 32px")
    assertEq(btn:FindFirstChildOfClass("UIStroke"), nil, "no UIStroke on ReopenPill")
    assertEq(surface:FindFirstChildOfClass("UIStroke"), nil, "no UIStroke on Surface")
    assertEq(btn.BackgroundTransparency, 1, "ReopenPill shell stays transparent")
    local shadowCount, outer = 0, nil
    for _, child in ipairs(btn:GetChildren()) do
        if child:IsA("Frame") and child ~= surface and child.Position.Y.Offset == 2 then
            shadowCount += 1
            if child.Size.X.Offset == 12 then
                outer = child
            end
        end
    end
    assert(shadowCount == 6 and outer ~= nil and outer.BackgroundTransparency >= 0.95, "soft 6-layer ambient shadow")
    fresh:SetTouch(true)
    assertEq(btn.Size.Y.Offset, 44, "44px touch target on mobile")
    assertEq(surface.Size.Y.Offset, 32, "visual pill remains 32px on mobile")
    fresh:SetTouch(false)
    assertEq(btn.Size.Y.Offset, 32, "desktop returns to 32px")
    assertEq(btn.Position.X.Scale, 0.5, "starts centered")
    fresh:SetTheme("Porcelain")
    assertEq(surface.BackgroundColor3, SubUI.Themes.get("Porcelain").pop, "shadow capsule follows theme pop")
    assertEq(btn.BackgroundTransparency, 1, "ReopenPill shell stays transparent after theme change")
    btn.MouseEnter:Fire()
    assertEq(btn.BackgroundTransparency, 1, "ReopenPill shell stays transparent on hover")
    btn.MouseLeave:Fire()
    assertEq(btn.BackgroundTransparency, 1, "ReopenPill shell stays transparent after hover leave")
    fresh:SetVisible(false)
    assertEq(btn.Position.X.Scale, 0.5, "stays centered after hide")
    local dragInput = {UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(100,18)}
    btn.InputBegan:Fire(dragInput)
    dragInput.Position = Vector2.new(112,18)
    uisChanged:Fire(dragInput)
    dragInput.Position = Vector2.new(102,18)
    uisChanged:Fire(dragInput)
    uisEnded:Fire(dragInput)
    if renderStepped then renderStepped:Fire(1/60) end
    assertEq(fresh._reopenCentered, false, "manual drag leaves centered mode")
    btn.MouseButton1Click:Fire()
    assertEq(fresh._mainFrame.Visible, false, "drag release suppresses accidental reopen")
    btn.MouseButton1Click:Fire()
    assertEq(fresh._mainFrame.Visible, true, "subsequent tap reopens window")
    -- Real Roblox event order: MouseButton1Click fires while InputBegan is still active before InputEnded
    fresh:SetVisible(false)
    local tapInput = {UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(100,18)}
    btn.InputBegan:Fire(tapInput)
    tapInput.Position = Vector2.new(103,19) -- < 6px dead-zone
    uisChanged:Fire(tapInput)
    btn.MouseButton1Click:Fire() -- may fire before InputEnded in live Roblox
    uisEnded:Fire(tapInput)
    assertEq(fresh._mainFrame.Visible, true, "mouse tap < 6px reopens even when MouseButton1Click precedes InputEnded")
    fresh:SetVisible(false)
    local touchTap = {UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(100,18)}
    btn.InputBegan:Fire(touchTap)
    uisEnded:Fire(touchTap)
    assertEq(fresh._mainFrame.Visible, true, "touch tap on pill reopens window")
    fresh:Destroy()
end)
check("legacy restorePosition migration and relative scaling",function()
    local migrated = SubUI:CreateWindow({Name="Migrate", Animations=false})
    migrated:_applyProfileValues({ workspace = { restorePosition = { 200, 100 } } })
    assertEq(migrated._reopenBtn.Position.X.Offset, 200, "legacy x migrated")
    assertEq(migrated._reopenBtn.Position.Y.Offset, 100, "legacy y migrated")
    assert(migrated._reopenRelPos ~= nil, "relative position recorded")
    migrated:Destroy()
end)
win:Destroy()
assert(failures==0,tostring(failures).." failed probes")
