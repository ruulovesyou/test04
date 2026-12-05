--!strict
-- src/components/slider.lua
-- SubUI V19 upgraded stacked slider (5px rounded track, 16px circular thumb, inline editable value, hover limits/reset/desc, keyboard support)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)

local slider = {}
slider.__index = slider

local function formatNumber(v: number, decimals: number): string
    if decimals <= 0 then
        return tostring(math.round(v))
    end
    local formatted = string.format("%." .. tostring(decimals) .. "f", v)
    formatted = formatted:gsub("(%..-)0+$", "%1"):gsub("%.$", "")
    return formatted
end

local function inferDecimals(step: number, precisionProp: any): number
    if typeof(precisionProp) == "number" then
        return math.max(0, math.floor(precisionProp))
    end
    if precisionProp == "integer" then
        return 0
    end
    if step > 0 and step < 1 then
        local s = tostring(step)
        local dot = s:find(".", 1, true)
        if dot then
            return math.min(4, #s - dot)
        end
    end
    return 0
end

function slider.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "slider", props)

    local flag = props.Flag or props.flag or (props.Name or props.name or "Slider")
    local min = tonumber(props.Min or props.min) or 0
    local max = tonumber(props.Max or props.max) or 100
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step) or 1
    if step <= 0 then step = 0 end
    local unit = props.Unit or props.unit or ""
    local showSuffix = (not cs.isNone(resolved.suffix)) and unit ~= ""
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else min
    local iconInput = props.Icon or props.icon
    local showLead = (not cs.isNone(resolved.leading)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local explicitPrec = if props.Precision ~= nil then props.Precision elseif props.precision ~= nil then props.precision else resolved.precision
    local decimals = if step > 0 and step < 1 and props.Precision == nil and props.precision == nil
        then inferDecimals(step, "auto")
        else inferDecimals(step, explicitPrec)
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        flag = flag,
        type = "range",
        default = defaultVal,
        min = min,
        max = max,
        step = step,
        unit = unit,
    })

    local rowPadV = if resolved.spacing == "tight" then 4 else 6
    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, cs.resolveRadius(resolved.radius, style.Radii.Control))
    instance.padding(row, rowPadV, 8, rowPadV, 8)
    instance.list(row, { Padding = UDim.new(0, 4) })
    if not cs.isNone(resolved.hover) then
        instance.attachRowHover(row, tb, runtime, function() return window._animations end)
    end

    -- Top Header: Name + hover-revealed Reset control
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
    local textLeft = if leadIcon then 20 else 0

    local showReset = not cs.isNone(resolved.reset)
    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Slider",
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.weight),
        TextSize = cs.resolveTextSize(resolved.fontSize, window:_fontSize(-1)),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + (if showReset then 48 else 26)), 1, 0),
        Parent = head,
    }) :: TextLabel
    tb:bind(label, "TextColor3", "text")

    local resetBtn: TextButton? = nil
    local resetIcon: ImageLabel? = nil
    if showReset then
        resetBtn = instance.create("TextButton", {
            Name = "ResetBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(18, 18),
            Position = UDim2.new(1, -24, 0.5, -9),
            Visible = (resolved.reset == "always"),
            Parent = head,
        }) :: TextButton
        instance.corner(resetBtn :: TextButton, 4)
        resetIcon = icons.create("rotate-ccw", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(11, 11),
            ImageTransparency = if resolved.reset == "always" then 0.2 else 1,
            Parent = resetBtn,
        })
        if resetIcon then
            tb:bind(resetIcon, "ImageColor3", "muted")
        end
    end

    -- Track Row: Full-width 5px rounded track + 16px circular thumb + compact inline numeric input at end
    local showValueInput = not cs.isNone(resolved.value)
    local unitW = if showSuffix then math.max(14, #unit * 7) else 0
    local numW = if showValueInput then (if showSuffix then 64 else 52) else 0
    local trackHeight = if resolved.track == "thin" then 3 elseif resolved.track == "thick" then 7 else 5
    local thumbD = if resolved.thumb == "small" then 12 elseif resolved.thumb == "standard" then 14 else 16
    local halfThumb = math.ceil(thumbD / 2)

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
        Size = UDim2.new(1, if showValueInput then -(numW + 8) else 0, 1, 0),
        Position = UDim2.fromOffset(0, 0),
        Parent = trackRow,
    }) :: TextButton

    local rail = instance.create("Frame", {
        Name = "Rail",
        Position = UDim2.new(0, halfThumb, 0.5, -math.floor(trackHeight / 2)),
        Size = UDim2.new(1, -(halfThumb * 2), 0, trackHeight),
        BackgroundColor3 = tb:get("rail"),
        BorderSizePixel = 0,
        Parent = track,
    }) :: Frame
    instance.corner(rail, if resolved.trackRadius == "none" then 0 else math.ceil(trackHeight / 2))

    local fill = instance.create("Frame", {
        Name = "Fill",
        BackgroundColor3 = tb:get("muted"),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        Parent = rail,
    }) :: Frame
    instance.corner(fill, if resolved.trackRadius == "none" then 0 else math.ceil(trackHeight / 2))

    local handle = instance.create("Frame", {
        Name = "Handle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(thumbD, thumbD),
        BackgroundColor3 = tb:get("text"),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = rail,
    }) :: Frame
    instance.corner(handle, halfThumb)

    local valueInput: TextBox? = nil
    local numBox: Frame? = nil
    if showValueInput then
        numBox = instance.create("Frame", {
            Name = "NumBox",
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(numW, 24),
            Position = UDim2.new(1, -numW, 0.5, -12),
            Parent = trackRow,
        }) :: Frame
        instance.corner(numBox :: Frame, cs.resolveRadius(resolved.radius, style.Radii.Input))
        instance.padding(numBox :: Frame, 0, 6, 0, 6)
        tb:bind(numBox :: Frame, "BackgroundColor3", "input")

        valueInput = instance.create("TextBox", {
            Name = "ValueInput",
            Text = formatNumber(tonumber(registry:get(flag)) or min, decimals),
            TextColor3 = tb:get("text"),
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextXAlignment = if showSuffix then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center,
            ClearTextOnFocus = false,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -unitW, 1, 0),
            Parent = numBox,
        }) :: TextBox
        tb:bind(valueInput :: TextBox, "TextColor3", "text")

        if showSuffix then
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
    end

    -- Hover-revealed Min/Max Limits
    local showLimits = not cs.isNone(resolved.limits)
    local limitsRow: Frame? = nil
    local minLbl: TextLabel? = nil
    local maxLbl: TextLabel? = nil
    if showLimits then
        local alwaysLimits = (resolved.limits == "always")
        limitsRow = instance.create("Frame", {
            Name = "LimitsRow",
            Size = UDim2.new(1, if showValueInput then -(numW + 8) else 0, 0, if alwaysLimits then 13 else 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = alwaysLimits,
            LayoutOrder = 3,
            Parent = row,
        }) :: Frame

        minLbl = instance.create("TextLabel", {
            Name = "MinLimit",
            Text = formatNumber(min, decimals),
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = tb:get("muted"),
            TextTransparency = if alwaysLimits then 0.15 else 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(halfThumb, 0),
            Size = UDim2.new(0.5, -halfThumb, 1, 0),
            Parent = limitsRow,
        }) :: TextLabel
        tb:bind(minLbl :: TextLabel, "TextColor3", "muted")

        maxLbl = instance.create("TextLabel", {
            Name = "MaxLimit",
            Text = formatNumber(max, decimals),
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = tb:get("muted"),
            TextTransparency = if alwaysLimits then 0.15 else 1,
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.new(0.5, -halfThumb, 1, 0),
            Parent = limitsRow,
        }) :: TextLabel
        tb:bind(maxLbl :: TextLabel, "TextColor3", "muted")
    end

    -- Hover-revealed Description (no expansion icon, zero space reserved when absent)
    local descClip: Frame? = nil
    local descLabel: TextLabel? = nil
    if hasDesc then
        local alwaysDesc = (resolved.desc == "always")
        local descSizePx = cs.resolveTextSize(resolved.descSize, 10)
        descClip = instance.create("Frame", {
            Name = "DescriptionClip",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = alwaysDesc,
            LayoutOrder = 4,
            Parent = row,
        }) :: Frame
        descLabel = instance.create("TextLabel", {
            Name = "DescriptionText",
            Text = tostring(descText),
            Font = Enum.Font.Gotham,
            TextSize = descSizePx,
            LineHeight = 1.35,
            TextColor3 = tb:get("muted"),
            TextTransparency = if alwaysDesc then 0 else 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = descClip,
        }) :: TextLabel
        tb:bind(descLabel :: TextLabel, "TextColor3", "muted")
        if alwaysDesc and descClip then
            local b = runtime.getTextSize(tostring(descText), descSizePx, Enum.Font.Gotham, Vector2.new(220, 1000))
            descClip.Size = UDim2.new(1, 0, 0, math.max(14, math.ceil(b.Y * 1.15) + 4))
        end
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _head = head,
        _rail = rail,
        _fill = fill,
        _handle = handle,
        _valueInput = valueInput,
        _resetBtn = resetBtn,
        _limitsRow = limitsRow,
        _descLabel = descLabel,
        _min = min,
        _max = max,
        _step = step,
        _unit = unit,
        _decimals = decimals,
        _style = resolved,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, slider)

    local uis = runtime.UserInputService
    local dragging = false
    local rowHovered = false
    local inputFocused = false
    local syncingInput = false
    local hoverToken = 0
    local activeInput: InputObject? = nil
    local grabOffset = 0
    local dragConns: { RBXScriptConnection } = {}

    local function paintPalette(animated: boolean)
        local isLight = cs.isLightTheme(tb)
        local railCol = cs.resolveColor(tb, resolved.railColor, "rail", 0)
        local fillCol = cs.resolveColor(tb, resolved.fillColor, "muted", if isLight then -0.08 else -0.05)
        local restThumb = cs.resolveColor(tb, resolved.thumbColorOverride, "text", if isLight then 0.08 else -0.06)
        local brightThumb = if dragging and resolved.press == "bright"
            then (if isLight then Color3.fromRGB(20, 20, 20) else Color3.fromRGB(255, 255, 255))
            else restThumb

        rail.BackgroundColor3 = railCol
        fill.BackgroundColor3 = fillCol
        runtime.tween(handle, tweenInfo, { BackgroundColor3 = brightThumb }, animated and window._animations)
    end

    local function updateHoverAccessories(animated: boolean)
        local reveal = rowHovered or inputFocused or dragging
        hoverToken += 1
        local myToken = hoverToken
        local anim = animated and window._animations
        local dur = cs.resolveDuration(resolved)

        if resetBtn and resetIcon and resolved.reset == "hover" then
            if reveal then
                resetBtn.Visible = true
                runtime.tween(resetIcon, tweenInfo, { ImageTransparency = 0.15 }, anim)
            else
                runtime.tween(resetIcon, tweenInfo, { ImageTransparency = 1 }, anim)
                if anim then
                    task.delay(dur + 0.02, function()
                        if hoverToken == myToken and not (rowHovered or inputFocused or dragging) and resetBtn and resetBtn.Parent then
                            resetBtn.Visible = false
                        end
                    end)
                else
                    resetBtn.Visible = false
                end
            end
        end

        if limitsRow and minLbl and maxLbl and resolved.limits == "hover" then
            runtime.cancelTweens(limitsRow, { Size = true })
            local wOff = if showValueInput then -(numW + 8) else 0
            if reveal then
                limitsRow.Visible = true
                runtime.tween(limitsRow, tweenInfo, { Size = UDim2.new(1, wOff, 0, 13) }, anim)
                runtime.tween(minLbl, tweenInfo, { TextTransparency = 0.15 }, anim)
                runtime.tween(maxLbl, tweenInfo, { TextTransparency = 0.15 }, anim)
            else
                runtime.tween(limitsRow, tweenInfo, { Size = UDim2.new(1, wOff, 0, 0) }, anim)
                runtime.tween(minLbl, tweenInfo, { TextTransparency = 1 }, anim)
                runtime.tween(maxLbl, tweenInfo, { TextTransparency = 1 }, anim)
                if anim then
                    task.delay(dur + 0.02, function()
                        if hoverToken == myToken and not (rowHovered or inputFocused or dragging) and limitsRow and limitsRow.Parent then
                            limitsRow.Visible = false
                        end
                    end)
                else
                    limitsRow.Visible = false
                end
            end
        end

        if descClip and descLabel and resolved.desc == "hover" then
            runtime.cancelTweens(descClip, { Size = true })
            runtime.cancelTweens(descLabel, { TextTransparency = true })
            if reveal then
                local availW = math.max(120, row.AbsoluteSize.X - 16)
                local b = runtime.getTextSize(tostring(descText), descLabel.TextSize, Enum.Font.Gotham, Vector2.new(availW, 1000))
                local targetH = math.max(14, math.ceil(b.Y * 1.15) + 4)
                descClip.Visible = true
                runtime.tween(descClip, tweenInfo, { Size = UDim2.new(1, 0, 0, targetH) }, anim)
                runtime.tween(descLabel, tweenInfo, { TextTransparency = 0 }, anim)
            else
                runtime.tween(descClip, tweenInfo, { Size = UDim2.new(1, 0, 0, 0) }, anim)
                runtime.tween(descLabel, tweenInfo, { TextTransparency = 1 }, anim)
                if anim then
                    task.delay(dur + 0.02, function()
                        if hoverToken == myToken and not (rowHovered or inputFocused or dragging) and descClip and descClip.Parent then
                            descClip.Visible = false
                        end
                    end)
                else
                    descClip.Visible = false
                end
            end
        end
    end

    local function updateDisplay(v: number, animated: boolean?)
        local span = math.max(1e-6, max - min)
        local pct = math.clamp((v - min) / span, 0, 1)
        if not dragging and animated and window._animations then
            runtime.tween(fill, tweenInfo, { Size = UDim2.new(pct, 0, 1, 0) }, true)
            runtime.tween(handle, tweenInfo, { Position = UDim2.fromScale(pct, 0.5) }, true)
        else
            runtime.cancelTweens(fill, { Size = true })
            runtime.cancelTweens(handle, { Position = true })
            fill.Size = UDim2.new(pct, 0, 1, 0)
            handle.Position = UDim2.fromScale(pct, 0.5)
        end
        if valueInput then
            syncingInput = true
            valueInput.Text = formatNumber(v, decimals)
            syncingInput = false
        end
    end

    local function snapVal(raw: number): number
        local snapped: number
        if step > 0 then
            snapped = min + math.round((raw - min) / step) * step
        elseif decimals == 0 then
            snapped = math.round(raw)
        else
            local mult = 10 ^ decimals
            snapped = math.round(raw * mult) / mult
        end
        return math.clamp(snapped, min, max)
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
        paintPalette(true)
        updateHoverAccessories(true)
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
            grabOffset = if math.abs(input.Position.X - handleCenterX) <= halfThumb then (input.Position.X - handleCenterX) else 0
            dragging = true
            activeInput = input
            paintPalette(true)
            updateHoverAccessories(true)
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

    if resetBtn then
        resetBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            registry:reset(flag)
        end)
    end

    row.MouseEnter:Connect(function()
        rowHovered = true
        updateHoverAccessories(true)
    end)
    row.MouseLeave:Connect(function()
        rowHovered = false
        updateHoverAccessories(true)
    end)

    if valueInput then
        valueInput.Focused:Connect(function()
            inputFocused = true
            if numBox then
                runtime.tween(numBox, tweenInfo, { BackgroundColor3 = tb:get("selected") }, window._animations)
            end
            updateHoverAccessories(true)
        end)
        valueInput.FocusLost:Connect(function()
            inputFocused = false
            if numBox then
                runtime.tween(numBox, tweenInfo, { BackgroundColor3 = tb:get("input") }, window._animations)
            end
            updateHoverAccessories(true)
            if syncingInput then return end
            local cleaned = (valueInput.Text:gsub("%s+", ""))
            if unit ~= "" then
                cleaned = cleaned:gsub(unit:gsub("([^%w])", "%%%1") .. "$", "")
            end
            local num = tonumber(cleaned)
            if num then
                local nextVal = snapVal(num)
                if nextVal == registry:get(flag) then
                    updateDisplay(nextVal, false)
                else
                    registry:set(flag, nextVal)
                end
            else
                updateDisplay(registry:get(flag), false)
            end
        end)
    end

    -- Keyboard adjustment support (Left/Right, Shift+Left/Right, Home/End when hovered or focused)
    if resolved.keyboard ~= "none" and resolved.keyboard ~= false and uis then
        instance.own(row, uis.InputBegan:Connect(function(input, _gp)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
            if not (rowHovered or inputFocused) or window._capturingKey then return end
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            if uis.GetFocusedTextBox and uis:GetFocusedTextBox() ~= nil and uis:GetFocusedTextBox() ~= valueInput then
                return
            end
            if inputFocused and (input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.Right) then
                return -- allow caret movement inside TextBox
            end
            local deltaStep = if step > 0 then step else math.max(1, (max - min) / 100)
            local mult = if (uis:IsKeyDown(Enum.KeyCode.LeftShift) or uis:IsKeyDown(Enum.KeyCode.RightShift)) then 10 else 1
            local cur = tonumber(registry:get(flag)) or min
            if input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.Up then
                registry:set(flag, snapVal(cur + deltaStep * mult))
            elseif input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.Down then
                registry:set(flag, snapVal(cur - deltaStep * mult))
            elseif input.KeyCode == Enum.KeyCode.Home then
                registry:set(flag, min)
            elseif input.KeyCode == Enum.KeyCode.End then
                registry:set(flag, max)
            end
        end))
    end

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

function slider:Set(val: number) self._window._registry:set(self._flag, val) end
function slider:Get(): number return self._window._registry:get(self._flag) end

return slider
