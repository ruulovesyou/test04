-- tests/verify-modernization.luau
-- Headless regression & integration suite for SubUI Modernization Phases 1-4

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local passed = 0
local function check(name, fn)
    fn()
    passed += 1
    print("PASS\t" .. name)
end

-- 1. Exports parity (DEF-14)
check("SubUI.Components exports all modules", function()
    for _, key in ipairs({
        "Window", "Tab", "FavoritesView", "SearchPortal", "Group", "Container",
        "Toggle", "Checkbox", "CheckboxGroup", "RadioGroup", "Segmented",
        "Input", "Autocomplete", "TagInput", "Display", "ImageViewer",
        "ReviewTools", "Slider", "DualSlider", "Dropdown", "ColorPicker",
        "Keybind", "Button", "Paragraph", "Console", "Popover", "Tooltip",
        "Notification", "ComponentSettings", "SettingsModal", "ThemeStudio", "UpdatesModal",
    }) do
        assert(SubUI.Components[key] ~= nil, "Missing SubUI.Components." .. key)
    end
end)

-- 2. Slot-scoped multi-window coexistence (DEF-07)
check("Multi-window coexistence via distinct SingletonKey", function()
    local w1 = SubUI:CreateWindow({ Name = "WinA", SingletonKey = "slot_a", ToggleKey = Enum.KeyCode.RightShift })
    local w2 = SubUI:CreateWindow({ Name = "WinB", SingletonKey = "slot_b", ToggleKey = Enum.KeyCode.F8 })
    assert(not w1.Unloaded and not w2.Unloaded, "Both windows should stay alive")
    w1:Destroy()
    w2:Destroy()
end)

-- 3. Phase 1-4 window, layout, roles, alpha, pooling, ring-buffer, ReviewTools, xpcall
check("Phases 1-4 component, layout, and lifecycle integration", function()
    local win = SubUI:CreateWindow({
        Name = "Modernization Lab",
        Theme = "Original",
        Animations = false,
        ToggleKey = Enum.KeyCode.RightShift,
    })

    -- DEF-16: Animations = false synced to runtime
    assertEq(SubUI.Utility.Runtime._motionEnabled(win._mainFrame), false, "Animations=false synced")
    win:SetAnimations(true)
    assertEq(SubUI.Utility.Runtime._motionEnabled(win._mainFrame), true, "SetAnimations(true) synced")

    -- DEF-18: SetToggleKey
    win:SetToggleKey(Enum.KeyCode.F9)
    assertEq(win._toggleKey, Enum.KeyCode.F9, "SetToggleKey updated _toggleKey")

    -- DEF-01: Short Curve hitbox is external; keep all eight resize handles.
    local main = win._mainFrame
    assertEq(win._resizeGrip.Parent, win._gui, "Short Curve hitbox stays outside WindowFrame")
    assertEq(win._resizeGrip.Size.X.Offset, 28, "Short Curve hitbox width")
    assertEq(#win._cornerResizeGrips + #win._edgeResizeGrips + 1, 8, "All eight resize directions remain installed")
    local curve = nil
    for _, child in ipairs(win._resizeGrip:GetChildren()) do
        if child:IsA("TextLabel") then curve = child; break end
    end
    assert(curve ~= nil, "Short Curve mark exists")
    assertEq(curve.TextTransparency, 0.5, "Short Curve default opacity is 50%")
    local baseCenterX = (main.Position.X.Offset + main.Size.X.Offset / 2) * win._scale
    local baseCenterY = (main.Position.Y.Offset + main.Size.Y.Offset / 2) * win._scale
    win:SetScale(0.8)
    assert(math.abs((main.Position.X.Offset + main.Size.X.Offset / 2) * win._scale - baseCenterX) <= 1, "Scaling preserves horizontal screen anchor")
    assert(math.abs((main.Position.Y.Offset + main.Size.Y.Offset / 2) * win._scale - baseCenterY) <= 1, "Scaling preserves vertical screen anchor")
    local stablePosition = main.Position
    win:SetScale(0.8)
    assertEq(main.Position, stablePosition, "Duplicate scale update does not move window")

    -- DEF-04: Two-column reflow on wide viewport
    local tab = win:CreateTab({ Title = "Main" })
    local secL = tab:CreateSection({ Title = "Left", Column = "Left" })
    local secR = tab:CreateSection({ Title = "Right", Column = "Right" })
    tab._page.AbsoluteSize = Vector2.new(800, 500)
    tab:Reflow()
    assert(tab._rightStack.Visible == true, "Right stack should be visible at 800px")
    assertEq(secL._panel.Parent, tab._leftStack, "Left section in leftStack")
    assertEq(secR._panel.Parent, tab._rightStack, "Right section in rightStack")

    -- DEF-14: Display / Paragraph role updates via handle:Update
    local prog = secL:CreateProgress({ Flag = "p.indet", Title = "Loading", Mode = "Indeterminate" })
    assertEq(prog._pctLabel.Text, "", "Indeterminate progress hides 0% readout")
    prog:Update({ Title = "Syncing" })
    assertEq(prog._pctLabel.Parent and SubUI.Utility.Instance.getRole(prog._row, "Label").Text, "Syncing", "Progress Update Title via role")

    local para = secL:CreateParagraph({ Flag = "p.para", Title = "Before", Text = "Body" })
    para:Update({ Title = "After" })
    assertEq(SubUI.Utility.Instance.getRole(para._row, "Label").Text, "After", "Paragraph Update Title via role")

    -- DEF-11: Console ring buffer
    local con = secL:CreateConsole({ Flag = "p.con", Title = "Log", MaxLines = 3, Timestamps = false })
    con:Append("L1")
    con:Append("L2")
    con:Append("L3")
    con:Append("L4")
    assertEq(#con._rawLines == 0 or #con._rawLines <= 3, true, "Console respects MaxLines")

    -- DEF-13: ColorPicker Alpha persistence across Snapshot/Restore
    local cp = secR:CreateColorPicker({ Flag = "p.col", Title = "Tint", Default = Color3.fromRGB(255, 0, 0), Alpha = 0.4 })
    local snap = win:Snapshot()
    cp:SetAlpha(0.9)
    assertEq(math.round(cp:GetAlpha() * 10), 9, "SetAlpha updates alpha")
    win:Restore(snap)
    assertEq(math.round(cp:GetAlpha() * 10), 4, "Restore recovers saved ColorPicker alpha")

    -- DEF-14: Refresh alias on Selection/Checkbox/Dropdown
    local dd = secR:CreateDropdown({ Flag = "p.dd", Title = "Menu", Options = { "A", "B" }, Default = "A" })
    assert(typeof(dd.Refresh) == "function", "Dropdown has Refresh")
    local chkGrp = secR:CreateCheckbox({ Flag = "p.cg", Title = "Chips", Mode = "Group", Chips = true, Options = { "X", "Y" } })
    assert(typeof(chkGrp.Refresh) == "function", "CheckboxGroup has Refresh")

    -- DEF-14: ReviewTools uniform handles
    local hb = secR:CreateHotbar({ Actions = { { Title = "One", Callback = function() end } } })
    assertEq(hb:GetType(), "Hotbar", "Hotbar GetType")
    hb:Hide()
    assertEq(hb:IsVisible(), false, "Hotbar Hide/IsVisible")
    hb:Show()
    assertEq(hb:IsVisible(), true, "Hotbar Show/IsVisible")
    hb:Destroy()

    -- DEF-15: Touch mode expands row height >= 44
    win:SetTouch(true)
    assert(dd._row.Size.Y.Offset >= 44, "Touch mode expands componentRow height >= 44px")
    assertEq(win._resizeGrip.Active, false, "Mobile Mode disables the external corner resize input")
    for _, grip in ipairs(win._cornerResizeGrips) do
        assertEq(grip.btn.Active, false, "Mobile Mode disables corner resize input")
    end
    for _, grip in ipairs(win._edgeResizeGrips) do
        assertEq(grip.Active, false, "Mobile Mode disables edge resize input")
    end
    win:SetScale(0.8)
    win:SetTouch(false)
    for _, grip in ipairs(win._cornerResizeGrips) do
        assertEq(grip.btn.Active, true, "Desktop Mode restores corner resize input")
    end
    for _, grip in ipairs(win._edgeResizeGrips) do
        assertEq(grip.Active, true, "Desktop Mode restores edge resize input")
    end
    assertEq(win._resizeGrip.Active, true, "Desktop Mode restores the external corner resize input")
    assertEq(win._autoScale, true, "Disabling Mobile Mode restores adaptive scale")
    assertEq(win._resizeGrip.Visible, true, "External resize grip returns after Mobile Mode")

    -- Pillar 4/5: xpcall callback diagnostic capture
    local errBtn = secL:CreateButton({
        Flag = "p.err",
        Title = "Error Test",
        Callback = function()
            error("boom_diag_test")
        end,
    })
    errBtn:Click()
    local diags = win:GetDiagnostics()
    assert(#diags >= 1 and tostring(diags[#diags].error):find("boom_diag_test", 1, true) ~= nil, "GetDiagnostics captures callback traceback")
    win:ClearDiagnostics()
    assertEq(#win:GetDiagnostics(), 0, "ClearDiagnostics clears buffer")

    -- DEF-05: Detached panel has visible Title + Dock button
    local floatPanel = secL:Detach({ Title = "Detached Sec" })
    assert(floatPanel ~= nil, "Detach returns floating panel")
    local hasReattach = false
    for _, desc in ipairs(floatPanel._frame:GetDescendants()) do
        if desc:IsA("TextButton") and desc.Text == "Dock" then
            hasReattach = true
            break
        end
    end
    assert(hasReattach, "Detached panel exposes Dock button")
    floatPanel:Reattach()

    win:Destroy()
    assertEq(win.Unloaded, true, "Window destroyed cleanly")
end)

print(string.format("verify-modernization.luau passed (%d checks)", passed))
