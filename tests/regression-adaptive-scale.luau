-- Focused regression suite for adaptive UI scaling across desktop, tablet, and phone.
local windowMod = fixtureRequire("src/components/navigation/window")
local runtime = fixtureRequire("src/utility/runtime")

local function oldAutoScale(w: number, h: number, baseW: number, baseH: number): number
    if w < baseW + 48 or h < baseH + 72 then
        local fitX = (w - 28) / math.max(1, baseW)
        local fitY = (h - 56) / math.max(1, baseH)
        return math.clamp(math.min(fitX, fitY), 0.58, 0.96)
    elseif w >= 2200 and h >= 1200 then
        return 1.12
    end
    return 1.0
end

local baseW, baseH = 980, 640
local viewports = {
    { 1280, 720, "HD 1280x720" },
    { 1920, 1080, "FHD 1920x1080" },
    { 2199, 1200, "Edge 2199x1200" },
    { 2200, 1200, "Edge 2200x1200" },
    { 2560, 1440, "QHD 2560x1440" },
    { 3840, 2160, "4K 3840x2160" },
    { 3440, 1080, "UW 3440x1080" },
    { 390, 844, "PhoneP 390x844" },
    { 844, 390, "PhoneL 844x390" },
    { 768, 1024, "TabP 768x1024" },
    { 1024, 768, "TabL 1024x768" },
}

print("Viewport         | Old  | New  | Win(px)  | Log(wx h) | 12px->px | 44px touch->px")
for _, entry in ipairs(viewports) do
    local w, h, label = entry[1], entry[2], entry[3]
    local oldS = oldAutoScale(w, h, baseW, baseH)
    local newS = windowMod.computeAutoScale(baseW, baseH, Vector2.new(w, h), Vector2.new(0, 36))
    local vw, vh = math.floor(w / newS), math.floor(h / newS)
    local lw, lh = math.min(baseW, vw), math.min(baseH, vh)
    local pw, ph = math.round(lw * newS), math.round(lh * newS)
    local touchH = math.max(44, math.ceil(44 / newS))
    print(string.format("%-16s | %.2f | %.2f | %4dx%-3d | %3dx%-4d | %5.1fpx  | %5.1fpx (%d logical)",
        label, oldS, newS, pw, ph, lw, lh, 12 * newS, touchH * newS, touchH))
    assert(newS >= runtime.MIN_AUTO_SCALE and newS <= runtime.MAX_AUTO_SCALE, "auto scale out of bounds: " .. label)
    assert(pw <= w and ph <= h, "window exceeds viewport: " .. label)
    assert(12 * newS >= 10.0, "body text drops below 10px: " .. label)
end

-- 1. Reference (1920x1080 minus 36px Roblox topbar inset = 1920x1044 -> 1.00), ultrawide cap, large-display cap, and continuity sweep across 2199..2200
assert(windowMod.computeAutoScale(baseW, baseH, Vector2.new(1920, 1080), Vector2.new(0, 36)) == 1.00, "1080p reference (36px inset) must be 1.00")
assert(windowMod.computeAutoScale(baseW, baseH, Vector2.new(3440, 1080), Vector2.new(0, 36)) == 1.00, "ultrawide width must not inflate scale")
assert(windowMod.computeAutoScale(baseW, baseH, Vector2.new(3840, 2160), Vector2.new(0, 36)) <= runtime.MAX_AUTO_SCALE, "4K must cap")
local prevS = windowMod.computeAutoScale(baseW, baseH, Vector2.new(2190, 1200), Vector2.new(0, 36))
for x = 2191, 2210 do
    local curS = windowMod.computeAutoScale(baseW, baseH, Vector2.new(x, 1200), Vector2.new(0, 36))
    assert(math.abs(curS - prevS) <= 0.01, "scale jump at x=" .. x)
    prevS = curS
end
assert(windowMod.computeAutoScale(baseW, baseH, Vector2.new(2199, 1200), Vector2.new(0, 36))
    == windowMod.computeAutoScale(baseW, baseH, Vector2.new(2200, 1200), Vector2.new(0, 36)), "2199 vs 2200 smooth")

-- 2. Safe area inset shrinks usable viewport for Auto scale
local withInset = windowMod.computeAutoScale(baseW, baseH, Vector2.new(1920, 1080), Vector2.new(0, 180))
local withoutInset = windowMod.computeAutoScale(baseW, baseH, Vector2.new(1920, 1080), Vector2.zero)
assert(withInset < withoutInset, "GuiInset reduces usable height and auto scale")

-- 3. Live viewport adaptation: orientation flip, auto-collapse hysteresis, 1-col reflow, touch targets
camera.ViewportSize = Vector2.new(1920, 1080)
local win = SubUI:CreateWindow({ Name = "Adaptive", Animations = false })
local cat = win:CreateCategory("Primary")
local sub = cat:CreateTab("Sub")
local t1 = win:CreateTab("Main")
local g1 = t1:CreateGroup("Left")
local g2 = t1:CreateGroup("Right")
local tog = g1:CreateToggle({ Flag = "a.tog", Title = "Toggle" })
local dd = g1:CreateDropdown({ Flag = "a.dd", Title = "Choice", Options = { "One", "Two", "Three" }, Default = "One" })
t1:Select()

assert(win._autoScale == true and math.abs(win._scale - 1.0) < 0.001, "initial 1080p Auto scale")
assert(not win._collapsed, "desktop sidebar expanded")

-- Hysteresis check around 740px breakpoint (no flicker between 733 and 747)
camera.ViewportSize = Vector2.new(735, 900)
assert(not win._collapsed, "735px stays wide due to -8px hysteresis")
camera.ViewportSize = Vector2.new(731, 900)
assert(win._collapsed and win._collapsedAuto, "731px auto-collapses")
camera.ViewportSize = Vector2.new(745, 900)
assert(win._collapsed, "745px stays collapsed due to +8px hysteresis")
camera.ViewportSize = Vector2.new(749, 900)
assert(not win._collapsed and not win._collapsedAuto, "749px auto-expands")

-- Phone portrait (390x844) + touch targets after scaling
camera.ViewportSize = Vector2.new(390, 844)
win:SetTouch(true)
assert(win._collapsed, "phone portrait collapses sidebar")
assert(math.abs(win._scale - 0.85) < 0.001, "phone portrait holds readable 0.85 floor")
assert(win._mainFrame.Size.X.Offset * win._scale <= 390, "phone portrait width fits")
assert(win._mainFrame.Size.Y.Offset * win._scale <= 844, "phone portrait height fits")
assert(t1._navBtn.Size.Y.Offset * win._scale >= 44, "main tab touch target >= 44 screen px at 0.85")
assert(sub._navBtn.Size.Y.Offset * win._scale >= 40, "subtab touch target >= 40 screen px at 0.85")
assert(tog._row.Size.Y.Offset * win._scale >= 44, "row touch target >= 44 screen px at 0.85")
assert(win._topbarButtons[1].Size.X.Offset >= 34, "toolbar buttons expand in touch mode")

-- Open dropdown, resize to phone landscape (844x390), verify menu stays inside viewport
local trigger = descRole(dd._row, "DropdownBtn") or descRole(dd._row, "Trigger")
if trigger then
    trigger.MouseButton1Click:Fire()
    assert(win._popover._pop and win._popover._pop.Visible, "dropdown opens")
    camera.ViewportSize = Vector2.new(844, 390)
    assert(win._popover._pop.Visible, "dropdown stays visible on resize")
    local pop = win._popover._pop
    assert(pop.Position.X.Offset >= 0 and pop.Position.Y.Offset >= 0, "dropdown position non-negative")
    win._popover:Close()
end

-- Phone landscape -> tablet portrait -> tablet landscape
camera.ViewportSize = Vector2.new(768, 1024)
assert(win._mainFrame.Size.X.Offset * win._scale <= 768, "tablet portrait fits")
camera.ViewportSize = Vector2.new(1024, 768)
assert(win._mainFrame.Size.X.Offset * win._scale <= 1024, "tablet landscape fits")

-- Manual scale preserved across resize, touch toggle, and snapshot/restore
camera.ViewportSize = Vector2.new(1920, 1080)
win:SetTouch(false)
win:SetScale(1.15)
assert(not win._autoScale and math.abs(win._scale - 1.15) < 0.001, "manual scale set")
camera.ViewportSize = Vector2.new(390, 844)
assert(not win._autoScale and math.abs(win._scale - 1.15) < 0.001, "manual scale preserved on resize")
assert(win._mainFrame.Size.X.Offset * win._scale <= 390, "window still constrained in viewport with manual scale")
win:SetTouch(true)
win:SetTouch(false)
assert(not win._autoScale and math.abs(win._scale - 1.15) < 0.001, "manual scale preserved across touch/mouse switch")

-- Manual collapse is NOT overridden by auto-expand when widening
camera.ViewportSize = Vector2.new(1920, 1080)
win:SetCollapsed(true)
camera.ViewportSize = Vector2.new(500, 800)
camera.ViewportSize = Vector2.new(1920, 1080)
assert(win._collapsed, "manual collapse preserved across narrow->wide resize")

-- Return to Auto immediately fits current viewport (2560x1440 w/ 36px inset)
local expected1440 = windowMod.computeAutoScale(baseW, baseH, Vector2.new(2560, 1440), Vector2.new(0, 36))
camera.ViewportSize = Vector2.new(2560, 1440)
win:SetScale(nil)
assert(win._autoScale and math.abs(win._scale - expected1440) < 0.001, "returning to Auto immediately fits 1440p")

-- Focus ring tracks scale changes via _layoutSignal
local nav = win:EnableKeyboardNavigation()
t1._navBtn.AbsolutePosition = Vector2.new(100, 120)
t1._navBtn.AbsoluteSize = Vector2.new(180, 36)
nav:SetRingVisible(true)
nav:SetFocus(t1._navBtn)
local ringBefore = nav._ring and nav._ring.Size
win:SetScale(0.8)
local ringAfter = nav._ring and nav._ring.Size
assert(nav._ringVisible and ringBefore ~= nil and ringAfter ~= nil, "focus ring remains active across scale change")
assert(ringAfter.X.Offset > ringBefore.X.Offset, "focus ring rescaled from " .. tostring(ringBefore.X.Offset) .. " to " .. tostring(ringAfter.X.Offset))

-- SearchPortal exposes Reflow
assert(typeof(win._searchPortal.Reflow) == "function", "searchPortal Reflow exposed")

win:Destroy()
print("PASS adaptive hybrid scaling, safe area, collapse hysteresis, touch targets, dropdown resize, manual override, and focus ring sync")
