--!strict
-- src/utility/drag.lua
-- Window dragging and resizing helpers with viewport clamping

local drag = {}

function drag.makeDraggable(handle: GuiObject, target: GuiObject, userInputService: UserInputService?): () -> ()
    local uis = userInputService or game:GetService("UserInputService")
    local dragging = false
    local dragStart = Vector2.zero
    local startPos = target.Position
    local connections = {}

    local b1 = handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = target.Position

            local changedConn: RBXScriptConnection
            changedConn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    changedConn:Disconnect()
                end
            end)
            table.insert(connections, changedConn)
        end
    end)
    table.insert(connections, b1)

    local b2 = uis.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
            target.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
    table.insert(connections, b2)

    return function()
        dragging = false
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
    end
end

function drag.makeResizable(handle: GuiObject, target: GuiObject, minSize: Vector2?, userInputService: UserInputService?): () -> ()
    local uis = userInputService or game:GetService("UserInputService")
    local min = minSize or Vector2.new(320, 240)
    local resizing = false
    local resizeStart = Vector2.zero
    local startSize = target.AbsoluteSize
    local connections = {}

    local b1 = handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true
            resizeStart = Vector2.new(input.Position.X, input.Position.Y)
            startSize = target.AbsoluteSize

            local changedConn: RBXScriptConnection
            changedConn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    resizing = false
                    changedConn:Disconnect()
                end
            end)
            table.insert(connections, changedConn)
        end
    end)
    table.insert(connections, b1)

    local b2 = uis.InputChanged:Connect(function(input)
        if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - resizeStart
            local newX = math.max(min.X, startSize.X + delta.X)
            local newY = math.max(min.Y, startSize.Y + delta.Y)
            target.Size = UDim2.fromOffset(newX, newY)
        end
    end)
    table.insert(connections, b2)

    return function()
        resizing = false
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
    end
end

return drag
