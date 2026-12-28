-- Uses the component mock. Screen geometry is supplied explicitly.
local win = SubUI:CreateWindow({Name="Interaction", Scale=1, Animations=false})
local main, box, popup = win._mainFrame, win._searchBox, win._searchPop
local mainStroke = assert(main:FindFirstChildOfClass("UIStroke"), "main window outer border")
assert(mainStroke.Thickness == 1 and mainStroke.Transparency == 0 and mainStroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Border, "1px opaque Border UIStroke")
assert(mainStroke.Color == SubUI.Themes.get("Original").border, "main border uses theme border token")
win:SetTheme("Porcelain")
assert(mainStroke.Color == SubUI.Themes.get("Porcelain").border, "main border tracks theme switches")
win:SetTheme("Original")
win._overlayRoot.AbsoluteSize = Vector2.new(1920,1080)
win._overlayRoot.AbsolutePosition = Vector2.zero
local tab = win:CreateTab("Home")
local changed, ended = uisChanged:Count(), uisEnded:Count()
local g = tab:CreateGroup("Options")
g:CreateToggle({Flag="example", Title="Example"})
assert(uisChanged:Count()==changed and uisEnded:Count()==ended, "idle group listeners")
local function press(target,x)
    local pointer = {UserInputType=Enum.UserInputType.MouseButton1, Position=Vector2.new(x,200)}
    target.InputBegan:Fire(pointer)
    return pointer
end
local function move(x,y)
    uisChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.new(x,y)})
end
local headerPress = press(g._header, 200)
assert(uisChanged:Count()==changed+1)
uisEnded:Fire(headerPress)
assert(uisChanged:Count()==changed and uisEnded:Count()==ended)
assert(win._searchWrap:IsDescendantOf(main) and popup.Parent==win._overlayRoot)
box.Text="Example"
assert(not popup.Visible)
box:CaptureFocus()
assert(box:IsFocused() and popup.Visible and main.Interactable)
box:ReleaseFocus(false)
box:CaptureFocus()
pumpTasks(0.3)
assert(popup.Visible and box:IsFocused(), "stale focus loss")
assert(win._sidebar.Size.X.Offset == 168, "compact expanded sidebar width")
assert(tab._navLabel.TextTruncate == Enum.TextTruncate.AtEnd, "sidebar tab label truncates with ellipsis")
local usernameConstraint = win._identityHolder:FindFirstChildOfClass("Frame")
local foundUserCap = false
for _, ch in ipairs(usernameConstraint:GetChildren()) do
    if ch:IsA("Frame") then
        for _, sub in ipairs(ch:GetChildren()) do
            local cap = sub:FindFirstChildOfClass("UISizeConstraint")
            if cap and cap.MaxSize.X == 88 then foundUserCap = true end
        end
    end
end
assert(foundUserCap, "username constraint caps width to keep eye icon inside 168px sidebar")
win:SetCollapsed(true)
assert(win._searchWrap.Position.X.Offset==win._collapseBtn.Position.X.Offset+36)
win:SetVisible(false)
assert(not box:IsFocused() and not popup.Visible)
win:SetVisible(true)
assert(not popup.Visible)
box:CaptureFocus()
win._searchWrap.AbsolutePosition=Vector2.new(320,110)
win._searchWrap.AbsolutePosition=Vector2.new(321,110)
pumpTasks(0)
assert(popup.Visible and popup.Position.X.Offset==321,"anchor restored")
box.Text="missing"
win._searchPortal:HandleKey(Enum.KeyCode.Escape)
assert(not popup.Visible and not box:IsFocused())
local calls=0
win:RegisterCommand({Title="Probe",Callback=function() calls+=1 end})
win:OpenCommandPalette("Probe")
win._searchPortal:HandleKey(Enum.KeyCode.Return)
pumpTasks(0.3)
assert(calls==1 and box.Text=="" and not popup.Visible and not win._searchClearBtn.Visible)
print("PASS search and idle group listeners")

local center = win:_scaleCenter()
win:OpenSettings("UI Settings")
local body = assert(win._popover._popBody,"Settings")
local role = SubUI.Utility.Instance.getRole
local rail, track = role(body,"ScaleRail"),role(body,"ScaleTrack")
local settingsScroll = role(body,"SettingsScroll")
assert(rail and track and settingsScroll,"settings roles")
rail.AbsolutePosition, rail.AbsoluteSize = Vector2.new(100,0),Vector2.new(200,5)
local slider = press(track,200)
move(250,200)
renderStepped:Fire(1/60)
assert(math.abs(win._scale-1.25)<0.001 and win._uiScale.Scale==win._overlayScale.Scale,"scale update")
rail.AbsolutePosition,rail.AbsoluteSize = Vector2.new(250,0),Vector2.new(400,5)
move(200,200)
uisEnded:Fire(slider)
assert(math.abs(win._scale-1)<0.001 and (win:_scaleCenter()-center).Magnitude<=1,"fixed bounds and release flush")
local settingsPop = win._popover._pop
local oldViewport = camera.ViewportSize
camera.ViewportSize = Vector2.new(360,240)
win._popover:Reflow()
assert(settingsPop.Size.X.Offset * win._scale <= 360 and settingsPop.Size.Y.Offset * win._scale <= 240,"settings popover exceeds small viewport")
assert(settingsScroll.Size.Y.Offset <= math.min(248,math.max(56,body.AbsoluteSize.Y / win._uiScale.Scale - 80))+0.01,"settings content exceeds available viewport")
local stStroke = assert(settingsPop:FindFirstChildOfClass("UIStroke"), "settings modal border stroke")
assert(stStroke.Color == SubUI.Themes.get("Original").border, "settings border matches Original")
win:SetTheme("Porcelain")
assert(stStroke.Color == SubUI.Themes.get("Porcelain").border, "settings border syncs Porcelain")
win:SetTheme("Original")
assert(stStroke.Color == SubUI.Themes.get("Original").border, "settings border syncs back to Original")
camera.ViewportSize = oldViewport
win._popover:Close()
assert(uisChanged:Count()==changed and uisEnded:Count()==ended,"settings listeners")
camera.ViewportSize=Vector2.new(700,400)
assert(main.Size.X.Offset<=700 and main.Size.Y.Offset<=400)
camera.ViewportSize=Vector2.new(1920,1080)
assert(main.Size.X.Offset==win._baseW and main.Size.Y.Offset==win._baseH)
print("PASS scale and cleanup")

local handles = {win._resizeGrip}
local curve = assert(role(win._resizeGrip,"ResizeCurve"),"resize curve role")
local function curveTransparency()
    return if curve:IsA("CanvasGroup") then curve.GroupTransparency else curve.TextTransparency
end
local gripPress = press(win._resizeGrip,200)
assert(curveTransparency()==0,"resize curve must emphasize during drag")
win._resizeGrip.MouseLeave:Fire()
assert(curveTransparency()==0,"resize curve faded while pointer left during drag")
uisEnded:Fire(gripPress)
assert(curveTransparency()==0.5,"resize curve idle opacity")
for _,corner in ipairs(win._cornerResizeGrips) do table.insert(handles,corner.btn) end
for _,edge in ipairs(win._edgeResizeGrips) do table.insert(handles,edge) end
local axes = {{1,1},{-1,-1},{1,-1},{-1,1},{0,-1},{0,1},{1,0},{-1,0}}
for i,handle in ipairs(handles) do
    local w,h = main.Size.X.Offset,main.Size.Y.Offset
    local pointer = press(handle,200)
    move(220,220)
    uisEnded:Fire(pointer)
    assert(main.Size.X.Offset==w+20*axes[i][1] and main.Size.Y.Offset==h+20*axes[i][2],"resize "..i)
end
local pointer=press(handles[1],200)
move(225,220)
win:SetTouch(true)
local size = main.Size
move(260,245)
renderStepped:Fire(1/60)
uisEnded:Fire(pointer)
assert(main.Size==size and not win._stopGesture)
for _,handle in ipairs(handles) do assert(not handle.Visible and not handle.Active) end
win:SetTouch(false)
for _,handle in ipairs(handles) do assert(handle.Visible and handle.Active) end
win:SetScale(nil)
win:SetTouch(true)
win:SetTouch(false)
assert(win._autoScale, "auto-scale stays adaptive after touch exit")
win:SetScale(0.8)
win:SetTouch(true)
win:SetTouch(false)
assert(not win._autoScale and math.abs(win._scale - 0.8) < 0.001, "manual scale preserved after touch exit")
win:SetScale(1)
assert(win._unclamped == false, "free drag defaults off")
local clampedDrag = press(win._brand, 400)
move(-2000, 200)
uisEnded:Fire(clampedDrag)
assert(main.Position.X.Offset == 0, "clamped drag stops at left border")
win:SetUnclamped(true)
local freeDrag = press(win._brand, 400)
move(-2000, 200)
uisEnded:Fire(freeDrag)
assert(main.Position.X.Offset == 48 - main.Size.X.Offset, "unclamped drag keeps 48px horizontal grab sliver")
local freeRight = press(win._brand, 200)
move(5000, 5000)
uisEnded:Fire(freeRight)
assert(main.Position.X.Offset == 1920 - 48, "unclamped drag keeps 48px right grab sliver")
assert(main.Position.Y.Offset == 1080 - 36, "unclamped drag keeps 36px bottom grab sliver")
local freeTop = press(win._brand, 200)
move(200, -2000)
uisEnded:Fire(freeTop)
assert(main.Position.Y.Offset == 0, "unclamped drag keeps topbar reachable at top edge")
win:SetVisible(false)
win:SetVisible(true)
assert(main.Position.X.Offset == 1920 - 48, "unclamped position survives hide/reopen")
win:SetUnclamped(false)
assert(main.Position.X.Offset == 1920 - main.Size.X.Offset, "disabling free drag pulls window back inside viewport")
local runtime=SubUI.Utility.Runtime
runtime.setAdaptiveFPS(false)
assert(renderStepped:Count()==0,"disabled FPS sampler")
runtime.setAdaptiveFPS(true)
assert(renderStepped:Count()==1)
win:Destroy()
assert(renderStepped:Count()==0)
print("PASS eight handles, mobile interruption and sampler cleanup")
do
    local roleChecks = {
        { role = "Developer", token = "roleDeveloper" },
        { role = "Premium", token = "rolePremium" },
        { role = "Tester", token = "statusActive" },
        { role = "Free", token = "roleFree" },
    }
    local seenOrig = {}
    for _, rc in ipairs(roleChecks) do
        local rw = SubUI:CreateWindow({ Name = "RoleCheck_" .. rc.role, Role = rc.role, Theme = "Original", Animations = false })
        local spec = rw:GetRole()
        local origExp = SubUI.Themes.get("Original")[rc.token]
        assert(spec and spec.color == origExp, rc.role .. " uses Original " .. rc.token)
        assert(not seenOrig[origExp], "distinct role color for " .. rc.role)
        seenOrig[origExp] = true
        rw:SetTheme("Porcelain")
        assert(rw:GetRole().color == SubUI.Themes.get("Porcelain")[rc.token], rc.role .. " live-syncs Porcelain")
        rw:SetTheme("Original")
        assert(rw:GetRole().color == origExp, rc.role .. " live-syncs back to Original")
        rw:Destroy()
    end
    print("PASS role colors and live theme sync")
end
