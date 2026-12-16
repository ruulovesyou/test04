--!strict
-- src/components/navigation/tab.lua
-- V19 Obsidian Glass sidebar tab (minimalist active indicator bar, clear page heading, empty state, 2-col responsive grid)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local group = require(script.Parent.Parent.layout.group)

local layoutEngine = require(utility.layoutEngine)
local tab = {}
tab.__index = tab

function tab.new(window: any, propsOrTitle: any, optionalIcon: any, categoryParent: any?)
    local props: { [string]: any } = if typeof(propsOrTitle) == "string"
        then { Title = propsOrTitle, Icon = optionalIcon }
        else (propsOrTitle or {})
    local tb = window._themeBinder

    local tabName = props.Title or props.title or props.Name or props.name or "Tab"
    local tabIconInput = props.Icon or props.icon
    local isSubTab = categoryParent ~= nil
    local layoutInput = string.lower(tostring(props.Layout or props.layout or "Legacy"))
    local isNestedLayout = layoutInput == "nested"
    local navHost = if isSubTab then categoryParent._subList else window._sidebarNav

    local navBtn = instance.create("TextButton", {
        Name = tabName .. "_NavButton",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("selected"),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, if isSubTab then 32 else 36),
        Parent = navHost,
    }) :: TextButton
    instance.corner(navBtn, style.Radii.SidebarItem)
    local navPad = instance.padding(navBtn, 0, 10, 0, if isSubTab then 12 else 11)

    -- Minimalist active-page indicator bar on left edge
    local activeBar = instance.create("Frame", {
        Name = "ActiveIndicator",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, if isSubTab then -10 else -9, 0.5, 0),
        Size = UDim2.fromOffset(style.Layout.ActiveIndicatorWidth, 8),
        BackgroundColor3 = tb:get("accent"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = navBtn,
    }) :: Frame
    instance.corner(activeBar, 2)

    local iconToRender = if isSubTab then tabIconInput else (tabIconInput or "layers")
    local isCustomIcon = icons.isCustomAsset(iconToRender)
    local iconPx = if isSubTab then 14 else 16
    local navIcon: ImageLabel? = nil
    if iconToRender ~= nil then
        navIcon = icons.create(iconToRender, {
            Name = "TabIcon",
            Role = "standard",
            Size = UDim2.fromOffset(iconPx, iconPx),
            Position = UDim2.new(0, 2, 0.5, -math.floor(iconPx / 2)),
            ImageColor3 = if isCustomIcon then Color3.fromRGB(255, 255, 255) else tb:get("muted"),
            Parent = navBtn,
        })
    end

    local textOffset = if navIcon then (iconPx + 11) else 2
    local navLabel = instance.create("TextLabel", {
        Name = "TabLabel",
        Text = tabName,
        TextColor3 = tb:get("muted"),
        Font = Enum.Font.GothamMedium,
        TextSize = math.max(style.Text.TabTitle, window:_fontSize(if isSubTab then -1 else 0)),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textOffset, 0),
        Size = UDim2.new(1, -textOffset, 1, 0),
        Parent = navBtn,
    }) :: TextLabel

    local page = instance.create("ScrollingFrame", {
        Name = tabName .. "_Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        Parent = window._contentArea,
    }) :: ScrollingFrame
    tb:bind(page, "ScrollBarImageColor3", "muted")
    instance.padding(page, style.Layout.PagePadding, style.Layout.PagePadding, style.Layout.PagePadding, style.Layout.PagePadding)
    instance.list(page, { Padding = UDim.new(0, 12) })

    -- Clear Page Heading & Navigation Hierarchy
    local catPrefix = if categoryParent then categoryParent._name else "Workspace"
    local pageHeader = instance.create("Frame", {
        Name = "PageHeader",
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundTransparency = 1,
        LayoutOrder = 0,
        Parent = page,
    })

    local crumbLabel = instance.create("TextLabel", {
        Name = "Breadcrumb",
        Text = catPrefix,
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.Meta,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 14),
        Parent = pageHeader,
    })
    tb:bind(crumbLabel, "TextColor3", "muted")

    local titleLabel = instance.create("TextLabel", {
        Name = "PageTitle",
        Text = tabName,
        Font = Enum.Font.GothamBold,
        TextSize = style.Text.PageTitle,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 15),
        Size = UDim2.new(1, 0, 0, 22),
        Parent = pageHeader,
    })
    style.applySemiBold(titleLabel :: TextLabel)
    tb:bind(titleLabel, "TextColor3", "text")

    -- Meaningful Empty State when a tab has no groups yet
    local emptyState = instance.create("Frame", {
        Name = "EmptyState",
        Size = UDim2.new(1, 0, 0, 148),
        BackgroundColor3 = tb:get("panel"),
        BackgroundTransparency = style.Alpha.Panel,
        BorderSizePixel = 0,
        Visible = true,
        LayoutOrder = 1,
        Parent = page,
    }) :: Frame
    instance.corner(emptyState, style.Radii.Panel)
    tb:bind(emptyState, "BackgroundColor3", "panel")

    local esIconWrap = instance.create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 26),
        Size = UDim2.fromOffset(38, 38),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        Parent = emptyState,
    })
    instance.corner(esIconWrap, style.Radii.Pill)
    tb:bind(esIconWrap, "BackgroundColor3", "input")

    local esIcon = icons.create("layers", {
        Role = "prominent",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(18, 18),
        Parent = esIconWrap,
    })
    if esIcon then tb:bind(esIcon, "ImageColor3", "muted") end

    local esTitle = instance.create("TextLabel", {
        Text = tabName .. " is empty",
        Font = Enum.Font.GothamBold,
        TextSize = window:_fontSize(0),
        TextColor3 = tb:get("text"),
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 74),
        Size = UDim2.new(1, 0, 0, 18),
        Parent = emptyState,
    })
    tb:bind(esTitle, "TextColor3", "text")

    local esSub = instance.create("TextLabel", {
        Text = "Add a group via CreateGroup() to populate controls on this page.",
        Font = Enum.Font.Gotham,
        TextSize = window:_fontSize(-2),
        TextColor3 = tb:get("muted"),
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 96),
        Size = UDim2.new(1, 0, 0, 16),
        Parent = emptyState,
    })
    tb:bind(esSub, "TextColor3", "muted")

    local columns = instance.create("Frame", {
        Name = "Columns",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false,
        LayoutOrder = 2,
        Parent = page,
    })

    local nestedRoot = instance.create("Frame", {
        Name = "NestedLayoutRoot",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false,
        LayoutOrder = 2,
        Parent = page,
    })
    instance.list(nestedRoot, { Padding = UDim.new(0, 6) })

    local leftStack = instance.create("Frame", {
        Name = "LeftStack",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.fromOffset(0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = columns,
    })
    instance.list(leftStack, { Padding = UDim.new(0, style.Layout.ColumnGap) })

    local rightStack = instance.create("Frame", {
        Name = "RightStack",
        Size = UDim2.new(0.5, -6, 0, 0),
        Position = UDim2.new(0.5, 6, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false,
        Parent = columns,
    })
    instance.list(rightStack, { Padding = UDim.new(0, style.Layout.ColumnGap) })

    local fullStack = instance.create("Frame", {
        Name = "FullStack",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false,
        LayoutOrder = 3,
        Parent = page,
    })
    instance.list(fullStack, { Padding = UDim.new(0, style.Layout.ColumnGap) })

    local self = setmetatable({
        _window = window,
        _category = categoryParent,
        _isSubTab = isSubTab,
        _nestedHost = isNestedLayout,
        _isCustomIcon = isCustomIcon,
        _name = tabName,
        _layoutMode = if isNestedLayout then "Nested" else "Legacy",
        _id = props.Id or props.id or (if categoryParent then (categoryParent._name .. "/" .. tabName) else tabName),
        _navBtn = navBtn,
        _navPad = navPad,
        _activeBar = activeBar,
        _navIcon = navIcon,
        _iconPx = iconPx,
        _navLabel = navLabel,
        _page = page,
        _emptyState = emptyState,
        _columns = columns,
        _nestedRoot = nestedRoot,
        _leftStack = leftStack,
        _rightStack = rightStack,
        _fullStack = fullStack,
        _stack = leftStack,
        _groups = {},
        _evaluate = layoutEngine.createBreakpointEvaluator(),
        _selected = false,
        _hovered = false,
    }, tab)

    local function applyNavVisual(animated: boolean)
        local isSel = self._selected
        local bgTarget = if isSel then tb:get("selected") elseif self._hovered then tb:get("hover") else tb:get("panel")
        local bgTrans = if isSel then 0.2 elseif self._hovered then 0.45 else 1
        local fgTarget = if isSel then tb:get("text") else tb:get("muted")

        navLabel.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
        activeBar.BackgroundColor3 = tb:get("accent")

        local anim = animated and window._animations
        local info = TweenInfo.new(style.Timing.Hover, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(navBtn, info, { BackgroundColor3 = bgTarget, BackgroundTransparency = bgTrans }, anim)
        runtime.tween(navLabel, info, { TextColor3 = fgTarget }, anim)
        if navIcon and not isCustomIcon then
            runtime.tween(navIcon, info, { ImageColor3 = fgTarget }, anim)
        end
        runtime.tween(activeBar, TweenInfo.new(style.Timing.Toggle, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = if isSel then 0 else 1,
            Size = UDim2.fromOffset(style.Layout.ActiveIndicatorWidth, if isSel then 16 else 8),
        }, anim)
    end

    self._applyNavVisual = applyNavVisual

    navBtn.MouseEnter:Connect(function() self._hovered = true; applyNavVisual(true) end)
    navBtn.MouseLeave:Connect(function() self._hovered = false; applyNavVisual(true) end)
    navBtn.MouseButton1Click:Connect(function() self:Select() end)
    tb:onChange(function() applyNavVisual(false) end)
    page:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:Reflow() end)

    applyNavVisual(false)
    return self
end

function tab:_setCollapsed(collapsed: boolean)
    if self._isSubTab then return end
    self._navLabel.Visible = not collapsed
    self._activeBar.Visible = not collapsed
    if collapsed then
        self._navPad.PaddingLeft = UDim.new(0, 0)
        self._navPad.PaddingRight = UDim.new(0, 0)
        if self._navIcon then
            self._navIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            self._navIcon.Position = UDim2.fromScale(0.5, 0.5)
        end
    else
        self._navPad.PaddingLeft = UDim.new(0, 11)
        self._navPad.PaddingRight = UDim.new(0, 10)
        if self._navIcon then
            self._navIcon.AnchorPoint = Vector2.new(0, 0)
            self._navIcon.Position = UDim2.new(0, 2, 0.5, -math.floor(self._iconPx / 2))
        end
    end
end

function tab:_nextStack(preferredColumn: string?): Frame
    if self._layoutMode == "Nested" then
        return self._nestedRoot
    end
    if preferredColumn == "Full" or preferredColumn == "full" then
        return self._fullStack
    end
    if preferredColumn == "Left" or preferredColumn == "left" then
        return self._leftStack
    elseif preferredColumn == "Right" or preferredColumn == "right" then
        return self._rightStack
    end
    return if (#self._groups % 2) == 0 then self._leftStack else self._rightStack
end

function tab:GetBreakpoint(): string
    return self._evaluate(self._page.AbsoluteSize.X / math.max(self._window._scale or 1, 0.5))
end

function tab:IsDetached(): boolean
    return self._floatingHost ~= nil and self._window._panelManager:IsDetached(self._floatingHost)
end

function tab:Detach(opts: any?)
    if not self._floatingHost then
        self._floatingHost = {
            _panel = self._page, _title = self._name, _panelId = "page_" .. self._id,
            _onReattach = function()
                self._page.Visible = self._selected == true
                self:Reflow()
            end,
        }
    end
    local panel = self._window:DetachGroup(self._floatingHost, opts)
    if panel then
        self._page.Visible = true
        for _, other in ipairs(self._window._tabs) do
            if self._selected and other ~= self and not other:IsDetached() then other:Select(true); break end
        end
    end
    return panel
end

function tab:Reflow()
    local hasGroups = #self._groups > 0
    self._emptyState.Visible = not hasGroups
    self._columns.Visible = hasGroups and self._layoutMode ~= "Nested"
    self._nestedRoot.Visible = hasGroups and self._layoutMode == "Nested"
    self._fullStack.Visible = false
    if not hasGroups then return end

    if self._layoutMode == "Nested" then
        self._nestedRoot.Size = UDim2.new(1, 0, 0, 0)
        return
    end

    local contentW = self._page.AbsoluteSize.X / math.max(0.5, self._window._scale or 1)
    local nonFullCount = 0
    local fullCount = 0
    for _, grp in ipairs(self._groups) do
        if grp._columnPref == "Full" then fullCount += 1 else nonFullCount += 1 end
    end
    local hasRight = nonFullCount >= 2
    -- Modular workspace pages use one full-width card stack. Keep the existing
    -- column metadata for compatibility and detached-panel bookkeeping, but do
    -- not split cards into side-by-side columns in the main workspace.
    local useTwoCols = false
    self._fullStack.Visible = fullCount > 0
    self._fullStack.Size = UDim2.new(1, 0, 0, 0)
    if useTwoCols then
        self._leftStack.Size = UDim2.new(0.5, -6, 0, 0)
        self._leftStack.Position = UDim2.fromOffset(0, 0)
        self._rightStack.Visible = true
        self._rightStack.Size = UDim2.new(0.5, -6, 0, 0)
        self._rightStack.Position = UDim2.new(0.5, 6, 0, 0)
        local leftHeight = 0
        local rightHeight = 0
        for i, grp in ipairs(self._groups) do
            if grp._panel and not self._window._panelManager:IsDetached(grp) then
                if grp._columnPref == "Full" then
                    grp._panel.Parent = self._fullStack
                else
                    local wantRight = if grp._columnPref == "Right" then true
                    elseif grp._columnPref == "Left" then false
                    elseif grp._columnPref == "Auto" then rightHeight < leftHeight
                    else (i % 2) == 0
                    grp._panel.Parent = if wantRight then self._rightStack else self._leftStack
                    local panelH = grp._panel.AbsoluteSize.Y
                    if wantRight then rightHeight += panelH + style.Layout.ColumnGap else leftHeight += panelH + style.Layout.ColumnGap end
                end
            end
        end
    else
        self._leftStack.Size = UDim2.new(1, 0, 0, 0)
        self._leftStack.Position = UDim2.fromOffset(0, 0)
        self._rightStack.Visible = false
        self._fullStack.Visible = false
        for _, grp in ipairs(self._groups) do
            if grp._panel and not self._window._panelManager:IsDetached(grp) then
                grp._panel.Parent = self._leftStack
            end
        end
    end
end

function tab:Select(noAnimation: boolean?)
    local win = self._window
    if win._popover then win._popover:Close() end
    win:_setFavoritesActive(false)
    if self._category then win:_expandCategory(self._category) end

    for _, t in ipairs(win._tabs) do
        t._selected = (t == self)
        t._page.Visible = (t == self) or t:IsDetached()
        t._applyNavVisual(not noAnimation)
    end
    self._page.CanvasPosition = Vector2.zero
    self:Reflow()
    if win._onTabSelected then win:_onTabSelected(self) end

    if win._animations and not noAnimation then
        self._columns.Position = UDim2.fromOffset(0, 6)
        runtime.tween(self._columns, runtime.Presets.Spring, {
            Position = UDim2.fromOffset(0, 0),
        }, true)
    else
        self._columns.Position = UDim2.fromOffset(0, 0)
    end
end

function tab:Deselect(noAnimation: boolean?)
    self._selected = false
    self._page.Visible = self:IsDetached()
    if self._applyNavVisual then
        self._applyNavVisual(not noAnimation)
    end
end

function tab:Remove()
    local win = self._window
    if win._studio and win._studio.Tab == self then
        win._studio:Cancel()
        return
    end
    for _,grp in ipairs(table.clone(self._groups)) do grp:Destroy() end
    if self._floatingHost then win._panelManager:UnbindGroup(self._floatingHost) end
    if self._category then
        local idx = table.find(self._category._tabs, self)
        if idx then table.remove(self._category._tabs, idx) end
        self._category._updateVisual(false)
    end
    if self._navBtn then
        pcall(function() self._navBtn:Destroy() end)
    end
    if self._page then
        pcall(function() self._page:Destroy() end)
    end
    local idx = table.find(win._tabs, self)
    if idx then
        table.remove(win._tabs, idx)
    end
    if self._selected and win._tabs[1] then
        win._tabs[1]:Select(true)
    end
end

function tab:CreateGroup(propsOrTitle: any, optionalIcon: any)
    local grp = group.new(self, propsOrTitle, optionalIcon)
    table.insert(self._groups, grp)
    grp._panel.LayoutOrder = if typeof(propsOrTitle)=="table" then propsOrTitle.LayoutOrder or propsOrTitle.layoutOrder or #self._groups else #self._groups
    if grp._panelId and self._window._docks[grp._panelId] then grp:Detach() end
    self._activeSection = grp
    self:Reflow()
    return grp
end

function tab:CreateSection(propsOrTitle: any, optionalIcon: any)
    return self:CreateGroup(propsOrTitle, optionalIcon)
end

function tab:_ensureTargetGroup()
    if self._activeSection then
        return self._activeSection
    end
    if self._groups[1] then
        return self._groups[1]
    end
    return self:CreateGroup({ Title = self._name })
end

function tab:CreateButton(props: { [string]: any })
    return self:_ensureTargetGroup():CreateButton(props)
end
function tab:CreateToggle(props: { [string]: any })
    return self:_ensureTargetGroup():CreateToggle(props)
end
function tab:CreateSlider(props: { [string]: any })
    return self:_ensureTargetGroup():CreateSlider(props)
end
function tab:CreateDropdown(props: { [string]: any })
    return self:_ensureTargetGroup():CreateDropdown(props)
end
function tab:CreateColorPicker(props: { [string]: any })
    return self:_ensureTargetGroup():CreateColorPicker(props)
end
function tab:CreateKeybind(props: { [string]: any })
    return self:_ensureTargetGroup():CreateKeybind(props)
end
function tab:CreateCheckbox(props: { [string]: any })
    return self:_ensureTargetGroup():CreateCheckbox(props)
end
function tab:CreateSegmented(props: { [string]: any })
    return self:_ensureTargetGroup():CreateSegmented(props)
end
function tab:CreateNested(props: { [string]: any })
    return self:_ensureTargetGroup():CreateNested(props)
end
function tab:CreateInput(props: { [string]: any })
    return self:_ensureTargetGroup():CreateInput(props)
end
function tab:CreateProgress(props: { [string]: any })
    return self:_ensureTargetGroup():CreateProgress(props)
end
function tab:CreateStatus(props: { [string]: any })
    return self:_ensureTargetGroup():CreateStatus(props)
end
function tab:CreateStat(props: { [string]: any })
    return self:_ensureTargetGroup():CreateStat(props)
end
function tab:CreateConsole(props: { [string]: any })
    return self:_ensureTargetGroup():CreateConsole(props)
end
function tab:CreateParagraph(props: { [string]: any })
    return self:_ensureTargetGroup():CreateParagraph(props)
end
function tab:CreateText(props: { [string]: any })
    return self:_ensureTargetGroup():CreateText(props)
end
function tab:CreateDivider(props: { [string]: any }?)
    return self:_ensureTargetGroup():CreateDivider(props)
end
function tab:CreateMulti(props: { [string]: any })
    return self:_ensureTargetGroup():CreateMulti(props)
end
function tab:CreateDual(props: { [string]: any })
    return self:_ensureTargetGroup():CreateDual(props)
end
function tab:CreateContainer(props: { [string]: any })
    return self:_ensureTargetGroup():CreateContainer(props)
end
function tab:CreateGrid(props: { [string]: any })
    return self:_ensureTargetGroup():CreateGrid(props)
end

function tab:CreateRadioGroup(props: { [string]: any })
    return self:_ensureTargetGroup():CreateRadioGroup(props)
end
function tab:CreateCheckboxGroup(props: { [string]: any })
    return self:_ensureTargetGroup():CreateCheckboxGroup(props)
end
function tab:CreateAutocomplete(props: { [string]: any })
    return self:_ensureTargetGroup():CreateAutocomplete(props)
end
function tab:CreateImageViewer(props: { [string]: any })
    return self:_ensureTargetGroup():CreateImageViewer(props)
end

function tab:CreateTagInput(props: any?) return self:_ensureTargetGroup():CreateTagInput(props) end
function tab:CreateInlineConfirm(props: any?) return self:_ensureTargetGroup():CreateInlineConfirm(props) end
function tab:CreateFilterChips(props: any?) return self:_ensureTargetGroup():CreateFilterChips(props) end
function tab:CreateSearchableDropdown(props: any?) return self:_ensureTargetGroup():CreateSearchableDropdown(props) end
function tab:CreateTextbox(props: any?) return self:_ensureTargetGroup():CreateTextbox(props) end
function tab:CreateLabel(props: any?) return self:_ensureTargetGroup():CreateLabel(props) end
function tab:CreateMultiSelectDropdown(props: any?) return self:_ensureTargetGroup():CreateMultiSelectDropdown(props) end

function tab:CreateCustom(kind: string, props: any?)
    return self:_ensureTargetGroup():CreateCustom(kind, props)
end

function tab:CreateHotbar(props: any?) return self:_ensureTargetGroup():CreateHotbar(props) end
function tab:CreateBreadcrumbs(props: any?) return self:_ensureTargetGroup():CreateBreadcrumbs(props) end
function tab:CreateBadge(props: any?) return self:_ensureTargetGroup():CreateBadge(props) end
function tab:CreateLivePreview(props: any?) return self:_ensureTargetGroup():CreateLivePreview(props) end
function tab:CreateDiffViewer(props: any?) return self:_ensureTargetGroup():CreateDiffViewer(props) end
function tab:CreateHistoryPanel(props: any?) return self:_ensureTargetGroup():CreateHistoryPanel(props) end
function tab:CreateSnapshotCompare(props: any?) return self:_ensureTargetGroup():CreateSnapshotCompare(props) end
tab.CreateProgressBar = tab.CreateProgress

local compatibility = require(script.Parent.Parent.Parent.api.compatibility)
compatibility.forward(tab,group)
return tab
