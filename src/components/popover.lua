--!strict
-- src/components/popover.lua
-- SubUI V19 Shared OverlayManager: stack-based borderless overlays, window-scoped dimmer, Component E (Updates), Component F (UI Settings)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local positionEngine = require(utility.positionEngine)
local motionEngine = require(utility.motionEngine)
local updatesModal = require(script.Parent.updatesModal)
local settingsModal = require(script.Parent.settingsModal)

local popover = {}
popover.__index = popover

export type OpenOptions = {
    hideHeader: boolean?,
    hideScrollbar: boolean?,
    nested: boolean?,
    dimTransparency: number?,
    duration: number?,
    animType: ("slide" | "scale")?,
    gap: number?,
    placement: positionEngine.PlacementMode?,
    cornerRadius: number?,
}

local function clearChildren(frame: Instance)
    for _, child in ipairs(frame:GetChildren()) do
        if child:IsA("GuiObject") then
            child:Destroy()
        end
    end
end

function popover.new(window: any)
    local tb = window._themeBinder
    local root = window._overlayRoot or window._mainFrame
    local mainWin = window._mainFrame

    -- Full-screen transparent click catcher prevents outside clicks from hitting underlying controls
    local backdrop = instance.create("TextButton", {
        Name = "OutsideCatcher",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 59,
        Parent = root,
    })

    -- Window-scoped dimming layer (only dims the SubUI window, never the entire Roblox viewport)
    local dimmer = instance.create("Frame", {
        Name = "WindowDimmer",
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 60,
        Parent = root,
    })
    instance.corner(dimmer, style.Radii.Window)

    local dialogMask: TextButton? = nil
    local boundsConns: { RBXScriptConnection } = {}

    local function syncWindowBounds(target: GuiObject)
        if not mainWin or not mainWin.Parent then return end
        local s = math.max(0.5, window._scale or 1)
        local rootPos = root.AbsolutePosition
        local mPos = mainWin.AbsolutePosition
        local mSize = mainWin.AbsoluteSize
        local rx = (mPos.X - rootPos.X) / s
        local ry = (mPos.Y - rootPos.Y) / s
        local rw = if mSize.X > 0 then (mSize.X / s) else mainWin.Size.X.Offset
        local rh = if mSize.Y > 0 then (mSize.Y / s) else mainWin.Size.Y.Offset
        target.Position = UDim2.fromOffset(math.round(rx), math.round(ry))
        target.Size = UDim2.fromOffset(math.round(rw), math.round(rh))
    end

    local function syncDimmerBounds()
        syncWindowBounds(dimmer)
        if dialogMask then
            syncWindowBounds(dialogMask)
        end
    end

    table.insert(boundsConns, mainWin:GetPropertyChangedSignal("AbsolutePosition"):Connect(syncDimmerBounds))
    table.insert(boundsConns, mainWin:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncDimmerBounds))

    local menu = instance.create("ScrollingFrame", {
        Name = "ContextMenu",
        Size = UDim2.fromOffset(188, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        ScrollBarThickness = 2,
        BackgroundColor3 = tb:get("pop"),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 68,
        Parent = root,
    })
    instance.corner(menu, style.Radii.Overlay)
    instance.padding(menu, 6, 6, 6, 6)
    instance.shadow(menu, 24, style.Alpha.Shadow, root)
    instance.list(menu, { Padding = UDim.new(0, 2) })
    tb:bind(menu, "BackgroundColor3", "pop")

    dialogMask = instance.create("TextButton", {
        Name = "DialogBackdrop",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 0),
        Visible = false,
        ZIndex = 80,
        Parent = root,
    }) :: TextButton
    syncDimmerBounds()

    local dialog = instance.create("Frame", {
        Name = "ConfirmDialog",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(336, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("pop"),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        ZIndex = 82,
        Parent = dialogMask,
    })
    instance.corner(dialog, style.Radii.Overlay)
    instance.padding(dialog, 16, 16, 16, 16)
    instance.shadow(dialog, 32, style.Alpha.Shadow, dialogMask)
    instance.list(dialog, { Padding = UDim.new(0, 10) })
    tb:bind(dialog, "BackgroundColor3", "pop")

    local dlgTitle = instance.create("TextLabel", {
        Name = "Title",
        Text = "",
        Font = Enum.Font.GothamBold,
        TextSize = style.Text.CardTitle,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 83,
        Parent = dialog,
    })
    style.applySemiBold(dlgTitle :: TextLabel)
    tb:bind(dlgTitle, "TextColor3", "text")

    local dlgBody = instance.create("TextLabel", {
        Name = "Body",
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = style.Text.Label,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 83,
        Parent = dialog,
    })
    tb:bind(dlgBody, "TextColor3", "muted")

    local dlgFoot = instance.create("Frame", {
        Name = "Foot",
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        ZIndex = 83,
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
        AutoButtonColor = false,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("hover"),
        Size = UDim2.fromOffset(76, 28),
        ZIndex = 84,
        Parent = dlgFoot,
    })
    instance.corner(cancelBtn, style.Radii.Control)
    tb:bind(cancelBtn, "TextColor3", "text")
    instance.attachHover(cancelBtn, tb, "hover", "selected", nil, runtime, function()
        return window._animations
    end)

    local confirmBtn = instance.create("TextButton", {
        Name = "Confirm",
        Text = "Confirm",
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = tb:get("ink"),
        BackgroundColor3 = tb:get("accent"),
        Size = UDim2.fromOffset(82, 28),
        ZIndex = 84,
        Parent = dlgFoot,
    })
    instance.corner(confirmBtn, style.Radii.Control)
    tb:bind(confirmBtn, "TextColor3", "ink")
    tb:bind(confirmBtn, "BackgroundColor3", "accent")

    local self = setmetatable({
        _window = window,
        _root = root,
        _backdrop = backdrop,
        _dimmer = dimmer,
        _syncDimmerBounds = syncDimmerBounds,
        _externalDimTrans = nil :: number?,
        _externalOnOutside = nil :: (() -> ())?,
        _stack = {} :: { any },
        _closing = {} :: { any },
        _pop = nil :: Frame?,
        _popBody = nil :: ScrollingFrame?,
        _menu = menu,
        _menuAnchor = nil :: GuiObject?,
        _dialogMask = dialogMask,
        _boundsConns = boundsConns,
        _dlgTitle = dlgTitle,
        _dlgBody = dlgBody,
        _confirmFn = nil :: (() -> ())?,
        _anchor = nil :: GuiObject?,
        _kind = "",
        _settingsTab = "Themes",
        _updateState = "Unknown",
        _token = 0,
        _zCursor = 62,
    }, popover)

    backdrop.MouseButton1Click:Connect(function()
        if self._dialogMask.Visible then
            self:_closeDialog()
        elseif #self._stack > 0 then
            self:CloseTop()
        elseif self._menu.Visible then
            self:Close()
        elseif self._externalOnOutside then
            self._externalOnOutside()
        end
    end)

    for _, object in ipairs({backdrop, dialogMask, dialog, menu}) do
        object.Active = true
        pcall(function() object.InputSink = Enum.InputSink.All end)
    end

    cancelBtn.MouseButton1Click:Connect(function()
        self:_closeDialog()
    end)
    confirmBtn.MouseButton1Click:Connect(function()
        local fn = self._confirmFn
        self:_closeDialog()
        if fn then
            local ok, err = pcall(fn)
            if not ok then warn("[SubUI Confirm Error]: " .. tostring(err)) end
        end
    end)
    dialogMask.MouseButton1Click:Connect(function()
        self:_closeDialog()
    end)

    if runtime.UserInputService then
        self._escConn = runtime.UserInputService.InputBegan:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.Escape then
                if window._capturingKey then
                    return
                end
                if dialogMask.Visible then
                    self:_closeDialog()
                elseif #self._stack > 0 then
                    self:CloseTop()
                elseif menu.Visible then
                    self:Close()
                end
            end
        end)
    end

    return self
end

local function setAnchorActive(tb: any, anchor: GuiObject?, active: boolean)
    if not anchor or not anchor.Parent then return end
    local icon = anchor:FindFirstChild("Icon")
    if icon and icon:IsA("ImageLabel") and anchor.Size.X.Offset <= 36 then
        anchor.BackgroundColor3 = if active then tb:get("selected") else tb:get("hover")
        anchor.BackgroundTransparency = if active then 0.1 else 1
        icon.ImageColor3 = if active then tb:get("text") else tb:get("muted")
    end
end

function popover:_refreshDimmer()
    local minTrans = self._externalDimTrans
    for _, entry in ipairs(self._stack) do
        local t = entry.dimTrans
        if t ~= nil then
            minTrans = if minTrans == nil then t else math.min(minTrans, t)
        end
    end
    for _, entry in ipairs(self._closing) do
        if entry.dimTrans ~= nil then
            minTrans = if minTrans == nil then entry.dimTrans else math.min(minTrans, entry.dimTrans)
        end
    end
    if self._menu.Visible then
        minTrans = if minTrans == nil then 0.75 else math.min(minTrans, 0.75)
    end
    if self._dialogMask.Visible then
        minTrans = if minTrans == nil then 0.60 else math.min(minTrans, 0.60)
    end

    local anyActive = (#self._stack > 0) or (#self._closing > 0) or self._menu.Visible or (self._externalDimTrans ~= nil) or self._dialogMask.Visible
    local top = self._stack[#self._stack]
    local dialogZ = math.max(80, self._zCursor + 4)
    if self._dialogMask.Visible then
        self._dialogMask.ZIndex = dialogZ
        local dlg = self._dialogMask:FindFirstChild("ConfirmDialog")
        if dlg and dlg:IsA("GuiObject") then dlg.ZIndex = dialogZ + 2 end
    end
    local layer = if self._dialogMask.Visible then dialogZ elseif top then top.panel.ZIndex elseif self._menu.Visible then 68 else 62
    self._backdrop.ZIndex = layer - 1
    self._backdrop.Visible = anyActive
    self:_syncInput(anyActive)

    if minTrans ~= nil and anyActive then
        self._syncDimmerBounds()
        self._dimmer.Visible = true
        runtime.tween(self._dimmer, runtime.Presets.Fast, { BackgroundTransparency = minTrans }, self._window._animations)
    else
        runtime.cancelTweens(self._dimmer)
        self._dimmer.Visible = false
        self._dimmer.BackgroundTransparency = 1
    end
end

function popover:CanInteract(target: Instance): boolean
    if not target or not target.Parent then return false end
    if self._dialogMask.Visible then return target:IsDescendantOf(self._dialogMask) end
    local top = self._stack[#self._stack]
    if top then return target == top.panel or target:IsDescendantOf(top.panel) end
    if self._menu.Visible then return target == self._menu or target:IsDescendantOf(self._menu) end
    if self._externalDimTrans ~= nil then
        local win = self._window
        return target == win._searchWrap or target:IsDescendantOf(win._searchWrap)
            or target == win._searchPop or target:IsDescendantOf(win._searchPop)
    end
    return #self._closing == 0
end

function popover:_syncInput(active: boolean)
    local win = self._window
    if not win or not win._gui or not win._gui.Parent then return end
    -- O(1) / O(stack depth) hierarchical Interactable gating without GetDescendants()
    pcall(function()
        if win._mainFrame then
            (win._mainFrame :: any).Interactable = not active
        end
        local stackCount = #self._stack
        local dialogOpen = self._dialogMask and self._dialogMask.Visible == true
        for i, entry in ipairs(self._stack) do
            if entry.panel and entry.panel.Parent then
                (entry.panel :: any).Interactable = (not dialogOpen) and (i == stackCount)
            end
        end
        if self._menu and self._menu.Parent then
            (self._menu :: any).Interactable = (not dialogOpen) and (stackCount == 0) and self._menu.Visible
        end
        local searchInteractive = (not active)
            or (self._externalDimTrans ~= nil and stackCount == 0 and not dialogOpen and not (self._menu and self._menu.Visible))
        if win._searchWrap and win._searchWrap.Parent then
            (win._searchWrap :: any).Interactable = searchInteractive
        end
        if win._searchPop and win._searchPop.Parent then
            (win._searchPop :: any).Interactable = searchInteractive
        end
    end)
    local focused = runtime.UserInputService and runtime.UserInputService:GetFocusedTextBox()
    if focused and active and not self:CanInteract(focused) then focused:ReleaseFocus() end
    if active and win._tooltip then win._tooltip:Hide() end
end

function popover:_closeDialog()
    self._confirmFn = nil
    self._dialogMask.Visible = false
    self:_refreshDimmer()
end

function popover:SetExternalDimming(dimTransparency: number?, onOutside: (() -> ())?)
    self._externalDimTrans = dimTransparency
    self._externalOnOutside = onOutside
    self:_refreshDimmer()
end

function popover:_closeInvalidEntry(target: any)
    local targetIndex: number? = nil
    for i, entry in ipairs(self._stack) do
        if entry == target then
            targetIndex = i
            break
        end
    end
    if not targetIndex then return end

    self._token += 1
    for i = #self._stack, targetIndex, -1 do
        local entry = table.remove(self._stack, i)
        if entry then self:_destroyEntry(entry) end
    end
    local top = self._stack[#self._stack]
    self._pop = if top then top.panel else nil
    self._popBody = if top then top.body else nil
    self._anchor = if top then top.anchor else nil
    self._kind = if top then top.kind else ""
    self:_refreshDimmer()
end

function popover:_destroyEntry(entry: any)
    if entry.destroyed then return end
    entry.destroyed = true
    entry.token = (entry.token or 0) + 1
    if entry.onClose then
        local fn = entry.onClose
        entry.onClose = nil
        pcall(fn)
    end
    if entry.cleanupAnchor then
        entry.cleanupAnchor()
        entry.cleanupAnchor = nil
    end
    setAnchorActive(self._window._themeBinder, entry.anchor, false)
    if entry.panel and entry.panel.Parent then
        runtime.cancelTweens(entry.panel)
        runtime.cancelTweens(entry.scaleObj)
        entry.panel:Destroy()
    end
end

function popover:CloseTop()
    local count = #self._stack
    if count == 0 then
        if self._menuCleanup then self._menuCleanup(); self._menuCleanup = nil end
        self._menu.Visible = false
        clearChildren(self._menu)
        self._menuAnchor = nil
        if #self._closing == 0 then self._zCursor = 62 end
        self:_refreshDimmer()
        return
    end

    local top = table.remove(self._stack, count)
    if count > 1 then
        local parentEntry = self._stack[count - 1]
        self._pop = parentEntry.panel
        self._popBody = parentEntry.body
        self._anchor = parentEntry.anchor
        self._kind = parentEntry.kind
    else
        self._pop = nil
        self._popBody = nil
        self._anchor = nil
        self._kind = ""
    end

    self._token += 1
    top.token = (top.token or 0) + 1
    local myToken = top.token
    if top.cleanupAnchor then top.cleanupAnchor(); top.cleanupAnchor = nil end
    if top.onClose then local fn = top.onClose; top.onClose = nil; pcall(fn) end
    table.insert(self._closing, top)
    self:_refreshDimmer()

    motionEngine.close(
        top.panel,
        top.scaleObj,
        top.animType,
        top.duration,
        self._window._animations,
        function()
            for i = #self._closing, 1, -1 do
                if self._closing[i] == top then
                    table.remove(self._closing, i)
                    break
                end
            end
            self:_destroyEntry(top)
            if #self._stack == 0 and #self._closing == 0 then self._zCursor = 62 end
            self:_refreshDimmer()
        end,
        myToken,
        function() return top.token end
    )
end

function popover:Close()
    self._token += 1
    self:_closeDialog()
    for i = #self._stack, 1, -1 do
        local entry = self._stack[i]
        self._stack[i] = nil
        self:_destroyEntry(entry)
    end
    for i = #self._closing, 1, -1 do
        self:_destroyEntry(self._closing[i])
        self._closing[i] = nil
    end
    self._pop = nil
    self._popBody = nil
    self._anchor = nil
    self._kind = ""
    self._menu.Visible = false
    clearChildren(self._menu)
    self._menuAnchor = nil
    if self._menuCleanup then self._menuCleanup(); self._menuCleanup = nil end
    self._externalDimTrans = nil
    self._externalOnOutside = nil
    self._zCursor = 62
    self:_refreshDimmer()
end

function popover:IsOpen(kind: string, anchor: GuiObject?): boolean
    for _, entry in ipairs(self._stack) do
        if entry.kind == kind and (anchor == nil or entry.anchor == anchor) then
            return true
        end
    end
    return false
end

function popover:ResizeHeight(newHeight: number)
    local count = #self._stack
    if count == 0 then return end
    local top = self._stack[count]
    top.height = math.max(80, math.round(newHeight))
    local x, y, w, h = positionEngine.compute(
        self._root,
        top.anchor,
        top.width,
        top.height,
        self._window._scale or 1,
        top.gap,
        top.placement
    )
    runtime.tween(top.panel, runtime.Presets.Fast, {
        Size = UDim2.fromOffset(w, h),
        Position = UDim2.fromOffset(x, y),
    }, self._window._animations)
end

function popover:Reflow()
    self:_syncDimmerBounds()

    for _, entry in ipairs(self._stack) do
        if entry.anchor and entry.anchor.Parent and entry.panel and entry.panel.Parent then
            if entry.reflow then entry.reflow() end
        else
            self:_closeInvalidEntry(entry)
        end
    end

    local menuAnchor = self._menuAnchor
    if self._menu.Visible and menuAnchor and menuAnchor.Parent then
        local scale = math.max(0.5, self._window._scale or 1)
        local menuHeight = self._menuHeight or math.max(1, self._menu.AbsoluteSize.Y / scale)
        local x, y, w, h = positionEngine.compute(
            self._root,
            menuAnchor,
            188,
            menuHeight,
            self._window._scale or 1,
            6,
            "adaptive_below"
        )
        self._menu.Size = UDim2.fromOffset(w, h)
        self._menu.Position = UDim2.fromOffset(x, y)
    elseif self._menu.Visible then
        self:Close()
    end
end

function popover:Open(
    title: string,
    anchor: GuiObject,
    kind: string,
    width: number,
    height: number,
    buildFn: (body: ScrollingFrame) -> (),
    onClose: (() -> ())?,
    hideScrollbarOrOpts: (boolean | OpenOptions)?
)
    local opts: OpenOptions = if typeof(hideScrollbarOrOpts) == "table" then hideScrollbarOrOpts else {}
    local hideScrollbar = if typeof(hideScrollbarOrOpts) == "boolean" then hideScrollbarOrOpts else (opts.hideScrollbar == true)
    local hideHeader = opts.hideHeader == true
    local isNested = opts.nested == true

    if self:IsOpen(kind, anchor) then
        if isNested then
            self:CloseTop()
        else
            self:Close()
        end
        return
    end

    if not isNested then
        self:Close()
    end

    local tb = self._window._themeBinder
    local depth = #self._stack
    if depth == 0 and #self._closing == 0 then
        self._zCursor = 62
    end
    local baseZ = self._zCursor
    self._zCursor += 6
    local radius = opts.cornerRadius or style.Radii.Overlay
    local animType: "slide" | "scale" = opts.animType or "slide"
    local duration = opts.duration or 0.16
    local gap = if opts.gap ~= nil then opts.gap else 8
    local placement: positionEngine.PlacementMode = opts.placement or "adaptive_below"
    local dimTrans = if opts.dimTransparency ~= nil then opts.dimTransparency else 0.75

    -- Borderless overlay frame (Section 5 & 6: Border = None)
    local pop = instance.create("Frame", {
        Name = "Popover_" .. kind,
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = tb:get("pop"),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Visible = false,
        ClipsDescendants = false,
        ZIndex = baseZ,
        Parent = self._root,
    }) :: Frame
    pop.Active = true
    pcall(function() pop.InputSink = Enum.InputSink.All end)
    instance.corner(pop, radius)
    local padVal = if hideHeader then 8 else 14
    local popPad = instance.padding(pop, padVal, padVal, padVal, padVal)
    instance.shadow(pop, 28, style.Alpha.Shadow, self._root)
    tb:bind(pop, "BackgroundColor3", "pop")

    local popScale = instance.create("UIScale", {
        Name = "PopScale",
        Scale = 1,
        Parent = pop,
    }) :: UIScale

    local popHead = instance.create("Frame", {
        Name = "PopHead",
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Visible = not hideHeader,
        ZIndex = baseZ + 1,
        Parent = pop,
    })

    local popTitle = instance.create("TextLabel", {
        Name = "Title",
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(2, 0),
        Size = UDim2.new(1, -30, 1, 0),
        ZIndex = baseZ + 1,
        Parent = popHead,
    }) :: TextLabel
    style.applySemiBold(popTitle)
    tb:bind(popTitle, "TextColor3", "text")

    local popClose = instance.create("TextButton", {
        Name = "CloseBtn",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(24, 24),
        Position = UDim2.new(1, -24, 0, 1),
        ZIndex = baseZ + 2,
        Parent = popHead,
    })
    instance.corner(popClose, style.Radii.Control)
    local popCloseIcon = icons.create("x", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        ZIndex = baseZ + 3,
        Parent = popClose,
    })
    if popCloseIcon then tb:bind(popCloseIcon, "ImageColor3", "muted") end
    instance.attachHover(popClose, tb, "transparent", "hover", nil, runtime, function()
        return self._window._animations
    end)

    local popBody = instance.create("ScrollingFrame", {
        Name = "Body",
        Position = if hideHeader then UDim2.fromOffset(0, 0) else UDim2.fromOffset(0, 32),
        Size = if hideHeader then UDim2.fromScale(1, 1) else UDim2.new(1, 0, 1, -32),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = if hideScrollbar then 0 else 2,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ZIndex = baseZ + 1,
        Parent = pop,
    }) :: ScrollingFrame
    tb:bind(popBody, "ScrollBarImageColor3", "muted")
    instance.list(popBody, { Padding = UDim.new(0, 6) })

    local entry: any = {
        kind = kind,
        anchor = anchor,
        panel = pop,
        scaleObj = popScale,
        body = popBody,
        head = popHead,
        titleLabel = popTitle,
        pad = popPad,
        animType = animType,
        duration = duration,
        dimTrans = dimTrans,
        gap = gap,
        placement = placement,
        width = width,
        height = height,
        onClose = onClose,
        cleanupAnchor = nil,
        token = 0,
    }

    popClose.MouseButton1Click:Connect(function()
        if isNested then
            self:CloseTop()
        else
            self:Close()
        end
    end)

    table.insert(self._stack, entry)
    self._pop = pop
    self._popBody = popBody
    self._anchor = anchor
    self._kind = kind
    setAnchorActive(tb, anchor, true)

    local buildOk, buildErr = pcall(buildFn, popBody)
    if not buildOk then
        warn("[SubUI Popover Build Error]: " .. tostring(buildErr))
        self:_closeInvalidEntry(entry)
        return
    end

    local function applyPlacement()
        if entry.destroyed then return end
        entry.token += 1
        runtime.cancelTweens(pop)
        runtime.cancelTweens(popScale)
        popScale.Scale = 1
        pop.BackgroundTransparency = 0
        local x, y, w, h = positionEngine.compute(
            self._root,
            anchor,
            entry.width,
            entry.height,
            self._window._scale or 1,
            entry.gap,
            entry.placement
        )
        pop.Size = UDim2.fromOffset(w, h)
        pop.Position = UDim2.fromOffset(x, y)
    end

    applyPlacement()
    entry.cleanupAnchor = positionEngine.bindAnchorLifecycle(anchor, applyPlacement, function()
        self:_closeInvalidEntry(entry)
    end, self._root, self._window._uiScale, self._window._mainFrame)
    entry.reflow = applyPlacement

    self:_refreshDimmer()
    self._token += 1
    local myToken = entry.token
    motionEngine.open(
        pop,
        popScale,
        animType,
        duration,
        pop.Position,
        0,
        self._window._animations,
        myToken,
        function() return entry.token end
    )
end

function popover:OpenContextMenu(anchor: GuiObject, items: { { label: string, icon: string, onClick: () -> () } })
    self:Close()
    local tb = self._window._themeBinder
    self._menuAnchor = anchor

    for i, item in ipairs(items) do
        local btn = instance.create("TextButton", {
            Name = "MenuItem_" .. tostring(i),
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 30),
            LayoutOrder = i,
            ZIndex = 69,
            Parent = self._menu,
        })
        instance.corner(btn, style.Radii.Control)
        instance.padding(btn, 0, 8, 0, 8)
        instance.attachRowHover(btn, tb, runtime, function()
            return self._window._animations
        end)

        local ic = icons.create(item.icon, {
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(0, 0, 0.5, -7),
            ZIndex = 70,
            Parent = btn,
        })
        if ic then tb:bind(ic, "ImageColor3", "muted") end

        local lbl = instance.create("TextLabel", {
            Text = item.label,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(22, 0),
            Size = UDim2.new(1, -22, 1, 0),
            ZIndex = 70,
            Parent = btn,
        })
        tb:bind(lbl, "TextColor3", "text")

        btn.MouseButton1Click:Connect(function()
            self:Close()
            local ok, err = pcall(item.onClick)
            if not ok then warn("[SubUI ContextMenu Error]: " .. tostring(err)) end
        end)
    end

    local approxHeight = #items * 32 + 12
    self._menuHeight = approxHeight
    local x, y, w, h = positionEngine.compute(self._root, anchor, 188, approxHeight, self._window._scale or 1, 6, "adaptive_below")
    self._menu.Size = UDim2.fromOffset(w, h)
    self._menu.Position = UDim2.fromOffset(x, y)
    self._menu.Visible = true
    self._menuCleanup = positionEngine.bindAnchorLifecycle(anchor, function() self:Reflow() end,
        function() self:Close() end, self._root, self._window._uiScale, self._window._mainFrame)
    self:_refreshDimmer()
end

function popover:Confirm(title: string, text: string, onConfirm: () -> ())
    self:_closeDialog()
    self._dlgTitle.Text = title
    self._dlgBody.Text = text
    self._confirmFn = onConfirm
    self._dialogMask.Visible = true
    self._syncDimmerBounds()
    self:_refreshDimmer()
end

-- Component E — Updates (delegated to updatesModal.lua)
function popover:OpenUpdates(anchor: GuiObject, versionStr: string, onRead: (() -> ())?)
    updatesModal.open(self, anchor, versionStr, onRead)
end

-- Component F — UI Settings (delegated to settingsModal.lua)
function popover:OpenSettings(anchor: GuiObject, initialTab: string?)
    settingsModal.open(self, anchor, initialTab)
end
function popover:Destroy()
    if self._escConn then
        self._escConn:Disconnect()
        self._escConn = nil
    end
    for _, conn in ipairs(self._boundsConns) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(self._boundsConns)
    self:Close()
end

return popover
