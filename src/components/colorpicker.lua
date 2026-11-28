--!strict
-- src/components/colorpicker.lua
-- ColorPicker element supporting Color3 and #rrggbb hex strings with HEX popover editor

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)

local colorpicker = {}
colorpicker.__index = colorpicker

local function toColor3(val: any): Color3
    if typeof(val) == "Color3" then
        return val
    elseif typeof(val) == "string" then
        return instance.hex(val)
    end
    return Color3.fromRGB(187, 187, 187)
end

local function toHex(col: Color3): string
    local r = math.clamp(math.round(col.R * 255), 0, 255)
    local g = math.clamp(math.round(col.G * 255), 0, 255)
    local b = math.clamp(math.round(col.B * 255), 0, 255)
    return string.format("#%02x%02x%02x", r, g, b)
end

function colorpicker.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "ColorPicker")
    local defaultColor = toColor3(props.Default or props.default)

    registry:register({
        flag = flag,
        type = "color",
        default = defaultColor,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, 33),
        BackgroundColor3 = Color3.fromRGB(44, 44, 44),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    })
    instance.corner(row, 4)
    instance.padding(row, 5, 7, 5, 7)
    themeBinder:bind(row, "BackgroundColor3", "row")

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Color Picker",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -45, 1, 0),
        Parent = row,
    })
    themeBinder:bind(label, "TextColor3", "text")

    local swatch = instance.create("TextButton", {
        Name = "Swatch",
        Text = "",
        BackgroundColor3 = defaultColor,
        Size = UDim2.fromOffset(28, 20),
        Position = UDim2.new(1, -28, 0.5, -10),
        Parent = row,
    })
    instance.corner(swatch, 3)
    instance.stroke(swatch, Color3.fromRGB(153, 153, 153), 1)

    local pop = instance.create("Frame", {
        Name = flag .. "_ColorPop",
        Size = UDim2.fromOffset(170, 62),
        BackgroundColor3 = Color3.fromRGB(48, 48, 48),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 42,
        Parent = window._mainFrame,
    })
    instance.corner(pop, 4)
    instance.padding(pop, 8, 8, 8, 8)
    instance.stroke(pop, Color3.fromRGB(60, 60, 60), 1)
    themeBinder:bind(pop, "BackgroundColor3", "pop")

    local hexLabel = instance.create("TextLabel", {
        Name = "HexLabel",
        Text = "HEX",
        Font = Enum.Font.SourceSansBold,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(153, 153, 153),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(36, 22),
        ZIndex = 43,
        Parent = pop,
    })
    themeBinder:bind(hexLabel, "TextColor3", "muted")

    local hexBox = instance.create("TextBox", {
        Name = "HexInput",
        Text = toHex(defaultColor),
        Font = Enum.Font.SourceSansBold,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        BackgroundColor3 = Color3.fromRGB(29, 29, 29),
        Size = UDim2.new(1, -40, 0, 22),
        Position = UDim2.fromOffset(40, 0),
        ZIndex = 43,
        Parent = pop,
    })
    instance.corner(hexBox, 3)
    themeBinder:bind(hexBox, "BackgroundColor3", "input")
    themeBinder:bind(hexBox, "TextColor3", "text")

    local presets = { "#dddddd", "#ef4444", "#f59e0b", "#10b981", "#3b82f6", "#8b5cf6" }
    local presetRow = instance.create("Frame", {
        Name = "Presets",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 28),
        Size = UDim2.new(1, 0, 0, 18),
        ZIndex = 43,
        Parent = pop,
    })
    instance.list(presetRow, {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 5),
    })

    for _, pHex in ipairs(presets) do
        local pBtn = instance.create("TextButton", {
            Name = "Preset_" .. pHex,
            Text = "",
            BackgroundColor3 = instance.hex(pHex),
            Size = UDim2.fromOffset(20, 18),
            ZIndex = 44,
            Parent = presetRow,
        })
        instance.corner(pBtn, 3)
        pBtn.MouseButton1Click:Connect(function()
            registry:set(flag, instance.hex(pHex))
        end)
    end

    swatch.MouseButton1Click:Connect(function()
        pop.Visible = not pop.Visible
        if pop.Visible then
            local swAbs = swatch.AbsolutePosition
            local mainAbs = window._mainFrame.AbsolutePosition
            pop.Position = UDim2.fromOffset(swAbs.X - mainAbs.X - 142, swAbs.Y - mainAbs.Y + 24)
        end
    end)

    hexBox.FocusLost:Connect(function()
        local cleaned = hexBox.Text:gsub("%s+", "")
        if cleaned:match("^#?%x%x%x%x%x%x$") then
            registry:set(flag, instance.hex(cleaned))
        else
            hexBox.Text = toHex(registry:get(flag))
        end
    end)

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _swatch = swatch,
        _callback = props.Callback or props.callback or function() end,
    }, colorpicker)

    registry:on(flag, function(val, old)
        local col = toColor3(val)
        swatch.BackgroundColor3 = col
        hexBox.Text = toHex(col)
        self._callback(col, old)
    end)

    return self
end

function colorpicker:Set(col: Color3 | string)
    self._window._registry:set(self._flag, toColor3(col))
end

function colorpicker:Get(): Color3
    return self._window._registry:get(self._flag)
end

function colorpicker:GetHex(): string
    return toHex(self._window._registry:get(self._flag))
end

return colorpicker
