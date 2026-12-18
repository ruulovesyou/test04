local w=SubUI:CreateWindow({Name="Themes",Animations=false})
local s=w:OpenThemeStudio()
assert(s:SetToken("text","#113355"))
w:SetTheme("Porcelain")
s:Cancel()
assert(w._themeBinder:palette().name=="Porcelain","stale cancel")
s=w:OpenThemeStudio()
assert(not s:SetToken("text",{R="bad",G=0,B=1}))
assert(not s:SetToken("text",{R=0/0,G=0,B=1}))
assert(s:AuditContrast().estimateOnly)
w:SetTheme("invalid")
assert(not s:Apply() and not s:SetToken("text","#222222"))
assert(w._themeName=="Original")
s:Cancel()
for _,name in ipairs(SubUI.Themes.list()) do
    local p=SubUI.Themes[name]
    p.text=nil
    assert(SubUI.Themes.get(name).text)
    local q=SubUI.Themes.resolve(name)
    q.text=nil
    assert(SubUI.Themes[name].text)
end
local cs=SubUI.ComponentStyle
cs.setComponent("toggle",{nested={x=1}})
cs.resolve(nil,"toggle").nested.x=42
assert(cs.resolve(nil,"toggle").nested.x==1)
cs.registerStyle("custom",{test=1})
w._namedStyles={custom={test=2}}
assert(cs.resolve(w,"toggle",{Style={Name="custom"}}).test==2)
local cycle={}
cycle.x=cycle
assert(not pcall(cs.registerStyle,"custom",cycle) and cs.getStyle("custom").test==1)
assert(cs.resolveDuration({duration=math.huge})==0.24)
assert(cs.resolveRadius(0/0,6).Offset==6 and cs.resolveTextSize(math.huge,11)==11)
local tb=fixtureRequire("src/utility/themeBinder").new()
local f=Instance.new("Frame")
local palette=SubUI.Themes.get("Porcelain")
tb:bind(f,"BackgroundColor3","text")
tb:apply(palette,false)
f.Parent=w._mainFrame
assert(f.BackgroundColor3==palette.text and #tb._bindings==1)
local rt=fixtureRequire("src/utility/runtime")
local advance=controlledTime()
rt.tween(f,rt.Presets.Spring,{BackgroundTransparency=0.6},true)
tb:apply(palette,true)
assert(rt.hasActiveTweens(f,"BackgroundTransparency") and not rt.hasActiveTweens(f,"BackgroundColor3"))
advance(1)
f:Destroy()
assert(#tb._bindings==0)
tb:destroy()
w:Destroy()
print("PASS preview ownership, palette isolation, reparenting, style validation")
