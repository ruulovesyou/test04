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
    local dragStart = Vector2.zero
    local startPos = target.Position
    local connections: { RBXScriptConnection } = {}

    local applyMove = runtime.frameThrottle(function(posX: number, posY: number)
        if not dragging or (opts.canStart and not opts.canStart()) then return end
        local s = if opts.scaleFn then math.max(0.5, opts.scaleFn()) else 1
        local delta = (Vector2.new(posX, posY) - dragStart) / s
        target.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        drag.clampWindow(target, opts.scaleFn)
    end)

    table.insert(connections, handle.InputBegan:Connect(function(input)
        if opts.canStart and not opts.canStart() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if opts.onStart then opts.onStart() end
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = target.Position
        end
    end))

    table.insert(connections, uis.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if opts.onEnd then opts.onEnd() end
        end
    end))

    table.insert(connections, uis.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            applyMove(input.Position.X, input.Position.Y)
        end
    end))

    return function()
        dragging = false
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
    local resizeStart = Vector2.zero
    local startSize = Vector2.new(target.Size.X.Offset, target.Size.Y.Offset)
    local connections: { RBXScriptConnection } = {}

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
            if opts.onStart then opts.onStart() end
            resizing = true
            resizeStart = Vector2.new(input.Position.X, input.Position.Y)
            startSize = Vector2.new(target.Size.X.Offset, target.Size.Y.Offset)
        end
    end))

    table.insert(connections, uis.InputEnded:Connect(function(input)
        if resizing and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            resizing = false
            if opts.onEnd then opts.onEnd() end
        end
    end))

    table.insert(connections, uis.InputChanged:Connect(function(input)
        if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            applyResize(input.Position.X, input.Position.Y)
        end
    end))

    return function()
        resizing = false
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
    end
end

return drag
