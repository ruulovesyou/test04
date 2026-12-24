--!strict
-- src/components/inputs/keybind.lua
-- SubUI V19 upgraded Keybind (inline 35% control, short key names, inline recording with dots+pulse, clear button, mode dropdown)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)
local dropdown = require(script.Parent.Parent.selection.dropdown)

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
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local useShortNames = (resolved.keyNames ~= "full")
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        persist = props.Persist ~= false and props.persist ~= false,
        flag = flag,
        type = "key",
        default = defaultKey,
    })

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local ctrlH = if resolved.height == "compact" then 26 else 28
    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        controlHeight = ctrlH,
        controlWidthScale = if typeof(resolved.width) == "number" then resolved.width else nil,
        controlMinWidth = 104,
        controlMaxWidth = 148,
    })
    local row = rowMeta.row
    local headHost = rowMeta.topRow

    -- Right compact cluster: [KeyDisplay | Clear (always) | Mode dropdown]
    local cluster = instance.create("Frame", {
        Name = "KeybindCluster",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, ctrlH),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Parent = rowMeta.controlSlot,
    }) :: Frame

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

    local recordDots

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
            LayoutOrder = 3,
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
        instance.setRole(row, "DescriptionClip", descClip)
        instance.setRole(row, "DescriptionText", descLabel)
        tb:bind(descLabel :: TextLabel, "TextColor3", "muted")
    end

    local capturing = false
    local pulseToken = 0
    local toggleState = false
    local fieldHovered = false
    local fieldFocused = false
    local captureConn: RBXScriptConnection? = nil
    local pulseCancel: (() -> ())? = nil
    local onActivated = props.OnActivated or props.onActivated

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = row,
        _rowMeta = rowMeta,
        _head = headHost,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _keyDisplay = keyDisplay,
        _clearBtn = clearBtn,
        _modeBtn = modeBtn,
        _style = resolved,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, keybind)

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            componentSettings.open(window, rowMeta.gearBtn :: TextButton, flag, titleText, settingsSpec, rowMeta.setSettingsActive)
        end)
    end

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

    local captureVisCleanup: (() -> ())? = nil
    local function stopCapture()
        if not capturing and not captureConn then
            return
        end
        capturing = false
        pulseToken += 1
        window._capturingKey = false
        window._cancelKeyCapture = nil
        if captureVisCleanup then
            captureVisCleanup()
            captureVisCleanup = nil
        end
        if captureConn then
            captureConn:Disconnect()
            captureConn = nil
        end
        if recordDots then
            recordDots.stop()
        end
        if pulseCancel then
            pulseCancel()
            pulseCancel = nil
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
        if window._cancelKeyCapture then window._cancelKeyCapture() end
        window._cancelKeyCapture = stopCapture
        capturing = true
        window._capturingKey = true
        captureVisCleanup = instance.watchGestureVisibility(row, stopCapture)
        keyDisplay.Text = "Press a key..."
        if not recordDots and resolved.recordIndicator == "dots" then
            recordDots = cs.createAnimatedDots(keyDisplay, tb, "text", 3)
            recordDots.frame.AnchorPoint = Vector2.new(1, 0.5)
            recordDots.frame.Position = UDim2.new(1, -2, 0.5, 0)
        end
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
                if not window._animations or not capturing or pulseToken ~= myPulse or not keyDisplay.Parent then
                    return
                end
                runtime.tween(keyDisplay, runtime.makeTweenInfo(0.45, "Sine", "InOut"), {
                    BackgroundTransparency = if high then 0.2 else 0,
                }, window._animations)
                high = not high
                pulseCancel = window._scope:delay(0.48, function()
                    pulseCancel = nil
                    tickPulse()
                end)
            end
            tickPulse()
        end

        local uis = runtime.UserInputService
        if uis then
            captureConn = uis.InputBegan:Connect(function(inp, processed)
                if not capturing then return end
                if runtime.focusedBox() then stopCapture(); return end
                local isMouse = (inp.UserInputType == Enum.UserInputType.MouseButton1
                    or inp.UserInputType == Enum.UserInputType.MouseButton2
                    or inp.UserInputType == Enum.UserInputType.MouseButton3)

                if inp.UserInputType == Enum.UserInputType.Keyboard then
                    if processed then return end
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
                    -- The field click toggles capture exactly once, on release.
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or processed then return end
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
    instance.own(row, row:GetPropertyChangedSignal("Visible"):Connect(function()
        if not row.Visible then stopCapture() end
    end))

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
                local availW = math.max(120, (row.AbsoluteSize.X / math.max(0.5, window._scale or 1)) - 16)
                local b = runtime.getTextSize(tostring(props.Description or props.description or ""), lblRef.TextSize, Enum.Font.Gotham, Vector2.new(availW, 1000))
                local targetH = math.max(16, math.ceil(b.Y * 1.15) + 4)
                clipRef.Visible = true
                runtime.tween(clipRef, tweenInfo, { Size = UDim2.new(1, 0, 0, targetH) }, anim)
                runtime.tween(lblRef, tweenInfo, { TextTransparency = 0 }, anim)
            else
                runtime.tween(clipRef, tweenInfo, { Size = UDim2.new(1, 0, 0, 0) }, anim)
                runtime.tween(lblRef, tweenInfo, { TextTransparency = 1 }, anim)
                if anim then
                    runtime._afterMotion(clipRef, runtime.adaptDuration(cs.resolveDuration(resolved)), function()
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
    local held = false
    local function releaseHold()
        if not held then return end
        held = false
        if onActivated then pcall(onActivated, false) end
    end
    instance.own(row, releaseHold)
    if runtime.UserInputService and typeof((runtime.UserInputService :: any).WindowFocusReleased) ~= "nil" then
        instance.own(row, runtime.UserInputService.WindowFocusReleased:Connect(releaseHold))
    end
    local kbEntry = {
        onInputBegan = function(keyName: string)
            if held or capturing or not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            local cur = registry:get(flag)
            if cur and typeof(cur.key) == "string" and matchesBinding(keyName, cur.key) then
                if cur.mode == "Toggle" then
                    toggleState = not toggleState
                    if onActivated then pcall(onActivated, toggleState) end
                else
                    held = cur.mode == "Hold"
                    if onActivated then pcall(onActivated, true) end
                end
            end
        end,
        onInputEnded = function(keyName: string)
            if not held then return end
            local cur = registry:get(flag)
            if cur and cur.mode == "Hold" and typeof(cur.key) == "string" then
                local mods, primary = splitCombo(cur.key)
                local released = SHORT_NAMES[keyName] or keyName
                if keyName == primary or released == primary
                    or (table.find(mods, released) and not modifierHeld(runtime.UserInputService, released)) then
                    releaseHold()
                end
            end
        end,
    }
    if window._keybinds then
        table.insert(window._keybinds, kbEntry)
        instance.own(row, function()
            kbEntry.removed = true
            local idx = table.find(window._keybinds, kbEntry)
            if idx then table.remove(window._keybinds, idx) end
        end)
    end

    instance.own(row, registry:on(flag, function(val, old, meta)
        releaseHold()
        syncTextFromRegistry()
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    instance.own(row, tb:onChange(function()
        paintKeyField(false)
    end))

    syncTextFromRegistry()
    paintKeyField(false)
    return self
end

function keybind:Set(val: { key: string, mode: string } | string, silent: boolean?) self._window:Set(self._flag, if typeof(val)=="EnumItem" then val.Name else val, silent) end
function keybind:Get(): { key: string, mode: string } return self._window._registry:get(self._flag) end

return keybind
