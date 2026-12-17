local win=SubUI:CreateWindow({Name="Props",Animations=false})
local g=win:CreateTab("Widgets"):CreateGroup("Rows")
local function reject(fn)
    local n=#g:GetChildren()
    assert(not pcall(fn) and #g:GetChildren()==n)
end
reject(function() g:CreateLivePreview({Flags={}}) end)
reject(function() g:CreateHistoryPanel({}) end)
local item=g:CreateToggle({Flag="sample",Settings={Controls={
    {Type="multi",Flag="many",Default={"one"},Options={"one","two"}},
    {Type="toggle",Flag="false",default=false,Default=true}
}}})
assert(win._registry:getSpec("many").type=="multi" and win:Get("many")[1]=="one" and win:Get("false")==false)
local formatFails=true
local preview=g:CreateLivePreview({Flags={"sample"},Format=function()
    if formatFails then error("fixture") end
    return "recovered"
end})
assert(preview:Get()=="Preview unavailable")
formatFails=false
item:Set(true)
assert(preview:Get()=="recovered")
local a,b=1,2
for _=1,12 do a,b={n=a},{n=b} end
local diff=g:CreateDiffViewer({Before={same={a=1},depth=a,scalar=1},After={same={a=1},depth=b,scalar="1"}})
assert(#diff:Get()==2,"structural comparison")
local log=g:CreateConsole({Height=1,MaxLines=2})
log:SetHeight(36)
log:SetMaxLines(3)
assert(log:GetProperties().Height==48 and log:GetProperties().MaxLines==10)
local viewer=g:CreateImageViewer({Height=2,MinZoom=2,MaxZoom=3})
viewer:SetZoom(7)
assert(viewer:GetProperties().Zoom==3 and viewer:GetProperties().Height==60)
reject(function() g:CreateImageViewer({MinZoom=0/0}) end)
reject(function() g:CreateTagInput({Flag="badTags",MaxTags=math.huge}) end)
local progress=g:CreateProgress({Steps=512})
assert(progress._steps<=128 and progress._steps>0)
progress:Set(512)
assert(progress:Get()==512 and progress._pctLabel.Text=="512/512")
local seg=descRole(progress._row,"Step_1")
seg.Parent.AbsoluteSize=Vector2.new(112,10)
assert(seg.Size.X.Offset==0)
seg.Parent.AbsoluteSize=Vector2.new(560,10)
assert(seg.Size.X.Offset==-3)
local slider=g:CreateSlider({Flag="volume",Title="Original",Description="First",Min=0,Max=10})
slider:Update({Title="Changed",Description="Next",Max=20})
local entry=win._entriesByFlag.volume
local host=Instance.new("Frame")
host.Parent=win._mainFrame
local clone=g:_buildLiveClone(host,entry.kind,entry.props)
assert(clone._props.Title=="Changed" and clone._props.Description=="Next" and clone._props.Max==20)
host:Destroy()
local clicked=0
local button=g:CreateButton({Title="Actions",SecondaryActions={{Title="Fail",Callback=function() error("fixture") end},{Title="OK",Callback=function() end}}})
local act
win._popover.OpenContextMenu=function(_,anchor,items) act=items end
button:On("Clicked",function() clicked+=1 end)
descRole(button._row,"SplitChevron").MouseButton1Click:Fire()
assert(act)
act[1].onClick()
assert(clicked==0 and #win:GetDiagnostics()>0)
act[2].onClick()
assert(clicked==1)
local icons=SubUI.Icons
local glyph=icons.create("settings", {Parent=win._mainFrame})
local class=glyph.ClassName
icons.setIcon(glyph,"search")
assert(glyph.ClassName==class)
assert(not pcall(function() icons.assets.test="changed" end))
assert(not pcall(function() icons.glyphs.test="changed" end))
win:Destroy()
print("PASS settings, review views, bounds, mirrors, button callbacks and immutable icon catalogs")
