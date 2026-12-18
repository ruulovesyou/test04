--!strict
-- src/utility/layoutEngine.lua
-- Opt-in responsive breakpoints with +/-8px hysteresis and native Roblox constraint helpers

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")

local layoutEngine = {}

local HYSTERESIS_PX = 8
function layoutEngine.atBreakpoint(width: number, threshold: number, previous: boolean?): boolean
    if previous == nil then return width >= threshold end
    return width >= threshold + (if previous then -HYSTERESIS_PX else HYSTERESIS_PX)
end


local function isGuiObject(value: any): boolean
    local ok, result = pcall(function() return value and value:IsA("GuiObject") end)
    return ok and result == true
end

local function childHeight(child: any): number
    local ok, size = pcall(function() return child.AbsoluteSize end)
    if ok and size and typeof(size.Y) == "number" then
        return math.max(0, size.Y)
    end
    return 0
end

-- Resolve vertical content once at the layout boundary. AutomaticSize on every
-- ancestor creates a feedback loop when a row changes width or visibility.
-- This helper leaves X sizing untouched and owns only the Y offset.
function layoutEngine.bindVerticalContent(target: GuiObject, listLayout: UIListLayout, paddingY: number?, scaleProvider: (() -> number)?): () -> ()
    local pad = math.max(0, paddingY or 0)
    local syncing = false
    local syncScheduled = false
    local connections: { RBXScriptConnection } = {}
    local childStates: { [GuiObject]: { visible: boolean, height: number, connections: { RBXScriptConnection } } } = {}
    local destroyed = false

    local function childHeightNow(child: GuiObject): number
        return childHeight(child)
    end

    local function disconnectChild(child: GuiObject)
        local state = childStates[child]
        if not state then return end
        for _, connection in ipairs(state.connections) do
            pcall(function() connection:Disconnect() end)
        end
        childStates[child] = nil
    end

    local function sync()
        if destroyed or syncing or not target then return end
        syncing = true
        local listSize = listLayout.AbsoluteContentSize
        local scale = if scaleProvider then math.max(0.5, scaleProvider()) else 1
        local measured = if listSize and typeof(listSize.Y) == "number" then listSize.Y / scale else 0
        local content = if target.Visible then (measured + pad) else 0
        -- A native measurement already excludes hidden rows. Only estimate
        -- while the engine has not yet measured this layout.
        if target.Visible and measured <= 0 then
            local horizontal = listLayout.FillDirection == Enum.FillDirection.Horizontal
            local total, count = 0, 0
            for _, state in pairs(childStates) do
                if state.visible then
                    total = if horizontal then math.max(total, state.height) else total + state.height
                    count += 1
                end
            end
            if listLayout:IsA("UIGridLayout") then
                local cols = math.max(1, listLayout.FillDirectionMaxCells or 1)
                local rows = math.ceil(count / cols)
                total = rows * listLayout.CellSize.Y.Offset + math.max(0, rows - 1) * listLayout.CellPadding.Y.Offset
            elseif count > 1 and not horizontal and listLayout:IsA("UIListLayout") then
                total += (count - 1) * (listLayout.Padding.Offset or 0)
            end
            content = total + pad
        end
        local height = math.max(0, math.ceil(content))
        if target.AutomaticSize ~= Enum.AutomaticSize.None then
            target.AutomaticSize = Enum.AutomaticSize.None
        end
        if target.Size.Y.Scale ~= 0 or target.Size.Y.Offset ~= height then
            target.Size = UDim2.new(target.Size.X.Scale, target.Size.X.Offset, 0, height)
        end
        syncing = false
    end

    local function requestSync()
        if syncScheduled then return end
        syncScheduled = true
        task.defer(function()
            syncScheduled = false
            if not destroyed then sync() end
        end)
    end

    local function bindChild(child: Instance)
        if not isGuiObject(child) then return end
        local guiChild = child :: GuiObject
        if childStates[guiChild] then return end
        local state = { visible = guiChild.Visible, height = childHeightNow(guiChild), connections = {} }
        childStates[guiChild] = state
        local function refresh()
            if destroyed then return end
            state.visible = guiChild.Visible
            state.height = childHeightNow(guiChild)
            requestSync()
        end
        local visibleSignal = guiChild:GetPropertyChangedSignal("Visible")
        local sizeSignal = guiChild:GetPropertyChangedSignal("AbsoluteSize")
        if visibleSignal and typeof(visibleSignal.Connect) == "function" then table.insert(state.connections, visibleSignal:Connect(refresh)) end
        if sizeSignal and typeof(sizeSignal.Connect) == "function" then table.insert(state.connections, sizeSignal:Connect(refresh)) end
    end

    for _, child in ipairs(target:GetChildren()) do bindChild(child) end

    if typeof(listLayout.GetPropertyChangedSignal) == "function" then
        local signal = listLayout:GetPropertyChangedSignal("AbsoluteContentSize")
        if signal and typeof(signal.Connect) == "function" then table.insert(connections, signal:Connect(requestSync)) end
    end
    if typeof(target.GetPropertyChangedSignal) == "function" then
        local visibleSignal = target:GetPropertyChangedSignal("Visible")
        if visibleSignal and typeof(visibleSignal.Connect) == "function" then table.insert(connections, visibleSignal:Connect(requestSync)) end
        local childAdded = target.ChildAdded
        if childAdded and typeof(childAdded.Connect) == "function" then table.insert(connections, childAdded:Connect(function(child)
            bindChild(child)
            requestSync()
        end)) end
        local childRemoved = target.ChildRemoved
        if childRemoved and typeof(childRemoved.Connect) == "function" then table.insert(connections, childRemoved:Connect(function(child)
            if isGuiObject(child) then disconnectChild(child :: GuiObject) end
            requestSync()
        end)) end
    end
    instance.own(target, function()
        destroyed = true
        for _, connection in ipairs(connections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(connections)
        for child in pairs(childStates) do disconnectChild(child) end
    end)
    sync()
    return sync
end

function layoutEngine.bindMaxHeight(target: GuiObject, children: { GuiObject }, paddingY: number?): () -> ()
    local pad = math.max(0, paddingY or 0)
    local syncing = false
    local syncScheduled = false
    local connections: { RBXScriptConnection } = {}
    local destroyed = false
    local lastHeight: number? = nil
    local function sync()
        if destroyed or syncing or not target then return end
        syncing = true
        local maxHeight = 0
        for _, child in ipairs(children) do
            if child and child.Visible then
                maxHeight = math.max(maxHeight, child.AbsoluteSize.Y)
            end
        end
        local height = math.ceil(maxHeight + pad)
        if target.AutomaticSize ~= Enum.AutomaticSize.None then
            target.AutomaticSize = Enum.AutomaticSize.None
        end
        if lastHeight ~= height or target.Size.Y.Scale ~= 0 then
            target.Size = UDim2.new(target.Size.X.Scale, target.Size.X.Offset, 0, height)
            lastHeight = height
        end
        syncing = false
    end

    local function requestSync()
        if syncScheduled then return end
        syncScheduled = true
        task.defer(function()
            syncScheduled = false
            if not destroyed then sync() end
        end)
    end
    for _, child in ipairs(children) do
        if child and typeof(child.GetPropertyChangedSignal) == "function" then
            local sizeSignal = child:GetPropertyChangedSignal("AbsoluteSize")
            local visibleSignal = child:GetPropertyChangedSignal("Visible")
            if sizeSignal and typeof(sizeSignal.Connect) == "function" then table.insert(connections, sizeSignal:Connect(requestSync)) end
            if visibleSignal and typeof(visibleSignal.Connect) == "function" then table.insert(connections, visibleSignal:Connect(requestSync)) end
        end
    end
    instance.own(target, function()
        destroyed = true
        for _, connection in ipairs(connections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(connections)
    end)
    sync()
    return sync
end

function layoutEngine.createBreakpointEvaluator(breakpoints: { [string]: number }?)
    local bp = breakpoints or { sm = 420, md = 680, lg = 960 }
    local ordered: { { name: string, minW: number } } = {}
    for k, v in pairs(bp) do
        if typeof(k) == "string" and typeof(v) == "number" then
            table.insert(ordered, { name = k, minW = v })
        end
    end
    table.sort(ordered, function(a, b) return a.minW < b.minW end)

    local current: string? = nil

    return function(effectiveWidth: number): string
        if #ordered == 0 then
            return "default"
        end
        if current == nil then
            local chosen = ordered[1].name
            for _, entry in ipairs(ordered) do
                if effectiveWidth >= entry.minW then
                    chosen = entry.name
                end
            end
            current = chosen
            return chosen
        end
        -- Apply hysteresis around thresholds
        local curIdx = 1
        for i, entry in ipairs(ordered) do
            if entry.name == current then
                curIdx = i
                break
            end
        end
        while curIdx < #ordered and effectiveWidth >= ordered[curIdx + 1].minW + HYSTERESIS_PX do curIdx += 1 end
        while curIdx > 1 and effectiveWidth < ordered[curIdx].minW - HYSTERESIS_PX do curIdx -= 1 end
        current = ordered[curIdx].name
        return current :: string
    end
end

function layoutEngine.applyConstraints(target: GuiObject, opts: { MinSize: Vector2?, MaxSize: Vector2?, AspectRatio: number? }?)
    if not target or not opts then return end
    if opts.MinSize or opts.MaxSize then
        instance.create("UISizeConstraint", {
            MinSize = opts.MinSize or Vector2.new(0, 0),
            MaxSize = opts.MaxSize or Vector2.new(math.huge, math.huge),
            Parent = target,
        })
    end
    if typeof(opts.AspectRatio) == "number" and opts.AspectRatio > 0 then
        instance.create("UIAspectRatioConstraint", {
            AspectRatio = opts.AspectRatio,
            Parent = target,
        })
    end
end

-- Allocate a line in logical pixels. Freeze constrained children before sharing the remainder.
function layoutEngine.allocateLine(items, width, gap)
    local remaining = math.max(0, width - gap * (#items - 1))
    local widths, flexible = {}, {}
    local minimum = 0
    for i, item in ipairs(items) do
        local fixed = item.width
        if typeof(fixed) == "number" then
            widths[i] = math.clamp(fixed, item.min, item.max)
            remaining -= widths[i]
        else
            minimum += item.min
            flexible[i] = true
        end
    end
    if remaining < minimum then
        local total = width - gap * (#items - 1) - remaining + minimum
        local fraction = math.max(0, width - gap * (#items - 1)) / math.max(1, total)
        for i, item in ipairs(items) do widths[i] = (widths[i] or item.min) * fraction end
        return widths
    end
    while next(flexible) do
        local weight = 0
        for i in pairs(flexible) do weight += items[i].weight end
        local freeze
        for i in pairs(flexible) do
            local item = items[i]
            local ideal = remaining * item.weight / weight
            widths[i] = math.clamp(ideal, item.min, item.max)
            if ideal < item.min then freeze = i break end
            if ideal > item.max then freeze = i end
        end
        if not freeze then break end
        flexible[freeze] = nil
        remaining -= widths[freeze]
    end
    return widths
end

function layoutEngine.arrangeGroup(owner, width, scale)
    local cfg, host = owner._layout, owner._container
    local y, line, required = 0, {}, 0
    local singleLine = true
    for _, item in ipairs(owner._items) do
        if item.width == "full" and item.view.Parent == host and item.view.Visible then singleLine = false break end
    end
    local function flush()
        if #line == 0 then return end
        local gap = math.min(cfg.gap, width / math.max(1, #line - 1))
        local stacked = cfg.direction == "column" or (cfg.responsive and #line > 1 and
            width < required + (if line[1].stacked then HYSTERESIS_PX else 0))
        line[1].stacked = stacked
        local widths = if stacked then {} else layoutEngine.allocateLine(line, width, gap)
        local tallest = 0
        for i, item in ipairs(line) do
            local view = item.view
            local w = widths[i] or math.min(width, item.max, if typeof(item.width) == "number" then math.max(item.min, item.width) else width)
            if item.width == "full" or (stacked and cfg.align == "stretch") then w = width end
            item.w = math.max(0, w)
            if item.group then
                item.h = item.group:_measure(item.w, scale)
            else
                if view.Size.X.Scale ~= 0 or view.Size.X.Offset ~= math.round(w) then
                    view.Size = UDim2.new(0, w, view.Size.Y.Scale, view.Size.Y.Offset)
                end
                item.h = view.AbsoluteSize.Y / scale
            end
            tallest = math.max(tallest, item.h)
        end
        if not stacked and cfg.height and singleLine then
            local available = cfg.height - owner._padding * 2 - (if cfg.header then 36 else 0)
            tallest = math.max(tallest, available)
        end
        local x = 0
        local factor = if cfg.align == "center" then 0.5 elseif cfg.align == "end" then 1 else 0
        for _, item in ipairs(line) do
            local view = item.view
            if stacked then
                view.Position = UDim2.fromOffset((width - item.w) * factor, y)
                y += item.h + cfg.gap
            else
                if cfg.align == "stretch" and item.group and not item.group._folded and not item.group._folding then
                    view.Size = UDim2.fromOffset(item.w, tallest)
                end
                view.Position = UDim2.fromOffset(x, y + (if cfg.align == "stretch" then 0 else (tallest - item.h) * factor))
                x += item.w + gap
            end
        end
        if not stacked then y += tallest + cfg.gap end
        line, required = {}, 0
    end
    for _, item in ipairs(owner._items) do
        if item.view.Parent ~= host or not item.view.Visible then continue end
        if item.width == "full" then flush() end
        if #line > 0 then required += cfg.gap end
        required += if typeof(item.width) == "number" then math.clamp(item.width, item.min, item.max) else item.min
        table.insert(line, item)
        if item.width == "full" or cfg.direction == "column" then flush() end
    end
    flush()
    return math.max(0, y - cfg.gap)
end

return layoutEngine
