--!strict
-- src/components/checkbox.lua
-- V18 crisp 16x16 rounded checkbox with animated check icon

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local checkbox = {}
checkbox.__index = checkbox

function checkbox.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Checkbox")
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else false
    local iconInput = props.Icon or props.icon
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

    local leadIcon = icons.create(iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 0, 0.5, -8),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 23 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Checkbox",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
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
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -18, 0.5, -9),
        Parent = row,
    }) :: TextButton
    instance.corner(box, style.Radii.Control)
    local boxStroke = instance.stroke(box, tb:get("border"), 1, style.Alpha.Border)

    local checkIcon = icons.create("check", {
        Name = "CheckMark",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(13, 13),
        ImageColor3 = tb:get("ink"),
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
        local targetBg = if val then tb:get("accent") else tb:get("input")
        local targetStroke = if val then tb:get("accent") else tb:get("border")
        local targetTrans = if val then 0 else 1

        runtime.tween(box, runtime.Presets.Toggle, { BackgroundColor3 = targetBg }, anim)
        runtime.tween(boxStroke, runtime.Presets.Toggle, { Color = targetStroke }, anim)
        if checkIcon then
            checkIcon.ImageColor3 = tb:get("ink")
            runtime.tween(checkIcon, runtime.Presets.Fast, { ImageTransparency = targetTrans }, anim)
        end
    end

    box.MouseButton1Click:Connect(function()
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
