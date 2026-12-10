-- tests/verify-v20-p3.luau
-- SubUI V20 Phase 3 verification: HStack/VStack, Grid, Breakpoints, Constraints, Detach/Dock

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local strictProbe = Instance.new("Frame")
local strictProbeOk = pcall(function() strictProbe._unknown = true end)
assertEq(strictProbeOk, false, "strict Instance mock rejects unknown private fields")

local win = SubUI:CreateWindow({ Name = "V20 P3 Test", Theme = "Obsidian" })
local tab = win:CreateTab("Layout")
local grp = tab:CreateGroup({ Name = "Main", PanelId = "main_panel" })

-- 1. HStack / VStack (#13) & Grid (#14)
local stack = grp:CreateContainer({ Direction = "Horizontal", Gap = 8 })
local b1 = stack:AddButton("p3_b1", "B1", "Go", function() end)
assert(b1 ~= nil, "container supports AddButton")
local wrapped = grp:CreateContainer({ Direction = "Horizontal", Wrap = true })
assert(wrapped ~= nil, "container tolerates unavailable UIListLayout.Wraps")

local grid = grp:CreateGrid({ MinCellWidth = 120, MaxColumns = 3, Gap = 6 })
local t1 = grid:AddToggle("p3_g1", "G1", false)
assert(t1 ~= nil, "grid supports AddToggle")

-- 2. Detach & Dock (#19, #20)
local originalPanel = grp._panel
local originalParent = originalPanel.Parent
local panel = grp:Detach({ Title = "Detached Main" })
assert(panel ~= nil, "Group:Detach returns panel")
assertEq(panel.Id, "main_panel", "explicit PanelId preserved")
assertEq(panel:IsDetached(), true, "panel is detached")
assertEq(originalPanel.Parent, panel._frame:FindFirstChild("Body"), "detached panel keeps group header and body together")
assertEq(originalPanel:FindFirstChild("Header") ~= nil, true, "detached panel preserves group header")
assertEq(panel._frame.Size.X.Offset >= 380 and panel._frame.Size.Y.Offset >= 280, true, "detached panel uses drag minimum size")
assertEq(grp:Detach(), panel, "repeated detach returns the existing panel")
local detachedBody = panel._frame:FindFirstChild("Body")
assertEq(detachedBody ~= nil and detachedBody:IsA("ScrollingFrame"), true, "detached body scrolls")

local okDock = win:DockPanel(panel, "Right", 260)
assertEq(okDock, true, "DockPanel Right succeeded")
local okBadDock = win:DockPanel(panel, "InvalidEdge", 260)
assertEq(okBadDock, false, "DockPanel rejects invalid edge")

panel:Reattach()
assertEq(panel:IsDetached(), false, "panel reattached")
assertEq(originalPanel.Parent, originalParent, "reattach restores complete group panel")

local p2 = grp:Detach({ Position = Vector2.new(90, 110), Size = Vector2.new(420, 320) })
local beforePos = p2._frame.Position
local beforeSize = p2._frame.Size
assertEq(p2:Dock("Left", 240), true, "left dock succeeds")
p2:Undock()
assertEq(p2._frame.Position.X.Offset, beforePos.X.Offset, "undock restores position")
assertEq(p2._frame.Size.X.Offset, beforeSize.X.Offset, "undock restores width")
p2:Reattach()

local p3 = grp:Detach()
win:SetVisible(false)
assertEq(p3._frame.Visible, false, "hide propagates to detached panel")
win:SetVisible(true)
assertEq(p3._frame.Visible, true, "show restores detached panel")
p3:Reattach()

-- Repeated detach/reattach cycles preserve flag state
for i = 1, 10 do
    local p = grp:Detach()
    assertEq(t1:Get(), false, "flag preserved during detach")
    p:Reattach()
end

win:Destroy()
print("ALL P3 VERIFICATION CHECKS PASSED!")
