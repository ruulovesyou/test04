--!strict
-- src/components/dropdown.lua
-- Scaled V18 Single Select (.drop) & Multi-Select (.multi + chips) with 300px searchable popover

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local dropdown = {}
dropdown.__index = dropdown

function dropdown.new(parentGroup: any, props: { [string]: any })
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
            TextSize = window:_fontSize(0),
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
            TextSize = window:_fontSize(-2),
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
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            LayoutOrder = 2,
            Parent = row,
        }) :: TextButton
        instance.corner(trigger, style.Radii.Input)
        local mTrigStroke = instance.stroke(trigger, tb:get("border"), 1, style.Alpha.Border)
        tb:bind(mTrigStroke, "Color", "border")
        instance.padding(trigger, 6, 26, 6, 6)
        instance.attachHover(trigger, tb, "input", "hover", nil, runtime, function()
            return window._animations
        end)

        chipsFlow = instance.create("Frame", {
            Name = "Chips",
            Size = UDim2.new(1, 0, 0, 24),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = trigger,
        }) :: Frame
        local chipsLayout = instance.list(chipsFlow, {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 5),
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })
        pcall(function()
            (chipsLayout :: any).Wraps = true
        end)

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
            TextSize = window:_fontSize(0),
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
        local sTrigStroke = instance.stroke(trigger, tb:get("border"), 1, style.Alpha.Border)
        tb:bind(sTrigStroke, "Color", "border")
        instance.padding(trigger, 0, 24, 0, 9)
        instance.attachHover(trigger, tb, "input", "hover", nil, runtime, function()
            return window._animations
        end)

        singleValueLabel = instance.create("TextLabel", {
            Name = "ValueText",
            Text = tostring(registry:get(flag)),
            Font = Enum.Font.GothamMedium,
            TextSize = window:_fontSize(-2),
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

        window._layoutSignal:Connect(function()
            row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
        end)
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
                    Text = "Select options...",
                    Font = Enum.Font.Gotham,
                    TextSize = window:_fontSize(-2),
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(130, 24),
                    Parent = chipsFlow,
                })
                tb:bind(placeholder, "TextColor3", "muted")
            else
                for idx, item in ipairs(list) do
                    local chip = instance.create("TextLabel", {
                        Name = "Chip_" .. tostring(idx),
                        Text = item,
                        Font = Enum.Font.GothamMedium,
                        TextSize = window:_fontSize(-2),
                        TextColor3 = tb:get("text"),
                        BackgroundColor3 = tb:get("hover"),
                        BorderSizePixel = 0,
                        AutomaticSize = Enum.AutomaticSize.X,
                        Size = UDim2.fromOffset(0, 24),
                        LayoutOrder = idx,
                        Parent = chipsFlow,
                    })
                    instance.corner(chip, 4)
                    instance.padding(chip, 0, 8, 0, 8)
                    tb:bind(chip, "BackgroundColor3", "hover")
                    tb:bind(chip, "TextColor3", "text")
                end
            end
        elseif singleValueLabel then
            singleValueLabel.Text = tostring(val or "")
        end
    end

    local function openPopover()
        local showSearch = (#self._options > 7)
        local compactMenu = (not isMulti) and (not showSearch)
        local triggerW = trigger.AbsoluteSize.X / math.max(0.5, window._scale or 1)
        local popW = if compactMenu then math.max(176, math.round(triggerW)) else 300
        local rowCount = math.min(7, math.max(1, #self._options))
        local popH = if compactMenu
            then (rowCount * 34 + 14)
            else math.min(316, (if showSearch then 100 else 64) + rowCount * 34 + (if isMulti then 36 else 0))

        window._popover:Open(titleText, trigger, "drop_" .. flag, popW, popH, function(body)
            local filterBox: TextBox? = nil
            if showSearch then
                filterBox = instance.create("TextBox", {
                    Name = "Filter",
                    Text = "",
                    PlaceholderText = "Search options...",
                    Font = Enum.Font.Gotham,
                    TextSize = style.Text.Label,
                    TextColor3 = tb:get("text"),
                    PlaceholderColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    BackgroundColor3 = tb:get("input"),
                    Size = UDim2.new(1, 0, 0, 32),
                    LayoutOrder = 1,
                    ZIndex = 32,
                    Parent = body,
                }) :: TextBox
                instance.corner(filterBox :: TextBox, style.Radii.Input)
                instance.padding(filterBox :: TextBox, 0, 9, 0, 9)
                tb:bind(filterBox :: TextBox, "BackgroundColor3", "input")
                tb:bind(filterBox :: TextBox, "TextColor3", "text")
                tb:bind(filterBox :: TextBox, "PlaceholderColor3", "muted")
            end

            local optsHolder = instance.create("Frame", {
                Name = "OptionsList",
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 2,
                ZIndex = 32,
                Parent = body,
            })
            instance.list(optsHolder, { Padding = UDim.new(0, 2) })

            local function renderOpts()
                for _, ch in ipairs(optsHolder:GetChildren()) do
                    if ch:IsA("GuiObject") then ch:Destroy() end
                end
                local q = if filterBox then filterBox.Text:lower() else ""
                local current = registry:get(flag)
                local shown = 0

                for idx, opt in ipairs(self._options) do
                    if q == "" or opt:lower():find(q, 1, true) then
                        shown += 1
                        local selected = if isMulti
                            then (typeof(current) == "table" and table.find(current, opt) ~= nil)
                            else (current == opt)

                        local optBtn = instance.create("TextButton", {
                            Name = "Opt_" .. tostring(idx),
                            Text = "",
                            AutoButtonColor = false,
                            BackgroundColor3 = if selected then tb:get("hover") else tb:get("pop"),
                            BackgroundTransparency = if selected then 0 else 1,
                            Size = UDim2.new(1, 0, 0, 32),
                            LayoutOrder = idx,
                            ZIndex = 33,
                            Parent = optsHolder,
                        })
                        instance.corner(optBtn, 4)
                        instance.padding(optBtn, 0, 9, 0, 9)
                        instance.attachHover(optBtn, tb, "transparent", "hover", function()
                            local cur = registry:get(flag)
                            return if isMulti
                                then (typeof(cur) == "table" and table.find(cur, opt) ~= nil)
                                else (cur == opt)
                        end, runtime, function() return window._animations end)

                        local textOffset = 0
                        if isMulti then
                            textOffset = 24
                            local box = instance.create("Frame", {
                                Size = UDim2.fromOffset(16, 16),
                                Position = UDim2.new(0, 0, 0.5, -8),
                                BackgroundColor3 = if selected then tb:get("accent") else tb:get("input"),
                                BorderSizePixel = 0,
                                ZIndex = 34,
                                Parent = optBtn,
                            })
                            instance.corner(box, 3)
                            instance.stroke(box, tb:get("muted"), 1, 0.4)
                            if selected then
                                local chk = icons.create("check", {
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    Size = UDim2.fromOffset(12, 12),
                                    ImageColor3 = tb:get("ink"),
                                    ZIndex = 35,
                                    Parent = box,
                                })
                                if chk then tb:bind(chk, "ImageColor3", "ink") end
                            end
                        end

                        local oLbl = instance.create("TextLabel", {
                            Text = opt,
                            Font = if selected then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                            TextSize = 13,
                            TextColor3 = tb:get("text"),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            BackgroundTransparency = 1,
                            Position = UDim2.fromOffset(textOffset, 0),
                            Size = UDim2.new(1, -(textOffset + 20), 1, 0),
                            ZIndex = 34,
                            Parent = optBtn,
                        })
                        tb:bind(oLbl, "TextColor3", "text")

                        if not isMulti and selected then
                            local chk = icons.create("check", {
                                Size = UDim2.fromOffset(15, 15),
                                Position = UDim2.new(1, -15, 0.5, -7),
                                ZIndex = 34,
                                Parent = optBtn,
                            })
                            if chk then tb:bind(chk, "ImageColor3", "text") end
                        end

                        optBtn.MouseButton1Click:Connect(function()
                            if isMulti then
                                local cur = registry:get(flag)
                                local nextList = if typeof(cur) == "table" then table.clone(cur) else {}
                                local existing = table.find(nextList, opt)
                                if existing then table.remove(nextList, existing) else table.insert(nextList, opt) end
                                registry:set(flag, nextList)
                                renderOpts()
                            else
                                registry:set(flag, opt)
                                window._popover:Close()
                            end
                        end)
                    end
                end

                if shown == 0 then
                    local empty = instance.create("TextLabel", {
                        Text = "No matches.",
                        Font = Enum.Font.Gotham,
                        TextSize = 13,
                        TextColor3 = tb:get("muted"),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 32),
                        ZIndex = 33,
                        Parent = optsHolder,
                    })
                    instance.padding(empty, 0, 9, 0, 9)
                end
            end

            if filterBox then
                filterBox:GetPropertyChangedSignal("Text"):Connect(renderOpts)
            end
            renderOpts()

            if isMulti then
                local foot = instance.create("Frame", {
                    Name = "Footer",
                    Size = UDim2.new(1, 0, 0, 30),
                    BackgroundTransparency = 1,
                    LayoutOrder = 3,
                    ZIndex = 32,
                    Parent = body,
                })

                local allBtn = instance.create("TextButton", {
                    Text = "Select all",
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = tb:get("text"),
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(76, 26),
                    Position = UDim2.new(0, 0, 0.5, -13),
                    ZIndex = 33,
                    Parent = foot,
                })
                instance.corner(allBtn, 4)
                instance.attachHover(allBtn, tb, "transparent", "hover", nil, runtime, function() return window._animations end)

                local clearBtn = instance.create("TextButton", {
                    Text = "Clear",
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = tb:get("muted"),
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(54, 26),
                    Position = UDim2.new(0, 80, 0.5, -13),
                    ZIndex = 33,
                    Parent = foot,
                })
                instance.corner(clearBtn, 4)
                instance.attachHover(clearBtn, tb, "transparent", "hover", nil, runtime, function() return window._animations end)

                local doneBtn = instance.create("TextButton", {
                    Text = "Done",
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = tb:get("text"),
                    BackgroundColor3 = tb:get("input"),
                    Size = UDim2.fromOffset(64, 26),
                    Position = UDim2.new(1, -64, 0.5, -13),
                    ZIndex = 33,
                    Parent = foot,
                })
                instance.corner(doneBtn, 4)
                instance.attachHover(doneBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

                allBtn.MouseButton1Click:Connect(function()
                    registry:set(flag, table.clone(self._options))
                    renderOpts()
                end)
                clearBtn.MouseButton1Click:Connect(function()
                    registry:set(flag, {})
                    renderOpts()
                end)
                doneBtn.MouseButton1Click:Connect(function()
                    window._popover:Close()
                end)
            end
        end, nil, { hideHeader = compactMenu, hideScrollbar = compactMenu })
    end

    trigger.MouseButton1Click:Connect(openPopover)
    registry:on(flag, function(val, old)
        paintTrigger()
        self._callback(val, old)
    end)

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
