--!strict
-- src/components/button.lua
-- Exact HTML V18 action button row with hover transition and density reactivity

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)

local button = {}
button.__index = button

function button.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local tb = window._themeBinder

    local row = instance.create("Frame", {
        Name = (props.Name or props.name or "Button") .. "_Row",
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
        Text = props.Title or props.title or props.Name or props.name or "Button",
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

    local btn = instance.create("TextButton", {
        Name = "ActionButton",
        Text = props.ButtonText or props.buttonText or "Run",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(66, 23),
        Position = UDim2.new(1, -66, 0.5, -11),
        Parent = row,
    })
    instance.corner(btn, 3)
    tb:bind(btn, "TextColor3", "text")
    instance.attachHover(btn, tb, "input", "hover", nil, runtime, function()
        return window._animations
    end)

    local callback = props.Callback or props.callback or function() end
    btn.MouseButton1Click:Connect(function()
        callback()
    end)

    window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(33))
    end)

    return setmetatable({
        _row = row,
        _btn = btn,
        _label = label,
    }, button)
end

function button:SetText(text: string)
    self._btn.Text = text
end

return button
