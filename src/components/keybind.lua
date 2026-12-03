--!strict
-- src/components/keybind.lua
-- Scaled V18 Keybind control (40px row, 28px key button, 280px popover editor, optional Icon)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local keybind = {}
keybind.__index = keybind

local function normalizeDefault(def: any): { key: string, mode: string }
    if typeof(def) == "table" and def.key then
        return { key = tostring(def.key), mode = tostring(def.mode or "Toggle") }
    elseif typeof(def) == "string" then
        return { key = def, mode = "Toggle" }
    elseif typeof(def) == "EnumItem" then
        return { key = (def :: any).Name, mode = "Toggle" }
    end
    return { key = "Insert", mode = "Toggle" }
end

function keybind.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Keybind")
    local titleText = props.Title or props.title or props.Name or props.name or "Keybind"
    local defaultKey = normalizeDefault(props.Default or props.default)
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "key",
        default = defaultKey,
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
        Size = UDim2.new(1, -(textLeft + 92), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local initKey = registry:get(flag) or defaultKey
    local keyDisplay = instance.create("TextButton", {
        Name = "KeyButton",
        Text = tostring(initKey.key),
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-2),
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(82, 28),
        Position = UDim2.new(1, -82, 0.5, -14),
        Parent = row,
    }) :: TextButton
    instance.corner(keyDisplay, style.Radii.Input)
    local keyStroke = instance.stroke(keyDisplay, tb:get("border"), 1, style.Alpha.Border)
    tb:bind(keyDisplay, "TextColor3", "text")
    tb:bind(keyStroke, "Color", "border")
    instance.attachHover(keyDisplay, tb, "input", "hover", nil, runtime, function()
        return window._animations
    end)

    local capturing = false
    local toggleState = false
    local onActivated = props.OnActivated or props.onActivated

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _keyDisplay = keyDisplay,
        _callback = props.Callback or props.callback or function() end,
    }, keybind)

    keyDisplay.MouseButton1Click:Connect(function()
        local captureConn: RBXScriptConnection? = nil
        local function stopCapture()
            capturing = false
            window._capturingKey = false
            if captureConn then captureConn:Disconnect(); captureConn = nil end
        end

        window._popover:Open(titleText, keyDisplay, "key_" .. flag, 280, 158, function(body)
            local cur = registry:get(flag)

            local keyRow = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                ZIndex = 32,
                Parent = body,
            })
            local kLbl = instance.create("TextLabel", {
                Text = "Key",
                Font = Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(0.45, 1),
                ZIndex = 33,
                Parent = keyRow,
            })
            tb:bind(kLbl, "TextColor3", "text")

            local capBtn = instance.create("TextButton", {
                Text = cur.key,
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(108, 26),
                Position = UDim2.new(1, -108, 0.5, -13),
                ZIndex = 33,
                Parent = keyRow,
            })
            instance.corner(capBtn, 4)
            instance.attachHover(capBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

            capBtn.MouseButton1Click:Connect(function()
                if capturing then return end
                capturing = true
                window._capturingKey = true
                capBtn.Text = "Press key..."
                if runtime.UserInputService then
                    captureConn = runtime.UserInputService.InputBegan:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.Keyboard then
                            stopCapture()
                            if input.KeyCode == Enum.KeyCode.Escape then
                                capBtn.Text = registry:get(flag).key
                                return
                            end
                            local nextVal = { key = input.KeyCode.Name, mode = registry:get(flag).mode }
                            registry:set(flag, nextVal)
                            capBtn.Text = nextVal.key
                        end
                    end)
                end
            end)

            local modeRow = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundTransparency = 1,
                LayoutOrder = 2,
                ZIndex = 32,
                Parent = body,
            })
            local mLbl = instance.create("TextLabel", {
                Text = "Activation",
                Font = Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(0.45, 1),
                ZIndex = 33,
                Parent = modeRow,
            })
            tb:bind(mLbl, "TextColor3", "text")

            local modes = { "Toggle", "Hold", "Press" }
            local modeBtn = instance.create("TextButton", {
                Text = cur.mode,
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(108, 26),
                Position = UDim2.new(1, -108, 0.5, -13),
                ZIndex = 33,
                Parent = modeRow,
            })
            instance.corner(modeBtn, 4)
            instance.attachHover(modeBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)
            modeBtn.MouseButton1Click:Connect(function()
                local c = registry:get(flag)
                local idx = table.find(modes, c.mode) or 1
                local nextMode = modes[(idx % #modes) + 1]
                registry:set(flag, { key = c.key, mode = nextMode })
                modeBtn.Text = nextMode
            end)

            local foot = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 30),
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                ZIndex = 32,
                Parent = body,
            })
            local resetBtn = instance.create("TextButton", {
                Text = "Reset",
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(60, 26),
                Position = UDim2.new(0, 2, 0.5, -13),
                ZIndex = 33,
                Parent = foot,
            })
            resetBtn.MouseButton1Click:Connect(function()
                registry:reset(flag)
                local c = registry:get(flag)
                capBtn.Text = c.key
                modeBtn.Text = c.mode
            end)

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
        end, stopCapture)
    end)

    -- Route keybind triggers through the single window-level InputBegan/InputEnded dispatcher
    local kbEntry = {
        onInputBegan = function(keyName: string)
            if capturing or not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            local cur = registry:get(flag)
            if cur and keyName == cur.key then
                if cur.mode == "Toggle" then
                    toggleState = not toggleState
                    if onActivated then pcall(onActivated, toggleState) end
                else
                    if onActivated then pcall(onActivated, true) end
                end
            end
        end,
        onInputEnded = function(keyName: string)
            if capturing then return end
            local cur = registry:get(flag)
            if cur and cur.mode == "Hold" and keyName == cur.key then
                if onActivated then pcall(onActivated, false) end
            end
        end,
    }
    if window._keybinds then
        table.insert(window._keybinds, kbEntry)
        instance.own(row, function()
            local idx = table.find(window._keybinds, kbEntry)
            if idx then table.remove(window._keybinds, idx) end
        end)
    end

instance.own(row, registry:on(flag, function(val, old, meta)
        keyDisplay.Text = val.key
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    return self
end

function keybind:Set(val: { key: string, mode: string }) self._window._registry:set(self._flag, val) end
function keybind:Get(): { key: string, mode: string } return self._window._registry:get(self._flag) end

return keybind
