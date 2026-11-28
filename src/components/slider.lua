--!strict
-- src/components/slider.lua
-- Exact HTML V18 .inspector slider (6px rail, 5x14->5x17 animated drag handle, editable numeric box + unit)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)

local slider = {}
slider.__index = slider

function slider.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local tb = window._themeBinder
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
        Size = UDim2.new(1, 0, 0, window:_rowHeight(35)),
        BackgroundColor3 = tb:get("row"),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, 4)
    instance.padding(row, 5, 7, 5, 7)
    tb:bind(row, "BackgroundColor3", "row")

    local labelW = 92
    local numW = if unit ~= "" then 62 else 48

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Slider",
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

    -- Interactive hit track (height 24px matching HTML .track)
    local track = instance.create("TextButton", {
        Name = "Track",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -(labelW + numW + 16), 0, 24),
        Position = UDim2.new(0, labelW + 8, 0.5, -12),
        Parent = row,
    })

    -- Rail (6px height, 2px radius)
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

    -- Vertical bar handle (5x14, expands to 5x17 while dragging in 100ms!)
    local handle = instance.create("Frame", {
        Name = "Handle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(5, 14),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handle, 2)
    tb:bind(handle, "BackgroundColor3", "accent")

    -- Numeric input box (.num: input bg, 3px corner, right-aligned number + muted unit)
    local numBox = instance.create("Frame", {
        Name = "NumBox",
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(numW, 22),
        Position = UDim2.new(1, -numW, 0.5, -11),
        Parent = row,
    })
    instance.corner(numBox, 3)
    instance.padding(numBox, 0, 5, 0, 5)
    tb:bind(numBox, "BackgroundColor3", "input")

    local unitW = if unit ~= "" then math.max(12, #unit * 7) else 0
    local valueInput = instance.create("TextBox", {
        Name = "ValueInput",
        Text = tostring(defaultVal),
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Right,
        ClearTextOnFocus = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -unitW, 1, 0),
        Parent = numBox,
    }) :: TextBox
    tb:bind(valueInput, "TextColor3", "text")

    if unit ~= "" then
        local unitLbl = instance.create("TextLabel", {
            Name = "Unit",
            Text = unit,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -unitW, 0, 0),
            Size = UDim2.new(0, unitW, 1, 0),
            Parent = numBox,
        })
        tb:bind(unitLbl, "TextColor3", "muted")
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
    }, slider)

    local function updateDisplay(v: number)
        local span = math.max(1e-6, max - min)
        local pct = math.clamp((v - min) / span, 0, 1)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        handle.Position = UDim2.fromScale(pct, 0.5)
        valueInput.Text = tostring(v)
    end

    local uis = runtime.UserInputService
    local dragging = false

    local function setHandleActive(active: boolean)
        runtime.tween(
            handle,
            TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Size = UDim2.fromOffset(5, if active then 17 else 14) },
            window._animations
        )
    end

    local function setFromX(x: number)
        local absX = rail.AbsolutePosition.X
        local absW = math.max(1, rail.AbsoluteSize.X)
        local pct = math.clamp((x - absX) / absW, 0, 1)
        local raw = min + pct * (max - min)
        local stepped = min + math.round((raw - min) / step) * step
        registry:set(flag, math.clamp(stepped, min, max))
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setHandleActive(true)
            setFromX(input.Position.X)
        end
    end)

    if uis then
        uis.InputEnded:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                setHandleActive(false)
            end
        end)

        uis.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                setFromX(input.Position.X)
            end
        end)
    end

    valueInput.FocusLost:Connect(function()
        local num = tonumber((valueInput.Text:gsub("%s+", "")))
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

    window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(35))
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
