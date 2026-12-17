local win=SubUI:CreateWindow({Name="Routes",Animations=false})
local tab=win:CreateTab("Controls")
local a, b, c, events
events={}
a=tab:CreateKeybind({Flag="a",Default="F",OnActivated=function()
    a:Destroy()
    c:Destroy()
    table.insert(events,"a")
end})
b=tab:CreateKeybind({Flag="b",Default="F",OnActivated=function() table.insert(events,"b") end})
c=tab:CreateKeybind({Flag="c",Default="F",OnActivated=function() table.insert(events,"c") end})
local function key(sig,code) sig:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode=code},false) end
key(uisBegan,Enum.KeyCode.F)
assert(table.concat(events)=="ab", "snapshot dispatch")
local ctrl=true
services.UserInputService.IsKeyDown=function(_,k) return k==Enum.KeyCode.LeftControl and ctrl end
tab:CreateKeybind({Flag="combo",Default={key="Ctrl+G",mode="Hold"},OnActivated=function(state)
    table.insert(events,if state then "+" else "-")
end})
key(uisBegan,Enum.KeyCode.G)
ctrl=false
key(uisEnded,Enum.KeyCode.LeftControl)
assert(table.concat(events)=="ab+-","modifier release")
key(uisEnded,Enum.KeyCode.G)
assert(#events==4)

local m=win:_ensureInputModality()
m:SimulateInput({UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.zero},true)
m:SimulateInput({UserInputType=Enum.UserInputType.Touch})
local switches=0
local disconnect=m:OnChanged(function() switches+=1 end)
for i=1,100 do
    m:SimulateInput({UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.new(i%3,0)},true)
    m:SimulateInput({UserInputType=Enum.UserInputType.Gamepad1,Position=Vector2.new(0.15,0),KeyCode=Enum.KeyCode.Thumbstick1},true)
end
assert(switches==0)
m:SimulateInput({UserInputType=Enum.UserInputType.Keyboard})
assert(switches==1 and m:Get()=="MouseKeyboard")
disconnect()

local tip=win._tooltip
tip._style.touch="longpress"
local button=Instance.new("TextButton")
button.Parent=win._mainFrame
tip:Attach(button,"hint",{trigger="click"})
local touch={UserInputType=Enum.UserInputType.Touch, Position=Vector2.new(22,22)}
button.InputBegan:Fire(touch)
touch.Position=Vector2.new(22,44)
uisChanged:Fire(touch)
pumpTasks(0.6)
assert(not tip._frame.Visible and not tip._moveConn,"scroll cancelled")
button.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1})
uisBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(800,800)})
pumpTasks(0.6)
assert(not tip._frame.Visible,"outside cancelled pending")
button.InputBegan:Fire(touch)
pumpTasks(0.6)
assert(tip._frame.Visible and not tip._moveConn,"stationary long press")
tip:Hide(false)
local control=tab:CreateToggle({Title="Needle control",Flag="needle"})
local tabs={}
for i=1,12 do tabs[i]=win:CreateTab("Needle "..i) end
local box=win._searchBox
box:CaptureFocus()
box.Text="needle"
local header=descRole(win._searchPop,"SearchHeader")
assert(header and header.Visible,"overflow")
for i=1,12 do win._searchPortal:HandleKey(Enum.KeyCode.Down) end
win._searchPortal:HandleKey(Enum.KeyCode.Return)
assert(win._recentSearches[1].flag=="needle","overflow action")
box:CaptureFocus()
box.Text="Needle 12"
win._searchPortal:HandleKey(Enum.KeyCode.Return)
assert(win._recentSearches[1].tab==tabs[12])
tabs[12]:Remove()
assert(#win._recentSearches==1 and win._recentSearches[1].flag=="needle","recent tab removal")
win:RegisterCommand({Title="Fail",Callback=function() error("private") end})
win:OpenCommandPalette("Fail")
win._searchPortal:HandleKey(Enum.KeyCode.Return)
local log=win:GetDiagnostics()
assert(log[#log].error=="Command callback failed")
local entry=win._entriesByFlag.needle
entry.props=nil
win._pins.needle=true
win:_showFavorites()
entry.row.AbsolutePosition=Vector2.new(25,550)
local jumped=false
for _,child in ipairs(win._favPage:GetDescendants()) do
    if child:IsA("TextLabel") and child.Text==entry.label then
        child.Parent.MouseButton1Click:Fire()
        jumped=tab._page.CanvasPosition.Y>0
        break
    end
end
assert(jumped,"fallback scroll")
win:Destroy()
print("PASS hold and dispatch, 0 switches for 200 noise events, tooltip, search overflow and favorites")
