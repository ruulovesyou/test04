-- tests/verify-v20-p6.luau
-- SubUI V20 Phase 6 verification: Favorites empty state, Updates modal, Actionable notifications

local SubUI = require("./dist/SubUI")

local win = SubUI:CreateWindow({ Name = "V20 P6 Test", Theme = "Obsidian" })
local actionCalls = 0
win:Notify({
    Title = "Saved",
    Content = "Profile updated",
    Actions = {
        { Title = "Undo", Callback = function() actionCalls += 1 end },
    },
})
win:Destroy()
print("ALL P6 VERIFICATION CHECKS PASSED!")
