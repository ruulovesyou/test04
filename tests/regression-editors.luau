local win=SubUI:CreateWindow({Name="Editors",Animations=false})
local tab=win:CreateTab("Inputs")
local tags=tab:CreateTagInput({Flag="tags",Default={"one"},MaxTags=1})
local box=tags._textBox
for _,value in ipairs({"one","more","   "}) do
    box:CaptureFocus()
    box.Text=value
    box:ReleaseFocus(true)
    assert(box.Text==value and #tags:Get()==1 and descRole(tags._row,"ValidationError").Visible,"tag rejection")
end
assert(not pcall(function() tab:CreateTagInput({Flag="invalid",MaxTags=0}) end))
local dual=tab:CreateSlider({Flag="range",Mode="Range",Min=0,Max=100,Default={0,100}})
for _,pair in ipairs({{"MinInput","-5","0"},{"MaxInput","200","100"}}) do
    local field=descRole(dual._row,pair[1])
    field:CaptureFocus()
    field.Text=pair[2]
    field:ReleaseFocus(true)
    assert(field.Text==pair[3],"canonical range text")
end
win._registry._pendingValues.tint__alpha=0.63
local cp=tab:CreateColorPicker({Flag="tint",Default="#00FF00",Alpha=0.2,StyleOverrides={opacity="enabled",format="HSV"}})
assert(cp:GetAlpha()==0.63 and cp._swatch.BackgroundTransparency==1-0.63,"hydrated alpha")
cp:SetAlpha(0.476)
assert(cp:GetAlpha()==0.48 and win:Get("tint__alpha")==0.48)
cp._swatch.MouseButton1Click:Fire()
local body=win._popover._popBody
local function field(k) return assert(descRole(body,k.."Input"),k.." unavailable") end
local function enter(k,v)
    local f=field(k)
    f:CaptureFocus()
    f.Text=v
    f:ReleaseFocus(true)
end
enter("S","0")
assert(field("H").Text=="120","grayscale hue")
enter("H","225")
enter("S","70")
enter("V","0")
assert(field("H").Text=="225" and field("S").Text=="70","black state")
enter("S","bad")
assert(field("S").Text=="70")
cp:Set("#FF0000",0.75)
assert(field("H").Text=="0" and field("S").Text=="100" and field("V").Text=="100" and field("A").Text=="75","open editor")
win._popover:Close()
cp:SetAlpha(0.2)
local rgb=tab:CreateColorPicker({Flag="rgb",Default="#123456",StyleOverrides={format="RGB"}})
rgb._swatch.MouseButton1Click:Fire()
body=win._popover._popBody
enter("G","invalid")
assert(field("G").Text=="52")
win:Destroy()
print("PASS tag rejection, canonical endpoints, alpha hydration, achromatic HSV and RGB restoration")
