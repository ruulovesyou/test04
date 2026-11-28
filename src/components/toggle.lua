--!strict
-- src/components/toggle.lua
-- Animated switch toggle control with flag registration

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)

local toggle = {}
toggle.__index = toggle

function toggle.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Toggle")
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else false

    registry:register({
        flag = flag,
        type = "toggle",
        default = defaultVal,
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
        Text = props.Title or props.title or props.Name or props.name or "Toggle",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -45, 1, 0),
        Parent = row,
    })
    themeBinder:bind(label, "TextColor3", "text")

    local switch = instance.create("TextButton", {
        Name = "Switch",
        Text = "",
        BackgroundColor3 = Color3.fromRGB(56, 56, 56),
        Size = UDim2.fromOffset(30, 16),
        Position = UDim2.new(1, -30, 0.5, -8),
        Parent = row,
    })
    instance.corner(switch, 8)

    local knob = instance.create("Frame", {
        Name = "Knob",
        BackgroundColor3 = Color3.fromRGB(153, 153, 153),
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.fromOffset(2, 2),
        BorderSizePixel = 0,
        Parent = switch,
    })
    instance.corner(knob, 6)

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _switch = switch,
        _knob = knob,
        _callback = props.Callback or props.callback or function() end,
    }, toggle)

    local function updateVisual(val: boolean, animate: boolean?)
        local anim = if animate ~= nil then animate else window._animations
        local targetX = if val then 16 else 2
        local targetKnobColor = if val then Color3.fromRGB(41, 41, 41) else Color3.fromRGB(153, 153, 153)
        local targetBgColor = if val then Color3.fromRGB(204, 204, 204) else Color3.fromRGB(56, 56, 56)

        if not anim then
            knob.Position = UDim2.fromOffset(targetX, 2)
            knob.BackgroundColor3 = targetKnobColor
            switch.BackgroundColor3 = targetBgColor
        else
            runtime.tween(knob, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
                Position = UDim2.fromOffset(targetX, 2),
                BackgroundColor3 = targetKnobColor,
            })
            runtime.tween(switch, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
                BackgroundColor3 = targetBgColor,
            })
        end
    end

    switch.MouseButton1Click:Connect(function()
        local nextVal = not registry:get(flag)
        registry:set(flag, nextVal)
    end)

    registry:on(flag, function(val, old)
        updateVisual(val, true)
        self._callback(val, old)
    end)

    updateVisual(registry:get(flag), false)

    return self
end

function toggle:Set(val: boolean)
    self._window._registry:set(self._flag, val)
end

function toggle:Get(): boolean
    return self._window._registry:get(self._flag)
end

return toggle
