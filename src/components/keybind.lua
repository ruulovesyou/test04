--!strict
-- src/components/keybind.lua
-- Keybind capture element

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)

local keybind = {}
keybind.__index = keybind

function keybind.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Keybind")
    local defaultKey = props.Default or props.default or { key = "Insert", mode = "Toggle" }

    registry:register({
        flag = flag,
        type = "key",
        default = defaultKey,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, 33),
        BackgroundColor3 = Color3.fromRGB(44, 44, 44),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    })
    instance.corner(row, 4)
    instance.padding(row, 5, 7, 5, 7)
    themeBinder:bind(row, "BackgroundColor3", "row")

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Keybind",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -75, 1, 0),
        Parent = row,
    })
    themeBinder:bind(label, "TextColor3", "text")

    local keyDisplay = instance.create("TextButton", {
        Name = "KeyButton",
        Text = defaultKey.key,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSansBold,
        TextSize = 12,
        BackgroundColor3 = Color3.fromRGB(29, 29, 29),
        Size = UDim2.fromOffset(65, 22),
        Position = UDim2.new(1, -65, 0.5, -11),
        Parent = row,
    })
    instance.corner(keyDisplay, 3)
    themeBinder:bind(keyDisplay, "BackgroundColor3", "input")
    themeBinder:bind(keyDisplay, "TextColor3", "text")

    local capturing = false
    local uis = game:GetService("UserInputService")

    keyDisplay.MouseButton1Click:Connect(function()
        if capturing then return end
        capturing = true
        keyDisplay.Text = "..."
    end)

    uis.InputBegan:Connect(function(input, gp)
        if not capturing then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            capturing = false
            local keyName = input.KeyCode.Name
            registry:set(flag, { key = keyName, mode = "Toggle" })
        end
    end)

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _keyDisplay = keyDisplay,
        _callback = props.Callback or props.callback or function() end,
    }, keybind)

    registry:on(flag, function(val, old)
        keyDisplay.Text = val.key
        self._callback(val, old)
    end)

    return self
end

function keybind:Set(val: { key: string, mode: string })
    self._window._registry:set(self._flag, val)
end

function keybind:Get(): { key: string, mode: string }
    return self._window._registry:get(self._flag)
end

return keybind
