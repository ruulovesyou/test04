--!strict
-- src/components/layout/container.lua
-- HStack / VStack (CreateContainer) and Grid Container (CreateGrid) using native Roblox layouts

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local layoutEngine = require(utility.layoutEngine)

local container = {}

local function createProxyGroup(parentGroup: any, frame: Frame)
    local proxy = setmetatable({
        _window = parentGroup._window,
        _tab = parentGroup._tab,
        _container = frame,
        _title = parentGroup._title,
        _elements = {},
        _nestedGroups = {},
    }, getmetatable(parentGroup))
    parentGroup._nestedGroups = parentGroup._nestedGroups or {}
    table.insert(parentGroup._nestedGroups, proxy)
    function proxy:Destroy() frame:Destroy() end
    proxy.Remove = proxy.Destroy
    instance.own(frame, function()
        local idx = table.find(parentGroup._nestedGroups, proxy)
        if idx then table.remove(parentGroup._nestedGroups, idx) end
    end)
    return proxy
end

local function host(parentGroup, p, name, overflow)
    local scroll = overflow == "Scroll"
    local height = if scroll then math.max(1, tonumber(p.Height) or (p.MaxSize and p.MaxSize.Y) or 160) else 0
    local frame = instance.create(if scroll then "ScrollingFrame" else "Frame", {
        Name = p.Name or name,
        Size = UDim2.new(1, 0, 0, height),
        AutomaticSize = if scroll then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = (overflow == "Clip" or scroll),
        Parent = parentGroup._container,
    })
    if scroll then
        frame.ScrollBarThickness = 2
        frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
        frame.CanvasSize = UDim2.fromOffset(0, 0)
    end
    return frame
end

function container.newStack(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local dir = if p.Direction == "Horizontal" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
    local gap = if typeof(p.Gap) == "number" then math.max(0, p.Gap) else 6
    local align = p.Align or "Start"
    local overflow = p.Overflow or "Clip"

    local frame = host(parentGroup, p, "SubUIStack", overflow)
    local proxy = createProxyGroup(parentGroup, frame)

    local hAlign = Enum.HorizontalAlignment.Left
    local vAlign = Enum.VerticalAlignment.Top
    if dir == Enum.FillDirection.Horizontal then
        if align == "Center" then vAlign = Enum.VerticalAlignment.Center
        elseif align == "End" then vAlign = Enum.VerticalAlignment.Bottom end
    else
        if align == "Center" then hAlign = Enum.HorizontalAlignment.Center
        elseif align == "End" then hAlign = Enum.HorizontalAlignment.Right end
    end

    local listLayout = instance.list(frame, {
        FillDirection = dir,
        Padding = UDim.new(0, gap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = hAlign,
        VerticalAlignment = vAlign,
    })
    if dir == Enum.FillDirection.Horizontal then
        local preferences = {}
        local function distribute()
            if listLayout and listLayout.Wraps then return end
            local rows, reserved, flexible = {}, 0, 0
            for _, child in ipairs(frame:GetChildren()) do
                if child:IsA("GuiObject") and child.Visible then
                    table.insert(rows, child)
                    if preferences[child] then reserved += preferences[child] else flexible += 1 end
                end
            end
            if flexible == 0 then return end
            local gaps = gap * (#rows - 1)
            for _, row in ipairs(rows) do
                local width = preferences[row]
                local scale = if width then 0 else 1 / flexible
                local offset = math.round(width or -(reserved + gaps) / flexible)
                local size = row.Size
                if math.abs(size.X.Scale - scale) > 1e-4 or size.X.Offset ~= offset then
                    row.Size = UDim2.new(scale, offset, size.Y.Scale, size.Y.Offset)
                end
            end
        end
        local pending, disposed = false, false
        local function schedule()
            if pending or disposed then return end
            pending = true
            task.defer(function()
                pending = false
                if not disposed then distribute() end
            end)
        end
        function proxy._preferWidth(child, width)
            if typeof(width) == "number" and width > 0 and width < math.huge and child.Parent == frame then
                preferences[child] = width
                schedule()
            end
        end
        local watchers = {}
        local function forget(child)
            if watchers[child] then watchers[child]:Disconnect() end
            watchers[child], preferences[child] = nil, nil
        end
        instance.own(frame, frame.ChildAdded:Connect(function(child)
            if not child:IsA("GuiObject") then return end
            forget(child)
            if child.Size.X.Scale == 0 and child.Size.X.Offset > 0 then preferences[child] = child.Size.X.Offset end
            watchers[child] = child:GetPropertyChangedSignal("Visible"):Connect(distribute)
            schedule()
        end))
        instance.own(frame, frame.ChildRemoved:Connect(function(child)
            forget(child)
            schedule()
        end))
        instance.own(frame, function()
            disposed = true
            for child in pairs(watchers) do forget(child) end
        end)
    end
    local syncFrameHeight = if overflow == "Scroll" then nil else layoutEngine.bindVerticalContent(frame, listLayout, nil, function()
        return proxy._window._scale or 1
    end)
    if p.Wrap == true then
        pcall(function()
            (listLayout :: any).Wraps = true
        end)
    end
    if syncFrameHeight then syncFrameHeight() end

    layoutEngine.applyConstraints(frame, {
        MinSize = p.MinSize,
        MaxSize = p.MaxSize,
        AspectRatio = p.AspectRatio,
    })

    return proxy
end

function container.newGrid(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local minCellW = if typeof(p.MinCellWidth) == "number" then math.max(40, p.MinCellWidth) else 160
    local maxCols = if typeof(p.MaxColumns) == "number" then math.max(1, math.floor(p.MaxColumns)) else 3
    local cellH = if typeof(p.CellHeight) == "number" then math.max(20, p.CellHeight) else 36
    local gap = if typeof(p.Gap) == "number" then math.max(0, p.Gap) else 6
    local overflow = p.Overflow or "Clip"

    local frame = host(parentGroup, p, "SubUIGrid", overflow)
    layoutEngine.applyConstraints(frame, p)

    local gridLayout = instance.create("UIGridLayout", {
        CellSize = UDim2.fromOffset(minCellW, cellH),
        CellPadding = UDim2.fromOffset(gap, gap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = frame,
    }) :: UIGridLayout
    local syncFrameHeight = if overflow == "Scroll" then nil else layoutEngine.bindVerticalContent(frame, gridLayout :: any, nil, function()
        return parentGroup._window._scale or 1
    end)

    local function reflowGrid()
        local w = frame.AbsoluteSize.X / math.max(0.5, parentGroup._window._scale or 1)
        if w <= 0 then return end
        local cols = math.clamp(math.floor((w + gap) / (minCellW + gap)), 1, maxCols)
        if gridLayout.FillDirectionMaxCells ~= cols then
            gridLayout.FillDirectionMaxCells = cols
            if syncFrameHeight then syncFrameHeight() end
        end
        local cellW = math.floor((w - gap * (cols - 1)) / cols)
        local nextCellSize = UDim2.fromOffset(math.max(1, cellW), cellH)
        if gridLayout.CellSize ~= nextCellSize then
            gridLayout.CellSize = nextCellSize
        end
    end

    if typeof((frame :: any).GetPropertyChangedSignal) == "function" then
        instance.own(frame, frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(reflowGrid))
    end
    reflowGrid()
    if syncFrameHeight then syncFrameHeight() end

    return createProxyGroup(parentGroup, frame)
end

return container
