local w=SubUI:CreateWindow({Name="Geometry",Animations=false,Scale=1})
local tab=w:CreateTab({Title="Editor",Columns=1})
local group=tab:CreateGroup("Flags")
tab:CreateGroup("Other")
tab._page.AbsoluteSize=Vector2.new(1000,700)
tab:Reflow()
local explicitColumns=not tab._rightStack.Visible
local auto=w:CreateTab("Auto")
auto:CreateGroup("Left")
local right=auto:CreateGroup("Right")
local function size(x)
    auto._page.AbsoluteSize=Vector2.new(x,500)
    auto:Reflow()
end
size(640)
local changes=0
right._panel.AncestryChanged:Connect(function() changes+=1 end)
for i=1,25 do size(619) size(621) end
print("reparents in 50 threshold crossings",changes)
assert(explicitColumns,"explicit columns")
assert(changes==0 and auto._rightStack.Visible)
size(611)
assert(not auto._rightStack.Visible)
size(627)
assert(not auto._rightStack.Visible)
size(628)
assert(auto._rightStack.Visible)
w:SetScale(1.5)
local row=fixtureRequire("src/utility/componentRow").create(w,group._container,{Flag="wide"},{
    hasSettings=true,controlWidthScale=0.8,controlMaxWidth=190,
})
local head=childRole(row.row,"Head")
head.AbsoluteSize=Vector2.new(435,52)
assert(childRole(row.row,"BottomRow").Visible,"accessories leave too little label width")
head.AbsoluteSize=Vector2.new(690,52)
assert(not childRole(row.row,"BottomRow").Visible,"inline restoration")
local para=group:CreateParagraph({Text=string.rep("narrow text ",12)})
local clip=descRole(para._row,"BodyClip")
para._row.AbsoluteSize=Vector2.new(264,60)
local expand=descRole(para._row,"ExpandToggle")
tab:Select()
expand.MouseButton1Click:Fire()
local wideH=clip.Size.Y.Offset
para._row.AbsoluteSize=Vector2.new(144,60)
assert(clip.Size.Y.Offset>wideH,"narrow scaled paragraph")
w._overlayRoot.AbsoluteSize=Vector2.new(1920,1080)
local settings={}
for i=1,12 do table.insert(settings,{Type="toggle",Flag="item"..i}) end
local gear=group:CreateToggle({Flag="gear",Settings={Controls=settings}})
local btn=descRole(gear._row,"SettingsBtn")
btn.MouseButton1Click:Fire()
local scroll=descRole(w._popover._popBody,"SettingsScroll")
local initial=scroll.Size.Y.Offset
w._overlayRoot.AbsoluteSize=Vector2.new(540,400)
local narrow=scroll.Size.Y.Offset
assert(narrow<initial,`limits {narrow} / {initial}`)
w:SetScale(1)
w._overlayRoot.AbsoluteSize=Vector2.new(540,400)
assert(scroll.Size.Y.Offset>narrow,`scale {scroll.Size.Y.Offset} / {narrow}`)
w._popover:Close()
w._overlayRoot.AbsoluteSize=Vector2.new(1920,1080)
w:SetScale(1.5)
local grid=group:CreateContainer({Mode="Grid",MinCellWidth=120,MaxColumns=3,CellHeight=32,Gap=6})
local frame=grid._container
local layout=frame:FindFirstChildOfClass("UIGridLayout")
frame.AbsoluteSize=Vector2.new(450,90)
assert(layout and layout.FillDirectionMaxCells==2 and layout.CellSize.X.Offset==147,"logical grid")
for i=1,5 do grid:CreateToggle({Flag="cell"..i}) end
pumpTasks(0)
assert(frame.Size.Y.Offset==108,"grid row fallback "..tostring(frame.Size.Y.Offset))
frame.AbsoluteSize=Vector2.new(630,90)
assert(frame.Size.Y.Offset==70 and layout.CellSize.X.Offset==136,"grid resize")
for _,mode in ipairs({"Vertical","Grid"}) do
    local scroll=group:CreateContainer({Mode=mode,Overflow="Scroll",Height=90})
    for i=1,5 do scroll:CreateToggle({Flag=mode..i}) end
    local host=scroll._container
    assert(host:IsA("ScrollingFrame") and host.Size.Y.Offset==90 and host.AutomaticSize==Enum.AutomaticSize.None)
    assert(host.AutomaticCanvasSize==Enum.AutomaticSize.Y and host.CanvasSize.Y.Offset==0)
end
local stack=group:CreateContainer({Mode="Horizontal",Gap=8})
local a=stack:CreateToggle({Flag="a",Width=84})
local b=stack:CreateSlider({Flag="b",Min=0,Max=10})
local r=group:CreateSelection({Mode="Radio",Flag="radio",Options={"a","b"}})
local c=group:CreateCheckbox({Mode="Group",Flag="checks",Options={"a","b"}})
pumpTasks(0)
local ra,cb=descRole(r._row,"Radio_a"),descRole(c._row,"Check_a")
for _,mode in ipairs({"Standard","Compact","Touch","Standard"}) do
    w:SetTouch(mode=="Touch")
    w:SetDensity(mode)
    assert(a._row.Size.X.Offset==84 and b._row.Size.X.Scale==1 and b._row.Size.X.Offset==-92,"width in "..mode)
    local h=if mode=="Touch" then 34 else 26
    assert(ra.Size.Y.Offset==h and cb.Size.Y.Offset==h)
    assert(a._row.Size.Y.Offset==w:_rowHeight(36))
end
a._row.Visible=false
assert(b._row.Size.X.Offset==0)
local root=w._overlayRoot
root.AbsolutePosition,root.AbsoluteSize=Vector2.zero,Vector2.new(180,150)
local pe=fixtureRequire("src/utility/positionEngine")
local anchor=a._row
anchor.AbsolutePosition,anchor.AbsoluteSize=Vector2.new(40,76),Vector2.new(90,28)
for _,fn in ipairs({pe.compute,pe.computeSide,pe.computeAnchored}) do
    local x,y,width,height=fn(root,anchor,200,180,1,6)
    assert(x>=0 and x+width<=180 and y>=0 and y+height<=150 and height>=1 and (y+height<=70 or y>=110),"constrained anchor")
end
root.AbsoluteSize=Vector2.new(1920,1080)
w:OpenSettings("UI Settings")
local body=w._popover._popBody
local value=descRole(body,"ScaleValue")
for _,s in ipairs({0.1,1.5,2,0.5}) do
    w:SetScale(s)
    assert(w._scale==math.clamp(s,0.5,1.5) and value.Text==string.format("%.2fx",w._scale))
end
descRole(body,"AutoScaleBtn").MouseButton1Click:Fire()
assert(w._autoScale)
w:Destroy()
print("PASS responsive grid, scroll, stack, scale, density and popup geometry")
