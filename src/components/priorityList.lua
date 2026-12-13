--!strict
-- src/components/priorityList.lua
-- Ordered permutation Priority List with direct mouse/touch drag reorder.

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local componentRow = require(utility.componentRow)
local runtime = require(utility.runtime)

local priorityList = {}
priorityList.__index = priorityList

local function normalizePermutation(val: any, declaredIds: { string }): { string }
    local validSet: { [string]: boolean } = {}
    for _, id in ipairs(declaredIds) do validSet[id] = true end
    local out = {}
    local seen = {}
    if typeof(val) == "table" then
        for _, v in ipairs(val) do
            local s = tostring(v)
            if validSet[s] and not seen[s] then
                seen[s] = true
                table.insert(out, s)
            end
        end
    end
    for _, id in ipairs(declaredIds) do
        if not seen[id] then
            seen[id] = true
            table.insert(out, id)
        end
    end
    return out
end

local function sameOrder(a: { string }, b: { string }): boolean
    if #a ~= #b then return false end
    for i = 1, #a do
        if a[i] ~= b[i] then return false end
    end
    return true
end

function priorityList.new(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local win = parentGroup._window
    local tb = win._themeBinder
    local reg = win._registry
    local flag = p.Flag or p.flag or parentGroup:_widgetFlag("priorityList", p)
    local title = tostring(p.Title or p.title or "Priority List")
    local rawItems = p.Items or p.items or {}
    local cb = p.Callback or p.callback or p.OnReorder or p.onReorder

    local declaredIds: { string } = {}
    local labels: { [string]: string } = {}
    for _, item in ipairs(rawItems) do
        if typeof(item) == "string" then
            table.insert(declaredIds, item)
            labels[item] = item
        elseif typeof(item) == "table" and (item.Id or item.id) then
            local id = tostring(item.Id or item.id)
            table.insert(declaredIds, id)
            labels[id] = tostring(item.Title or item.title or id)
        end
    end

    local def = normalizePermutation(p.Default or p.default, declaredIds)
    reg:register({ flag = flag, type = "priority", normalize = function(v) return normalizePermutation(v, declaredIds) end, default = def, persist = p.Persist ~= false and p.persist ~= false })

    local rowMeta = componentRow.create(win, parentGroup._container, p, { flag = flag, title = title, stacked = true })
    local listFrame = instance.create("Frame", {
        Name = "PriorityItems",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = rowMeta.controlSlot,
    }) :: Frame
    instance.list(listFrame, { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 5) })

    local dragCleanup: (() -> ())? = nil
    instance.own(rowMeta.row, function() if dragCleanup then dragCleanup() end end)

    local function render(order: { string })
        if dragCleanup then dragCleanup(); dragCleanup = nil end
        for _, ch in ipairs(listFrame:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end

        for idx, id in ipairs(order) do
            local itemRow = instance.create("Frame", {
                Name = "Prio_" .. id,
                Size = UDim2.new(1, 0, 0, 26),
                BorderSizePixel = 0,
                Active = true,
                Parent = listFrame,
            }) :: Frame
            instance.corner(itemRow, 6)
            tb:bind(itemRow, "BackgroundColor3", "row")
            local lbl = instance.create("TextLabel", {
                Size = UDim2.new(1, -16, 1, 0),
                Position = UDim2.fromOffset(8, 0),
                BackgroundTransparency = 1,
                Text = tostring(idx) .. ". " .. (labels[id] or id),
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = itemRow,
            }) :: TextLabel
            tb:bind(lbl, "TextColor3", "text")

            local uis = runtime.UserInputService
            if uis then
                itemRow.InputBegan:Connect(function(inp: InputObject)
                    if dragCleanup or not instance.isInteractive(itemRow) or not win._popover:CanInteract(itemRow) then return end
                    if inp.UserInputType ~= Enum.UserInputType.MouseButton1 and inp.UserInputType ~= Enum.UserInputType.Touch then return end
                    local preview = table.clone(order)
                    local startY = inp.Position.Y
                    local dragging = false
                    local moveConn: RBXScriptConnection? = nil
                    local endConn: RBXScriptConnection? = nil

                    local function stopDrag()
                        if moveConn then pcall(function() (moveConn :: RBXScriptConnection):Disconnect() end); moveConn = nil end
                        if endConn then pcall(function() (endConn :: RBXScriptConnection):Disconnect() end); endConn = nil end
                        if dragging and itemRow.Parent then
                            runtime.tween(itemRow, runtime.Presets.Fast, { BackgroundTransparency = 0 }, win._animations)
                        end
                        if dragCleanup == stopDrag then dragCleanup = nil end
                    end
                    dragCleanup = stopDrag

                    local function updatePreview(pointerY: number)
                        local currentIndex = table.find(preview, id)
                        if not currentIndex then return end
                        local targetIndex = 1
                        for _, child in ipairs(listFrame:GetChildren()) do
                            if child:IsA("GuiObject") and child ~= itemRow then
                                local center = child.AbsolutePosition.Y + child.AbsoluteSize.Y * 0.5
                                if pointerY > center then targetIndex += 1 end
                            end
                        end
                        targetIndex = math.clamp(targetIndex, 1, #preview)
                        if currentIndex == targetIndex then return end
                        table.remove(preview, currentIndex)
                        table.insert(preview, targetIndex, id)
                        for previewIndex, previewId in ipairs(preview) do
                            local child = listFrame:FindFirstChild("Prio_" .. previewId)
                            if child and child:IsA("GuiObject") then
                                child.LayoutOrder = previewIndex
                                runtime.tween(child, runtime.Presets.Fast, {
                                    BackgroundTransparency = if previewId == id then 0.15 else 0,
                                }, win._animations)
                            end
                        end
                    end

                    moveConn = uis.InputChanged:Connect(function(change: InputObject)
                        local isMouseMove = inp.UserInputType == Enum.UserInputType.MouseButton1 and change.UserInputType == Enum.UserInputType.MouseMovement
                        local isTouchMove = change.UserInputType == Enum.UserInputType.Touch and change == inp
                        if not isMouseMove and not isTouchMove then return end
                        local pointerY = change.Position.Y
                        if not dragging and math.abs(pointerY - startY) >= 6 then
                            dragging = true
                            runtime.tween(itemRow, runtime.Presets.Fast, { BackgroundTransparency = 0.15 }, win._animations)
                        end
                        if dragging then updatePreview(pointerY) end
                    end)
                    endConn = uis.InputEnded:Connect(function(ended: InputObject)
                        if ended ~= inp then return end
                        local finalOrder = table.clone(preview)
                        local changed = dragging and not sameOrder(finalOrder, order)
                        stopDrag()
                        if changed then reg:set(flag, finalOrder) end
                    end)
                end)
            end
        end
    end

    instance.own(rowMeta.row, reg:on(flag, function(val, old, meta)
        local norm = normalizePermutation(val, declaredIds)
        render(norm)
        if cb and not (meta and meta.silentCallback) then
            pcall(cb, table.clone(norm), old)
        end
    end))
    render(normalizePermutation(reg:get(flag), declaredIds))

    local self = setmetatable({ _flag = flag, _row = rowMeta.row, _window = win }, priorityList)
    function self:Set(v: any, silent: boolean?) reg:set(flag, normalizePermutation(v, declaredIds), {silentCallback = silent}) end
    function self:Get(): { string } return normalizePermutation(reg:get(flag), declaredIds) end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy()
        if dragCleanup then dragCleanup(); dragCleanup = nil end
        pcall(function() rowMeta.row:Destroy() end)
    end
    parentGroup:_registerElement(self, flag, title, "PriorityList", p)
    return self
end

return priorityList
