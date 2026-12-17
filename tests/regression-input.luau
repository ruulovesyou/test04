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
check("typing must not toggle the window", function()
    box:CaptureFocus()
    key(Enum.KeyCode.Q,false)
    assert(win._mainFrame.Visible,"window hidden by typing")
end)
win:SetVisible(true)
check("processed Ctrl+K must not steal focus", function()
    box:CaptureFocus()
    services.UserInputService.IsKeyDown = function(_,code) return code == Enum.KeyCode.LeftControl end
    key(Enum.KeyCode.K,true)
    assert(box:IsFocused(),"focus moved")
end)
check("main search must keep an interactive ancestor chain", function()
    win._searchBox:CaptureFocus()
    win._searchBox.Text = "Comment"
    assert(win._searchPop.Visible,"results did not open")
    local p = win._searchBox
    while p do
        assert(p.Interactable ~= false, p.Name .. " blocks typing")
        p = p.Parent
    end
end)
win._searchBox:ReleaseFocus()
win:SetVisible(true)
check("zero-result escape",function()
    win._searchBox:CaptureFocus()
    win._searchBox.Text="zzmissing"
    key(Enum.KeyCode.Escape,true)
    assert(not win._searchBox:IsFocused() and not win._searchPop.Visible)
end)
win:SetVisible(true)
check("filter owns processed navigation, space stays text",function()
    local dd=group:CreateDropdown({Flag="route",Multi=true,Options={"Green tea","Green apple"},Search=true})
    dd._trigger.MouseButton1Click:Fire()
    pumpTasks(0.3)
    local filter
    for _, child in ipairs(win._popover._popBody:GetDescendants()) do
        if child:IsA("TextBox") then assert(not filter); filter = child end
    end
    assert(filter, "dropdown filter missing")
    filter:CaptureFocus()
    filter.Text="Green"
    key(Enum.KeyCode.Down,true)
    key(Enum.KeyCode.Space,true)
    assert(#dd:Get()==0)
    filter.Text="apple"
    key(Enum.KeyCode.Down,true)
    key(Enum.KeyCode.Return,true)
    assert(dd:Get()[1]=="Green apple")
    key(Enum.KeyCode.Escape,true)
    pumpTasks(0.4)
    assert(not filter:IsFocused())
end)
win:SetVisible(true)
check("clicking listening key cancels exactly once",function()
    local kb=group:CreateKeybind({Flag="listen", Default="F"})
    local display=kb._keyDisplay
    display.MouseButton1Click:Fire()
    assert(win._capturingKey)
    uisBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position=display.AbsolutePosition},true)
    display.MouseButton1Click:Fire()
    assert(not win._capturingKey and kb:Get().key=="F")
end)
check("outside editor is unrelated to local dimming",function()
    local foreign=Instance.new("TextBox")
    foreign.Parent=playerGui
    foreign:CaptureFocus()
    win._popover:SetExternalDimming(0.6)
    assert(foreign:IsFocused())
    win._popover:SetExternalDimming(nil)
    foreign:Destroy()
end)
win:Destroy()
assert(failures==0,tostring(failures).." failed probes")
