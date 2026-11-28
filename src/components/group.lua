--!strict
-- src/components/group.lua
-- Collapsible panel container grouping elements in a card

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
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
    local themeBinder = window._themeBinder

    local panel = instance.create("Frame", {
        Name = (props.Title or props.title or "Group") .. "_Panel",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Color3.fromRGB(34, 34, 34),
        BorderSizePixel = 0,
        Parent = parentTab._stack,
    })
    instance.corner(panel, 5)
    instance.padding(panel, 8, 8, 8, 8)
    themeBinder:bind(panel, "BackgroundColor3", "panel")

    local titleText = props.Title or props.title or "Group"
    local header = instance.create("TextButton", {
        Name = "Header",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 24),
        Parent = panel,
    })

    local groupIcon = icons.create(props.Icon or props.icon, {
        Name = "GroupIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 0, 0.5, -7),
        Parent = header,
    })
    if groupIcon then
        themeBinder:bind(groupIcon, "ImageColor3", "muted")
    end

    local headerLabel = instance.create("TextLabel", {
        Name = "HeaderLabel",
        Text = titleText,
        Font = Enum.Font.SourceSansBold,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if groupIcon then 20 else 0, 0),
        Size = UDim2.new(1, if groupIcon then -38 else -18, 1, 0),
        Parent = header,
    })
    themeBinder:bind(headerLabel, "TextColor3", "text")

    local chevron = icons.create("chevron-down", {
        Name = "Chevron",
        Size = UDim2.fromOffset(13, 13),
        Position = UDim2.new(1, -15, 0.5, -6),
        Parent = header,
    })
    if chevron then
        themeBinder:bind(chevron, "ImageColor3", "muted")
    end

    local container = instance.create("Frame", {
        Name = "ControlsContainer",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 26),
        Parent = panel,
    })
    instance.list(container, {
        Padding = UDim.new(0, 5),
    })

    local folded = false
    header.MouseButton1Click:Connect(function()
        folded = not folded
        container.Visible = not folded
        if chevron then
            local nextAsset = icons.get(if folded then "chevron-right" else "chevron-down")
            if nextAsset then
                chevron.Image = nextAsset
            end
        end
    end)

    local self = setmetatable({
        _tab = parentTab,
        _panel = panel,
        _container = container,
        _elements = {},
    }, group)

    return self
end

function group:CreateButton(props: { [string]: any })
    local elem = button.new(self, props)
    table.insert(self._elements, elem)
    return elem
end

function group:CreateToggle(props: { [string]: any })
    local elem = toggle.new(self, props)
    table.insert(self._elements, elem)
    return elem
end

function group:CreateSlider(props: { [string]: any })
    local elem = slider.new(self, props)
    table.insert(self._elements, elem)
    return elem
end

function group:CreateDropdown(props: { [string]: any })
    local elem = dropdown.new(self, props)
    table.insert(self._elements, elem)
    return elem
end

function group:CreateColorPicker(props: { [string]: any })
    local elem = colorpicker.new(self, props)
    table.insert(self._elements, elem)
    return elem
end

function group:CreateKeybind(props: { [string]: any })
    local elem = keybind.new(self, props)
    table.insert(self._elements, elem)
    return elem
end

function group:CreateParagraph(props: { [string]: any })
    local elem = paragraph.new(self, props)
    table.insert(self._elements, elem)
    return elem
end

function group:CreateMulti(props: { [string]: any })
    local p = table.clone(props)
    p.Multi = true
    return self:CreateDropdown(p)
end

function group:CreateDual(props: { [string]: any })
    local elem = dualSlider.new(self, props)
    table.insert(self._elements, elem)
    return elem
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
