--!strict
-- src/components/colorpicker.lua
-- Scaled V18 ColorPicker (40px row, 34x24 swatch, 300px HSV/Hue/HEX/RGB popover, optional Icon)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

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

function colorpicker.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "ColorPicker")
    local titleText = props.Title or props.title or props.Name or props.name or "Display color"
    local defaultColor = toColor3(props.Default or props.default)
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "color",
        default = defaultColor,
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
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 46), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local swatch = instance.create("TextButton", {
        Name = "Swatch",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = toColor3(registry:get(flag)),
        Size = UDim2.fromOffset(34, 24),
        Position = UDim2.new(1, -34, 0.5, -12),
        Parent = row,
    }) :: TextButton
    instance.corner(swatch, style.Radii.Input)
    local swStroke = instance.stroke(swatch, tb:get("border"), 1, style.Alpha.Border)
    tb:bind(swStroke, "Color", "border")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _swatch = swatch,
        _callback = props.Callback or props.callback or function() end,
    }, colorpicker)

    swatch.MouseButton1Click:Connect(function()
        local dragConns: { RBXScriptConnection } = {}
        local function clearDrags()
            for _, c in ipairs(dragConns) do c:Disconnect() end
            table.clear(dragConns)
        end

        window._popover:Open(titleText, swatch, "color_" .. flag, 300, 308, function(body)
            local curCol = toColor3(registry:get(flag))
            local h, s, v = curCol:ToHSV()

            local svBox = instance.create("TextButton", {
                Name = "SVBox",
                Text = "",
                AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, 126),
                BackgroundColor3 = Color3.fromHSV(h, 1, 1),
                BorderSizePixel = 0,
                LayoutOrder = 1,
                ZIndex = 32,
                Parent = body,
            })
            instance.corner(svBox, 4)

            local satOverlay = instance.create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = svBox,
            })
            instance.corner(satOverlay, 4)
            instance.create("UIGradient", {
                Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
                Parent = satOverlay,
            })

            local valOverlay = instance.create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(0, 0, 0),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = svBox,
            })
            instance.corner(valOverlay, 4)
            instance.create("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }),
                Parent = valOverlay,
            })

            local svKnob = instance.create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(s, 1 - v),
                Size = UDim2.fromOffset(12, 12),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BackgroundTransparency = 0.15,
                BorderSizePixel = 0,
                ZIndex = 35,
                Parent = svBox,
            })
            instance.corner(svKnob, 6)
            instance.stroke(svKnob, Color3.fromRGB(0, 0, 0), 1, 0)

            local hueBar = instance.create("TextButton", {
                Name = "HueBar",
                Text = "",
                AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, 14),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BorderSizePixel = 0,
                LayoutOrder = 2,
                ZIndex = 32,
                Parent = body,
            })
            instance.corner(hueBar, 3)
            instance.create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0.00, Color3.fromHSV(0.00, 1, 1)),
                    ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
                    ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
                    ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.50, 1, 1)),
                    ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
                    ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
                    ColorSequenceKeypoint.new(1.00, Color3.fromHSV(1.00, 1, 1)),
                }),
                Parent = hueBar,
            })

            local hueKnob = instance.create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(h, 0.5),
                Size = UDim2.fromOffset(6, 17),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = hueBar,
            })
            instance.corner(hueKnob, 2)
            instance.stroke(hueKnob, Color3.fromRGB(0, 0, 0), 1, 0.25)

            local hexRow = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                ZIndex = 32,
                Parent = body,
            })
            local hexLbl = instance.create("TextLabel", {
                Text = "HEX",
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(44, 28),
                ZIndex = 33,
                Parent = hexRow,
            })
            tb:bind(hexLbl, "TextColor3", "muted")

            local hexBox = instance.create("TextBox", {
                Text = toHex(curCol),
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                ClearTextOnFocus = false,
                Size = UDim2.fromOffset(110, 26),
                Position = UDim2.new(1, -110, 0.5, -13),
                ZIndex = 33,
                Parent = hexRow,
            }) :: TextBox
            instance.corner(hexBox, 4)
            tb:bind(hexBox, "BackgroundColor3", "input")
            tb:bind(hexBox, "TextColor3", "text")

            local rgbRow = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
                LayoutOrder = 4,
                ZIndex = 32,
                Parent = body,
            })
            local rgbLbl = instance.create("TextLabel", {
                Text = "RGB",
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(44, 28),
                ZIndex = 33,
                Parent = rgbRow,
            })
            tb:bind(rgbLbl, "TextColor3", "muted")

            local rgbBoxes: { TextBox } = {}
            local initRGB = { math.round(curCol.R * 255), math.round(curCol.G * 255), math.round(curCol.B * 255) }
            for i = 1, 3 do
                local box = instance.create("TextBox", {
                    Text = tostring(initRGB[i]),
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = tb:get("text"),
                    BackgroundColor3 = tb:get("input"),
                    ClearTextOnFocus = false,
                    Size = UDim2.fromOffset(50, 26),
                    Position = UDim2.new(1, -(160 - (i - 1) * 55), 0.5, -13),
                    ZIndex = 33,
                    Parent = rgbRow,
                }) :: TextBox
                instance.corner(box, 4)
                tb:bind(box, "BackgroundColor3", "input")
                tb:bind(box, "TextColor3", "text")
                rgbBoxes[i] = box
            end

            local function syncInputs(col: Color3)
                h, s, v = col:ToHSV()
                svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                svKnob.Position = UDim2.fromScale(s, 1 - v)
                hueKnob.Position = UDim2.fromScale(h, 0.5)
                hexBox.Text = toHex(col)
                rgbBoxes[1].Text = tostring(math.round(col.R * 255))
                rgbBoxes[2].Text = tostring(math.round(col.G * 255))
                rgbBoxes[3].Text = tostring(math.round(col.B * 255))
            end

            local dragMode: string? = nil
            local updateSV = runtime.frameThrottle(function(x: number, y: number)
                s = math.clamp((x - svBox.AbsolutePosition.X) / math.max(1, svBox.AbsoluteSize.X), 0, 1)
                v = 1 - math.clamp((y - svBox.AbsolutePosition.Y) / math.max(1, svBox.AbsoluteSize.Y), 0, 1)
                local col = Color3.fromHSV(h, s, v)
                registry:set(flag, col)
                syncInputs(col)
            end)
            local updateHue = runtime.frameThrottle(function(x: number)
                h = math.clamp((x - hueBar.AbsolutePosition.X) / math.max(1, hueBar.AbsoluteSize.X), 0, 0.9999)
                local col = Color3.fromHSV(h, s, v)
                registry:set(flag, col)
                syncInputs(col)
            end)

            svBox.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragMode = "sv"; updateSV(input.Position.X, input.Position.Y)
                end
            end)
            hueBar.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragMode = "hue"; updateHue(input.Position.X)
                end
            end)

            if runtime.UserInputService then
                table.insert(dragConns, runtime.UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragMode = nil
                    end
                end))
                table.insert(dragConns, runtime.UserInputService.InputChanged:Connect(function(input)
                    if dragMode and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        if dragMode == "sv" then updateSV(input.Position.X, input.Position.Y) else updateHue(input.Position.X) end
                    end
                end))
            end

            hexBox.FocusLost:Connect(function()
                local cleaned = hexBox.Text:gsub("%s+", "")
                if cleaned:match("^#?%x%x%x%x%x%x$") then
                    local col = instance.hex(cleaned)
                    registry:set(flag, col)
                    syncInputs(col)
                else
                    syncInputs(toColor3(registry:get(flag)))
                    window:Notify("Enter a six-digit HEX color")
                end
            end)

            for i = 1, 3 do
                rgbBoxes[i].FocusLost:Connect(function()
                    local r = math.clamp(math.round(tonumber(rgbBoxes[1].Text) or 0), 0, 255)
                    local g = math.clamp(math.round(tonumber(rgbBoxes[2].Text) or 0), 0, 255)
                    local b = math.clamp(math.round(tonumber(rgbBoxes[3].Text) or 0), 0, 255)
                    local col = Color3.fromRGB(r, g, b)
                    registry:set(flag, col)
                    syncInputs(col)
                end)
            end

            local foot = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 30),
                BackgroundTransparency = 1,
                LayoutOrder = 5,
                ZIndex = 32,
                Parent = body,
            })
            local doneBtn = instance.create("TextButton", {
                Text = "Done",
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(64, 26),
                Position = UDim2.new(1, -64, 0.5, -13),
                ZIndex = 33,
                Parent = foot,
            })
            instance.corner(doneBtn, 4)
            instance.attachHover(doneBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)
            doneBtn.MouseButton1Click:Connect(function() window._popover:Close() end)
        end, clearDrags)
    end)

instance.own(row, registry:on(flag, function(val, old, meta)
        local col = toColor3(val)
        swatch.BackgroundColor3 = col
        if not (meta and meta.silentCallback) then
            pcall(self._callback, col, old)
        end
    end))

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    return self
end

function colorpicker:Set(col: Color3 | string) self._window._registry:set(self._flag, toColor3(col)) end
function colorpicker:Get(): Color3 return self._window._registry:get(self._flag) end
function colorpicker:GetHex(): string return toHex(self._window._registry:get(self._flag)) end

return colorpicker
