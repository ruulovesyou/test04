--!strict
-- src/components/input.lua
-- V18 inline Text Input, Number Input, and Stepper ([- | 10 | +]) controls

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local input = {}
input.__index = input

function input.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local mode = props.Mode or props.mode or "text" -- "text" | "number" | "stepper"
    local flag = props.Flag or props.flag or (props.Name or props.name or "Input")
    local min = tonumber(props.Min or props.min) or -1e9
    local max = tonumber(props.Max or props.max) or 1e9
    if min > max then min, max = max, min end
    local step = tonumber(props.Step or props.step) or 1
    if step <= 0 then step = 0 end
    local isNumeric = (mode == "number" or mode == "stepper")
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default elseif isNumeric then math.clamp(0, min, max) else ""
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    local isSensitive = props.Sensitive == true or props.sensitive == true or props.Password == true or props.password == true
    local explicitPersist = if props.Persist ~= nil then props.Persist elseif props.persist ~= nil then props.persist else nil
    local shouldPersist = if isSensitive then false elseif isNumeric then (explicitPersist ~= false) else (explicitPersist == true)

    registry:register({
        flag = flag,
        type = if isNumeric then mode else "text",
        default = defaultVal,
        min = if isNumeric then min else nil,
        max = if isNumeric then max else nil,
        step = if isNumeric then step else nil,
        persist = shouldPersist,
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

    local rightW = if mode == "stepper" then 112 elseif mode == "number" then 84 else 148

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Input",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + rightW + 10), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local textBox: TextBox
    local boxFrame: Frame

    local function snapNumber(v: number): number
        local stepped = if step > 0 then (min + math.round((v - min) / step) * step) else v
        return math.clamp(stepped, min, max)
    end

    if mode == "stepper" then
        boxFrame = instance.create("Frame", {
            Name = "Stepper",
            Size = UDim2.fromOffset(rightW, 28),
            Position = UDim2.new(1, -rightW, 0.5, -14),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            Parent = row,
        }) :: Frame
        instance.corner(boxFrame, style.Radii.Input)
        local stStroke = instance.stroke(boxFrame, tb:get("border"), 1, style.Alpha.Border)
        tb:bind(boxFrame, "BackgroundColor3", "input")
        tb:bind(stStroke, "Color", "border")

        local minusBtn = instance.create("TextButton", {
            Name = "Minus",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(28, 28),
            Position = UDim2.fromOffset(0, 0),
            Parent = boxFrame,
        }) :: TextButton
        instance.corner(minusBtn, 4)
        local minusIc = icons.create("minus", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            Parent = minusBtn,
        })
        if minusIc then tb:bind(minusIc, "ImageColor3", "text") end
        instance.attachHover(minusBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

        textBox = instance.create("TextBox", {
            Name = "ValueBox",
            Text = tostring(registry:get(flag)),
            Font = Enum.Font.GothamMedium,
            TextSize = window:_fontSize(-1),
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Center,
            ClearTextOnFocus = false,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(28, 0),
            Size = UDim2.new(1, -56, 1, 0),
            Parent = boxFrame,
        }) :: TextBox
        tb:bind(textBox, "TextColor3", "text")

        local plusBtn = instance.create("TextButton", {
            Name = "Plus",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(28, 28),
            Position = UDim2.new(1, -28, 0, 0),
            Parent = boxFrame,
        }) :: TextButton
        instance.corner(plusBtn, 4)
        local plusIc = icons.create("plus", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            Parent = plusBtn,
        })
        if plusIc then tb:bind(plusIc, "ImageColor3", "text") end
        instance.attachHover(plusBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

        minusBtn.MouseButton1Click:Connect(function()
            local cur = tonumber(registry:get(flag)) or min
            registry:set(flag, snapNumber(cur - step))
        end)
        plusBtn.MouseButton1Click:Connect(function()
            local cur = tonumber(registry:get(flag)) or min
            registry:set(flag, snapNumber(cur + step))
        end)
    else
        boxFrame = instance.create("Frame", {
            Name = "FieldInput",
            Size = UDim2.fromOffset(rightW, 28),
            Position = UDim2.new(1, -rightW, 0.5, -14),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            Parent = row,
        }) :: Frame
        instance.corner(boxFrame, style.Radii.Input)
        instance.padding(boxFrame, 0, 8, 0, 8)
        local boxStroke = instance.stroke(boxFrame, tb:get("border"), 1, style.Alpha.Border)
        tb:bind(boxFrame, "BackgroundColor3", "input")
        tb:bind(boxStroke, "Color", "border")

        textBox = instance.create("TextBox", {
            Name = "InputBox",
            Text = tostring(registry:get(flag)),
            PlaceholderText = props.Placeholder or props.placeholder or (if isNumeric then "0" else "Enter text..."),
            Font = Enum.Font.Gotham,
            TextSize = window:_fontSize(-1),
            TextColor3 = tb:get("text"),
            PlaceholderColor3 = tb:get("muted"),
            TextXAlignment = if mode == "number" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = boxFrame,
        }) :: TextBox
        tb:bind(textBox, "TextColor3", "text")
        tb:bind(textBox, "PlaceholderColor3", "muted")

        textBox.Focused:Connect(function()
            runtime.tween(boxStroke, runtime.Presets.Fast, { Color = tb:get("accent"), Transparency = 0.05 }, window._animations)
        end)
        textBox.FocusLost:Connect(function()
            runtime.tween(boxStroke, runtime.Presets.Fast, { Color = tb:get("border"), Transparency = style.Alpha.Border }, window._animations)
        end)
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, input)

    textBox.FocusLost:Connect(function()
        if isNumeric then
            local num = tonumber((textBox.Text:gsub("%s+", "")))
            if num then
                registry:set(flag, snapNumber(num))
            else
                textBox.Text = tostring(registry:get(flag))
            end
        else
            registry:set(flag, textBox.Text)
        end
    end)

instance.own(row, registry:on(flag, function(val, old, meta)
        textBox.Text = tostring(val)
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    return self
end

function input:Set(val: any) self._window._registry:set(self._flag, val) end
function input:Get(): any return self._window._registry:get(self._flag) end

return input
