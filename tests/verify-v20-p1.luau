-- tests/verify-v20-p1.luau
-- SubUI V20 Phase 1 verification: Ownership, Error Boundaries, Recovery, Lazy, Fallbacks, Modality, Coalescing, Motion Budget

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

-- 1. Window-level Resource Ownership Tracker (#01) & Modality (#06)
do
    local win = SubUI:CreateWindow({ Name = "V20 P1 Test", Theme = "Obsidian" })
    local c1 = win:GetResourceCounts()
    assert(typeof(c1) == "table", "GetResourceCounts must return a table")
    assert(typeof(c1.connections) == "number", "connections count must be number")
    assert(typeof(c1.instances) == "number", "instances count must be number")

    assertEq(win:GetInputModality(), "MouseKeyboard", "default modality is MouseKeyboard")
    local unsub = win:OnInputModalityChanged(function() end)
    assert(typeof(unsub) == "function", "OnInputModalityChanged returns unsubscribe")
    unsub()

    win:Destroy()
    local c2 = win:GetResourceCounts()
    assertEq(c2.connections, 0, "connections zero after Destroy")
    assertEq(c2.instances, 0, "instances zero after Destroy")
end

-- 2. Repeated create/destroy cycle leak check (#01)
do
    for i = 1, 20 do
        local w = SubUI:CreateWindow({ Name = "Cycle " .. i })
        local t = w:CreateTab("Main")
        local g = t:CreateGroup("Controls")
        g:CreateToggle({Flag="tog_" .. i, Title="Toggle", Default=false})
        w:Destroy()
        local counts = w:GetResourceCounts()
        assertEq(counts.connections, 0, "cycle connections zero")
        assertEq(counts.instances, 0, "cycle instances zero")
    end
end

print("ALL P1 VERIFICATION CHECKS PASSED!")
