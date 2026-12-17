-- tests/verify-v20-p2.luau
-- SubUI V20 Phase 2 verification: Reactive State, Transactions, Scoped Reset, Config Migration & Recovery

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local win = SubUI:CreateWindow({ Name = "V20 P2 Test", Theme = "Obsidian" })
local tab = win:CreateTab("State")
local g1 = tab:CreateGroup("Group 1")
local g2 = tab:CreateGroup("Group 2")

local t1 = g1:CreateToggle({Flag="p2_t1", Title="T1", Default=false})
local s1 = g1:CreateSlider({Flag="p2_s1", Title="S1", Default=10, Min=0, Max=100, Step=1})
local p1 = g1:CreateParagraph({Title="Para", Text="Display only"})
local t2 = g2:CreateToggle({Flag="p2_t2", Title="T2", Default=true})

-- 1. Transactions (#10): atomic rejection on invalid write
local okBad, errBad = win:Transaction(function(tx)
    tx:Set("p2_t1", true)
    tx:Set("p2_t1", "not_a_boolean") -- invalid type
end)
assertEq(okBad, false, "invalid transaction rejected")
assert(errBad ~= nil, "error returned")
assertEq(t1:Get(), false, "p2_t1 rolled back")
assertEq(s1:Get(), 10, "p2_s1 rolled back")

-- 2. Transactions (#10): yield rejection
local okYield, errYield = win:Transaction(function(tx)
    tx:Set("p2_t1", true)
    coroutine.yield()
end)
assertEq(okYield, false, "yielding transaction rejected")
assertEq(errYield, "transaction_yield", "yield error code")
assertEq(t1:Get(), false, "p2_t1 untouched after yield")

-- 3. Reactive Subscribe & Computed (#09)
local subCalls = 0
local lastVals = nil
local unsub = win:Subscribe({ "p2_t1", "p2_s1" }, function(vals, changed)
    subCalls += 1
    lastVals = vals
end)

local comp = win:Computed({ "p2_s1" }, function(vals)
    return (vals.p2_s1 or 0) * 2
end)
assertEq(comp:Get(), 20, "initial computed value")

local okGood = win:Transaction(function(tx)
    tx:Set("p2_t1", true)
    tx:Set("p2_s1", 25)
end)
assertEq(okGood, true, "valid transaction committed")
assertEq(subCalls, 1, "Subscribe fired once per transaction")
assertEq(lastVals.p2_t1, true, "observer saw p2_t1")
assertEq(lastVals.p2_s1, 25, "observer saw p2_s1")
assertEq(comp:Get(), 50, "computed updated")

unsub()
comp:Destroy()

-- 4. Scoped Reset (#11)
local resetCount = g1:ResetControls()
assertEq(resetCount, 2, "reset only 2 resettable controls in g1 (excluded paragraph)")
assertEq(t1:Get(), false, "t1 reset to default")
assertEq(s1:Get(), 10, "s1 reset to default")
assertEq(t2:Get(), true, "g2 untouched")

win:Destroy()
-- Self-writes from a subscriber must not recursively retrigger it.

local w = SubUI:CreateWindow({Name="Reactive"})
local toggle = w:CreateTab("Demo"):CreateToggle({Flag="react",Default=false})
local seen=0
local off=w:Subscribe({"react"},function(value) seen+=1; toggle:Set(not value.react) end)
local derived=w:Computed({"react"},function(value) return not value.react end)
toggle:Set(true)
assertEq(seen,1,"ordinary Set delivers once without recursive writes")
assertEq(derived:Get(),false,"ordinary Set refreshes computed value")
off()
derived:Destroy()
w:Destroy()
print("ALL P2 VERIFICATION CHECKS PASSED!")
