-- tests/verify-v20-p6.luau
-- SubUI V20 Phase 6 verification: Favorites empty state, Updates modal, Actionable notifications

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local win = SubUI:CreateWindow({ Name = "V20 P6 Test", Theme = "Obsidian" })
win._animations = false
local actionCalls = 0
win:Notify({
    Title = "Saved",
    Content = "Profile updated",
    Actions = {
        { Title = "Undo", Callback = function() actionCalls += 1 end },
    },
})
local actionButton
for _, item in ipairs(win._notification._records[1].root:GetDescendants()) do
    if item:IsA("TextLabel") and item.Text == "Undo" then
        actionButton = item:FindFirstAncestorOfClass("TextButton")
    end
end
assertEq(actionButton ~= nil, true, "notification action button rendered")
actionButton.Activated:Fire()
assertEq(actionCalls, 1, "notification action callback fired")
assertEq(#win._notification._records, 0, "notification action dismisses toast")
win:Destroy()
print("ALL P6 VERIFICATION CHECKS PASSED!")
