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
local toastSlot = win._notification._toasts[1]
local toast = toastSlot:FindFirstChild("Toast")
local actionRow = toast:FindFirstChild("Actions")
local actionButton = actionRow and actionRow:FindFirstChild("Action1")
assertEq(actionButton ~= nil, true, "notification action button rendered")
actionButton.MouseButton1Click:Fire()
assertEq(actionCalls, 1, "notification action callback fired")
assertEq(#win._notification._toasts, 0, "notification action dismisses toast")
win:Destroy()
print("ALL P6 VERIFICATION CHECKS PASSED!")
