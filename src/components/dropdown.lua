--!strict
-- src/components/dropdown.lua
-- SubUI V19 Component B (Single Select) & Component D (Multi-Select)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local dropdown = {}
dropdown.__index = dropdown

-- Reusable Component B primitive (also invoked as nested overlay from Component C Feature Settings)
function dropdown.openSingleMenu(
    window: any,
    anchor: GuiObject,
    titleText: string,
    kindKey: string,
    options: { string },
    getValue: () -> string,
    onSelect: (opt: string) -> (),
    nested: boolean?
)
    local tb = window._themeBinder
    local showSearch = (#options >= 5)
    local compactMenu = not showSearch
    local visibleRows = math.min(5, math.max(1, #options))
    local popH = if compactMenu
        then (visibleRows * 32 + 16)
        else math.min(266, 76 + visibleRows * 32)

    local keyConn: RBXScriptConnection? = nil
    local function cleanup()
        if keyConn then
            keyConn:Disconnect()
            keyConn = nil
        end
    end

    window._popover:Open(titleText, anchor, kindKey, 175, popH, function(body: ScrollingFrame)
        local filterBox: TextBox? = nil
        if showSearch then
            filterBox = instance.create("TextBox", {
                Name = "Filter",
                Text = "",
                PlaceholderText = "Search...",
                Font = Enum.Font.Gotham,
                TextSize = 12,
                TextColor3 = tb:get("text"),
                PlaceholderColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                BackgroundColor3 = tb:get("filledSection"),
                Size = UDim2.new(1, 0, 0, 28),
                LayoutOrder = 1,
                ZIndex = 65,
                Parent = body,
            }) :: TextBox
            instance.corner(filterBox :: TextBox, 6)
            instance.padding(filterBox :: TextBox, 0, 8, 0, 8)
            tb:bind(filterBox :: TextBox, "BackgroundColor3", "filledSection")
            tb:bind(filterBox :: TextBox, "TextColor3", "text")
            tb:bind(filterBox :: TextBox, "PlaceholderColor3", "muted")
        end

        local optsHolder = instance.create("Frame", {
            Name = "OptionsList",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            ZIndex = 65,
            Parent = body,
        })
        instance.list(optsHolder, { Padding = UDim.new(0, 0) })

        local visibleBtns: { { btn: TextButton, opt: string } } = {}
        local focusIdx = 0

        local function paintFocus()
            local cur = getValue()
            for idx, item in ipairs(visibleBtns) do
                local isFocused = (idx == focusIdx)
                local isSel = (cur == item.opt)
                item.btn.BackgroundColor3 = tb:get("hover")
                item.btn.BackgroundTransparency = if isFocused then 0.35 else 1
                local lbl = item.btn:FindFirstChild("OptLabel")
                if lbl and lbl:IsA("TextLabel") then
                    lbl.TextColor3 = if isSel or isFocused then tb:get("text") else tb:get("muted")
                end
            end
        end

        local function renderOpts()
            table.clear(visibleBtns)
            focusIdx = 0
            for _, ch in ipairs(optsHolder:GetChildren()) do
                if ch:IsA("GuiObject") then ch:Destroy() end
            end

            local q = if filterBox then filterBox.Text:lower() else ""
            local current = getValue()

            for idx, opt in ipairs(options) do
                if q == "" or opt:lower():find(q, 1, true) then
                    local selected = (current == opt)

                    -- Transparent resting row, 32px height, 2px white left side indicator, no permanent selected bg, no checkmark
                    local optBtn = instance.create("TextButton", {
                        Name = "Opt_" .. tostring(idx),
                        Text = "",
                        AutoButtonColor = false,
                        BackgroundColor3 = tb:get("hover"),
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 32),
                        LayoutOrder = idx,
                        ZIndex = 66,
                        Parent = optsHolder,
                    }) :: TextButton
                    instance.corner(optBtn, 6)
                    instance.padding(optBtn, 0, 8, 0, 10)

                    local sideBar = instance.create("Frame", {
                        Name = "SideIndicator",
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = UDim2.new(0, -8, 0.5, 0),
                        Size = UDim2.fromOffset(2, 16),
                        BackgroundColor3 = tb:get("accent"),
                        BackgroundTransparency = if selected then 0 else 1,
                        BorderSizePixel = 0,
                        ZIndex = 67,
                        Parent = optBtn,
                    })
                    instance.corner(sideBar, 1)

                    local oLbl = instance.create("TextLabel", {
                        Name = "OptLabel",
                        Text = opt,
                        Font = if selected then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                        TextSize = 13,
                        TextColor3 = if selected then tb:get("text") else tb:get("muted"),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(2, 0),
                        Size = UDim2.new(1, -2, 1, 0),
                        ZIndex = 67,
                        Parent = optBtn,
                    }) :: TextLabel

                    table.insert(visibleBtns, { btn = optBtn, opt = opt })
                    local myVIdx = #visibleBtns

                    optBtn.MouseEnter:Connect(function()
                        focusIdx = myVIdx
                        paintFocus()
                    end)
                    optBtn.MouseLeave:Connect(function()
                        if focusIdx == myVIdx then
                            focusIdx = 0
                            paintFocus()
                        end
                    end)
                    optBtn.MouseButton1Click:Connect(function()
                        onSelect(opt)
                        if nested then
                            window._popover:CloseTop()
                        else
                            window._popover:Close()
                        end
                    end)
                end
            end

            if #visibleBtns == 0 then
                local empty = instance.create("TextLabel", {
                    Text = "No matching options",
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 32),
                    ZIndex = 66,
                    Parent = optsHolder,
                })
                instance.padding(empty, 0, 8, 0, 8)
            end
        end

        if filterBox then
            filterBox:GetPropertyChangedSignal("Text"):Connect(renderOpts)
        end
        renderOpts()

        if runtime.UserInputService then
            keyConn = runtime.UserInputService.InputBegan:Connect(function(input, gp)
                if not window._popover:CanInteract(body) then return end
                if input.UserInputType ~= Enum.UserInputType.Keyboard or #visibleBtns == 0 then return end
                if input.KeyCode == Enum.KeyCode.Down then
                    focusIdx = if focusIdx >= #visibleBtns then 1 else focusIdx + 1
                    paintFocus()
                elseif input.KeyCode == Enum.KeyCode.Up then
                    focusIdx = if focusIdx <= 1 then #visibleBtns else focusIdx - 1
                    paintFocus()
                elseif input.KeyCode == Enum.KeyCode.Return and focusIdx >= 1 and visibleBtns[focusIdx] then
                    onSelect(visibleBtns[focusIdx].opt)
                    if nested then
                        window._popover:CloseTop()
                    else
                        window._popover:Close()
                    end
                end
            end)
        end
    end, cleanup, {
        hideHeader = compactMenu,
        hideScrollbar = false,
        nested = nested == true,
        dimTransparency = 0.75, -- 25% dimming
        duration = 0.27, -- 270ms
        animType = "slide",
        gap = 16,
        placement = "adaptive_below",
        cornerRadius = 14,
    })
end

function dropdown.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Dropdown")
    local titleText = props.Title or props.title or props.Name or props.name or "Dropdown"
    local options = props.Options or props.options or {}
    local isMulti = props.Multi == true or props.multi == true
    local defaultVal = props.Default or props.default or (if isMulti then {} else (options[1] or ""))
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = if isMulti then "multi" else "select",
        default = defaultVal,
        options = options,
    })

    local row: Frame
    local trigger: TextButton
    local countLabel: TextLabel? = nil
    local chipsFlow: Frame? = nil
    local singleValueLabel: TextLabel? = nil

    if isMulti then
        row = instance.create("Frame", {
            Name = flag .. "_Row",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = parentGroup._container,
        }) :: Frame
        instance.corner(row, style.Radii.Control)
        instance.padding(row, 6, 8, 6, 8)
        instance.list(row, { Padding = UDim.new(0, 6) })
        instance.attachRowHover(row, tb, runtime, function() return window._animations end)

        local head = instance.create("Frame", {
            Name = "Head",
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Parent = row,
        })

        local leadIcon = icons.create(iconInput, {
            Name = "RowIcon",
            Size = UDim2.fromOffset(15, 15),
            Position = UDim2.new(0, 0, 0.5, -7),
            Parent = head,
        })
        if leadIcon and not isCustomIcon then
            tb:bind(leadIcon, "ImageColor3", "muted")
        end
        local textLeft = if leadIcon then 22 else 0

        local lbl = instance.create("TextLabel", {
            Name = "Label",
            Text = titleText,
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.Label,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(textLeft, 0),
            Size = UDim2.new(0.65, -textLeft, 1, 0),
            Parent = head,
        })
        tb:bind(lbl, "TextColor3", "text")

        countLabel = instance.create("TextLabel", {
            Name = "Count",
            Text = "0 selected",
            Font = Enum.Font.Gotham,
            TextSize = style.Text.Meta,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.65, 0),
            Size = UDim2.fromScale(0.35, 1),
            Parent = head,
        }) :: TextLabel
        tb:bind(countLabel, "TextColor3", "muted")

        trigger = instance.create("TextButton", {
            Name = "MultiTrigger",
            Text = "",
            AutoButtonColor = false,
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            ClipsDescendants = true,
            LayoutOrder = 2,
            Parent = row,
        }) :: TextButton
        instance.corner(trigger, style.Radii.Input)
        instance.padding(trigger, 4, 26, 4, 6)
        instance.attachHover(trigger, tb, "input", "hover", nil, runtime, function()
            return window._animations
        end)

        chipsFlow = instance.create("Frame", {
            Name = "Chips",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Parent = trigger,
        }) :: Frame
        instance.list(chipsFlow, {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 4),
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local chev = icons.create("chevron-down", {
            Name = "Chevron",
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(1, 6, 0.5, -7),
            Parent = trigger,
        })
        if chev then tb:bind(chev, "ImageColor3", "muted") end
    else
        row = instance.create("Frame", {
            Name = flag .. "_Row",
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
            Text = titleText,
            TextColor3 = tb:get("text"),
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.Label,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(textLeft, 0),
            Size = UDim2.new(1, -(textLeft + 154), 1, 0),
            Parent = row,
        })
        tb:bind(label, "TextColor3", "text")

        trigger = instance.create("TextButton", {
            Name = "Trigger",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(146, 28),
            Position = UDim2.new(1, -146, 0.5, -14),
            Parent = row,
        }) :: TextButton
        instance.corner(trigger, style.Radii.Input)
        instance.padding(trigger, 0, 24, 0, 9)
        instance.attachHover(trigger, tb, "input", "hover", nil, runtime, function()
            return window._animations
        end)

        singleValueLabel = instance.create("TextLabel", {
            Name = "ValueText",
            Text = tostring(registry:get(flag)),
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.Meta,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = trigger,
        }) :: TextLabel
        tb:bind(singleValueLabel, "TextColor3", "text")

        local chev = icons.create("chevron-down", {
            Name = "Chevron",
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(1, 5, 0.5, -7),
            Parent = trigger,
        })
        if chev then tb:bind(chev, "ImageColor3", "muted") end

instance.own(row, window._layoutSignal:Connect(function()
            row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
        end))
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = row,
        _isMulti = isMulti,
        _trigger = trigger,
        _options = options,
        _callback = props.Callback or props.callback or function() end,
    }, dropdown)

    local function paintTrigger()
        local val = registry:get(flag)
        if isMulti and chipsFlow and countLabel then
            local list: { string } = if typeof(val) == "table" then val else {}
            countLabel.Text = tostring(#list) .. " selected"
            for _, ch in ipairs(chipsFlow:GetChildren()) do
                if ch:IsA("GuiObject") then ch:Destroy() end
            end
            if #list == 0 then
                local placeholder = instance.create("TextLabel", {
                    Text = "Select options",
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(130, 22),
                    Parent = chipsFlow,
                })
                tb:bind(placeholder, "TextColor3", "muted")
            else
                -- Compact chips with +N overflow counter so chips never overlap chevron
                local availW = math.max(120, (trigger.AbsoluteSize.X / math.max(0.5, window._scale or 1)) - 34)
                local usedW = 0
                local shownCount = 0
                for idx, item in ipairs(list) do
                    local estW = math.min(92, (#item * 7) + 16)
                    local reserveMore = if idx < #list then 34 else 0
                    if shownCount == 0 or (usedW + estW + reserveMore <= availW) then
                        usedW += estW + 4
                        shownCount += 1
                        local chip = instance.create("TextLabel", {
                            Name = "Chip_" .. tostring(idx),
                            Text = item,
                            Font = Enum.Font.GothamMedium,
                            TextSize = 11,
                            TextColor3 = tb:get("text"),
                            BackgroundColor3 = tb:get("selectionChip"),
                            BorderSizePixel = 0,
                            AutomaticSize = Enum.AutomaticSize.X,
                            Size = UDim2.fromOffset(0, 22),
                            LayoutOrder = idx,
                            Parent = chipsFlow,
                        })
                        instance.corner(chip, 5)
                        instance.padding(chip, 0, 7, 0, 7)
                        tb:bind(chip, "BackgroundColor3", "selectionChip")
                        tb:bind(chip, "TextColor3", "text")
                    else
                        break
                    end
                end
                local remaining = #list - shownCount
                if remaining > 0 then
                    local moreChip = instance.create("TextLabel", {
                        Name = "OverflowChip",
                        Text = "+" .. tostring(remaining),
                        Font = Enum.Font.GothamBold,
                        TextSize = 11,
                        TextColor3 = tb:get("text"),
                        BackgroundColor3 = tb:get("selected"),
                        BorderSizePixel = 0,
                        AutomaticSize = Enum.AutomaticSize.X,
                        Size = UDim2.fromOffset(0, 22),
                        LayoutOrder = 999,
                        Parent = chipsFlow,
                    })
                    instance.corner(moreChip, 5)
                    instance.padding(moreChip, 0, 7, 0, 7)
                    tb:bind(moreChip, "BackgroundColor3", "selected")
                    tb:bind(moreChip, "TextColor3", "text")
                end
            end
        elseif singleValueLabel then
            singleValueLabel.Text = tostring(val or "")
        end
    end

    local function openPopover()
        if not isMulti then
            dropdown.openSingleMenu(
                window,
                trigger,
                titleText,
                "drop_" .. flag,
                self._options,
                function() return tostring(registry:get(flag)) end,
                function(opt) registry:set(flag, opt) end,
                false
            )
            return
        end

        -- Component D — Multi-Select (175px, 14px radius, 32px rows, 0px gap, 25% dim, 270ms slide+fade, search >= 5, Clear all + Done)
        local showSearch = (#self._options >= 5)
        local visibleRows = math.min(5, math.max(1, #self._options))
        local popH = math.min(316, (if showSearch then 104 else 70) + visibleRows * 32)

        window._popover:Open(titleText, trigger, "multi_" .. flag, 175, popH, function(body)
            local filterBox: TextBox? = nil
            if showSearch then
                filterBox = instance.create("TextBox", {
                    Name = "Filter",
                    Text = "",
                    PlaceholderText = "Search...",
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextColor3 = tb:get("text"),
                    PlaceholderColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    BackgroundColor3 = tb:get("filledSection"),
                    Size = UDim2.new(1, 0, 0, 28),
                    LayoutOrder = 1,
                    ZIndex = 65,
                    Parent = body,
                }) :: TextBox
                instance.corner(filterBox :: TextBox, 6)
                instance.padding(filterBox :: TextBox, 0, 8, 0, 8)
                tb:bind(filterBox :: TextBox, "BackgroundColor3", "filledSection")
                tb:bind(filterBox :: TextBox, "TextColor3", "text")
                tb:bind(filterBox :: TextBox, "PlaceholderColor3", "muted")
            end

            local optsHolder = instance.create("Frame", {
                Name = "OptionsList",
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 2,
                ZIndex = 65,
                Parent = body,
            })
            instance.list(optsHolder, { Padding = UDim.new(0, 0) })

            local rowItems: { { opt: string, box: Frame, stroke: UIStroke?, chk: ImageLabel?, label: TextLabel } } = {}

            local function syncRowChecks()
                local current = registry:get(flag)
                for _, item in ipairs(rowItems) do
                    local selected = typeof(current) == "table" and table.find(current, item.opt) ~= nil
                    item.box.BackgroundColor3 = if selected then tb:get("accent") else tb:get("filledSection")
                    if item.stroke then
                        item.stroke.Transparency = if selected then 1 else 0.45
                    end
                    if item.chk then
                        item.chk.Visible = selected
                    end
                    item.label.Font = if selected then Enum.Font.GothamBold else Enum.Font.GothamMedium
                    item.label.TextColor3 = if selected then tb:get("text") else tb:get("muted")
                end
            end

            local function renderOpts()
                table.clear(rowItems)
                for _, ch in ipairs(optsHolder:GetChildren()) do
                    if ch:IsA("GuiObject") then ch:Destroy() end
                end
                local q = if filterBox then filterBox.Text:lower() else ""
                local current = registry:get(flag)
                local shown = 0

                for idx, opt in ipairs(self._options) do
                    if q == "" or opt:lower():find(q, 1, true) then
                        shown += 1
                        local selected = typeof(current) == "table" and table.find(current, opt) ~= nil

                        local optBtn = instance.create("TextButton", {
                            Name = "Opt_" .. tostring(idx),
                            Text = "",
                            AutoButtonColor = false,
                            BackgroundColor3 = tb:get("hover"),
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, 32),
                            LayoutOrder = idx,
                            ZIndex = 66,
                            Parent = optsHolder,
                        }) :: TextButton
                        instance.corner(optBtn, 6)
                        instance.padding(optBtn, 0, 8, 0, 8)
                        instance.attachRowHover(optBtn, tb, runtime, function() return window._animations end)

                        -- Left-aligned checkbox: white filled + dark check when selected, dark + subtle outline when unselected
                        local box = instance.create("Frame", {
                            Size = UDim2.fromOffset(16, 16),
                            Position = UDim2.new(0, 0, 0.5, -8),
                            BackgroundColor3 = if selected then tb:get("accent") else tb:get("filledSection"),
                            BorderSizePixel = 0,
                            ZIndex = 67,
                            Parent = optBtn,
                        }) :: Frame
                        instance.corner(box, 4)
                        local boxStroke = instance.stroke(box, tb:get("muted"), 1, if selected then 1 else 0.45)
                        local chk = icons.create("check", {
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Position = UDim2.fromScale(0.5, 0.5),
                            Size = UDim2.fromOffset(11, 11),
                            ImageColor3 = tb:get("ink"),
                            Visible = selected,
                            ZIndex = 68,
                            Parent = box,
                        })
                        if chk then tb:bind(chk, "ImageColor3", "ink") end

                        local oLbl = instance.create("TextLabel", {
                            Text = opt,
                            Font = if selected then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                            TextSize = 13,
                            TextColor3 = if selected then tb:get("text") else tb:get("muted"),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            BackgroundTransparency = 1,
                            Position = UDim2.fromOffset(24, 0),
                            Size = UDim2.new(1, -24, 1, 0),
                            ZIndex = 67,
                            Parent = optBtn,
                        }) :: TextLabel

                        table.insert(rowItems, { opt = opt, box = box, stroke = boxStroke, chk = chk, label = oLbl })

                        optBtn.MouseButton1Click:Connect(function()
                            local cur = registry:get(flag)
                            local nextList = if typeof(cur) == "table" then table.clone(cur) else {}
                            local existing = table.find(nextList, opt)
                            if existing then table.remove(nextList, existing) else table.insert(nextList, opt) end
                            registry:set(flag, nextList)
                            syncRowChecks()
                        end)
                    end
                end

                if shown == 0 then
                    local empty = instance.create("TextLabel", {
                        Text = "No matching options",
                        Font = Enum.Font.Gotham,
                        TextSize = 12,
                        TextColor3 = tb:get("muted"),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 32),
                        ZIndex = 66,
                        Parent = optsHolder,
                    })
                    instance.padding(empty, 0, 8, 0, 8)
                end
            end

            if filterBox then
                filterBox:GetPropertyChangedSignal("Text"):Connect(renderOpts)
            end
            renderOpts()

            -- Footer: Clear all + Done
            local foot = instance.create("Frame", {
                Name = "Footer",
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                ZIndex = 65,
                Parent = body,
            })

            local clearBtn = instance.create("TextButton", {
                Name = "ClearAllBtn",
                Text = "Clear all",
                AutoButtonColor = false,
                Font = Enum.Font.GothamMedium,
                TextSize = 11,
                TextColor3 = tb:get("muted"),
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(64, 24),
                Position = UDim2.new(0, 2, 0.5, -12),
                ZIndex = 66,
                Parent = foot,
            })
            tb:bind(clearBtn, "TextColor3", "muted")
            clearBtn.MouseButton1Click:Connect(function()
                registry:set(flag, {})
                syncRowChecks()
            end)

            local doneBtn = instance.create("TextButton", {
                Name = "DoneBtn",
                Text = "Done",
                AutoButtonColor = false,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                TextColor3 = tb:get("ink"),
                BackgroundColor3 = tb:get("accent"),
                Size = UDim2.fromOffset(56, 24),
                Position = UDim2.new(1, -56, 0.5, -12),
                ZIndex = 66,
                Parent = foot,
            })
            instance.corner(doneBtn, 6)
            tb:bind(doneBtn, "TextColor3", "ink")
            tb:bind(doneBtn, "BackgroundColor3", "accent")
            doneBtn.MouseButton1Click:Connect(function()
                window._popover:Close()
            end)
        end, nil, {
            hideHeader = true,
            hideScrollbar = false,
            dimTransparency = 0.75, -- 25% dimming
            duration = 0.27, -- 270ms
            animType = "slide",
            gap = 0, -- edge-to-edge placement
            placement = "adaptive_below",
            cornerRadius = 14,
        })
    end

    trigger.MouseButton1Click:Connect(openPopover)
instance.own(row, registry:on(flag, function(val, old, meta)
        paintTrigger()
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    paintTrigger()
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
    self._window._registry:set(self._flag, nextDefault)
end

function dropdown:Set(val: any) self._window._registry:set(self._flag, val) end
function dropdown:Get(): any return self._window._registry:get(self._flag) end

return dropdown
