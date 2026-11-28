--!strict
-- src/components/popover.lua
-- Unified V18 overlay manager: anchored Popover, Settings panel, Right-click Context Menu, Confirm Dialog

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

    -- Transparent click-away catcher behind popovers/menus
    local backdrop = instance.create("TextButton", {
        Name = "OverlayBackdrop",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 29,
        Parent = root,
    })

    -- Main anchored Popover (.pop)
    local pop = instance.create("Frame", {
        Name = "Popover",
        Size = UDim2.fromOffset(260, 200),
        BackgroundColor3 = tb:get("pop"),
        BorderSizePixel = 0,
        Visible = false,
        ClipsDescendants = true,
        ZIndex = 30,
        Parent = root,
    })
    instance.corner(pop, 5)
    instance.padding(pop, 9, 9, 9, 9)
    local popStroke = instance.stroke(pop, tb:get("hover"), 1, 0.35)
    tb:bind(pop, "BackgroundColor3", "pop")
    tb:bind(popStroke, "Color", "hover")

    local popHead = instance.create("Frame", {
        Name = "PopHead",
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        ZIndex = 31,
        Parent = pop,
    })

    local popTitle = instance.create("TextLabel", {
        Name = "Title",
        Text = "",
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(3, 0),
        Size = UDim2.new(1, -30, 1, 0),
        ZIndex = 31,
        Parent = popHead,
    })
    tb:bind(popTitle, "TextColor3", "text")

    local popClose = instance.create("TextButton", {
        Name = "CloseBtn",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(24, 24),
        Position = UDim2.new(1, -24, 0, 1),
        ZIndex = 32,
        Parent = popHead,
    })
    instance.corner(popClose, 4)
    local popCloseIcon = icons.create("x", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(13, 13),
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
        Position = UDim2.fromOffset(0, 30),
        Size = UDim2.new(1, 0, 1, -30),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ZIndex = 31,
        Parent = pop,
    })
    tb:bind(popBody, "ScrollBarImageColor3", "muted")
    instance.list(popBody, { Padding = UDim.new(0, 4) })

    -- Context Menu (.menu)
    local menu = instance.create("Frame", {
        Name = "ContextMenu",
        Size = UDim2.fromOffset(158, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("pop"),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 34,
        Parent = root,
    })
    instance.corner(menu, 4)
    instance.padding(menu, 4, 4, 4, 4)
    local menuStroke = instance.stroke(menu, tb:get("hover"), 1, 0.35)
    instance.list(menu, { Padding = UDim.new(0, 2) })
    tb:bind(menu, "BackgroundColor3", "pop")
    tb:bind(menuStroke, "Color", "hover")

    -- Confirm Dialog (dialog)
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
        Size = UDim2.fromOffset(280, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("pop"),
        BorderSizePixel = 0,
        ZIndex = 46,
        Parent = dialogMask,
    })
    instance.corner(dialog, 5)
    instance.padding(dialog, 13, 13, 13, 13)
    local dlgStroke = instance.stroke(dialog, tb:get("hover"), 1, 0.25)
    instance.list(dialog, { Padding = UDim.new(0, 8) })
    tb:bind(dialog, "BackgroundColor3", "pop")
    tb:bind(dlgStroke, "Color", "hover")

    local dlgTitle = instance.create("TextLabel", {
        Name = "Title",
        Text = "",
        Font = Enum.Font.GothamBold,
        TextSize = 13,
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
        TextSize = 11,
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
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        ZIndex = 47,
        Parent = dialog,
    })
    instance.list(dlgFoot, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 6),
    })

    local cancelBtn = instance.create("TextButton", {
        Name = "Cancel",
        Text = "Cancel",
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(64, 24),
        ZIndex = 48,
        Parent = dlgFoot,
    })
    instance.corner(cancelBtn, 3)
    tb:bind(cancelBtn, "TextColor3", "text")
    instance.attachHover(cancelBtn, tb, "input", "hover", nil, runtime, function()
        return window._animations
    end)

    local confirmBtn = instance.create("TextButton", {
        Name = "Confirm",
        Text = "Confirm",
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = tb:get("ink"),
        BackgroundColor3 = tb:get("accent"),
        Size = UDim2.fromOffset(68, 24),
        ZIndex = 48,
        Parent = dlgFoot,
    })
    instance.corner(confirmBtn, 3)
    tb:bind(confirmBtn, "TextColor3", "ink")
    tb:bind(confirmBtn, "BackgroundColor3", "accent")

    local self = setmetatable({
        _window = window,
        _backdrop = backdrop,
        _pop = pop,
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

    popClose.MouseButton1Click:Connect(function()
        self:Close()
    end)

    backdrop.MouseButton1Click:Connect(function()
        self:Close()
    end)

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
    local scale = self._window._scale or 1
    local rootPos = root.AbsolutePosition
    local rootSize = root.AbsoluteSize / scale
    local aPos = anchor.AbsolutePosition
    local aSize = anchor.AbsoluteSize

    local relLeft = (aPos.X - rootPos.X) / scale
    local relTop = (aPos.Y - rootPos.Y) / scale
    local relBottom = (aPos.Y + aSize.Y - rootPos.Y) / scale

    local maxW = math.max(160, rootSize.X - 18)
    local w = math.min(width, maxW)
    local maxH = math.max(110, rootSize.Y - 46)
    local h = math.min(height, maxH)

    local x = math.clamp(relLeft, 7, math.max(7, rootSize.X - w - 7))
    local y = relBottom + 6
    if y + h > rootSize.Y - 7 and relTop > h + 6 then
        y = relTop - h - 6
    end
    y = math.clamp(y, 40, math.max(40, rootSize.Y - h - 7))

    panel.Size = UDim2.fromOffset(math.round(w), math.round(h))
    panel.Position = UDim2.fromOffset(math.round(x), math.round(y))
end

function popover:Close()
    if self._onClose then
        local fn = self._onClose
        self._onClose = nil
        pcall(fn)
    end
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
    onClose: (() -> ())?
)
    if self:IsOpen(kind, anchor) then
        self:Close()
        return
    end
    self:Close()

    self._anchor = anchor
    self._kind = kind
    self._onClose = onClose
    self._popTitle.Text = title
    self._popBody.CanvasPosition = Vector2.zero

    buildFn(self._popBody)

    self:_position(self._pop, anchor, width, height)
    self._backdrop.Visible = true
    self._pop.Visible = true

    if self._window._animations then
        local targetPos = self._pop.Position
        self._pop.Position = UDim2.fromOffset(targetPos.X.Offset, targetPos.Y.Offset - 4)
        runtime.tween(self._pop, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = targetPos,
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
            Size = UDim2.new(1, 0, 0, 26),
            LayoutOrder = i,
            ZIndex = 35,
            Parent = self._menu,
        })
        instance.corner(btn, 3)
        instance.padding(btn, 0, 7, 0, 7)
        instance.attachHover(btn, tb, "transparent", "hover", nil, runtime, function()
            return self._window._animations
        end)

        local ic = icons.create(item.icon, {
            Size = UDim2.fromOffset(13, 13),
            Position = UDim2.new(0, 0, 0.5, -6),
            ZIndex = 36,
            Parent = btn,
        })
        if ic then tb:bind(ic, "ImageColor3", "muted") end

        local lbl = instance.create("TextLabel", {
            Text = item.label,
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(19, 0),
            Size = UDim2.new(1, -19, 1, 0),
            ZIndex = 36,
            Parent = btn,
        })
        tb:bind(lbl, "TextColor3", "text")

        btn.MouseButton1Click:Connect(function()
            self:Close()
            item.onClick()
        end)
    end

    local approxHeight = #items * 28 + 8
    self:_position(self._menu, anchor, 158, approxHeight)
    self._menu.Size = UDim2.fromOffset(158, 0)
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

function popover:OpenSettings(anchor: GuiObject, initialTab: string?)
    if initialTab then
        self._settingsTab = initialTab
    end
    local win = self._window
    local tb = win._themeBinder

    local function renderSettings()
        self:Open("Settings", anchor, "settings", 316, 336, function(body)
            -- 3-tab segmented switcher (Themes / UI Settings / Save Configs)
            local tabBar = instance.create("Frame", {
                Name = "SettingsTabs",
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundColor3 = tb:get("input"),
                BorderSizePixel = 0,
                LayoutOrder = 1,
                ZIndex = 32,
                Parent = body,
            })
            instance.corner(tabBar, 3)
            instance.padding(tabBar, 2, 2, 2, 2)
            tb:bind(tabBar, "BackgroundColor3", "input")

            local tabNames = { "Themes", "UI Settings", "Save Configs" }
            for idx, name in ipairs(tabNames) do
                local isSel = self._settingsTab == name
                local tBtn = instance.create("TextButton", {
                    Name = "Tab_" .. name,
                    Text = name,
                    Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                    TextSize = 10,
                    TextColor3 = if isSel then tb:get("text") else tb:get("muted"),
                    BackgroundColor3 = if isSel then tb:get("hover") else tb:get("input"),
                    BackgroundTransparency = if isSel then 0 else 1,
                    Position = UDim2.fromScale((idx - 1) / 3, 0),
                    Size = UDim2.fromScale(1 / 3, 1),
                    ZIndex = 33,
                    Parent = tabBar,
                })
                instance.corner(tBtn, 3)
                tBtn.MouseButton1Click:Connect(function()
                    self._settingsTab = name
                    self:Close()
                    renderSettings()
                end)
            end

            local order = 2
            local function addSettingRow(labelText: string, buildRight: (row: Frame) -> ())
                local sRow = instance.create("Frame", {
                    Name = "Setting_" .. labelText,
                    Size = UDim2.new(1, 0, 0, 30),
                    BackgroundTransparency = 1,
                    LayoutOrder = order,
                    ZIndex = 32,
                    Parent = body,
                })
                order += 1
                instance.corner(sRow, 3)
                instance.padding(sRow, 0, 6, 0, 6)

                local lbl = instance.create("TextLabel", {
                    Text = labelText,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 11,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -110, 1, 0),
                    ZIndex = 33,
                    Parent = sRow,
                })
                tb:bind(lbl, "TextColor3", "text")
                buildRight(sRow)
            end

            local function addMiniSwitch(parentRow: Frame, value: boolean, onToggle: (boolean) -> ())
                local sw = instance.create("TextButton", {
                    Text = "",
                    BackgroundColor3 = if value then tb:get("accent") else tb:get("hover"),
                    Size = UDim2.fromOffset(30, 16),
                    Position = UDim2.new(1, -30, 0.5, -8),
                    ZIndex = 33,
                    Parent = parentRow,
                })
                instance.corner(sw, 8)

                local knob = instance.create("Frame", {
                    BackgroundColor3 = if value then tb:get("ink") else tb:get("muted"),
                    Size = UDim2.fromOffset(12, 12),
                    Position = UDim2.fromOffset(if value then 16 else 2, 2),
                    BorderSizePixel = 0,
                    ZIndex = 34,
                    Parent = sw,
                })
                instance.corner(knob, 6)

                sw.MouseButton1Click:Connect(function()
                    onToggle(not value)
                    self:Close()
                    renderSettings()
                end)
            end

            local function addCycleBtn(parentRow: Frame, currentText: string, onClick: () -> ())
                local btn = instance.create("TextButton", {
                    Text = currentText,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 10,
                    TextColor3 = tb:get("text"),
                    BackgroundColor3 = tb:get("input"),
                    Size = UDim2.fromOffset(92, 22),
                    Position = UDim2.new(1, -92, 0.5, -11),
                    ZIndex = 33,
                    Parent = parentRow,
                })
                instance.corner(btn, 3)
                tb:bind(btn, "TextColor3", "text")
                instance.attachHover(btn, tb, "input", "hover", nil, runtime, function()
                    return win._animations
                end)
                btn.MouseButton1Click:Connect(function()
                    onClick()
                    self:Close()
                    renderSettings()
                end)
            end

            if self._settingsTab == "Themes" then
                for _, tName in ipairs(themes.list()) do
                    local pal = themes.get(tName)
                    local isSel = win._themeName == tName
                    local tRow = instance.create("TextButton", {
                        Name = "Theme_" .. tName,
                        Text = "",
                        BackgroundColor3 = if isSel then tb:get("hover") else tb:get("pop"),
                        BackgroundTransparency = if isSel then 0 else 1,
                        Size = UDim2.new(1, 0, 0, 30),
                        LayoutOrder = order,
                        ZIndex = 32,
                        Parent = body,
                    })
                    order += 1
                    instance.corner(tRow, 4)
                    instance.padding(tRow, 0, 8, 0, 8)
                    instance.attachHover(tRow, tb, "transparent", "hover", function()
                        return win._themeName == tName
                    end, runtime, function()
                        return win._animations
                    end)

                    -- 4 theme color swatches (main, row, hover, accent) matching HTML
                    local swKeys = { "main", "row", "hover", "accent" }
                    for sIdx, key in ipairs(swKeys) do
                        local bar = instance.create("Frame", {
                            Size = UDim2.fromOffset(9, 12),
                            Position = UDim2.new(0, (sIdx - 1) * 11, 0.5, -6),
                            BackgroundColor3 = pal[key],
                            BorderSizePixel = 0,
                            ZIndex = 33,
                            Parent = tRow,
                        })
                        instance.corner(bar, 2)
                    end

                    local lbl = instance.create("TextLabel", {
                        Text = tName,
                        Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                        TextSize = 11,
                        TextColor3 = tb:get("text"),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(50, 0),
                        Size = UDim2.new(1, -70, 1, 0),
                        ZIndex = 33,
                        Parent = tRow,
                    })
                    tb:bind(lbl, "TextColor3", "text")

                    if isSel then
                        local chk = icons.create("check", {
                            Size = UDim2.fromOffset(13, 13),
                            Position = UDim2.new(1, -15, 0.5, -6),
                            ZIndex = 33,
                            Parent = tRow,
                        })
                        if chk then tb:bind(chk, "ImageColor3", "text") end
                    end

                    tRow.MouseButton1Click:Connect(function()
                        win:SetTheme(tName)
                        self:Close()
                        renderSettings()
                    end)
                end
            elseif self._settingsTab == "UI Settings" then
                addSettingRow("Interface density", function(r)
                    addCycleBtn(r, win._density, function()
                        win:SetDensity(if win._density == "Standard" then "Compact" else "Standard")
                    end)
                end)

                local scales = { 0.75, 0.85, 1.0, 1.1, 1.25 }
                addSettingRow("UI scale", function(r)
                    addCycleBtn(r, tostring(math.round(win._scale * 100)) .. "%", function()
                        local nextIdx = 1
                        for i, s in ipairs(scales) do
                            if math.abs(s - win._scale) < 0.01 then
                                nextIdx = (i % #scales) + 1
                                break
                            end
                        end
                        win:SetScale(scales[nextIdx])
                    end)
                end)

                addSettingRow("Collapse sidebar", function(r)
                    addMiniSwitch(r, win._collapsed, function(v)
                        win:SetCollapsed(v)
                    end)
                end)

                addSettingRow("Animations", function(r)
                    addMiniSwitch(r, win._animations, function(v)
                        win._animations = v
                    end)
                end)

                addSettingRow("Touch targets", function(r)
                    addMiniSwitch(r, win._touch, function(v)
                        win:SetTouch(v)
                    end)
                end)
            else
                local profiles = { "Default", "Custom 1", "Custom 2" }
                addSettingRow("Profile", function(r)
                    addCycleBtn(r, win._profile, function()
                        local idx = table.find(profiles, win._profile) or 1
                        win._profile = profiles[(idx % #profiles) + 1]
                    end)
                end)

                addSettingRow("Configuration", function(r)
                    local loadBtn = instance.create("TextButton", {
                        Text = "Load",
                        Font = Enum.Font.GothamMedium,
                        TextSize = 10,
                        TextColor3 = tb:get("text"),
                        BackgroundColor3 = tb:get("input"),
                        Size = UDim2.fromOffset(44, 22),
                        Position = UDim2.new(1, -44, 0.5, -11),
                        ZIndex = 33,
                        Parent = r,
                    })
                    instance.corner(loadBtn, 3)
                    tb:bind(loadBtn, "TextColor3", "text")
                    instance.attachHover(loadBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)

                    local saveBtn = instance.create("TextButton", {
                        Text = "Save",
                        Font = Enum.Font.GothamMedium,
                        TextSize = 10,
                        TextColor3 = tb:get("text"),
                        BackgroundColor3 = tb:get("input"),
                        Size = UDim2.fromOffset(44, 22),
                        Position = UDim2.new(1, -92, 0.5, -11),
                        ZIndex = 33,
                        Parent = r,
                    })
                    instance.corner(saveBtn, 3)
                    tb:bind(saveBtn, "TextColor3", "text")
                    instance.attachHover(saveBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)

                    saveBtn.MouseButton1Click:Connect(function()
                        win._profiles[win._profile] = win:Snapshot()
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
                end)

                addSettingRow("Saved profile", function(r)
                    addCycleBtn(r, "Delete", function()
                        self:Confirm(
                            "Delete saved configuration?",
                            "This removes the saved snapshot for " .. win._profile .. ", not your current values.",
                            function()
                                win._profiles[win._profile] = nil
                                win:Notify("Saved configuration deleted")
                            end
                        )
                    end)
                end)
            end

            -- Footer (Reset defaults + Done)
            local foot = instance.create("Frame", {
                Name = "Footer",
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
                LayoutOrder = 99,
                ZIndex = 32,
                Parent = body,
            })

            local resetBtn = instance.create("TextButton", {
                Text = "Reset defaults",
                Font = Enum.Font.GothamMedium,
                TextSize = 10,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(96, 24),
                Position = UDim2.new(0, 2, 0.5, -12),
                ZIndex = 33,
                Parent = foot,
            })
            tb:bind(resetBtn, "TextColor3", "muted")
            resetBtn.MouseButton1Click:Connect(function()
                self:Confirm("Reset defaults?", "Reset current interface settings to defaults.", function()
                    win:SetTheme("Original")
                    win:SetDensity("Standard")
                    win:SetScale(1.0)
                    win:SetCollapsed(false)
                    win:SetTouch(false)
                    win._animations = true
                    win:Notify("Defaults restored")
                end)
            end)

            local doneBtn = instance.create("TextButton", {
                Text = "Done",
                Font = Enum.Font.GothamMedium,
                TextSize = 10,
                TextColor3 = tb:get("text"),
                BackgroundColor3 = tb:get("input"),
                Size = UDim2.fromOffset(52, 22),
                Position = UDim2.new(1, -52, 0.5, -11),
                ZIndex = 33,
                Parent = foot,
            })
            instance.corner(doneBtn, 3)
            tb:bind(doneBtn, "TextColor3", "text")
            instance.attachHover(doneBtn, tb, "input", "hover", nil, runtime, function() return win._animations end)
            doneBtn.MouseButton1Click:Connect(function()
                self:Close()
            end)
        end)
    end

    renderSettings()
end

function popover:Destroy()
    if self._escConn then
        self._escConn:Disconnect()
        self._escConn = nil
    end
    self:Close()
end

return popover
