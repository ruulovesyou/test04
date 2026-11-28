--!strict
-- src/components/keybind.lua
-- Exact HTML V18 Keybind control with Popover editor (key capture, Toggle/Hold/Press activation, reset)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)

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

function keybind.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Keybind")
    local titleText = props.Title or props.title or props.Name or props.name or "Keybind"
    local defaultKey = normalizeDefault(props.Default or props.default)

    registry:register({
        flag = flag,
        type = "key",
        default = defaultKey,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, window:_rowHeight(33)),
        BackgroundColor3 = tb:get("row"),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, 4)
    instance.padding(row, 5, 7, 5, 7)
    tb:bind(row, "BackgroundColor3", "row")

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -76, 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local keyDisplay = instance.create("TextButton", {
        Name = "KeyButton",
        Text = defaultKey.key,
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(68, 22),
        Position = UDim2.new(1, -68, 0.5, -11),
        Parent = row,
    }) :: TextButton
    instance.corner(keyDisplay, 3)
    tb:bind(keyDisplay, "TextColor3", "text")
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
            if captureConn then
                captureConn:Disconnect()
                captureConn = nil
            end
        end

        window._popover:Open(titleText, keyDisplay, "key_" .. flag, 244, 134, function(body)
            local cur = registry:get(flag)

            -- Key capture row
            local keyRow = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                ZIndex = 32,
                Parent = body,
            })
            local kLbl = instance.create("TextLabel", {
                Text = "Key",
                Font = Enum.Font.GothamMedium,
                TextSize = 11,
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
                TextSize = 10,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(92, 22),
                Position = UDim2.new(1, -92, 0.5, -11),
                ZIndex = 33,
                Parent = keyRow,
            })
            instance.corner(capBtn, 3)
            instance.attachHover(capBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

            capBtn.MouseButton1Click:Connect(function()
                if capturing then return end
                capturing = true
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

            -- Activation mode row (Toggle / Hold / Press)
            local modeRow = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
                LayoutOrder = 2,
                ZIndex = 32,
                Parent = body,
            })
            local mLbl = instance.create("TextLabel", {
                Text = "Activation",
                Font = Enum.Font.GothamMedium,
                TextSize = 11,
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
                TextSize = 10,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(92, 22),
                Position = UDim2.new(1, -92, 0.5, -11),
                ZIndex = 33,
                Parent = modeRow,
            })
            instance.corner(modeBtn, 3)
            instance.attachHover(modeBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)
            modeBtn.MouseButton1Click:Connect(function()
                local c = registry:get(flag)
                local idx = table.find(modes, c.mode) or 1
                local nextMode = modes[(idx % #modes) + 1]
                registry:set(flag, { key = c.key, mode = nextMode })
                modeBtn.Text = nextMode
            end)

            -- Footer (Reset + Done)
            local foot = instance.create("Frame", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                ZIndex = 32,
                Parent = body,
            })
            local resetBtn = instance.create("TextButton", {
                Text = "Reset",
                Font = Enum.Font.GothamMedium,
                TextSize = 10,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(50, 22),
                Position = UDim2.new(0, 2, 0.5, -11),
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
                TextSize = 10,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(52, 22),
                Position = UDim2.new(1, -52, 0.5, -11),
                ZIndex = 33,
                Parent = foot,
            })
            instance.corner(doneBtn, 3)
            instance.attachHover(doneBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)
            doneBtn.MouseButton1Click:Connect(function()
                window._popover:Close()
            end)
        end, stopCapture)
    end)

    if runtime.UserInputService then
        runtime.UserInputService.InputBegan:Connect(function(input, gp)
            if gp or capturing then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                local cur = registry:get(flag)
                if cur and input.KeyCode.Name == cur.key then
                    if cur.mode == "Toggle" then
                        toggleState = not toggleState
                        if onActivated then onActivated(toggleState) end
                    elseif cur.mode == "Hold" then
                        if onActivated then onActivated(true) end
                    else
                        if onActivated then onActivated(true) end
                    end
                end
            end
        end)

        runtime.UserInputService.InputEnded:Connect(function(input)
            if capturing then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                local cur = registry:get(flag)
                if cur and cur.mode == "Hold" and input.KeyCode.Name == cur.key then
                    if onActivated then onActivated(false) end
                end
            end
        end)
    end

    registry:on(flag, function(val, old)
        keyDisplay.Text = val.key
        self._callback(val, old)
    end)

    window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(33))
    end)

    return self
end

function keybind:Set(val: { key: string, mode: string })
    self._window._registry:set(self._flag, val)
end

function keybind:Get(): { key: string, mode: string }
    return self._window._registry:get(self._flag)
end

return keybind
