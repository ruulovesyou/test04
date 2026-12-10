--!strict
-- src/components/priorityList.lua
-- Ordered permutation Priority List with normalization and keyboard/button Up/Down reorder

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local componentRow = require(utility.componentRow)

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

function priorityList.new(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local win = parentGroup._window
    local tb = win._themeBinder
    local reg = win._registry
    local flag = p.Flag or p.flag or ("prio_" .. tostring(math.random(1000, 9999)))
    local title = tostring(p.Title or p.title or "Priority List")
    local rawItems = p.Items or p.items or {}
    local cb = p.Callback or p.callback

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
    reg:register({ flag = flag, type = "table", default = def, persist = p.Persist ~= false and p.persist ~= false })

    local rowMeta = componentRow.create(win, parentGroup._container, p, { flag = flag, title = title, stacked = true })
    local listFrame = instance.create("Frame", {
        Name = "PriorityItems",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = rowMeta.controlSlot,
    }) :: Frame
    instance.list(listFrame, { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 5) })

    local function render(order: { string })
        for _, ch in ipairs(listFrame:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        for idx, id in ipairs(order) do
            local itemRow = instance.create("Frame", {
                Name = "Prio_" .. id,
                Size = UDim2.new(1, 0, 0, 26),
                BorderSizePixel = 0,
                LayoutOrder = idx,
                Parent = listFrame,
            }) :: Frame
            instance.corner(itemRow, 6)
            tb:bind(itemRow, "BackgroundColor3", "row")
            local lbl = instance.create("TextLabel", {
                Size = UDim2.new(1, -56, 1, 0),
                Position = UDim2.fromOffset(8, 0),
                BackgroundTransparency = 1,
                Text = tostring(idx) .. ". " .. (labels[id] or id),
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = itemRow,
            }) :: TextLabel
            tb:bind(lbl, "TextColor3", "text")

            local upBtn = instance.create("TextButton", {
                Size = UDim2.fromOffset(22, 22),
                Position = UDim2.new(1, -48, 0.5, -11),
                Text = "▲",
                TextSize = 10,
                AutoButtonColor = false,
                BorderSizePixel = 0,
                Parent = itemRow,
            }) :: TextButton
            tb:bind(upBtn, "BackgroundColor3", "input")
            tb:bind(upBtn, "TextColor3", "muted")
            upBtn.MouseButton1Click:Connect(function()
                if idx > 1 then
                    local nextOrder = table.clone(order)
                    nextOrder[idx], nextOrder[idx - 1] = nextOrder[idx - 1], nextOrder[idx]
                    reg:set(flag, nextOrder)
                end
            end)

            local dnBtn = instance.create("TextButton", {
                Size = UDim2.fromOffset(22, 22),
                Position = UDim2.new(1, -24, 0.5, -11),
                Text = "▼",
                TextSize = 10,
                AutoButtonColor = false,
                BorderSizePixel = 0,
                Parent = itemRow,
            }) :: TextButton
            tb:bind(dnBtn, "BackgroundColor3", "input")
            tb:bind(dnBtn, "TextColor3", "muted")
            dnBtn.MouseButton1Click:Connect(function()
                if idx < #order then
                    local nextOrder = table.clone(order)
                    nextOrder[idx], nextOrder[idx + 1] = nextOrder[idx + 1], nextOrder[idx]
                    reg:set(flag, nextOrder)
                end
            end)
        end
    end

    reg:on(flag, function(val, old, meta)
        local norm = normalizePermutation(val, declaredIds)
        render(norm)
        if cb and not (meta and meta.silentCallback) then
            pcall(cb, table.clone(norm), old)
        end
    end)
    render(normalizePermutation(reg:get(flag), declaredIds))

    local self = setmetatable({ _flag = flag, _row = rowMeta.row, _window = win }, priorityList)
    function self:Set(v: any) reg:set(flag, normalizePermutation(v, declaredIds)) end
    function self:Get(): { string } return normalizePermutation(reg:get(flag), declaredIds) end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy() pcall(function() rowMeta.row:Destroy() end) end
    parentGroup:_registerElement(self, flag, title, "PriorityList", p)
    return self
end

return priorityList
