--!strict
-- src/components/keybind.lua
-- SubUI V19 upgraded Keybind (inline 35% control, short key names, inline recording with dots+pulse, clear button, mode dropdown)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local dropdown = require(script.Parent.dropdown)

local keybind = {}
keybind.__index = keybind

local SHORT_NAMES: { [string]: string } = {
    LeftControl = "Ctrl",
    RightControl = "Ctrl",
    LeftShift = "Shift",
    RightShift = "Shift",
    LeftAlt = "Alt",
    RightAlt = "Alt",
    LeftMeta = "Meta",
    RightMeta = "Meta",
    MouseButton1 = "M1",
    MouseButton2 = "M2",
    MouseButton3 = "M3",
    Return = "Enter",
    Backspace = "Bksp",
    Delete = "Del",
    Escape = "Esc",
    Space = "Space",
    Tab = "Tab",
    PageUp = "PgUp",
    PageDown = "PgDn",
    CapsLock = "Caps",
    Zero = "0", One = "1", Two = "2", Three = "3", Four = "4",
    Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9",
}

local MODIFIER_KEYS: { [string]: string } = {
    LeftControl = "Ctrl",
    RightControl = "Ctrl",
    LeftShift = "Shift",
    RightShift = "Shift",
    LeftAlt = "Alt",
    RightAlt = "Alt",
    LeftMeta = "Meta",
    RightMeta = "Meta",
}

local function formatShortKey(rawKey: string?, useShort: boolean): string
    if typeof(rawKey) ~= "string" or rawKey == "" then
        return "-"
    end
    if not useShort then
        return rawKey
    end
    -- Preserve already formatted combos like "Ctrl + K"
    if rawKey:find("+", 1, true) then
        local parts = {}
        for part in rawKey:gmatch("[^+]+") do
            local trimmed = part:match("^%s*(.-)%s*$") or part
            table.insert(parts, SHORT_NAMES[trimmed] or trimmed)
        end
        return table.concat(parts, " + ")
    end
    return SHORT_NAMES[rawKey] or rawKey
end

local function splitCombo(comboStr: string): ({ string }, string)
    local mods: { string } = {}
    local primary = ""
    if comboStr == "" then
        return mods, ""
    end
    local parts = {}
    for part in comboStr:gmatch("[^+]+") do
        local trimmed = part:match("^%s*(.-)%s*$") or part
        if trimmed ~= "" then
            table.insert(parts, trimmed)
        end
    end
    for i = 1, #parts do
        if i < #parts then
            table.insert(mods, parts[i])
        else
            primary = parts[i]
        end
    end
    return mods, primary
end

local function modifierHeld(uis: any, modName: string): boolean
    if not uis or typeof(uis.IsKeyDown) ~= "function" then
        return false
    end
    if modName == "Ctrl" then
        return uis:IsKeyDown(Enum.KeyCode.LeftControl) or uis:IsKeyDown(Enum.KeyCode.RightControl)
    elseif modName == "Shift" then
        return uis:IsKeyDown(Enum.KeyCode.LeftShift) or uis:IsKeyDown(Enum.KeyCode.RightShift)
    elseif modName == "Alt" then
        return uis:IsKeyDown(Enum.KeyCode.LeftAlt) or uis:IsKeyDown(Enum.KeyCode.RightAlt)
    elseif modName == "Meta" then
        return uis:IsKeyDown(Enum.KeyCode.LeftMeta) or uis:IsKeyDown(Enum.KeyCode.RightMeta)
    end
    return false
end

local function normalizeDefault(def: any, defaultMode: string): { key: string, mode: string }
    if typeof(def) == "table" and def.key ~= nil then
        return { key = tostring(def.key), mode = tostring(def.mode or defaultMode) }
    elseif typeof(def) == "string" then
        return { key = def, mode = defaultMode }
    elseif typeof(def) == "EnumItem" then
        return { key = (def :: any).Name, mode = defaultMode }
    end
    return { key = "", mode = defaultMode }
end

function keybind.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "keybind", props)

    local flag = props.Flag or props.flag or (props.Name or props.name or "Keybind")
    local titleText = props.Title or props.title or props.Name or props.name or "Keybind"
    local defaultMode = if resolved.mode == "toggle" then "Toggle" elseif resolved.mode == "hold" then "Hold" else "Press"
    local defaultKey = normalizeDefault(props.Default or props.default, defaultMode)
    local iconInput = props.Icon or props.icon
    local showLead = (not cs.isNone(resolved.leading)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local useShortNames = (resolved.keyNames ~= "full")
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        flag = flag,
        type = "key",
        default = defaultKey,
    })

    local rowPadV = if resolved.spacing == "tight" then 2 else 4
    local baseRowH = window:_rowHeight(style.Layout.CompactRowHeight)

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
            Size = UDim2.new(1, 0, 0, math.max(30, baseRowH - rowPadV * 2)),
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

    if resolved.surface == "hover" or resolved.surface == "surface" then
        instance.attachRowHover(row, tb, runtime, function() return window._animations end)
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

    local ctrlScaleW = if typeof(resolved.width) == "number"
        then math.clamp(resolved.width, 0.25, 0.65)
        elseif resolved.width == "wide" then 0.5
        else 0.35
    local ctrlH = if resolved.height == "compact" then 26 else 30

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.nameWeight),
        TextSize = cs.resolveTextSize(resolved.labelFontSize, window:_fontSize(-1)),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1 - ctrlScaleW, -(textLeft + 10), 1, 0),
        Parent = headHost,
    }) :: TextLabel
    tb:bind(label, "TextColor3", "text")

    -- Right ~35% compact cluster: [KeyDisplay | Clear (always) | Mode dropdown]
    local cluster = instance.create("Frame", {
        Name = "KeybindCluster",
        BackgroundTransparency = 1,
        Size = UDim2.new(ctrlScaleW, 0, 0, ctrlH),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Parent = headHost,
    }) :: Frame
    instance.create("UISizeConstraint", {
        MinSize = Vector2.new(124, ctrlH),
        MaxSize = Vector2.new(260, ctrlH),
        Parent = cluster,
    })

    local showClear = not cs.isNone(resolved.clear)
    local showModeMenu = (resolved.modeDisplay ~= "none" and resolved.modeDisplay ~= false)
    local modeW = if showModeMenu then 52 else 0
    local clearW = if showClear then 22 else 0
    local gap = 3
    local rightAccessoriesW = (if showClear then (clearW + gap) else 0) + (if showModeMenu then (modeW + gap) else 0)

    local initKey = registry:get(flag) or defaultKey
    local keyDisplay = instance.create("TextButton", {
        Name = "KeyButton",
        Text = formatShortKey(initKey.key, useShortNames),
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.keyWeight),
        TextSize = cs.resolveTextSize(resolved.keySize, 11),
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        Size = UDim2.new(1, -rightAccessoriesW, 1, 0),
        Position = UDim2.fromOffset(0, 0),
        Parent = cluster,
    }) :: TextButton
    instance.corner(keyDisplay, cs.resolveRadius(resolved.keyRadius, style.Radii.Input))
    instance.padding(keyDisplay, 0, 6, 0, 6)
    tb:bind(keyDisplay, "TextColor3", "text")

    local keyScale = instance.create("UIScale", {
        Name = "KeyScale",
        Scale = 1,
        Parent = keyDisplay,
    }) :: UIScale

    local recordDots = if resolved.recordIndicator == "dots"
        then cs.createAnimatedDots(keyDisplay, tb, "text", 3)
        else nil
    if recordDots then
        recordDots.frame.AnchorPoint = Vector2.new(1, 0.5)
        recordDots.frame.Position = UDim2.new(1, -2, 0.5, 0)
    end

    local clearBtn: TextButton? = nil
    if showClear then
        clearBtn = instance.create("TextButton", {
            Name = "ClearBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(clearW, ctrlH),
            Position = UDim2.new(1, -(clearW + (if showModeMenu then (modeW + gap) else 0)), 0, 0),
            Parent = cluster,
        }) :: TextButton
        instance.corner(clearBtn :: TextButton, cs.resolveRadius(resolved.keyRadius, style.Radii.Input))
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
        instance.attachHover(clearBtn :: TextButton, tb, "input", "hover", nil, runtime, function()
            return window._animations
        end)
    end

    local modeBtn: TextButton? = nil
    if showModeMenu then
        modeBtn = instance.create("TextButton", {
            Name = "ModeBtn",
            Text = tostring(initKey.mode or defaultMode),
            TextColor3 = tb:get("muted"),
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextTruncate = Enum.TextTruncate.AtEnd,
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(modeW, ctrlH),
            Position = UDim2.new(1, -modeW, 0, 0),
            Parent = cluster,
        }) :: TextButton
        instance.corner(modeBtn :: TextButton, cs.resolveRadius(resolved.keyRadius, style.Radii.Input))
        instance.padding(modeBtn :: TextButton, 0, 4, 0, 4)
        tb:bind(modeBtn :: TextButton, "TextColor3", "muted")
        instance.attachHover(modeBtn :: TextButton, tb, "input", "hover", nil, runtime, function()
            return window._animations
        end)
    end

    -- Hover-revealed description (11px dim text)
    local descClip: Frame? = nil
    local descLabel: TextLabel? = nil
    local descToken = 0
    if hasDesc then
        local descSizePx = cs.resolveTextSize(resolved.descSize, 11)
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

    local capturing = false
    local captureStartedAt = 0
    local pulseToken = 0
    local toggleState = false
    local fieldHovered = false
    local fieldFocused = false
    local captureConn: RBXScriptConnection? = nil
    local onActivated = props.OnActivated or props.onActivated

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _head = headHost,
        _keyDisplay = keyDisplay,
        _clearBtn = clearBtn,
        _modeBtn = modeBtn,
        _style = resolved,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, keybind)

    local function paintKeyField(animated: boolean)
        local isLight = cs.isLightTheme(tb)
        local baseCol = cs.resolveColor(tb, resolved.keyColor, "input", 0)
        local targetCol = baseCol
        if capturing then
            targetCol = cs.resolveColor(tb, resolved.recordColor, "selected", 0.08)
        elseif fieldFocused and resolved.focus == "surface" then
            targetCol = cs.resolveColor(tb, resolved.focusColor, "selected", 0.04)
        elseif fieldHovered and resolved.hover == "field" then
            targetCol = cs.shiftColor(baseCol, 0.08, isLight)
        end
        runtime.tween(keyDisplay, tweenInfo, {
            BackgroundColor3 = targetCol,
            BackgroundTransparency = 0,
        }, animated and window._animations)
    end

    local function syncTextFromRegistry()
        local cur = registry:get(flag) or defaultKey
        if not capturing then
            keyDisplay.Text = formatShortKey(cur.key, useShortNames)
            keyDisplay.TextXAlignment = Enum.TextXAlignment.Center
        end
        if modeBtn then
            modeBtn.Text = tostring(cur.mode or defaultMode)
        end
    end

    local function stopCapture()
        if not capturing and not captureConn then
            return
        end
        capturing = false
        pulseToken += 1
        window._capturingKey = false
        if captureConn then
            captureConn:Disconnect()
            captureConn = nil
        end
        if recordDots then
            recordDots.stop()
        end
        syncTextFromRegistry()
        paintKeyField(true)
    end

    local function startCapture()
        if capturing then
            stopCapture()
            return
        end
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then
            return
        end
        capturing = true
        captureStartedAt = os.clock()
        window._capturingKey = true
        keyDisplay.Text = "Press a key..."
        keyDisplay.TextXAlignment = if recordDots then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
        if recordDots then
            recordDots.start()
        end
        paintKeyField(true)

        if resolved.recordMotion == "pulse" then
            pulseToken += 1
            local myPulse = pulseToken
            local high = true
            local function tickPulse()
                if not capturing or pulseToken ~= myPulse or not keyDisplay.Parent then
                    return
                end
                runtime.tween(keyDisplay, runtime.makeTweenInfo(0.45, "Sine", "InOut"), {
                    BackgroundTransparency = if high then 0.2 else 0,
                }, window._animations)
                high = not high
                task.delay(0.48, tickPulse)
            end
            tickPulse()
        end

        local uis = runtime.UserInputService
        if uis then
            captureConn = uis.InputBegan:Connect(function(inp)
                if not capturing then return end
                local isMouse = (inp.UserInputType == Enum.UserInputType.MouseButton1
                    or inp.UserInputType == Enum.UserInputType.MouseButton2
                    or inp.UserInputType == Enum.UserInputType.MouseButton3)

                if inp.UserInputType == Enum.UserInputType.Keyboard then
                    if inp.KeyCode == Enum.KeyCode.Escape then
                        stopCapture()
                        return
                    end
                    local rawName = inp.KeyCode.Name
                    -- If pure modifier pressed alone, wait for another key or accept if modifiers disabled
                    local isOnlyMod = MODIFIER_KEYS[rawName] ~= nil
                    if isOnlyMod and resolved.modifiers == "enabled" then
                        return
                    end
                    local parts: { string } = {}
                    if resolved.modifiers ~= "none" and resolved.modifiers ~= false then
                        if modifierHeld(uis, "Ctrl") and not isOnlyMod then table.insert(parts, "Ctrl") end
                        if modifierHeld(uis, "Shift") and not isOnlyMod then table.insert(parts, "Shift") end
                        if modifierHeld(uis, "Alt") and not isOnlyMod then table.insert(parts, "Alt") end
                        if modifierHeld(uis, "Meta") and not isOnlyMod then table.insert(parts, "Meta") end
                    end
                    table.insert(parts, rawName)
                    local comboStr = table.concat(parts, " + ")
                    local cur = registry:get(flag) or defaultKey
                    stopCapture()
                    registry:set(flag, { key = comboStr, mode = cur.mode or defaultMode })
                elseif isMouse then
                    -- Ignore the initiating MouseButton1 click within the same frame
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 and (os.clock() - captureStartedAt) < 0.08 then
                        return
                    end
                    -- Check if click is outside keyDisplay: outside MouseButton1 cancels capture
                    local pos = inp.Position
                    local absPos = keyDisplay.AbsolutePosition
                    local absSize = keyDisplay.AbsoluteSize
                    local inside = pos and absSize.X > 0 and pos.X >= absPos.X and pos.X <= absPos.X + absSize.X
                        and pos.Y >= absPos.Y and pos.Y <= absPos.Y + absSize.Y
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 and not inside then
                        stopCapture()
                        return
                    end
                    if resolved.mouse ~= "none" and resolved.mouse ~= false then
                        local cur = registry:get(flag) or defaultKey
                        stopCapture()
                        registry:set(flag, { key = inp.UserInputType.Name, mode = cur.mode or defaultMode })
                    else
                        stopCapture()
                    end
                end
            end)
        end
    end

    instance.own(row, stopCapture)

    keyDisplay.MouseButton1Click:Connect(startCapture)
    keyDisplay.MouseEnter:Connect(function()
        if not instance.isInteractive(row) then return end
        fieldHovered = true
        paintKeyField(true)
    end)
    keyDisplay.MouseLeave:Connect(function()
        fieldHovered = false
        paintKeyField(true)
    end)

    if resolved.press == "scale" then
        cs.attachPressScale(keyDisplay, keyScale, function() return window._animations end, 0.96)
    end
    cs.attachFocusFeedback(keyDisplay, function(isFocused)
        fieldFocused = isFocused
        paintKeyField(true)
    end)

    if clearBtn then
        clearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            stopCapture()
            local cur = registry:get(flag) or defaultKey
            registry:set(flag, { key = "", mode = cur.mode or defaultMode })
        end)
    end

    if modeBtn then
        modeBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            stopCapture()
            dropdown.openSingleMenu(
                window,
                modeBtn :: TextButton,
                "Activation mode",
                "key_mode_" .. flag,
                { "Press", "Toggle", "Hold" },
                function()
                    local cur = registry:get(flag) or defaultKey
                    return tostring(cur.mode or defaultMode)
                end,
                function(opt)
                    local cur = registry:get(flag) or defaultKey
                    registry:set(flag, { key = cur.key or "", mode = opt })
                end,
                false
            )
        end)
    end

    if descClip and descLabel then
        local clipRef = descClip
        local lblRef = descLabel
        local function setDescVisible(show: boolean)
            descToken += 1
            local myTok = descToken
            local anim = window._animations
            runtime.cancelTweens(clipRef, { Size = true })
            runtime.cancelTweens(lblRef, { TextTransparency = true })
            if show then
                local availW = math.max(120, row.AbsoluteSize.X - 16)
                local b = runtime.getTextSize(tostring(descText), lblRef.TextSize, Enum.Font.Gotham, Vector2.new(availW, 1000))
                local targetH = math.max(16, math.ceil(b.Y * 1.15) + 4)
                clipRef.Visible = true
                runtime.tween(clipRef, tweenInfo, { Size = UDim2.new(1, 0, 0, targetH) }, anim)
                runtime.tween(lblRef, tweenInfo, { TextTransparency = 0 }, anim)
            else
                runtime.tween(clipRef, tweenInfo, { Size = UDim2.new(1, 0, 0, 0) }, anim)
                runtime.tween(lblRef, tweenInfo, { TextTransparency = 1 }, anim)
                if anim then
                    task.delay(cs.resolveDuration(resolved) + 0.02, function()
                        if descToken == myTok and clipRef.Parent then
                            clipRef.Visible = false
                        end
                    end)
                else
                    clipRef.Visible = false
                end
            end
        end
        row.MouseEnter:Connect(function() setDescVisible(true) end)
        row.MouseLeave:Connect(function() setDescVisible(false) end)
    end

    local function matchesBinding(keyName: string, boundKey: string): boolean
        if boundKey == "" then
            return false
        end
        local mods, primary = splitCombo(boundKey)
        local matchedPrimary = (keyName == primary) or (SHORT_NAMES[keyName] ~= nil and SHORT_NAMES[keyName] == primary)
        if not matchedPrimary then
            return false
        end
        if #mods > 0 then
            local uis = runtime.UserInputService
            for _, mod in ipairs(mods) do
                if not modifierHeld(uis, mod) then
                    return false
                end
            end
        end
        return true
    end

    -- Route keybind triggers through the single window-level InputBegan/InputEnded dispatcher
    local kbEntry = {
        onInputBegan = function(keyName: string)
            if capturing or not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            local cur = registry:get(flag)
            if cur and typeof(cur.key) == "string" and matchesBinding(keyName, cur.key) then
                if cur.mode == "Toggle" then
                    toggleState = not toggleState
                    if onActivated then pcall(onActivated, toggleState) end
                else
                    if onActivated then pcall(onActivated, true) end
                end
            end
        end,
        onInputEnded = function(keyName: string)
            if capturing then return end
            local cur = registry:get(flag)
            if cur and cur.mode == "Hold" and typeof(cur.key) == "string" then
                local _, primary = splitCombo(cur.key)
                if keyName == primary or (SHORT_NAMES[keyName] ~= nil and SHORT_NAMES[keyName] == primary) then
                    if onActivated then pcall(onActivated, false) end
                end
            end
        end,
    }
    if window._keybinds then
        table.insert(window._keybinds, kbEntry)
        instance.own(row, function()
            local idx = table.find(window._keybinds, kbEntry)
            if idx then table.remove(window._keybinds, idx) end
        end)
    end

    instance.own(row, registry:on(flag, function(val, old, meta)
        syncTextFromRegistry()
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    instance.own(row, tb:onChange(function()
        paintKeyField(false)
    end))

    instance.own(row, window._layoutSignal:Connect(function()
        local nextH = window:_rowHeight(style.Layout.CompactRowHeight)
        if hasDesc then
            headHost.Size = UDim2.new(1, 0, 0, math.max(30, nextH - rowPadV * 2))
        else
            row.Size = UDim2.new(1, 0, 0, nextH)
        end
    end))

    syncTextFromRegistry()
    paintKeyField(false)
    return self
end

function keybind:Set(val: { key: string, mode: string } | string) self._window._registry:set(self._flag, val) end
function keybind:Get(): { key: string, mode: string } return self._window._registry:get(self._flag) end

return keybind
