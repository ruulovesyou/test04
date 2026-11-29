--!strict
-- src/components/popover.lua
-- High-craft V18 overlay engine: in-place Settings (with UI Scale slider), Updates card, Context Menu, Confirm Dialog

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local themes = require(script.Parent.Parent.themes)

local popover = {}
popover.__index = popover

local function clearChildren(frame: Instance)
    for _, child in ipairs(frame:GetChildren()) do
        if child:IsA("GuiObject") then
            child:Destroy()
        end
    end
end

function popover.new(window: any)
    local tb = window._themeBinder
    local root = window._mainFrame

    local backdrop = instance.create("TextButton", {
        Name = "OverlayBackdrop",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 29,
        Parent = root,
    })

    local pop = instance.create("Frame", {
        Name = "Popover",
        Size = UDim2.fromOffset(300, 230),
        BackgroundColor3 = tb:get("pop"),
        BorderSizePixel = 0,
        Visible = false,
        ClipsDescendants = false,
        ZIndex = 30,
        Parent = root,
    })
    instance.corner(pop, 6)
    instance.padding(pop, 12, 12, 12, 12)
    local popStroke = instance.stroke(pop, tb:get("hover"), 1, 0.25)
    instance.shadow(pop, 28, 0.45)
    tb:bind(pop, "BackgroundColor3", "pop")
    tb:bind(popStroke, "Color", "hover")

    local popHead = instance.create("Frame", {
        Name = "PopHead",
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        ZIndex = 31,
        Parent = pop,
    })

    local popTitle = instance.create("TextLabel", {
        Name = "Title",
        Text = "",
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(2, 0),
        Size = UDim2.new(1, -34, 1, 0),
        ZIndex = 31,
        Parent = popHead,
    })
    tb:bind(popTitle, "TextColor3", "text")

    local popClose = instance.create("TextButton", {
        Name = "CloseBtn",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(26, 26),
        Position = UDim2.new(1, -26, 0, 2),
        ZIndex = 32,
        Parent = popHead,
    })
    instance.corner(popClose, 4)
    local popCloseIcon = icons.create("x", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(15, 15),
        ZIndex = 33,
        Parent = popClose,
    })
    if popCloseIcon then
        tb:bind(popCloseIcon, "ImageColor3", "muted")
    end
    instance.attachHover(popClose, tb, "transparent", "hover", nil, runtime, function()
        return window._animations
    end)

    local popBody = instance.create("ScrollingFrame", {
        Name = "Body",
        Position = UDim2.fromOffset(0, 34),
        Size = UDim2.new(1, 0, 1, -34),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ZIndex = 31,
        Parent = pop,
    })
    tb:bind(popBody, "ScrollBarImageColor3", "muted")
    instance.list(popBody, { Padding = UDim.new(0, 6) })

    local menu = instance.create("Frame", {
        Name = "ContextMenu",
        Size = UDim2.fromOffset(186, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("pop"),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 34,
        Parent = root,
    })
    instance.corner(menu, 5)
    instance.padding(menu, 5, 5, 5, 5)
    local menuStroke = instance.stroke(menu, tb:get("hover"), 1, 0.3)
    instance.shadow(menu, 22, 0.45)
    instance.list(menu, { Padding = UDim.new(0, 2) })
    tb:bind(menu, "BackgroundColor3", "pop")
    tb:bind(menuStroke, "Color", "hover")

    local dialogMask = instance.create("TextButton", {
        Name = "DialogBackdrop",
        Text = "",
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.55,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 45,
        Parent = root,
    })

    local dialog = instance.create("Frame", {
        Name = "ConfirmDialog",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(330, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("pop"),
        BorderSizePixel = 0,
        ZIndex = 46,
        Parent = dialogMask,
    })
    instance.corner(dialog, 6)
    instance.padding(dialog, 15, 15, 15, 15)
    local dlgStroke = instance.stroke(dialog, tb:get("hover"), 1, 0.25)
    instance.shadow(dialog, 30, 0.40)
    instance.list(dialog, { Padding = UDim.new(0, 10) })
    tb:bind(dialog, "BackgroundColor3", "pop")
    tb:bind(dlgStroke, "Color", "hover")

    local dlgTitle = instance.create("TextLabel", {
        Name = "Title",
        Text = "",
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 47,
        Parent = dialog,
    })
    tb:bind(dlgTitle, "TextColor3", "text")

    local dlgBody = instance.create("TextLabel", {
        Name = "Body",
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 47,
        Parent = dialog,
    })
    tb:bind(dlgBody, "TextColor3", "muted")

    local dlgFoot = instance.create("Frame", {
        Name = "Foot",
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        ZIndex = 47,
        Parent = dialog,
    })
    instance.list(dlgFoot, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 8),
    })

    local cancelBtn = instance.create("TextButton", {
        Name = "Cancel",
        Text = "Cancel",
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(76, 28),
        ZIndex = 48,
        Parent = dlgFoot,
    })
    instance.corner(cancelBtn, 4)
    tb:bind(cancelBtn, "TextColor3", "text")
    instance.attachHover(cancelBtn, tb, "input", "hover", nil, runtime, function()
        return window._animations
    end)

    local confirmBtn = instance.create("TextButton", {
        Name = "Confirm",
        Text = "Confirm",
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = tb:get("ink"),
        BackgroundColor3 = tb:get("accent"),
        Size = UDim2.fromOffset(80, 28),
        ZIndex = 48,
        Parent = dlgFoot,
    })
    instance.corner(confirmBtn, 4)
    tb:bind(confirmBtn, "TextColor3", "ink")
    tb:bind(confirmBtn, "BackgroundColor3", "accent")

    local self = setmetatable({
        _window = window,
        _backdrop = backdrop,
        _pop = pop,
        _popStroke = popStroke,
        _popTitle = popTitle,
        _popBody = popBody,
        _menu = menu,
        _dialogMask = dialogMask,
        _dlgTitle = dlgTitle,
        _dlgBody = dlgBody,
        _confirmFn = nil :: (() -> ())?,
        _anchor = nil :: GuiObject?,
        _kind = "",
        _settingsTab = "Themes",
        _onClose = nil :: (() -> ())?,
    }, popover)

    popClose.MouseButton1Click:Connect(function() self:Close() end)
    backdrop.MouseButton1Click:Connect(function() self:Close() end)
    cancelBtn.MouseButton1Click:Connect(function()
        self._confirmFn = nil
        dialogMask.Visible = false
    end)
    confirmBtn.MouseButton1Click:Connect(function()
        local fn = self._confirmFn
        self._confirmFn = nil
        dialogMask.Visible = false
        if fn then fn() end
    end)

    if runtime.UserInputService then
        self._escConn = runtime.UserInputService.InputBegan:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.Escape then
                if dialogMask.Visible then
                    self._confirmFn = nil
                    dialogMask.Visible = false
                elseif pop.Visible or menu.Visible then
                    self:Close()
                end
            end
        end)
    end

    return self
end

function popover:_position(panel: GuiObject, anchor: GuiObject, width: number, height: number)
    local root = self._window._mainFrame
    local scale = math.max(0.5, self._window._scale or 1)
    local rootPos = root.AbsolutePosition
    local rootW = root.AbsoluteSize.X / scale
    local rootH = root.AbsoluteSize.Y / scale
    local aPos = anchor.AbsolutePosition
    local aSize = anchor.AbsoluteSize

    local relLeft = (aPos.X - rootPos.X) / scale
    local relTop = (aPos.Y - rootPos.Y) / scale
    local relBottom = (aPos.Y + aSize.Y - rootPos.Y) / scale

    local maxW = math.max(180, rootW - 20)
    local w = math.min(width, maxW)
    local maxH = math.max(120, rootH - 56)
    local h = math.min(height, maxH)

    local x = math.clamp(relLeft, 9, math.max(9, rootW - w - 9))
    local y = relBottom + 6
    if y + h > rootH - 9 and relTop > h + 6 then
        y = relTop - h - 6
    end
    y = math.clamp(y, 48, math.max(48, rootH - h - 9))

    panel.Size = UDim2.fromOffset(math.round(w), math.round(h))
    panel.Position = UDim2.fromOffset(math.round(x), math.round(y))
end

local function setAnchorActive(tb: any, anchor: GuiObject?, active: boolean)
    if not anchor or not anchor.Parent then return end
    local icon = anchor:FindFirstChild("Icon")
    if icon and icon:IsA("ImageLabel") and anchor.Size.X.Offset <= 36 then
        anchor.BackgroundColor3 = if active then tb:get("selected") else tb:get("hover")
        anchor.BackgroundTransparency = if active then 0 else 1
        icon.ImageColor3 = if active then tb:get("text") else tb:get("muted")
    end
end

function popover:Close()
    if self._onClose then
        local fn = self._onClose
        self._onClose = nil
        pcall(fn)
    end
    setAnchorActive(self._window._themeBinder, self._anchor, false)
    self._pop.Visible = false
    self._menu.Visible = false
    self._backdrop.Visible = false
    self._anchor = nil
    self._kind = ""
    clearChildren(self._popBody)
    clearChildren(self._menu)
end

function popover:IsOpen(kind: string, anchor: GuiObject?): boolean
    return self._pop.Visible and self._kind == kind and (anchor == nil or self._anchor == anchor)
end

function popover:Open(
    title: string,
    anchor: GuiObject,
    kind: string,
    width: number,
    height: number,
    buildFn: (body: ScrollingFrame) -> (),
    onClose: (() -> ())?,
    hideScrollbar: boolean?
)
    if self:IsOpen(kind, anchor) then
        self:Close()
        return
    end
    self:Close()

    self._anchor = anchor
    self._kind = kind
    self._onClose = onClose
    setAnchorActive(self._window._themeBinder, anchor, true)
    self._popTitle.Text = title
    self._popBody.CanvasPosition = Vector2.zero
    self._popBody.ScrollBarThickness = if hideScrollbar then 0 else 2

    buildFn(self._popBody)

    self:_position(self._pop, anchor, width, height)
    self._backdrop.Visible = true
    self._pop.Visible = true

    if self._window._animations then
        local targetPos = self._pop.Position
        self._pop.Position = UDim2.fromOffset(targetPos.X.Offset, targetPos.Y.Offset - 6)
        self._popStroke.Transparency = 0.75
        runtime.tween(self._pop, runtime.Presets.Spring, {
            Position = targetPos,
        }, true)
        runtime.tween(self._popStroke, runtime.Presets.Spring, {
            Transparency = 0.25,
        }, true)
    end
end

function popover:OpenContextMenu(anchor: GuiObject, items: { { label: string, icon: string, onClick: () -> () } })
    self:Close()
    local tb = self._window._themeBinder

    for i, item in ipairs(items) do
        local btn = instance.create("TextButton", {
            Name = "MenuItem_" .. tostring(i),
            Text = "",
            BackgroundColor3 = tb:get("pop"),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 32),
            LayoutOrder = i,
            ZIndex = 35,
            Parent = self._menu,
        })
        instance.corner(btn, 4)
        instance.padding(btn, 0, 8, 0, 8)
        instance.attachHover(btn, tb, "transparent", "hover", nil, runtime, function()
            return self._window._animations
        end)

        local ic = icons.create(item.icon, {
            Size = UDim2.fromOffset(15, 15),
            Position = UDim2.new(0, 0, 0.5, -7),
            ZIndex = 36,
            Parent = btn,
        })
        if ic then tb:bind(ic, "ImageColor3", "muted") end

        local lbl = instance.create("TextLabel", {
            Text = item.label,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(23, 0),
            Size = UDim2.new(1, -23, 1, 0),
            ZIndex = 36,
            Parent = btn,
        })
        tb:bind(lbl, "TextColor3", "text")

        btn.MouseButton1Click:Connect(function()
            self:Close()
            item.onClick()
        end)
    end

    local approxHeight = #items * 34 + 10
    self:_position(self._menu, anchor, 186, approxHeight)
    self._menu.Size = UDim2.fromOffset(186, 0)
    self._backdrop.Visible = true
    self._menu.Visible = true
end

function popover:Confirm(title: string, text: string, onConfirm: () -> ())
    self:Close()
    self._dlgTitle.Text = title
    self._dlgBody.Text = text
    self._confirmFn = onConfirm
    self._dialogMask.Visible = true
end

-- High-craft Updates Popover with version card, live status badge, release notes, and action footer
function popover:OpenUpdates(anchor: GuiObject, versionStr: string, onRead: (() -> ())?)
    local win = self._window
    local tb = win._themeBinder

    self:Open("Updates", anchor, "update", 308, 252, function(body)
        if onRead then onRead() end

        -- Version Hero Card
        local heroCard = instance.create("Frame", {
            Name = "HeroCard",
            Size = UDim2.new(1, 0, 0, 74),
            BackgroundColor3 = tb:get("row"),
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 32,
            Parent = body,
        })
        instance.corner(heroCard, 5)
        instance.padding(heroCard, 10, 10, 10, 10)
        tb:bind(heroCard, "BackgroundColor3", "row")

        local badgeBox = instance.create("Frame", {
            Size = UDim2.fromOffset(32, 32),
            Position = UDim2.fromOffset(0, 0),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            ZIndex = 33,
            Parent = heroCard,
        })
        instance.corner(badgeBox, 5)
        tb:bind(badgeBox, "BackgroundColor3", "input")

        local badgeIcon = icons.create("sparkles", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            ZIndex = 34,
            Parent = badgeBox,
        })
        if badgeIcon then tb:bind(badgeIcon, "ImageColor3", "accent") end

        local heroTitle = instance.create("TextLabel", {
            Text = "SubUI Framework",
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(40, 0),
            Size = UDim2.new(1, -124, 0, 16),
            ZIndex = 33,
            Parent = heroCard,
        })
        tb:bind(heroTitle, "TextColor3", "text")

        local heroSub = instance.create("TextLabel", {
            Text = "Modular V18 Release",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(40, 17),
            Size = UDim2.new(1, -124, 0, 14),
            ZIndex = 33,
            Parent = heroCard,
        })
        tb:bind(heroSub, "TextColor3", "muted")

        -- Status Pill (Up to date)
        local statusPill = instance.create("Frame", {
            Size = UDim2.fromOffset(82, 22),
            Position = UDim2.new(1, -82, 0, 2),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            ZIndex = 33,
            Parent = heroCard,
        })
        instance.corner(statusPill, 4)
        tb:bind(statusPill, "BackgroundColor3", "input")

        local statusDot = instance.create("Frame", {
            Size = UDim2.fromOffset(6, 6),
            Position = UDim2.new(0, 7, 0.5, -3),
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            ZIndex = 34,
            Parent = statusPill,
        })
        instance.corner(statusDot, 3)
        tb:bind(statusDot, "BackgroundColor3", "accent")

        local statusText = instance.create("TextLabel", {
            Text = "Up to date",
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(18, 0),
            Size = UDim2.new(1, -20, 1, 0),
            ZIndex = 34,
            Parent = statusPill,
        })
        tb:bind(statusText, "TextColor3", "text")

        -- Installed / Latest version strip inside hero card
        local verLine = instance.create("TextLabel", {
            Text = "Installed: v" .. versionStr .. "   •   Latest: v" .. versionStr,
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 40),
            Size = UDim2.new(1, 0, 0, 14),
            ZIndex = 33,
            Parent = heroCard,
        })
        tb:bind(verLine, "TextColor3", "muted")

        -- Release Notes Card
        local notesCard = instance.create("Frame", {
            Name = "NotesCard",
            Size = UDim2.new(1, 0, 0, 82),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            LayoutOrder = 2,
            ZIndex = 32,
            Parent = body,
        })
        instance.corner(notesCard, 5)
        instance.padding(notesCard, 8, 10, 8, 10)
        tb:bind(notesCard, "BackgroundColor3", "input")

        local notesTitle = instance.create("TextLabel", {
            Text = "WHAT'S NEW IN V" .. versionStr,
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            ZIndex = 33,
            Parent = notesCard,
        })
        tb:bind(notesTitle, "TextColor3", "muted")

        local notesBody = instance.create("TextLabel", {
            Text = "• Live UI Scale slider (0.60x - 1.40x) + Auto mode\n• 1,835 Lucide icons + custom rbxassetid support\n• 60fps throttled drag & pooled instant search",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            LineHeight = 1.25,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 16),
            Size = UDim2.new(1, 0, 1, -16),
            ZIndex = 33,
            Parent = notesCard,
        })
        tb:bind(notesBody, "TextColor3", "text")

        -- Footer
        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 32,
            Parent = body,
        })

        local checkBtn = instance.create("TextButton", {
            Text = "Check updates",
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(100, 26),
            Position = UDim2.new(0, 2, 0.5, -13),
            ZIndex = 33,
            Parent = foot,
        })
        tb:bind(checkBtn, "TextColor3", "muted")
        checkBtn.MouseButton1Click:Connect(function()
            win:Notify({
                Title = "Updates",
                Content = "SubUI v" .. versionStr .. " is the latest release.",
                Icon = "sparkles",
            })
        end)

        local doneBtn = instance.create("TextButton", {
            Text = "Done",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("row"),
            Size = UDim2.fromOffset(64, 26),
            Position = UDim2.new(1, -64, 0.5, -13),
            ZIndex = 33,
            Parent = foot,
        })
        instance.corner(doneBtn, 4)
        tb:bind(doneBtn, "TextColor3", "text")
        instance.attachHover(doneBtn, tb, "row", "hover", nil, runtime, function() return win._animations end)
        doneBtn.MouseButton1Click:Connect(function() self:Close() end)
    end, nil, true)
end

-- Zero-Rebuild In-Place Settings Popover with animated sliding tab pill and live UI Scale slider
function popover:OpenSettings(anchor: GuiObject, initialTab: string?)
    if initialTab then
        self._settingsTab = initialTab
    end
    local win = self._window
    local tb = win._themeBinder
    local dragConns: { RBXScriptConnection } = {}
    local function cleanupSettingsDrags()
        for _, c in ipairs(dragConns) do c:Disconnect() end
        table.clear(dragConns)
    end

    self:Open("Settings", anchor, "settings", 372, 412, function(body)
        -- 3-Tab Segmented Bar with animated sliding indicator pill
        local tabBar = instance.create("Frame", {
            Name = "SettingsTabs",
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = tb:get("input"),
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 32,
            Parent = body,
        })
        instance.corner(tabBar, 5)
        instance.padding(tabBar, 3, 3, 3, 3)
        tb:bind(tabBar, "BackgroundColor3", "input")

        local tabNames = { "Themes", "UI Settings", "Save Configs" }
        local initialIdx = table.find(tabNames, self._settingsTab) or 1

        local tabPill = instance.create("Frame", {
            Name = "ActiveTabPill",
            Size = UDim2.fromScale(1 / 3, 1),
            Position = UDim2.fromScale((initialIdx - 1) / 3, 0),
            BackgroundColor3 = tb:get("hover"),
            BorderSizePixel = 0,
            ZIndex = 33,
            Parent = tabBar,
        })
        instance.corner(tabPill, 4)
        tb:bind(tabPill, "BackgroundColor3", "hover")

        local tabBtns: { TextButton } = {}
        local tabPages: { [string]: Frame } = {}

        for _, name in ipairs(tabNames) do
            local pageFrame = instance.create("Frame", {
                Name = "Page_" .. name,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = (name == self._settingsTab),
                LayoutOrder = 2,
                ZIndex = 32,
                Parent = body,
            })
            instance.list(pageFrame, { Padding = UDim.new(0, 5) })
            tabPages[name] = pageFrame
        end

        local function switchSettingsTab(targetName: string, animated: boolean)
            self._settingsTab = targetName
            local idx = table.find(tabNames, targetName) or 1
            runtime.tween(
                tabPill,
                runtime.Presets.Spring,
                { Position = UDim2.fromScale((idx - 1) / 3, 0) },
                animated and win._animations
            )
            for i, name in ipairs(tabNames) do
                local isSel = (name == targetName)
                local btn = tabBtns[i]
                if btn then
                    btn.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                    runtime.tween(
                        btn,
                        runtime.Presets.Fast,
                        { TextColor3 = if isSel then tb:get("text") else tb:get("muted") },
                        animated and win._animations
                    )
                end
                tabPages[name].Visible = isSel
            end
        end

        for idx, name in ipairs(tabNames) do
            local isSel = (self._settingsTab == name)
            local tBtn = instance.create("TextButton", {
                Name = "Tab_" .. name,
                Text = name,
                Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = if isSel then tb:get("text") else tb:get("muted"),
                BackgroundTransparency = 1,
                Position = UDim2.fromScale((idx - 1) / 3, 0),
                Size = UDim2.fromScale(1 / 3, 1),
                ZIndex = 34,
                Parent = tabBar,
            }) :: TextButton
            tabBtns[idx] = tBtn
            tBtn.MouseButton1Click:Connect(function()
                switchSettingsTab(name, true)
            end)
        end

        -- =========================================================
        -- TAB 1: THEMES (in-place selection without closing popover)
        -- =========================================================
        local themesPage = tabPages["Themes"]
        local themeRows: { [string]: { row: TextButton, label: TextLabel, check: ImageLabel? } } = {}

        local function updateThemeSelectionVisual()
            for tName, item in pairs(themeRows) do
                local isSel = (win._themeName == tName)
                item.label.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                item.row.BackgroundColor3 = if isSel then tb:get("hover") else tb:get("row")
                item.row.BackgroundTransparency = if isSel then 0 else 0.35
                if item.check then
                    item.check.Visible = isSel
                    item.check.ImageColor3 = tb:get("text")
                end
            end
        end

        for idx, tName in ipairs(themes.list()) do
            local pal = themes.get(tName)
            local isSel = (win._themeName == tName)
            local tRow = instance.create("TextButton", {
                Name = "Theme_" .. tName,
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = if isSel then tb:get("hover") else tb:get("row"),
                BackgroundTransparency = if isSel then 0 else 0.35,
                Size = UDim2.new(1, 0, 0, 36),
                LayoutOrder = idx,
                ZIndex = 33,
                Parent = themesPage,
            }) :: TextButton
            instance.corner(tRow, 5)
            instance.padding(tRow, 0, 10, 0, 10)

            local swKeys = { "main", "row", "hover", "accent" }
            for sIdx, key in ipairs(swKeys) do
                local bar = instance.create("Frame", {
                    Size = UDim2.fromOffset(11, 15),
                    Position = UDim2.new(0, (sIdx - 1) * 13, 0.5, -7),
                    BackgroundColor3 = pal[key],
                    BorderSizePixel = 0,
                    ZIndex = 34,
                    Parent = tRow,
                })
                instance.corner(bar, 2)
            end

            local lbl = instance.create("TextLabel", {
                Text = tName,
                Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(60, 0),
                Size = UDim2.new(1, -84, 1, 0),
                ZIndex = 34,
                Parent = tRow,
            }) :: TextLabel
            tb:bind(lbl, "TextColor3", "text")

            local chk = icons.create("check", {
                Size = UDim2.fromOffset(15, 15),
                Position = UDim2.new(1, -16, 0.5, -7),
                Visible = isSel,
                ZIndex = 34,
                Parent = tRow,
            })
            if chk then tb:bind(chk, "ImageColor3", "text") end

            themeRows[tName] = { row = tRow, label = lbl, check = chk }

            tRow.MouseEnter:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundColor3 = tb:get("hover"), BackgroundTransparency = 0.15 }, win._animations)
                end
            end)
            tRow.MouseLeave:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundColor3 = tb:get("row"), BackgroundTransparency = 0.35 }, win._animations)
                end
            end)

            tRow.MouseButton1Click:Connect(function()
                win:SetTheme(tName)
                updateThemeSelectionVisual()
            end)
        end

        -- =========================================================
        -- TAB 2: UI SETTINGS (with live UI Scale Slider!)
        -- =========================================================
        local uiPage = tabPages["UI Settings"]

        -- 1. UI Scale Slider Card (0.60x to 1.40x + Auto pill + numeric readout)
        local scaleCard = instance.create("Frame", {
            Name = "UIScaleCard",
            Size = UDim2.new(1, 0, 0, 62),
            BackgroundColor3 = tb:get("row"),
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 33,
            Parent = uiPage,
        })
        instance.corner(scaleCard, 5)
        instance.padding(scaleCard, 8, 10, 8, 10)
        tb:bind(scaleCard, "BackgroundColor3", "row")

        local scaleTitle = instance.create("TextLabel", {
            Text = "UI scale",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(0.5, 0, 0, 20),
            ZIndex = 34,
            Parent = scaleCard,
        })
        tb:bind(scaleTitle, "TextColor3", "text")

        local scaleReadout = instance.create("TextLabel", {
            Name = "ScaleValue",
            Text = string.format("%.2fx", win._scale),
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(50, 20),
            Position = UDim2.new(1, -50, 0, 0),
            ZIndex = 34,
            Parent = scaleCard,
        })
        instance.corner(scaleReadout, 4)
        tb:bind(scaleReadout, "BackgroundColor3", "input")
        tb:bind(scaleReadout, "TextColor3", "text")

        local autoPill = instance.create("TextButton", {
            Name = "AutoScaleBtn",
            Text = "Auto",
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            AutoButtonColor = false,
            TextColor3 = if win._autoScale then tb:get("ink") else tb:get("muted"),
            BackgroundColor3 = if win._autoScale then tb:get("accent") else tb:get("input"),
            Size = UDim2.fromOffset(46, 20),
            Position = UDim2.new(1, -102, 0, 0),
            ZIndex = 34,
            Parent = scaleCard,
        })
        instance.corner(autoPill, 4)

        local scaleTrack = instance.create("TextButton", {
            Name = "ScaleTrack",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 26),
            Size = UDim2.new(1, 0, 0, 22),
            ZIndex = 34,
            Parent = scaleCard,
        })

        local scaleRail = instance.create("Frame", {
            Position = UDim2.new(0, 4, 0.5, -3),
            Size = UDim2.new(1, -8, 0, 7),
            BackgroundColor3 = tb:get("rail"),
            BorderSizePixel = 0,
            ZIndex = 34,
            Parent = scaleTrack,
        })
        instance.corner(scaleRail, 3)
        tb:bind(scaleRail, "BackgroundColor3", "rail")

        local scaleFill = instance.create("Frame", {
            BackgroundColor3 = tb:get("fill"),
            BorderSizePixel = 0,
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 35,
            Parent = scaleRail,
        })
        instance.corner(scaleFill, 3)
        tb:bind(scaleFill, "BackgroundColor3", "fill")

        local scaleHandle = instance.create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(6, 16),
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            ZIndex = 36,
            Parent = scaleRail,
        })
        instance.corner(scaleHandle, 2)
        tb:bind(scaleHandle, "BackgroundColor3", "accent")

        local MIN_SCALE = 0.60
        local MAX_SCALE = 1.40
        local STEP_SCALE = 0.05

        local function syncScaleVisual(animated: boolean)
            local s = math.clamp(win._scale, MIN_SCALE, MAX_SCALE)
            local pct = (s - MIN_SCALE) / (MAX_SCALE - MIN_SCALE)
            scaleReadout.Text = string.format("%.2fx", win._scale)
            autoPill.BackgroundColor3 = if win._autoScale then tb:get("accent") else tb:get("input")
            autoPill.TextColor3 = if win._autoScale then tb:get("ink") else tb:get("muted")

            if animated and win._animations then
                runtime.tween(scaleFill, runtime.Presets.Glide, { Size = UDim2.new(pct, 0, 1, 0) }, true)
                runtime.tween(scaleHandle, runtime.Presets.Glide, { Position = UDim2.fromScale(pct, 0.5) }, true)
            else
                scaleFill.Size = UDim2.new(pct, 0, 1, 0)
                scaleHandle.Position = UDim2.fromScale(pct, 0.5)
            end
        end

        local draggingScale = false
        local updateScaleFromX = runtime.frameThrottle(function(x: number)
            if not draggingScale then return end
            local absX = scaleRail.AbsolutePosition.X
            local absW = math.max(1, scaleRail.AbsoluteSize.X)
            local pct = math.clamp((x - absX) / absW, 0, 1)
            local raw = MIN_SCALE + pct * (MAX_SCALE - MIN_SCALE)
            local stepped = MIN_SCALE + math.round((raw - MIN_SCALE) / STEP_SCALE) * STEP_SCALE
            win:SetScale(math.clamp(stepped, MIN_SCALE, MAX_SCALE))
            syncScaleVisual(true)
        end)

        scaleTrack.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                draggingScale = true
                runtime.tween(scaleHandle, runtime.Presets.Fast, { Size = UDim2.fromOffset(6, 20) }, win._animations)
                updateScaleFromX(input.Position.X)
            end
        end)

        if runtime.UserInputService then
            table.insert(dragConns, runtime.UserInputService.InputEnded:Connect(function(input)
                if draggingScale and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                    draggingScale = false
                    runtime.tween(scaleHandle, runtime.Presets.Fast, { Size = UDim2.fromOffset(6, 16) }, win._animations)
                end
            end))
            table.insert(dragConns, runtime.UserInputService.InputChanged:Connect(function(input)
                if draggingScale and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    updateScaleFromX(input.Position.X)
                end
            end))
        end

        autoPill.MouseButton1Click:Connect(function()
            win:SetScale(nil)
            syncScaleVisual(true)
        end)

        syncScaleVisual(false)

        -- Helper for clean card setting rows in UI Settings
        local uiOrder = 2
        local function makeCardRow(labelText: string): Frame
            local r = instance.create("Frame", {
                Name = "Setting_" .. labelText,
                Size = UDim2.new(1, 0, 0, 38),
                BackgroundColor3 = tb:get("row"),
                BackgroundTransparency = 0.25,
                BorderSizePixel = 0,
                LayoutOrder = uiOrder,
                ZIndex = 33,
                Parent = uiPage,
            }) :: Frame
            uiOrder += 1
            instance.corner(r, 5)
            instance.padding(r, 0, 10, 0, 10)
            tb:bind(r, "BackgroundColor3", "row")

            local lbl = instance.create("TextLabel", {
                Text = labelText,
                Font = Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -130, 1, 0),
                ZIndex = 34,
                Parent = r,
            })
            tb:bind(lbl, "TextColor3", "text")
            return r
        end

        local function addInPlaceSwitch(labelText: string, getVal: () -> boolean, setVal: (boolean) -> ())
            local r = makeCardRow(labelText)
            local cur = getVal()

            local sw = instance.create("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = if cur then tb:get("accent") else tb:get("hover"),
                Size = UDim2.fromOffset(38, 20),
                Position = UDim2.new(1, -38, 0.5, -10),
                ZIndex = 34,
                Parent = r,
            })
            instance.corner(sw, 10)

            local knob = instance.create("Frame", {
                BackgroundColor3 = if cur then tb:get("ink") else tb:get("muted"),
                Size = UDim2.fromOffset(16, 16),
                Position = UDim2.fromOffset(if cur then 20 else 2, 2),
                BorderSizePixel = 0,
                ZIndex = 35,
                Parent = sw,
            })
            instance.corner(knob, 8)

            local function paintSw(v: boolean, anim: boolean)
                runtime.tween(sw, runtime.Presets.Spring, {
                    BackgroundColor3 = if v then tb:get("accent") else tb:get("hover"),
                }, anim)
                runtime.tween(knob, runtime.Presets.Spring, {
                    Position = UDim2.fromOffset(if v then 20 else 2, 2),
                    BackgroundColor3 = if v then tb:get("ink") else tb:get("muted"),
                }, anim)
            end

            sw.MouseButton1Click:Connect(function()
                local nextV = not getVal()
                setVal(nextV)
                paintSw(nextV, win._animations)
            end)
        end

        -- 2. Interface density segmented pill (Standard | Compact)
        local densityRow = makeCardRow("Interface density")
        local densityBtn = instance.create("TextButton", {
            Text = win._density,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(104, 26),
            Position = UDim2.new(1, -104, 0.5, -13),
            ZIndex = 34,
            Parent = densityRow,
        })
        instance.corner(densityBtn, 4)
        tb:bind(densityBtn, "TextColor3", "text")
        instance.attachHover(densityBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)
        densityBtn.MouseButton1Click:Connect(function()
            local nextD = if win._density == "Standard" then "Compact" else "Standard"
            win:SetDensity(nextD)
            densityBtn.Text = nextD
        end)

        -- 3. Collapse sidebar, Animations, Touch targets switches (all in-place!)
        addInPlaceSwitch("Collapse sidebar", function() return win._collapsed end, function(v) win:SetCollapsed(v) end)
        addInPlaceSwitch("Animations", function() return win._animations end, function(v) win._animations = v end)
        addInPlaceSwitch("Touch targets", function() return win._touch end, function(v) win:SetTouch(v) end)

        -- =========================================================
        -- TAB 3: SAVE CONFIGS
        -- =========================================================
        local cfgPage = tabPages["Save Configs"]
        local profiles = { "Default", "Custom 1", "Custom 2" }

        local profRow = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = tb:get("row"),
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 33,
            Parent = cfgPage,
        })
        instance.corner(profRow, 5)
        instance.padding(profRow, 0, 10, 0, 10)
        tb:bind(profRow, "BackgroundColor3", "row")

        local profLbl = instance.create("TextLabel", {
            Text = "Active profile",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -120, 1, 0),
            ZIndex = 34,
            Parent = profRow,
        })
        tb:bind(profLbl, "TextColor3", "text")

        local statusLabel: TextLabel
        local profBtn = instance.create("TextButton", {
            Text = win._profile,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(108, 26),
            Position = UDim2.new(1, -108, 0.5, -13),
            ZIndex = 34,
            Parent = profRow,
        })
        instance.corner(profBtn, 4)
        tb:bind(profBtn, "TextColor3", "text")
        instance.attachHover(profBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)

        local function updateCfgStatus()
            if statusLabel then
                statusLabel.Text = if win._profiles[win._profile]
                    then ("Saved snapshot ready for " .. win._profile .. ".")
                    else ("No saved snapshot for " .. win._profile .. " yet.")
            end
        end

        profBtn.MouseButton1Click:Connect(function()
            local idx = table.find(profiles, win._profile) or 1
            win._profile = profiles[(idx % #profiles) + 1]
            profBtn.Text = win._profile
            updateCfgStatus()
        end)

        local actRow = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = tb:get("row"),
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            LayoutOrder = 2,
            ZIndex = 33,
            Parent = cfgPage,
        })
        instance.corner(actRow, 5)
        instance.padding(actRow, 0, 10, 0, 10)
        tb:bind(actRow, "BackgroundColor3", "row")

        local actLbl = instance.create("TextLabel", {
            Text = "Configuration",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -180, 1, 0),
            ZIndex = 34,
            Parent = actRow,
        })
        tb:bind(actLbl, "TextColor3", "text")

        local saveBtn = instance.create("TextButton", {
            Text = "Save",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(52, 26),
            Position = UDim2.new(1, -168, 0.5, -13),
            ZIndex = 34,
            Parent = actRow,
        })
        instance.corner(saveBtn, 4)
        tb:bind(saveBtn, "TextColor3", "text")
        instance.attachHover(saveBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)

        local loadBtn = instance.create("TextButton", {
            Text = "Load",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(52, 26),
            Position = UDim2.new(1, -112, 0.5, -13),
            ZIndex = 34,
            Parent = actRow,
        })
        instance.corner(loadBtn, 4)
        tb:bind(loadBtn, "TextColor3", "text")
        instance.attachHover(loadBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)

        local delBtn = instance.create("TextButton", {
            Text = "Delete",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            BackgroundColor3 = tb:get("input"),
            Size = UDim2.fromOffset(52, 26),
            Position = UDim2.new(1, -56, 0.5, -13),
            ZIndex = 34,
            Parent = actRow,
        })
        instance.corner(delBtn, 4)
        tb:bind(delBtn, "TextColor3", "muted")
        instance.attachHover(delBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)

        statusLabel = instance.create("TextLabel", {
            Text = "",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 22),
            LayoutOrder = 3,
            ZIndex = 33,
            Parent = cfgPage,
        }) :: TextLabel
        instance.padding(statusLabel, 0, 4, 0, 4)
        tb:bind(statusLabel, "TextColor3", "muted")
        updateCfgStatus()

        saveBtn.MouseButton1Click:Connect(function()
            win._profiles[win._profile] = win:Snapshot()
            updateCfgStatus()
            win:Notify("Saved profile: " .. win._profile)
        end)
        loadBtn.MouseButton1Click:Connect(function()
            local snap = win._profiles[win._profile]
            if snap then
                win:Restore(snap)
                win:Notify("Loaded profile: " .. win._profile)
            else
                win:Notify("No saved configuration for " .. win._profile)
            end
        end)
        delBtn.MouseButton1Click:Connect(function()
            self:Confirm(
                "Delete saved configuration?",
                "This removes the saved snapshot for " .. win._profile .. ", not your current values.",
                function()
                    win._profiles[win._profile] = nil
                    win:Notify("Saved configuration deleted")
                end
            )
        end)

        -- Subtle Footer Divider + Footer Bar
        local divider = instance.create("Frame", {
            Name = "Divider",
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 0.4,
            BorderSizePixel = 0,
            LayoutOrder = 98,
            ZIndex = 32,
            Parent = body,
        })
        tb:bind(divider, "BackgroundColor3", "hover")

        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            LayoutOrder = 99,
            ZIndex = 32,
            Parent = body,
        })

        local resetBtn = instance.create("TextButton", {
            Text = "Reset defaults",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(114, 26),
            Position = UDim2.new(0, 2, 0.5, -13),
            ZIndex = 33,
            Parent = foot,
        })
        tb:bind(resetBtn, "TextColor3", "muted")
        resetBtn.MouseButton1Click:Connect(function()
            self:Confirm("Reset defaults?", "Reset interface theme, scale, and layout settings to defaults.", function()
                win:SetTheme("Original")
                win:SetDensity("Standard")
                win:SetScale(nil)
                win:SetCollapsed(false)
                win:SetTouch(false)
                win._animations = true
                win:Notify("Defaults restored")
            end)
        end)

        local doneBtn = instance.create("TextButton", {
            Text = "Done",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("row"),
            Size = UDim2.fromOffset(64, 26),
            Position = UDim2.new(1, -64, 0.5, -13),
            ZIndex = 33,
            Parent = foot,
        })
        instance.corner(doneBtn, 4)
        tb:bind(doneBtn, "TextColor3", "text")
        instance.attachHover(doneBtn, tb, "row", "hover", nil, runtime, function() return win._animations end)
        doneBtn.MouseButton1Click:Connect(function() self:Close() end)
    end, cleanupSettingsDrags, true)
end

function popover:Destroy()
    if self._escConn then
        self._escConn:Disconnect()
        self._escConn = nil
    end
    self:Close()
end

return popover
