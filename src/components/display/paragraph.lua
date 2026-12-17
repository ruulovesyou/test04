--!strict
-- src/components/display/paragraph.lua
-- SubUI V19 upgraded Labels & Paragraphs (15px medium title, 13px dim outline icon, inline pill badge, 11px 1.5lh RichText body, 2-line animated expand)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)

local paragraph = {}
paragraph.__index = paragraph

local function stripRichTags(s: string): string
    return (s:gsub("<[^>]->", ""))
end

local function hasRichMarkup(s: string): boolean
    return s:find("<[%w/][^>]*>") ~= nil
end

function paragraph.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local resolved = cs.resolve(window, "paragraph", props)

    local titleText = props.Title or props.title or props.Name or props.name or "Information"
    local bodyText = tostring(props.Text or props.text or props.Description or props.description or "")
    local iconInput = props.Icon or props.icon
    local showIcon = (not cs.isNone(resolved.icon)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local rawBadge = if props.Badge ~= nil then props.Badge else props.badge
    local badgeStr: string? = if rawBadge == true
        then (if typeof(resolved.badgeText) == "string" and resolved.badgeText ~= "" then (resolved.badgeText:sub(1, 1):upper() .. resolved.badgeText:sub(2)) else "New")
        elseif typeof(rawBadge) == "string" and rawBadge ~= "" then rawBadge
        else nil
    local showBadge = (not cs.isNone(resolved.badge)) and badgeStr ~= nil
    local richEnabled = (resolved.richText ~= "none" and resolved.richText ~= false)
    local selectionEnabled = (resolved.selection ~= "none" and resolved.selection ~= false)
    local expandOverflow = (resolved.paragraphOverflow == "expand")
    local maxLines = if typeof(resolved.maxLines) == "number" then math.max(1, resolved.maxLines) elseif resolved.maxLines == "two" then 2 elseif resolved.maxLines == "three" then 3 else 2
    local tweenInfo = cs.makeTweenInfo(resolved)

    local padBottom = if resolved.divider == "space" then 10 else 6
    local row = instance.create("Frame", {
        Name = (props.Flag or props.flag or titleText) .. "_Paragraph",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, cs.resolveRadius(resolved.radius, style.Radii.Control))
    instance.padding(row, 6, 8, padBottom, 8)
    instance.list(row, { Padding = UDim.new(0, 4) })
    if not cs.isNone(resolved.hover) then
        instance.attachRowHover(row, tb, runtime, function() return window._animations end)
    end

    -- Header row: optional 13px dim outline icon + 15px medium title + optional inline filled pill badge
    local head = instance.create("Frame", {
        Name = "Head",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        Parent = row,
    }) :: Frame
    instance.list(head, {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
    })

    local leadIcon = if showIcon
        then icons._render("Standard", iconInput, {
            Name = "RowIcon",
            Size = UDim2.fromOffset(13, 13),
            LayoutOrder = 1,
            Parent = head,
        })
        else nil
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", if resolved.iconContrast == "bright" then "text" else "muted")
    end
    if leadIcon then instance.setRole(row, "RowIcon", leadIcon) end

    local titleSizePx = cs.resolveTextSize(resolved.labelSize, 15)
    local titleLabel = instance.create("TextLabel", {
        Name = "Title",
        Text = titleText,
        Font = cs.resolveFont(resolved.labelWeight),
        TextSize = titleSizePx,
        TextColor3 = tb:get(if resolved.labelContrast == "dim" then "muted" else "text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = (resolved.labelWrap ~= "nowrap"),
        BackgroundTransparency = 1,
        Size = if showBadge then UDim2.new(0, 0, 0, 0) else UDim2.new(1, if leadIcon then -19 else 0, 0, 0),
        AutomaticSize = if showBadge then Enum.AutomaticSize.XY else Enum.AutomaticSize.Y,
        LayoutOrder = 2,
        Parent = head,
    }) :: TextLabel
    tb:bind(titleLabel, "TextColor3", if resolved.labelContrast == "dim" then "muted" else "text")
    instance.setRole(row, "Label", titleLabel)

    local function syncTitleSizing(hasBadge: boolean)
        if hasBadge then
            titleLabel.Size = UDim2.new(0, 0, 0, 0)
            titleLabel.AutomaticSize = Enum.AutomaticSize.XY
        else
            titleLabel.Size = UDim2.new(1, if leadIcon then -19 else 0, 0, 0)
            titleLabel.AutomaticSize = Enum.AutomaticSize.Y
        end
    end

    local badgeLabel: TextLabel? = nil
    if showBadge or props._api then
        badgeLabel = instance.create("TextLabel", {
            Name = "InlineBadge",
            Text = badgeStr or "",
            Visible = showBadge,
            Font = Enum.Font.GothamMedium,
            TextSize = 9,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("selectionChip"),
            BorderSizePixel = 0,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 16),
            LayoutOrder = 3,
            Parent = head,
        }) :: TextLabel
        instance.corner(badgeLabel :: TextLabel, 5)
        instance.padding(badgeLabel :: TextLabel, 0, 6, 0, 6)
        tb:bind(badgeLabel :: TextLabel, "BackgroundColor3", "selectionChip")
        tb:bind(badgeLabel :: TextLabel, "TextColor3", "text")
    end

    -- Body clip container (supports animated 2-line clamp -> Show more / Show less)
    -- Note: Roblox TextLabel/TextBox has no native TextXAlignment.Justify; Left alignment preserves RichText and clean wrapping.
    local bodySizePx = cs.resolveTextSize(resolved.paragraphSize, 11)
    local bodyLineH = 1.5
    local twoLineH = math.ceil(bodySizePx * bodyLineH * maxLines) + 2

    local bodyClip = instance.create("Frame", {
        Name = "BodyClip",
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = (bodyText ~= ""),
        LayoutOrder = 2,
        Parent = row,
    }) :: Frame

    local useSelectableBox = selectionEnabled and not (richEnabled and hasRichMarkup(bodyText))
    local bodyControl: any
    if useSelectableBox then
        bodyControl = instance.create("TextBox", {
            Name = "Body",
            Text = bodyText,
            Font = cs.resolveFont(resolved.paragraphWeight),
            TextSize = bodySizePx,
            LineHeight = bodyLineH,
            TextColor3 = tb:get(if resolved.paragraphContrast == "bright" then "text" else "muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            MultiLine = true,
            TextEditable = false,
            ClearTextOnFocus = false,
            RichText = false,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = bodyClip,
        })
    else
        bodyControl = instance.create("TextLabel", {
            Name = "Body",
            Text = bodyText,
            Font = cs.resolveFont(resolved.paragraphWeight),
            TextSize = bodySizePx,
            LineHeight = bodyLineH,
            TextColor3 = tb:get(if resolved.paragraphContrast == "bright" then "text" else "muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            RichText = richEnabled,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = bodyClip,
        })
    end
    tb:bind(bodyControl, "TextColor3", if resolved.paragraphContrast == "bright" then "text" else "muted")

    local expandBtn = instance.create("TextButton", {
        Name = "ExpandToggle",
        Text = "Show more",
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 16),
        Visible = false,
        LayoutOrder = 3,
        Parent = row,
    }) :: TextButton
    tb:bind(expandBtn, "TextColor3", "text")

    local focusStroke = instance.stroke(expandBtn, tb:get("accent"), 1, 1)
    instance.corner(expandBtn, 4)
    tb:bind(focusStroke, "Color", "accent")
    cs.attachFocusFeedback(expandBtn, function(isFocused)
        if resolved.focus == "outline" then
            runtime.tween(focusStroke, tweenInfo, { Transparency = if isFocused then 0.25 else 1 }, window._animations)
        end
    end)

    local expanded = false
    local needsExpand = false

    local function contentWidth(): number
        local w = row.AbsoluteSize.X
        return if w > 0 then math.max(1, w / math.max(runtime.MIN_SCALE, window._scale or 1) - 16) else 160
    end

    local function measureFullHeight(txt: string): number
        if txt == "" then
            return 0
        end
        local availW = contentWidth()
        local plain = if richEnabled then stripRichTags(txt) else txt
        local bounds = runtime.getTextSize(plain, bodySizePx, cs.resolveFont(resolved.paragraphWeight), Vector2.new(availW, 10000))
        -- Account for LineHeight 1.5 scaling over single-line TextService measurement
        local baseLine = math.max(12, bodySizePx + 2)
        local estLines = math.max(1, math.ceil(bounds.Y / baseLine))
        return math.ceil(estLines * bodySizePx * bodyLineH) + 2
    end

    local function syncBodyHeight(animated: boolean)
        local txt = tostring(bodyControl.Text or "")
        if txt == "" then
            bodyClip.Visible = false
            expandBtn.Visible = false
            bodyClip.Size = UDim2.new(1, 0, 0, 0)
            return
        end
        bodyClip.Visible = true
        local fullH = measureFullHeight(txt)
        needsExpand = expandOverflow and (fullH > twoLineH + 2)
        if not needsExpand then
            expanded = false
        end
        expandBtn.Visible = needsExpand
        expandBtn.Text = if expanded then "Show less" else "Show more"
        local targetH = if (not needsExpand or expanded) then fullH else twoLineH
        runtime.tween(bodyClip, tweenInfo, { Size = UDim2.new(1, 0, 0, targetH) }, animated and window._animations)
    end

    expandBtn.MouseButton1Click:Connect(function()
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
        expanded = not expanded
        syncBodyHeight(true)
    end)

    -- The clip's own height animation also changes the row's AbsoluteSize.
    local measuredWidth = contentWidth()
    instance.own(row, row:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        local width = contentWidth()
        if width == measuredWidth then return end
        measuredWidth = width
        syncBodyHeight(false)
    end))

    syncBodyHeight(false)

    local self = setmetatable({
        _row = row,
        _head = head,
        _titleLabel = titleLabel,
        _bodyLabel = bodyControl,
        _bodyClip = bodyClip,
        _badgeLabel = badgeLabel,
        _expandBtn = expandBtn,
        _style = resolved,
        _props = props,
        _syncBodyHeight = syncBodyHeight,
        _syncTitleSizing = syncTitleSizing,
        _setExpanded = function(state: boolean)
            expanded = state == true
            syncBodyHeight(true)
        end,
    }, paragraph)

    return self
end

function paragraph:SetTitle(text: string)
    self._titleLabel.Text = tostring(text or "")
end

function paragraph:SetText(text: string)
    self._bodyLabel.Text = tostring(text or "")
    if self._syncBodyHeight then
        self._syncBodyHeight(false)
    end
end

function paragraph:SetBadge(text: string?)
    if self._badgeLabel then
        local show = typeof(text) == "string" and text ~= ""
        if show then
            self._badgeLabel.Text = text :: string
            self._badgeLabel.Visible = true
        else
            self._badgeLabel.Visible = false
        end
        if self._syncTitleSizing then
            self._syncTitleSizing(show)
        end
    end
end

function paragraph:SetExpanded(state: boolean)
    if self._setExpanded then
        self._setExpanded(state)
    end
end

return paragraph
