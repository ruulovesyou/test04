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
    options: { scaleFn: (() -> number)?, canStart: (() -> boolean)?, onStart: (() -> ())?, onMove: (() -> ())?, onEnd: (() -> ())?, userInputService: UserInputService? }?
): () -> ()
    local opts = options or {}
    local uis = opts.userInputService or runtime.UserInputService
    local dragging = false
    local activeInput: InputObject? = nil
    local useMousePoll = false
    local dragStart = Vector2.zero
    local cachedScale = 1
    local cachedMaxX = 0
    local cachedMaxY = 0
    local startX = 0
    local startY = 0
    local curX = 0
    local curY = 0
    local goalX = 0
    local goalY = 0
    local connections: { RBXScriptConnection } = {}
    local activeConns: { RBXScriptConnection } = {}

    local function updateGoal(posX: number, posY: number)
        local dx = (posX - dragStart.X) / cachedScale
        local dy = (posY - dragStart.Y) / cachedScale
        goalX = math.clamp(startX + dx, 0, cachedMaxX)
        goalY = math.clamp(startY + dy, 0, cachedMaxY)
    end

    local function stopDrag()
        if not dragging then return end
        dragging = false
        activeInput = nil
        useMousePoll = false
        for _, c in ipairs(activeConns) do pcall(function() c:Disconnect() end) end
        table.clear(activeConns)
        target.Position = UDim2.fromOffset(math.round(goalX), math.round(goalY))
        drag.clampWindow(target, opts.scaleFn)
        if opts.onMove then opts.onMove() end
        if opts.onEnd then opts.onEnd() end
    end

    local rs = runtime.RunService
    local stepSignal = if rs then (rs :: any).RenderStepped or (rs :: any).Heartbeat else nil
    local canPollMouse = uis ~= nil and typeof((uis :: any).GetMouseLocation) == "function"

    table.insert(connections, handle.InputBegan:Connect(function(input)
        if opts.canStart and not opts.canStart() then return end
        local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        if isMouse or isTouch then
            stopDrag()
            if opts.onStart then opts.onStart() end
            dragging = true
            activeInput = input
            cachedScale = if opts.scaleFn then math.max(0.5, opts.scaleFn()) else 1
            local vp = getViewportSize()
            cachedMaxX = math.max(0, (vp.X / cachedScale) - target.Size.X.Offset)
            cachedMaxY = math.max(0, (vp.Y / cachedScale) - target.Size.Y.Offset)
            useMousePoll = isMouse and canPollMouse and stepSignal ~= nil
            if useMousePoll and uis then
                dragStart = (uis :: any):GetMouseLocation()
            else
                dragStart = Vector2.new(input.Position.X, input.Position.Y)
            end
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
                if not useMousePoll then
                    table.insert(activeConns, uis.InputChanged:Connect(function(chgInp)
                        if not dragging or (opts.canStart and not opts.canStart()) then return end
                        if chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeInput then
                            updateGoal(chgInp.Position.X, chgInp.Position.Y)
                            if not stepSignal then
                                curX, curY = goalX, goalY
                                target.Position = UDim2.fromOffset(curX, curY)
                                if opts.onMove then opts.onMove() end
                            end
                        end
                    end))
                end
                if stepSignal then
                    table.insert(activeConns, stepSignal:Connect(function(dt: number)
                        if not dragging then return end
                        if useMousePoll and uis then
                            local mPos = (uis :: any):GetMouseLocation()
                            updateGoal(mPos.X, mPos.Y)
                        end
                        local dx = goalX - curX
                        local dy = goalY - curY
                        if math.abs(dx) < 0.05 and math.abs(dy) < 0.05 then
                            if curX ~= goalX or curY ~= goalY then
                                curX, curY = goalX, goalY
                                target.Position = UDim2.fromOffset(curX, curY)
                                if opts.onMove then opts.onMove() end
                            end
                            return
                        end
                        local alpha = math.clamp(1 - math.exp(-38 * math.clamp(dt or (1 / 60), 1 / 500, 0.1)), 0, 1)
                        curX += dx * alpha
                        curY += dy * alpha
                        target.Position = UDim2.fromOffset(curX, curY)
                        if opts.onMove then opts.onMove() end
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
    options: { left: boolean?, top: boolean?, resizeX: boolean?, resizeY: boolean?, scaleFn: (() -> number)?, canStart: (() -> boolean)?, onStart: (() -> ())?, onResize: ((Vector2) -> ())?, onEnd: (() -> ())?, userInputService: UserInputService? }?
): () -> ()
    local opts = options or {}
    local uis = opts.userInputService or runtime.UserInputService
    local min = minSize or Vector2.new(380, 280)
    local resizing = false
    local activeInput: InputObject? = nil
    local useMousePoll = false
    local resizeStart = Vector2.zero
    local cachedScale = 1
    local cachedMaxW = 1920
    local cachedMaxH = 1080
    local startW = target.Size.X.Offset
    local startH = target.Size.Y.Offset
    local curW = startW
    local curH = startH
    local goalW = startW
    local goalH = startH
    local lastNotifiedW = startW
    local lastNotifiedH = startH
    local connections: { RBXScriptConnection } = {}
    local activeConns: { RBXScriptConnection } = {}

    local originX, originY = 0, 0
    local function applySize(w, h)
        if opts.left or opts.top then
            target.Position = UDim2.fromOffset(if opts.left then originX + startW - w else originX, if opts.top then originY + startH - h else originY)
        end
        target.Size = UDim2.fromOffset(w, h)
    end
    local function updateSizeGoal(posX: number, posY: number)
        local dx = (posX - resizeStart.X) / cachedScale
        local dy = (posY - resizeStart.Y) / cachedScale
        goalW = if opts.resizeX == false then startW else math.clamp(startW + (if opts.left then -dx else dx), math.min(min.X, cachedMaxW), math.max(min.X, cachedMaxW))
        goalH = if opts.resizeY == false then startH else math.clamp(startH + (if opts.top then -dy else dy), math.min(min.Y, cachedMaxH), math.max(min.Y, cachedMaxH))
    end

    local function stopResize()
        if not resizing then return end
        resizing = false
        activeInput = nil
        useMousePoll = false
        for _, c in ipairs(activeConns) do pcall(function() c:Disconnect() end) end
        table.clear(activeConns)
        local fw, fh = math.round(goalW), math.round(goalH)
        applySize(fw, fh)
        if opts.onResize then opts.onResize(Vector2.new(fw, fh)) end
        if opts.onEnd then opts.onEnd() end
    end

    local rs = runtime.RunService
    local stepSignal = if rs then (rs :: any).RenderStepped or (rs :: any).Heartbeat else nil
    local canPollMouse = uis ~= nil and typeof((uis :: any).GetMouseLocation) == "function"

    table.insert(connections, handle.InputBegan:Connect(function(input)
        if opts.canStart and not opts.canStart() then return end
        local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        if isMouse or isTouch then
            stopResize()
            if opts.onStart then opts.onStart() end
            resizing = true
            activeInput = input
            cachedScale = if opts.scaleFn then math.max(0.5, opts.scaleFn()) else 1
            local vp = getViewportSize()
            cachedMaxW = (vp.X / cachedScale) - target.Position.X.Offset
            cachedMaxH = (vp.Y / cachedScale) - target.Position.Y.Offset
            useMousePoll = isMouse and canPollMouse and stepSignal ~= nil
            if useMousePoll and uis then
                resizeStart = (uis :: any):GetMouseLocation()
            else
                resizeStart = Vector2.new(input.Position.X, input.Position.Y)
            end
            startW = target.Size.X.Offset
            startH = target.Size.Y.Offset
            originX, originY = target.Position.X.Offset, target.Position.Y.Offset
            if opts.left then cachedMaxW = originX + startW end
            if opts.top then cachedMaxH = originY + startH end
            curW, curH = startW, startH
            goalW, goalH = startW, startH
            lastNotifiedW, lastNotifiedH = startW, startH
            if uis then
                table.insert(activeConns, uis.InputEnded:Connect(function(endInp)
                    if endInp == activeInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                        stopResize()
                    end
                end))
                if not useMousePoll then
                    table.insert(activeConns, uis.InputChanged:Connect(function(chgInp)
                        if not resizing or (opts.canStart and not opts.canStart()) then return end
                        if chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeInput then
                            updateSizeGoal(chgInp.Position.X, chgInp.Position.Y)
                            if not stepSignal then
                                curW, curH = goalW, goalH
                                applySize(math.round(curW), math.round(curH))
                                if opts.onResize then opts.onResize(Vector2.new(curW, curH)) end
                            end
                        end
                    end))
                end
                if stepSignal then
                    table.insert(activeConns, stepSignal:Connect(function(dt: number)
                        if not resizing then return end
                        if useMousePoll and uis then
                            local mPos = (uis :: any):GetMouseLocation()
                            updateSizeGoal(mPos.X, mPos.Y)
                        end
                        local dw = goalW - curW
                        local dh = goalH - curH
                        if math.abs(dw) < 0.05 and math.abs(dh) < 0.05 then
                            if curW ~= goalW or curH ~= goalH then
                                curW, curH = goalW, goalH
                                applySize(math.round(curW), math.round(curH))
                                if opts.onResize then opts.onResize(Vector2.new(curW, curH)) end
                            end
                            return
                        end
                        local alpha = math.clamp(1 - math.exp(-32 * math.clamp(dt or (1 / 60), 1 / 500, 0.1)), 0, 1)
                        curW += dw * alpha
                        curH += dh * alpha
                        applySize(math.round(curW), math.round(curH))
                        if opts.onResize and (math.abs(curW - lastNotifiedW) >= 1 or math.abs(curH - lastNotifiedH) >= 1) then
                            lastNotifiedW, lastNotifiedH = curW, curH
                            opts.onResize(Vector2.new(curW, curH))
                        end
                    end))
                end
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
