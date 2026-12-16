local win = SubUI:CreateWindow({ Name = "Icon Role Regression", Animations = false })
local tab = win:CreateTab("Icons")
local group = tab:CreateGroup("Icon controls")

local ok, button = pcall(function()
    return group:CreateButton({
        Title = "Role metadata",
        Icon = "settings",
        ButtonText = "Ready",
    })
end)
assert(ok and button ~= nil, "icon Role metadata must not reach ImageLabel")

local okNotification = pcall(function()
    win:Notify({ Title = "Role metadata", Content = "Notification icon", Persistent = true })
end)
assert(okNotification, "notification icon Role metadata must not reach ImageLabel")

win:Destroy()
print("ICON ROLE REGRESSION PASSED")
