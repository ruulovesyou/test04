--!strict
-- src/components/group.lua
-- Collapsible V18 panel card with animated chevron fold, search/pin registration, and dual APIs

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)

local button = require(script.Parent.button)
local toggle = require(script.Parent.toggle)
local slider = require(script.Parent.slider)
local dualSlider = require(script.Parent.dualSlider)
local dropdown = require(script.Parent.dropdown)
local colorpicker = require(script.Parent.colorpicker)
local keybind = require(script.Parent.keybind)
local paragraph = require(script.Parent.paragraph)

local group = {}
group.__index = group

function group.new(parentTab: any, propsOrTitle: any, optionalIcon: any)
    local props: { [string]: any } = if typeof(propsOrTitle) == "string"
        then { Title = propsOrTitle, Icon = optionalIcon }
        else (propsOrTitle or {})
    local window = parentTab._window
    local tb = window._themeBinder
    local titleText = props.Title or props.title or "Group"

    local targetColumn = parentTab:_nextStack(props.Column or props.column)

    local panel = instance.create("Frame", {
        Name = titleText .. "_Panel",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("panel"),
        BorderSizePixel = 0,
        Parent = targetColumn,
    })
    instance.corner(panel, 5)
    instance.padding(panel, 8, 8, 8, 8)
    instance.list(panel, { Padding = UDim.new(0, 6) })
    tb:bind(panel, "BackgroundColor3", "panel")

    local header = instance.create("TextButton", {
        Name = "Header",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 24),
        LayoutOrder = 1,
        Parent = panel,
    })
    instance.corner(header, 4)
    instance.padding(header, 0, 4, 0, 4)
    instance.attachHover(header, tb, "transparent", "hover", nil, runtime, function()
        return window._animations
    end)

    local groupIcon = icons.create(props.Icon or props.icon, {
        Name = "GroupIcon",
        Size = UDim2.fromOffset(13, 13),
        Position = UDim2.new(0, 0, 0.5, -6),
        Parent = header,
    })
    if groupIcon then
        tb:bind(groupIcon, "ImageColor3", "muted")
    end

    local headerLabel = instance.create("TextLabel", {
        Name = "HeaderLabel",
        Text = titleText,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if groupIcon then 19 else 0, 0),
        Size = UDim2.new(1, if groupIcon then -35 else -16, 1, 0),
        Parent = header,
    })
    tb:bind(headerLabel, "TextColor3", "text")

    local chevron = icons.create("chevron-down", {
        Name = "Chevron",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.new(1, -6, 0.5, 0),
        Parent = header,
    })
    if chevron then
        tb:bind(chevron, "ImageColor3", "muted")
    end

    local container = instance.create("Frame", {
        Name = "ControlsContainer",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Parent = panel,
    })
    instance.list(container, {
        Padding = UDim.new(0, 5),
    })

    local self = setmetatable({
        _tab = parentTab,
        _window = window,
        _title = titleText,
        _panel = panel,
        _container = container,
        _chevron = chevron,
        _folded = false,
        _elements = {},
    }, group)

    header.MouseButton1Click:Connect(function()
        self:SetFolded(not self._folded)
    end)

    return self
end

function group:SetFolded(folded: boolean)
    self._folded = folded
    self._container.Visible = not folded
    if self._chevron then
        local targetRot = if folded then -90 else 0
        runtime.tween(
            self._chevron,
            TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Rotation = targetRot },
            self._window._animations
        )
    end
end

function group:_registerElement(elem: any, flag: string?, label: string?)
    table.insert(self._elements, elem)
    if elem and elem._row then
        local win = self._window
        win:_registerControlRow(elem._row, flag, label or flag or "", self, elem)
    end
    return elem
end

function group:CreateButton(props: { [string]: any })
    local elem = button.new(self, props)
    return self:_registerElement(elem, props.Name or props.name, props.Title or props.title or props.Name or props.name)
end

function group:CreateToggle(props: { [string]: any })
    local elem = toggle.new(self, props)
    return self:_registerElement(elem, props.Flag or props.flag, props.Title or props.title or props.Name or props.name)
end

function group:CreateSlider(props: { [string]: any })
    local elem = slider.new(self, props)
    return self:_registerElement(elem, props.Flag or props.flag, props.Title or props.title or props.Name or props.name)
end

function group:CreateDropdown(props: { [string]: any })
    local elem = dropdown.new(self, props)
    return self:_registerElement(elem, props.Flag or props.flag, props.Title or props.title or props.Name or props.name)
end

function group:CreateColorPicker(props: { [string]: any })
    local elem = colorpicker.new(self, props)
    return self:_registerElement(elem, props.Flag or props.flag, props.Title or props.title or props.Name or props.name)
end

function group:CreateKeybind(props: { [string]: any })
    local elem = keybind.new(self, props)
    return self:_registerElement(elem, props.Flag or props.flag, props.Title or props.title or props.Name or props.name)
end

function group:CreateParagraph(props: { [string]: any })
    local elem = paragraph.new(self, props)
    return self:_registerElement(elem, props.Flag or props.flag, props.Title or props.title)
end

function group:CreateMulti(props: { [string]: any })
    local p = table.clone(props)
    p.Multi = true
    return self:CreateDropdown(p)
end

function group:CreateDual(props: { [string]: any })
    local elem = dualSlider.new(self, props)
    return self:_registerElement(elem, props.Flag or props.flag, props.Title or props.title or props.Name or props.name)
end

-- Positional shorthand API (FrameworkV18 style)
function group:AddParagraph(flag: string, title: string, text: string)
    return self:CreateParagraph({ Flag = flag, Title = title, Text = text })
end

function group:AddDropdown(flag: string, label: string, default: string, options: { string }, callback: ((any, any) -> ())?)
    return self:CreateDropdown({
        Flag = flag,
        Title = label,
        Default = default,
        Options = options,
        Callback = callback,
    })
end

function group:AddMulti(flag: string, label: string, default: { string }, options: { string }, callback: ((any, any) -> ())?)
    return self:CreateMulti({
        Flag = flag,
        Title = label,
        Default = default,
        Options = options,
        Callback = callback,
    })
end

function group:AddToggle(flag: string, label: string, default: boolean, callback: ((any, any) -> ())?)
    return self:CreateToggle({
        Flag = flag,
        Title = label,
        Default = default,
        Callback = callback,
    })
end

function group:AddSlider(flag: string, label: string, default: number, min: number, max: number, step: number?, callback: ((any, any) -> ())?, unit: string?)
    return self:CreateSlider({
        Flag = flag,
        Title = label,
        Default = default,
        Min = min,
        Max = max,
        Step = step or 1,
        Unit = unit or "",
        Callback = callback,
    })
end

function group:AddDual(flag: string, label: string, default: { number }, min: number, max: number, step: number?, callback: ((any, any) -> ())?, unit: string?)
    return self:CreateDual({
        Flag = flag,
        Title = label,
        Default = default,
        Min = min,
        Max = max,
        Step = step or 1,
        Unit = unit or "",
        Callback = callback,
    })
end

function group:AddColor(flag: string, label: string, default: Color3 | string, callback: ((any, any) -> ())?)
    return self:CreateColorPicker({
        Flag = flag,
        Title = label,
        Default = default,
        Callback = callback,
    })
end

function group:AddKeybind(flag: string, label: string, default: any, callback: ((any, any) -> ())?)
    return self:CreateKeybind({
        Flag = flag,
        Title = label,
        Default = default,
        Callback = callback,
    })
end

function group:AddButton(flag: string, label: string, buttonText: string?, callback: (() -> ())?)
    return self:CreateButton({
        Name = flag,
        Title = label,
        ButtonText = buttonText or "Run",
        Callback = callback,
    })
end

return group
