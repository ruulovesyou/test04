--!strict
-- src/components/inputs/input.lua
-- SubUI V19 upgraded Textbox, Number Input, and Stepper (stacked compact field, italic placeholder, hover clear, password toggle, inline validation)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local units = require(utility.units)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)

local input = {}
input.__index = input

local bullet = "\u{2022}"
-- TextBox cursor and selection are 1-based byte offsets in the masked text.
-- Convert those offsets to character counts before splicing the UTF-8 buffer.
local function editMasked(raw, shown, cursor, selection, forwardDelete)
    local n, m = utf8.len(raw), utf8.len(shown)
    if not n or not m then return raw, nil end
    local function index(pos)
        return if pos and pos >= 1 then math.clamp(math.floor((pos-1)/#bullet), 0, n) else n
    end
    local start, finish = index(cursor), index(cursor)
    if selection and selection >= 1 then
        start, finish = math.min(start,index(selection)), math.max(start,index(selection))
    elseif m < n then
        if forwardDelete then finish = math.min(n, start+n-m) else start = math.max(0, finish-(n-m)) end
    end
    local suffix = n - finish
    -- A native edit can arrive before or after the caret update. Use the
    -- unchanged bullets as boundaries when the stored selection no longer fits.
    if start+suffix > m or shown:sub(1,start*#bullet) ~= string.rep(bullet,start)
        or shown:sub(#shown-suffix*#bullet+1) ~= string.rep(bullet,suffix) then
        start = 0
        while start < math.min(n,m) and shown:sub(start*#bullet+1,(start+1)*#bullet) == bullet do start += 1 end
        suffix = 0
        while suffix < math.min(n,m)-start and shown:sub(#shown-(suffix+1)*#bullet+1,#shown-suffix*#bullet) == bullet do suffix += 1 end
    end
    local inserted = shown:sub(start*#bullet+1, #shown-suffix*#bullet)
    local left = utf8.offset(raw, start+1) or #raw+1
    local right = utf8.offset(raw, n-suffix+1) or #raw+1
    return raw:sub(1,left-1)..inserted..raw:sub(right), (m-suffix)*#bullet+1
end

local function maskPassword(str: string): string
    local len = utf8.len(str) or #str
    if len <= 0 then
        return ""
    end
    return string.rep("\u{2022}", len)
end

local function applyItalicFont(lbl: TextLabel)
    pcall(function()
        if typeof(Font) == "table" and (Font :: any).new and typeof(Enum) ~= "nil" then
            (lbl :: any).FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
        end
    end)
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
    local min = tonumber(props.Min or props.min)
    if not min or min ~= min or math.abs(min) == math.huge then min = -1e9 end
    local max = tonumber(props.Max or props.max)
    if not max or max ~= max or math.abs(max) == math.huge then max = 1e9 end
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step)
    if not step or step ~= step or math.abs(step) == math.huge then step = 1 end
    if step <= 0 then step = 0 end
    local isNumeric = (mode == "number" or mode == "stepper")
    local isMultiline = (not isNumeric) and (props.Multiline == true or props.multiline == true or props.MultiLine == true)
    local isSensitive = props.Sensitive == true or props.sensitive == true or props.Password == true or props.password == true
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default elseif isNumeric then math.clamp(0, min, max) else ""
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local validator = props.Validate or props.validate
    local explicitPersist = if props.Persist ~= nil then props.Persist elseif props.persist ~= nil then props.persist else nil
    local shouldPersist = if isSensitive then false elseif isNumeric then (explicitPersist ~= false) else (explicitPersist == true)
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        flag = flag,
        type = if isNumeric then mode else "text",
        default = defaultVal,
        min = if isNumeric then min else nil,
        max = if isNumeric then max else nil,
        step = if isNumeric then step else nil,
        persist = shouldPersist,
        sensitive = isSensitive,
    })

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local fieldScaleW = if isMultiline
        then 1.0
        elseif typeof(resolved.width) == "number" then math.clamp(resolved.width, 0.25, 1.0)
        elseif resolved.width == "full" then 1.0
        elseif resolved.width == "wide" then 0.55
        else nil
    local fieldH = if isMultiline
        then (if resolved.multilineHeight == "tall" then 96 else 64)
        elseif resolved.height == "compact" then 26
        else 30

    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        stacked = isMultiline,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        controlHeight = if isMultiline then nil else fieldH,
        controlWidthScale = fieldScaleW,
    })

    if hasDesc and resolved.desc == "tooltip" and rowMeta.addHeaderButton then
        local infoBtn = rowMeta.addHeaderButton(if resolved.descIcon == "plus" then "plus" else "info", "DescTooltipBtn", function() end)
        if window._tooltip then
            window._tooltip:Attach(infoBtn, tostring(descText), { trigger = "click" })
        end
    end

    local row = rowMeta.row
    local head = rowMeta.topRow

    local textBox: TextBox
    local boxFrame: Frame
    local placeholderLabel: TextLabel? = nil
    local clearBtn: TextButton? = nil
    local pwToggleBtn: TextButton? = nil
    local pwToggleIcon: GuiObject? = nil
    local errorRow: Frame? = nil
    local errorTextLbl: TextLabel? = nil

    local function snapNumber(v: number): number
        local stepped = if step > 0 then (min + math.round((v - min) / step) * step) else v
        return math.clamp(stepped, min, max)
    end

    local showPasswordToggle = isSensitive and (resolved.passwordToggle ~= "none" and resolved.passwordToggle ~= false)
    local showClear = (not isNumeric) and (not cs.isNone(resolved.clear))
    local passwordHidden = isSensitive
    local rawBuffer = tostring(registry:get(flag) or "")
    local syncingText = false
    local fieldHovered = false
    local fieldFocused = false
    local lastSubmitted = false
    local commitNumber: (number, boolean) -> ()

    if mode == "stepper" then
        boxFrame = instance.create("Frame", {
            Name = "Stepper",
            Size = UDim2.new(1, 0, 0, fieldH),
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            Parent = rowMeta.controlSlot,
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
        local minusIc = icons._render("Inline", "minus", {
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
        local plusIc = icons._render("Inline", "plus", {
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
            commitNumber(cur - step, true)
        end)
        plusBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            local cur = tonumber(registry:get(flag)) or min
            commitNumber(cur + step, true)
        end)
    else
        boxFrame = instance.create("Frame", {
            Name = "FieldInput",
            Size = UDim2.new(1, 0, 0, fieldH),
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = rowMeta.controlSlot,
        }) :: Frame
        instance.corner(boxFrame, cs.resolveRadius(resolved.radius, style.Radii.Input))
        instance.padding(boxFrame, if isMultiline then 6 else 0, 8, if isMultiline then 6 else 0, 8)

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
            pwToggleIcon = icons._render("Inline", "eye", {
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
            local xIc = icons._render("Accessory", "x", {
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
    if props._api or (resolved.validation ~= "none" and resolved.validation ~= false) then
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
            local warnIc = icons._render("Inline", "alert-circle", {
                Name = "ErrorIcon",
                Size = UDim2.fromOffset(11, 11),
                Position = UDim2.new(0, 0, 0.5, -5),
                Parent = errorRow,
            })
            if warnIc then
                tb:bind(warnIc, "ImageColor3", "statusError")
            end
            errOffset = 15
        end
        errorTextLbl = instance.create("TextLabel", {
            Name = "ErrorText",
            Text = "",
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = tb:get("statusError"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(errOffset, 0),
            Size = UDim2.new(1, -errOffset, 1, 0),
            Parent = errorRow,
        }) :: TextLabel
        tb:bind(errorTextLbl :: TextLabel, "TextColor3", "statusError")
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = row,
        _rowMeta = rowMeta,
        _head = head,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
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

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            componentSettings.open(window, rowMeta.gearBtn :: TextButton, flag, titleText, settingsSpec, rowMeta.setSettingsActive)
        end)
    end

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

    local unitDefs = props.Units or props.units
    local defaultUnit = props.DefaultUnit or props.defaultUnit
    local scrubbable = isNumeric and (props.Scrubbable == true or props.scrubbable == true)
    local scrubSensitivity = tonumber(props.ScrubSensitivity or props.scrubSensitivity) or 1
    local scrubPrecision = tonumber(props.ScrubPrecision or props.scrubPrecision) or (if typeof(step) == "number" and step > 0 then step else 1)

    commitNumber = function(num, submit)
        local clamped = snapNumber(num)
        if typeof(validator) == "function" then
            local called, okVal, errMsg = pcall(validator, clamped)
            if not called then setError("Validation failed") return end
            if okVal == false then
                setError(tostring(errMsg or "Invalid value"))
                return
            end
        end
        setError(nil)
        local disp = if typeof(unitDefs) == "table" and #unitDefs > 0
            then units.format(clamped, unitDefs, defaultUnit)
            else tostring(clamped)
        if clamped == registry:get(flag) then
            setDisplayText(disp)
        else
            registry:set(flag, clamped)
        end

        if submit and props._api then props._api.emit("Submitted","User",clamped) end
    end

    local function commitValue(candidate: string)
        if isNumeric then
            local num: number? = nil
            if typeof(unitDefs) == "table" and #unitDefs > 0 then
                local okU, parsed, errU = units.parse(candidate, unitDefs)
                if okU and parsed ~= nil then
                    num = parsed
                else
                    setError(tostring(errU or "Invalid unit"))
                    local cur = registry:get(flag)
                    setDisplayText(if typeof(cur) == "number" then units.format(cur, unitDefs, defaultUnit) else tostring(cur))
                    return
                end
            else
                num = tonumber((candidate:gsub("%s+", "")))
            end
            if num and num == num and num ~= math.huge and num ~= -math.huge then
                commitNumber(num, true)
            else
                setError("Enter a valid number")
                setDisplayText(tostring(registry:get(flag)))
            end
        else
            if typeof(validator) == "function" then
                local called, okVal, errMsg = pcall(validator, candidate)
                if not called then setError("Validation failed") return end
                if okVal == false then
                    setError(tostring(errMsg or "Invalid input"))
                    return
                end
            end
            setError(nil)
            registry:set(flag, candidate)
            if props._api then props._api.emit("Submitted","User",candidate) end
        end
    end

    if isSensitive then
        local cursor, selection, forwardDelete = -1, -1, false
        local function rememberSelection()
            if not syncingText and passwordHidden and textBox.Text == maskPassword(rawBuffer) then
                cursor, selection = textBox.CursorPosition, textBox.SelectionStart
            end
        end
        textBox:GetPropertyChangedSignal("CursorPosition"):Connect(rememberSelection)
        textBox:GetPropertyChangedSignal("SelectionStart"):Connect(rememberSelection)
        textBox.InputBegan:Connect(function(key)
            forwardDelete = key.KeyCode == Enum.KeyCode.Delete
        end)
        textBox:GetPropertyChangedSignal("Text"):Connect(function()
            if syncingText then return end
            if not passwordHidden then
                rawBuffer = textBox.Text
                syncPlaceholderAndClear()
            else
                local nextRaw, nextCursor = editMasked(rawBuffer, textBox.Text, cursor, selection, forwardDelete)
                forwardDelete = false
                setDisplayText(nextRaw)
                if nextCursor and fieldFocused then
                    textBox.SelectionStart = -1
                    textBox.CursorPosition = nextCursor
                    rememberSelection()
                end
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
                icons.setIcon(pwToggleIcon, if passwordHidden then "eye" else "eye-off")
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

    if scrubbable and runtime.UserInputService then
        local uis = runtime.UserInputService
        local scrubbing = false
        local pointer: InputObject? = nil
        local scrubMoved = false
        local scrubStartX = 0
        local scrubStartVal = 0
        local throttledScrub, scrubCtrl = runtime.frameThrottle(function(dx: number)
            local nextVal = snapNumber(scrubStartVal + (dx * 0.25 * scrubSensitivity * scrubPrecision))
            commitNumber(nextVal, false)
        end, { flushOnCancel = false })
        instance.own(row, scrubCtrl.cancel)

        local scrubConns: { RBXScriptConnection } = {}
        local function disconnectScrub()
            for _, c in ipairs(scrubConns) do c:Disconnect() end
            table.clear(scrubConns)
        end
        instance.own(row, function()
            scrubbing = false
            pointer = nil
            disconnectScrub()
            scrubCtrl.cancel()
        end)
        instance.own(row, row:GetPropertyChangedSignal("Visible"):Connect(function()
            if not row.Visible then
                scrubbing = false
                pointer = nil
                disconnectScrub()
                scrubCtrl.cancel()
            end
        end))

        boxFrame.InputBegan:Connect(function(inp)
            if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch)
                and not scrubbing and instance.isInteractive(row) and window._popover:CanInteract(row) then
                pointer = inp
                scrubbing = true
                scrubMoved = false
                scrubStartX = inp.Position.X
                scrubStartVal = tonumber(registry:get(flag)) or 0
                disconnectScrub()
                table.insert(scrubConns, uis.InputChanged:Connect(function(chg)
                    if not scrubbing then return end
                    if chg == pointer or (pointer and pointer.UserInputType == Enum.UserInputType.MouseButton1 and chg.UserInputType == Enum.UserInputType.MouseMovement) then
                        local dx = chg.Position.X - scrubStartX
                        if not scrubMoved and math.abs(dx) > 4 then
                            scrubMoved = true
                        end
                        if scrubMoved then
                            throttledScrub(dx)
                        end
                    end
                end))
                table.insert(scrubConns, uis.InputEnded:Connect(function(ended)
                    if not scrubbing then return end
                    if ended == pointer then
                        pointer = nil
                        scrubbing = false
                        disconnectScrub()
                        if scrubMoved then
                            scrubCtrl.flush()
                        end
                    end
                end))
                local function abortScrub()
                if not scrubbing then return end
                scrubbing, scrubMoved, pointer = false, false, nil
                disconnectScrub()
                scrubCtrl.cancel()
                registry:set(flag, scrubStartVal)
            end
            local scrubVisCleanup = instance.watchGestureVisibility(row, abortScrub)
            table.insert(scrubConns, { Disconnect = scrubVisCleanup } :: any)
            if uis.WindowFocusReleased then
                table.insert(scrubConns, uis.WindowFocusReleased:Connect(abortScrub))
            end
            table.insert(scrubConns, uis.InputBegan:Connect(function(keyInp)
                if keyInp.KeyCode == Enum.KeyCode.Escape and (not runtime.focusedBox() or runtime.focusedBox() == textBox) then
                    abortScrub()
                end
            end))
            end
        end)
    end

    -- Only the focused multiline editor needs the global Ctrl+Enter shortcut.
    local shortcut: RBXScriptConnection? = nil
    local function stopShortcut()
        if shortcut then shortcut:Disconnect(); shortcut = nil end
    end
    if isMultiline then instance.own(row, stopShortcut) end
    textBox.Focused:Connect(function()
        fieldFocused = true
        lastSubmitted = false
        paintField(true)
        if not isMultiline or not runtime.UserInputService or shortcut then return end
        shortcut = runtime.UserInputService.InputBegan:Connect(function(inp)
            if not fieldFocused or runtime.focusedBox() ~= textBox or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
            if inp.KeyCode == Enum.KeyCode.Return then
                local uis = runtime.UserInputService
                if uis:IsKeyDown(Enum.KeyCode.LeftControl) or uis:IsKeyDown(Enum.KeyCode.RightControl) then
                    lastSubmitted = true
                    commitValue(if isSensitive then rawBuffer else textBox.Text)
                    pcall(function() textBox:ReleaseFocus() end)
                end
            end
        end)
    end)

    textBox.FocusLost:Connect(function(_enterPressed)
        stopShortcut()
        fieldFocused = false
        paintField(true)
        if lastSubmitted then
            lastSubmitted = false
            return
        end
        commitValue(if isSensitive then rawBuffer else textBox.Text)
    end)

    instance.own(row, registry:on(flag, function(val, old, meta)
        setDisplayText(if typeof(val) == "number" and typeof(unitDefs) == "table" then units.format(val, unitDefs, defaultUnit) else tostring(val or ""))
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

function input:Set(val: any, silent: boolean?) self._window:Set(self._flag, val, silent) end
function input:Get(): any return self._window._registry:get(self._flag) end
function input:SetError(msg: string?)
    if self._setError then
        self._setError(msg)
    end
end

return input
