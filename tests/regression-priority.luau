local win=SubUI:CreateWindow({Name="Drop",Animations=true})
local dd=win:CreateTab("Order"):CreateDropdown({Flag="order",Priority=true,Options={"one","two","three"},Default={"one","two","three"}})
local advance=controlledTime()
dd._trigger.MouseButton1Click:Fire()
advance(1)
local function drop(back)
    local body=win._popover._popBody
    local btn=descRole(body,"Opt_1")
    btn.Parent.AbsoluteSize=Vector2.new(200,130)
    for i=1,3 do descRole(body,"Opt_"..i).AbsolutePosition=Vector2.new(0,20+(i-1)*30) end
    local press={UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(0,24)}
    btn.InputBegan:Fire(press)
    uisChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.new(0,118)})
    if back then
        uisChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.new(0,20)})
    end
    uisEnded:Fire(press)
    return btn
end
drop(true)
advance(0.5)
assert(table.concat(dd:Get(),",")=="one,two,three","return across two ranks")
local btn=drop()
dd:Set({"two","one","three"})
advance(0.5)
assert(table.concat(dd:Get(),",")=="two,one,three","stale snap")
btn=drop()
fixtureRequire("src/utility/runtime").cancelTweens(btn)
advance(0.5)
assert(table.concat(dd:Get(),",")=="two,one,three","cancelled snap")
drop()
advance(0.5)
assert(table.concat(dd:Get(),",")=="one,three,two","finished snap")
win:Destroy()
print("PASS changed value, cancelled and completed priority drop")
