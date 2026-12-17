-- Run with the component mock in tests/run-recovery.mjs.
local win = SubUI:CreateWindow({Name="UI performance", Animations=true})
local tabs = {}
for i=1,24 do tabs[i]=win:CreateTab({Title="Tab "..i, Icon="list"}) end
tabs[1]:Select(true)
local g = tabs[1]:CreateGroup({Title="Workload"})
g:SetFolded(false)
local idle = uisBegan:Count()
local fields = {}
for i=1,24 do fields[i]=g:CreateInput({Flag="editor"..i, Title="Editor", Multiline=true}) end
assert(uisBegan:Count()==idle, "idle multiline input listeners")
local box = fields[1]._textBox
box:CaptureFocus()
assert(box:IsFocused() and uisBegan:Count()==idle+1)
box.Text="submitted"
services.UserInputService.IsKeyDown=function(_,key) return key==Enum.KeyCode.LeftControl end
uisBegan:Fire({UserInputType=Enum.UserInputType.Keyboard, KeyCode=Enum.KeyCode.Return},true)
assert(not box:IsFocused() and fields[1]:Get()=="submitted" and uisBegan:Count()==idle)
fields[2]._textBox:CaptureFocus()
fields[2]:Destroy()
assert(uisBegan:Count()==idle, "focused editor cleanup")

local para=g:CreateParagraph({Title="Body",Text="Width and height"})
local log=g:CreateConsole({Title="Profile",MaxLines=200})
local measure, measures=services.TextService.GetTextSize, 0
services.TextService.GetTextSize=function(...) measures+=1; return measure(...) end
para._row.AbsoluteSize=Vector2.new(420,30)
measures=0
for i=1,120 do para._row.AbsoluteSize=Vector2.new(420,30+i) end
assert(measures==0,"height changes must not remeasure text")
para._row.AbsoluteSize=Vector2.new(300,150)
assert(measures==1,"width change must remeasure text")
services.TextService.GetTextSize=measure
pumpTasks(0.3)
local create, tweens=services.TweenService.Create, 0
services.TweenService.Create=function(...) tweens+=1; return create(...) end
for i=1,120 do tabs[1+i%24]:Select() end
assert(tweens>0 and tweens<=120*9,"only outgoing, incoming and page tweens")
print("PASS navigation tweens",tweens)
services.TweenService.Create=create
win:_showFavorites()
assert(win._favPage.Visible and not tabs[1]._page.Visible)
tabs[1]:Select(true)
assert(not win._favPage.Visible and tabs[1]._page.Visible)

local changes, event=0,nil
local sub=log:OnChanged(function(value,old,meta)
    changes+=1
    event={old,value,meta.Source}
end)
log:Info("<first>")
assert(changes==1 and log:Get()=="<first>" and event[1]=="" and event[2]=="<first>" and event[3]=="Programmatic")
sub:Disconnect()
sub:Disconnect()
renderStepped:Fire(1/60)
assert(log._body.Text:find("&lt;first&gt;",1,true))
local paints=0
log._body:GetPropertyChangedSignal("Text"):Connect(function() paints+=1 end)
for i=1,200 do log:Info("row "..i) end
renderStepped:Fire(1/60)
assert(paints==1 and changes==1)
tabs[2]:Select(true)
local frames=renderStepped:Count()
for i=1,600 do
    log:Info("entry "..i)
    renderStepped:Fire(1/60)
    assert(renderStepped:Count()==frames,"hidden console scheduled another render")
end
assert(paints==1 and log:Get():match("^entry 401\n") and log:Get():match("entry 600$"))
log:SetMaxLines(10)
assert(log:Get():match("^entry 591\n"))
win:SetTheme("Porcelain")
tabs[1]:Select(true)
assert(paints==2 and log._body.Text:match("entry 600$"))
log:Clear()
assert(log:Get()=="" and log._body.Text=="")
log:SetMaxLines(20)
log:Set("one\ntwo")
assert(log:Get()=="one\ntwo" and log._body.Text==log:Get())
local refs=setmetatable({}, {__mode="v"})
local function subscribe(i)
    local payload={i}
    refs[i]=payload
    log:OnChanged(function() return payload end):Disconnect()
end
for i=1,500 do subscribe(i) end
collectgarbage("collect")
assert(next(refs)==nil,"disconnected callbacks retained")
local active=log:OnChanged(function() end)
tabs[2]:Select(true)
local visible=tabs[1]._page:GetPropertyChangedSignal("Visible")
local original=visible:Count()
log:Info("pending")
renderStepped:Fire(1/60)
log:Destroy()
assert(not active.Connected and visible:Count()==original)
win:Destroy()
assert(renderStepped:Count()==0 and uisBegan:Count()==0)
print("PASS console buffering, retention, input and layout cleanup")
