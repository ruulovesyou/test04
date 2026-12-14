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

function container.newStack(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local dir = if p.Direction == "Horizontal" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
    local gap = if typeof(p.Gap) == "number" then math.max(0, p.Gap) else 6
    local align = p.Align or "Start"
    local overflow = p.Overflow or "Clip"

    local hostClass = if overflow == "Scroll" then "ScrollingFrame" else "Frame"
    local frame = instance.create(hostClass, {
        Name = p.Name or "SubUIStack",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = (overflow == "Clip" or overflow == "Scroll"),
        Parent = parentGroup._container,
    }) :: Frame

    if overflow == "Scroll" then
        pcall(function()
            local sf: any = frame
            sf.ScrollBarThickness = 2
            sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
            sf.CanvasSize = UDim2.fromOffset(0, 0)
        end)
    end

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
        local function distribute()
            local rows = {}
            for _, child in ipairs(frame:GetChildren()) do
                if child:IsA("GuiObject") and child.Visible then table.insert(rows, child) end
            end
            local count = #rows
            for _, row in ipairs(rows) do
                row.Size = UDim2.new(1 / count, -gap * (count - 1) / count, row.Size.Y.Scale, row.Size.Y.Offset)
            end
        end
        local watchers = {}
        local function forget(child)
            if watchers[child] then watchers[child]:Disconnect() end
            watchers[child] = nil
        end
        instance.own(frame, frame.ChildAdded:Connect(function(child)
            if not child:IsA("GuiObject") then return end
            forget(child)
            watchers[child] = child:GetPropertyChangedSignal("Visible"):Connect(distribute)
            distribute()
        end))
        instance.own(frame, frame.ChildRemoved:Connect(function(child)
            forget(child)
            distribute()
        end))
        instance.own(frame, function()
            for child in pairs(watchers) do forget(child) end
        end)
    end
    local syncFrameHeight = layoutEngine.bindVerticalContent(frame, listLayout)
    if p.Wrap == true then
        pcall(function()
            (listLayout :: any).Wraps = true
        end)
    end
    syncFrameHeight()

    layoutEngine.applyConstraints(frame, {
        MinSize = p.MinSize,
        MaxSize = p.MaxSize,
        AspectRatio = p.AspectRatio,
    })

    return createProxyGroup(parentGroup, frame)
end

function container.newGrid(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local minCellW = if typeof(p.MinCellWidth) == "number" then math.max(40, p.MinCellWidth) else 160
    local maxCols = if typeof(p.MaxColumns) == "number" then math.max(1, math.floor(p.MaxColumns)) else 3
    local cellH = if typeof(p.CellHeight) == "number" then math.max(20, p.CellHeight) else 36
    local gap = if typeof(p.Gap) == "number" then math.max(0, p.Gap) else 6
    local overflow = p.Overflow or "Clip"

    local hostClass = if overflow == "Scroll" then "ScrollingFrame" else "Frame"
    local frame = instance.create(hostClass, {
        Name = p.Name or "SubUIGrid",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = (overflow == "Clip" or overflow == "Scroll"),
        Parent = parentGroup._container,
    }) :: Frame

    local gridLayout = instance.create("UIGridLayout", {
        CellSize = UDim2.fromOffset(minCellW, cellH),
        CellPadding = UDim2.fromOffset(gap, gap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = frame,
    }) :: UIGridLayout
    local syncFrameHeight = layoutEngine.bindVerticalContent(frame, gridLayout :: any)

    local function reflowGrid()
        local w = frame.AbsoluteSize.X
        if w <= 0 then return end
        local cols = math.clamp(math.floor((w + gap) / (minCellW + gap)), 1, maxCols)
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
    syncFrameHeight()

    return createProxyGroup(parentGroup, frame)
end

return container
