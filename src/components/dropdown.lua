--!strict
-- src/components/dropdown.lua
-- Single and multi-select dropdown control with popover options menu

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local icons = require(utility.icons)

local dropdown = {}
dropdown.__index = dropdown

local function formatSelection(val: any, isMulti: boolean): string
    if not isMulti then
        return tostring(val or "")
    end
    if typeof(val) ~= "table" or #val == 0 then
        return "None"
    end
    if #val <= 2 then
        return table.concat(val, ", ")
    end
    return tostring(#val) .. " selected"
end

function dropdown.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Dropdown")
    local options = props.Options or props.options or {}
    local isMulti = props.Multi == true or props.multi == true
    local defaultVal = props.Default or props.default or (if isMulti then {} else (options[1] or ""))

    registry:register({
        flag = flag,
        type = if isMulti then "multi" else "select",
        default = defaultVal,
        options = options,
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
        Text = props.Title or props.title or props.Name or props.name or "Dropdown",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -135, 1, 0),
        Parent = row,
    })
    themeBinder:bind(label, "TextColor3", "text")

    local trigger = instance.create("TextButton", {
        Name = "Trigger",
        Text = formatSelection(registry:get(flag), isMulti),
        TextColor3 = Color3.fromRGB(221, 221, 221),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Font = Enum.Font.SourceSans,
        TextSize = 12,
        BackgroundColor3 = Color3.fromRGB(29, 29, 29),
        Size = UDim2.fromOffset(130, 23),
        Position = UDim2.new(1, -130, 0.5, -11),
        Parent = row,
    })
    instance.corner(trigger, 3)
    instance.padding(trigger, 0, 20, 0, 7)
    themeBinder:bind(trigger, "BackgroundColor3", "input")
    themeBinder:bind(trigger, "TextColor3", "text")

    local dropChevron = icons.create("chevron-down", {
        Name = "Chevron",
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.new(1, 4, 0.5, -6),
        Parent = trigger,
    })
    if dropChevron then
        themeBinder:bind(dropChevron, "ImageColor3", "muted")
    end

    local menu = instance.create("ScrollingFrame", {
        Name = flag .. "_Menu",
        Size = UDim2.fromOffset(150, 120),
        BackgroundColor3 = Color3.fromRGB(48, 48, 48),
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        Visible = false,
        ZIndex = 40,
        Parent = window._mainFrame,
    })
    instance.corner(menu, 4)
    instance.padding(menu, 4, 4, 4, 4)
    instance.stroke(menu, Color3.fromRGB(60, 60, 60), 1)
    instance.list(menu, { Padding = UDim.new(0, 2) })
    themeBinder:bind(menu, "BackgroundColor3", "pop")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _isMulti = isMulti,
        _trigger = trigger,
        _menu = menu,
        _options = options,
        _callback = props.Callback or props.callback or function() end,
    }, dropdown)

    local function renderOptions()
        for _, child in ipairs(menu:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end

        local current = registry:get(flag)
        for _, opt in ipairs(self._options) do
            local selected = if isMulti
                then (typeof(current) == "table" and table.find(current, opt) ~= nil)
                else (current == opt)

            local optBtn = instance.create("TextButton", {
                Name = "Option_" .. opt,
                Text = (if isMulti then (if selected then "[x] " else "[ ] ") else "") .. opt,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = if selected then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(153, 153, 153),
                Font = Enum.Font.SourceSans,
                TextSize = 12,
                BackgroundColor3 = if selected then Color3.fromRGB(56, 56, 56) else Color3.fromRGB(36, 36, 36),
                Size = UDim2.new(1, 0, 0, 22),
                ZIndex = 41,
                Parent = menu,
            })
            instance.corner(optBtn, 3)
            instance.padding(optBtn, 0, 6, 0, 6)

            optBtn.MouseButton1Click:Connect(function()
                if isMulti then
                    local cur = registry:get(flag)
                    local nextList = if typeof(cur) == "table" then table.clone(cur) else {}
                    local idx = table.find(nextList, opt)
                    if idx then
                        table.remove(nextList, idx)
                    else
                        table.insert(nextList, opt)
                    end
                    registry:set(flag, nextList)
                else
                    registry:set(flag, opt)
                    menu.Visible = false
                end
            end)
        end
        local contentHeight = math.min(180, math.max(30, #self._options * 24 + 8))
        menu.Size = UDim2.fromOffset(150, contentHeight)
        menu.CanvasSize = UDim2.fromOffset(0, #self._options * 24)
    end

    trigger.MouseButton1Click:Connect(function()
        menu.Visible = not menu.Visible
        if menu.Visible then
            renderOptions()
            local trigAbs = trigger.AbsolutePosition
            local mainAbs = window._mainFrame.AbsolutePosition
            menu.Position = UDim2.fromOffset(trigAbs.X - mainAbs.X - 20, trigAbs.Y - mainAbs.Y + 26)
        end
    end)

    registry:on(flag, function(val, old)
        trigger.Text = formatSelection(val, isMulti)
        renderOptions()
        self._callback(val, old)
    end)

    renderOptions()

    return self
end

function dropdown:Refresh(newOptions: { string })
    self._options = newOptions
    local nextDefault = if self._isMulti then {} else (newOptions[1] or "")
    self._window._registry:register({
        flag = self._flag,
        type = if self._isMulti then "multi" else "select",
        default = nextDefault,
        options = newOptions,
    })
    self._trigger.Text = formatSelection(nextDefault, self._isMulti)
end

function dropdown:Set(val: any)
    self._window._registry:set(self._flag, val)
end

function dropdown:Get(): any
    return self._window._registry:get(self._flag)
end

return dropdown
