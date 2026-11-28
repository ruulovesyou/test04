--!strict
-- src/components/paragraph.lua
-- Exact HTML V18 .paragraph block (GothamMedium title + muted wrapped body, 9px padding)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)

local paragraph = {}
paragraph.__index = paragraph

function paragraph.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local tb = window._themeBinder

    local titleText = props.Title or props.title or props.Name or props.name or "Information"
    local bodyText = props.Text or props.text or props.Description or props.description or ""

    local row = instance.create("Frame", {
        Name = (props.Flag or props.flag or titleText) .. "_Paragraph",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("row"),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, 4)
    instance.padding(row, 9, 9, 9, 9)
    instance.list(row, { Padding = UDim.new(0, 4) })
    tb:bind(row, "BackgroundColor3", "row")

    local titleLabel = instance.create("TextLabel", {
        Name = "Title",
        Text = titleText,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = row,
    })
    tb:bind(titleLabel, "TextColor3", "text")

    local bodyLabel = instance.create("TextLabel", {
        Name = "Body",
        Text = bodyText,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        LineHeight = 1.35,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = row,
    })
    tb:bind(bodyLabel, "TextColor3", "muted")

    return setmetatable({
        _row = row,
        _titleLabel = titleLabel,
        _bodyLabel = bodyLabel,
    }, paragraph)
end

function paragraph:SetTitle(text: string)
    self._titleLabel.Text = text
end

function paragraph:SetText(text: string)
    self._bodyLabel.Text = text
end

return paragraph
