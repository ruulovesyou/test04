local win=SubUI:CreateWindow({Name="Gesture",Animations=false})
local tab=win:CreateTab("Controls")
local uis=services.UserInputService
local function pointer(x,kind)
    return {UserInputType=kind or Enum.UserInputType.Touch,Position=Vector2.new(x,25)}
end
for i,mode in ipairs({"Single","Range"}) do
    local control=tab:CreateSlider({Flag="t"..i,Mode=mode,Min=0,Max=100,Default=if i==1 then 0 else {0,100}})
    local track,rail=descRole(control._row,"Track"),descRole(control._row,"Rail")
    rail.AbsolutePosition=Vector2.zero
    rail.AbsoluteSize=Vector2.new(100,30)
    local function value() return if i==1 then control:Get() else control:Get()[1] end
    local touch=pointer(20)
    track.InputBegan:Fire(touch)
    uisChanged:Fire(pointer(99,Enum.UserInputType.MouseMovement))
    uisEnded:Fire(touch)
    assertEq(value(),20,"click")
    touch=pointer(30)
    track.InputBegan:Fire(touch)
    rail.AbsoluteSize=Vector2.new(50,30)
    touch.Position=Vector2.new(35,25)
    uisChanged:Fire(touch)
    uisEnded:Fire(touch)
    assertEq(value(),35,"last sample geometry")
    touch=pointer(5)
    track.InputBegan:Fire(touch)
    uis.WindowFocusReleased:Fire()
    renderStepped:Fire(1/60)
    assertEq(value(),35,"aborted frame")
end
local drag=fixtureRequire("src/utility/drag")
local handle,target=Instance.new("Frame"),Instance.new("Frame")
local ends,aborts=0,0
local options={onEnd=function() ends+=1 end,onCancel=function() aborts+=1 end}
for _,cleanup in ipairs({drag.makeDraggable(handle,target,options)}) do
    local function fire(cancel)
        local press=pointer(0)
        handle.InputBegan:Fire(press)
        press.Position=Vector2.new(40,30)
        uisChanged:Fire(press)
        renderStepped:Fire(1/60)
        if cancel then uis.WindowFocusReleased:Fire() else uisEnded:Fire(press) end
    end
    fire(true)
    assert(ends==0 and aborts==1 and target.Position.X.Offset==0)
    fire(false)
    assert(ends==1 and target.Position.X.Offset==40)
    cleanup()
    local release=drag.makeResizable(handle,target,Vector2.new(20,20),options)
    fire(true)
    assert(ends==1 and aborts==2 and target.Size.X.Offset==380)
    fire(false)
    assert(ends==2 and target.Size.X.Offset==420)
    release()
end
local color=tab:CreateColorPicker({Flag="color",Default="#FFFFFF"})
color._swatch.MouseButton1Click:Fire()
local sv=descRole(win._popover._popBody,"SVBox")
local old=color:Get()
sv.InputBegan:Fire(pointer(230))
uis.WindowFocusReleased:Fire()
renderStepped:Fire(0.016)
assert(color:Get()==old,"stale color frame")
local press=pointer(240)
sv.InputBegan:Fire(press)
uisEnded:Fire(press)
assert(color:Get()~=old,"color release")
win:Destroy()
print("PASS click, final geometry, touch gating, drag and resize cancellation, picker flush")
