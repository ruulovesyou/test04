--!strict
-- src/components/numeric/slider.lua
-- SubUI V19 stacked Slider using shared componentRow (Row 1: Name -> Favorite -> Settings; Row 2: Track + 8px + Numeric Input)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local units = require(utility.units)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)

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
    local titleText = props.Title or props.title or props.Name or props.name or "Slider"
    local min = tonumber(props.Min or props.min)
    if not min or min ~= min or math.abs(min) == math.huge then min = 0 end
    local max = tonumber(props.Max or props.max)
    if not max or max ~= max or math.abs(max) == math.huge then max = 100 end
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step)
    if not step or step ~= step or math.abs(step) == math.huge then step = 1 end
    if step <= 0 then step = 0 end
    local unit = props.Unit or props.unit or ""
    local showSuffix = (not cs.isNone(resolved.suffix)) and unit ~= ""
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else min
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local explicitPrec = if props.Precision ~= nil then props.Precision elseif props.precision ~= nil then props.precision else resolved.precision
    local decimals = if step > 0 and step < 1 and props.Precision == nil and props.precision == nil
        then inferDecimals(step, "auto")
        else inferDecimals(step, explicitPrec)
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        persist = props.Persist ~= false and props.persist ~= false,
        flag = flag,
        type = "range",
        default = defaultVal,
        min = min,
        max = max,
        step = step,
        unit = unit,
    })

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        stacked = true,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        adaptiveField = false,
    })

    local showValueInput = not cs.isNone(resolved.value)
    local unitW = if showSuffix then math.max(14, #unit * 7) else 0
    local baseNumW = if showSuffix then 56 else 42
    local trackHeight = if resolved.track == "thin" then 3 elseif resolved.track == "thick" then 7 else 5
    local thumbD = if resolved.thumb == "small" then 12 elseif resolved.thumb == "standard" then 14 else 16
    local halfThumb = math.ceil(thumbD / 2)

    local trackRow = instance.create("Frame", {
        Name = "TrackRow",
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = rowMeta.controlSlot,
    }) :: Frame

    local numBox: Frame? = nil
    local valueInput: TextBox? = nil
    local currentNumW = if showValueInput then baseNumW else 0

    local track = instance.create("TextButton", {
        Name = "Track",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, if showValueInput then -(currentNumW + 8) else 0, 1, 0),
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

    if showValueInput then
        numBox = instance.create("Frame", {
            Name = "NumBox",
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(currentNumW, 24),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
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
                TextSize = style.Text.Description,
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

    -- Hover-revealed Reset button in header
    local resetBtn: TextButton? = nil
    local resetIcon: GuiObject? = nil
    if not cs.isNone(resolved.reset) and rowMeta.addHeaderButton then
        resetBtn = rowMeta.addHeaderButton("rotate-ccw", "ResetBtn", function()
            if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
            registry:reset(flag)
        end)
        resetBtn.Visible = (resolved.reset == "always")
        resetIcon = instance.getRole(resetBtn, "Icon") :: GuiObject?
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
            Size = UDim2.new(1, if showValueInput then -(currentNumW + 8) else 0, 0, if alwaysLimits then 13 else 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = alwaysLimits,
            LayoutOrder = 3,
            Parent = rowMeta.row,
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

    -- Hover-revealed Description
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
            Parent = rowMeta.row,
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
        instance.setRole(rowMeta.row, "DescriptionClip", descClip)
        instance.setRole(rowMeta.row, "DescriptionText", descLabel)
        tb:bind(descLabel :: TextLabel, "TextColor3", "muted")
        if alwaysDesc and descClip then
            local b = runtime.getTextSize(tostring(props.Description or props.description or ""), descSizePx, Enum.Font.Gotham, Vector2.new(220, 1000))
            descClip.Size = UDim2.new(1, 0, 0, math.max(14, math.ceil(b.Y * 1.15) + 4))
        end
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = rowMeta.row,
        _rowMeta = rowMeta,
        _head = rowMeta.topRow,
        _rail = rail,
        _fill = fill,
        _handle = handle,
        _valueInput = valueInput,
        _resetBtn = resetBtn,
        _limitsRow = limitsRow,
        _descLabel = descLabel,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _min = min,
        _max = max,
        _step = step,
        _unit = unit,
        _decimals = decimals,
        _style = resolved,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, slider)

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
            componentSettings.open(
                window,
                rowMeta.gearBtn :: TextButton,
                flag,
                titleText,
                settingsSpec,
                rowMeta.setSettingsActive
            )
        end)
    end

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
                    runtime._afterMotion(resetBtn, runtime.adaptDuration(dur), function()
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
            local wOff = if showValueInput then -(currentNumW + 8) else 0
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
                    runtime._afterMotion(limitsRow, runtime.adaptDuration(dur), function()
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
                local availW = math.max(120, (rowMeta.row.AbsoluteSize.X / math.max(0.5, window._scale or 1)) - 16)
                local b = runtime.getTextSize(tostring(props.Description or props.description or ""), descLabel.TextSize, Enum.Font.Gotham, Vector2.new(availW, 1000))
                local targetH = math.max(14, math.ceil(b.Y * 1.15) + 4)
                descClip.Visible = true
                runtime.tween(descClip, tweenInfo, { Size = UDim2.new(1, 0, 0, targetH) }, anim)
                runtime.tween(descLabel, tweenInfo, { TextTransparency = 0 }, anim)
            else
                runtime.tween(descClip, tweenInfo, { Size = UDim2.new(1, 0, 0, 0) }, anim)
                runtime.tween(descLabel, tweenInfo, { TextTransparency = 1 }, anim)
                if anim then
                    runtime._afterMotion(descClip, runtime.adaptDuration(dur), function()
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
            runtime.tween(fill, runtime.Presets.Slider, { Size = UDim2.new(pct, 0, 1, 0) }, true)
            runtime.tween(handle, runtime.Presets.Slider, { Position = UDim2.fromScale(pct, 0.5) }, true)
        else
            runtime.cancelTweens(fill, { Size = true })
            runtime.cancelTweens(handle, { Position = true })
            fill.Size = UDim2.new(pct, 0, 1, 0)
            handle.Position = UDim2.fromScale(pct, 0.5)
        end
        if valueInput and numBox then
            local formatted = formatNumber(v, decimals)
            syncingInput = true
            valueInput.Text = formatted
            syncingInput = false
            local neededW = math.min(96, math.max(baseNumW, (#formatted * 7) + unitW + 14))
            if not dragging and neededW ~= currentNumW then
                currentNumW = neededW
                numBox.Size = UDim2.fromOffset(currentNumW, 24)
                track.Size = UDim2.new(1, -(currentNumW + 8), 1, 0)
            end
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

    local gestureX, gestureWidth = 0, 1
    local dragVisCleanup: (() -> ())? = nil
    local frame
    local function stopDrag()
        if not dragging then return end
        frame.cancel()
        dragging = false
        activeInput = nil
        grabOffset = 0
        if dragVisCleanup then dragVisCleanup(); dragVisCleanup = nil end
        for _, c in ipairs(dragConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(dragConns)
        if valueInput and numBox then
            local formatted = formatNumber(tonumber(registry:get(flag)) or min, decimals)
            local neededW = math.min(96, math.max(baseNumW, (#formatted * 7) + unitW + 14))
            if neededW ~= currentNumW then
                currentNumW = neededW
                numBox.Size = UDim2.fromOffset(currentNumW, 24)
                track.Size = UDim2.new(1, -(currentNumW + 8), 1, 0)
            end
        end
        paintPalette(true)
        updateHoverAccessories(true)
    end

    local setFromX
    setFromX, frame = runtime.frameThrottle(function(x: number)
        if not dragging or not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
        local pct = math.clamp((x - grabOffset - gestureX) / gestureWidth, 0, 1)
        registry:set(flag, snapVal(min + pct * (max - min)))
    end)

    track.InputBegan:Connect(function(input)
        if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if activeInput then return end
            gestureX, gestureWidth = rail.AbsolutePosition.X, math.max(1, rail.AbsoluteSize.X)
            local handleCenterX = handle.AbsolutePosition.X + (handle.AbsoluteSize.X * 0.5)
            grabOffset = if math.abs(input.Position.X - handleCenterX) <= halfThumb then (input.Position.X - handleCenterX) else 0
            dragging = true
            activeInput = input
            dragVisCleanup = instance.watchGestureVisibility(rowMeta.row, stopDrag)
            paintPalette(true)
            updateHoverAccessories(true)
            setFromX(input.Position.X)
            if uis then
                table.insert(dragConns, uis.InputEnded:Connect(function(endInp)
                    if endInp == activeInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                        local finishing = activeInput
                        frame.flush()
                        if activeInput == finishing then stopDrag() end
                    end
                end))
                table.insert(dragConns, uis.InputChanged:Connect(function(chgInp)
                    if not dragging then return end
                    if chgInp == activeInput or (activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1 and chgInp.UserInputType == Enum.UserInputType.MouseMovement) then
                        setFromX(chgInp.Position.X)
                    end
                end))
                if typeof((uis :: any).WindowFocusReleased) ~= "nil" then
                    table.insert(dragConns, uis.WindowFocusReleased:Connect(stopDrag))
                end
            end
        end
    end)

    instance.own(rowMeta.row, stopDrag)
    instance.own(rowMeta.row, rowMeta.row:GetPropertyChangedSignal("Visible"):Connect(function()
        if not rowMeta.row.Visible then stopDrag() end
    end))

    local keyConn: RBXScriptConnection? = nil
    local function syncKeyboardNudge()
        if resolved.keyboard == "none" or resolved.keyboard == false or not uis then return end
        local want = (rowHovered or inputFocused)
        if want and not keyConn then
            keyConn = uis.InputBegan:Connect(function(input, processed)
                if processed or runtime.focusedBox() then return end
                if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                if not (rowHovered or inputFocused) or window._capturingKey then return end
                if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
                if uis.GetFocusedTextBox and uis:GetFocusedTextBox() ~= nil and uis:GetFocusedTextBox() ~= valueInput then
                    return
                end
                if inputFocused and (input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.Right) then
                    return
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
            end)
        elseif not want and keyConn then
            keyConn:Disconnect()
            keyConn = nil
        end
    end
    instance.own(rowMeta.row, function()
        if keyConn then keyConn:Disconnect(); keyConn = nil end
    end)

    rowMeta.row.MouseEnter:Connect(function()
        rowHovered = true
        syncKeyboardNudge()
        updateHoverAccessories(true)
    end)
    rowMeta.row.MouseLeave:Connect(function()
        rowHovered = false
        syncKeyboardNudge()
        updateHoverAccessories(true)
    end)

    if valueInput then
        valueInput.Focused:Connect(function()
            inputFocused = true
            syncKeyboardNudge()
            if numBox then
                runtime.tween(numBox, tweenInfo, { BackgroundColor3 = tb:get("selected") }, window._animations)
            end
            updateHoverAccessories(true)
        end)
        valueInput.FocusLost:Connect(function()
            inputFocused = false
            syncKeyboardNudge()
            if numBox then
                runtime.tween(numBox, tweenInfo, { BackgroundColor3 = tb:get("input") }, window._animations)
            end
            updateHoverAccessories(true)
            if syncingInput then return end
            local unitDefs = props.Units or props.units
            local num: number? = nil
            if typeof(unitDefs) == "table" and #unitDefs > 0 then
                local okU, parsed = units.parse(valueInput.Text, unitDefs)
                if okU and parsed ~= nil then
                    num = parsed
                end
            else
                local cleaned = (valueInput.Text:gsub("%s+", ""))
                if unit ~= "" then
                    cleaned = cleaned:gsub(unit:gsub("([^%w])", "%%%1") .. "$", "")
                end
                num = tonumber(cleaned)
            end
            if num and num == num and num ~= math.huge and num ~= -math.huge then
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

    function self:_bounds(spec)
        min,max,step=spec.min,spec.max,spec.step
        self._min,self._max,self._step=min,max,step
        decimals=inferDecimals(step,if props.Precision==nil and step<1 then "auto" else explicitPrec)
        if minLbl then minLbl.Text=formatNumber(min,decimals) end
        if maxLbl then maxLbl.Text=formatNumber(max,decimals) end
        updateDisplay(registry:get(flag),false)
    end

    instance.own(rowMeta.row, registry:on(flag, function(val, old, meta)
        updateDisplay(val, not (meta and meta.silentCallback))
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    instance.own(rowMeta.row, tb:onChange(function()
        paintPalette(false)
    end))

    paintPalette(false)
    updateDisplay(registry:get(flag), false)
    return self
end

function slider:Set(val: number, silent: boolean?) self._window:Set(self._flag, val, silent) end
function slider:Get(): number return self._window._registry:get(self._flag) end

return slider
