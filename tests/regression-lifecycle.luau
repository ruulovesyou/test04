for n=1,12 do
    local win=SubUI:CreateWindow({Name="Loop",Animations=false})
    local row=win:CreateTab("T"):CreateToggle({Flag="x"})._row
    row.InputBegan:Fire({UserInputType=Enum.UserInputType.Touch,Position=Vector2.zero})
    win:Destroy()
    assertEq(uisBegan:Count()+uisChanged:Count()+uisEnded:Count(),0,"input leaks after cycle "..n)
    assertEq(renderStepped:Count(),0,"idle frame subscriptions")
    pumpTasks(5)
end
