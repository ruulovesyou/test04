--!strict
-- src/components/dualSlider.lua
-- SubUI V19 monochrome stacked dual range slider (5px rounded rail, 16px circular light thumbs, borderless numeric boxes, 240ms Expo Out)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)

local dualSlider = {}
dualSlider.__index = dualSlider

function dualSlider.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "slider", props)

    local flag = props.Flag or props.flag or (props.Name or props.name or "DualSlider")
    local min = tonumber(props.Min or props.min) or 0
    local max = tonumber(props.Max or props.max) or 100
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step) or 1
    if step <= 0 then step = 0 end
    local unit = props.Unit or props.unit or ""
    local defaultVal = props.Default or props.default or { min, max }
    local iconInput = props.Icon or props.icon
    local showLead = (not cs.isNone(resolved.leading)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local tweenInfo = cs.makeTweenInfo(resolved)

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
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, style.Radii.Control)
    instance.padding(row, 6, 8, 6, 8)
    instance.list(row, { Padding = UDim.new(0, 4) })
    instance.attachRowHover(row, tb, runtime, function() return window._animations end)

    local head = instance.create("Frame", {
        Name = "Head",
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 1,
        Parent = row,
    }) :: Frame

    local leadIcon = if showLead
        then icons.create(iconInput, {
            Name = "RowIcon",
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(0, 0, 0.5, -7),
            Parent = head,
        })
        else nil
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local iconW = if leadIcon then 20 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Range",
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.weight),
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(iconW, 0),
        Size = UDim2.new(1, -(iconW + 26), 1, 0),
        Parent = head,
    })
    tb:bind(label, "TextColor3", "text")

    local dualBoxW = 40 + 10 + 40
    local thumbD = 16
    local halfThumb = 8

    local trackRow = instance.create("Frame", {
        Name = "TrackRow",
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 2,
        Parent = row,
    }) :: Frame

    local track = instance.create("TextButton", {
        Name = "Track",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -(dualBoxW + 8), 1, 0),
        Position = UDim2.fromOffset(0, 0),
        Parent = trackRow,
    })

    local rail = instance.create("Frame", {
        Name = "Rail",
        Position = UDim2.new(0, halfThumb, 0.5, -2),
        Size = UDim2.new(1, -(halfThumb * 2), 0, 5),
        BackgroundColor3 = tb:get("rail"),
        BorderSizePixel = 0,
        Parent = track,
    })
    instance.corner(rail, 3)

    local fill = instance.create("Frame", {
        Name = "Fill",
        BackgroundColor3 = tb:get("muted"),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        Parent = rail,
    })
    instance.corner(fill, 3)

    local handleMin = instance.create("Frame", {
        Name = "HandleMin",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(thumbD, thumbD),
        Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = tb:get("text"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handleMin, halfThumb)

    local handleMax = instance.create("Frame", {
        Name = "HandleMax",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(thumbD, thumbD),
        Position = UDim2.fromScale(1, 0.5),
        BackgroundColor3 = tb:get("text"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    })
    instance.corner(handleMax, halfThumb)

    local dualHolder = instance.create("Frame", {
        Name = "DualNums",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(dualBoxW, 24),
        Position = UDim2.new(1, -dualBoxW, 0.5, -12),
        Parent = trackRow,
    })

    local minInput = instance.create("TextBox", {
        Name = "MinInput",
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        Size = UDim2.fromOffset(40, 24),
        Position = UDim2.fromOffset(0, 0),
        Parent = dualHolder,
    }) :: TextBox
    instance.corner(minInput, style.Radii.Input)
    tb:bind(minInput, "BackgroundColor3", "input")
    tb:bind(minInput, "TextColor3", "text")

    local dash = instance.create("TextLabel", {
        Text = "-",
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = tb:get("muted"),
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(40, 0),
        Size = UDim2.fromOffset(10, 24),
        Parent = dualHolder,
    })
    tb:bind(dash, "TextColor3", "muted")

    local maxInput = instance.create("TextBox", {
        Name = "MaxInput",
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        Size = UDim2.fromOffset(40, 24),
        Position = UDim2.fromOffset(50, 0),
        Parent = dualHolder,
    }) :: TextBox
    instance.corner(maxInput, style.Radii.Input)
    tb:bind(maxInput, "BackgroundColor3", "input")
    tb:bind(maxInput, "TextColor3", "text")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _head = head,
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

    local function paintPalette(animated: boolean)
        local isLight = cs.isLightTheme(tb)
        rail.BackgroundColor3 = tb:get("rail")
        fill.BackgroundColor3 = cs.resolveColor(tb, nil, "muted", if isLight then -0.08 else -0.05)
        local restThumb = cs.resolveColor(tb, nil, "text", if isLight then 0.08 else -0.06)
        local brightThumb = if isLight then Color3.fromRGB(20, 20, 20) else Color3.fromRGB(255, 255, 255)
        runtime.tween(handleMin, tweenInfo, { BackgroundColor3 = if activeIndex == 1 then brightThumb else restThumb }, animated and window._animations)
        runtime.tween(handleMax, tweenInfo, { BackgroundColor3 = if activeIndex == 2 then brightThumb else restThumb }, animated and window._animations)
        handleMin.ZIndex = if activeIndex == 1 then 4 else 3
        handleMax.ZIndex = if activeIndex == 2 then 4 else 3
    end

    local function updateDisplay(val: { number }, animated: boolean?)
        local a, b = val[1], val[2]
        local span = math.max(1e-6, max - min)
        local pA = math.clamp((a - min) / span, 0, 1)
        local pB = math.clamp((b - min) / span, 0, 1)
        if not activeIndex and animated and window._animations then
            runtime.tween(fill, tweenInfo, {
                Position = UDim2.fromScale(pA, 0),
                Size = UDim2.new(pB - pA, 0, 1, 0),
            }, true)
            runtime.tween(handleMin, tweenInfo, { Position = UDim2.fromScale(pA, 0.5) }, true)
            runtime.tween(handleMax, tweenInfo, { Position = UDim2.fromScale(pB, 0.5) }, true)
        else
            fill.Position = UDim2.fromScale(pA, 0)
            fill.Size = UDim2.new(pB - pA, 0, 1, 0)
            handleMin.Position = UDim2.fromScale(pA, 0.5)
            handleMax.Position = UDim2.fromScale(pB, 0.5)
        end
        minInput.Text = tostring(a)
        maxInput.Text = tostring(b)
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
        paintPalette(true)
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
            paintPalette(true)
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
                paintPalette(true)
                bindDragListeners(input)
                return
            end
            pendingOverlap = false
            local v = valueFromX(input.Position.X)
            activeIndex = if math.abs(v - cur[1]) <= math.abs(v - cur[2]) then 1 else 2
            local chosenCenter = if activeIndex == 1 then c1 else c2
            grabOffset = if math.abs(input.Position.X - chosenCenter) <= halfThumb then (input.Position.X - chosenCenter) else 0
            paintPalette(true)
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

    instance.own(row, tb:onChange(function()
        paintPalette(false)
    end))

    paintPalette(false)
    updateDisplay(registry:get(flag), false)
    return self
end

function dualSlider:Set(val: { number }) self._window._registry:set(self._flag, val) end
function dualSlider:Get(): { number } return self._window._registry:get(self._flag) end

return dualSlider
