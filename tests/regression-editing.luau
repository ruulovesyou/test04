local win=SubUI:CreateWindow({Name="Editing",Animations=false})
local tab=win:CreateTab("Input")
local masked=tab:CreateInput({Flag="masked",Default="A🐈猫Z",Password=true})
local box=masked._textBox
local dot="•"
box:CaptureFocus()
box.CursorPosition,box.SelectionStart=10,4
box.Text=dot.."😸"..dot
assert(box.Text==string.rep(dot,3) and box.CursorPosition==7,"mask caret")
box:ReleaseFocus(true)
assert(masked:Get()=="A😸Z","selection replacement")
box:CaptureFocus()
box.CursorPosition,box.SelectionStart=7,-1
box.Text=dot..dot
box:ReleaseFocus(true)
assert(masked:Get()=="AZ","multibyte deletion")
box:CaptureFocus()
box.CursorPosition=4
box.Text=dot.."猫"..dot
box:ReleaseFocus(true)
assert(masked:Get()=="A猫Z","mid-string insert")
local step=tab:CreateInput({Flag="step",Mode="Stepper",Default=3,Min=0,Max=5,Validate=function(n) return n<=3 end})
descRole(step._boxFrame,"Plus").MouseButton1Click:Fire()
assert(step:Get()==3 and step._errorRow.Visible,"step validation")
descRole(step._boxFrame,"Minus").MouseButton1Click:Fire()
assert(step:Get()==2 and not step._errorRow.Visible)
local area=tab:CreateInput({Flag="area",Multiline=true})
area._textBox.Focused:Fire()
area._textBox.Text="uncommitted"
services.UserInputService.IsKeyDown=function() return true end
uisBegan:Fire({KeyCode=Enum.KeyCode.Return,UserInputType=Enum.UserInputType.Keyboard},true)
assert(area:Get()=="", "stale multiline focus")
local input=tab:CreateInput({Flag="scrub",Mode="Number",Scrubbable=true,Default=10})
local press={UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.zero}
input._boxFrame.InputBegan:Fire(press)
uisChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.new(36,0)})
services.UserInputService.WindowFocusReleased:Fire()
renderStepped:Fire(0.016)
uisEnded:Fire(press)
assert(input:Get()==10, "focus-loss scrub")
local instance=fixtureRequire("src/utility/instance")
local ancestor=input._boxFrame
assert(instance.isInteractive(input._textBox))
instance.setBlocked(ancestor,true)
assert(not instance.isInteractive(input._textBox))
instance.setBlocked(ancestor,false)
ancestor.Interactable=false
assert(not instance.isInteractive(input._textBox))
ancestor.Interactable=true
win._gui.Enabled=false
assert(not instance.isInteractive(input._textBox))
win._gui.Enabled=true
local advance=controlledTime()
local calls=0
local auto=tab:CreateInput({Flag="auto",Mode="Autocomplete",Suggestions=function(q)
    calls+=1
    if q=="a" then task.wait(0.5) end
    return {q.."!"}
end})
local edit=auto._textBox
edit:CaptureFocus()
edit.Text="a"
advance(0.15)
assert(calls==1)
for i=1,20 do edit.Text="b"..i end
advance(0.05)
assert(calls==1 and not auto._results.Visible)
assert(auto:GetSuggestions("manual")[1]=="manual!")
advance(0.1)
assert(calls==3 and auto._matches[1]=="b20!")
advance(0.6)
assert(auto._matches[1]=="b20!")
edit.Text="gone"
auto:Destroy()
advance(0.5)
assert(calls==3)
win:Destroy()
print("PASS UTF-8 selection and deletion, validation, focus, ancestors, 20 edits coalesced")
