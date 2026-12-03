--!strict
-- src/components/button.lua
-- Scaled V18 action button row (40px height, 14px text, optional Lucide/rbxassetid Icon)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local button = {}
button.__index = button

function button.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    local row = instance.create("Frame", {
        Name = (props.Name or props.name or "Button") .. "_Row",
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
        Text = props.Title or props.title or props.Name or props.name or "Button",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 88), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local btn = instance.create("TextButton", {
        Name = "ActionButton",
        Text = props.ButtonText or props.buttonText or "Run",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-2),
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(78, 28),
        Position = UDim2.new(1, -78, 0.5, -14),
        Parent = row,
    })
    instance.corner(btn, style.Radii.Control)
    local btnStroke = instance.stroke(btn, tb:get("border"), 1, style.Alpha.Border)
    tb:bind(btn, "TextColor3", "text")
    tb:bind(btnStroke, "Color", "border")
    instance.attachHover(btn, tb, "input", "hover", nil, runtime, function()
        return window._animations
    end)

    local callback = props.Callback or props.callback or function() end
    btn.MouseButton1Click:Connect(function()
        local ok, err = pcall(callback)
        if not ok then warn("[SubUI Button Error]: " .. tostring(err)) end
    end)

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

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
