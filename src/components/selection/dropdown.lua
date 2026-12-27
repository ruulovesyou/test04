--!strict
-- src/components/selection/dropdown.lua
-- SubUI V19 upgraded inline Dropdown (Single & Multi-Select, 35% field, 135% wide menu, radio indicators, 240ms Sine InOut scale+fade)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)

local dropdown = {}
dropdown.__index = dropdown

local function normalizePriority(value: any, options: { string }): { string }
    local valid, out, seen = {}, {}, {}
    for _, option in ipairs(options) do valid[option] = true end
    if typeof(value) == "table" then
        for _, item in ipairs(value) do
            local option = tostring(item)
            if valid[option] and not seen[option] then seen[option] = true; table.insert(out, option) end
        end
    end
    return out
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
    if resolved.menuWidth == "match" then
        return math.max(116, math.round(fieldW))
    end
    local mult = if resolved.menuWidth == "wide" then 1.48 else 1.32
    return math.max(192, math.round(fieldW * mult))
end

local function buildSearchField(body: GuiObject, tb: any, showIcon: boolean, baseZ: number?): TextBox
    local zBase = baseZ or 65
    local wrap = instance.create("Frame", {
        Name = "SearchWrap",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        LayoutOrder = 1,
        ZIndex = zBase,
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
            ZIndex = zBase + 1,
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
        ZIndex = zBase + 1,
        Parent = wrap,
    }) :: TextBox
    tb:bind(filterBox, "TextColor3", "text")
    tb:bind(filterBox, "PlaceholderColor3", "muted")
    wrap.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if not filterBox:IsFocused() then filterBox:CaptureFocus() end
        end
    end)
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

        local optPool: { [number]: { btn: TextButton, opt: string, label: TextLabel, ringStroke: UIStroke?, dot: Frame?, vIdx: number } } = {}
        local emptyLabel: TextLabel? = nil

        local function renderOpts()
            table.clear(visibleBtns)
            focusIdx = 0
            local q = if filterBox then filterBox.Text:lower() else ""
            local current = getValue()
            local showRadio = (resolved.indicator ~= "none" and resolved.indicator ~= false)

            for idx, opt in ipairs(options) do
                local pooled = optPool[idx]
                local matched = q == "" or opt:lower():find(q, 1, true) ~= nil
                if not pooled and not matched then continue end
                if not pooled then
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

                    pooled = { btn = optBtn, opt = opt, label = oLbl, ringStroke = ringStroke, dot = dot, vIdx = 0 }
                    optPool[idx] = pooled

                    optBtn.MouseEnter:Connect(function()
                        if pooled.vIdx > 0 then
                            focusIdx = pooled.vIdx
                            paintRows()
                        end
                    end)
                    optBtn.MouseLeave:Connect(function()
                        if pooled.vIdx > 0 and focusIdx == pooled.vIdx then
                            focusIdx = 0
                            paintRows()
                        end
                    end)
                    instance.connectClick(optBtn, function()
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

                pooled.btn.Visible = matched
                if matched then
                    table.insert(visibleBtns, pooled)
                    pooled.vIdx = #visibleBtns
                else
                    pooled.vIdx = 0
                end
            end
            paintRows()

            if #visibleBtns == 0 then
                if not emptyLabel then
                    emptyLabel = instance.create("TextLabel", {
                        Name = "EmptyState",
                        Text = "No matching options",
                        Font = Enum.Font.Gotham,
                        TextSize = 11,
                        TextColor3 = tb:get("muted"),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, rowH),
                        LayoutOrder = #options + 1,
                        ZIndex = 66,
                        Parent = optsHolder,
                    }) :: TextLabel
                    instance.padding(emptyLabel, 0, 8, 0, 8)
                    tb:bind(emptyLabel, "TextColor3", "muted")
                end
                emptyLabel.Visible = true
            elseif emptyLabel then
                emptyLabel.Visible = false
            end
        end

        if filterBox then
            filterBox:GetPropertyChangedSignal("Text"):Connect(renderOpts)
        end
        renderOpts()

        if resolved.keyboard ~= "none" and resolved.keyboard ~= false and runtime.UserInputService then
            keyConn = runtime.UserInputService.InputBegan:Connect(function(input, processed)
                if not window._popover:CanInteract(body) then return end
                local owner = runtime.focusedBox()
                if owner and owner ~= filterBox then return end
                if owner and input.KeyCode == Enum.KeyCode.Escape then
                    owner:ReleaseFocus()
                    window._popover:CloseTop()
                    return
                end
                if (processed and not owner) or (owner and input.KeyCode == Enum.KeyCode.Space) then return end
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
    local resolved = table.clone(cs.resolve(window, "dropdown", props))
    local search = if props.Search ~= nil then props.Search else props.search
    if search == nil then search = if props.Searchable ~= nil then props.Searchable else props.searchable end
    if search ~= nil then resolved.search = if search == true then "always" else search end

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
        persist = props.Persist ~= false and props.persist ~= false,
        flag = flag,
        type = if isMulti then "multi" else "select",
        default = defaultVal,
        options = options,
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
        stacked = if props.InlinePriority then true else nil,
        adaptiveField = not props.InlinePriority,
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
        instance.connectClick(clearBtn, function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            if isMulti then
                registry:set(flag, {})
            else
                registry:set(flag, "")
            end
        end)
    end

    local function openPopover()
        if not props.InlinePriority and (not instance.isInteractive(row) or not window._popover:CanInteract(row)) then
            return
        end
        local isNestedInPopup = (parentGroup._isSettingsPopup == true)
        local menuResolved = resolved
        if isNestedInPopup and menuResolved.menuWidth ~= "match" then
            menuResolved = table.clone(resolved)
            menuResolved.menuWidth = "match"
        end
        if not isMulti then
            dropdown.openSingleMenu(
                window,
                trigger,
                props.Title or titleText,
                "drop_" .. flag,
                self._options,
                function() return tostring(registry:get(flag) or "") end,
                function(opt) registry:set(flag, opt) end,
                isNestedInPopup,
                menuResolved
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
        local extraH = (if showSearch then 34 else 0) + (if showBulk then 28 else 0)
        local popH = padVal * 2 + extraH + (visibleRows * rowH) + math.max(0, visibleRows - 1) * 2
        local menuRadius = if isLegacy then dropdown.LegacyMenuDefaults.multi.cornerRadius else (if resolved.menuRadius == "none" then 0 else 8)
        local menuGap = if isLegacy then dropdown.LegacyMenuDefaults.multi.gap else 4
        local dur = if isLegacy then dropdown.LegacyMenuDefaults.multi.duration else cs.resolveDuration(resolved)
        local easeStyleName, easeDirName = cs.resolveEasing(resolved)
        local easeStyle = (Enum.EasingStyle :: any)[easeStyleName] or Enum.EasingStyle.Sine
        local easeDir = (Enum.EasingDirection :: any)[easeDirName] or Enum.EasingDirection.InOut

        local keyConn: RBXScriptConnection? = nil
        local dragCleanup: (() -> ())? = nil
        local function cleanupMulti()
            if keyConn then
                keyConn:Disconnect()
                keyConn = nil
            end
            if dragCleanup then
                dragCleanup()
                dragCleanup = nil
            end
            self._rerenderPriority = nil
        end

        local function buildMulti(body)
            local baseZ = if props.InlinePriority then math.max(1, rowMeta.controlSlot.ZIndex) else 65
            local filterBox: TextBox? = nil
            if showSearch then
                filterBox = buildSearchField(body, tb, resolved.searchIcon ~= "none" and resolved.searchIcon ~= false, baseZ)
            end

            local rowItems: { { opt: string, btn: TextButton, label: TextLabel, ringStroke: UIStroke?, dot: Frame? } } = {}
            local focusIdx = 0
            local suppressClick = false
            local gestureRevision = 0
            local rerender: (() -> ())? = nil

            local function ranks(list)
                local index = {}
                for i, value in ipairs(list) do index[value] = i end
                return index
            end

            local function syncRows()
                local current = registry:get(flag)
                local priorityNow = ranks(normalizePriority(current, self._options))
                for idx, item in ipairs(rowItems) do
                    local selected = priorityNow[item.opt] ~= nil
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
                    if self._isPriority then
                        local rank = priorityNow[item.opt]
                        item.label.Text = if rank then tostring(rank) .. ". " .. item.opt else item.opt
                    end
                    if item.ringStroke then
                        item.ringStroke.Color = if selected then tb:get("text") else tb:get("muted")
                        item.ringStroke.Transparency = if selected then 0.1 else 0.45
                    end
                    if item.dot then
                        item.dot.Visible = selected
                        item.dot.BackgroundColor3 = tb:get("text")
                        item.dot.BackgroundTransparency = if selected then 0 else 1
                    end
                end
            end

            if showBulk then
                local bulkBar = instance.create("Frame", {
                    Name = "BulkActions",
                    Size = UDim2.new(1, 0, 0, 22),
                    BackgroundTransparency = 1,
                    LayoutOrder = 2,
                    ZIndex = baseZ,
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
                    ZIndex = baseZ + 1,
                    Parent = bulkBar,
                })
                tb:bind(selAllBtn, "TextColor3", "muted")
                instance.connectClick(selAllBtn, function()
                    if self.Locked or not instance.isInteractive(body) or not window._popover:CanInteract(body) then return end
                    local nextList = if self._isPriority then normalizePriority(registry:get(flag), self._options) else {}
                    local present = ranks(nextList)
                    for _, option in ipairs(self._options) do
                        if not present[option] then table.insert(nextList, option); present[option] = true end
                    end
                    registry:set(flag, nextList)
                    if not self._isPriority then syncRows() end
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
                    ZIndex = baseZ + 1,
                    Parent = bulkBar,
                })
                tb:bind(clrAllBtn, "TextColor3", "muted")
                instance.connectClick(clrAllBtn, function()
                    if self.Locked or not instance.isInteractive(body) or not window._popover:CanInteract(body) then return end
                    registry:set(flag, {})
                if not self._isPriority then syncRows() end
                end)
            end

            local optsHolder = instance.create("Frame", {
                Name = "OptionsList",
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                ZIndex = baseZ,
                Parent = body,
            })
            optsHolder.ClipsDescendants = true
            local optsLayout = instance.list(optsHolder, { Padding = UDim.new(0, 2) })
            local rowPool: { [string]: any } = {}
            local emptyNotice: TextLabel? = nil

            local function toggleOption(opt: string)
                if self.Locked or not instance.isInteractive(body) or not window._popover:CanInteract(body) then return end
                local cur = registry:get(flag)
                local nextList = if typeof(cur) == "table" then table.clone(cur) else {}
                local existing = table.find(nextList, opt)
                if existing then table.remove(nextList, existing) else table.insert(nextList, opt) end
                registry:set(flag, nextList)
                if not self._isPriority then syncRows() end
            end

            rerender = function()
                if dragCleanup then dragCleanup(); dragCleanup = nil end
                table.clear(rowItems)
                focusIdx = 0
                local q = if filterBox then filterBox.Text:lower() else ""
                local current = registry:get(flag)

                local orderedOptions = {}
                local priority = normalizePriority(current, self._options)
                local rankByOption = ranks(priority)
                if self._isPriority then
                    for _, ch in ipairs(optsHolder:GetChildren()) do
                        if ch:IsA("GuiObject") then ch:Destroy() end
                    end
                    table.clear(rowPool)
                    emptyNotice = nil
                    for _, opt in ipairs(priority) do table.insert(orderedOptions, opt) end
                    for _, opt in ipairs(self._options) do if not rankByOption[opt] then table.insert(orderedOptions, opt) end end
                else
                    orderedOptions = self._options
                    for _, pooled in pairs(rowPool) do
                        pooled.btn.Visible = false
                    end
                end
                for idx, opt in ipairs(orderedOptions) do
                    if q == "" or opt:lower():find(q, 1, true) then
                        local selected = rankByOption[opt] ~= nil
                        if not self._isPriority and rowPool[opt] and rowPool[opt].btn.Parent then
                            local pooled = rowPool[opt]
                            pooled.btn.Visible = true
                            pooled.btn.LayoutOrder = idx
                            table.insert(rowItems, pooled)
                            local myVIdx = #rowItems
                            pooled.vIdx = myVIdx
                            continue
                        end
                        local optBtn = instance.create("TextButton", {
                            Name = "Opt_" .. tostring(idx),
                            Text = "",
                            AutoButtonColor = false,
                            BackgroundColor3 = if selected then tb:get("selected") else tb:get("hover"),
                            BackgroundTransparency = if selected then 0 else 1,
                            Size = UDim2.new(1, 0, 0, rowH),
                            LayoutOrder = idx,
                            ZIndex = baseZ + 1,
                            Parent = optsHolder,
                        }) :: TextButton
                        instance.corner(optBtn, 6)
                        instance.padding(optBtn, 0, 8, 0, 8)

                        local showRadio = not self._isPriority and (resolved.indicator ~= "none" and resolved.indicator ~= false)
                        local ringStroke: UIStroke? = nil
                        local dot: Frame? = nil
                        if showRadio then
                            local _, st, d = buildRadioIndicator(optBtn, tb, selected, baseZ + 2)
                            ringStroke = st
                            dot = d
                        end

                        local oLbl = instance.create("TextLabel", {
                            Name = "OptLabel",
                            Text = if self._isPriority and selected then tostring(rankByOption[opt]) .. ". " .. opt else opt,
                            Font = Enum.Font.Gotham,
                            TextSize = 11,
                            TextColor3 = if selected then tb:get("text") else tb:get("muted"),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, if showRadio then -18 else 0, 1, 0),
                            ZIndex = baseZ + 2,
                            Parent = optBtn,
                        }) :: TextLabel

                        local entry = { opt = opt, btn = optBtn, label = oLbl, ringStroke = ringStroke, dot = dot, vIdx = #rowItems + 1 }
                        table.insert(rowItems, entry)
                        if not self._isPriority then rowPool[opt] = entry end

                        optBtn.MouseEnter:Connect(function()
                            focusIdx = entry.vIdx
                            syncRows()
                        end)
                        optBtn.MouseLeave:Connect(function()
                            if focusIdx == entry.vIdx then
                                focusIdx = 0
                                syncRows()
                            end
                        end)
                        instance.connectClick(optBtn, function()
                            if self._isPriority and suppressClick then
                                suppressClick = false
                                return
                            end
                            toggleOption(opt)
                        end)

                        if self._isPriority then
                            local dragConns: { RBXScriptConnection } = {}
                            local dragging = false
                            local moved = false
                            local activeInput: InputObject? = nil
                            local startY = 0
                            local workingOrder: { string } = {}
                            local manualLayout = false
                            local targetPositions: { [TextButton]: UDim2 } = {}

                            local function stopDrag()
                                gestureRevision += 1
                                dragCleanup = nil
                                for _, connection in ipairs(dragConns) do pcall(function() connection:Disconnect() end) end
                                table.clear(dragConns)
                                for _, item in ipairs(rowItems) do runtime.cancelTweens(item.btn, { Position = true }) end
                                optsLayout.Parent = optsHolder
                                manualLayout = false
                                dragging = false
                                activeInput = nil
                            end

                            local function updateRanks(order: { string })
                                local byOption = ranks(order)
                                for _, item in ipairs(rowItems) do
                                    local rank = byOption[item.opt]
                                    item.label.Text = if rank then tostring(rank) .. ". " .. item.opt else item.opt
                                end
                            end

                            local function beginDrag(input: InputObject)
                                if self.Locked or not instance.isInteractive(body) or not window._popover:CanInteract(body) then return end
                                if dragCleanup then dragCleanup() end
                                local current = registry:get(flag)
                                workingOrder = normalizePriority(current, self._options)
                                if not table.find(workingOrder, opt) then return end
                                gestureRevision += 1
                                local ticket = gestureRevision
                                dragCleanup = stopDrag
                                table.clear(targetPositions)
                                dragging = false
                                moved = false
                                activeInput = input
                                startY = input.Position.Y

                                local function finish()
                                    if not activeInput then return end
                                    local didMove = moved
                                    stopDrag()
                                    if didMove then
                                        local committed = normalizePriority(workingOrder, self._options)
                                        local existing = normalizePriority(registry:get(flag), self._options)
                                        if table.concat(committed, "\0") ~= table.concat(existing, "\0") then
                                            registry:set(flag, committed)
                                        end
                                    end
                                end

                                table.insert(dragConns, runtime.UserInputService.InputChanged:Connect(function(changed)
                                    if not activeInput then return end
                                    if changed ~= activeInput and (activeInput.UserInputType ~= Enum.UserInputType.MouseButton1 or changed.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
                                    local y = changed.Position.Y
                                    if not dragging and math.abs(y - startY) < 6 then return end
                                    dragging = true
                                    moved = true
                                    suppressClick = true
                                    if not manualLayout then
                                        optsLayout.Parent = nil
                                        manualLayout = true
                                    end
                                    local top = optsHolder.AbsolutePosition.Y
                                    local scale = math.max(runtime.MIN_SCALE, window._scale or 1)
                                    local bottom = math.max(0, optsHolder.AbsoluteSize.Y / scale - rowH)
                                    local clampedY = math.clamp((y - top) / scale - rowH * 0.5, 0, bottom)
                                    optBtn.Position = UDim2.fromOffset(0, clampedY)

                                    local visibleSelected, visibleRows = {}, {}
                                    for _, item in ipairs(rowItems) do visibleRows[item.opt] = item end
                                    for _, option in ipairs(workingOrder) do
                                        if visibleRows[option] then table.insert(visibleSelected, option) end
                                    end
                                    local target = math.clamp(1 + math.round(clampedY / (rowH + 2)), 1, #visibleSelected)
                                    local currentIndex = table.find(visibleSelected, opt)
                                    if currentIndex and target ~= currentIndex then
                                        table.remove(visibleSelected, currentIndex)
                                        target = math.clamp(target, 1, #visibleSelected + 1)
                                        table.insert(visibleSelected, target, opt)
                                        local cursor = 0
                                        for index, option in ipairs(workingOrder) do
                                            if visibleRows[option] then
                                                cursor += 1
                                                workingOrder[index] = visibleSelected[cursor]
                                            end
                                        end
                                        updateRanks(workingOrder)
                                        local orderedItems = {}
                                        for _, option in ipairs(workingOrder) do
                                            if visibleRows[option] then table.insert(orderedItems, visibleRows[option]) end
                                        end
                                        local workingRanks = ranks(workingOrder)
                                        for _, item in ipairs(rowItems) do
                                            if not workingRanks[item.opt] then table.insert(orderedItems, item) end
                                        end
                                        for index, item in ipairs(orderedItems) do
                                            item.btn.LayoutOrder = index
                                            local targetPosition = UDim2.fromOffset(0, (index - 1) * (rowH + 2))
                                            if item.btn ~= optBtn then
                                                if targetPositions[item.btn] ~= targetPosition then
                                                    targetPositions[item.btn] = targetPosition
                                                    runtime.cancelTweens(item.btn, { Position = true })
                                                    runtime.tween(item.btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = targetPosition }, window._animations)
                                                end
                                            end
                                        end
                                    end
                                end))
                                table.insert(dragConns, runtime.UserInputService.InputEnded:Connect(function(ended)
                                    if ended == activeInput or (activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1 and ended.UserInputType == Enum.UserInputType.MouseButton1) then
                                        local wasDragging = dragging
                                        if wasDragging then
                                            local finalIndex = 1
                                            local visibleRank = 0
                                            for _, option in ipairs(workingOrder) do
                                                for _, visibleItem in ipairs(rowItems) do
                                                    if visibleItem.opt == option then
                                                        visibleRank += 1
                                                        if option == opt then finalIndex = visibleRank end
                                                        break
                                                    end
                                                end
                                            end
                                            local snapPosition = UDim2.fromOffset(0, (finalIndex - 1) * (rowH + 2))
                                            local committed = normalizePriority(workingOrder, self._options)
                                            local existing = normalizePriority(registry:get(flag), self._options)
                                            for _, connection in ipairs(dragConns) do pcall(function() connection:Disconnect() end) end
                                            table.clear(dragConns)
                                            dragging = false
                                            activeInput = nil
                                            runtime.cancelTweens(optBtn, { Position = true })
                                            local snap = runtime.tween(optBtn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = snapPosition }, window._animations)
                                            local function finishLayout(state)
                                                if ticket ~= gestureRevision or not optsHolder.Parent then return end
                                                dragCleanup = nil
                                                optsLayout.Parent = optsHolder
                                                manualLayout = false
                                                if state ~= nil and state ~= Enum.PlaybackState.Completed then
                                                    if rerender then rerender() end
                                                    return
                                                end
                                                local latest = normalizePriority(registry:get(flag), self._options)
                                                if table.concat(existing, "\0") == table.concat(latest, "\0")
                                                    and table.concat(committed, "\0") ~= table.concat(existing, "\0") then
                                                    registry:set(flag, committed)
                                                end
                                            end
                                            if snap and runtime.isTweenActive(optBtn, snap) then snap.Completed:Connect(finishLayout) else finishLayout() end
                                        else
                                            finish()
                                        end
                                    end
                                end))
                                local focusLost = runtime.UserInputService.WindowFocusReleased
                                if focusLost then
                                    table.insert(dragConns, focusLost:Connect(function()
                                        if ticket ~= gestureRevision then return end
                                        stopDrag()
                                        if rerender then rerender() end
                                    end))
                                end
                            end

                            optBtn.InputBegan:Connect(function(input)
                                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then beginDrag(input) end
                            end)
                        end
                    end
                end

                if #rowItems == 0 then
                    if not emptyNotice or not emptyNotice.Parent then
                        emptyNotice = instance.create("TextLabel", {
                            Name = "EmptyState",
                            Text = "No matching options",
                            Font = Enum.Font.Gotham,
                            TextSize = 11,
                            TextColor3 = tb:get("muted"),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, rowH),
                            ZIndex = baseZ + 1,
                            Parent = optsHolder,
                        }) :: TextLabel
                        instance.padding(emptyNotice, 0, 8, 0, 8)
                        tb:bind(emptyNotice, "TextColor3", "muted")
                    end
                    emptyNotice.Visible = true
                elseif emptyNotice then
                    emptyNotice.Visible = false
                end
                if not self._isPriority then syncRows() end
            end
            self._rerenderPriority = rerender

            if filterBox then
                filterBox:GetPropertyChangedSignal("Text"):Connect(function() if rerender then rerender() end end)
            end
            if rerender then rerender() end

            if not props.InlinePriority and resolved.keyboard ~= "none" and resolved.keyboard ~= false and runtime.UserInputService then
                keyConn = runtime.UserInputService.InputBegan:Connect(function(input, processed)
                    if not window._popover:CanInteract(body) then return end
                    local owner = runtime.focusedBox()
                    if owner and owner ~= filterBox then return end
                    if owner and input.KeyCode == Enum.KeyCode.Escape then
                        owner:ReleaseFocus()
                        window._popover:CloseTop()
                        return
                    end
                    if (processed and not owner) or (owner and input.KeyCode == Enum.KeyCode.Space) then return end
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
        end
        if props.InlinePriority then
            trigger.Visible=false
            local body=instance.create("Frame",{Name="PriorityList",Size=UDim2.new(1,0,0,0),
                AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Parent=rowMeta.controlSlot})
            instance.list(body,{Padding=UDim.new(0,2)})
            instance.own(body,cleanupMulti)
            buildMulti(body)
            return
        end
        window._popover:Open(props.Title or titleText, trigger, "multi_" .. flag, menuW, popH, buildMulti, cleanupMulti, {
            hideHeader = true,
            nested = isNestedInPopup,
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

    self._open=openPopover
    if props.InlinePriority then openPopover() else instance.connectClick(trigger, openPopover) end

    instance.own(row, registry:on(flag, function(val, old, meta)
        paintTrigger()
        if self._isPriority and self._rerenderPriority then self._rerenderPriority() end
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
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
    local popup = self._window._popover
    if popup._anchor == self._trigger then popup:Close() end
    self._options = table.clone(newOptions or {})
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

    if self._isPriority then preserved = normalizePriority(preserved, self._options) end

    local spec = reg:getSpec(self._flag)
    spec.options = self._options
    if not spec.apiOwner then spec.default = if self._isMulti then {} else (self._options[1] or "") end
    -- Validate against the new options while the previous value is still
    -- observable. Re-registering first would swallow the change notification.
    reg:set(self._flag, preserved)
    if self._rerenderPriority then self._rerenderPriority() end
end

function dropdown:Set(val: any, silent: boolean?) self._window:Set(self._flag, if self._isPriority then normalizePriority(val, self._options) else val, silent) end
function dropdown:Get(): any
    local value = self._window._registry:get(self._flag)
    return if self._isPriority then table.clone(normalizePriority(value, self._options)) else value
end

return dropdown
