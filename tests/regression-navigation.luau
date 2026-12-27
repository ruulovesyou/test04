local w=SubUI:CreateWindow({Name="Access",Animations=false})
local tab=w:CreateTab("First")
local g=tab:CreateGroup("Test")
local t=g:CreateToggle({Flag="before"})
local nav=w:EnableKeyboardNavigation()
local after=g:CreateButton({Title="After",Flag="after"})
local function find(row)
    for _,v in ipairs(nav:GetCandidates()) do if v:IsDescendantOf(row) then return v end end
    error("missing row target")
end
local first=find(t._row)
local second=find(after._row)
local function key(name,shift)
    return nav:HandleInput({KeyCode={Name=name},Shift=shift})
end
nav:SetFocus(first)
assert(key("Return") and t:Get(), "step 17")
assert(key("ButtonX") and w._pins.before, "step 18")
local other=w:CreateTab("Next")
assert(key("ButtonR1") and other._selected, "step 20")
assert(key("ButtonL1") and tab._selected, "step 21")
nav:SetFocus(second)
local uis=services.UserInputService
local old=uis.IsKeyDown
uis.IsKeyDown=function(_,keyCode) return keyCode==Enum.KeyCode.LeftShift end
assert(key("Tab") and nav:GetFocused()==first, "step 26")
uis.IsKeyDown=old
local a,b,c=Instance.new("TextButton"),Instance.new("TextButton"),Instance.new("TextButton")
for _,v in ipairs({a,b,c}) do v.Parent=w._mainFrame; v.Size=UDim2.fromOffset(10,10) end
a.AbsolutePosition,b.AbsolutePosition,c.AbsolutePosition=Vector2.new(1000,1000),Vector2.new(1000,1030),Vector2.new(1030,1000)
nav:RegisterGroup(w._scope,{a,b,c})
nav:SetFocus(a)
uisChanged:Fire({KeyCode=Enum.KeyCode.Thumbstick1,Position=Vector2.new(0.8,0)})
assert(nav:GetFocused()==c,"stick right")
uisChanged:Fire({KeyCode=Enum.KeyCode.Thumbstick1,Position=Vector2.zero})
nav:SetFocus(a)
assert(key("Right") and nav:GetFocused()==c, "step 33")
nav:SetFocus(first)
local pm=w._popover
local field
pm:Open("Outer",first,"outer",220,110,function(root)
    field=Instance.new("TextBox")
    field.Parent=root
end)
assert(#nav._overlayStack==1 and not table.find(nav:GetCandidates(),first), "step 41")
nav:SetFocus(field)
pm:Open("Nested",field,"nested",120,80,function() end,nil,{nested=true})
assert(#nav._overlayStack==2, "step 44")
assert(key("ButtonB") and nav:GetFocused()==field, "step 45")
pm:Close()
assert(nav:GetFocused()==first and #nav._overlayStack==0, "step 47")
assert(key("ButtonY") and w._searchBox:IsFocused(), "step 48")
-- Topbar buttons registered in focus navigator
local cands = nav:GetCandidates()
assert(w._topbarButtons and #w._topbarButtons == 5, "topbar buttons stored")
for _, btn in ipairs(w._topbarButtons) do
    assert(table.find(cands, btn) ~= nil, "topbar button in candidates")
end
-- Tab responsive touch/narrow heights
local cat = w:CreateCategory("Cat")
local sub = cat:CreateTab("Sub")
assert(tab._navBtn.Size.Y.Offset == 36 and sub._navBtn.Size.Y.Offset == 32, "desktop nav heights")
w:SetTouch(true)
assert(tab._navBtn.Size.Y.Offset == 44 and sub._navBtn.Size.Y.Offset == 40, "touch nav heights")
w:SetTouch(false)
assert(tab._navBtn.Size.Y.Offset == 36 and sub._navBtn.Size.Y.Offset == 32, "restored desktop nav heights")
-- Porcelain status contrast >= 4.5:1 against pop (#FFFFFF)
local themeTools = fixtureRequire("src/utility/themeTools")
local porcelain = fixtureRequire("src/themes/porcelain")
assert(themeTools.contrastRatio(porcelain.statusActive, porcelain.pop) >= 4.5, "porcelain statusActive contrast")
assert(themeTools.contrastRatio(porcelain.statusError, porcelain.pop) >= 4.5, "porcelain statusError contrast")
w:Destroy()
print("PASS late rows, spatial keys, shortcuts and nested focus restoration")
