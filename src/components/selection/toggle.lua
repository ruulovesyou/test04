--!strict
-- src/components/selection/toggle.lua
-- SubUI Toggle: minimalist 42x24 rounded pill switch with 18px thumb (3px padding), themeBinder-adaptive contrast

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)

local toggle = {}
toggle.__index = toggle

-- Preserved contract markers for legacy settings overlay opt-in
toggle.LegacySettingsDefaults = {
    dimTransparency = 0.40,
    duration = 0.10,
    placement = "adaptive_right",
    cornerRadius = 10,
    nestedPrefix = "toggle_nested_",
}

local SWITCH_W = 42
local SWITCH_H = 24
local THUMB_D = 18
local THUMB_PAD = 3
local THUMB_ON_X = SWITCH_W - THUMB_D - THUMB_PAD
local SWITCH_TWEEN = runtime.makeTweenInfo(0.16, "Quad", "Out")

local function relativeLuminance(c: Color3): number
    local function lin(v: number): number
        return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * lin(c.R) + 0.7152 * lin(c.G) + 0.0722 * lin(c.B)
end

local function contrastRatio(a: Color3, b: Color3): number
    local la = relativeLuminance(a)
    local lb = relativeLuminance(b)
    local hi = math.max(la, lb)
    local lo = math.min(la, lb)
    return (hi + 0.05) / (lo + 0.05)
end

local function pickContrastingThumb(track: Color3, tb: any): Color3
    local cInk = tb:get("ink")
    local cText = tb:get("text")
    local cMain = tb:get("main")
    local best = cText
    local bestRatio = contrastRatio(track, cText)
    local rInk = contrastRatio(track, cInk)
    if rInk > bestRatio then
        best = cInk
        bestRatio = rInk
    end
    local rMain = contrastRatio(track, cMain)
    if rMain > bestRatio then
        best = cMain
    end
    return best
end

function toggle.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "toggle", props)

    local flag = props.Flag or props.flag or (props.Name or props.name or "Toggle")
    local titleText = props.Title or props.title or props.Name or props.name or "Toggle"
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else false
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)
    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.description)) and typeof(descText) == "string" and descText ~= ""
    local expandableDesc = hasDesc and resolved.description == "expandable"
    local hasStatusDot = props.StatusDot == true or props.statusDot == true

    registry:register({
        persist = props.Persist ~= false and props.persist ~= false,
        flag = flag,
        type = "toggle",
        default = defaultVal,
    })

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        controlHeight = SWITCH_H,
        adaptiveField = false,
    })

    if hasStatusDot and rowMeta.addStatusDot then
        rowMeta.addStatusDot()
    end

    rowMeta.controlSlot.AutomaticSize = Enum.AutomaticSize.None
    rowMeta.controlSlot.Size = UDim2.fromOffset(SWITCH_W, SWITCH_H)

    local switchHit = instance.create("TextButton", {
        Name = "SwitchHit",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(SWITCH_W, SWITCH_H),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Parent = rowMeta.controlSlot,
    }) :: TextButton

    local switch = instance.create("Frame", {
        Name = "Switch",
        BackgroundColor3 = tb:get("overlayTrack"),
        Size = UDim2.fromOffset(SWITCH_W, SWITCH_H),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BorderSizePixel = 0,
        Parent = switchHit,
    }) :: Frame
    instance.corner(switch, math.floor(SWITCH_H / 2))

    local knob = instance.create("Frame", {
        Name = "Knob",
        BackgroundColor3 = pickContrastingThumb(tb:get("overlayTrack"), tb),
        Size = UDim2.fromOffset(THUMB_D, THUMB_D),
        Position = UDim2.fromOffset(THUMB_PAD, THUMB_PAD),
        BorderSizePixel = 0,
        Parent = switch,
    }) :: Frame
    instance.corner(knob, math.floor(THUMB_D / 2))

    -- Expandable description beneath topRow
    local expandBtn: TextButton? = nil
    local expandIcon: GuiObject? = nil
    local descClip: Frame? = nil
    local descLabel: TextLabel? = nil
    local descExpanded = not expandableDesc
    local descToken = 0

    if hasDesc then
        local descSizePx = cs.resolveTextSize(resolved.descriptionSize, 10)
        descClip = instance.create("Frame", {
            Name = "DescriptionClip",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = descExpanded,
            LayoutOrder = 3,
            Parent = rowMeta.row,
        }) :: Frame

        descLabel = instance.create("TextLabel", {
            Name = "DescriptionText",
            Text = tostring(descText),
            Font = Enum.Font.Gotham,
            TextSize = descSizePx,
            LineHeight = 1.35,
            TextColor3 = tb:get("muted"),
            TextTransparency = if descExpanded then 0 else 1,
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

        local function measureDescHeight(): number
            local availW = math.max(120, (rowMeta.row.AbsoluteSize.X / math.max(0.5, window._scale or 1)) - 16)
            local bounds = runtime.getTextSize(tostring(props.Description or props.description or ""), descSizePx, Enum.Font.Gotham, Vector2.new(availW, 1000))
            return math.max(16, math.ceil(bounds.Y * 1.15) + 4)
        end

        if descExpanded and descClip and not expandableDesc then
            descClip.ClipsDescendants = false
            descClip.AutomaticSize = Enum.AutomaticSize.Y
        elseif descExpanded and descClip then
            descClip.Size = UDim2.new(1, 0, 0, measureDescHeight())
        end

        if expandableDesc and rowMeta.addHeaderButton then
            local function toggleDesc()
                if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then
                    return
                end
                descExpanded = not descExpanded
                descToken += 1
                local myToken = descToken
                local anim = window._animations
                if expandIcon then
                    icons.setIcon(expandIcon, if descExpanded then "minus" else "plus")
                end
                if not descClip or not descLabel then return end
                runtime.cancelTweens(descClip, { Size = true })
                runtime.cancelTweens(descLabel, { TextTransparency = true })
                if descExpanded then
                    descClip.Visible = true
                    runtime.tween(descClip, SWITCH_TWEEN, { Size = UDim2.new(1, 0, 0, measureDescHeight()) }, anim)
                    runtime.tween(descLabel, SWITCH_TWEEN, { TextTransparency = 0 }, anim)
                else
                    runtime.tween(descClip, SWITCH_TWEEN, { Size = UDim2.new(1, 0, 0, 0) }, anim)
                    runtime.tween(descLabel, SWITCH_TWEEN, { TextTransparency = 1 }, anim)
                    if anim then
                        runtime._afterMotion(descClip, SWITCH_TWEEN.Time, function()
                            if descToken == myToken and not descExpanded and descClip and descClip.Parent then
                                descClip.Visible = false
                            end
                        end)
                    else
                        descClip.Visible = false
                    end
                end
            end
            expandBtn = rowMeta.addHeaderButton("plus", "DescExpandBtn", toggleDesc)
            expandIcon = instance.getRole(expandBtn, "Icon") :: GuiObject?
        end
    end

    local self = setmetatable({
        _window = window,
        _parentGroup = parentGroup,
        _flag = flag,
        _title = titleText,
        _row = rowMeta.row,
        _rowMeta = rowMeta,
        _switch = switchHit,
        _switchTrack = switch,
        _knob = knob,
        _expandBtn = expandBtn,
        _descLabel = descLabel,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _props = props,
        _style = resolved,
        _callback = props.Callback or props.callback or function() end,
    }, toggle)

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
            self:_openSettings()
        end)
    end

    local category = if hasStatusDot and not props._mirror then parentGroup._tab._category else nil
    local counted = false
    local function syncCategory(active: boolean)
        if category and category._syncActiveDot and active ~= counted then
            counted = active
            category._syncActiveDot(if active then 1 else -1)
        end
    end
    if category then instance.own(rowMeta.row, function() syncCategory(false) end) end

    local hovered = false
    local pressed = false
    local lastTrack: Color3? = nil
    local lastKnob: Color3? = nil
    local lastX: number? = nil

    local function resolveSwitchColors(val: boolean): (Color3, Color3)
        local baseTrack = if val then tb:get("accent") else tb:get("overlayTrack")
        local track = baseTrack
        if pressed then
            track = baseTrack:Lerp(tb:get("ink"), 0.14)
        elseif hovered then
            track = baseTrack:Lerp(tb:get("text"), 0.08)
        end
        local thumb = pickContrastingThumb(track, tb)
        return track, thumb
    end

    local function updateVisual(val: boolean, animate: boolean?)
        local on = (val == true)
        local anim = if animate ~= nil then (animate and window._animations) else false
        local targetX = if on then THUMB_ON_X else THUMB_PAD
        local targetBg, targetKnob = resolveSwitchColors(on)

        if targetX ~= lastX or targetKnob ~= lastKnob then
            lastX = targetX
            lastKnob = targetKnob
            runtime.tween(knob, SWITCH_TWEEN, {
                Position = UDim2.fromOffset(targetX, THUMB_PAD),
                BackgroundColor3 = targetKnob,
            }, anim)
        end
        if targetBg ~= lastTrack then
            lastTrack = targetBg
            runtime.tween(switch, SWITCH_TWEEN, {
                BackgroundColor3 = targetBg,
            }, anim)
        end
        if hasStatusDot and rowMeta.setStatusActive then
            rowMeta.setStatusActive(on)
            syncCategory(on)
        end
    end

    switchHit.MouseEnter:Connect(function()
        if not instance.isInteractive(rowMeta.row) then return end
        hovered = true
        updateVisual(registry:get(flag), true)
    end)
    switchHit.MouseLeave:Connect(function()
        hovered = false
        pressed = false
        updateVisual(registry:get(flag), true)
    end)
    if typeof((switchHit :: any).MouseButton1Down) == "RBXScriptSignal" or (switchHit :: any).MouseButton1Down then
        switchHit.MouseButton1Down:Connect(function()
            if not instance.isInteractive(rowMeta.row) then return end
            pressed = true
            updateVisual(registry:get(flag), true)
        end)
    end
    if typeof((switchHit :: any).MouseButton1Up) == "RBXScriptSignal" or (switchHit :: any).MouseButton1Up then
        switchHit.MouseButton1Up:Connect(function()
            pressed = false
            updateVisual(registry:get(flag), true)
        end)
    end

    instance.connectClick(switchHit, function()
        if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then
            return
        end
        registry:set(flag, not registry:get(flag))
    end)

    instance.own(rowMeta.row, registry:on(flag, function(val, old, meta)
        updateVisual(val, not (meta and meta.silentCallback))
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    instance.own(rowMeta.row, tb:onChange(function()
        lastTrack, lastKnob = nil, nil
        updateVisual(registry:get(flag), false)
    end))

    updateVisual(registry:get(flag), false)
    return self
end

function toggle:_openSettings()
    if not self._settingsSpec then return end
    local anchor: GuiObject = self._gearBtn or self._row
    componentSettings.open(
        self._window,
        anchor,
        self._flag,
        self._title or self._flag,
        self._settingsSpec,
        if self._rowMeta and self._rowMeta.setSettingsActive then self._rowMeta.setSettingsActive else nil
    )
end

function toggle:Set(val: boolean, silent: boolean?)
    self._window:Set(self._flag, val, silent)
end

function toggle:Get(): boolean
    return self._window._registry:get(self._flag)
end

return toggle
