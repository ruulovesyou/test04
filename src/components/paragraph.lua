--!strict
-- src/components/paragraph.lua
-- Scaled V18 .paragraph block (14px title, 13px wrapped body, optional Lucide/rbxassetid Icon)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local icons = require(utility.icons)
local style = require(utility.style)

local paragraph = {}
paragraph.__index = paragraph

function paragraph.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder

    local titleText = props.Title or props.title or props.Name or props.name or "Information"
    local bodyText = props.Text or props.text or props.Description or props.description or ""
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    local row = instance.create("Frame", {
        Name = (props.Flag or props.flag or titleText) .. "_Paragraph",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, style.Radii.Control)
    instance.padding(row, 6, 8, 6, 8)
    instance.list(row, { Padding = UDim.new(0, 4) })

    local head = instance.create("Frame", {
        Name = "Head",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = row,
    })

    local leadIcon = icons.create(iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.fromOffset(0, 1),
        Parent = head,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "accent")
    end
    local titleLeft = if leadIcon then 23 else 0

    local titleLabel = instance.create("TextLabel", {
        Name = "Title",
        Text = titleText,
        Font = Enum.Font.GothamBold,
        TextSize = window:_fontSize(0),
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(titleLeft, 0),
        Size = UDim2.new(1, -titleLeft, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = head,
    })
    tb:bind(titleLabel, "TextColor3", "text")

    local bodyLabel = instance.create("TextLabel", {
        Name = "Body",
        Text = bodyText,
        Font = Enum.Font.Gotham,
        TextSize = window:_fontSize(-1),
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

function paragraph:SetTitle(text: string) self._titleLabel.Text = text end
function paragraph:SetText(text: string) self._bodyLabel.Text = text end

return paragraph
