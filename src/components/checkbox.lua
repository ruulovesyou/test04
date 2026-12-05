--!strict
-- src/components/checkbox.lua
-- SubUI V19 flat monochrome checkbox (borderless 18x18 soft-corner box, subtle tonal state, 240ms Expo Out)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)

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
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else false
    local iconInput = props.Icon or props.icon
    local showLead = (not cs.isNone(resolved.leadingIcon)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "check",
        default = defaultVal,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight)),
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, style.Radii.Control)
    instance.padding(row, 4, 8, 4, 8)
    instance.attachRowHover(row, tb, runtime, function() return window._animations end)

    local leadIcon = if showLead
        then icons.create(iconInput, {
            Name = "RowIcon",
            Size = UDim2.fromOffset(15, 15),
            Position = UDim2.new(0, 0, 0.5, -7),
            Parent = row,
        })
        else nil
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 22 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Checkbox",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.Gotham,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 30), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local box = instance.create("TextButton", {
        Name = "CheckBox",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("hover"),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -18, 0.5, -9),
        Parent = row,
    }) :: TextButton
    instance.corner(box, 5)

    local checkIcon = icons.create("check", {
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
        _row = row,
        _box = box,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, checkbox)

    local function updateVisual(val: boolean, animate: boolean?)
        local anim = if animate ~= nil then (animate and window._animations) else false
        local isLight = cs.isLightTheme(tb)
        local offBg = cs.resolveColor(tb, nil, "hover", 0.06)
        local onBg = cs.resolveColor(tb, nil, "selectionChip", if isLight then 0.14 else 0.18)
        local markCol = cs.resolveColor(tb, nil, if isLight then "main" else "text", 0)

        runtime.tween(box, tweenInfo, { BackgroundColor3 = if val then onBg else offBg }, anim)
        if checkIcon then
            checkIcon.ImageColor3 = markCol
            runtime.tween(checkIcon, tweenInfo, { ImageTransparency = if val then 0 else 1 }, anim)
        end
    end

    box.MouseButton1Click:Connect(function()
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
        registry:set(flag, not registry:get(flag))
    end)

    instance.own(row, registry:on(flag, function(val, old, meta)
        updateVisual(val, not (meta and meta.silentCallback))
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    instance.own(row, tb:onChange(function()
        updateVisual(registry:get(flag), false)
    end))

    instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    updateVisual(registry:get(flag), false)
    return self
end

function checkbox:Set(val: boolean) self._window._registry:set(self._flag, val) end
function checkbox:Get(): boolean return self._window._registry:get(self._flag) end

return checkbox
