--!strict
-- src/components/inputs/keybind.lua
-- SubUI Keybind: single seamless 30px rounded pill (8px radius), centered key + right mode dropdown with Clear Binding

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

local PILL_HEIGHT = style.Layout.KeybindHeight
local PILL_RADIUS = style.Radii.Keybind
local MODE_WIDTH = style.Layout.KeybindModeWidth
local CLEAR_OPTION = "Clear Binding"
local MODE_OPTIONS = { "Press", "Toggle", "Hold", CLEAR_OPTION }
local STATE_TWEEN = runtime.Presets.Button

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
    local primary = ""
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
    local showModeMenu = (resolved.modeDisplay ~= "none" and resolved.modeDisplay ~= false)

    registry:register({
        persist = props.Persist ~= false and props.persist ~= false,
        flag = flag,
        type = "key",
        default = defaultKey,
    })

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        controlHeight = PILL_HEIGHT,
        controlWidthScale = if typeof(resolved.width) == "number" then resolved.width else nil,
        controlMinWidth = if showModeMenu then 116 else 68,
        controlMaxWidth = 160,
    })
    local row = rowMeta.row
    local headHost = rowMeta.topRow

    -- Single seamless rounded pill housing both independent click zones
    local pill = instance.create("Frame", {
        Name = "KeybindCluster",
        BackgroundColor3 = tb:get("input"),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Size = UDim2.new(1, 0, 0, PILL_HEIGHT),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Parent = rowMeta.controlSlot,
    }) :: Frame
    instance.corner(pill, PILL_RADIUS)
    tb:bind(pill, "BackgroundColor3", "input")

    local initKey = registry:get(flag) or defaultKey
    local modeZoneW = if showModeMenu then MODE_WIDTH else 0

    local keyDisplay = instance.create("TextButton", {
        Name = "KeyButton",
        Text = formatShortKey(initKey.key, useShortNames),
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.keyWeight),
        TextSize = cs.resolveTextSize(resolved.keySize, 12),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -modeZoneW, 1, 0),
        Position = UDim2.fromOffset(0, 0),
        Parent = pill,
    }) :: TextButton
    instance.padding(keyDisplay, 0, 6, 0, 10)
    tb:bind(keyDisplay, "TextColor3", "text")

    local modeBtn: TextButton? = nil
    local modeLabel: TextLabel? = nil
    local modeChevron: GuiObject? = nil
    if showModeMenu then
        modeBtn = instance.create("TextButton", {
            Name = "ModeBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(modeZoneW, PILL_HEIGHT),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Parent = pill,
        }) :: TextButton
        instance.padding(modeBtn :: TextButton, 0, 10, 0, 4)

        modeLabel = instance.create("TextLabel", {
            Name = "ModeLabel",
            Text = tostring(initKey.mode or defaultMode),
            TextColor3 = tb:get("muted"),
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextYAlignment = Enum.TextYAlignment.Center,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -15, 1, 0),
            Position = UDim2.fromOffset(0, 0),
            Parent = modeBtn,
        }) :: TextLabel
        tb:bind(modeLabel :: TextLabel, "TextColor3", "muted")

        modeChevron = icons._render("Accessory", "chevron-down", {
            Name = "Chevron",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(11, 11),
            ImageColor3 = tb:get("muted"),
            Parent = modeBtn,
        })
        if modeChevron then
            tb:bind(modeChevron, "ImageColor3", "muted")
        end
    end

    -- Centered recording state text (replaces all pill content; no dots, ellipsis, or pulsing)
    local recordLabel = instance.create("TextLabel", {
        Name = "RecordLabel",
        Text = "Press a key",
        TextColor3 = tb:get("accent"),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromOffset(0, 0),
        Visible = false,
        Parent = pill,
    }) :: TextLabel
    tb:bind(recordLabel, "TextColor3", "accent")

    -- Hover-revealed description beneath row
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
    local toggleState = false
    local keyHovered = false
    local modeHovered = false
    local pressed = false
    local captureConn: RBXScriptConnection? = nil
    local captureVisCleanup: (() -> ())? = nil
    local onActivated = props.OnActivated or props.onActivated
    local lastBg: Color3? = nil
    local lastKeyCol: Color3? = nil
    local lastModeCol: Color3? = nil

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = row,
        _rowMeta = rowMeta,
        _head = headHost,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _pill = pill,
        _keyDisplay = keyDisplay,
        _clearBtn = nil,
        _modeBtn = modeBtn,
        _modeLabel = modeLabel,
        _recordLabel = recordLabel,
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

    local function paintPill(animated: boolean)
        local baseBg = tb:get("input")
        local hoverBg = tb:get("hover")
        local accentCol = tb:get("accent")
        local textCol = tb:get("text")
        local mutedCol = tb:get("muted")
        local targetBg: Color3
        if capturing then
            targetBg = baseBg:Lerp(accentCol, 0.14)
        elseif pressed then
            targetBg = hoverBg:Lerp(accentCol, 0.10)
        elseif keyHovered or modeHovered then
            targetBg = baseBg:Lerp(hoverBg, 0.72)
        else
            targetBg = baseBg
        end
        local targetKeyCol = textCol
        local targetModeCol = if modeHovered then textCol else mutedCol

        local anim = animated and window._animations
        if targetBg ~= lastBg then
            lastBg = targetBg
            runtime.tween(pill, STATE_TWEEN, { BackgroundColor3 = targetBg }, anim)
        end
        if targetKeyCol ~= lastKeyCol then
            lastKeyCol = targetKeyCol
            runtime.tween(keyDisplay, STATE_TWEEN, { TextColor3 = targetKeyCol }, anim)
        end
        if modeLabel and targetModeCol ~= lastModeCol then
            lastModeCol = targetModeCol
            runtime.tween(modeLabel, STATE_TWEEN, { TextColor3 = targetModeCol }, anim)
            if modeChevron then
                runtime.tween(modeChevron, STATE_TWEEN, { ImageColor3 = targetModeCol }, anim)
            end
        end
    end

    local function setRecordingVisual(active: boolean)
        keyDisplay.Visible = not active
        if modeBtn then modeBtn.Visible = not active end
        recordLabel.Visible = active
        if active then
            recordLabel.Text = "Press a key"
            recordLabel.TextColor3 = tb:get("accent")
        end
    end

    local function syncTextFromRegistry()
        local cur = registry:get(flag) or defaultKey
        keyDisplay.Text = formatShortKey(cur.key, useShortNames)
        if modeLabel then
            modeLabel.Text = tostring(cur.mode or defaultMode)
        end
    end

    local function stopCapture()
        if not capturing and not captureConn then
            return
        end
        capturing = false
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
        setRecordingVisual(false)
        syncTextFromRegistry()
        paintPill(true)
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
        setRecordingVisual(true)
        paintPill(true)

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
                    local pos = inp.Position
                    local absPos = pill.AbsolutePosition
                    local absSize = pill.AbsoluteSize
                    local inside = pos and absSize.X > 0 and pos.X >= absPos.X and pos.X <= absPos.X + absSize.X
                        and pos.Y >= absPos.Y and pos.Y <= absPos.Y + absSize.Y
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 and not inside then
                        stopCapture()
                        return
                    end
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
        keyHovered = true
        paintPill(true)
    end)
    keyDisplay.MouseLeave:Connect(function()
        keyHovered = false
        pressed = false
        paintPill(true)
    end)
    if (keyDisplay :: any).MouseButton1Down then
        keyDisplay.MouseButton1Down:Connect(function()
            if not instance.isInteractive(row) then return end
            pressed = true
            paintPill(true)
        end)
    end
    if (keyDisplay :: any).MouseButton1Up then
        keyDisplay.MouseButton1Up:Connect(function()
            pressed = false
            paintPill(true)
        end)
    end

    if modeBtn then
        local mb = modeBtn :: TextButton
        mb.MouseEnter:Connect(function()
            if not instance.isInteractive(row) then return end
            modeHovered = true
            paintPill(true)
        end)
        mb.MouseLeave:Connect(function()
            modeHovered = false
            pressed = false
            paintPill(true)
        end)
        if (mb :: any).MouseButton1Down then
            mb.MouseButton1Down:Connect(function()
                if not instance.isInteractive(row) then return end
                pressed = true
                paintPill(true)
            end)
        end
        if (mb :: any).MouseButton1Up then
            mb.MouseButton1Up:Connect(function()
                pressed = false
                paintPill(true)
            end)
        end
        mb.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            stopCapture()
            dropdown.openSingleMenu(
                window,
                mb,
                "Activation mode",
                "key_mode_" .. flag,
                MODE_OPTIONS,
                function()
                    local cur = registry:get(flag) or defaultKey
                    return tostring(cur.mode or defaultMode)
                end,
                function(opt)
                    local cur = registry:get(flag) or defaultKey
                    if opt == CLEAR_OPTION then
                        registry:set(flag, { key = "", mode = cur.mode or defaultMode })
                    else
                        registry:set(flag, { key = cur.key or "", mode = opt })
                    end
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
                runtime.tween(clipRef, STATE_TWEEN, { Size = UDim2.new(1, 0, 0, targetH) }, anim)
                runtime.tween(lblRef, STATE_TWEEN, { TextTransparency = 0 }, anim)
            else
                runtime.tween(clipRef, STATE_TWEEN, { Size = UDim2.new(1, 0, 0, 0) }, anim)
                runtime.tween(lblRef, STATE_TWEEN, { TextTransparency = 1 }, anim)
                if anim then
                    runtime._afterMotion(clipRef, STATE_TWEEN.Time, function()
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
        lastBg, lastKeyCol, lastModeCol = nil, nil, nil
        if capturing then
            recordLabel.TextColor3 = tb:get("accent")
        end
        paintPill(false)
    end))

    syncTextFromRegistry()
    paintPill(false)
    return self
end

function keybind:Set(val: { key: string, mode: string } | string, silent: boolean?)
    self._window:Set(self._flag, if typeof(val) == "EnumItem" then val.Name else val, silent)
end

function keybind:Get(): { key: string, mode: string }
    return self._window._registry:get(self._flag)
end

return keybind
