-- Run in a Roblox client with loadstring available. Pass the bundle source text
-- to the returned function. Unlike marker checks, this compiles and runs the UI.
return function(source: string)
    local chunk, compileError = loadstring(source, "@SubUI-smoke")
    assert(chunk, compileError)
    local SubUI = chunk()
    assert(typeof(SubUI) == "table", "Bundle must return the library")

    local window
    local ok, failure = xpcall(function()
        window = SubUI:CreateWindow({ Name = "SubUI load regression", Theme = "Original" })
        local tab = window:CreateTab("Regression")
        local group = tab:CreateGroup("Controls")
        local toggle = group:AddToggle("smoke_toggle", "Toggle", false)
        toggle:Set(true)
        assert(toggle:Get() == true, "Toggle must update its registered value")
        assert(window._mainFrame.Visible, "Created window must be visible")
        assert(window._gui.Parent ~= nil, "Created GUI must be parented")

        -- An immediate theme write must cancel an older animated color write.
        local binder = window._themeBinder
        local target = Instance.new("Frame")
        target.Parent = window._mainFrame
        binder:bind(target, "BackgroundColor3", "accent")
        binder:apply({ accent = Color3.fromRGB(255, 0, 0) }, true)
        binder:apply({ accent = Color3.fromRGB(0, 255, 0) }, false)
        task.wait(0.25)
        assert(target.BackgroundColor3 == Color3.fromRGB(0, 255, 0), "Immediate theme must survive the older tween")
    end, debug.traceback)
    if window then window:Destroy() end
    assert(ok, failure)
    return "Bundle compilation, window creation, toggle, and theme cancellation passed."
end
