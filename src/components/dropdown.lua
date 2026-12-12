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
    wrap.ClipsDescendants = true
    local inset = if showIcon then 26 else 8
    tb:bind(wrap, "BackgroundColor3", "input")

    if showIcon then
        local ic = icons.create("search", {
            Name = "SearchIcon",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 8, 0.5, 0),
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
        TextEditable = true,
        MultiLine = false,
        Active = true,
        Selectable = true,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(inset, 0),
        Size = UDim2.new(1, -(inset + 8), 1, 0),
        ZIndex = 67,
        Parent = wrap,
    }) :: TextBox
    tb:bind(filterBox, "TextColor3", "text")
    tb:bind(filterBox, "PlaceholderColor3", "muted")

    local function focusSearch()
        if not filterBox.Parent or not filterBox.Visible or not filterBox.Active then return end
        if filterBox:IsFocused() then
            pcall(function() filterBox:SetAttribute("SubUIFocusStatus", "focused") end)
            return true
        end
        local ok = pcall(function()
            filterBox:CaptureFocus()
        end)
        local focused = ok and filterBox:IsFocused()
        pcall(function()
            filterBox:SetAttribute("SubUIFocusStatus", if focused then "focused" else "pending")
        end)
        return focused
    end

    local function focusReady(): boolean
        if not filterBox.Parent then return false end
        local current: Instance? = filterBox
        while current do
            if current:IsA("GuiObject") then
                if not current.Visible then return false end
                local ok, interactable = pcall(function() return (current :: any).Interactable end)
                if ok and interactable == false then return false end
            end
            current = current.Parent
        end
        return true
    end

    instance.own(wrap, wrap.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            focusSearch()
        end
    end))

    instance.own(filterBox, filterBox.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            focusSearch()
        end
    end))

    local retrySignal = runtime.RunService and ((runtime.RunService :: any).RenderStepped or (runtime.RunService :: any).Heartbeat)
    if retrySignal and typeof((retrySignal :: any).Connect) == "function" then
        local attempts = 0
        local retryConn: RBXScriptConnection
        pcall(function() filterBox:SetAttribute("SubUIFocusStatus", "pending") end)
        retryConn = (retrySignal :: any):Connect(function()
            if not filterBox.Parent then
                retryConn:Disconnect()
                return
            end
            attempts += 1
            if focusReady() then
                local focused = focusSearch()
                if focused then
                    retryConn:Disconnect()
                elseif attempts >= 8 then
                    pcall(function() filterBox:SetAttribute("SubUIFocusStatus", "timeout") end)
                    retryConn:Disconnect()
                end
            elseif attempts >= 8 then
                pcall(function() filterBox:SetAttribute("SubUIFocusStatus", "not-ready") end)
                retryConn:Disconnect()
            end
        end)
        instance.own(filterBox, retryConn)
    else
        focusSearch()
    end
    return filterBox
end

local function bindAutocomplete(filterBox: TextBox, options: { string }, tb: any): (() -> string)
    local ghost = instance.create("TextLabel", {
        Name = "AutocompleteGhost",
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = filterBox.Size,
        Position = filterBox.Position,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 66,
        Parent = filterBox.Parent,
    }) :: TextLabel
    tb:bind(ghost, "TextColor3", "muted")

    local function suggestion(): string
        local prefix = filterBox.Text
        if prefix == "" then return "" end
        local folded = string.lower(prefix)
        for _, option in ipairs(options) do
            if string.sub(string.lower(option), 1, #folded) == folded and #option > #prefix then
                return string.sub(option, #prefix + 1)
            end
        end
        return ""
    end

    local function paint()
        local suffix = suggestion()
        local width = math.ceil(filterBox.TextBounds.X)
        local remaining = math.max(0, filterBox.AbsoluteSize.X - width)
        local parentWidth = math.max(1, (filterBox.Parent :: GuiObject).AbsoluteSize.X)
        ghost.Text = suffix
        ghost.Visible = filterBox:IsFocused() and suffix ~= "" and remaining > 0
        ghost.Position = filterBox.Position + UDim2.fromScale(width / parentWidth, 0)
        ghost.Size = UDim2.fromScale(remaining / parentWidth, 1)
    end
    instance.own(filterBox, filterBox:GetPropertyChangedSignal("Text"):Connect(paint))
    instance.own(filterBox, filterBox:GetPropertyChangedSignal("TextBounds"):Connect(paint))
    instance.own(filterBox, filterBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint))
    instance.own(filterBox, filterBox.Focused:Connect(paint))
    instance.own(filterBox, filterBox.FocusLost:Connect(paint))
    paint()
    return suggestion
end

-- Reorder only matching slots; nonmatching options keep their original positions.
local function reorderVisible(options: { string }, visible: { string }, fromIndex: number, toIndex: number): boolean
    if fromIndex == toIndex or not visible[fromIndex] or not visible[toIndex] then return false end
    local slots: { number } = {}
    for i, opt in ipairs(options) do
        if table.find(visible, opt) then table.insert(slots, i) end
    end
    if #slots ~= #visible then return false end
    local moving = table.remove(visible, fromIndex)
    if moving == nil then return false end
    table.insert(visible, toIndex, moving)
    for i, slot in ipairs(slots) do options[slot] = visible[i] end
    return true
end

local function findCompletion(options: { string }, query: string): string?
    if query == "" then return nil end
    local folded = query:lower()
    for _, opt in ipairs(options) do
        if opt:lower() == folded then return opt end
    end
    for _, opt in ipairs(options) do
        if opt:lower():sub(1, #folded) == folded then return opt end
    end
    return nil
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
    styleOverride: { [string]: any }?,
    onReorder: ((order: { string }) -> ())?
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
    local dragMoveConn: RBXScriptConnection? = nil
    local dragEndConn: RBXScriptConnection? = nil
    local function cleanup()
        if keyConn then
            keyConn:Disconnect()
            keyConn = nil
        end
        if dragMoveConn then dragMoveConn:Disconnect(); dragMoveConn = nil end
        if dragEndConn then dragEndConn:Disconnect(); dragEndConn = nil end
    end

    window._popover:Open(titleText, anchor, kindKey, menuW, popH, function(body: ScrollingFrame)
        local filterBox: TextBox? = nil
        if showSearch then
            filterBox = buildSearchField(body, tb, resolved.searchIcon ~= "none" and resolved.searchIcon ~= false)
            if resolved.autocomplete == true then
                bindAutocomplete(filterBox, options, tb)
            end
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
        local dragFrom = 0
        local dragTo = 0
        local dragActive = false
        local dragInput: InputObject? = nil
        local dragOrigin = Vector2.zero
        local suppressClick = false
        local renderOpts: () -> ()

        local function cancelRowTweens()
            for _, item in ipairs(visibleBtns) do
                runtime.cancelTweens(item.btn, { Position = true })
                item.btn.Position = UDim2.fromOffset(0, 0)
            end
        end

        local function previewDrag()
            if not dragActive or dragFrom == 0 or dragTo == 0 then return end
            local step = rowH + 2
            local animated = window._animations ~= false
            for idx, item in ipairs(visibleBtns) do
                local offset = 0
                if idx == dragFrom then
                    offset = (dragTo - dragFrom) * step
                else
                    if dragFrom < dragTo and idx > dragFrom and idx <= dragTo then offset = -step end
                    if dragTo < dragFrom and idx >= dragTo and idx < dragFrom then offset = step end
                end
                runtime.tween(item.btn, runtime.makeTweenInfo(dur, easeStyleName, easeDirName), {
                    Position = UDim2.fromOffset(0, offset),
                }, animated)
            end
        end

        local function finishDrag()
            local wasDragging = dragActive
            dragInput = nil
            dragActive = false
            if not wasDragging then
                dragFrom = 0
                dragTo = 0
                return
            end
            suppressClick = true
            if dragFrom ~= dragTo and visibleBtns[dragFrom] and visibleBtns[dragTo] and onReorder then
                local visible: { string } = {}
                for _, item in ipairs(visibleBtns) do table.insert(visible, item.opt) end
                if reorderVisible(options, visible, dragFrom, dragTo) then
                    cancelRowTweens()
                    renderOpts()
                    onReorder(table.clone(options))
                end
            end
            cancelRowTweens()
            dragFrom = 0
            dragTo = 0
        end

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

        renderOpts = function()
            cancelRowTweens()
            table.clear(visibleBtns)
            focusIdx = 0
            for _, ch in ipairs(optsHolder:GetChildren()) do
                if ch:IsA("GuiObject") then ch:Destroy() end
            end

            local q = if filterBox then filterBox.Text:lower() else ""
            local current = getValue()

            for _, opt in ipairs(options) do
                if q == "" or opt:lower():find(q, 1, true) then
                    local visibleIndex = #visibleBtns + 1
                    local selected = (current == opt)
                    local slot = instance.create("Frame", {
                        Name = "OptionSlot_" .. tostring(visibleIndex),
                        Size = UDim2.new(1, 0, 0, rowH),
                        LayoutOrder = visibleIndex,
                        BackgroundTransparency = 1,
                        ZIndex = 65,
                        Parent = optsHolder,
                    }) :: Frame
                    local optBtn = instance.create("TextButton", {
                        Name = "Opt_" .. tostring(visibleIndex),
                        Text = "",
                        AutoButtonColor = false,
                        BackgroundColor3 = if selected then tb:get("selected") else tb:get("hover"),
                        BackgroundTransparency = if selected then 0 else 1,
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromOffset(0, 0),
                        ZIndex = 66,
                        Parent = slot,
                    }) :: TextButton
                    instance.corner(optBtn, 6)
                    instance.padding(optBtn, 0, 8, 0, 8)

                    local showRadio = resolved.dragOrder ~= true and (resolved.indicator ~= "none" and resolved.indicator ~= false)
                    local ringStroke: UIStroke? = nil
                    local dot: Frame? = nil
                    if showRadio then
                        local _, st, d = buildRadioIndicator(optBtn, tb, selected, 67)
                        ringStroke = st
                        dot = d
                    end

                    local oLbl = instance.create("TextLabel", {
                        Name = "OptLabel",
                        Text = if resolved.dragOrder == true then tostring(table.find(options, opt) or visibleIndex) .. ". " .. opt else opt,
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
                        if dragActive or suppressClick then return end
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
                    if resolved.dragOrder == true then
                        optBtn.InputBegan:Connect(function(input)
                            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                                if dragInput then return end
                                dragInput = input
                                dragOrigin = Vector2.new(input.Position.X, input.Position.Y)
                                dragFrom = myVIdx
                                dragTo = myVIdx
                                dragActive = false
                                suppressClick = false
                            end
                        end)
                    end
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
            instance.own(filterBox, filterBox:GetPropertyChangedSignal("Text"):Connect(function()
                dragActive = false
                dragInput = nil
                suppressClick = false
                dragFrom = 0
                dragTo = 0
                renderOpts()
                body.CanvasPosition = Vector2.zero
            end))
        end
        renderOpts()

        if resolved.dragOrder == true and runtime.UserInputService then
            dragMoveConn = runtime.UserInputService.InputChanged:Connect(function(input)
                if not dragInput then return end
                if dragInput.UserInputType == Enum.UserInputType.Touch then
                    if input ~= dragInput then return end
                elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
                    return
                end
                if not dragActive then
                    local point = Vector2.new(input.Position.X, input.Position.Y)
                    if math.abs(point.Y - dragOrigin.Y) < 6 then return end
                    dragActive = true
                    suppressClick = true
                end
                local y = input.Position.Y
                local nearest = dragTo
                local distance = math.huge
                for idx, item in ipairs(visibleBtns) do
                    local slot = item.btn.Parent :: GuiObject
                    local center = slot.AbsolutePosition.Y + slot.AbsoluteSize.Y / 2
                    if math.abs(y - center) < distance then nearest = idx; distance = math.abs(y - center) end
                end
                if nearest ~= dragTo then
                    dragTo = nearest
                    previewDrag()
                end
            end)
            dragEndConn = runtime.UserInputService.InputEnded:Connect(function(input)
                if dragInput and (input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
                    finishDrag()
                end
            end)
        end

        if resolved.keyboard ~= "none" and resolved.keyboard ~= false and runtime.UserInputService then
            keyConn = runtime.UserInputService.InputBegan:Connect(function(input)
                if not window._popover:CanInteract(body) then return end
                if input.UserInputType ~= Enum.UserInputType.Keyboard or #visibleBtns == 0 then return end
                if filterBox and filterBox:IsFocused() and resolved.autocomplete == true and (input.KeyCode == Enum.KeyCode.Tab or input.KeyCode == Enum.KeyCode.Right) then
                    local prefix = filterBox.Text
                    if prefix == "" or (input.KeyCode == Enum.KeyCode.Right and filterBox.CursorPosition ~= #prefix + 1) then return end
                    for _, option in ipairs(options) do
                        if string.sub(string.lower(option), 1, #prefix) == string.lower(prefix) and #option > #prefix then
                            filterBox.Text = option
                            filterBox.CursorPosition = #option + 1
                            return
                        end
                    end
                elseif filterBox and filterBox:IsFocused() and input.KeyCode == Enum.KeyCode.Return then
                    local option = if focusIdx >= 1 and visibleBtns[focusIdx] then visibleBtns[focusIdx].opt
                        elseif resolved.autocomplete == true then findCompletion(options, filterBox.Text)
                        elseif filterBox.Text ~= "" and #visibleBtns == 1 then visibleBtns[1].opt else nil
                    if option then
                        onSelect(option)
                        if resolved.close ~= "manual" then
                            if nested then window._popover:CloseTop() else window._popover:Close() end
                        else
                            paintRows()
                        end
                    end
                    return
                elseif input.KeyCode == Enum.KeyCode.Down then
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
    local options: { string } = table.clone(props.Options or props.options or {})
    local isMulti = props.Multi == true or props.multi == true
    local dragOrder = props.DragOrder == true or props.dragOrder == true
    local autocomplete = props.Autocomplete == true or props.autocomplete == true
    if props.Search == true or props.search == true or autocomplete then
        resolved.search = "always"
    elseif props.Search == false or props.search == false then
        resolved.search = "none"
    end
    resolved.autocomplete = autocomplete
    resolved.dragOrder = dragOrder
    if dragOrder then
        resolved.close = "manual"
    end
    local orderFlag = flag .. "__order"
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
    })
    registry:register({
        flag = orderFlag,
        type = "multi",
        default = table.clone(options),
        options = options,
    })
    local savedOrder = registry:get(orderFlag)
    if typeof(savedOrder) == "table" then
        local merged = {}
        for _, item in ipairs(savedOrder) do
            if table.find(options, item) and not table.find(merged, item) then table.insert(merged, item) end
        end
        for _, item in ipairs(options) do
            if not table.find(merged, item) then table.insert(merged, item) end
        end
        options = merged
        registry:set(orderFlag, table.clone(options))
    end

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
        _dragOrder = dragOrder,
        _orderFlag = orderFlag,
        _autocomplete = autocomplete,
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
                titleText,
                "drop_" .. flag,
                self._options,
                function() return tostring(registry:get(flag) or "") end,
                function(opt) registry:set(flag, opt) end,
                isNestedInPopup,
                menuResolved,
                if dragOrder then function(order)
                    -- openSingleMenu already reordered the shared options table.
                    registry:set(orderFlag, table.clone(order))
                    pcall(props.OnReorder or props.onReorder or function() end, table.clone(order))
                end else nil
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
        local dragMoveConn: RBXScriptConnection? = nil
        local dragEndConn: RBXScriptConnection? = nil
        local function cleanupMulti()
            if keyConn then
                keyConn:Disconnect()
                keyConn = nil
            end
            if dragMoveConn then dragMoveConn:Disconnect(); dragMoveConn = nil end
            if dragEndConn then dragEndConn:Disconnect(); dragEndConn = nil end
        end

        window._popover:Open(titleText, trigger, "multi_" .. flag, menuW, popH, function(body)
            local filterBox: TextBox? = nil
            if showSearch then
                filterBox = buildSearchField(body, tb, resolved.searchIcon ~= "none" and resolved.searchIcon ~= false)
                if resolved.autocomplete == true then
                    bindAutocomplete(filterBox, self._options, tb)
                end
            end

            local rowItems: { { opt: string, btn: TextButton, label: TextLabel, ringStroke: UIStroke?, dot: Frame? } } = {}
            local focusIdx = 0
            local dragFrom = 0
            local dragTo = 0
            local dragActive = false
            local dragInput: InputObject? = nil
            local dragOrigin = Vector2.zero
            local suppressClick = false
            local renderOpts: () -> ()

            local function cancelRowTweens()
                for _, item in ipairs(rowItems) do
                    runtime.cancelTweens(item.btn, { Position = true })
                    item.btn.Position = UDim2.fromOffset(0, 0)
                end
            end

            local function previewDrag()
                if not dragActive or dragFrom == 0 or dragTo == 0 then return end
                local step = rowH + 2
                local animated = window._animations ~= false
                for idx, item in ipairs(rowItems) do
                    local offset = 0
                    if idx == dragFrom then
                        offset = (dragTo - dragFrom) * step
                    else
                        if dragFrom < dragTo and idx > dragFrom and idx <= dragTo then offset = -step end
                        if dragTo < dragFrom and idx >= dragTo and idx < dragFrom then offset = step end
                    end
                    runtime.tween(item.btn, runtime.makeTweenInfo(dur, easeStyleName, easeDirName), {
                        Position = UDim2.fromOffset(0, offset),
                    }, animated)
                end
            end

            local function finishMultiDrag()
                local wasDragging = dragActive
                dragInput = nil
                dragActive = false
                if not wasDragging then
                    dragFrom = 0
                    dragTo = 0
                    return
                end
                suppressClick = true
                if dragFrom ~= dragTo and rowItems[dragFrom] and rowItems[dragTo] then
                    local visible: { string } = {}
                    for _, item in ipairs(rowItems) do table.insert(visible, item.opt) end
                    if reorderVisible(self._options, visible, dragFrom, dragTo) then
                        registry:set(orderFlag, table.clone(self._options))
                        cancelRowTweens()
                        renderOpts()
                        pcall(props.OnReorder or props.onReorder or function() end, table.clone(self._options))
                    end
                end
                dragFrom = 0
                dragTo = 0
                cancelRowTweens()
            end

            local function syncRows()
                local current = registry:get(flag)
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
                LayoutOrder = 3,
                ZIndex = 65,
                Parent = body,
            })
            instance.list(optsHolder, { Padding = UDim.new(0, 2) })

            local function toggleOption(opt: string)
                local cur = registry:get(flag)
                local nextList = if typeof(cur) == "table" then table.clone(cur) else {}
                local existing = table.find(nextList, opt)
                if existing then table.remove(nextList, existing) else table.insert(nextList, opt) end
                registry:set(flag, nextList)
                syncRows()
            end

            renderOpts = function()
                cancelRowTweens()
                table.clear(rowItems)
                focusIdx = 0
                for _, ch in ipairs(optsHolder:GetChildren()) do
                    if ch:IsA("GuiObject") then ch:Destroy() end
                end
                local q = if filterBox then filterBox.Text:lower() else ""
                local current = registry:get(flag)

                for _, opt in ipairs(self._options) do
                    if q == "" or opt:lower():find(q, 1, true) then
                        local visibleIndex = #rowItems + 1
                        local selected = typeof(current) == "table" and table.find(current, opt) ~= nil
                        local slot = instance.create("Frame", {
                            Name = "OptionSlot_" .. tostring(visibleIndex),
                            Size = UDim2.new(1, 0, 0, rowH),
                            LayoutOrder = visibleIndex,
                            BackgroundTransparency = 1,
                            ZIndex = 65,
                            Parent = optsHolder,
                        }) :: Frame
                        local optBtn = instance.create("TextButton", {
                            Name = "Opt_" .. tostring(visibleIndex),
                            Text = "",
                            AutoButtonColor = false,
                            BackgroundColor3 = if selected then tb:get("selected") else tb:get("hover"),
                            BackgroundTransparency = if selected then 0 else 1,
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromOffset(0, 0),
                            ZIndex = 66,
                            Parent = slot,
                        }) :: TextButton
                        instance.corner(optBtn, 6)
                        instance.padding(optBtn, 0, 8, 0, 8)

                        local showRadio = isMulti and (resolved.indicator ~= "none" and resolved.indicator ~= false)
                        local ringStroke: UIStroke? = nil
                        local dot: Frame? = nil
                        if showRadio then
                            local _, st, d = buildRadioIndicator(optBtn, tb, selected, 67)
                            ringStroke = st
                            dot = d
                        end

                        local oLbl = instance.create("TextLabel", {
                            Name = "OptLabel",
                            Text = if resolved.dragOrder == true then tostring(table.find(self._options, opt) or visibleIndex) .. ". " .. opt else opt,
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

                        table.insert(rowItems, { opt = opt, btn = optBtn, label = oLbl, ringStroke = ringStroke, dot = dot })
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
                            if dragActive or suppressClick then return end
                            toggleOption(opt)
                        end)
                        if resolved.dragOrder == true then
                            optBtn.InputBegan:Connect(function(input)
                                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                                    if dragInput then return end
                                    dragInput = input
                                    dragOrigin = Vector2.new(input.Position.X, input.Position.Y)
                                    dragFrom = myVIdx
                                    dragTo = myVIdx
                                    dragActive = false
                                    suppressClick = false
                                end
                            end)
                        end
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
                instance.own(filterBox, filterBox:GetPropertyChangedSignal("Text"):Connect(function()
                    dragActive = false
                    dragInput = nil
                    suppressClick = false
                    dragFrom = 0
                    dragTo = 0
                    renderOpts()
                    body.CanvasPosition = Vector2.zero
                end))
            end
            renderOpts()

            if resolved.dragOrder == true and runtime.UserInputService then
                dragMoveConn = runtime.UserInputService.InputChanged:Connect(function(input)
                    if not dragInput then return end
                    if dragInput.UserInputType == Enum.UserInputType.Touch then
                        if input ~= dragInput then return end
                    elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
                        return
                    end
                    if not dragActive then
                        local point = Vector2.new(input.Position.X, input.Position.Y)
                        if math.abs(point.Y - dragOrigin.Y) < 6 then return end
                        dragActive = true
                        suppressClick = true
                    end
                    local y = input.Position.Y
                    local nearest = dragTo
                    local distance = math.huge
                    for idx, item in ipairs(rowItems) do
                        local slot = item.btn.Parent :: GuiObject
                        local center = slot.AbsolutePosition.Y + slot.AbsoluteSize.Y / 2
                        if math.abs(y - center) < distance then nearest = idx; distance = math.abs(y - center) end
                    end
                    if nearest ~= dragTo then
                        dragTo = nearest
                        previewDrag()
                    end
                end)
                dragEndConn = runtime.UserInputService.InputEnded:Connect(function(input)
                    if dragInput and (input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
                        finishMultiDrag()
                    end
                end)
            end

            if resolved.keyboard ~= "none" and resolved.keyboard ~= false and runtime.UserInputService then
                keyConn = runtime.UserInputService.InputBegan:Connect(function(input)
                    if not window._popover:CanInteract(body) then return end
                    if input.UserInputType ~= Enum.UserInputType.Keyboard or #rowItems == 0 then return end
                    if filterBox and filterBox:IsFocused() and resolved.autocomplete == true and (input.KeyCode == Enum.KeyCode.Tab or input.KeyCode == Enum.KeyCode.Right) then
                        local prefix = filterBox.Text
                        if prefix == "" or (input.KeyCode == Enum.KeyCode.Right and filterBox.CursorPosition ~= #prefix + 1) then return end
                        for _, option in ipairs(self._options) do
                            if string.sub(string.lower(option), 1, #prefix) == string.lower(prefix) and #option > #prefix then
                                filterBox.Text = option
                                filterBox.CursorPosition = #option + 1
                                return
                            end
                        end
                    elseif input.KeyCode == Enum.KeyCode.Down then
                        focusIdx = if focusIdx >= #rowItems then 1 else focusIdx + 1
                        syncRows()
                    elseif input.KeyCode == Enum.KeyCode.Up then
                        focusIdx = if focusIdx <= 1 then #rowItems else focusIdx - 1
                        syncRows()
                    elseif filterBox and filterBox:IsFocused() and input.KeyCode == Enum.KeyCode.Return then
                        local option = if focusIdx >= 1 and rowItems[focusIdx] then rowItems[focusIdx].opt
                            elseif resolved.autocomplete == true then findCompletion(self._options, filterBox.Text)
                            elseif filterBox.Text ~= "" and #rowItems == 1 then rowItems[1].opt else nil
                        if option then toggleOption(option) end
                    elseif (input.KeyCode == Enum.KeyCode.Return or (input.KeyCode == Enum.KeyCode.Space and not (filterBox and filterBox:IsFocused()))) and focusIdx >= 1 and rowItems[focusIdx] then
                        toggleOption(rowItems[focusIdx].opt)
                    end
                end)
            end
        end, cleanupMulti, {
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

    trigger.MouseButton1Click:Connect(openPopover)

    instance.own(row, registry:on(flag, function(val, old, meta)
        paintTrigger()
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

    reg:register({
        flag = self._flag,
        type = if self._isMulti then "multi" else "select",
        default = if self._isMulti then {} else (self._options[1] or ""),
        options = self._options,
    })
    reg:set(self._flag, preserved)
    if self._orderFlag then
        local prior = reg:get(self._orderFlag)
        local reordered = {}
        if typeof(prior) == "table" then
            for _, item in ipairs(prior) do
                if table.find(self._options, item) and not table.find(reordered, item) then
                    table.insert(reordered, item)
                end
            end
        end
        for _, item in ipairs(self._options) do
            if not table.find(reordered, item) then table.insert(reordered, item) end
        end
        self._options = reordered
        reg:register({ flag = self._orderFlag, type = "multi", default = table.clone(reordered), options = reordered })
        reg:set(self._orderFlag, table.clone(reordered))
    end
end

function dropdown:Set(val: any) self._window._registry:set(self._flag, val) end
function dropdown:Get(): any return self._window._registry:get(self._flag) end

return dropdown
