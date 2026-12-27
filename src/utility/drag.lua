--!strict
-- src/utility/drag.lua
-- 60fps frame-throttled, viewport-clamped window dragging and resizing

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local drag = {}

local function getViewportSize(): Vector2
    return runtime.getViewportSize()
end

local GRAB_X = 48
local GRAB_Y = 36

local function dragBounds(vw: number, vh: number, width: number, height: number, unclamped: boolean): (number, number, number, number)
    if unclamped then
        return math.min(0, GRAB_X - width), math.max(0, vw - GRAB_X), 0, math.max(0, vh - GRAB_Y)
    end
    return 0, math.max(0, vw - width), 0, math.max(0, vh - height)
end

function drag.clampWindow(target: GuiObject, scaleFn: (() -> number)?, minSize: Vector2?, unclampedFn: (() -> boolean)?)
    local min = minSize or Vector2.new(380, 280)
    local s = if scaleFn then math.max(0.5, scaleFn()) else 1
    local vp = getViewportSize()
    local vw = vp.X / s
    local vh = vp.Y / s

    local curW = target.Size.X.Offset
    local curH = target.Size.Y.Offset
    local width = math.clamp(curW, math.min(min.X, vw), vw)
    local height = math.clamp(curH, math.min(min.Y, vh), vh)
    local minX, maxX, minY, maxY = dragBounds(vw, vh, width, height, unclampedFn ~= nil and unclampedFn() == true)
    local left = math.clamp(target.Position.X.Offset, minX, maxX)
    local top = math.clamp(target.Position.Y.Offset, minY, maxY)

    target.Size = UDim2.fromOffset(math.round(width), math.round(height))
    target.Position = UDim2.fromOffset(math.round(left), math.round(top))
end

function drag.makeDraggable(
    handle: GuiObject,
    target: GuiObject,
    options: { scaleFn: (() -> number)?, animations: boolean?, animationsFn: (() -> boolean)?, unclamped: boolean?, unclampedFn: (() -> boolean)?, canStart: (() -> boolean)?, onStart: (() -> ())?, onGesture: ((() -> ()) -> ())?, onMove: (() -> ())?, onEnd: (() -> ())?, onCancel: (() -> ())?, userInputService: UserInputService? }?
): () -> ()
    local opts = options or {}
    local uis = opts.userInputService or runtime.UserInputService
    local dragging = false
    local activeInput: InputObject? = nil
    local dragStart = Vector2.zero
    local cachedScale = 1
    local cachedMinX = 0
    local cachedMaxX = 0
    local cachedMinY = 0
    local cachedMaxY = 0
    local startX = 0
    local startY = 0
    local curX = 0
    local curY = 0
    local goalX = 0
    local goalY = 0
    local connections: { RBXScriptConnection } = {}
    local activeConns: { RBXScriptConnection } = {}

    local function isUnclamped(): boolean
        if opts.unclampedFn then return opts.unclampedFn() == true end
        return opts.unclamped == true
    end

    local function updateGoal(posX: number, posY: number)
        local dx = (posX - dragStart.X) / cachedScale
        local dy = (posY - dragStart.Y) / cachedScale
        goalX = math.clamp(startX + dx, cachedMinX, cachedMaxX)
        goalY = math.clamp(startY + dy, cachedMinY, cachedMaxY)
    end

    local function stopDrag(commit: boolean?)
        if not dragging then return end
        dragging = false
        activeInput = nil
        for _, c in ipairs(activeConns) do pcall(function() c:Disconnect() end) end
        table.clear(activeConns)
        if commit ~= true then
            target.Position = UDim2.fromOffset(startX, startY)
            if opts.onCancel then opts.onCancel() end
            return
        end
        target.Position = UDim2.fromOffset(math.round(goalX), math.round(goalY))
        drag.clampWindow(target, opts.scaleFn, nil, isUnclamped)
        if opts.onMove then opts.onMove() end
        if opts.onEnd then opts.onEnd() end
    end

    local rs = runtime.RunService
    local stepSignal = if rs then (rs :: any).RenderStepped or (rs :: any).Heartbeat else nil

    table.insert(connections, handle.InputBegan:Connect(function(input)
        if opts.canStart and not opts.canStart() then return end
        local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        if isMouse or isTouch then
            stopDrag()
            if opts.onGesture then opts.onGesture(stopDrag) end
            if opts.onStart then opts.onStart() end
            dragging = true
            activeInput = input
            cachedScale = if opts.scaleFn then math.max(0.5, opts.scaleFn()) else 1
            local vp = getViewportSize()
            cachedMinX, cachedMaxX, cachedMinY, cachedMaxY = dragBounds(
                vp.X / cachedScale,
                vp.Y / cachedScale,
                target.Size.X.Offset,
                target.Size.Y.Offset,
                isUnclamped()
            )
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
                        stopDrag(true)
                    end
                end))
                table.insert(activeConns, uis.InputChanged:Connect(function(chgInp)
                    if not dragging then return end
                    if (isMouse and chgInp.UserInputType == Enum.UserInputType.MouseMovement) or chgInp == activeInput then
                        updateGoal(chgInp.Position.X, chgInp.Position.Y)
                        if not stepSignal then
                            curX, curY = goalX, goalY
                            target.Position = UDim2.fromOffset(curX, curY)
                            if opts.onMove then opts.onMove() end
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
                                if opts.onMove then opts.onMove() end
                            end
                            return
                        end
                        local animOn = if opts.animationsFn then opts.animationsFn() else (opts.animations ~= false)
                        local alpha = if animOn == false then 1 else math.clamp(1 - math.exp(-38 * math.clamp(dt or (1 / 60), 1 / 500, 0.1)), 0, 1)
                        curX += dx * alpha
                        curY += dy * alpha
                        target.Position = UDim2.fromOffset(math.round(curX), math.round(curY))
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
    options: { left: boolean?, top: boolean?, resizeX: boolean?, resizeY: boolean?, scaleFn: (() -> number)?, animations: boolean?, animationsFn: (() -> boolean)?, canStart: (() -> boolean)?, onStart: (() -> ())?, onGesture: ((() -> ()) -> ())?, onResize: ((Vector2) -> ())?, onEnd: (() -> ())?, onCancel: (() -> ())?, userInputService: UserInputService? }?
): () -> ()
    local opts = options or {}
    local uis = opts.userInputService or runtime.UserInputService
    local min = minSize or Vector2.new(380, 280)
    local resizing = false
    local activeInput: InputObject? = nil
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
    local connections: { RBXScriptConnection } = {}
    local activeConns: { RBXScriptConnection } = {}

    local originX, originY = 0, 0
    local function applySize(w, h)
        if target.Size.X.Offset == w and target.Size.Y.Offset == h then return end
        if opts.left or opts.top then
            target.Position = UDim2.fromOffset(if opts.left then originX + startW - w else originX, if opts.top then originY + startH - h else originY)
        end
        target.Size = UDim2.fromOffset(w, h)
        if opts.onResize then opts.onResize(Vector2.new(w, h)) end
    end
    local function updateSizeGoal(posX: number, posY: number)
        local dx = (posX - resizeStart.X) / cachedScale
        local dy = (posY - resizeStart.Y) / cachedScale
        goalW = if opts.resizeX == false then startW else math.clamp(startW + (if opts.left then -dx else dx), math.min(min.X, cachedMaxW), cachedMaxW)
        goalH = if opts.resizeY == false then startH else math.clamp(startH + (if opts.top then -dy else dy), math.min(min.Y, cachedMaxH), cachedMaxH)
    end

    local function stopResize(commit: boolean?)
        if not resizing then return end
        resizing = false
        activeInput = nil
        for _, c in ipairs(activeConns) do pcall(function() c:Disconnect() end) end
        table.clear(activeConns)
        if commit ~= true then
            applySize(startW, startH)
            if opts.onCancel then opts.onCancel() end
            return
        end
        local fw, fh = math.round(goalW), math.round(goalH)
        applySize(fw, fh)
        if opts.onEnd then opts.onEnd() end
    end

    local rs = runtime.RunService
    local stepSignal = if rs then (rs :: any).RenderStepped or (rs :: any).Heartbeat else nil

    table.insert(connections, handle.InputBegan:Connect(function(input)
        if opts.canStart and not opts.canStart() then return end
        local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        if isMouse or isTouch then
            stopResize()
            if opts.onGesture then opts.onGesture(stopResize) end
            if opts.onStart then opts.onStart() end
            resizing = true
            activeInput = input
            cachedScale = if opts.scaleFn then math.max(0.5, opts.scaleFn()) else 1
            local vp = getViewportSize()
            cachedMaxW = (vp.X / cachedScale) - target.Position.X.Offset
            cachedMaxH = (vp.Y / cachedScale) - target.Position.Y.Offset
            resizeStart = Vector2.new(input.Position.X, input.Position.Y)
            startW = target.Size.X.Offset
            startH = target.Size.Y.Offset
            originX, originY = target.Position.X.Offset, target.Position.Y.Offset
            if opts.left then cachedMaxW = originX + startW end
            if opts.top then cachedMaxH = originY + startH end
            cachedMaxW = math.max(1, math.floor(cachedMaxW))
            cachedMaxH = math.max(1, math.floor(cachedMaxH))
            curW, curH = startW, startH
            goalW, goalH = startW, startH
            if uis then
                table.insert(activeConns, uis.InputEnded:Connect(function(endInp)
                    if endInp == activeInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                        stopResize(true)
                    end
                end))
                table.insert(activeConns, uis.InputChanged:Connect(function(chgInp)
                    if not resizing then return end
                    if (isMouse and chgInp.UserInputType == Enum.UserInputType.MouseMovement) or chgInp == activeInput then
                        updateSizeGoal(chgInp.Position.X, chgInp.Position.Y)
                        if not stepSignal then
                            curW, curH = goalW, goalH
                            applySize(math.round(curW), math.round(curH))
                        end
                    end
                end))
                if stepSignal then
                    table.insert(activeConns, stepSignal:Connect(function(dt: number)
                        if not resizing then return end
                        local dw = goalW - curW
                        local dh = goalH - curH
                        if math.abs(dw) < 0.05 and math.abs(dh) < 0.05 then
                            if curW ~= goalW or curH ~= goalH then
                                curW, curH = goalW, goalH
                                applySize(math.round(curW), math.round(curH))
                            end
                            return
                        end
                        local animOn = if opts.animationsFn then opts.animationsFn() else (opts.animations ~= false)
                        local alpha = if animOn == false then 1 else math.clamp(1 - math.exp(-32 * math.clamp(dt or (1 / 60), 1 / 500, 0.1)), 0, 1)
                        curW += dw * alpha
                        curH += dh * alpha
                        applySize(math.round(curW), math.round(curH))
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
