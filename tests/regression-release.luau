-- Run each probe independently so one failure cannot hide later regressions.
local failures = 0
local function probe(name, test)
    local w = SubUI:CreateWindow({Name="Release", Animations=false, Persist=false})
    local tab = w:CreateTab("Home")
    local g = tab:CreateGroup("Controls")
    local ok, err = pcall(test, w, g, tab)
    if not ok then failures += 1; print("FAILED",name,err) end
    w:Destroy()
end
probe("window options and category",function(w)
    assert(not w._animations)
    assert(w:CreateCategory({Title="Reader"}):CreateTab("Page"))
end)
probe("independent manual flags",function(w,g)
    local one = g:CreateToggle({Title="First",Flag="first"})
    local two = g:CreateToggle({Title="Second",Flag="second"})
    one:Set(true)
    assert(not two:Get())
    one:Remove()
    assert(w._registry:getSpec(one._flag)==nil)
end)
probe("callback silence",function(w,g)
    local calls = 0
    local cb = function() calls += 1 end
    local list = {
        {g:CreateToggle({Flag="t",Callback=cb}),true},
        {g:CreateCheckbox({Flag="c",Callback=cb}),true},
        {g:CreateSelection({Mode="Segmented",Flag="s",Options={"a","b"},Callback=cb}),"b"},
        {g:CreateSlider({Flag="v",Callback=cb}),5},
        {g:CreateSlider({Mode="Range",Flag="d",Callback=cb}),{3,15}},
        {g:CreateInput({Flag="i",Callback=cb}),"hello"},
        {g:CreateDropdown({Flag="o",Options={"a","b"},Callback=cb}),"b"},
        {g:CreateKeybind({Flag="k",Callback=cb}),"F7"},
    }
    for _,pair in ipairs(list) do pair[1]:Set(pair[2],true) end
    assert(calls==0, tostring(calls).." unwanted callbacks")
    assert(list[6][1]._textBox.Text=="hello")
end)
probe("dynamic progress range and status",function(w,g)
    local p=g:CreateProgress({Flag="goal",Max=10})
    p:SetRange(20,40)
    p:Set(35)
    assert(p:Get()==35 and p.value==35)
    assert(g:CreateStatus({Text="Ready",Active=true}):Get()=="Ready")
end)
probe("option binding ownership",function(w,g)
    local r=g:CreateSelection({Mode="Radio",Flag="r",Options={"a","b"}})
    local n=#w._themeBinder._bindings
    for i=1,20 do r:Set(if i%2==0 then "a" else "b") end
    assert(#w._themeBinder._bindings==n)
end)
probe("transaction validation",function(w,g)
    local s=g:CreateSlider({Flag="step",Min=0,Max=12,Step=3})
    local t=g:CreateCheckbox({Flag="ok"})
    assert(not w:Transaction(function(tx) tx:Set("ok",true); tx:Set("step",100) end))
    assert(not t:Get())
    assert(w:Transaction(function(tx) tx:Set("step",5) end))
    assert(s:Get()==6)
end)
probe("live options",function(w,g)
    local d=g:CreateDropdown({Mode="Multi",Flag="fruit",Options={"a","b"},Default={"a"}})
    local snapshot=d:Get()
    snapshot[1]="b"
    assert(d:Get()[1]=="a")
    d._trigger.MouseButton1Click:Fire()
    d:Refresh({"b"})
    assert(w._popover._anchor~=d._trigger)
end)
probe("nested reset",function(w,g)
    local child=g:CreateNested({Tabs={"A","B"}}):GetTab("A")
    local x=child:CreateToggle({Flag="nested"})
    x:Set(true)
    g:ResetControls()
    assert(x:Get())
    g:ResetControls({IncludeNested=true})
    assert(not x:Get())
end)
probe("Priority Dropdown",function(w,g)
    local calls=0
    local p=g:CreateDropdown({Flag="order", Priority=true, Options={"a","b"},Callback=function() calls+=1 end})
    p:Set({"b","a"})
    assert(calls==1)
end)
probe("toast handle",function(w)
    local t=SubUI:Notify({Content="Saved",Persistent=true})
    assert(t.IsActive())
    t.Dismiss()
    assert(not t.IsActive())
end)
probe("single tour completion",function(w)
    local n=0
    local t=w:StartTour({{Title="Step"}},{OnFinish=function() n+=1 end})
    t:Next()
    t:Next()
    t:Cancel()
    assert(n==1)
end)
probe("glyph and image metadata",function(w)
    local icon=SubUI.Icons.create("settings",{Role="prominent"})
    assert(icon.Size.X.Offset==20 and icon.Role==nil)
    icon:Destroy()
end)
probe("late tab navigation",function(w,g,tab)
    local nav=w:EnableKeyboardNavigation()
    local second=w:CreateTab("Later")
    assert(table.find(nav:GetCandidates(),second._navBtn))
    nav:SetFocus(second._navBtn)
    second:Remove()
    assert(nav:GetFocused()==nil)
end)
probe("SDK state and cleanup",function(w,g)
    local current, destroyed
    SubUI:RegisterComponent({kind="AuditLabel",flagSpec=function(p)
        return {flag=p.Flag, type="text", default="initial"}
    end, mount=function(ctx)
        local root=Instance.new("TextLabel")
        root.Parent=ctx.parent
        return {root=root,update=function(value) current=value; root.Text=value end,destroy=function() destroyed=true end}
    end})
    local item=g:CreateCustom("AuditLabel",{Flag="sdk"})
    item:Set("updated")
    assert(current=="updated","view missed update")
    item:Destroy()
    assert(destroyed and w._registry:getSpec("sdk")==nil)
end)
probe("notification colon calls",function(w)
    local msg=w:Notify({Content="Progress",ProgressBar=true,Persistent=true})
    msg:SetProgress(0.6)
    msg:Dismiss()
    assert(not msg:IsActive())
end)
probe("settings pages",function(w)
    assert(w:GetConfigManager())
    w:OpenSettings("Configs")
    assert(w._popover._settingsTab=="Configs")
    w._popover:Close()
    w:OpenUpdates()
    assert(w._popover._popBody)
    assert(descRole(w._popover._popBody,"VersionSelector"))
end)
probe("container ownership and lock state",function(w,g)
    local row = g:CreateContainer({Direction="Horizontal"})
    local a = row:CreateCheckbox({Flag="rowA"})
    local b = row:CreateCheckbox({Flag="rowB"})
    w:SetControlDisabled("rowB",true)
    assert(b.Locked)
    b:Unlock()
    assert(not b.Locked)
    row:Destroy()
    assert(g._container.Parent and not w._registry:getSpec("rowB"))
    assert(g:CreateToggle({Flag="after"}):Get()==false)
end)
probe("button disabled state and lock use one path",function(w,g)
    local b = g:CreateButton({Flag="runNow",Disabled=true})
    assert(b.Locked)
    b:SetDisabled(false)
    assert(not b.Locked and not w._entriesByFlag.runNow._disabledOverlay.Visible)
    b:SetDisabled(true)
    assert(b.Locked)
    b:Unlock()
    assert(not b.Locked)
end)
probe("display row IDs stay independent",function(w,g)
    local a, b = g:CreateStat(), g:CreateStat()
    assert(a._flag ~= b._flag)
    local first, second = g:CreateConsole(), g:CreateConsole()
    assert(first._flag ~= second._flag)
end)
probe("table factory lifecycle",function(w,g)
    local opts={"A","B"}
    local handles={
        g:CreateParagraph({Title="Title",Text="Body"}),g:CreateDropdown({Flag="ad",Default="A",Options=opts}),
    g:CreateDropdown({Flag="am",Mode="Multi",Default={"A"},Options=opts}),g:CreateToggle({Flag="at",Default=true}),
    g:CreateCheckbox({Flag="ac",Default=true}),g:CreateSelection({Mode="Segmented",Flag="as",Default="A",Options=opts}),
    g:CreateInput({Flag="ai",Default="Hi"}),g:CreateInput({Mode="Number",Flag="an",Default=1,Min=0,Max=4}),
    g:CreateInput({Mode="Stepper",Flag="astep",Default=2,Min=1,Max=4}),g:CreateProgress({Flag="apr",Default=1,Max=4}),
    g:CreateStatus({Flag="ast",Text="Ready"}),g:CreateSlider({Flag="asl",Default=1,Max=4}),
    g:CreateSlider({Mode="Range",Flag="adu",Default={1,2},Max=4}),g:CreateColorPicker({Flag="acl",Default="#778899"}),
    g:CreateKeybind({Flag="ak",Default="F7"}),g:CreateButton({Flag="ab",ButtonText="Run",Callback=function() end}),
    g:CreateSelection({Mode="Radio",Flag="ar",Default="A",Options=opts}),g:CreateCheckbox({Mode="Group",Flag="acg",Default={"A"},Options=opts}),
    g:CreateDropdown({Flag="apl",Priority=true,Options=opts}),
    }
    for i=1,19 do
        local handle = handles[i]
        assert(handle and handle.Destroy and handle.Lock and handle.Unlock,tostring(i))
        handle:Destroy()
    end
end)
probe("direct studio removal cancels the draft",function(w)
    local session=w:OpenThemeStudio()
    session.Tab:Remove()
    assert(not w._studio)
    local nextStudio=w:OpenThemeStudio()
    assert(nextStudio~=session)
    nextStudio:Cancel()
end)
assert(failures==0,tostring(failures).." failed public API probes")
