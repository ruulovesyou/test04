--!strict
-- src/components/slider.lua
-- Scaled V18 .inspector slider (42px row, 7px rail, 6x18->6x22 animated handle, 28px numeric box)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local slider = {}
slider.__index = slider

function slider.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Slider")
    local min = tonumber(props.Min or props.min) or 0
    local max = tonumber(props.Max or props.max) or 100
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step) or 1
    if step <= 0 then step = 0 end
    local unit = props.Unit or props.unit or ""
    local defaultVal = props.Default or props.default or min
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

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
        Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.SliderRowHeight)),
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, style.Radii.Control)
    instance.padding(row, 4, 8, 4, 8)
    instance.attachRowHover(row, tb, runtime, function() return window._animations end)

    local leadIcon = icons.create(iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 0, 0.5, -8),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local iconW = if leadIcon then 22 else 0
    local labelW = 104
    local numW = if unit ~= "" then 72 else 56

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Slider",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(iconW, 0),
        Size = UDim2.new(0, labelW, 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local trackLeft = iconW + labelW + 8
    local track = instance.create("TextButton", {
        Name = "Track",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -(trackLeft + numW + 10), 0, 28),
        Position = UDim2.new(0, trackLeft, 0.5, -14),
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
    instance.corner(rail, 3)
    tb:bind(rail, "BackgroundColor3", "rail")

    local fill = instance.create("Frame", {
        Name = "Fill",
        BackgroundColor3 = tb:get("fill"),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        Parent = rail,
    })
    instance.corner(fill, 3)
    tb:bind(fill, "BackgroundColor3", "fill")

    local handle = instance.create("Frame", {
        Name = "Handle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(8, 16),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handle, style.Radii.Thumb)
    tb:bind(handle, "BackgroundColor3", "accent")

    local numBox = instance.create("Frame", {
        Name = "NumBox",
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(numW, style.Layout.ControlHeight),
        Position = UDim2.new(1, -numW, 0.5, -14),
        Parent = row,
    })
    instance.corner(numBox, style.Radii.Input)
    local numStroke = instance.stroke(numBox, tb:get("border"), 1, style.Alpha.Border)
    instance.padding(numBox, 0, 6, 0, 6)
    tb:bind(numBox, "BackgroundColor3", "input")
    tb:bind(numStroke, "Color", "border")

    local unitW = if unit ~= "" then math.max(14, #unit * 8) else 0
    local valueInput = instance.create("TextBox", {
        Name = "ValueInput",
        Text = tostring(defaultVal),
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-2),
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
            TextSize = window:_fontSize(-2),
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

    local uis = runtime.UserInputService
    local dragging = false
    local activeInput: InputObject? = nil
    local grabOffset = 0
    local dragConns: { RBXScriptConnection } = {}

    local function updateDisplay(v: number, animated: boolean?)
        local span = math.max(1e-6, max - min)
        local pct = math.clamp((v - min) / span, 0, 1)
        if not dragging and animated and window._animations then
            runtime.tween(fill, runtime.Presets.Spring, { Size = UDim2.new(pct, 0, 1, 0) }, true)
            runtime.tween(handle, runtime.Presets.Spring, { Position = UDim2.fromScale(pct, 0.5) }, true)
        else
            fill.Size = UDim2.new(pct, 0, 1, 0)
            handle.Position = UDim2.fromScale(pct, 0.5)
        end
        valueInput.Text = tostring(v)
    end

    local function setHandleActive(active: boolean)
        runtime.tween(
            handle,
            runtime.Presets.Fast,
            { Size = UDim2.fromOffset(8, if active then 20 else 16) },
            window._animations
        )
    end

    local function stopDrag()
        if not dragging then return end
        dragging = false
        activeInput = nil
        grabOffset = 0
        for _, c in ipairs(dragConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(dragConns)
        setHandleActive(false)
    end

    local function snapVal(raw: number): number
        local snapped = if step > 0 then (min + math.round((raw - min) / step) * step) else raw
        return math.clamp(snapped, min, max)
    end

    local setFromX = runtime.frameThrottle(function(x: number)
        if not dragging or not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
        local absX = rail.AbsolutePosition.X
        local absW = math.max(1, rail.AbsoluteSize.X)
        local pct = math.clamp((x - grabOffset - absX) / absW, 0, 1)
        registry:set(flag, snapVal(min + pct * (max - min)))
    end)

    track.InputBegan:Connect(function(input)
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            stopDrag()
            local handleCenterX = handle.AbsolutePosition.X + (handle.AbsoluteSize.X * 0.5)
            grabOffset = if math.abs(input.Position.X - handleCenterX) <= 8 then (input.Position.X - handleCenterX) else 0
            dragging = true
            activeInput = input
            setHandleActive(true)
            setFromX(input.Position.X)
            if uis then
                table.insert(dragConns, uis.InputEnded:Connect(function(endInp)
                    if endInp == activeInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                        stopDrag()
                    end
                end))
                table.insert(dragConns, uis.InputChanged:Connect(function(chgInp)
                    if not dragging then return end
                    if chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeInput then
                        setFromX(chgInp.Position.X)
                    end
                end))
                if typeof((uis :: any).WindowFocusReleased) ~= "nil" then
                    table.insert(dragConns, uis.WindowFocusReleased:Connect(stopDrag))
                end
            end
        end
    end)

    instance.own(row, stopDrag)

    valueInput.FocusLost:Connect(function()
        local num = tonumber((valueInput.Text:gsub("%s+", "")))
        if num then
            registry:set(flag, snapVal(num))
        else
            updateDisplay(registry:get(flag))
        end
    end)

instance.own(row, registry:on(flag, function(val, old, meta)
        updateDisplay(val, not (meta and meta.silentCallback))
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.SliderRowHeight))
    end))

    updateDisplay(registry:get(flag))
    return self
end

function slider:Set(val: number) self._window._registry:set(self._flag, val) end
function slider:Get(): number return self._window._registry:get(self._flag) end

return slider
