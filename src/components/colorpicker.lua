--!strict
-- src/components/colorpicker.lua
-- SubUI V19 upgraded ColorPicker (inline HEX + 34x20 checkerboard swatch, 240px floating panel, 145px SV, 9px Hue+Opacity, HEX/RGB/HSV, 8 recent)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local dropdown = require(script.Parent.dropdown)

local colorpicker = {}
colorpicker.__index = colorpicker

local function toColor3(val: any): Color3
    if typeof(val) == "Color3" then
        return val
    elseif typeof(val) == "string" then
        return instance.hex(val)
    end
    return Color3.fromRGB(187, 187, 187)
end

local function toHex(col: Color3, alpha: number?): string
    local r = math.clamp(math.round(col.R * 255), 0, 255)
    local g = math.clamp(math.round(col.G * 255), 0, 255)
    local b = math.clamp(math.round(col.B * 255), 0, 255)
    if alpha ~= nil then
        local a = math.clamp(math.round(math.clamp(alpha, 0, 1) * 255), 0, 255)
        return string.format("#%02X%02X%02X%02X", r, g, b, a)
    end
    return string.format("#%02X%02X%02X", r, g, b)
end

local function recordRecentColor(window: any, col: Color3, maxCount: number)
    if not window._recentColors then
        window._recentColors = {}
    end
    local list: { Color3 } = window._recentColors
    local targetHex = toHex(col)
    for i = #list, 1, -1 do
        if toHex(list[i]) == targetHex then
            table.remove(list, i)
        end
    end
    table.insert(list, 1, col)
    while #list > maxCount do
        table.remove(list)
    end
end

function colorpicker.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "colorpicker", props)

    local flag = props.Flag or props.flag or (props.Name or props.name or "ColorPicker")
    local titleText = props.Title or props.title or props.Name or props.name or "Display color"
    local defaultColor = toColor3(props.Default or props.default)
    local defaultAlpha = math.clamp(tonumber(props.Alpha or props.alpha) or 1, 0, 1)
    local iconInput = props.Icon or props.icon
    local showLead = (not cs.isNone(resolved.leading)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local opacityEnabled = (resolved.opacity ~= "none" and resolved.opacity ~= false)
    local showHexValue = (resolved.swatchValue ~= "none" and resolved.swatchValue ~= false)
    local showReset = not cs.isNone(resolved.reset)
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        flag = flag,
        type = "color",
        default = defaultColor,
    })

    local rowPadV = if resolved.spacing == "tight" then 2 else 4
    local baseRowH = window:_rowHeight(style.Layout.RowHeight)

    local row: Frame
    local headHost: Frame

    if hasDesc then
        row = instance.create("Frame", {
            Name = flag .. "_Row",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = parentGroup._container,
        }) :: Frame
        instance.corner(row, cs.resolveRadius(resolved.rowRadius, style.Radii.Control))
        instance.padding(row, rowPadV, 8, rowPadV, 8)
        instance.list(row, { Padding = UDim.new(0, 2) })
        headHost = instance.create("Frame", {
            Name = "Head",
            Size = UDim2.new(1, 0, 0, math.max(28, baseRowH - rowPadV * 2)),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            Parent = row,
        }) :: Frame
    else
        row = instance.create("Frame", {
            Name = flag .. "_Row",
            Size = UDim2.new(1, 0, 0, baseRowH),
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = parentGroup._container,
        }) :: Frame
        instance.corner(row, cs.resolveRadius(resolved.rowRadius, style.Radii.Control))
        instance.padding(row, rowPadV, 8, rowPadV, 8)
        headHost = row
    end

    local leadIcon = if showLead
        then icons.create(iconInput, {
            Name = "RowIcon",
            Size = UDim2.fromOffset(15, 15),
            Position = UDim2.new(0, 0, 0.5, -7),
            Parent = headHost,
        })
        else nil
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 22 else 0

    local swatchW = if resolved.swatchSize == "small" then 28 elseif resolved.swatchSize == "large" then 42 else 34
    local swatchH = if resolved.swatchSize == "small" then 18 elseif resolved.swatchSize == "large" then 24 else 20
    local hexW = if showHexValue then 58 else 0
    local resetReserve = if showReset then 22 else 0
    local rightReserve = swatchW + hexW + resetReserve + 14

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.weight),
        TextSize = cs.resolveTextSize(resolved.fontSize, window:_fontSize(-1)),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + rightReserve), 1, 0),
        Parent = headHost,
    }) :: TextLabel
    tb:bind(label, "TextColor3", "text")

    local resetBtn: TextButton? = nil
    local resetIcon: ImageLabel? = nil
    if showReset then
        resetBtn = instance.create("TextButton", {
            Name = "ResetBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(18, 18),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -(swatchW + hexW + 10), 0.5, 0),
            Visible = (resolved.reset == "always"),
            Parent = headHost,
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

    local hexValueLbl: TextLabel? = nil
    if showHexValue then
        hexValueLbl = instance.create("TextLabel", {
            Name = "HexReadout",
            Text = toHex(toColor3(registry:get(flag))),
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(hexW, swatchH),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -(swatchW + 6), 0.5, 0),
            Parent = headHost,
        }) :: TextLabel
        tb:bind(hexValueLbl :: TextLabel, "TextColor3", "muted")
    end

    local swatchHost = instance.create("Frame", {
        Name = "SwatchHost",
        Size = UDim2.fromOffset(swatchW, swatchH),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = headHost,
    }) :: Frame
    instance.corner(swatchHost, cs.resolveRadius(resolved.swatchRadius, style.Radii.Input))
    if resolved.swatchAlpha == "checker" then
        local chk = cs.createCheckerboard(swatchHost, 6, 4, 1)
        instance.corner(chk, cs.resolveRadius(resolved.swatchRadius, style.Radii.Input))
    end

    local swatch = instance.create("TextButton", {
        Name = "Swatch",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = toColor3(registry:get(flag)),
        BackgroundTransparency = 1 - defaultAlpha,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 2,
        Parent = swatchHost,
    }) :: TextButton
    instance.corner(swatch, cs.resolveRadius(resolved.swatchRadius, style.Radii.Input))

    local swatchScale = instance.create("UIScale", {
        Name = "SwatchScale",
        Scale = 1,
        Parent = swatchHost,
    }) :: UIScale

    if resolved.press == "scale" then
        cs.attachPressScale(swatch, swatchScale, function() return window._animations end, 0.94)
    end

    -- Hover-revealed description (10px dim, no indicator)
    local descClip: Frame? = nil
    local descLabel: TextLabel? = nil
    local descToken = 0
    if hasDesc then
        local descSizePx = cs.resolveTextSize(resolved.descSize, 10)
        descClip = instance.create("Frame", {
            Name = "DescriptionClip",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = false,
            LayoutOrder = 2,
            Parent = row,
        }) :: Frame
        descLabel = instance.create("TextLabel", {
            Name = "DescriptionText",
            Text = tostring(descText),
            Font = Enum.Font.Gotham,
            TextSize = descSizePx,
            LineHeight = 1.35,
            TextColor3 = tb:get("muted"),
            TextTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = descClip,
        }) :: TextLabel
        tb:bind(descLabel :: TextLabel, "TextColor3", "muted")
    end

    local currentAlpha = defaultAlpha
    local activeFormat = string.upper(tostring(resolved.format or "HEX"))
    if activeFormat ~= "HEX" and activeFormat ~= "RGB" and activeFormat ~= "HSV" then
        activeFormat = "HEX"
    end
    local onAlphaChanged = props.OnAlphaChanged or props.onAlphaChanged

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _head = headHost,
        _swatch = swatch,
        _swatchHost = swatchHost,
        _hexReadout = hexValueLbl,
        _alpha = currentAlpha,
        _defaultAlpha = defaultAlpha,
        _style = resolved,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, colorpicker)

    local function syncClosedVisuals(col: Color3)
        swatch.BackgroundColor3 = col
        swatch.BackgroundTransparency = if opacityEnabled then (1 - currentAlpha) else 0
        if hexValueLbl then
            hexValueLbl.Text = toHex(col)
        end
    end

    local function setAlphaInternal(nextAlpha: number, notify: boolean)
        local clamped = math.clamp(nextAlpha, 0, 1)
        currentAlpha = clamped
        self._alpha = clamped
        syncClosedVisuals(toColor3(registry:get(flag)))
        if notify and typeof(onAlphaChanged) == "function" then
            pcall(onAlphaChanged, clamped)
        end
    end
    self._setAlphaInternal = setAlphaInternal

    local hoverToken = 0
    row.MouseEnter:Connect(function()
        if not instance.isInteractive(row) then return end
        hoverToken += 1
        if resetBtn and resetIcon and resolved.reset == "hover" then
            resetBtn.Visible = true
            runtime.tween(resetIcon, tweenInfo, { ImageTransparency = 0.15 }, window._animations)
        end
        if descClip and descLabel and resolved.desc == "hover" then
            local clipRef = descClip
            local lblRef = descLabel
            descToken += 1
            runtime.cancelTweens(clipRef, { Size = true })
            runtime.cancelTweens(lblRef, { TextTransparency = true })
            local availW = math.max(120, row.AbsoluteSize.X - 16)
            local b = runtime.getTextSize(tostring(descText), lblRef.TextSize, Enum.Font.Gotham, Vector2.new(availW, 1000))
            local targetH = math.max(14, math.ceil(b.Y * 1.15) + 4)
            clipRef.Visible = true
            runtime.tween(clipRef, tweenInfo, { Size = UDim2.new(1, 0, 0, targetH) }, window._animations)
            runtime.tween(lblRef, tweenInfo, { TextTransparency = 0 }, window._animations)
        end
    end)

    row.MouseLeave:Connect(function()
        hoverToken += 1
        local myTok = hoverToken
        local dur = cs.resolveDuration(resolved)
        if resetBtn and resetIcon and resolved.reset == "hover" then
            runtime.tween(resetIcon, tweenInfo, { ImageTransparency = 1 }, window._animations)
            if window._animations then
                task.delay(dur + 0.02, function()
                    if hoverToken == myTok and resetBtn and resetBtn.Parent then
                        resetBtn.Visible = false
                    end
                end)
            else
                resetBtn.Visible = false
            end
        end
        if descClip and descLabel and resolved.desc == "hover" then
            local clipRef = descClip
            local lblRef = descLabel
            descToken += 1
            local myDescTok = descToken
            runtime.tween(clipRef, tweenInfo, { Size = UDim2.new(1, 0, 0, 0) }, window._animations)
            runtime.tween(lblRef, tweenInfo, { TextTransparency = 1 }, window._animations)
            if window._animations then
                task.delay(dur + 0.02, function()
                    if descToken == myDescTok and clipRef.Parent then
                        clipRef.Visible = false
                    end
                end)
            else
                clipRef.Visible = false
            end
        end
    end)

    if resetBtn then
        resetBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            setAlphaInternal(defaultAlpha, true)
            registry:reset(flag)
        end)
    end

    swatch.MouseButton1Click:Connect(function()
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end

        local dragConns: { RBXScriptConnection } = {}
        local function clearDrags()
            for _, c in ipairs(dragConns) do c:Disconnect() end
            table.clear(dragConns)
            local finalCol = toColor3(registry:get(flag))
            if resolved.recent ~= "none" and resolved.recent ~= false then
                recordRecentColor(window, finalCol, 8)
            end
        end

        local panelW = if resolved.panelWidth == "wide" then 280 else 240
        local padVal = if resolved.panelPadding == "standard" then 14 else 10
        local showRecent = (resolved.recent ~= "none" and resolved.recent ~= false)
        local panelH = 145 + 9 + (if opacityEnabled then 15 else 0) + 26 + 44 + (if showRecent then 30 else 0) + padVal * 2 + 28
        local dur = cs.resolveDuration(resolved)
        local easeStyleName, easeDirName = cs.resolveEasing(resolved)
        local originalColor = toColor3(registry:get(flag))
        local originalAlpha = currentAlpha

        window._popover:Open(titleText, swatchHost, "color_" .. flag, panelW, panelH, function(body)
            local curCol = toColor3(registry:get(flag))
            local h, s, v = curCol:ToHSV()
            local updatingUI = false

            -- 1. 145px SV Square with 13px circular ring cursor
            local svBox = instance.create("TextButton", {
                Name = "SVBox",
                Text = "",
                AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, 145),
                BackgroundColor3 = Color3.fromHSV(h, 1, 1),
                BorderSizePixel = 0,
                ClipsDescendants = false,
                LayoutOrder = 1,
                ZIndex = 65,
                Parent = body,
            }) :: TextButton
            instance.corner(svBox, cs.resolveRadius(resolved.pickerRadius, 6))

            local satOverlay = instance.create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BorderSizePixel = 0,
                ZIndex = 66,
                Parent = svBox,
            })
            instance.corner(satOverlay, cs.resolveRadius(resolved.pickerRadius, 6))
            instance.create("UIGradient", {
                Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
                Parent = satOverlay,
            })

            local valOverlay = instance.create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(0, 0, 0),
                BorderSizePixel = 0,
                ZIndex = 67,
                Parent = svBox,
            })
            instance.corner(valOverlay, cs.resolveRadius(resolved.pickerRadius, 6))
            instance.create("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }),
                Parent = valOverlay,
            })

            local svKnob = instance.create("Frame", {
                Name = "SVCursor",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(s, 1 - v),
                Size = UDim2.fromOffset(13, 13),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 69,
                Parent = svBox,
            }) :: Frame
            instance.corner(svKnob, 7)
            instance.stroke(svKnob, Color3.fromRGB(255, 255, 255), 2, 0)

            -- 2. 9px Horizontal Hue Slider with circular ring thumb
            local hueBar = instance.create("TextButton", {
                Name = "HueBar",
                Text = "",
                AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, 9),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BorderSizePixel = 0,
                LayoutOrder = 2,
                ZIndex = 65,
                Parent = body,
            }) :: TextButton
            instance.corner(hueBar, 5)
            instance.create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0.00, Color3.fromHSV(0.00, 1, 1)),
                    ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
                    ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
                    ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.50, 1, 1)),
                    ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
                    ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
                    ColorSequenceKeypoint.new(1.00, Color3.fromHSV(1.00, 1, 1)),
                }),
                Parent = hueBar,
            })

            local hueKnob = instance.create("Frame", {
                Name = "HueThumb",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(h, 0.5),
                Size = UDim2.fromOffset(13, 13),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 68,
                Parent = hueBar,
            }) :: Frame
            instance.corner(hueKnob, 7)
            instance.stroke(hueKnob, Color3.fromRGB(255, 255, 255), 2, 0)

            -- 3. 9px Opacity Slider below Hue with checkerboard
            local alphaBar: TextButton? = nil
            local alphaFill: Frame? = nil
            local alphaKnob: Frame? = nil
            if opacityEnabled then
                alphaBar = instance.create("TextButton", {
                    Name = "OpacityBar",
                    Text = "",
                    AutoButtonColor = false,
                    Size = UDim2.new(1, 0, 0, 9),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = 3,
                    ZIndex = 65,
                    Parent = body,
                }) :: TextButton
                instance.corner(alphaBar :: TextButton, 5)
                local chk = cs.createCheckerboard(alphaBar :: TextButton, 18, 2, 65)
                instance.corner(chk, 5)

                alphaFill = instance.create("Frame", {
                    Name = "AlphaGradient",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = curCol,
                    BorderSizePixel = 0,
                    ZIndex = 66,
                    Parent = alphaBar,
                }) :: Frame
                instance.corner(alphaFill :: Frame, 5)
                instance.create("UIGradient", {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(1, 0),
                    }),
                    Parent = alphaFill,
                })

                alphaKnob = instance.create("Frame", {
                    Name = "OpacityThumb",
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(currentAlpha, 0.5),
                    Size = UDim2.fromOffset(13, 13),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 68,
                    Parent = alphaBar,
                }) :: Frame
                instance.corner(alphaKnob :: Frame, 7)
                instance.stroke(alphaKnob :: Frame, Color3.fromRGB(255, 255, 255), 2, 0)
            end

            -- 4. Original vs Current Preview + Format Dropdown Row
            local metaRow = instance.create("Frame", {
                Name = "PreviewAndFormat",
                Size = UDim2.new(1, 0, 0, 22),
                BackgroundTransparency = 1,
                LayoutOrder = 4,
                ZIndex = 65,
                Parent = body,
            })

            local curPreviewFill: Frame? = nil
            if resolved.preview ~= "none" and resolved.preview ~= false then
                local previewWrap = instance.create("Frame", {
                    Name = "PreviewWrap",
                    Size = UDim2.fromOffset(64, 20),
                    Position = UDim2.new(0, 0, 0.5, -10),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    ZIndex = 65,
                    Parent = metaRow,
                })
                instance.corner(previewWrap, 5)
                local pChk = cs.createCheckerboard(previewWrap, 8, 3, 65)
                instance.corner(pChk, 5)

                instance.create("Frame", {
                    Name = "OriginalPreview",
                    Size = UDim2.fromScale(0.5, 1),
                    Position = UDim2.fromScale(0, 0),
                    BackgroundColor3 = originalColor,
                    BackgroundTransparency = if opacityEnabled then (1 - originalAlpha) else 0,
                    BorderSizePixel = 0,
                    ZIndex = 66,
                    Parent = previewWrap,
                })

                curPreviewFill = instance.create("Frame", {
                    Name = "CurrentPreview",
                    Size = UDim2.fromScale(0.5, 1),
                    Position = UDim2.fromScale(0.5, 0),
                    BackgroundColor3 = curCol,
                    BackgroundTransparency = if opacityEnabled then (1 - currentAlpha) else 0,
                    BorderSizePixel = 0,
                    ZIndex = 66,
                    Parent = previewWrap,
                }) :: Frame
            end

            local formatBtn = instance.create("TextButton", {
                Name = "FormatBtn",
                Text = activeFormat,
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextColor3 = tb:get("text"),
                AutoButtonColor = false,
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(54, 22),
                Position = UDim2.new(1, -54, 0, 0),
                ZIndex = 66,
                Parent = metaRow,
            }) :: TextButton
            instance.corner(formatBtn, 5)
            tb:bind(formatBtn, "BackgroundColor3", "input")
            tb:bind(formatBtn, "TextColor3", "text")

            -- 5. Channel Inputs Container (labels above inputs, subtle surface, soft corners)
            local inputsWrap = instance.create("Frame", {
                Name = "ChannelInputs",
                Size = UDim2.new(1, 0, 0, 40),
                BackgroundTransparency = 1,
                LayoutOrder = 5,
                ZIndex = 65,
                Parent = body,
            }) :: Frame

            local activeChannelBoxes: { [string]: TextBox } = {}
            local rebuildChannelInputs: () -> ()

            local function syncInputs(col: Color3)
                updatingUI = true
                h, s, v = col:ToHSV()
                svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                svKnob.Position = UDim2.fromScale(s, 1 - v)
                hueKnob.Position = UDim2.fromScale(h, 0.5)
                if alphaFill then
                    alphaFill.BackgroundColor3 = col
                end
                if alphaKnob then
                    alphaKnob.Position = UDim2.fromScale(currentAlpha, 0.5)
                end
                if curPreviewFill then
                    curPreviewFill.BackgroundColor3 = col
                    curPreviewFill.BackgroundTransparency = if opacityEnabled then (1 - currentAlpha) else 0
                end
                if activeChannelBoxes.HEX then
                    activeChannelBoxes.HEX.Text = toHex(col)
                end
                if activeChannelBoxes.R then
                    activeChannelBoxes.R.Text = tostring(math.round(col.R * 255))
                    activeChannelBoxes.G.Text = tostring(math.round(col.G * 255))
                    activeChannelBoxes.B.Text = tostring(math.round(col.B * 255))
                end
                if activeChannelBoxes.H then
                    activeChannelBoxes.H.Text = tostring(math.round(h * 360))
                    activeChannelBoxes.S.Text = tostring(math.round(s * 100))
                    activeChannelBoxes.V.Text = tostring(math.round(v * 100))
                end
                if activeChannelBoxes.A then
                    activeChannelBoxes.A.Text = tostring(math.round(currentAlpha * 100))
                end
                updatingUI = false
            end

            local function addChannelColumn(key: string, xScale: number, wScale: number, initVal: string, onCommit: (string) -> ())
                local colFrame = instance.create("Frame", {
                    Name = "Ch_" .. key,
                    Size = UDim2.new(wScale, -4, 1, 0),
                    Position = UDim2.new(xScale, 2, 0, 0),
                    BackgroundTransparency = 1,
                    ZIndex = 65,
                    Parent = inputsWrap,
                })
                local chLbl = instance.create("TextLabel", {
                    Text = key,
                    Font = Enum.Font.Gotham,
                    TextSize = 9,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 12),
                    Position = UDim2.fromOffset(2, 0),
                    ZIndex = 66,
                    Parent = colFrame,
                })
                tb:bind(chLbl, "TextColor3", "muted")

                local box = instance.create("TextBox", {
                    Name = key .. "Input",
                    Text = initVal,
                    Font = Enum.Font.Gotham,
                    TextSize = 11,
                    TextColor3 = tb:get("text"),
                    BackgroundColor3 = tb:get("input"),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    ClearTextOnFocus = false,
                    Size = UDim2.new(1, 0, 0, 24),
                    Position = UDim2.fromOffset(0, 14),
                    ZIndex = 66,
                    Parent = colFrame,
                }) :: TextBox
                instance.corner(box, cs.resolveRadius(resolved.inputRadius, 6))
                tb:bind(box, "BackgroundColor3", "input")
                tb:bind(box, "TextColor3", "text")
                activeChannelBoxes[key] = box

                box.FocusLost:Connect(function()
                    if updatingUI then return end
                    onCommit(box.Text)
                end)
            end

            rebuildChannelInputs = function()
                table.clear(activeChannelBoxes)
                for _, ch in ipairs(inputsWrap:GetChildren()) do
                    if ch:IsA("GuiObject") then ch:Destroy() end
                end
                local col = toColor3(registry:get(flag))
                local chH, chS, chV = col:ToHSV()

                if activeFormat == "HEX" then
                    local hexWScale = if opacityEnabled then 0.7 else 1.0
                    addChannelColumn("HEX", 0, hexWScale, toHex(col), function(txt)
                        local cleaned = txt:gsub("%s+", "")
                        if cleaned:match("^#?%x%x%x%x%x%x$") or cleaned:match("^#?%x%x%x$") then
                            local parsed = instance.hex(cleaned)
                            registry:set(flag, parsed)
                            syncInputs(parsed)
                        else
                            syncInputs(toColor3(registry:get(flag)))
                        end
                    end)
                    if opacityEnabled then
                        addChannelColumn("A", 0.7, 0.3, tostring(math.round(currentAlpha * 100)), function(txt)
                            local n = tonumber((txt:gsub("%%", ""):gsub("%s+", "")))
                            if n then
                                setAlphaInternal(math.clamp(math.round(n), 0, 100) / 100, true)
                            end
                            syncInputs(toColor3(registry:get(flag)))
                        end)
                    end
                elseif activeFormat == "RGB" then
                    local cols = if opacityEnabled then 4 else 3
                    local stepW = 1 / cols
                    local function commitRGB()
                        local r = math.clamp(math.round(tonumber(activeChannelBoxes.R.Text) or 0), 0, 255)
                        local g = math.clamp(math.round(tonumber(activeChannelBoxes.G.Text) or 0), 0, 255)
                        local b = math.clamp(math.round(tonumber(activeChannelBoxes.B.Text) or 0), 0, 255)
                        local nextCol = Color3.fromRGB(r, g, b)
                        registry:set(flag, nextCol)
                        syncInputs(nextCol)
                    end
                    addChannelColumn("R", 0, stepW, tostring(math.round(col.R * 255)), commitRGB)
                    addChannelColumn("G", stepW, stepW, tostring(math.round(col.G * 255)), commitRGB)
                    addChannelColumn("B", stepW * 2, stepW, tostring(math.round(col.B * 255)), commitRGB)
                    if opacityEnabled then
                        addChannelColumn("A", stepW * 3, stepW, tostring(math.round(currentAlpha * 100)), function(txt)
                            local n = tonumber((txt:gsub("%%", ""):gsub("%s+", "")))
                            if n then
                                setAlphaInternal(math.clamp(math.round(n), 0, 100) / 100, true)
                            end
                            syncInputs(toColor3(registry:get(flag)))
                        end)
                    end
                else
                    local cols = if opacityEnabled then 4 else 3
                    local stepW = 1 / cols
                    local function commitHSV()
                        local nh = math.clamp(math.round(tonumber(activeChannelBoxes.H.Text) or 0), 0, 360) / 360
                        local ns = math.clamp(math.round(tonumber(activeChannelBoxes.S.Text) or 0), 0, 100) / 100
                        local nv = math.clamp(math.round(tonumber(activeChannelBoxes.V.Text) or 0), 0, 100) / 100
                        local nextCol = Color3.fromHSV(math.min(0.9999, nh), ns, nv)
                        registry:set(flag, nextCol)
                        syncInputs(nextCol)
                    end
                    addChannelColumn("H", 0, stepW, tostring(math.round(chH * 360)), commitHSV)
                    addChannelColumn("S", stepW, stepW, tostring(math.round(chS * 100)), commitHSV)
                    addChannelColumn("V", stepW * 2, stepW, tostring(math.round(chV * 100)), commitHSV)
                    if opacityEnabled then
                        addChannelColumn("A", stepW * 3, stepW, tostring(math.round(currentAlpha * 100)), function(txt)
                            local n = tonumber((txt:gsub("%%", ""):gsub("%s+", "")))
                            if n then
                                setAlphaInternal(math.clamp(math.round(n), 0, 100) / 100, true)
                            end
                            syncInputs(toColor3(registry:get(flag)))
                        end)
                    end
                end
            end

            rebuildChannelInputs()

            formatBtn.MouseButton1Click:Connect(function()
                dropdown.openSingleMenu(
                    window,
                    formatBtn,
                    "Format",
                    "color_fmt_" .. flag,
                    { "HEX", "RGB", "HSV" },
                    function() return activeFormat end,
                    function(opt)
                        activeFormat = opt
                        formatBtn.Text = opt
                        rebuildChannelInputs()
                    end,
                    true
                )
            end)

            -- 6. Recent Colors (up to 8 compact rounded square swatches)
            if showRecent then
                local recentList: { Color3 } = window._recentColors or {}
                if #recentList == 0 then
                    recordRecentColor(window, curCol, 8)
                    recentList = window._recentColors
                end
                local recentRow = instance.create("Frame", {
                    Name = "RecentColors",
                    Size = UDim2.new(1, 0, 0, 22),
                    BackgroundTransparency = 1,
                    LayoutOrder = 6,
                    ZIndex = 65,
                    Parent = body,
                })
                instance.list(recentRow, {
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 4),
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                })
                for idx = 1, math.min(8, #recentList) do
                    local rCol = recentList[idx]
                    local rBtn = instance.create("TextButton", {
                        Name = "Recent_" .. tostring(idx),
                        Text = "",
                        AutoButtonColor = false,
                        Size = UDim2.fromOffset(22, 22),
                        BackgroundColor3 = rCol,
                        BorderSizePixel = 0,
                        LayoutOrder = idx,
                        ZIndex = 66,
                        Parent = recentRow,
                    }) :: TextButton
                    instance.corner(rBtn, 4)
                    rBtn.MouseButton1Click:Connect(function()
                        registry:set(flag, rCol)
                        syncInputs(rCol)
                    end)
                end
            end

            local dragMode: string? = nil
            local updateSV = runtime.frameThrottle(function(x: number, y: number)
                s = math.clamp((x - svBox.AbsolutePosition.X) / math.max(1, svBox.AbsoluteSize.X), 0, 1)
                v = 1 - math.clamp((y - svBox.AbsolutePosition.Y) / math.max(1, svBox.AbsoluteSize.Y), 0, 1)
                local col = Color3.fromHSV(h, s, v)
                registry:set(flag, col)
                syncInputs(col)
            end)
            local updateHue = runtime.frameThrottle(function(x: number)
                h = math.clamp((x - hueBar.AbsolutePosition.X) / math.max(1, hueBar.AbsoluteSize.X), 0, 0.9999)
                local col = Color3.fromHSV(h, s, v)
                registry:set(flag, col)
                syncInputs(col)
            end)
            local updateAlpha = runtime.frameThrottle(function(x: number)
                if not alphaBar then return end
                local a = math.clamp((x - alphaBar.AbsolutePosition.X) / math.max(1, alphaBar.AbsoluteSize.X), 0, 1)
                setAlphaInternal(a, true)
                syncInputs(toColor3(registry:get(flag)))
            end)

            svBox.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    dragMode = "sv"; updateSV(inp.Position.X, inp.Position.Y)
                end
            end)
            hueBar.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    dragMode = "hue"; updateHue(inp.Position.X)
                end
            end)
            if alphaBar then
                alphaBar.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        dragMode = "alpha"; updateAlpha(inp.Position.X)
                    end
                end)
            end

            if runtime.UserInputService then
                table.insert(dragConns, runtime.UserInputService.InputEnded:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        dragMode = nil
                    end
                end))
                table.insert(dragConns, runtime.UserInputService.InputChanged:Connect(function(inp)
                    if dragMode and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                        if dragMode == "sv" then
                            updateSV(inp.Position.X, inp.Position.Y)
                        elseif dragMode == "hue" then
                            updateHue(inp.Position.X)
                        elseif dragMode == "alpha" then
                            updateAlpha(inp.Position.X)
                        end
                    end
                end))
            end
        end, clearDrags, {
            hideHeader = true,
            hideScrollbar = true,
            dimTransparency = 0.82,
            duration = dur,
            animType = "scale",
            scaleFade = true,
            easingStyle = (Enum.EasingStyle :: any)[easeStyleName],
            easingDirection = (Enum.EasingDirection :: any)[easeDirName],
            surfaceToken = if resolved.panelSurface == "match" then "panel" else "pop",
            padding = padVal,
            gap = 6,
            placement = "adaptive_below",
            cornerRadius = if resolved.panelRadius == "none" then 0 else 8,
        })
    end)

    instance.own(row, registry:on(flag, function(val, old, meta)
        local col = toColor3(val)
        syncClosedVisuals(col)
        if not (meta and meta.silentCallback) then
            pcall(self._callback, col, old)
        end
    end))

    instance.own(row, window._layoutSignal:Connect(function()
        local nextH = window:_rowHeight(style.Layout.RowHeight)
        if hasDesc then
            headHost.Size = UDim2.new(1, 0, 0, math.max(28, nextH - rowPadV * 2))
        else
            row.Size = UDim2.new(1, 0, 0, nextH)
        end
    end))

    syncClosedVisuals(toColor3(registry:get(flag)))
    return self
end

function colorpicker:Set(col: Color3 | string, alpha: number?)
    if alpha ~= nil and self._setAlphaInternal then
        self._setAlphaInternal(alpha, false)
    end
    self._window._registry:set(self._flag, toColor3(col))
end

function colorpicker:Get(): Color3
    return self._window._registry:get(self._flag)
end

function colorpicker:GetAlpha(): number
    return self._alpha or 1
end

function colorpicker:SetAlpha(alpha: number)
    if self._setAlphaInternal then
        self._setAlphaInternal(alpha, true)
    end
end

function colorpicker:GetHex(includeAlpha: boolean?): string
    return toHex(self._window._registry:get(self._flag), if includeAlpha then self._alpha else nil)
end

return colorpicker
