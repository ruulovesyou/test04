--!strict
-- src/components/dualSlider.lua
-- Exact HTML V18 dual range slider (two 5x14->5x17 animated handles + twin editable numeric boxes)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)

local dualSlider = {}
dualSlider.__index = dualSlider

function dualSlider.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local tb = window._themeBinder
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
        Size = UDim2.new(1, 0, 0, window:_rowHeight(35)),
        BackgroundColor3 = tb:get("row"),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, 4)
    instance.padding(row, 5, 7, 5, 7)
    tb:bind(row, "BackgroundColor3", "row")

    local labelW = 86
    local unitW = if unit ~= "" then math.max(14, #unit * 7) else 0
    local dualBoxW = 36 + 10 + 36 + unitW

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Range",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, labelW, 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local track = instance.create("TextButton", {
        Name = "Track",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -(labelW + dualBoxW + 16), 0, 24),
        Position = UDim2.new(0, labelW + 8, 0.5, -12),
        Parent = row,
    })

    local rail = instance.create("Frame", {
        Name = "Rail",
        Position = UDim2.new(0, 4, 0.5, -3),
        Size = UDim2.new(1, -8, 0, 6),
        BackgroundColor3 = tb:get("rail"),
        BorderSizePixel = 0,
        Parent = track,
    })
    instance.corner(rail, 2)
    tb:bind(rail, "BackgroundColor3", "rail")

    local fill = instance.create("Frame", {
        Name = "Fill",
        BackgroundColor3 = tb:get("fill"),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        Parent = rail,
    })
    instance.corner(fill, 2)
    tb:bind(fill, "BackgroundColor3", "fill")

    local handleMin = instance.create("Frame", {
        Name = "HandleMin",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(5, 14),
        Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handleMin, 2)
    tb:bind(handleMin, "BackgroundColor3", "accent")

    local handleMax = instance.create("Frame", {
        Name = "HandleMax",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(5, 14),
        Position = UDim2.fromScale(1, 0.5),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handleMax, 2)
    tb:bind(handleMax, "BackgroundColor3", "accent")

    -- Twin editable numeric inputs (.dualnums)
    local dualHolder = instance.create("Frame", {
        Name = "DualNums",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(dualBoxW, 22),
        Position = UDim2.new(1, -dualBoxW, 0.5, -11),
        Parent = row,
    })

    local minInput = instance.create("TextBox", {
        Name = "MinInput",
        Text = "",
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        ClearTextOnFocus = false,
        Size = UDim2.fromOffset(36, 22),
        Position = UDim2.fromOffset(0, 0),
        Parent = dualHolder,
    }) :: TextBox
    instance.corner(minInput, 3)
    tb:bind(minInput, "BackgroundColor3", "input")
    tb:bind(minInput, "TextColor3", "text")

    local dash = instance.create("TextLabel", {
        Text = "-",
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = tb:get("muted"),
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(36, 0),
        Size = UDim2.fromOffset(10, 22),
        Parent = dualHolder,
    })
    tb:bind(dash, "TextColor3", "muted")

    local maxInput = instance.create("TextBox", {
        Name = "MaxInput",
        Text = "",
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        ClearTextOnFocus = false,
        Size = UDim2.fromOffset(36, 22),
        Position = UDim2.fromOffset(46, 0),
        Parent = dualHolder,
    }) :: TextBox
    instance.corner(maxInput, 3)
    tb:bind(maxInput, "BackgroundColor3", "input")
    tb:bind(maxInput, "TextColor3", "text")

    if unit ~= "" then
        local uLbl = instance.create("TextLabel", {
            Text = unit,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(82, 0),
            Size = UDim2.fromOffset(unitW, 22),
            Parent = dualHolder,
        })
        tb:bind(uLbl, "TextColor3", "muted")
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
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
        minInput.Text = tostring(a)
        maxInput.Text = tostring(b)
    end

    local uis = runtime.UserInputService
    local activeIndex: number? = nil

    local function animateHandles(idx: number?)
        local info = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(handleMin, info, { Size = UDim2.fromOffset(5, if idx == 1 then 17 else 14) }, window._animations)
        runtime.tween(handleMax, info, { Size = UDim2.fromOffset(5, if idx == 2 then 17 else 14) }, window._animations)
        handleMin.ZIndex = if idx == 1 then 4 else 3
        handleMax.ZIndex = if idx == 2 then 4 else 3
    end

    local function valueFromX(x: number): number
        local absX = rail.AbsolutePosition.X
        local absW = math.max(1, rail.AbsoluteSize.X)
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
            animateHandles(activeIndex)
            applyDrag(input.Position.X)
        end
    end)

    if uis then
        uis.InputEnded:Connect(function(input)
            if activeIndex and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                activeIndex = nil
                animateHandles(nil)
            end
        end)

        uis.InputChanged:Connect(function(input)
            if activeIndex and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                applyDrag(input.Position.X)
            end
        end)
    end

    minInput.FocusLost:Connect(function()
        local cur = registry:get(flag)
        local n = tonumber((minInput.Text:gsub("%s+", "")))
        if n then
            registry:set(flag, { math.min(snap(n), cur[2]), cur[2] })
        else
            updateDisplay(cur)
        end
    end)

    maxInput.FocusLost:Connect(function()
        local cur = registry:get(flag)
        local n = tonumber((maxInput.Text:gsub("%s+", "")))
        if n then
            registry:set(flag, { cur[1], math.max(snap(n), cur[1]) })
        else
            updateDisplay(cur)
        end
    end)

    registry:on(flag, function(val, old)
        updateDisplay(val)
        self._callback(val, old)
    end)

    window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(35))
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
