--!strict
-- src/components/slider.lua
-- Slider control with interactive drag bar and synced number readout

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)

local slider = {}
slider.__index = slider

function slider.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Slider")
    local min = props.Min or props.min or 0
    local max = props.Max or props.max or 100
    local step = props.Step or props.step or 1
    local unit = props.Unit or props.unit or ""
    local defaultVal = props.Default or props.default or min

    registry:register({
        flag = flag,
        type = "range",
        default = defaultVal,
        min = min,
        max = max,
        step = step,
        unit = unit,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, 35),
        BackgroundColor3 = Color3.fromRGB(44, 44, 44),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    })
    instance.corner(row, 4)
    instance.padding(row, 5, 7, 5, 7)
    themeBinder:bind(row, "BackgroundColor3", "row")

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Slider",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 100, 1, 0),
        Parent = row,
    })
    themeBinder:bind(label, "TextColor3", "text")

    local track = instance.create("TextButton", {
        Name = "Track",
        Text = "",
        BackgroundColor3 = Color3.fromRGB(23, 23, 23),
        Size = UDim2.new(1, -165, 0, 6),
        Position = UDim2.new(0, 105, 0.5, -3),
        AutoButtonColor = false,
        Parent = row,
    })
    instance.corner(track, 2)
    themeBinder:bind(track, "BackgroundColor3", "rail")

    local fill = instance.create("Frame", {
        Name = "Fill",
        BackgroundColor3 = Color3.fromRGB(136, 136, 136),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        Parent = track,
    })
    instance.corner(fill, 2)
    themeBinder:bind(fill, "BackgroundColor3", "fill")

    local valueLabel = instance.create("TextBox", {
        Name = "ValueDisplay",
        Text = tostring(defaultVal) .. unit,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSansBold,
        TextSize = 12,
        BackgroundColor3 = Color3.fromRGB(29, 29, 29),
        Size = UDim2.fromOffset(50, 22),
        Position = UDim2.new(1, -50, 0.5, -11),
        Parent = row,
    })
    instance.corner(valueLabel, 3)
    themeBinder:bind(valueLabel, "BackgroundColor3", "input")
    themeBinder:bind(valueLabel, "TextColor3", "text")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _min = min,
        _max = max,
        _step = step,
        _unit = unit,
        _fill = fill,
        _valLabel = valueLabel,
        _callback = props.Callback or props.callback or function() end,
    }, slider)

    local function updateDisplay(v: number)
        local pct = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        valueLabel.Text = tostring(v) .. unit
    end

    local uis = game:GetService("UserInputService")
    local dragging = false

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            local absX = track.AbsolutePosition.X
            local absW = track.AbsoluteSize.X
            local pct = math.clamp((input.Position.X - absX) / absW, 0, 1)
            local raw = min + pct * (max - min)
            local stepped = min + math.round((raw - min) / step) * step
            registry:set(flag, stepped)
        end
    end)

    uis.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    uis.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local absX = track.AbsolutePosition.X
            local absW = track.AbsoluteSize.X
            local pct = math.clamp((input.Position.X - absX) / absW, 0, 1)
            local raw = min + pct * (max - min)
            local stepped = min + math.round((raw - min) / step) * step
            registry:set(flag, stepped)
        end
    end)

    valueLabel.FocusLost:Connect(function()
        local raw = valueLabel.Text:gsub(unit, ""):gsub("%s+", "")
        local num = tonumber(raw)
        if num then
            local stepped = min + math.round((num - min) / step) * step
            registry:set(flag, math.clamp(stepped, min, max))
        else
            updateDisplay(registry:get(flag))
        end
    end)

    registry:on(flag, function(val, old)
        updateDisplay(val)
        self._callback(val, old)
    end)

    updateDisplay(registry:get(flag))

    return self
end

function slider:Set(val: number)
    self._window._registry:set(self._flag, val)
end

function slider:Get(): number
    return self._window._registry:get(self._flag)
end

return slider
