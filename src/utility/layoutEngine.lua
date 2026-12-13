--!strict
-- src/utility/layoutEngine.lua
-- Opt-in responsive breakpoints with +/-8px hysteresis and native Roblox constraint helpers

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")

local layoutEngine = {}

local HYSTERESIS_PX = 8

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
function layoutEngine.bindVerticalContent(target: GuiObject, listLayout: UIListLayout, paddingY: number?): () -> ()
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
        local measured = if listSize and typeof(listSize.Y) == "number" then listSize.Y else 0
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
            if count > 1 and not horizontal and listLayout:IsA("UIListLayout") then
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

return layoutEngine
