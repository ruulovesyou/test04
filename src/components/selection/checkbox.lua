--!strict
-- src/components/selection/checkbox.lua
-- SubUI V19 Checkbox using shared componentRow (Name -> Favorite -> Settings -> 18x18 flat monochrome box)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)

local checkbox = {}
checkbox.__index = checkbox

function checkbox.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "toggle", props)
    local tweenInfo = cs.makeTweenInfo(resolved)

    local flag = props.Flag or props.flag or (props.Name or props.name or "Checkbox")
    local titleText = props.Title or props.title or props.Name or props.name or "Checkbox"
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else false
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)

    registry:register({
        persist = props.Persist ~= false and props.persist ~= false,
        flag = flag,
        type = "check",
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
        adaptiveField = false,
    })
    rowMeta.controlSlot.Size = UDim2.fromOffset(22, 24)

    local box = instance.create("TextButton", {
        Name = "CheckBox",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("hover"),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(18, 18),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Parent = rowMeta.controlSlot,
    }) :: TextButton
    instance.corner(box, 5)

    local checkIcon = icons._render("Accessory", "check", {
        Name = "CheckMark",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12),
        ImageColor3 = tb:get("text"),
        ImageTransparency = 1,
        Parent = box,
    })

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = rowMeta.row,
        _rowMeta = rowMeta,
        _box = box,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, checkbox)

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
            componentSettings.open(window, rowMeta.gearBtn :: TextButton, flag, titleText, settingsSpec, rowMeta.setSettingsActive)
        end)
    end

    local function updateVisual(val: boolean, animate: boolean?)
        local anim = if animate ~= nil then (animate and window._animations) else false
        local isLight = cs.isLightTheme(tb)
        local offBg = cs.resolveColor(tb, nil, "hover", 0.06)
        local onBg = cs.resolveColor(tb, nil, "selectionChip", if isLight then 0.14 else 0.18)
        local markCol = cs.resolveColor(tb, nil, if isLight then "main" else "text", 0)

        runtime.tween(box, tweenInfo, { BackgroundColor3 = if val then onBg else offBg }, anim)
        if checkIcon then
            icons.setColor(checkIcon, markCol)
            runtime.tween(checkIcon, tweenInfo, { ImageTransparency = if val then 0 else 1 }, anim)
        end
    end

    box.MouseButton1Click:Connect(function()
        if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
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

function checkbox:Set(val: boolean, silent: boolean?) self._window:Set(self._flag, val, silent) end
function checkbox:Get(): boolean return self._window._registry:get(self._flag) end

return checkbox
