--!strict
-- src/components/tab.lua
-- Sidebar tab button (standalone or category sub-item with double-dot indicator) + responsive 2-column page

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local group = require(script.Parent.group)

local tab = {}
tab.__index = tab

function tab.new(window: any, propsOrTitle: any, optionalIcon: any, categoryParent: any?)
    local props: { [string]: any } = if typeof(propsOrTitle) == "string"
        then { Title = propsOrTitle, Icon = optionalIcon }
        else (propsOrTitle or {})
    local tb = window._themeBinder

    local tabName = props.Title or props.title or props.Name or props.name or "Tab"
    local tabIcon = props.Icon or props.icon
    local isSubTab = categoryParent ~= nil
    local navHost = if isSubTab then categoryParent._subList else window._sidebarNav

    -- Sidebar button (32px top-level, 27px sub-tab matching HTML)
    local navBtn = instance.create("TextButton", {
        Name = tabName .. "_NavButton",
        Text = "",
        BackgroundColor3 = tb:get("selected"),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, if isSubTab then 27 else 32),
        Parent = navHost,
    })
    instance.corner(navBtn, 4)
    local navPad = instance.padding(navBtn, 0, 8, 0, if isSubTab then 8 else 9)

    -- Double-dot active indicator (.dots: two 4x4 circles fading in 120ms on selected)
    local dotsHolder = instance.create("Frame", {
        Name = "Dots",
        Size = UDim2.fromOffset(11, 4),
        Position = UDim2.new(0, 0, 0.5, -2),
        BackgroundTransparency = 1,
        Visible = isSubTab,
        Parent = navBtn,
    })
    local dot1 = instance.create("Frame", {
        Name = "Dot1",
        Size = UDim2.fromOffset(4, 4),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = tb:get("text"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = dotsHolder,
    })
    instance.corner(dot1, 2)
    local dot2 = instance.create("Frame", {
        Name = "Dot2",
        Size = UDim2.fromOffset(4, 4),
        Position = UDim2.fromOffset(7, 0),
        BackgroundColor3 = tb:get("muted"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = dotsHolder,
    })
    instance.corner(dot2, 2)

    local navIcon: ImageLabel? = nil
    if not isSubTab then
        navIcon = icons.create(tabIcon or "layers", {
            Name = "TabIcon",
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(0, 0, 0.5, -7),
            ImageColor3 = tb:get("muted"),
            Parent = navBtn,
        })
    end

    local textOffset = if isSubTab then 18 elseif navIcon then 23 else 0
    local navLabel = instance.create("TextLabel", {
        Name = "TabLabel",
        Text = tabName,
        TextColor3 = tb:get("muted"),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textOffset, 0),
        Size = UDim2.new(1, -textOffset, 1, 0),
        Parent = navBtn,
    })

    -- Main scrolling page with responsive 2-column stacks matching HTML (.columns -> 2 .stack)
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
    })
    tb:bind(page, "ScrollBarImageColor3", "muted")
    instance.padding(page, 9, 9, 9, 9)

    local columns = instance.create("Frame", {
        Name = "Columns",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = page,
    })

    local leftStack = instance.create("Frame", {
        Name = "LeftStack",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.fromOffset(0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = columns,
    })
    instance.list(leftStack, { Padding = UDim.new(0, 9) })

    local rightStack = instance.create("Frame", {
        Name = "RightStack",
        Size = UDim2.new(0.5, -4, 0, 0),
        Position = UDim2.new(0.5, 5, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false,
        Parent = columns,
    })
    instance.list(rightStack, { Padding = UDim.new(0, 9) })

    local self = setmetatable({
        _window = window,
        _category = categoryParent,
        _isSubTab = isSubTab,
        _name = tabName,
        _navBtn = navBtn,
        _navPad = navPad,
        _navIcon = navIcon,
        _navLabel = navLabel,
        _dot1 = dot1,
        _dot2 = dot2,
        _page = page,
        _columns = columns,
        _leftStack = leftStack,
        _rightStack = rightStack,
        _stack = leftStack,
        _groups = {},
        _selected = false,
        _hovered = false,
    }, tab)

    local function applyNavVisual(animated: boolean)
        local isSel = self._selected
        local bgTarget = if self._hovered and not isSel
            then tb:get("hover")
            elseif isSel then tb:get("selected")
            else tb:get("panel")
        local bgTrans = if isSel or self._hovered then 0 else 1
        local fgTarget = if isSel then tb:get("text") else tb:get("muted")

        navLabel.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
        dot1.BackgroundColor3 = tb:get("text")
        dot2.BackgroundColor3 = tb:get("muted")

        local info = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        if animated and window._animations then
            runtime.tween(navBtn, info, { BackgroundColor3 = bgTarget, BackgroundTransparency = bgTrans }, true)
            runtime.tween(navLabel, info, { TextColor3 = fgTarget }, true)
            if navIcon then
                runtime.tween(navIcon, info, { ImageColor3 = fgTarget }, true)
            end
            if isSubTab then
                local dotTrans = if isSel then 0 else 1
                runtime.tween(dot1, info, { BackgroundTransparency = dotTrans }, true)
                runtime.tween(dot2, info, { BackgroundTransparency = dotTrans }, true)
            end
        else
            navBtn.BackgroundColor3 = bgTarget
            navBtn.BackgroundTransparency = bgTrans
            navLabel.TextColor3 = fgTarget
            if navIcon then navIcon.ImageColor3 = fgTarget end
            if isSubTab then
                dot1.BackgroundTransparency = if isSel then 0 else 1
                dot2.BackgroundTransparency = if isSel then 0 else 1
            end
        end
    end

    self._applyNavVisual = applyNavVisual

    navBtn.MouseEnter:Connect(function()
        self._hovered = true
        applyNavVisual(true)
    end)

    navBtn.MouseLeave:Connect(function()
        self._hovered = false
        applyNavVisual(true)
    end)

    navBtn.MouseButton1Click:Connect(function()
        self:Select()
    end)

    tb:onChange(function()
        applyNavVisual(false)
    end)

    page:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        self:Reflow()
    end)

    applyNavVisual(false)
    return self
end

function tab:_setCollapsed(collapsed: boolean)
    if self._isSubTab then return end
    self._navLabel.Visible = not collapsed
    if collapsed then
        self._navPad.PaddingLeft = UDim.new(0, 0)
        self._navPad.PaddingRight = UDim.new(0, 0)
        if self._navIcon then
            self._navIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            self._navIcon.Position = UDim2.fromScale(0.5, 0.5)
        end
    else
        self._navPad.PaddingLeft = UDim.new(0, 9)
        self._navPad.PaddingRight = UDim.new(0, 8)
        if self._navIcon then
            self._navIcon.AnchorPoint = Vector2.new(0, 0)
            self._navIcon.Position = UDim2.new(0, 0, 0.5, -7)
        end
    end
end

function tab:_nextStack(preferredColumn: string?): Frame
    if preferredColumn == "Left" or preferredColumn == "left" then
        return self._leftStack
    elseif preferredColumn == "Right" or preferredColumn == "right" then
        return self._rightStack
    end
    -- Alternate left/right just like HTML (even index -> left, odd index -> right)
    return if (#self._groups % 2) == 0 then self._leftStack else self._rightStack
end

function tab:Reflow()
    local contentW = self._page.AbsoluteSize.X
    local hasRight = false
    for _, grp in ipairs(self._groups) do
        if grp._panel and grp._panel.Parent == self._rightStack then
            hasRight = true
            break
        end
    end

    local useTwoCols = hasRight and (contentW == 0 or contentW > 490)
    if useTwoCols then
        self._leftStack.Size = UDim2.new(0.5, -4, 0, 0)
        self._leftStack.Position = UDim2.fromOffset(0, 0)
        self._rightStack.Visible = true
        self._rightStack.Size = UDim2.new(0.5, -4, 0, 0)
        self._rightStack.Position = UDim2.new(0.5, 5, 0, 0)
        for i, grp in ipairs(self._groups) do
            if grp._panel then
                local wantRight = (i % 2) == 0
                grp._panel.Parent = if wantRight then self._rightStack else self._leftStack
            end
        end
    else
        self._leftStack.Size = UDim2.new(1, 0, 0, 0)
        self._leftStack.Position = UDim2.fromOffset(0, 0)
        self._rightStack.Visible = false
        for _, grp in ipairs(self._groups) do
            if grp._panel then
                grp._panel.Parent = self._leftStack
            end
        end
    end
end

function tab:Select()
    local win = self._window
    if win._popover then
        win._popover:Close()
    end
    win:_setFavoritesActive(false)

    if self._category then
        win:_expandCategory(self._category)
    end

    for _, t in ipairs(win._tabs) do
        t._selected = (t == self)
        t._page.Visible = (t == self)
        t._applyNavVisual(true)
    end
    self._page.CanvasPosition = Vector2.zero
    self:Reflow()
end

function tab:CreateGroup(propsOrTitle: any, optionalIcon: any)
    local grp = group.new(self, propsOrTitle, optionalIcon)
    table.insert(self._groups, grp)
    self:Reflow()
    return grp
end

-- Convenience passthroughs when adding controls directly on a Tab
function tab:CreateButton(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateButton(props)
end

function tab:CreateToggle(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateToggle(props)
end

function tab:CreateSlider(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateSlider(props)
end

function tab:CreateDropdown(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateDropdown(props)
end

function tab:CreateColorPicker(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateColorPicker(props)
end

function tab:CreateKeybind(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateKeybind(props)
end

return tab
