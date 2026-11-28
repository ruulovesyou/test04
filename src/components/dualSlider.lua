--!strict
-- src/components/dualSlider.lua
-- Dual-handle range slider control ({minVal, maxVal})

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)

local dualSlider = {}
dualSlider.__index = dualSlider

function dualSlider.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "DualSlider")
    local min = props.Min or props.min or 0
    local max = props.Max or props.max or 100
    local step = props.Step or props.step or 1
    local unit = props.Unit or props.unit or ""
    local defaultVal = props.Default or props.default or { min, max }

    registry:register({
        flag = flag,
        type = "dual",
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
        Text = props.Title or props.title or props.Name or props.name or "Range",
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
        Size = UDim2.new(1, -195, 0, 6),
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

    local handleMin = instance.create("Frame", {
        Name = "HandleMin",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(6, 14),
        Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = Color3.fromRGB(204, 204, 204),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = track,
    })
    instance.corner(handleMin, 2)
    themeBinder:bind(handleMin, "BackgroundColor3", "accent")

    local handleMax = instance.create("Frame", {
        Name = "HandleMax",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(6, 14),
        Position = UDim2.fromScale(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(204, 204, 204),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = track,
    })
    instance.corner(handleMax, 2)
    themeBinder:bind(handleMax, "BackgroundColor3", "accent")

    local readout = instance.create("TextLabel", {
        Name = "RangeReadout",
        Text = "",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSansBold,
        TextSize = 11,
        BackgroundColor3 = Color3.fromRGB(29, 29, 29),
        Size = UDim2.fromOffset(80, 22),
        Position = UDim2.new(1, -80, 0.5, -11),
        Parent = row,
    })
    instance.corner(readout, 3)
    themeBinder:bind(readout, "BackgroundColor3", "input")
    themeBinder:bind(readout, "TextColor3", "text")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _min = min,
        _max = max,
        _step = step,
        _unit = unit,
        _callback = props.Callback or props.callback or function() end,
    }, dualSlider)

    local function snap(v: number): number
        local stepped = min + math.round((v - min) / step) * step
        return math.clamp(stepped, min, max)
    end

    local function updateDisplay(val: { number })
        local a, b = val[1], val[2]
        local span = math.max(1e-6, max - min)
        local pA = math.clamp((a - min) / span, 0, 1)
        local pB = math.clamp((b - min) / span, 0, 1)
        fill.Position = UDim2.fromScale(pA, 0)
        fill.Size = UDim2.new(pB - pA, 0, 1, 0)
        handleMin.Position = UDim2.fromScale(pA, 0.5)
        handleMax.Position = UDim2.fromScale(pB, 0.5)
        readout.Text = tostring(a) .. " - " .. tostring(b) .. unit
    end

    local uis = game:GetService("UserInputService")
    local activeIndex: number? = nil

    local function valueFromX(x: number): number
        local absX = track.AbsolutePosition.X
        local absW = math.max(1, track.AbsoluteSize.X)
        local pct = math.clamp((x - absX) / absW, 0, 1)
        return snap(min + pct * (max - min))
    end

    local function applyDrag(x: number)
        if not activeIndex then return end
        local cur = registry:get(flag)
        local nextVal = { cur[1], cur[2] }
        local v = valueFromX(x)
        if activeIndex == 1 then
            nextVal[1] = math.min(v, nextVal[2])
        else
            nextVal[2] = math.max(v, nextVal[1])
        end
        registry:set(flag, nextVal)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local cur = registry:get(flag)
            local v = valueFromX(input.Position.X)
            activeIndex = if math.abs(v - cur[1]) <= math.abs(v - cur[2]) then 1 else 2
            applyDrag(input.Position.X)
        end
    end)

    uis.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            activeIndex = nil
        end
    end)

    uis.InputChanged:Connect(function(input)
        if activeIndex and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            applyDrag(input.Position.X)
        end
    end)

    registry:on(flag, function(val, old)
        updateDisplay(val)
        self._callback(val, old)
    end)

    updateDisplay(registry:get(flag))

    return self
end

function dualSlider:Set(val: { number })
    self._window._registry:set(self._flag, val)
end

function dualSlider:Get(): { number }
    return self._window._registry:get(self._flag)
end

return dualSlider
