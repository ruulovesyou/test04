--!strict
-- src/components/paragraph.lua
-- Informational paragraph block with title and wrapped description text

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)

local paragraph = {}
paragraph.__index = paragraph

function paragraph.new(parentGroup: any, props: { [string]: any })
    local window = parentGroup._tab._window
    local themeBinder = window._themeBinder

    local titleText = props.Title or props.title or props.Name or props.name or "Information"
    local bodyText = props.Text or props.text or props.Description or props.description or ""

    local row = instance.create("Frame", {
        Name = (props.Flag or props.flag or titleText) .. "_Paragraph",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Color3.fromRGB(44, 44, 44),
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    })
    instance.corner(row, 4)
    instance.padding(row, 8, 9, 8, 9)
    instance.list(row, { Padding = UDim.new(0, 4) })
    themeBinder:bind(row, "BackgroundColor3", "row")

    local titleLabel = instance.create("TextLabel", {
        Name = "Title",
        Text = titleText,
        Font = Enum.Font.SourceSansBold,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = row,
    })
    themeBinder:bind(titleLabel, "TextColor3", "text")

    local bodyLabel = instance.create("TextLabel", {
        Name = "Body",
        Text = bodyText,
        Font = Enum.Font.SourceSans,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(153, 153, 153),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = row,
    })
    themeBinder:bind(bodyLabel, "TextColor3", "muted")

    local self = setmetatable({
        _row = row,
        _titleLabel = titleLabel,
        _bodyLabel = bodyLabel,
    }, paragraph)

    return self
end

function paragraph:SetTitle(text: string)
    self._titleLabel.Text = text
end

function paragraph:SetText(text: string)
    self._bodyLabel.Text = text
end

return paragraph
