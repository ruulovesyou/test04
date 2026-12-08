--!strict
-- src/utility/drag.lua
-- 60fps frame-throttled, viewport-clamped window dragging and resizing

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local drag = {}

local function getViewportSize(): Vector2
    return runtime.getViewportSize()
end

function drag.clampWindow(target: GuiObject, scaleFn: (() -> number)?, minSize: Vector2?)
    local min = minSize or Vector2.new(380, 280)
    local s = if scaleFn then math.max(0.5, scaleFn()) else 1
    local vp = getViewportSize()
    local vw = vp.X / s
    local vh = vp.Y / s

    local curW = target.Size.X.Offset
    local curH = target.Size.Y.Offset
    local width = math.clamp(curW, math.min(min.X, vw), vw)
    local height = math.clamp(curH, math.min(min.Y, vh), vh)
    local left = math.clamp(target.Position.X.Offset, 0, math.max(0, vw - width))
    local top = math.clamp(target.Position.Y.Offset, 0, math.max(0, vh - height))

    target.Size = UDim2.fromOffset(math.round(width), math.round(height))
    target.Position = UDim2.fromOffset(math.round(left), math.round(top))
end

function drag.makeDraggable(
    handle: GuiObject,
    target: GuiObject,
    options: { scaleFn: (() -> number)?, canStart: (() -> boolean)?, onStart: (() -> ())?, onEnd: (() -> ())?, userInputService: UserInputService? }?
): () -> ()
    local opts = options or {}
    local uis = opts.userInputService or runtime.UserInputService
    local dragging = false
    local activeInput: InputObject? = nil
    local dragStart = Vector2.zero
    local startX = 0
    local startY = 0
    local curX = 0
    local curY = 0
    local goalX = 0
    local goalY = 0
    local connections: { RBXScriptConnection } = {}
    local activeConns: { RBXScriptConnection } = {}

    local function computeClampedGoal(posX: number, posY: number): (number, number)
        local s = if opts.scaleFn then math.max(0.5, opts.scaleFn()) else 1
        local delta = (Vector2.new(posX, posY) - dragStart) / s
        local vp = getViewportSize()
        local vw = vp.X / s
        local vh = vp.Y / s
        local w = target.Size.X.Offset
        local h = target.Size.Y.Offset
        local gx = math.clamp(startX + delta.X, 0, math.max(0, vw - w))
        local gy = math.clamp(startY + delta.Y, 0, math.max(0, vh - h))
        return gx, gy
    end

    local function stopDrag()
        if not dragging then return end
        dragging = false
        activeInput = nil
        for _, c in ipairs(activeConns) do pcall(function() c:Disconnect() end) end
        table.clear(activeConns)
        target.Position = UDim2.fromOffset(math.round(goalX), math.round(goalY))
        drag.clampWindow(target, opts.scaleFn)
        if opts.onEnd then opts.onEnd() end
    end

    local rs = runtime.RunService
    local stepSignal = if rs then (rs :: any).RenderStepped or (rs :: any).Heartbeat else nil

    table.insert(connections, handle.InputBegan:Connect(function(input)
        if opts.canStart and not opts.canStart() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            stopDrag()
            if opts.onStart then opts.onStart() end
            dragging = true
            activeInput = input
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startX = target.Position.X.Offset
            startY = target.Position.Y.Offset
            curX = startX
            curY = startY
            goalX = startX
            goalY = startY
            if uis then
                table.insert(activeConns, uis.InputEnded:Connect(function(endInp)
                    if endInp == activeInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                        stopDrag()
                    end
                end))
                table.insert(activeConns, uis.InputChanged:Connect(function(chgInp)
                    if not dragging or (opts.canStart and not opts.canStart()) then return end
                    if chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeInput then
                        goalX, goalY = computeClampedGoal(chgInp.Position.X, chgInp.Position.Y)
                        if not stepSignal then
                            curX, curY = goalX, goalY
                            target.Position = UDim2.fromOffset(curX, curY)
                        end
                    end
                end))
                if stepSignal then
                    table.insert(activeConns, stepSignal:Connect(function(dt: number)
                        if not dragging then return end
                        local dx = goalX - curX
                        local dy = goalY - curY
                        if math.abs(dx) < 0.05 and math.abs(dy) < 0.05 then
                            if curX ~= goalX or curY ~= goalY then
                                curX, curY = goalX, goalY
                                target.Position = UDim2.fromOffset(curX, curY)
                            end
                            return
                        end
                        local alpha = math.clamp(1 - math.exp(-34 * math.clamp(dt or (1 / 60), 1 / 240, 0.1)), 0, 1)
                        curX += dx * alpha
                        curY += dy * alpha
                        target.Position = UDim2.fromOffset(curX, curY)
                    end))
                end
                if typeof((uis :: any).WindowFocusReleased) ~= "nil" then
                    table.insert(activeConns, uis.WindowFocusReleased:Connect(stopDrag))
                end
            end
        end
    end))

    return function()
        stopDrag()
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
    end
end

function drag.makeResizable(
    handle: GuiObject,
    target: GuiObject,
    minSize: Vector2?,
    options: { scaleFn: (() -> number)?, canStart: (() -> boolean)?, onStart: (() -> ())?, onResize: ((Vector2) -> ())?, onEnd: (() -> ())?, userInputService: UserInputService? }?
): () -> ()
    local opts = options or {}
    local uis = opts.userInputService or runtime.UserInputService
    local min = minSize or Vector2.new(380, 280)
    local resizing = false
    local activeInput: InputObject? = nil
    local resizeStart = Vector2.zero
    local startSize = Vector2.new(target.Size.X.Offset, target.Size.Y.Offset)
    local connections: { RBXScriptConnection } = {}
    local activeConns: { RBXScriptConnection } = {}

    local function stopResize()
        if not resizing then return end
        resizing = false
        activeInput = nil
        for _, c in ipairs(activeConns) do pcall(function() c:Disconnect() end) end
        table.clear(activeConns)
        if opts.onEnd then opts.onEnd() end
    end

    local applyResize = runtime.frameThrottle(function(posX: number, posY: number)
        if not resizing or (opts.canStart and not opts.canStart()) then return end
        local s = if opts.scaleFn then math.max(0.5, opts.scaleFn()) else 1
        local delta = (Vector2.new(posX, posY) - resizeStart) / s
        local vp = getViewportSize()
        local maxW = (vp.X / s) - target.Position.X.Offset
        local maxH = (vp.Y / s) - target.Position.Y.Offset
        local newW = math.clamp(startSize.X + delta.X, math.min(min.X, maxW), math.max(min.X, maxW))
        local newY = math.clamp(startSize.Y + delta.Y, math.min(min.Y, maxH), math.max(min.Y, maxH))
        target.Size = UDim2.fromOffset(math.round(newW), math.round(newY))
        if opts.onResize then
            opts.onResize(Vector2.new(newW, newY))
        end
    end)

    table.insert(connections, handle.InputBegan:Connect(function(input)
        if opts.canStart and not opts.canStart() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            stopResize()
            if opts.onStart then opts.onStart() end
            resizing = true
            activeInput = input
            resizeStart = Vector2.new(input.Position.X, input.Position.Y)
            startSize = Vector2.new(target.Size.X.Offset, target.Size.Y.Offset)
            if uis then
                table.insert(activeConns, uis.InputEnded:Connect(function(endInp)
                    if endInp == activeInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                        stopResize()
                    end
                end))
                table.insert(activeConns, uis.InputChanged:Connect(function(chgInp)
                    if resizing and (chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeInput) then
                        applyResize(chgInp.Position.X, chgInp.Position.Y)
                    end
                end))
                if typeof((uis :: any).WindowFocusReleased) ~= "nil" then
                    table.insert(activeConns, uis.WindowFocusReleased:Connect(stopResize))
                end
            end
        end
    end))

    return function()
        stopResize()
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
    end
end

return drag
