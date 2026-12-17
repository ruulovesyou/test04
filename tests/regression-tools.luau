local win = SubUI:CreateWindow({Name="Tools", Animations=false})
win._animations = false
local tab = win:CreateTab("Home")
local group = tab:CreateSection("Review")
win:_showFavorites()
local empty = false
for _, child in ipairs(win._favPage:GetDescendants()) do
    if child:IsA("TextLabel") and child.Text == "No favorites yet" then empty = true end
end
assert(empty, "missing initial Favorites empty state")
tab:Select()
local toggle = group:CreateToggle({Flag="preview", Title="Preview"})
local before = win:Snapshot()
local live = tab:CreateLivePreview({Flags={"preview"}, Format=function(v) return if v.preview then "Open" else "Closed" end})
local history = tab:CreateHistoryPanel({Flags={"preview"}})
toggle:Set(true)
assert(live:Get() == "Open" and #history:Get() == 1)
local diff = tab:CreateDiffViewer({Before=before, After=win:Snapshot()})
assert(#diff:Get() == 1 and diff:Get()[1].Flag == "preview")
local compare = tab:CreateSnapshotCompare({Before=before})
compare:Capture()
assert(#compare:Get() == 1)
local badge = tab:CreateBadge({Title="Stage", Text="Draft"})
badge:Set("Ready")
assert(badge:Get() == "Ready")
local clicks = 0
local cmd = {Title="Mark complete", Callback=function() clicks += 1 end}
local hotbar = tab:CreateHotbar({Actions={cmd}})
hotbar.Buttons[1]._btn.MouseButton1Click:Fire()
local off = win:RegisterCommand(cmd)
win:OpenCommandPalette("mark")
uisBegan:Fire({UserInputType=Enum.UserInputType.Keyboard, KeyCode=Enum.KeyCode.Return}, true)
assert(clicks == 2, "palette uses existing focus owner")
off()
local crumbs = tab:CreateBreadcrumbs({Items={{Title="Home", Tab=tab},cmd}})
crumbs.Buttons[2]._btn.MouseButton1Click:Fire()
assert(clicks == 3)
local notes = {}
for i = 1, 6 do notes[i] = win:Notify({Title="Test",Content=tostring(i),Persistent=true}) end
assert(#win._notification._records == 4 and #win._notification._queue == 2)
notes[1].Dismiss()
assert(#win._notification._queue == 1 and notes[5].IsActive())
notes[6].Dismiss()
assert(#win._notification._queue == 0)
win:Destroy()
assert(not notes[5].IsActive())
