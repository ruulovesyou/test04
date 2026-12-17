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
-- ScreenGui layout is not computed by the mock. Supply the camera resolution.
win._overlayRoot.AbsoluteSize = Vector2.new(1920, 1080)
local tab = win:CreateTab("Layout")
local grp = tab:CreateGroup({ Name = "Main", PanelId = "main_panel" })

-- Dynamic group columns: explicit, automatic, full-width, runtime switching, and invalid input.
local leftGroup = tab:CreateGroup({ Name = "Left", Column = "Left", PanelId = "column_left" })
local rightGroup = tab:CreateGroup({ Name = "Right", Column = "Right", PanelId = "column_right" })
local autoGroup = tab:CreateGroup({ Name = "Auto", Column = "Auto", PanelId = "column_auto" })
local fullGroup = tab:CreateGroup({ Name = "Full", Column = "Full", PanelId = "column_full" })
assertEq(leftGroup:GetColumn(), "Left", "left group reports requested column")
assertEq(rightGroup:GetColumn(), "Right", "right group reports requested column")
assertEq(autoGroup:GetColumn(), "Auto", "auto group reports requested column")
assertEq(fullGroup:GetColumn(), "Full", "full group reports requested column")
assertEq(autoGroup:SetColumn("Right"), true, "runtime column change succeeds")
assertEq(autoGroup:GetColumn(), "Right", "runtime column change persists")
assertEq(autoGroup:SetColumn("invalid"), false, "invalid column is rejected")
assertEq(autoGroup:GetColumn(), "Right", "invalid column leaves requested mode unchanged")
tab._page.AbsoluteSize = Vector2.new(1200, 800)
tab:Reflow()
assertEq(leftGroup._panel.Parent, tab._leftStack, "left group is placed in left stack")
assertEq(rightGroup._panel.Parent, tab._rightStack, "right group is placed in right stack")
assertEq(fullGroup._panel.Parent, tab._fullStack, "full group is placed in the full-width flow host")

-- 1. HStack / VStack (#13) & Grid (#14)
local stack = grp:CreateContainer({ Direction = "Horizontal", Gap = 8 })
local b1 = stack:CreateButton({Flag="p3_b1", Title="B1", ButtonText="Go", Callback=function() end})
assert(b1 ~= nil, "container supports CreateButton")
local wrapped = grp:CreateContainer({ Direction = "Horizontal", Wrap = true })
assert(wrapped ~= nil, "container tolerates unavailable UIListLayout.Wraps")

local grid = grp:CreateContainer({ Mode="Grid", MinCellWidth = 120, MaxColumns = 3, Gap = 6 })
local t1 = grid:CreateToggle({Flag="p3_g1", Title="G1", Default=false})
assert(t1 ~= nil, "grid supports CreateToggle")

-- 2. Detach & Dock (#19, #20)
local originalPanel = grp._panel
local originalParent = originalPanel.Parent
local panel = grp:Detach({ Title = "Detached Main" })
assert(panel ~= nil, "Group:Detach returns panel")
assertEq(panel.Id, "main_panel", "explicit PanelId preserved")
assertEq(panel:IsDetached(), true, "panel is detached")
assertEq(originalPanel.Parent, childRole(panel._frame, "Body"), "detached panel keeps group header and body together")
assertEq(childRole(originalPanel, "Header") ~= nil, true, "detached panel preserves group header")
assertEq(panel._frame.Size.X.Offset >= 380 and panel._frame.Size.Y.Offset >= 280, true, "detached panel uses drag minimum size")
assertEq(grp:Detach(), panel, "repeated detach returns the existing panel")
local detachedBody = childRole(panel._frame, "Body")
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
-- The mock resets relative sizes to a synthetic 360x30 during restore.
win._overlayRoot.AbsoluteSize = Vector2.new(1920, 1080)

-- Repeated detach/reattach cycles preserve flag state
for i = 1, 10 do
    local p = grp:Detach()
    assertEq(t1:Get(), false, "flag preserved during detach")
    p:Reattach()
end

-- 3. Drag threshold, mouse/touch movement, snap targets, and responsive fallback
local userInputService = game:GetService("UserInputService")
local runService = game:GetService("RunService")
local function inputObject(inputType, x, y)
    return { UserInputType = inputType, Position = Vector2.new(x, y) }
end

local dragPanel = grp:Detach({ Position = Vector2.new(120, 140), Size = Vector2.new(420, 320) })
local dragHeader = childRole(dragPanel._frame, "Header")
local dragStart = dragPanel._frame.Position
local mouseDown = inputObject(Enum.UserInputType.MouseButton1, 120, 140)
dragHeader.__events.InputBegan:Fire(mouseDown)
userInputService.InputChanged:Fire(inputObject(Enum.UserInputType.MouseMovement, 120, 140))
runService.RenderStepped:Fire(1 / 60)
userInputService.InputEnded:Fire(mouseDown)
assertEq(dragPanel._frame.Position.X.Offset, dragStart.X.Offset, "mouse click below drag threshold preserves X")
assertEq(dragPanel._frame.Position.Y.Offset, dragStart.Y.Offset, "mouse click below drag threshold preserves Y")

local mouseMove = inputObject(Enum.UserInputType.MouseButton1, 120, 140)
dragHeader.__events.InputBegan:Fire(mouseMove)
userInputService.InputChanged:Fire(inputObject(Enum.UserInputType.MouseMovement, 200, 185))
runService.RenderStepped:Fire(1 / 60)
userInputService.InputEnded:Fire(mouseMove)
assertEq(dragPanel._frame.Position.X.Offset > dragStart.X.Offset, true, "mouse drag moves floating panel horizontally")
assertEq(dragPanel._frame.Position.Y.Offset > dragStart.Y.Offset, true, "mouse drag moves floating panel vertically")

local touchStart = dragPanel._frame.Position
local touchInput = inputObject(Enum.UserInputType.Touch, 200, 185)
dragHeader.__events.InputBegan:Fire(touchInput)
touchInput.Position = Vector2.new(250, 245)
userInputService.InputChanged:Fire(touchInput)
runService.RenderStepped:Fire(1 / 60)
userInputService.InputEnded:Fire(touchInput)
assertEq(dragPanel._frame.Position.X.Offset > touchStart.X.Offset, true, "touch drag moves floating panel horizontally")
assertEq(dragPanel._frame.Position.Y.Offset > touchStart.Y.Offset, true, "touch drag moves floating panel vertically")

win._overlayRoot.AbsoluteSize = Vector2.new(1600, 900)
assertEq(win:DockPanel(dragPanel, "Left", 999), true, "left docking preview target accepted")
assertEq(dragPanel._frame.Position.X.Offset, 0, "left dock snaps to leading edge")
assertEq(dragPanel._frame.Size.X.Offset, 640, "dock width clamps to maximum")
assertEq(win:DockPanel(dragPanel, "Bottom", 10), true, "bottom docking preview target accepted")
assertEq(dragPanel._frame.Position.Y.Offset, 900 / win._scale - 160, "bottom dock touches the logical host edge")
assertEq(dragPanel._frame.Size.Y.Offset, 160, "dock height clamps to minimum")
assertEq(win:DockPanel(dragPanel, "Float", 280), true, "float snap target accepted")
assertEq(dragPanel._getEdge(), "Float", "float snap restores floating mode")
assertEq(win:DockPanel(dragPanel, "InvalidEdge", 280), false, "invalid docking preview rejected")

win._overlayRoot.AbsoluteSize = Vector2.new(500, 400)
assertEq(win:DockPanel(dragPanel, "Right", 400), true, "responsive dock request handled")
assertEq(dragPanel._frame.Size.X.Offset <= 500 and dragPanel._frame.Size.Y.Offset <= 400, true, "narrow viewport falls back to fitted geometry")
win._overlayRoot.AbsoluteSize = Vector2.new(1920, 1080)
win._panelManager:Reflow()
assertEq(dragPanel._frame.Position.X.Offset, 1920 / win._scale - 400, "dock restored when space returns")

-- 4. State preservation, multiple panels, and manager cleanup
t1:Set(true)
local statePanel = grp:Detach()
assertEq(t1:Get(), true, "control state preserved while detached")
statePanel:Reattach()
assertEq(t1:Get(), true, "control state preserved after reattach")

local grp2 = tab:CreateGroup({ Name = "Secondary", PanelId = "secondary_panel" })
local panelA = grp:Detach({ Position = Vector2.new(80, 90) })
local panelB = grp2:Detach({ Position = Vector2.new(300, 180) })
local panelCount = 0
for _ in pairs(win:_ensurePanelManager()._panels) do panelCount += 1 end
assertEq(panelA._frame ~= panelB._frame, true, "multiple panels receive distinct floating frames")
assertEq(panelCount, 2, "panel manager tracks multiple detached panels")
panelA:Reattach()
assertEq(panelB:IsDetached(), true, "reattaching one panel leaves other panels detached")
win:_ensurePanelManager():Destroy()
assertEq(panelB:IsDetached(), false, "manager cleanup reattaches remaining panels")
assertEq(panelB._frame.Parent, nil, "manager cleanup destroys floating panel frame")
t1:Set(false)

win:Destroy()
print("ALL P3 VERIFICATION CHECKS PASSED!")
