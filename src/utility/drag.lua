--!strict
-- src/utility/drag.lua
-- 60fps frame-throttled, viewport-clamped window dragging and resizing

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local drag = {}

local function getViewportSize(target: GuiObject?): Vector2
    -- A panel's overlay parent is the authoritative logical viewport for
    -- UIScale-aware dragging. The camera fallback is retained for controls
    -- that are not parented to a GuiObject yet.
    local parent = target and target.Parent
    local parentSize = if parent then parent.AbsoluteSize else Vector2.zero
    local targetFits = if target and target.Position and target.Size then
        parentSize.X >= target.Position.X.Offset + target.Size.X.Offset
            and parentSize.Y >= target.Position.Y.Offset + target.Size.Y.Offset
        else false
    if parentSize.X > 0 and parentSize.Y > 0 and targetFits then
        return parentSize
    end
    return runtime.getViewportSize()
end

function drag.clampWindow(target: GuiObject, scaleFn: (() -> number)?, minSize: Vector2?)
    local min = minSize or Vector2.new(380, 280)
    local s = if scaleFn then math.max(0.5, scaleFn()) else 1
    local vp = getViewportSize(target)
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
            local vp = getViewportSize(target)
            cachedMaxX = math.max(0, (vp.X / cachedScale) - target.Size.X.Offset)
            cachedMaxY = math.max(0, (vp.Y / cachedScale) - target.Size.Y.Offset)
            -- InputChanged.Position is the authoritative screen-space point for
            -- both Roblox mouse and touch input. Polling GetMouseLocation can
            -- return a stale/zero point under UIScale and in headless clients.
            useMousePoll = false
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
    options: { direction: string?, scaleFn: (() -> number)?, canStart: (() -> boolean)?, onStart: (() -> ())?, onResize: ((Vector2) -> ())?, onEnd: (() -> ())?, userInputService: UserInputService? }?
): () -> ()
    local opts = options or {}
    local uis = opts.userInputService or runtime.UserInputService
    local min = minSize or Vector2.new(380, 280)
    local direction = opts.direction or "BottomRight"
    local growsLeft = direction == "Left" or direction == "TopLeft" or direction == "BottomLeft"
    local growsRight = direction == "Right" or direction == "TopRight" or direction == "BottomRight"
    local growsTop = direction == "Top" or direction == "TopLeft" or direction == "TopRight"
    local growsBottom = direction == "Bottom" or direction == "BottomLeft" or direction == "BottomRight"
    local resizing = false
    local activeInput: InputObject? = nil
    local useMousePoll = false
    local resizeStart = Vector2.zero
    local cachedScale = 1
    local cachedViewport = Vector2.new(1920, 1080)
    local startX = 0
    local startY = 0
    local curX = 0
    local curY = 0
    local goalX = 0
    local goalY = 0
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

    local function updateSizeGoal(posX: number, posY: number)
        local dx = (posX - resizeStart.X) / cachedScale
        local dy = (posY - resizeStart.Y) / cachedScale
        local viewportW = cachedViewport.X / cachedScale
        local viewportH = cachedViewport.Y / cachedScale
        local maxW = if growsLeft then math.min(viewportW, startX + startW) elseif growsRight then math.min(viewportW, viewportW - startX) else startW
        local maxH = if growsTop then math.min(viewportH, startY + startH) elseif growsBottom then math.min(viewportH, viewportH - startY) else startH
        maxW = math.max(0, maxW)
        maxH = math.max(0, maxH)

        local proposedW = if growsLeft then startW - dx elseif growsRight then startW + dx else startW
        local proposedH = if growsTop then startH - dy elseif growsBottom then startH + dy else startH
        goalW = math.clamp(proposedW, math.min(min.X, maxW), math.max(min.X, maxW))
        goalH = math.clamp(proposedH, math.min(min.Y, maxH), math.max(min.Y, maxH))
        goalX = if growsLeft then startX + startW - goalW else startX
        goalY = if growsTop then startY + startH - goalH else startY
    end

    local function stopResize()
        if not resizing then return end
        resizing = false
        activeInput = nil
        useMousePoll = false
        for _, c in ipairs(activeConns) do pcall(function() c:Disconnect() end) end
        table.clear(activeConns)
        local fw, fh = math.round(goalW), math.round(goalH)
        local fx, fy = math.round(goalX), math.round(goalY)
        target.Position = UDim2.fromOffset(fx, fy)
        target.Size = UDim2.fromOffset(fw, fh)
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
            cachedViewport = getViewportSize(target)
            -- Keep resize coordinates on the same InputChanged path as drag;
            -- GetMouseLocation can disagree with UIScale-aware input events.
            useMousePoll = false
            if useMousePoll and uis then
                resizeStart = (uis :: any):GetMouseLocation()
            else
                resizeStart = Vector2.new(input.Position.X, input.Position.Y)
            end
            startX = target.Position.X.Offset
            startY = target.Position.Y.Offset
            startW = target.Size.X.Offset
            startH = target.Size.Y.Offset
            curX, curY = startX, startY
            goalX, goalY = startX, startY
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
                                curX, curY = goalX, goalY
                                curW, curH = goalW, goalH
                                target.Position = UDim2.fromOffset(math.round(curX), math.round(curY))
                                target.Size = UDim2.fromOffset(math.round(curW), math.round(curH))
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
                        local dx = goalX - curX
                        local dy = goalY - curY
                        local dw = goalW - curW
                        local dh = goalH - curH
                        if math.abs(dx) < 0.05 and math.abs(dy) < 0.05 and math.abs(dw) < 0.05 and math.abs(dh) < 0.05 then
                            if curX ~= goalX or curY ~= goalY or curW ~= goalW or curH ~= goalH then
                                curX, curY = goalX, goalY
                                curW, curH = goalW, goalH
                                target.Position = UDim2.fromOffset(math.round(curX), math.round(curY))
                                target.Size = UDim2.fromOffset(math.round(curW), math.round(curH))
                                if opts.onResize then opts.onResize(Vector2.new(curW, curH)) end
                            end
                            return
                        end
                        local alpha = math.clamp(1 - math.exp(-32 * math.clamp(dt or (1 / 60), 1 / 500, 0.1)), 0, 1)
                        curX += dx * alpha
                        curY += dy * alpha
                        curW += dw * alpha
                        curH += dh * alpha
                        target.Position = UDim2.fromOffset(math.round(curX), math.round(curY))
                        target.Size = UDim2.fromOffset(math.round(curW), math.round(curH))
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
