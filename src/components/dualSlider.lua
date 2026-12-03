--!strict
-- src/components/dualSlider.lua
-- Scaled V18 dual range slider (42px row, two 6x18->6x22 animated handles, twin 28px numeric inputs)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local dualSlider = {}
dualSlider.__index = dualSlider

function dualSlider.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "DualSlider")
    local min = tonumber(props.Min or props.min) or 0
    local max = tonumber(props.Max or props.max) or 100
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step) or 1
    if step <= 0 then step = 0 end
    local unit = props.Unit or props.unit or ""
    local defaultVal = props.Default or props.default or { min, max }
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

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
    local labelW = 96
    local unitW = if unit ~= "" then math.max(16, #unit * 8) else 0
    local dualBoxW = 42 + 12 + 42 + unitW

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Range",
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
        Size = UDim2.new(1, -(trackLeft + dualBoxW + 10), 0, 28),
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

    local handleMin = instance.create("Frame", {
        Name = "HandleMin",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(8, 16),
        Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handleMin, style.Radii.Thumb)
    tb:bind(handleMin, "BackgroundColor3", "accent")

    local handleMax = instance.create("Frame", {
        Name = "HandleMax",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(8, 16),
        Position = UDim2.fromScale(1, 0.5),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handleMax, style.Radii.Thumb)
    tb:bind(handleMax, "BackgroundColor3", "accent")

    local dualHolder = instance.create("Frame", {
        Name = "DualNums",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(dualBoxW, 28),
        Position = UDim2.new(1, -dualBoxW, 0.5, -14),
        Parent = row,
    })

    local minInput = instance.create("TextBox", {
        Name = "MinInput",
        Text = "",
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-2),
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        ClearTextOnFocus = false,
        Size = UDim2.fromOffset(42, 28),
        Position = UDim2.fromOffset(0, 0),
        Parent = dualHolder,
    }) :: TextBox
    instance.corner(minInput, style.Radii.Input)
    local minSt = instance.stroke(minInput, tb:get("border"), 1, style.Alpha.Border)
    tb:bind(minInput, "BackgroundColor3", "input")
    tb:bind(minInput, "TextColor3", "text")
    tb:bind(minSt, "Color", "border")

    local dash = instance.create("TextLabel", {
        Text = "-",
        Font = Enum.Font.Gotham,
        TextSize = window:_fontSize(-2),
        TextColor3 = tb:get("muted"),
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(42, 0),
        Size = UDim2.fromOffset(12, 28),
        Parent = dualHolder,
    })
    tb:bind(dash, "TextColor3", "muted")

    local maxInput = instance.create("TextBox", {
        Name = "MaxInput",
        Text = "",
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-2),
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        ClearTextOnFocus = false,
        Size = UDim2.fromOffset(42, 28),
        Position = UDim2.fromOffset(54, 0),
        Parent = dualHolder,
    }) :: TextBox
    instance.corner(maxInput, style.Radii.Input)
    local maxSt = instance.stroke(maxInput, tb:get("border"), 1, style.Alpha.Border)
    tb:bind(maxInput, "BackgroundColor3", "input")
    tb:bind(maxInput, "TextColor3", "text")
    tb:bind(maxSt, "Color", "border")

    if unit ~= "" then
        local uLbl = instance.create("TextLabel", {
            Text = unit,
            Font = Enum.Font.Gotham,
            TextSize = window:_fontSize(-2),
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(96, 0),
            Size = UDim2.fromOffset(unitW, 28),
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
        local stepped = if step > 0 then (min + math.round((v - min) / step) * step) else v
        return math.clamp(stepped, min, max)
    end

    local uis = runtime.UserInputService
    local activeIndex: number? = nil
    local activeInput: InputObject? = nil
    local pendingOverlap = false
    local overlapStartX = 0
    local grabOffset = 0
    local dragConns: { RBXScriptConnection } = {}

    local function updateDisplay(val: { number }, animated: boolean?)
        local a, b = val[1], val[2]
        local span = math.max(1e-6, max - min)
        local pA = math.clamp((a - min) / span, 0, 1)
        local pB = math.clamp((b - min) / span, 0, 1)
        if not activeIndex and animated and window._animations then
            runtime.tween(fill, runtime.Presets.Spring, {
                Position = UDim2.fromScale(pA, 0),
                Size = UDim2.new(pB - pA, 0, 1, 0),
            }, true)
            runtime.tween(handleMin, runtime.Presets.Spring, { Position = UDim2.fromScale(pA, 0.5) }, true)
            runtime.tween(handleMax, runtime.Presets.Spring, { Position = UDim2.fromScale(pB, 0.5) }, true)
        else
            fill.Position = UDim2.fromScale(pA, 0)
            fill.Size = UDim2.new(pB - pA, 0, 1, 0)
            handleMin.Position = UDim2.fromScale(pA, 0.5)
            handleMax.Position = UDim2.fromScale(pB, 0.5)
        end
        minInput.Text = tostring(a)
        maxInput.Text = tostring(b)
    end

    local function animateHandles(idx: number?)
        runtime.tween(handleMin, runtime.Presets.Fast, { Size = UDim2.fromOffset(8, if idx == 1 then 20 else 16) }, window._animations)
        runtime.tween(handleMax, runtime.Presets.Fast, { Size = UDim2.fromOffset(8, if idx == 2 then 20 else 16) }, window._animations)
        handleMin.ZIndex = if idx == 1 then 4 else 3
        handleMax.ZIndex = if idx == 2 then 4 else 3
    end

    local function stopDrag()
        if not activeIndex and not pendingOverlap then return end
        activeIndex = nil
        activeInput = nil
        pendingOverlap = false
        grabOffset = 0
        for _, c in ipairs(dragConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(dragConns)
        animateHandles(nil)
    end

    local function valueFromX(x: number): number
        local absX = rail.AbsolutePosition.X
        local absW = math.max(1, rail.AbsoluteSize.X)
        local pct = math.clamp((x - grabOffset - absX) / absW, 0, 1)
        return snap(min + pct * (max - min))
    end

    local applyDrag = runtime.frameThrottle(function(x: number)
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
        if pendingOverlap then
            if math.abs(x - overlapStartX) < 2 then return end
            activeIndex = if x < overlapStartX then 1 else 2
            pendingOverlap = false
            animateHandles(activeIndex)
        end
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
    end)

    local function bindDragListeners(input: InputObject)
        activeInput = input
        if not uis then return end
        table.insert(dragConns, uis.InputEnded:Connect(function(endInp)
            if endInp == activeInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                stopDrag()
            end
        end))
        table.insert(dragConns, uis.InputChanged:Connect(function(chgInp)
            if not activeIndex and not pendingOverlap then return end
            if chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeInput then
                applyDrag(chgInp.Position.X)
            end
        end))
        if typeof((uis :: any).WindowFocusReleased) ~= "nil" then
            table.insert(dragConns, uis.WindowFocusReleased:Connect(stopDrag))
        end
    end

    track.InputBegan:Connect(function(input)
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            stopDrag()
            local cur = registry:get(flag)
            local c1 = handleMin.AbsolutePosition.X + handleMin.AbsoluteSize.X * 0.5
            local c2 = handleMax.AbsolutePosition.X + handleMax.AbsoluteSize.X * 0.5
            if cur[1] == cur[2] and math.abs(input.Position.X - c1) <= 10 then
                pendingOverlap = true
                overlapStartX = input.Position.X
                grabOffset = input.Position.X - c1
                activeIndex = 1
                animateHandles(1)
                bindDragListeners(input)
                return
            end
            pendingOverlap = false
            local v = valueFromX(input.Position.X)
            activeIndex = if math.abs(v - cur[1]) <= math.abs(v - cur[2]) then 1 else 2
            local chosenCenter = if activeIndex == 1 then c1 else c2
            grabOffset = if math.abs(input.Position.X - chosenCenter) <= 8 then (input.Position.X - chosenCenter) else 0
            animateHandles(activeIndex)
            bindDragListeners(input)
            applyDrag(input.Position.X)
        end
    end)

    instance.own(row, stopDrag)

    minInput.FocusLost:Connect(function()
        local cur = registry:get(flag)
        local n = tonumber((minInput.Text:gsub("%s+", "")))
        if n then registry:set(flag, { math.min(snap(n), cur[2]), cur[2] }) else updateDisplay(cur) end
    end)
    maxInput.FocusLost:Connect(function()
        local cur = registry:get(flag)
        local n = tonumber((maxInput.Text:gsub("%s+", "")))
        if n then registry:set(flag, { cur[1], math.max(snap(n), cur[1]) }) else updateDisplay(cur) end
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

function dualSlider:Set(val: { number }) self._window._registry:set(self._flag, val) end
function dualSlider:Get(): { number } return self._window._registry:get(self._flag) end

return dualSlider
