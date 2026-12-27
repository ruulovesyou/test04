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
    assertEq(win._autoScale, false, "Disabling Mobile Mode preserves manual scale")
    assert(math.abs(win._scale - 0.8) < 0.001, "Disabling Mobile Mode preserves manual scale value")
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

-- 4. Accordion collapse/expand, empty category height, and group fold/reflow
check("Accordion and group fold layout consistency", function()
    local win = SubUI:CreateWindow({ Name = "Accordion Lab", Theme = "Original", Animations = false })
    local emptyCat = win:CreateCategory("Empty", "folder")
    assertEq(emptyCat._subList.Visible, false, "Collapsed category hides SubList")
    assertEq(emptyCat._frame.Size.Y.Offset, 34, "Collapsed empty category height = 34")
    emptyCat._btn.MouseButton1Click:Fire()
    assertEq(emptyCat._frame.Size.Y.Offset, 34, "Expanded empty category leaves zero blank space")

    local compCat = win:CreateCategory("Components", "layers")
    local t1 = compCat:CreateTab("Alpha")
    local _t2 = compCat:CreateTab("Beta")
    win:_expandCategory(compCat)
    assertEq(compCat._subList.Visible, true, "Expanded category shows SubList")
    assert(compCat._frame.Size.Y.Offset > 34, "Expanded category adapts height to tabs")

    local grp = t1:CreateGroup("Foldable")
    grp:CreateToggle({ Flag = "acc_t", Title = "Item", Default = false })
    grp:SetFolded(true)
    assertEq(grp._container.Visible, false, "Folded group hides container")
    assertEq(grp._panel.ClipsDescendants, true, "Folded group clips panel")
    grp:SetFolded(false)
    assertEq(grp._container.Visible, true, "Reopened group shows container")
    assertEq(grp._panel.ClipsDescendants, false, "Reopened group clears clip")

    win:Destroy()
end)

-- 5. Filters UI layout & content-based sizing
check("Filters UI horizontal alignment and content sizing", function()
    local win = SubUI:CreateWindow({ Name = "Filters Lab", Theme = "Original", Animations = false })
    local tab = win:CreateTab("Main")
    local grp = tab:CreateGroup("Controls")
    local chips = grp:CreateCheckbox({
        Flag = "filters_lab",
        Title = "Filters",
        Mode = "Group",
        Chips = true,
        Options = { "Alpha", "Beta", "Gamma" },
        Default = { "Alpha" },
    })
    local listFrame = chips._rowMeta.controlSlot:FindFirstChildOfClass("Frame")
    assert(listFrame ~= nil, "CheckboxOptions frame exists")
    local pad = listFrame:FindFirstChildOfClass("UIPadding")
    assert(pad ~= nil and pad.PaddingLeft.Offset == SubUI.Style.Layout.AccessoryHit + SubUI.Style.Layout.FavoriteToNameGap, "Chips left padding aligns under Filters title")
    local listLayout = listFrame:FindFirstChildOfClass("UIListLayout")
    assert(listLayout ~= nil and listLayout.FillDirection == Enum.FillDirection.Horizontal, "Chips use horizontal layout")
    assertEq(listLayout.VerticalAlignment, Enum.VerticalAlignment.Center, "Chips vertically centered")
    assertEq(listLayout.Padding.Offset, SubUI.Style.Layout.FilterChipGap, "Chips use centralized FilterChipGap")

    win:Destroy()
end)

-- 6. Six-theme visual differentiation, resolution, and shared color utilities
check("All 6 themes distinct and live state synchronized", function()
    local names = SubUI.Themes.list()
    assertEq(#names, 6, "Six themes in catalog")
    local seenMain, seenPanel, seenAccent = {}, {}, {}
    for _, name in ipairs(names) do
        local pal = SubUI.Themes.get(name)
        local keyMain = string.format("%.3f,%.3f,%.3f", pal.main.R, pal.main.G, pal.main.B)
        local keyPanel = string.format("%.3f,%.3f,%.3f", pal.panel.R, pal.panel.G, pal.panel.B)
        local keyAccent = string.format("%.3f,%.3f,%.3f", pal.accent.R, pal.accent.G, pal.accent.B)
        assert(not seenMain[keyMain], "Duplicate main surface color on " .. name)
        assert(not seenPanel[keyPanel], "Duplicate panel surface color on " .. name)
        assert(not seenAccent[keyAccent], "Duplicate accent color on " .. name)
        seenMain[keyMain], seenPanel[keyPanel], seenAccent[keyAccent] = true, true, true
    end
    assertEq(SubUI.Themes.get("obsidian").name, "Obsidian", "Case-insensitive theme lookup")
    assertEq(SubUI.Themes.get("Carbon").name, "Original", "Carbon alias resolves to Original")
    assertEq(SubUI.Themes.get("Blue hour").name, "Midnight", "Blue hour alias resolves to Midnight")
    assertEq(SubUI.Themes.get("Chalk").name, "Porcelain", "Chalk alias resolves to Porcelain")
    assertEq(SubUI.Themes.get("nonexistent").name, "Original", "Invalid theme falls back to Original")
    local win = SubUI:CreateWindow({ Name = "Theme Sync Lab", Theme = "midnight", Animations = false })
    assertEq(win._themeName, "Midnight", "Initial _themeName stores resolved theme name")
    win:SetTheme("Porcelain")
    assertEq(win._themeName, "Porcelain", "Switched to Porcelain")
    assertEq(win._themeBinder:palette().isLight, true, "Porcelain is light")
    assertEq(SubUI.ComponentStyle.isLightTheme(win._themeBinder), true, "isLightTheme matches Porcelain")
    win:SetTheme({ main = Color3.fromRGB(240, 240, 245) })
    assertEq(win._themeName, "Custom", "Table theme sets _themeName to Custom")
    assertEq(win._themeBinder:palette().isLight, true, "Custom light main auto-sets isLight")
    local lerped = SubUI.ComponentStyle.lerpColor(Color3.fromRGB(0, 0, 0), Color3.fromRGB(200, 100, 50), 0.5)
    assert(math.abs(lerped.R - 100 / 255) < 0.02, "Shared lerpColor interpolates channels")
    win:Destroy()
end)

-- 7. Redesigned Toggle & Keybind contracts across themes and scaling
check("Redesigned Toggle and Keybind geometry and states", function()
    local win = SubUI:CreateWindow({ Name = "Controls Lab", Theme = "Midnight", Animations = false })
    local tab = win:CreateTab("Main")
    local grp = tab:CreateGroup("Inputs")
    local tog = grp:CreateToggle({ Flag = "r_tog", Title = "Switch", Default = false })
    assertEq(tog._switchTrack.Size.X.Offset, 42, "Toggle track width = 42")
    assertEq(tog._switchTrack.Size.Y.Offset, 24, "Toggle track height = 24")
    assertEq(tog._knob.Size.X.Offset, 18, "Toggle thumb = 18")
    assertEq(tog._knob.Position.X.Offset, 3, "Toggle OFF pad = 3")
    tog:Set(true)
    assertEq(tog._knob.Position.X.Offset, 21, "Toggle ON thumb x = 21")
    assertEq(tog._switchTrack.BackgroundColor3, win._themeBinder:get("accent"), "Toggle ON uses theme accent")

    local kb = grp:CreateKeybind({ Flag = "r_kb", Title = "Bind", Default = "K" })
    assertEq(kb._pill.Size.Y.Offset, 30, "Keybind pill height = 30")
    assertEq(kb._clearBtn, nil, "Keybind has no separate clear button")
    kb._keyDisplay.__events.MouseButton1Click:Fire()
    assertEq(kb._recordLabel.Visible and kb._recordLabel.Text == "Press a key", true, "Keybind recording displays Press a key")
    assertEq(kb._keyDisplay.Visible, false, "Keybind recording hides key zone")
    assertEq(kb._modeBtn.Visible, false, "Keybind recording hides mode zone")
    kb._keyDisplay.__events.MouseButton1Click:Fire()
    assertEq(kb._recordLabel.Visible, false, "Second click cancels recording")

    for _, th in ipairs(SubUI.Themes.list()) do
        win:SetTheme(th)
        assertEq(tog._switchTrack.BackgroundColor3, win._themeBinder:get("accent"), "Live theme switch updates Toggle accent on " .. th)
        assertEq(kb._pill.BackgroundColor3, win._themeBinder:get("input"), "Live theme switch updates Keybind pill on " .. th)
    end
    win:SetScale(0.85)
    win:Destroy()
    assertEq(#win._themeBinder._bindings, 0, "Theme bindings cleared on destroy")
end)

print(string.format("verify-modernization.luau passed (%d checks)", passed))
