local win = SubUI:CreateWindow({Name="Owner",Animations=false,SingletonKey="owner"})
local tab=win:CreateTab("Active")
local g=tab:CreateGroup("Rows")
local mounts, updates, cleaned, errors=0,0,0,0
local function mount(ctx)
    mounts+=1
    local root=Instance.new("Frame")
    root.Parent=ctx.parent
    return {root=root,update=function() updates+=1 end,destroy=function() cleaned+=1 end}
end
local function spec(p) return {flag=p.Flag,type="text",default="start"} end
SubUI:RegisterComponent({kind="RowTest",mount=mount,flagSpec=spec,resettable=true,searchText=function() return "Custom search" end})
local owner=g:CreateToggle({Flag="owned",Default=true})
assert(not pcall(function() g:CreateCustom("RowTest",{Flag="owned"}) end),"custom duplicate accepted")
assert(owner:Get() and win._registry:getSpec("owned"))
local picker=g:CreateColorPicker({Flag="accent",Default="#abcdef"})
if win._registry:getSpec("accent__alpha") then
    assert(not pcall(function() g:CreateToggle({Flag="accent__alpha"}) end))
end
picker:Destroy()
assert(not win._apiFlags.accent__alpha and not win._registry:getSpec("accent__alpha"))
local live
SubUI:RegisterComponent({kind="MirrorTest",mount=mount,flagSpec=spec,clone=function(ctx)
    local f=Instance.new("Frame")
    f.Parent=ctx.parent
    return {root=f,update=function(v) live=v end}
end})
local source=g:CreateCustom("MirrorTest",{Flag="mirror"})
local host=Instance.new("Frame")
host.Parent=win._mainFrame
local mirror=g:_buildLiveClone(host,"MirrorTest",source._props)
assert(mirror and live=="start")
source:Set("copied")
host:Destroy()
source:Set("new")
assert(live=="copied")
source:Destroy()
mounts,updates,cleaned=0,0,0
local other=win:CreateTab("Hidden")
local group=other:CreateGroup("Outer")
local item=group:CreateCustom("RowTest",{Flag="lazy",Lazy=true})
assert(mounts==0 and #group:GetChildren()==1)
item:Set("later")
other:Select()
assert(mounts==1 and updates==1 and item:Get()=="later","activate lazy")
assert(win._entriesByFlag.lazy.label=="Custom search")
group:ResetControls()
assert(item:Get()=="start")
item:MoveToTop()
group:Clear()
assert(not win._registry:getSpec("lazy") and cleaned==1 and #group:GetChildren()==0)
local newOwner=group:CreateToggle({Flag="lazy"})
item:Destroy()
assert(newOwner:Get()==false)
local function bad() error("expected") end
for _,key in ipairs({"normalize","flagSpec"}) do
    local d={kind="Bad"..key,mount=mount}
    d[key]=bad
    SubUI:RegisterComponent(d)
    assert(not pcall(function() group:CreateCustom(d.kind,{Flag="bad"}) end))
    assert(#group:GetChildren()==1 and not win._apiFlags.bad)
end
local fail=true
SubUI:RegisterComponent({kind="Fallback",mount=function(ctx)
    if fail then
        local tmp=Instance.new("Frame")
        tmp.Parent=ctx.parent
        error("expected")
    end
    return mount(ctx)
end})
local failed=group:CreateCustom("Fallback",{Visible=false,OnError=function() errors+=1 end})
assert(failed._getState()=="Failed" and not failed._row.Visible and #failed._row:GetChildren()==1,"failure row")
failed:SetVisible(true)
assert(failed._row.Visible and #failed._row:GetChildren()==1)
fail=false
failed:_ensureMounted()
assert(failed._getState()=="Mounted" and #failed._row:GetChildren()==1)
failed:Destroy()
SubUI:RegisterComponent({kind="UpdateThrows",mount=function(ctx) local v=mount(ctx); v.update=bad; return v end})
local unbound=group:CreateCustom("UpdateThrows",{OnError=function() errors+=1 end})
local before=errors
unbound:Set("test")
assert(errors==before+1)
unbound:Destroy()
local count=#group:GetChildren()
local roots=#group._container:GetChildren()
local entries=#win._controlEntries
local register=group._registerElement
group._registerElement=function(self,...)
    register(self,...)
    error("late renderer failure")
end
assert(not pcall(function() group:CreateToggle({Flag="rollback"}) end))
group._registerElement=register
assert(#group:GetChildren()==count and #group._container:GetChildren()==roots and #win._controlEntries==entries)
assert(not win._registry:getSpec("rollback") and not win._apiFlags.rollback and not win._entriesByFlag.rollback)
group:CreateToggle({Flag="rollback"})
for _,mode in ipairs({"Radio","Group"}) do
    local p={Flag="duplicate",Mode=mode,Options={{Id="a"},{Id="a"}}}
    assert(not pcall(function() if mode=="Radio" then group:CreateSelection(p) else group:CreateCheckbox(p) end end))
end
for _,names in ipairs({{},{"D","D"}}) do assert(not pcall(function() group:CreateNested({Tabs=names}) end)) end
local nest=group:CreateNested({Tabs={"A","B"}})
local page=nest:GetTab("A")
nest:Destroy()
assert(not pcall(function() page:CreateToggle({Flag="dead"}) end))
local latest=SubUI:CreateWindow({Name="Last",SingletonKey="latest"})
latest:CreateTab("Test"):CreateToggle({Flag="owned",Default=false})
assert(SubUI:GetFlag("owned")==false)
latest:Destroy()
assert(SubUI:GetFlag("owned")==true)
win:Destroy()
print("PASS ownership, rollback, lazy activation, custom containment, selection guards and global routing")
