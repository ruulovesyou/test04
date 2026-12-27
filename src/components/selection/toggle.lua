--!strict
-- src/components/selection/toggle.lua
-- SubUI V19 Toggle using shared componentRow (Name -> Favorite -> Settings -> 34x19 switch) & componentSettings popup

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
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

    local switchW = if resolved.size == "compact" then 30 elseif resolved.size == "large" then 38 else 34
    local switchH = if resolved.size == "compact" then 17 elseif resolved.size == "large" then 21 else 19
    local thumbD = if resolved.size == "compact" then 11 elseif resolved.size == "large" then 15 else 13
    local thumbPad = math.floor((switchH - thumbD) / 2)
    local tweenInfo = cs.makeTweenInfo(resolved)

    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        adaptiveField = false,
    })

    if hasStatusDot and rowMeta.addStatusDot then
        rowMeta.addStatusDot()
    end

    local hitW = math.max(38, switchW + 4)
    local hitH = math.max(24, switchH + 4)
    rowMeta.controlSlot.AutomaticSize = Enum.AutomaticSize.None
    rowMeta.controlSlot.Size = UDim2.fromOffset(hitW, hitH)

    local switchHit = instance.create("TextButton", {
        Name = "SwitchHit",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(hitW, hitH),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Parent = rowMeta.controlSlot,
    }) :: TextButton

    local switch = instance.create("Frame", {
        Name = "Switch",
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(switchW, switchH),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BorderSizePixel = 0,
        Parent = switchHit,
    }) :: Frame
    instance.corner(switch, math.ceil(switchH / 2))

    local knob = instance.create("Frame", {
        Name = "Knob",
        BackgroundColor3 = tb:get("text"),
        Size = UDim2.fromOffset(thumbD, thumbD),
        Position = UDim2.fromOffset(thumbPad, thumbPad),
        BorderSizePixel = 0,
        Parent = switch,
    }) :: Frame
    instance.corner(knob, math.ceil(thumbD / 2))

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
                    runtime.tween(descClip, tweenInfo, { Size = UDim2.new(1, 0, 0, measureDescHeight()) }, anim)
                    runtime.tween(descLabel, tweenInfo, { TextTransparency = 0 }, anim)
                else
                    runtime.tween(descClip, tweenInfo, { Size = UDim2.new(1, 0, 0, 0) }, anim)
                    runtime.tween(descLabel, tweenInfo, { TextTransparency = 1 }, anim)
                    if anim then
                        runtime._afterMotion(descClip, runtime.adaptDuration(cs.resolveDuration(resolved)), function()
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

    local function resolveSwitchPalette(val: boolean): (Color3, Color3)
        local isLight = cs.isLightTheme(tb)
        local offTrack = cs.resolveColor(tb, resolved.offTrackColor, "hover", 0.06)
        local onTrack = if resolved.contrast == "high"
            then tb:get("accent")
            else cs.resolveColor(tb, resolved.onTrackColor, "selectionChip", if isLight then 0.14 else 0.18)
        local thumbOn = cs.resolveColor(tb, resolved.thumbColor, if isLight then "main" else "text", 0)
        local thumbOff = cs.resolveColor(tb, resolved.thumbOffColor, if isLight then "main" else "text", if isLight then 0 else -0.22)
        return if val then onTrack else offTrack, if val then thumbOn else thumbOff
    end

    local category = if hasStatusDot and not props._mirror then parentGroup._tab._category else nil
    local counted = false
    local function syncCategory(active)
        if category and category._syncActiveDot and active ~= counted then
            counted = active
            category._syncActiveDot(if active then 1 else -1)
        end
    end
    if category then instance.own(rowMeta.row, function() syncCategory(false) end) end

    local function updateVisual(val: boolean, animate: boolean?)
        local anim = if animate ~= nil then (animate and window._animations) else false
        local targetX = if val then (switchW - thumbD - thumbPad) else thumbPad
        local targetBg, targetKnob = resolveSwitchPalette(val)

        runtime.tween(knob, runtime.Presets.Toggle, {
            Position = UDim2.fromOffset(targetX, thumbPad),
            BackgroundColor3 = targetKnob,
        }, anim)
        runtime.tween(switch, tweenInfo, {
            BackgroundColor3 = targetBg,
        }, anim)
        if hasStatusDot and rowMeta.setStatusActive then
            rowMeta.setStatusActive(val)
            syncCategory(val == true)
        end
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
