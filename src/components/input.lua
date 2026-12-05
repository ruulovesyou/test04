--!strict
-- src/components/input.lua
-- SubUI V19 upgraded Textbox, Number Input, and Stepper (stacked compact field, italic placeholder, hover clear, password toggle, inline validation)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)

local input = {}
input.__index = input

local function maskPassword(str: string): string
    local len = utf8.len(str) or #str
    if len <= 0 then
        return ""
    end
    return string.rep("\u{2022}", len)
end

local function applyItalicFont(lbl: TextLabel)
    local ok = pcall(function()
        if typeof(Font) == "table" and (Font :: any).new and typeof(Enum) ~= "nil" then
            (lbl :: any).FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
        end
    end)
    if not ok then
        lbl.RichText = true
    end
end

function input.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "textbox", props)

    local mode = props.Mode or props.mode or "text" -- "text" | "number" | "stepper"
    local flag = props.Flag or props.flag or (props.Name or props.name or "Input")
    local titleText = props.Title or props.title or props.Name or props.name or "Input"
    local min = tonumber(props.Min or props.min) or -1e9
    local max = tonumber(props.Max or props.max) or 1e9
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step) or 1
    if step <= 0 then step = 0 end
    local isNumeric = (mode == "number" or mode == "stepper")
    local isMultiline = (not isNumeric) and (props.Multiline == true or props.multiline == true or props.MultiLine == true)
    local isSensitive = props.Sensitive == true or props.sensitive == true or props.Password == true or props.password == true
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default elseif isNumeric then math.clamp(0, min, max) else ""
    local iconInput = props.Icon or props.icon
    local showLead = (not cs.isNone(resolved.leading)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local validator = props.Validate or props.validate
    local explicitPersist = if props.Persist ~= nil then props.Persist elseif props.persist ~= nil then props.persist else nil
    local shouldPersist = if isSensitive then false elseif isNumeric then (explicitPersist ~= false) else (explicitPersist == true)
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        flag = flag,
        type = if isNumeric then mode else "text",
        default = defaultVal,
        min = if isNumeric then min else nil,
        max = if isNumeric then max else nil,
        step = if isNumeric then step else nil,
        persist = shouldPersist,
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
    instance.corner(row, cs.resolveRadius(resolved.rowRadius, style.Radii.Control))
    instance.padding(row, rowPadV, 8, rowPadV, 8)
    instance.list(row, { Padding = UDim.new(0, 4) })
    if resolved.surface == "hover" or resolved.surface == "surface" then
        instance.attachRowHover(row, tb, runtime, function() return window._animations end)
    end

    -- Header row (name + optional tooltip info icon)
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

    local descOffset = 0
    if hasDesc and resolved.desc == "tooltip" then
        local infoBtn = instance.create("TextButton", {
            Name = "DescTooltipBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(16, 16),
            Position = UDim2.new(0, textLeft, 0.5, -8),
            Parent = head,
        }) :: TextButton
        local infoIc = icons.create(if resolved.descIcon == "plus" then "plus" else "info", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(11, 11),
            Parent = infoBtn,
        })
        if infoIc then
            tb:bind(infoIc, "ImageColor3", "muted")
        end
        if window._tooltip then
            window._tooltip:Attach(infoBtn, tostring(descText), { trigger = "click" })
        end
        descOffset = 18
    end

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.nameWeight),
        TextSize = cs.resolveTextSize(resolved.labelFontSize, window:_fontSize(-1)),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft + descOffset, 0),
        Size = UDim2.new(1, -(textLeft + descOffset + 26), 1, 0),
        Parent = head,
    }) :: TextLabel
    tb:bind(label, "TextColor3", "text")

    local textBox: TextBox
    local boxFrame: Frame
    local placeholderLabel: TextLabel? = nil
    local clearBtn: TextButton? = nil
    local pwToggleBtn: TextButton? = nil
    local pwToggleIcon: ImageLabel? = nil
    local errorRow: Frame? = nil
    local errorTextLbl: TextLabel? = nil

    local function snapNumber(v: number): number
        local stepped = if step > 0 then (min + math.round((v - min) / step) * step) else v
        return math.clamp(stepped, min, max)
    end

    local fieldScaleW = if isMultiline
        then 1.0
        elseif typeof(resolved.width) == "number" then math.clamp(resolved.width, 0.25, 1.0)
        elseif resolved.width == "full" then 1.0
        elseif resolved.width == "wide" then 0.55
        else 0.35
    local fieldH = if isMultiline
        then (if resolved.multilineHeight == "tall" then 96 else 64)
        elseif resolved.height == "compact" then 26
        else 30

    local showPasswordToggle = isSensitive and (resolved.passwordToggle ~= "none" and resolved.passwordToggle ~= false)
    local showClear = (not isNumeric) and (not cs.isNone(resolved.clear))
    local passwordHidden = isSensitive
    local rawBuffer = tostring(registry:get(flag) or "")
    local syncingText = false
    local fieldHovered = false
    local fieldFocused = false
    local lastSubmitted = false

    if mode == "stepper" then
        boxFrame = instance.create("Frame", {
            Name = "Stepper",
            Size = UDim2.fromOffset(118, fieldH),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            LayoutOrder = 2,
            Parent = row,
        }) :: Frame
        instance.corner(boxFrame, cs.resolveRadius(resolved.radius, style.Radii.Input))
        tb:bind(boxFrame, "BackgroundColor3", "input")

        local minusBtn = instance.create("TextButton", {
            Name = "Minus",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(fieldH, fieldH),
            Position = UDim2.fromOffset(0, 0),
            Parent = boxFrame,
        }) :: TextButton
        instance.corner(minusBtn, 6)
        local minusIc = icons.create("minus", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            Parent = minusBtn,
        })
        if minusIc then tb:bind(minusIc, "ImageColor3", "text") end
        instance.attachHover(minusBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

        textBox = instance.create("TextBox", {
            Name = "ValueBox",
            Text = tostring(registry:get(flag)),
            Font = cs.resolveFont(resolved.fontWeight),
            TextSize = cs.resolveTextSize(resolved.fontSize, 11),
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Center,
            ClearTextOnFocus = false,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(fieldH, 0),
            Size = UDim2.new(1, -(fieldH * 2), 1, 0),
            Parent = boxFrame,
        }) :: TextBox
        tb:bind(textBox, "TextColor3", "text")

        local plusBtn = instance.create("TextButton", {
            Name = "Plus",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(fieldH, fieldH),
            Position = UDim2.new(1, -fieldH, 0, 0),
            Parent = boxFrame,
        }) :: TextButton
        instance.corner(plusBtn, 6)
        local plusIc = icons.create("plus", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            Parent = plusBtn,
        })
        if plusIc then tb:bind(plusIc, "ImageColor3", "text") end
        instance.attachHover(plusBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

        minusBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            local cur = tonumber(registry:get(flag)) or min
            registry:set(flag, snapNumber(cur - step))
        end)
        plusBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            local cur = tonumber(registry:get(flag)) or min
            registry:set(flag, snapNumber(cur + step))
        end)
    else
        boxFrame = instance.create("Frame", {
            Name = "FieldInput",
            Size = UDim2.new(fieldScaleW, 0, 0, fieldH),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            ClipsDescendants = true,
            LayoutOrder = 2,
            Parent = row,
        }) :: Frame
        instance.corner(boxFrame, cs.resolveRadius(resolved.radius, style.Radii.Input))
        instance.padding(boxFrame, if isMultiline then 6 else 0, 8, if isMultiline then 6 else 0, 8)
        if not isMultiline then
            instance.create("UISizeConstraint", {
                MinSize = Vector2.new(if mode == "number" then 96 else 140, fieldH),
                MaxSize = Vector2.new(420, fieldH),
                Parent = boxFrame,
            })
        end

        local rightAccessoryW = (if showPasswordToggle then 20 else 0) + (if showClear then 18 else 0)
        local phStr = props.Placeholder or props.placeholder or (if resolved.placeholder == "name" then titleText elseif isNumeric then "0" else "")

        textBox = instance.create("TextBox", {
            Name = "InputBox",
            Text = if passwordHidden then maskPassword(rawBuffer) else rawBuffer,
            PlaceholderText = "",
            Font = cs.resolveFont(resolved.fontWeight),
            TextSize = cs.resolveTextSize(resolved.fontSize, 11),
            TextColor3 = tb:get("text"),
            TextXAlignment = if resolved.alignment == "right" then Enum.TextXAlignment.Right elseif resolved.alignment == "center" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
            TextYAlignment = if isMultiline then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center,
            TextWrapped = isMultiline,
            MultiLine = isMultiline,
            ClearTextOnFocus = false,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -rightAccessoryW, 1, 0),
            ZIndex = 2,
            Parent = boxFrame,
        }) :: TextBox
        tb:bind(textBox, "TextColor3", "text")

        if phStr ~= "" then
            placeholderLabel = instance.create("TextLabel", {
                Name = "Placeholder",
                Text = phStr,
                Font = Enum.Font.Gotham,
                TextSize = cs.resolveTextSize(resolved.fontSize, 11),
                TextColor3 = tb:get("muted"),
                TextTransparency = 0.25,
                TextXAlignment = textBox.TextXAlignment,
                TextYAlignment = textBox.TextYAlignment,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -rightAccessoryW, 1, 0),
                Visible = (rawBuffer == ""),
                ZIndex = 1,
                Parent = boxFrame,
            }) :: TextLabel
            if resolved.placeholderStyle == "italic" then
                applyItalicFont(placeholderLabel :: TextLabel)
            end
            tb:bind(placeholderLabel :: TextLabel, "TextColor3", "muted")
        end

        if showPasswordToggle then
            pwToggleBtn = instance.create("TextButton", {
                Name = "PasswordToggle",
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(18, 18),
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                ZIndex = 3,
                Parent = boxFrame,
            }) :: TextButton
            pwToggleIcon = icons.create("eye", {
                Name = "Icon",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(12, 12),
                Parent = pwToggleBtn,
            })
            if pwToggleIcon then
                tb:bind(pwToggleIcon, "ImageColor3", "muted")
            end
        end

        if showClear then
            clearBtn = instance.create("TextButton", {
                Name = "ClearBtn",
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(16, 16),
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, if showPasswordToggle then -20 else 0, 0.5, 0),
                Visible = false,
                ZIndex = 3,
                Parent = boxFrame,
            }) :: TextButton
            local xIc = icons.create("x", {
                Name = "Icon",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(10, 10),
                Parent = clearBtn,
            })
            if xIc then
                tb:bind(xIc, "ImageColor3", "muted")
            end
        end
    end

    -- Inline validation error row (zero layout space when hidden/valid)
    if resolved.validation ~= "none" and resolved.validation ~= false then
        errorRow = instance.create("Frame", {
            Name = "ValidationError",
            Size = UDim2.new(1, 0, 0, 16),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            LayoutOrder = 3,
            Parent = row,
        }) :: Frame
        local errOffset = 0
        if resolved.errorIndicator == "icon" then
            local warnIc = icons.create("alert-circle", {
                Name = "ErrorIcon",
                Size = UDim2.fromOffset(11, 11),
                Position = UDim2.new(0, 0, 0.5, -5),
                Parent = errorRow,
            })
            if warnIc then
                tb:bind(warnIc, "ImageColor3", "text")
            end
            errOffset = 15
        end
        errorTextLbl = instance.create("TextLabel", {
            Name = "ErrorText",
            Text = "",
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(errOffset, 0),
            Size = UDim2.new(1, -errOffset, 1, 0),
            Parent = errorRow,
        }) :: TextLabel
        tb:bind(errorTextLbl :: TextLabel, "TextColor3", "muted")
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _head = head,
        _boxFrame = boxFrame,
        _textBox = textBox,
        _placeholder = placeholderLabel,
        _clearBtn = clearBtn,
        _pwToggleBtn = pwToggleBtn,
        _errorRow = errorRow,
        _errorText = errorTextLbl,
        _style = resolved,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, input)

    local function setError(msg: string?)
        if not errorRow or not errorTextLbl then return end
        if typeof(msg) == "string" and msg ~= "" then
            errorTextLbl.Text = msg
            errorRow.Visible = true
        else
            errorTextLbl.Text = ""
            errorRow.Visible = false
        end
    end
    self._setError = setError

    local function syncPlaceholderAndClear()
        local currentText = if isSensitive then rawBuffer else textBox.Text
        if placeholderLabel then
            placeholderLabel.Visible = (currentText == "")
        end
        if clearBtn then
            clearBtn.Visible = (currentText ~= "") and (resolved.clear == "always" or fieldHovered or fieldFocused)
        end
    end

    local function paintField(animated: boolean)
        if mode == "stepper" then return end
        local isLight = cs.isLightTheme(tb)
        local baseCol = cs.resolveColor(tb, resolved.fieldColor, "input", 0)
        local targetCol = baseCol
        if fieldFocused and resolved.focus == "surface" then
            targetCol = cs.resolveColor(tb, resolved.focusColor, "selected", 0.04)
        elseif fieldHovered and resolved.hover == "field" then
            targetCol = cs.shiftColor(baseCol, 0.07, isLight)
        end
        runtime.tween(boxFrame, tweenInfo, { BackgroundColor3 = targetCol }, animated and window._animations)
        syncPlaceholderAndClear()
    end

    local function setDisplayText(valStr: string)
        syncingText = true
        rawBuffer = valStr
        textBox.Text = if passwordHidden then maskPassword(valStr) else valStr
        syncingText = false
        syncPlaceholderAndClear()
    end

    local function commitValue(candidate: string)
        if isNumeric then
            local num = tonumber((candidate:gsub("%s+", "")))
            if num then
                local clamped = snapNumber(num)
                if typeof(validator) == "function" then
                    local okVal, errMsg = validator(clamped)
                    if okVal == false then
                        setError(tostring(errMsg or "Invalid value"))
                        return
                    end
                end
                setError(nil)
                if clamped == registry:get(flag) then
                    setDisplayText(tostring(clamped))
                else
                    registry:set(flag, clamped)
                end
            else
                setError("Enter a valid number")
                setDisplayText(tostring(registry:get(flag)))
            end
        else
            if typeof(validator) == "function" then
                local okVal, errMsg = validator(candidate)
                if okVal == false then
                    setError(tostring(errMsg or "Invalid input"))
                    return
                end
            end
            setError(nil)
            registry:set(flag, candidate)
        end
    end

    if isSensitive then
        textBox:GetPropertyChangedSignal("Text"):Connect(function()
            if syncingText then return end
            if not passwordHidden then
                rawBuffer = textBox.Text
                syncPlaceholderAndClear()
            else
                -- Keep real buffer in sync while displaying bullets
                local shown = textBox.Text
                local shownLen = utf8.len(shown) or #shown
                local oldLen = utf8.len(rawBuffer) or #rawBuffer
                if shownLen < oldLen then
                    rawBuffer = rawBuffer:sub(1, math.max(0, #rawBuffer - (oldLen - shownLen)))
                elseif shownLen > oldLen then
                    local added = shown:gsub("\u{2022}", "")
                    rawBuffer = rawBuffer .. added
                end
                setDisplayText(rawBuffer)
            end
        end)
    else
        textBox:GetPropertyChangedSignal("Text"):Connect(function()
            if syncingText then return end
            rawBuffer = textBox.Text
            syncPlaceholderAndClear()
        end)
    end

    if pwToggleBtn then
        pwToggleBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            passwordHidden = not passwordHidden
            if pwToggleIcon then
                local nextImg = icons.get(if passwordHidden then "eye" else "eye-off")
                if nextImg then pwToggleIcon.Image = nextImg end
            end
            setDisplayText(rawBuffer)
        end)
    end

    if clearBtn then
        clearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            setDisplayText("")
            commitValue("")
        end)
    end

    boxFrame.MouseEnter:Connect(function()
        if not instance.isInteractive(row) then return end
        fieldHovered = true
        paintField(true)
    end)
    boxFrame.MouseLeave:Connect(function()
        fieldHovered = false
        paintField(true)
    end)

    textBox.Focused:Connect(function()
        fieldFocused = true
        lastSubmitted = false
        paintField(true)
    end)

    -- Multiline Ctrl+Enter explicit submission shortcut
    if isMultiline and runtime.UserInputService then
        instance.own(row, runtime.UserInputService.InputBegan:Connect(function(inp)
            if not fieldFocused or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
            if inp.KeyCode == Enum.KeyCode.Return then
                local uis = runtime.UserInputService
                if uis:IsKeyDown(Enum.KeyCode.LeftControl) or uis:IsKeyDown(Enum.KeyCode.RightControl) then
                    lastSubmitted = true
                    commitValue(if isSensitive then rawBuffer else textBox.Text)
                    pcall(function() textBox:ReleaseFocus() end)
                end
            end
        end))
    end

    textBox.FocusLost:Connect(function(_enterPressed)
        fieldFocused = false
        paintField(true)
        if lastSubmitted then
            lastSubmitted = false
            return
        end
        commitValue(if isSensitive then rawBuffer else textBox.Text)
    end)

    instance.own(row, registry:on(flag, function(val, old, meta)
        setDisplayText(tostring(val or ""))
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    instance.own(row, tb:onChange(function()
        paintField(false)
    end))

    paintField(false)
    return self
end

function input:Set(val: any) self._window._registry:set(self._flag, val) end
function input:Get(): any return self._window._registry:get(self._flag) end
function input:SetError(msg: string?)
    if self._setError then
        self._setError(msg)
    end
end

return input
