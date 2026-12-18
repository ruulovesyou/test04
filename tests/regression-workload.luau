local w=SubUI:CreateWindow({Name="Workload",Animations=true,Scale=1})
local g=w:CreateTab("Main"):CreateGroup("Work")
local rt=fixtureRequire("src/utility/runtime")
local calls,animated=0,0
local old=rt.tween
rt.tween=function(a,b,c,d,...)
    calls+=1
    if d then animated+=1 end
    return old(a,b,c,d,...)
end
local function count(label,fn)
    calls,animated=0,0
    fn()
    print(label,calls,animated)
    return calls,animated
end
local status=g:CreateStatus({Flag="state",Default="Idle"})
local progress=g:CreateProgress({Flag="bar",Steps=100,Min=0,Max=100,Default=0})
local opts={}
for i=1,100 do opts[i]="id"..i end
local radio=g:CreateSelection({Mode="Radio",Flag="radio",Options=opts,Default="id1"})
local st=count("status",function() status:Set("Ready",true) end)
local seg=count("segments",function() progress:Set(1) end)
local rad=count("radio",function() radio:Set("id2") end)
g._container.Visible=false
local _,hidden=count("hidden",function() status:Set("Hidden",false) end)
g._container.Visible=true
local dirty=0
w._layoutSignal:Connect(function() dirty+=1 end)
for i=1,50 do w:SetDensity("Standard") end
print("density notifications",dirty)
local stack=g:CreateContainer({Mode="Horizontal"})
local scans=0
stack._container.ChildAdded:Connect(function(row)
    row:GetPropertyChangedSignal("Size"):Connect(function() scans+=1 end)
end)
for i=1,40 do stack:CreateToggle({Flag="item"..i}) end
pumpTasks(0)
print("stack size events",scans)
local console=g:CreateConsole({MaxLines=200})
for i=1,80 do console:Append(string.rep("a",20000)) end
local bytes=#console:Get()
print("console bytes",bytes)
local to=w:Notify({Title="Test",Content="old",Persistent=true})
local rec=w._notification._records[1]
local before=rec.root
to:Update({Content="new"})
print("toast reused",rec.root==before)
local studio=w:OpenThemeStudio()
local applied=0
w._themeBinder:onChange(function() applied+=1 end)
applied=0 -- exclude the immediate subscription snapshot
studio:SetToken("text","#ABCDEF")
studio:SetToken("text","#ABCDEF")
print("palette applies",applied)
local applies=applied
studio:Cancel()
local positions=0
local stop=fixtureRequire("src/utility/positionEngine").bindAnchorLifecycle(g._container,function() positions+=1 end,function() error("unexpected invalidation") end)
for i=1,50 do g._container.AbsolutePosition=Vector2.new(i,0) end
pumpTasks(0)
assert(positions==1)
stop()
local initialStalls=rt.frameStats().stalls
for i=1,12 do renderStepped:Fire(0.3) end
assert(rt.frameStats().stalls==initialStalls+12 and rt.getFPS()<20 and not rt.allowDecorative())
for i=1,120 do renderStepped:Fire(1/60) end
assert(rt.allowDecorative() and rt.frameStats().p95<0.02)
local beforeAsset=rt.Security.resolveCustomAsset
local lookups=0
rt.Security.resolveCustomAsset=function(path) lookups+=1; return "rbxasset://fixture" end
local img=Instance.new("ImageLabel")
img.Parent=w._mainFrame
for i=1,100 do SubUI.Icons.setIcon(img,"home") end
print("asset resolutions",lookups)
assert(lookups==1)
rt.Security.resolveCustomAsset=beforeAsset
local spent=os.clock()
for i=1,1000 do SubUI.Icons.getGlyph("unknown-"..i) end
print("1000 icon lookups seconds",os.clock()-spent)
assert(st==2 and seg==1 and rad==2 and hidden==0 and dirty==0 and bytes<=262144 and rec.root==before and applies==1 and scans<=40)
w:Destroy()
