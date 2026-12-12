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
check("reserved width and hidden hitbox",function()
    local t=group:CreateToggle({Flag="star"})
    local button=t._rowMeta.favBtn
    local label=button.Parent:FindFirstChild("NameRegion")
    assert(label.Position.X.Offset>=button.Size.X.Offset and not button.Interactable and not button.Visible)
    t._row.MouseEnter:Fire()
    assert(button.Visible and button.Interactable)
    t._row.MouseLeave:Fire()
    assert(not button.Visible and not button.Active and label.Position.X.Offset>=button.Size.X.Offset)
end)
check("opt-out from config",function()
    group:CreateToggle({Flag="localonly", Persist=false})
    assert(not win._registry:isPersistent("localonly"),"toggle registered as persistent")
end)
local changes = 0
local multi = group:CreateDropdown({Flag="multi",Multi=true,Options={"A","B"},Default={"A","B"},persist=false,Callback=function() changes+=1 end})
check("multi refresh callback",function()
    changes=0
    multi:Refresh({"A"})
    assert(#multi:Get()==1 and changes==1,"callback count "..changes)
end)
check("refresh preserves opt-out",function()
    assert(not win._registry:isPersistent("multi"),"refresh registered as persistent")
end)
win:Destroy()
assert(failures==0,tostring(failures).." failed probes")
