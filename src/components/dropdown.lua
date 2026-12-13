--!strict
-- src/components/dropdown.lua
-- SubUI V19 upgraded inline Dropdown (Single & Multi-Select, 35% field, 135% wide menu, radio indicators, 240ms Sine InOut scale+fade)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local componentSettings = require(script.Parent.componentSettings)

local dropdown = {}
dropdown.__index = dropdown

local function normalizePriority(value: any, options: { string }): { string }
    local valid = {}
    for _, option in ipairs(options) do valid[option] = true end
    local result = {}
    local seen = {}
    if typeof(value) == "table" then
        for _, item in ipairs(value) do
            local option = tostring(item)
            if valid[option] and not seen[option] then
                seen[option] = true
                table.insert(result, option)
            end
        end
    end
    return result
end

local function sameOrder(a: { string }, b: { string }): boolean
    if #a ~= #b then return false end
    for index = 1, #a do
        if a[index] ~= b[index] then return false end
    end
    return true
end

-- Preserved legacy overlay defaults for opt-in Style = "legacy" compatibility
dropdown.LegacyMenuDefaults = {
    single = {
        gap = 16,
        cornerRadius = 14,
        duration = 0.27,
        animType = "slide",
    },
    multi = {
        gap = 0,
        cornerRadius = 14,
        duration = 0.27,
        animType = "slide",
    },
}

local function buildRadioIndicator(parent: GuiObject, tb: any, selected: boolean, zIndex: number): (Frame, UIStroke, Frame)
    local ring = instance.create("Frame", {
        Name = "RadioIndicator",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = zIndex,
        Parent = parent,
    }) :: Frame
    instance.corner(ring, 6)
    local ringStroke = instance.stroke(ring, if selected then tb:get("text") else tb:get("muted"), 1.2, if selected then 0.1 else 0.45)

    local dot = instance.create("Frame", {
        Name = "RadioDot",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = tb:get("text"),
        BackgroundTransparency = if selected then 0 else 1,
        BorderSizePixel = 0,
        Visible = selected,
        ZIndex = zIndex + 1,
        Parent = ring,
    }) :: Frame
    instance.corner(dot, 3)

    return ring, ringStroke, dot
end

local function computeMenuWidth(window: any, anchor: GuiObject, resolved: { [string]: any }): number
    local scale = math.max(0.5, window._scale or 1)
    local fieldW = if anchor.AbsoluteSize.X > 0 then (anchor.AbsoluteSize.X / scale) else 146
    local mult = if resolved.menuWidth == "match" then 1.0 elseif resolved.menuWidth == "wide" then 1.48 else 1.32
    return math.max(192, math.round(fieldW * mult))
end

local function buildSearchField(body: ScrollingFrame, tb: any, showIcon: boolean): TextBox
    local wrap = instance.create("Frame", {
        Name = "SearchWrap",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        LayoutOrder = 1,
        ZIndex = 65,
        Parent = body,
    }) :: Frame
    instance.corner(wrap, 6)
    instance.padding(wrap, 0, 8, 0, if showIcon then 26 else 8)
    tb:bind(wrap, "BackgroundColor3", "input")

    if showIcon then
        local ic = icons.create("search", {
            Name = "SearchIcon",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, -18, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            ZIndex = 66,
            Parent = wrap,
        })
        if ic then
            tb:bind(ic, "ImageColor3", "muted")
        end
    end

    local filterBox = instance.create("TextBox", {
        Name = "Filter",
        Text = "",
        PlaceholderText = "Search...",
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = tb:get("text"),
        PlaceholderColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 66,
        Parent = wrap,
    }) :: TextBox
    tb:bind(filterBox, "TextColor3", "text")
    tb:bind(filterBox, "PlaceholderColor3", "muted")
    return filterBox
end

-- Reusable Single-Select menu primitive (also invoked as nested overlay from Toggle sub-settings)
function dropdown.openSingleMenu(
    window: any,
    anchor: GuiObject,
    titleText: string,
    kindKey: string,
    options: { string },
    getValue: () -> string,
    onSelect: (opt: string) -> (),
    nested: boolean?,
    styleOverride: { [string]: any }?
)
    local tb = window._themeBinder
    local resolved = styleOverride or cs.resolve(window, "dropdown", nil)
    local isLegacy = (resolved.menuStyle == "legacy")
    local showSearch = if resolved.search == "always"
        then true
        elseif resolved.search == "none" or resolved.search == false then false
        else (#options >= 4)

    local rowH = if resolved.rowHeight == "standard" then 34 else 30
    local maxVisible = if typeof(resolved.menuHeight) == "number" then resolved.menuHeight elseif resolved.menuHeight == "five" then 5 else 5
    local visibleRows = math.min(maxVisible, math.max(1, #options))
    local menuW = computeMenuWidth(window, anchor, resolved)
    local padVal = 6
    local extraH = if showSearch then 34 else 0
    local popH = padVal * 2 + extraH + (visibleRows * rowH) + math.max(0, visibleRows - 1) * 2
    local menuRadius = if isLegacy then dropdown.LegacyMenuDefaults.single.cornerRadius else (if resolved.menuRadius == "none" then 0 else 8)
    local menuGap = if isLegacy then dropdown.LegacyMenuDefaults.single.gap else 4
    local dur = if isLegacy then dropdown.LegacyMenuDefaults.single.duration else cs.resolveDuration(resolved)
    local easeStyleName, easeDirName = cs.resolveEasing(resolved)
    local easeStyle = (Enum.EasingStyle :: any)[easeStyleName] or Enum.EasingStyle.Sine
    local easeDir = (Enum.EasingDirection :: any)[easeDirName] or Enum.EasingDirection.InOut

    local keyConn: RBXScriptConnection? = nil
    local function cleanup()
        if keyConn then
            keyConn:Disconnect()
            keyConn = nil
        end
    end

    window._popover:Open(titleText, anchor, kindKey, menuW, popH, function(body: ScrollingFrame)
        local filterBox: TextBox? = nil
        if showSearch then
            filterBox = buildSearchField(body, tb, resolved.searchIcon ~= "none" and resolved.searchIcon ~= false)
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
        instance.list(optsHolder, { Padding = UDim.new(0, 2) })

        local visibleBtns: { { btn: TextButton, opt: string, label: TextLabel, ringStroke: UIStroke?, dot: Frame? } } = {}
        local focusIdx = 0

        local function paintRows()
            local cur = getValue()
            for idx, item in ipairs(visibleBtns) do
                local isFocused = (idx == focusIdx)
                local isSel = (cur == item.opt)
                if isSel then
                    item.btn.BackgroundColor3 = tb:get("selected")
                    item.btn.BackgroundTransparency = 0
                elseif isFocused then
                    item.btn.BackgroundColor3 = tb:get("hover")
                    item.btn.BackgroundTransparency = 0.45
                else
                    item.btn.BackgroundColor3 = tb:get("hover")
                    item.btn.BackgroundTransparency = 1
                end
                item.label.TextColor3 = if isSel or isFocused then tb:get("text") else tb:get("muted")
                if item.ringStroke then
                    item.ringStroke.Color = if isSel then tb:get("text") else tb:get("muted")
                    item.ringStroke.Transparency = if isSel then 0.1 else 0.45
                end
                if item.dot then
                    item.dot.Visible = isSel
                    item.dot.BackgroundColor3 = tb:get("text")
                    item.dot.BackgroundTransparency = if isSel then 0 else 1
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
                    local optBtn = instance.create("TextButton", {
                        Name = "Opt_" .. tostring(idx),
                        Text = "",
                        AutoButtonColor = false,
                        BackgroundColor3 = if selected then tb:get("selected") else tb:get("hover"),
                        BackgroundTransparency = if selected then 0 else 1,
                        Size = UDim2.new(1, 0, 0, rowH),
                        LayoutOrder = idx,
                        ZIndex = 66,
                        Parent = optsHolder,
                    }) :: TextButton
                    instance.corner(optBtn, 6)
                    instance.padding(optBtn, 0, 8, 0, 8)

                    local showRadio = (resolved.indicator ~= "none" and resolved.indicator ~= false)
                    local ringStroke: UIStroke? = nil
                    local dot: Frame? = nil
                    if showRadio then
                        local _, st, d = buildRadioIndicator(optBtn, tb, selected, 67)
                        ringStroke = st
                        dot = d
                    end

                    local oLbl = instance.create("TextLabel", {
                        Name = "OptLabel",
                        Text = opt,
                        Font = Enum.Font.Gotham,
                        TextSize = 11,
                        TextColor3 = if selected then tb:get("text") else tb:get("muted"),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(0, 0),
                        Size = UDim2.new(1, if showRadio then -18 else 0, 1, 0),
                        ZIndex = 67,
                        Parent = optBtn,
                    }) :: TextLabel

                    table.insert(visibleBtns, { btn = optBtn, opt = opt, label = oLbl, ringStroke = ringStroke, dot = dot })
                    local myVIdx = #visibleBtns

                    optBtn.MouseEnter:Connect(function()
                        focusIdx = myVIdx
                        paintRows()
                    end)
                    optBtn.MouseLeave:Connect(function()
                        if focusIdx == myVIdx then
                            focusIdx = 0
                            paintRows()
                        end
                    end)
                    optBtn.MouseButton1Click:Connect(function()
                        onSelect(opt)
                        if resolved.close ~= "manual" then
                            if nested then
                                window._popover:CloseTop()
                            else
                                window._popover:Close()
                            end
                        else
                            paintRows()
                        end
                    end)
                end
            end

            if #visibleBtns == 0 then
                local empty = instance.create("TextLabel", {
                    Name = "EmptyState",
                    Text = "No matching options",
                    Font = Enum.Font.Gotham,
                    TextSize = 11,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, rowH),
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

        if resolved.keyboard ~= "none" and resolved.keyboard ~= false and runtime.UserInputService then
            keyConn = runtime.UserInputService.InputBegan:Connect(function(input)
                if not window._popover:CanInteract(body) then return end
                if input.UserInputType ~= Enum.UserInputType.Keyboard or #visibleBtns == 0 then return end
                if input.KeyCode == Enum.KeyCode.Down then
                    focusIdx = if focusIdx >= #visibleBtns then 1 else focusIdx + 1
                    paintRows()
                elseif input.KeyCode == Enum.KeyCode.Up then
                    focusIdx = if focusIdx <= 1 then #visibleBtns else focusIdx - 1
                    paintRows()
                elseif input.KeyCode == Enum.KeyCode.Return and focusIdx >= 1 and visibleBtns[focusIdx] then
                    onSelect(visibleBtns[focusIdx].opt)
                    if resolved.close ~= "manual" then
                        if nested then
                            window._popover:CloseTop()
                        else
                            window._popover:Close()
                        end
                    else
                        paintRows()
                    end
                end
            end)
        end
    end, cleanup, {
        hideHeader = true,
        hideScrollbar = (resolved.scrollbar == "none" or resolved.scrollbar == false),
        nested = nested == true,
        dimTransparency = 0.82,
        duration = dur,
        animType = if isLegacy then "slide" else "scale",
        scaleFade = not isLegacy,
        easingStyle = easeStyle,
        easingDirection = easeDir,
        surfaceToken = if resolved.menuSurface == "match" then "panel" else "pop",
        padding = padVal,
        gap = menuGap,
        placement = "adaptive_below",
        cornerRadius = menuRadius,
    })
end

function dropdown.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "dropdown", props)

    local flag = props.Flag or props.flag or (props.Name or props.name or "Dropdown")
    local titleText = props.Title or props.title or props.Name or props.name or "Dropdown"
    local options: { string } = props.Options or props.options or {}
    local isPriority = props.Priority == true or props.priority == true
    local isMulti = isPriority or props.Multi == true or props.multi == true
    local defaultVal: any
    if props.Default ~= nil then
        defaultVal = props.Default
    elseif props.default ~= nil then
        defaultVal = props.default
    elseif isMulti then
        defaultVal = {}
    else
        defaultVal = options[1] or ""
    end

    local descText = props.Description or props.description
    local hasDesc = (not cs.isNone(resolved.desc)) and typeof(descText) == "string" and descText ~= ""
    local placeholderText = props.Placeholder or props.placeholder or "Select option"
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)
    local tweenInfo = cs.makeTweenInfo(resolved)

    registry:register({
        flag = flag,
        type = if isMulti then "multi" else "select",
        default = defaultVal,
        options = options,
        persist = props.Persist ~= false and props.persist ~= false,
    })

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        hoverSurface = false,
        controlHeight = 26,
        controlWidthScale = if typeof(resolved.width) == "number" then resolved.width else nil,
    })

    if hasDesc and resolved.desc == "tooltip" and rowMeta.addHeaderButton then
        local dIconName = if resolved.descIcon == "info" then "info" else "plus"
        local descBtn = rowMeta.addHeaderButton(dIconName, "DescTooltipBtn", function() end)
        if window._tooltip and descBtn then
            window._tooltip:Attach(descBtn, tostring(descText), { trigger = "click" })
        end
    end

    local trigger = instance.create("TextButton", {
        Name = "Trigger",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.new(1, 0, 0, 26),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Parent = rowMeta.controlSlot,
    }) :: TextButton
    instance.corner(trigger, cs.resolveRadius(resolved.fieldRadius, style.Radii.Input))
    instance.padding(trigger, 0, 22, 0, 8)

    local valueLabel = instance.create("TextLabel", {
        Name = "ValueText",
        Text = placeholderText,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = tb:get("text"),
        TextXAlignment = if resolved.alignment == "right" then Enum.TextXAlignment.Right elseif resolved.alignment == "center" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Parent = trigger,
    }) :: TextLabel

    local chev = if resolved.arrow ~= "none" and resolved.arrow ~= false
        then icons.create("chevron-down", {
            Name = "Chevron",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            Position = UDim2.new(1, 11, 0.5, 0),
            Parent = trigger,
        })
        else nil
    if chev then
        tb:bind(chev, "ImageColor3", "muted")
    end

    local showClear = not cs.isNone(resolved.clear)
    local clearBtn: TextButton? = nil
    if showClear then
        clearBtn = instance.create("TextButton", {
            Name = "ClearBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(16, 16),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Visible = false,
            ZIndex = 3,
            Parent = trigger,
        }) :: TextButton
        local xIc = icons.create("x", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10),
            Parent = clearBtn,
        })
        if xIc then
            tb:bind(xIc, "ImageColor3", "muted")
        end
    end

    local row = rowMeta.row
    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = row,
        _rowMeta = rowMeta,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _isMulti = isMulti,
        _isPriority = isPriority,
        _trigger = trigger,
        _valueLabel = valueLabel,
        _clearBtn = clearBtn,
        _options = options,
        _style = resolved,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, dropdown)

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            componentSettings.open(window, rowMeta.gearBtn :: TextButton, flag, titleText, settingsSpec, rowMeta.setSettingsActive)
        end)
    end

    local fieldHovered = false
    local fieldPressed = false

    local function hasSelection(): boolean
        local val = registry:get(flag)
        if isMulti then
            return typeof(val) == "table" and #val > 0
        end
        return typeof(val) == "string" and val ~= ""
    end

    local function paintFieldState(animated: boolean)
        local isLight = cs.isLightTheme(tb)
        local baseCol = cs.resolveColor(tb, resolved.fieldColor, "input", 0)
        local targetCol = baseCol
        if fieldPressed and resolved.press == "dim" then
            targetCol = cs.shiftColor(baseCol, -0.08, isLight)
        elseif fieldHovered and resolved.hover == "field" then
            targetCol = cs.shiftColor(baseCol, 0.08, isLight)
        end
        runtime.tween(trigger, tweenInfo, { BackgroundColor3 = targetCol }, animated and window._animations)
        if clearBtn then
            local canClear = hasSelection() and (resolved.clear == "always" or fieldHovered)
            clearBtn.Visible = canClear
            valueLabel.Size = UDim2.new(1, if canClear then -16 else 0, 1, 0)
        end
    end

    local function paintTrigger()
        local val = registry:get(flag)
        if isMulti then
            local list: { string } = if typeof(val) == "table" then val else {}
            if #list == 0 then
                valueLabel.Text = placeholderText
                valueLabel.TextColor3 = tb:get("muted")
            elseif isPriority then
                valueLabel.Text = tostring(#list) .. " selected"
                valueLabel.TextColor3 = tb:get("text")
            else
                valueLabel.Text = table.concat(list, ", ")
                valueLabel.TextColor3 = tb:get("text")
            end
        else
            local str = if val ~= nil then tostring(val) else ""
            if str == "" then
                valueLabel.Text = placeholderText
                valueLabel.TextColor3 = tb:get("muted")
            else
                valueLabel.Text = str
                valueLabel.TextColor3 = tb:get("text")
            end
        end
        paintFieldState(false)
    end

    trigger.MouseEnter:Connect(function()
        if not instance.isInteractive(row) then return end
        fieldHovered = true
        paintFieldState(true)
    end)
    trigger.MouseLeave:Connect(function()
        fieldHovered = false
        fieldPressed = false
        paintFieldState(true)
    end)
    trigger.InputBegan:Connect(function(inp)
        if not instance.isInteractive(row) then return end
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            fieldPressed = true
            paintFieldState(true)
        end
    end)
    trigger.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            fieldPressed = false
            paintFieldState(true)
        end
    end)

    if clearBtn then
        clearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            if isMulti then
                registry:set(flag, {})
            else
                registry:set(flag, "")
            end
        end)
    end

    local function openPopover()
        if not instance.isInteractive(row) or not window._popover:CanInteract(row) then
            return
        end
        if not isMulti then
            dropdown.openSingleMenu(
                window,
                trigger,
                titleText,
                "drop_" .. flag,
                self._options,
                function() return tostring(registry:get(flag) or "") end,
                function(opt) registry:set(flag, opt) end,
                false,
                resolved
            )
            return
        end

        local isLegacy = (resolved.menuStyle == "legacy")
        local showSearch = if resolved.search == "always"
            then true
            elseif resolved.search == "none" or resolved.search == false then false
            else (#self._options >= 4)
        local showBulk = (resolved.bulk ~= "none" and resolved.bulk ~= false)
        local rowH = if resolved.rowHeight == "standard" then 34 else 30
        local maxVisible = if typeof(resolved.menuHeight) == "number" then resolved.menuHeight else 5
        local visibleRows = math.min(maxVisible, math.max(1, #self._options))
        local menuW = computeMenuWidth(window, trigger, resolved)
        local padVal = 6
        local extraH = (if showSearch then 34 else 0) + (if showBulk then 26 else 0)
        local popH = padVal * 2 + extraH + (visibleRows * rowH) + math.max(0, visibleRows - 1) * 2
        local menuRadius = if isLegacy then dropdown.LegacyMenuDefaults.multi.cornerRadius else (if resolved.menuRadius == "none" then 0 else 8)
        local menuGap = if isLegacy then dropdown.LegacyMenuDefaults.multi.gap else 4
        local dur = if isLegacy then dropdown.LegacyMenuDefaults.multi.duration else cs.resolveDuration(resolved)
        local easeStyleName, easeDirName = cs.resolveEasing(resolved)
        local easeStyle = (Enum.EasingStyle :: any)[easeStyleName] or Enum.EasingStyle.Sine
        local easeDir = (Enum.EasingDirection :: any)[easeDirName] or Enum.EasingDirection.InOut

        local keyConn: RBXScriptConnection? = nil
        local dragConnections: { RBXScriptConnection } = {}
        local dragging = false
        local suppressClick = false
        local dragInput: InputObject? = nil

        local function disconnectDragConnections()
            for _, connection in ipairs(dragConnections) do
                pcall(function() connection:Disconnect() end)
            end
            table.clear(dragConnections)
            dragInput = nil
            dragging = false
        end

        local function cleanupMulti()
            if keyConn then
                keyConn:Disconnect()
                keyConn = nil
            end
            disconnectDragConnections()
        end

        window._popover:Open(titleText, trigger, "multi_" .. flag, menuW, popH, function(body)
            local filterBox: TextBox? = nil
            if showSearch then
                filterBox = buildSearchField(body, tb, resolved.searchIcon ~= "none" and resolved.searchIcon ~= false)
            end

            local rowItems: { { opt: string, btn: TextButton, label: TextLabel, ringStroke: UIStroke?, dot: Frame?, selected: boolean } } = {}
            local focusIdx = 0
            local previewOrder: { string }? = nil
            local optionContainer: Frame? = nil

            local function selectedOrder(): { string }
                return normalizePriority(registry:get(flag), self._options)
            end

            local function mergeVisiblePriority(current: { string }, visibleSelected: { string }): { string }
                local nextOrder = table.clone(current)
                local cursor = 1
                for index, option in ipairs(nextOrder) do
                    if table.find(visibleSelected, option) then
                        nextOrder[index] = visibleSelected[cursor]
                        cursor += 1
                    end
                end
                return nextOrder
            end

            local function syncRows()
                local current = previewOrder or registry:get(flag)
                for idx, item in ipairs(rowItems) do
                    local selected = typeof(current) == "table" and table.find(current, item.opt) ~= nil
                    local isFocused = (idx == focusIdx)
                    if selected then
                        item.btn.BackgroundColor3 = tb:get("selected")
                        item.btn.BackgroundTransparency = 0
                    elseif isFocused then
                        item.btn.BackgroundColor3 = tb:get("hover")
                        item.btn.BackgroundTransparency = 0.45
                    else
                        item.btn.BackgroundColor3 = tb:get("hover")
                        item.btn.BackgroundTransparency = 1
                    end
                    item.label.TextColor3 = if selected or isFocused then tb:get("text") else tb:get("muted")
                    if item.ringStroke then
                        item.ringStroke.Color = if selected then tb:get("text") else tb:get("muted")
                        item.ringStroke.Transparency = if selected then 0.1 else 0.45
                    end
                    if item.dot then
                        item.dot.Visible = selected
                        item.dot.BackgroundColor3 = tb:get("text")
                        item.dot.BackgroundTransparency = if selected then 0 else 1
                    end
                    if self._isPriority then
                        local rank = if typeof(current) == "table" then table.find(current, item.opt) else nil
                        item.label.Text = if rank then tostring(rank) .. ". " .. item.opt else item.opt
                    end
                end
            end

            if showBulk then
                local bulkBar = instance.create("Frame", {
                    Name = "BulkActions",
                    Size = UDim2.new(1, 0, 0, 22),
                    BackgroundTransparency = 1,
                    LayoutOrder = 2,
                    ZIndex = 65,
                    Parent = body,
                })
                local selAllBtn = instance.create("TextButton", {
                    Name = "SelectAllBtn",
                    Text = "Select All",
                    AutoButtonColor = false,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(0.5, 1),
                    Position = UDim2.fromOffset(4, 0),
                    ZIndex = 66,
                    Parent = bulkBar,
                })
                tb:bind(selAllBtn, "TextColor3", "muted")
                selAllBtn.MouseButton1Click:Connect(function()
                    registry:set(flag, table.clone(self._options))
                    syncRows()
                end)

                local clrAllBtn = instance.create("TextButton", {
                    Name = "ClearAllBtn",
                    Text = "Clear All",
                    AutoButtonColor = false,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(0.5, -4, 1, 0),
                    Position = UDim2.fromScale(0.5, 0),
                    ZIndex = 66,
                    Parent = bulkBar,
                })
                tb:bind(clrAllBtn, "TextColor3", "muted")
                clrAllBtn.MouseButton1Click:Connect(function()
                    registry:set(flag, {})
                    syncRows()
                end)
            end

            local optsHolder = instance.create("Frame", {
                Name = "OptionsList",
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                LayoutOrder = 3,
                ZIndex = 65,
                Parent = body,
            })
            optionContainer = optsHolder
            instance.list(optsHolder, { Padding = UDim.new(0, 2) })

            local function toggleOption(opt: string)
                local cur = registry:get(flag)
                local nextList = if typeof(cur) == "table" then table.clone(cur) else {}
                local existing = table.find(nextList, opt)
                if existing then table.remove(nextList, existing) else table.insert(nextList, opt) end
                registry:set(flag, nextList)
                syncRows()
            end

            local function reorderPriority(draggedOpt: string, pointerY: number, current: { string }): { string }
                local visibleSelected = {}
                for _, option in ipairs(current) do
                    for _, item in ipairs(rowItems) do
                        if item.selected and item.opt == option then
                            table.insert(visibleSelected, option)
                            break
                        end
                    end
                end
                local draggedIndex = table.find(visibleSelected, draggedOpt)
                if not draggedIndex then return current end
                local targetIndex = 1
                for _, item in ipairs(rowItems) do
                    if item.selected and item.opt ~= draggedOpt then
                        local midpoint = item.btn.AbsolutePosition.Y + item.btn.AbsoluteSize.Y * 0.5
                        if pointerY > midpoint then targetIndex += 1 end
                    end
                end
                targetIndex = math.clamp(targetIndex, 1, #visibleSelected)
                if targetIndex == draggedIndex then return current end
                table.remove(visibleSelected, draggedIndex)
                table.insert(visibleSelected, targetIndex, draggedOpt)
                return mergeVisiblePriority(current, visibleSelected)
            end

            local function attachPriorityDrag(item: any)
                if not self._isPriority or not item.selected or not runtime.UserInputService then return end
                local connection = item.btn.InputBegan:Connect(function(input: InputObject)
                    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
                    local startY = input.Position.Y
                    local moved = false
                    local preview = selectedOrder()
                    dragInput = input
                    table.insert(dragConnections, connection)

                    local moveConnection = runtime.UserInputService.InputChanged:Connect(function(change: InputObject)
                        if dragInput ~= input then return end
                        if change.UserInputType ~= Enum.UserInputType.MouseMovement and change.UserInputType ~= Enum.UserInputType.Touch then return end
                        local container = optionContainer or body
                        local top = container.AbsolutePosition.Y
                        local bottom = top + container.AbsoluteSize.Y - item.btn.AbsoluteSize.Y
                        local pointerY = math.clamp(change.Position.Y, top, math.max(top, bottom))
                        if not moved and math.abs(pointerY - startY) < 6 then return end
                        moved = true
                        dragging = true
                        suppressClick = true
                        local nextOrder = reorderPriority(item.opt, pointerY, preview)
                        if not sameOrder(nextOrder, preview) then
                            preview = nextOrder
                            previewOrder = preview
                            for _, row in ipairs(rowItems) do
                                local rank = table.find(preview, row.opt)
                                row.btn.LayoutOrder = if rank then rank else #preview + table.find(self._options, row.opt)
                            end
                            syncRows()
                        end
                    end)
                    table.insert(dragConnections, moveConnection)

                    local endConnection = runtime.UserInputService.InputEnded:Connect(function(ended: InputObject)
                        if dragInput ~= input then return end
                        if ended ~= input and ended.UserInputType ~= Enum.UserInputType.MouseButton1 and ended.UserInputType ~= Enum.UserInputType.Touch then return end
                        if moved and not sameOrder(preview, selectedOrder()) then registry:set(flag, preview) end
                        previewOrder = nil
                        disconnectDragConnections()
                    end)
                    table.insert(dragConnections, endConnection)
                end)
            end

            local function renderOpts()
                table.clear(rowItems)
                focusIdx = 0
                for _, ch in ipairs(optsHolder:GetChildren()) do
                    if ch:IsA("GuiObject") then ch:Destroy() end
                end
                local q = if filterBox then filterBox.Text:lower() else ""
                local current = registry:get(flag)

                local currentPriority = selectedOrder()
                local orderedOptions = {}
                if self._isPriority then
                    for _, opt in ipairs(currentPriority) do table.insert(orderedOptions, opt) end
                    for _, opt in ipairs(self._options) do
                        if not table.find(currentPriority, opt) then table.insert(orderedOptions, opt) end
                    end
                else
                    orderedOptions = self._options
                end

                for idx, opt in ipairs(orderedOptions) do
                    if q == "" or opt:lower():find(q, 1, true) then
                        local selected = typeof(current) == "table" and table.find(current, opt) ~= nil
                        local optBtn = instance.create("TextButton", {
                            Name = "Opt_" .. tostring(idx),
                            Text = "",
                            AutoButtonColor = false,
                            BackgroundColor3 = if selected then tb:get("selected") else tb:get("hover"),
                            BackgroundTransparency = if selected then 0 else 1,
                            Size = UDim2.new(1, 0, 0, rowH),
                            LayoutOrder = idx,
                            ZIndex = 66,
                            Parent = optsHolder,
                        }) :: TextButton
                        instance.corner(optBtn, 6)
                        instance.padding(optBtn, 0, 8, 0, 8)

                        local showRadio = (resolved.indicator ~= "none" and resolved.indicator ~= false)
                        local ringStroke: UIStroke? = nil
                        local dot: Frame? = nil
                        if showRadio then
                            local _, st, d = buildRadioIndicator(optBtn, tb, selected, 67)
                            ringStroke = st
                            dot = d
                        end

                        local oLbl = instance.create("TextLabel", {
                            Name = "OptLabel",
                            Text = if self._isPriority and selected then tostring(table.find(currentPriority, opt)) .. ". " .. opt else opt,
                            Font = Enum.Font.Gotham,
                            TextSize = 11,
                            TextColor3 = if selected then tb:get("text") else tb:get("muted"),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, if showRadio then -18 else 0, 1, 0),
                            ZIndex = 67,
                            Parent = optBtn,
                        }) :: TextLabel

                        table.insert(rowItems, { opt = opt, btn = optBtn, label = oLbl, ringStroke = ringStroke, dot = dot, selected = selected })
                        local myVIdx = #rowItems

                        optBtn.MouseEnter:Connect(function()
                            focusIdx = myVIdx
                            syncRows()
                        end)
                        optBtn.MouseLeave:Connect(function()
                            if focusIdx == myVIdx then
                                focusIdx = 0
                                syncRows()
                            end
                        end)
                        optBtn.MouseButton1Click:Connect(function()
                            if dragging then return end
                            if suppressClick then
                                suppressClick = false
                                return
                            end
                            toggleOption(opt)
                        end)
                        attachPriorityDrag(rowItems[#rowItems])
                    end
                end

                if #rowItems == 0 then
                    local empty = instance.create("TextLabel", {
                        Name = "EmptyState",
                        Text = "No matching options",
                        Font = Enum.Font.Gotham,
                        TextSize = 11,
                        TextColor3 = tb:get("muted"),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, rowH),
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

            if resolved.keyboard ~= "none" and resolved.keyboard ~= false and runtime.UserInputService then
                keyConn = runtime.UserInputService.InputBegan:Connect(function(input)
                    if not window._popover:CanInteract(body) then return end
                    if input.UserInputType ~= Enum.UserInputType.Keyboard or #rowItems == 0 then return end
                    if input.KeyCode == Enum.KeyCode.Down then
                        focusIdx = if focusIdx >= #rowItems then 1 else focusIdx + 1
                        syncRows()
                    elseif input.KeyCode == Enum.KeyCode.Up then
                        focusIdx = if focusIdx <= 1 then #rowItems else focusIdx - 1
                        syncRows()
                    elseif (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.Space) and focusIdx >= 1 and rowItems[focusIdx] then
                        toggleOption(rowItems[focusIdx].opt)
                    end
                end)
            end
        end, cleanupMulti, {
            hideHeader = true,
            hideScrollbar = (resolved.scrollbar == "none" or resolved.scrollbar == false),
            dimTransparency = 0.82,
            duration = dur,
            animType = if isLegacy then "slide" else "scale",
            scaleFade = not isLegacy,
            easingStyle = easeStyle,
            easingDirection = easeDir,
            surfaceToken = if resolved.menuSurface == "match" then "panel" else "pop",
            padding = padVal,
            gap = menuGap,
            placement = "adaptive_below",
            cornerRadius = menuRadius,
        })
    end

    trigger.MouseButton1Click:Connect(openPopover)

    instance.own(row, registry:on(flag, function(val, old, meta)
        paintTrigger()
        if not (meta and meta.silentCallback) then
            pcall(self._callback, if self._isPriority then table.clone(normalizePriority(val, self._options)) else val, old)
        end
    end))

    instance.own(row, tb:onChange(function()
        paintTrigger()
    end))

    paintTrigger()
    return self
end

-- Preserves still-valid selections when updating available options
function dropdown:Refresh(newOptions: { string })
    self._options = newOptions or {}
    local reg = self._window._registry
    local current = reg:get(self._flag)
    local preserved: any
    if self._isMulti then
        preserved = {}
        if typeof(current) == "table" then
            for _, item in ipairs(current) do
                if table.find(self._options, item) then
                    table.insert(preserved, item)
                end
            end
        end
    else
        if typeof(current) == "string" and current ~= "" and table.find(self._options, current) then
            preserved = current
        else
            preserved = ""
        end
    end

    reg:register({
        flag = self._flag,
        type = if self._isMulti then "multi" else "select",
        default = if self._isMulti then {} else (self._options[1] or ""),
        options = self._options,
        persist = self._props.Persist ~= false and self._props.persist ~= false,
    })
    if self._isPriority then
        preserved = normalizePriority(preserved, self._options)
    end
    reg:set(self._flag, preserved)
end

function dropdown:Set(val: any)
    if self._isPriority then
        self._window._registry:set(self._flag, normalizePriority(val, self._options))
    else
        self._window._registry:set(self._flag, val)
    end
end
function dropdown:Get(): any
    local value = self._window._registry:get(self._flag)
    if self._isPriority then return table.clone(normalizePriority(value, self._options)) end
    return value
end

return dropdown
