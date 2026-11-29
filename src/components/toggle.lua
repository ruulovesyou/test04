--!strict
-- src/components/toggle.lua
-- Scaled V18 switch toggle (40px row, 38x20 pill, 16x16 knob, 120ms slide, optional Lucide/rbxassetid Icon)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)

local toggle = {}
toggle.__index = toggle

function toggle.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Toggle")
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else false
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "toggle",
        default = defaultVal,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, window:_rowHeight(40)),
        BackgroundColor3 = tb:get("row"),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, 5)
    instance.padding(row, 6, 10, 6, 10)
    tb:bind(row, "BackgroundColor3", "row")

    local leadIcon = icons.create(iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 0, 0.5, -8),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 23 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Toggle",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(0),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 48), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local switch = instance.create("TextButton", {
        Name = "Switch",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("hover"),
        Size = UDim2.fromOffset(38, 20),
        Position = UDim2.new(1, -38, 0.5, -10),
        Parent = row,
    })
    instance.corner(switch, 10)

    local knob = instance.create("Frame", {
        Name = "Knob",
        BackgroundColor3 = tb:get("muted"),
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.fromOffset(2, 2),
        BorderSizePixel = 0,
        Parent = switch,
    })
    instance.corner(knob, 8)

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _switch = switch,
        _knob = knob,
        _callback = props.Callback or props.callback or function() end,
    }, toggle)

    local function updateVisual(val: boolean, animate: boolean?)
        local anim = if animate ~= nil then (animate and window._animations) else false
        local targetX = if val then 20 else 2
        local targetBg = if val then tb:get("accent") else tb:get("hover")
        local targetKnob = if val then tb:get("ink") else tb:get("muted")

        local info = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(knob, info, {
            Position = UDim2.fromOffset(targetX, 2),
            BackgroundColor3 = targetKnob,
        }, anim)
        runtime.tween(switch, info, {
            BackgroundColor3 = targetBg,
        }, anim)
    end

    switch.MouseButton1Click:Connect(function()
        registry:set(flag, not registry:get(flag))
    end)

    registry:on(flag, function(val, old)
        updateVisual(val, true)
        self._callback(val, old)
    end)

    tb:onChange(function()
        updateVisual(registry:get(flag), false)
    end)

    window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(40))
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
