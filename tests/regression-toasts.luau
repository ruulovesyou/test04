local w=SubUI:CreateWindow({Name="Toasts",Animations=false})
local stack=w._notification
local t=w:Notify({Title="Notice",Content=string.rep("word ",16),Duration=1,ProgressBar=true})
local one=stack._records[1]
local before=one.height
t:SetProgress(0.4)
w:Notify({Title="Actions",Actions={{Title="Apply change"},{Title="Cancel changes"},{Title="Dismiss"}}})
pumpTasks(0.5)
local newCamera=Instance.new("Camera")
newCamera.ViewportSize=Vector2.new(190,220)
workspaceSvc.CurrentCamera=newCamera
assert(stack._holder.Size.X.Offset==150 and one.height>before,"resize on new camera")
assert(one.rendering.progressFill.Size.X.Scale==0.4)
local actions=stack._records[2].rendering.actions
assert(actions[2].button.Position.Y.Offset>0 and actions[2].button.Size.Y.Offset>=26)
assert(stack._holder.ScrollingEnabled and stack._holder.CanvasSize.Y.Offset>180 and stack._holder.Size.Y.Offset<=180)
camera.ViewportSize=Vector2.new(1000,900)
assert(stack._holder.Size.X.Offset==150,"old camera")
newCamera.ViewportSize=Vector2.new(1200,900)
assert(stack._holder.Size.X.Offset==300 and one.height==before and not stack._holder.ScrollingEnabled)
pumpTasks(0.51)
assert(not t:IsActive(),"timer was restarted by remeasurement")
w:Destroy()
print("PASS notification camera rebinding, wrapping, overflow, progress and timer")
