-- tests/verify-v20-p8.luau
-- SubUI V20 Phase 8 verification: Simplified API, Component SDK, Layout Inspector, Issue Bundle, A11y

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

assertEq(SubUI.Version, "20.5", "Version bumped to 20.5")

local win = SubUI:CreateWindow({ Name = "V20 P8 Test", Theme = "Obsidian" })
local tab = win:CreateTab("Dev")
local grp = tab:CreateGroup("SDK")

-- 1. V2 radio selection (#37)
local r = grp:CreateSelection({Mode="Radio", Flag="p8_r", Title="Radio", Default="a", Options={ "a", "b" }})
assertEq(r:Get(), "a", "CreateSelection works")

-- 2. Component SDK (#38)
local okReg = SubUI:RegisterComponent({
    kind = "CustomBadge",
    mount = function(ctx, props)
        local f = Instance.new("Frame")
        f.Parent = ctx.parent
        return { root = f }
    end,
})
assertEq(okReg, true, "RegisterComponent succeeded")
local custom = grp:CreateCustom("CustomBadge", {})
assert(custom ~= nil, "CreateCustom mounted")

-- 3. Layout Constraint Inspector (#39) & Issue Bundle (#40)
local diag = win:CollectUIDiagnostics({ Layout = true, Contrast = true, Resources = true })
assert(typeof(diag.layoutIssues) == "table", "layoutIssues table present")
assert(typeof(diag.contrastIssues) == "table", "contrastIssues table present")

local okBundle, bundleRes = win:ExportIssueBundle({ PreviewOnly = true })
assertEq(okBundle, true, "ExportIssueBundle preview succeeded")
assert(typeof(bundleRes.json) == "string", "bundle JSON string present")

-- 4. Accessibility (#41): FocusNavigator keyboard/gamepad & overlay trap
local nav = win:_ensureFocusNavigator()
assert(nav ~= nil, "focusNavigator attached to window")
local f1 = Instance.new("TextButton")
local f2 = Instance.new("TextButton")
f1.Parent = win._mainFrame
f2.Parent = win._mainFrame
nav:RegisterGroup(win._lifecycle, { f1, f2 }, "content")
nav:HandleInput({ KeyCode = { Name = "Tab" } })
assertEq(nav:GetFocused(), f1, "Tab moves focus to f1")
nav:HandleInput({ KeyCode = { Name = "DPadDown" } })
assertEq(nav:GetFocused(), f2, "DPadDown moves focus to f2")
local closedTop = false
nav:PushOverlay(win._mainFrame, function() closedTop = true end)
nav:HandleInput({ KeyCode = { Name = "ButtonB" } })
assertEq(closedTop, true, "ButtonB closes top overlay")
nav:PopOverlay()

-- 5. Lazy-init + V20 active workload benchmark + cleanup verification
assertEq(win:GetInputModality(), "MouseKeyboard", "lazy inputModality initialized on use")
local unsubMod = win:OnInputModalityChanged(function() end)
unsubMod()

local tStart = os.clock()
for i = 1, 20 do
    local w = SubUI:CreateWindow({ Name = "V20Active " .. i, Theme = "Obsidian" })
    local t = w:CreateTab("Work")
    local g = t:CreateGroup({ Name = "G", PanelId = "p_" .. i })
    g:CreateSelection({Mode="Radio", Flag = "r_" .. i, Options = { "a", "b" }, Default = "a" })
    g:CreateCheckbox({Mode="Group", Flag = "c_" .. i, Options = { "x", "y" }, Default = { "x" } })
    w:Transaction(function(tx) tx:Set("r_" .. i, "b") end)
    local p = g:Detach()
    w:DockPanel(p, "Right", 240)
    p:Reattach()
    local wn = w:_ensureFocusNavigator()
    wn:Move(1)
    w:Destroy()
    local rc = w:GetResourceCounts()
    assertEq(rc.connections, 0, "active V20 workload connections cleaned")
    assertEq(rc.instances, 0, "active V20 workload instances cleaned")
end
local v20ActiveMs = (os.clock() - tStart) * 1000
print(string.format("[V20 Active Workload] 20 cycles = %.3f ms (%.3f ms/cycle)", v20ActiveMs, v20ActiveMs / 20))

win:Destroy()
local finalCounts = win:GetResourceCounts()
assertEq(finalCounts.connections, 0, "final window connections zero")
assertEq(finalCounts.instances, 0, "final window instances zero")
print("ALL P8 VERIFICATION CHECKS PASSED!")
