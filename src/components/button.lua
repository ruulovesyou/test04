--!strict
-- src/components/button.lua
-- Action button control element

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)

local button = {}
button.__index = button

function button.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder

    local row = instance.create("Frame", {
        Name = props.Name or props.name or "ButtonRow",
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
        Text = props.Title or props.title or props.Name or props.name or "Button",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -70, 1, 0),
        Parent = row,
    })
    themeBinder:bind(label, "TextColor3", "text")

    local btn = instance.create("TextButton", {
        Name = "ActionButton",
        Text = props.ButtonText or props.buttonText or "Click",
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSansBold,
        TextSize = 12,
        BackgroundColor3 = Color3.fromRGB(29, 29, 29),
        Size = UDim2.fromOffset(60, 23),
        Position = UDim2.new(1, -60, 0.5, -11),
        Parent = row,
    })
    instance.corner(btn, 3)
    themeBinder:bind(btn, "BackgroundColor3", "input")
    themeBinder:bind(btn, "TextColor3", "text")

    local callback = props.Callback or props.callback or function() end
    btn.MouseButton1Click:Connect(function()
        callback()
    end)

    local self = setmetatable({
        _row = row,
        _btn = btn,
        _label = label,
    }, button)

    return self
end

function button:SetText(text: string)
    self._btn.Text = text
end

return button
