--!strict
-- src/components/feedback/popover.lua
-- SubUI V19 Shared OverlayManager: stack-based borderless overlays, window-scoped dimmer, Component E (Updates), Component F (UI Settings)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local positionEngine = require(utility.positionEngine)
local motionEngine = require(utility.motionEngine)
local updatesModal = require(script.Parent.Parent.settings.updatesModal)
local settingsModal = require(script.Parent.Parent.settings.settingsModal)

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
    easingStyle: any?,
    easingDirection: any?,
    surfaceToken: string?,
    padding: number?,
    scaleFade: boolean?,
    rawBody: boolean?,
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
        local rootScaleObj = root:FindFirstChildOfClass("UIScale")
        local s = if rootScaleObj then math.max(0.5, rootScaleObj.Scale) else 1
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
        if dimmer.Parent == mainWin then return end
        if not dimmer.Visible and (not dialogMask or not dialogMask.Visible) then
            return
        end
        if dimmer.Visible then
            syncWindowBounds(dimmer)
        end
        if dialogMask and dialogMask.Visible then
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
    local menuScale = instance.create("UIScale", {
        Name = "MenuScale",
        Scale = 1,
        Parent = menu,
    }) :: UIScale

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
    instance.setRole(dialogMask, "ConfirmDialog", dialog)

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
        _menuScale = menuScale,
        _menuAnchor = nil :: GuiObject?,
        _menuToken = 0,
        _menuOpts = nil :: any,
        _activeModal = nil :: any,
        _modalToken = 0,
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
        if self._activeModal then
            self._activeModal:Close(true)
        elseif self._dialogMask.Visible then
            self:_closeDialog()
        elseif self._menu.Visible then
            self:CloseContextMenu()
        elseif #self._stack > 0 then
            self:CloseTop()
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
            if not ok then runtime.warn("[SubUI Confirm Error]: " .. tostring(err), self._root) end
        end
    end)
    dialogMask.MouseButton1Click:Connect(function()
        self:_closeDialog()
    end)

    if runtime.UserInputService then
        self._escConn = runtime.UserInputService.InputBegan:Connect(function(input, processed)
            if processed or runtime.focusedBox() then return end
            if input.KeyCode == Enum.KeyCode.Escape then
                if window._capturingKey then
                    return
                end
                if self._activeModal then
                    self._activeModal:Close(true)
                elseif dialogMask.Visible then
                    self:_closeDialog()
                elseif menu.Visible then
                    self:CloseContextMenu()
                elseif #self._stack > 0 then
                    self:CloseTop()
                end
            end
        end)
    end

    return self
end

local function setAnchorActive(tb: any, anchor: GuiObject?, active: boolean)
    if not anchor or not anchor.Parent then return end
    local icon = instance.getRole(anchor, "Icon") or anchor:FindFirstChild("Icon")
    if icon and (icon:IsA("ImageLabel") or icon:IsA("TextLabel")) and anchor.Size.X.Offset <= 36 then
        anchor.BackgroundColor3 = if active then tb:get("selected") else tb:get("hover")
        anchor.BackgroundTransparency = if active then 0.1 else 1
        icons.setColor(icon, if active then tb:get("text") else tb:get("muted"))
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
    if self._menu.Visible and not (self._menuOpts and self._menuOpts.noBackdrop) then
        minTrans = if minTrans == nil then 0.75 else math.min(minTrans, 0.75)
    end
    if self._dialogMask.Visible then
        minTrans = if minTrans == nil then 0.60 else math.min(minTrans, 0.60)
    end

    local anyActive = (#self._stack > 0) or (#self._closing > 0) or self._menu.Visible or (self._externalDimTrans ~= nil) or self._dialogMask.Visible or (self._activeModal ~= nil)
    local top = self._stack[#self._stack]
    local dialogZ = math.max(80, self._zCursor + 4)
    if self._dialogMask.Visible then
        self._dialogMask.ZIndex = dialogZ
        local dlg = instance.getRole(self._dialogMask, "ConfirmDialog") or self._dialogMask:FindFirstChild("ConfirmDialog")
        if dlg and dlg:IsA("GuiObject") then dlg.ZIndex = dialogZ + 2 end
    end
    local layer = if self._activeModal then math.max(84, self._zCursor + 8)
        elseif self._dialogMask.Visible then dialogZ
        elseif self._menu.Visible then self._menu.ZIndex
        elseif top then top.panel.ZIndex
        else 62
    -- With sibling Z ordering, an overlay catcher would cover the in-window editor.
    local searchOnly = self._externalDimTrans ~= nil and not top and #self._closing == 0
        and not self._menu.Visible and not self._dialogMask.Visible and not self._activeModal
    local host = if searchOnly then self._window._mainFrame else self._root
    if self._backdrop.Parent ~= host then
        self._backdrop.Parent = host
        self._dimmer.Parent = host
        if searchOnly then
            self._dimmer.Position = UDim2.fromOffset(0, 0)
            self._dimmer.Size = UDim2.fromScale(1, 1)
        end
    end
    self._backdrop.ZIndex = layer - 1
    self._backdrop.Visible = anyActive
    self:_syncInput(anyActive, searchOnly)

    if minTrans ~= nil and anyActive then
        self._dimmer.Visible = true
        self._syncDimmerBounds()
        runtime.tween(self._dimmer, runtime.Presets.Fast, { BackgroundTransparency = minTrans }, self._window._animations)
    else
        runtime.cancelTweens(self._dimmer)
        self._dimmer.Visible = false
        self._dimmer.BackgroundTransparency = 1
    end
end

function popover:CanInteract(target: Instance): boolean
    if not target or not target.Parent then return false end
    if self._activeModal and self._activeModal._mask then return target:IsDescendantOf(self._activeModal._mask) end
    if self._dialogMask.Visible then return target:IsDescendantOf(self._dialogMask) end
    if self._menu.Visible then return target == self._menu or target:IsDescendantOf(self._menu) end
    local top = self._stack[#self._stack]
    if top then return target == top.panel or target:IsDescendantOf(top.panel) end
    if self._externalDimTrans ~= nil then
        local win = self._window
        return target == win._searchWrap or target:IsDescendantOf(win._searchWrap)
            or target == win._searchPop or target:IsDescendantOf(win._searchPop)
    end
    return #self._closing == 0
end

function popover:_syncInput(active: boolean, searchOnly: boolean?)
    local win = self._window
    if not win or not win._gui or not win._gui.Parent then return end
    -- O(1) / O(stack depth) hierarchical Interactable gating without GetDescendants()
    pcall(function()
        if win._mainFrame then
            (win._mainFrame :: any).Interactable = not active or searchOnly == true
        end
        if win._panelManager and win._panelManager._panels then
            for _, pnl in pairs(win._panelManager._panels) do
                if pnl._frame and pnl._frame.Parent then
                    (pnl._frame :: any).Interactable = not active
                end
            end
        end
        local stackCount = #self._stack
        local modalOpen = self._activeModal ~= nil
        local dialogOpen = (self._dialogMask and self._dialogMask.Visible == true) or modalOpen
        local menuOpen = self._menu and self._menu.Visible == true
        for i, entry in ipairs(self._stack) do
            if entry.panel and entry.panel.Parent then
                (entry.panel :: any).Interactable = (not dialogOpen) and (not menuOpen) and (i == stackCount)
            end
        end
        if self._menu and self._menu.Parent then
            (self._menu :: any).Interactable = (not dialogOpen) and menuOpen
        end
        local searchInteractive = (not active)
            or (self._externalDimTrans ~= nil and stackCount == 0 and not dialogOpen and not menuOpen)
        if win._searchWrap and win._searchWrap.Parent then
            (win._searchWrap :: any).Interactable = searchInteractive
        end
        if win._searchPop and win._searchPop.Parent then
            (win._searchPop :: any).Interactable = searchInteractive
        end
    end)
    local focused = runtime.UserInputService and runtime.UserInputService:GetFocusedTextBox()
    if focused and active and focused:IsDescendantOf(win._gui) and not self:CanInteract(focused) then focused:ReleaseFocus() end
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

local function notifyClosed(entry)
    local owner=entry.apiOwner
    if owner then
        entry.apiOwner=nil
        owner.open=false
        owner.emit("Closed",owner.source or "User")
    end
end

function popover:_destroyEntry(entry: any)
    if entry.destroyed then return end
    entry.destroyed = true
    notifyClosed(entry)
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
        notifyClosed(self)
        if #self._closing == 0 then self._zCursor = 62 end
        self:_refreshDimmer()
        return
    end

    local top = table.remove(self._stack, count)
    notifyClosed(top)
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

    local onCloseDone = function()
        for i = #self._closing, 1, -1 do
            if self._closing[i] == top then
                table.remove(self._closing, i)
                break
            end
        end
        self:_destroyEntry(top)
        if #self._stack == 0 and #self._closing == 0 then self._zCursor = 62 end
        self:_refreshDimmer()
    end

    if top.scaleFade then
        motionEngine.closeScaleFade(
            top.panel,
            top.scaleObj,
            self._window._animations,
            onCloseDone,
            myToken,
            function() return top.token end,
            top.duration,
            top.easingStyle,
            top.easingDirection
        )
    else
        motionEngine.close(
            top.panel,
            top.scaleObj,
            top.animType,
            top.duration,
            self._window._animations,
            onCloseDone,
            myToken,
            function() return top.token end,
            top.easingStyle,
            top.easingDirection
        )
    end
end

function popover:CloseContextMenu(animated: boolean?)
    self._menuToken += 1
    local myToken = self._menuToken
    if self._menuCleanup then
        self._menuCleanup()
        self._menuCleanup = nil
    end
    if self._menuKeyConn then
        self._menuKeyConn:Disconnect()
        self._menuKeyConn = nil
    end
    local prevAnchor = self._menuAnchor
    self._menuAnchor = nil
    notifyClosed(self)
    local opts = self._menuOpts
    self._menuOpts = nil

    if not self._menu.Visible then
        clearChildren(self._menu)
        self._menu.AnchorPoint = Vector2.new(0, 0)
        self._menuScale.Scale = 1
        self._menu.BackgroundTransparency = 0
        self:_refreshDimmer()
        return
    end

    local useAnim440 = (animated ~= false) and (opts ~= nil and opts.animated440 == true) and (self._window._animations ~= false)
    local useElementAnim = (animated ~= false) and (opts ~= nil and opts.elementMenu == true) and (self._window._animations ~= false)
    if useAnim440 or useElementAnim then
        local closeDur = if useAnim440 then motionEngine.MODAL_DURATION else (opts and opts.duration or 0.24)
        local easeStyle = if useElementAnim then (opts and opts.easingStyle or Enum.EasingStyle.Exponential) else nil
        local easeDir = if useElementAnim then (opts and opts.easingDirection or Enum.EasingDirection.Out) else nil
        motionEngine.closeScaleFade(self._menu, self._menuScale, true, function()
            if self._menuToken == myToken then
                clearChildren(self._menu)
                self._menu.AnchorPoint = Vector2.new(0, 0)
                self._menuScale.Scale = 1
                self._menu.BackgroundTransparency = 0
                self:_refreshDimmer()
            end
        end, myToken, function() return self._menuToken end, closeDur, easeStyle, easeDir)
        self:_refreshDimmer()
    else
        runtime.cancelTweens(self._menu)
        runtime.cancelTweens(self._menuScale)
        self._menu.Visible = false
        clearChildren(self._menu)
        self._menu.AnchorPoint = Vector2.new(0, 0)
        self._menuScale.Scale = 1
        self._menu.BackgroundTransparency = 0
        self:_refreshDimmer()
    end
    if prevAnchor and opts and opts.onClose then
        pcall(opts.onClose)
    end
end

function popover:Close()
    if self._window._searchPortal then self._window._searchPortal:Dismiss() end
    self._token += 1
    if self._activeModal then
        self._activeModal:Destroy()
        self._activeModal = nil
    end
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
    self:CloseContextMenu(false)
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
    top.x, top.y, top.w, top.h = x, y, w, h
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
        local opts = self._menuOpts
        local menuWidth = (opts and opts.width) or 188
        local menuHeight = self._menuHeight or math.max(1, self._menu.AbsoluteSize.Y / scale)
        if opts and opts.placement == "side" then
            local x, y, w, h, side = positionEngine.computeSide(self._root, menuAnchor, menuWidth, menuHeight, scale, opts.gap or 6)
            self._menu.Size = UDim2.fromOffset(w, h)
            if side == "left" then
                self._menu.AnchorPoint = Vector2.new(1, 0)
                self._menu.Position = UDim2.fromOffset(x + w, y)
            elseif side == "above" then
                self._menu.AnchorPoint = Vector2.new(0, 1)
                self._menu.Position = UDim2.fromOffset(x, y + h)
            else
                self._menu.AnchorPoint = Vector2.new(0, 0)
                self._menu.Position = UDim2.fromOffset(x, y)
            end
        else
            local x, y, w, h = positionEngine.compute(
                self._root,
                menuAnchor,
                menuWidth,
                menuHeight,
                scale,
                (opts and opts.gap) or 6,
                (opts and opts.placement) or "adaptive_below"
            )
            self._menu.AnchorPoint = Vector2.new(0, 0)
            self._menu.Size = UDim2.fromOffset(w, h)
            self._menu.Position = UDim2.fromOffset(x, y)
        end
    elseif self._menu.Visible then
        self:CloseContextMenu(false)
    end
    if self._activeModal and self._activeModal._syncBounds then
        self._activeModal._syncBounds()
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
        return false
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
    local surfaceToken = opts.surfaceToken or "pop"

    -- Borderless overlay frame (Section 5 & 6: Border = None)
    local pop = instance.create("Frame", {
        Name = "Popover_" .. kind,
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = tb:get(surfaceToken),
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
    local padVal = if opts.padding ~= nil then opts.padding elseif hideHeader then 8 else 14
    local popPad = instance.padding(pop, padVal, padVal, padVal, padVal)
    local clickBlocker = instance.create("TextButton", {
        Name = "ClickBlocker",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
        Position = UDim2.fromOffset(-padVal, -padVal),
        Size = UDim2.new(1, padVal * 2, 1, padVal * 2),
        ZIndex = baseZ,
        Parent = pop,
    })
    pcall(function() clickBlocker.InputSink = Enum.InputSink.All end)
    instance.shadow(pop, 28, style.Alpha.Shadow, self._root)
    tb:bind(pop, "BackgroundColor3", surfaceToken)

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

    local popBody: any
    if opts.rawBody then
        popBody = instance.create("Frame", {
            Name = "Body",
            Position = if hideHeader then UDim2.fromOffset(0, 0) else UDim2.fromOffset(0, 32),
            Size = if hideHeader then UDim2.fromScale(1, 1) else UDim2.new(1, 0, 1, -32),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = baseZ + 1,
            Parent = pop,
        })
    else
        popBody = instance.create("ScrollingFrame", {
            Name = "Body",
            Position = if hideHeader then UDim2.fromOffset(0, 0) else UDim2.fromOffset(0, 32),
            Size = if hideHeader then UDim2.fromScale(1, 1) else UDim2.new(1, 0, 1, -32),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = if hideScrollbar then 0 else 2,
            ScrollBarImageTransparency = if hideScrollbar then 1 else 0,
            TopImage = if hideScrollbar then "" else "rbxasset://textures/ui/Scroll/scroll-top.png",
            MidImage = if hideScrollbar then "" else "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = if hideScrollbar then "" else "rbxasset://textures/ui/Scroll/scroll-bottom.png",
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ZIndex = baseZ + 1,
            Parent = pop,
        }) :: ScrollingFrame
        tb:bind(popBody, "ScrollBarImageColor3", "muted")
    end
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
        easingStyle = opts.easingStyle,
        easingDirection = opts.easingDirection,
        scaleFade = opts.scaleFade == true,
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
        runtime.warn("[SubUI Popover Build Error]: " .. tostring(buildErr), self._root)
        self:_closeInvalidEntry(entry)
        return
    end

    local function applyPlacement()
        if entry.destroyed then return end
        local x, y, w, h = positionEngine.compute(
            self._root,
            anchor,
            entry.width,
            entry.height,
            self._window._scale or 1,
            entry.gap,
            entry.placement
        )
        if entry.x == x and entry.y == y and entry.w == w and entry.h == h then return end
        entry.x, entry.y, entry.w, entry.h = x, y, w, h
        entry.token += 1
        runtime.cancelTweens(pop)
        runtime.cancelTweens(popScale)
        popScale.Scale = 1
        pop.BackgroundTransparency = 0
        if pop.Size.X.Offset ~= w or pop.Size.Y.Offset ~= h then pop.Size = UDim2.fromOffset(w, h) end
        if pop.Position.X.Offset ~= x or pop.Position.Y.Offset ~= y then pop.Position = UDim2.fromOffset(x, y) end
    end

    applyPlacement()
    entry.cleanupAnchor = positionEngine.bindAnchorLifecycle(anchor, applyPlacement, function()
        self:_closeInvalidEntry(entry)
    end, self._root, self._window._uiScale, self._window._mainFrame)
    entry.reflow = applyPlacement

    self:_refreshDimmer()
    self._token += 1
    local myToken = entry.token
    if entry.scaleFade then
        motionEngine.openScaleFade(
            pop,
            popScale,
            0,
            self._window._animations,
            myToken,
            function() return entry.token end,
            duration,
            entry.easingStyle,
            entry.easingDirection
        )
    else
        motionEngine.open(
            pop,
            popScale,
            animType,
            duration,
            pop.Position,
            0,
            self._window._animations,
            myToken,
            function() return entry.token end,
            entry.easingStyle,
            entry.easingDirection
        )
    end
    local owner=self._window:_apiOwner(anchor)
    if owner then
        entry.apiOwner=owner
        owner.open=true
        owner.emit("Opened",owner.source or "User")
    end
    return true
end

function popover:OpenContextMenu(
    anchor: GuiObject,
    items: { { label: string, icon: string?, checked: boolean?, disabled: boolean?, destructive: boolean?, confirm: any?, onClick: () -> () } },
    opts: { width: number?, rowHeight: number?, cornerRadius: number?, hideScrollbar: boolean?, keepStackOpen: boolean?, animated440: boolean?, elementMenu: boolean?, noBackdrop: boolean?, gap: number?, placement: string?, duration: number?, easingStyle: any?, easingDirection: any?, onClose: (() -> ())? }?
)
    local keepStackOpen = opts ~= nil and opts.keepStackOpen == true
    local isElementMenu = opts ~= nil and opts.elementMenu == true
    if keepStackOpen or isElementMenu then
        if self._menu.Visible and self._menuAnchor == anchor then
            self:CloseContextMenu(true)
            return
        end
        if keepStackOpen then
            self:CloseContextMenu(false)
        else
            self:Close()
        end
    else
        self:Close()
    end

    self._menuToken += 1
    local myToken = self._menuToken
    self._menuOpts = opts
    local tb = self._window._themeBinder
    self._menuAnchor = anchor

    local menuZ = if keepStackOpen then math.max(74, self._zCursor + 6) else 68
    local menuWidth = (opts and opts.width) or (if isElementMenu then 165 else 188)
    local rowH = (opts and opts.rowHeight) or (if opts and opts.animated440 then 28 else 30)
    local padH = if (opts and opts.animated440) or isElementMenu then 4 else 6
    local menuCorner = (opts and opts.cornerRadius) or style.Radii.Overlay
    local rowCorner = (opts and opts.cornerRadius) or (if isElementMenu then 4 else style.Radii.Control)
    local textSize = if isElementMenu or (opts and opts.rowHeight and opts.rowHeight <= 26) then 11 else 12
    local textFont = if isElementMenu then Enum.Font.Gotham else Enum.Font.GothamMedium

    self._menu.ZIndex = menuZ
    self._menu.ScrollBarThickness = if (opts and opts.hideScrollbar == true) or isElementMenu then 0 else 2
    self._menu.BackgroundColor3 = if opts and opts.animated440 then tb:get("filledSection") else tb:get("pop")
    local existingCorner = self._menu:FindFirstChildOfClass("UICorner")
    if existingCorner and existingCorner:IsA("UICorner") then
        existingCorner.CornerRadius = UDim.new(0, menuCorner)
    end
    local existingPad = self._menu:FindFirstChildOfClass("UIPadding")
    if existingPad and existingPad:IsA("UIPadding") then
        existingPad.PaddingTop = UDim.new(0, padH)
        existingPad.PaddingRight = UDim.new(0, padH)
        existingPad.PaddingBottom = UDim.new(0, padH)
        existingPad.PaddingLeft = UDim.new(0, padH)
    end

    clearChildren(self._menu)
    local visibleItems: { { btn: TextButton, item: any } } = {}
    local focusIdx = 0

    local function paintMenuFocus()
        for idx, entry in ipairs(visibleItems) do
            local isFocused = (idx == focusIdx)
            entry.btn.BackgroundColor3 = tb:get("hover")
            entry.btn.BackgroundTransparency = if isFocused then 0.25 else 1
        end
    end

    local function invokeItem(item: any)
        if keepStackOpen then
            self:CloseContextMenu(false)
        else
            self:Close()
        end
        local function runAction()
            local ok, err = pcall(item.onClick)
            if not ok then runtime.warn("[SubUI ContextMenu Error]: " .. tostring(err), self._root) end
        end
        if item.confirm then
            local cTbl = if typeof(item.confirm) == "table" then item.confirm else {}
            self:Confirm(
                cTbl.Title or item.label,
                cTbl.Body or ("Are you sure you want to " .. string.lower(item.label) .. "?"),
                runAction,
                {
                    Icon = cTbl.Icon or "alert-triangle",
                    ConfirmText = cTbl.ConfirmText or "Confirm",
                    CancelText = cTbl.CancelText or "Cancel",
                    Duration = 0.24,
                    EasingStyle = Enum.EasingStyle.Exponential,
                    EasingDirection = Enum.EasingDirection.Out,
                }
            )
        else
            runAction()
        end
    end

    local visibleCount = 0
    for i, item in ipairs(items) do
        if item.disabled ~= true then
            visibleCount += 1
            local btn = instance.create("TextButton", {
                Name = "MenuItem_" .. tostring(i),
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = tb:get("hover"),
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, rowH),
                LayoutOrder = visibleCount,
                ZIndex = menuZ + 1,
                Parent = self._menu,
            }) :: TextButton
            instance.corner(btn, rowCorner)
            instance.padding(btn, 0, 8, 0, 8)
            instance.attachRowHover(btn, tb, runtime, function()
                return self._window._animations
            end)

            if isElementMenu then
                cs.attachPressScale(btn, nil, function() return self._window._animations end, 0.97)
                cs.attachFocusFeedback(btn, function(isFoc)
                    btn.BackgroundColor3 = tb:get("hover")
                    btn.BackgroundTransparency = if isFoc then 0.25 else 1
                end)
            end

            local hasIcon = typeof(item.icon) == "string" and item.icon ~= ""
            local isDestructive = item.destructive == true
            if hasIcon then
                local ic = icons.create(item.icon :: string, {
                    Size = UDim2.fromOffset(13, 13),
                    Position = UDim2.new(0, 0, 0.5, -6),
                    ZIndex = menuZ + 2,
                    Parent = btn,
                })
                if ic then
                    tb:bind(ic, "ImageColor3", if item.checked or isDestructive then "text" else "muted")
                end
            end

            local labelCol = if isDestructive
                then cs.shiftColor(tb:get("text"), 0.2, cs.isLightTheme(tb))
                else tb:get("text")
            local lbl = instance.create("TextLabel", {
                Text = item.label,
                Font = if isDestructive and isElementMenu then Enum.Font.GothamMedium else textFont,
                TextSize = textSize,
                TextColor3 = labelCol,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Position = if hasIcon then UDim2.fromOffset(20, 0) else UDim2.fromOffset(0, 0),
                Size = if hasIcon then UDim2.new(1, -20, 1, 0) else UDim2.new(1, 0, 1, 0),
                ZIndex = menuZ + 2,
                Parent = btn,
            })
            if not isDestructive then
                tb:bind(lbl, "TextColor3", "text")
            end

            table.insert(visibleItems, { btn = btn, item = item })
            local myIdx = #visibleItems
            btn.MouseEnter:Connect(function()
                focusIdx = myIdx
                if isElementMenu then paintMenuFocus() end
            end)
            btn.MouseLeave:Connect(function()
                if focusIdx == myIdx then
                    focusIdx = 0
                    if isElementMenu then paintMenuFocus() end
                end
            end)
            btn.MouseButton1Click:Connect(function()
                invokeItem(item)
            end)
        end
    end

    if visibleCount == 0 then
        self:CloseContextMenu(false)
        return
    end

    local approxHeight = visibleCount * (rowH + 2) + padH * 2
    self._menuHeight = approxHeight
    local scale = math.max(0.5, self._window._scale or 1)
    local menuGap = if opts and opts.gap ~= nil then opts.gap elseif isElementMenu then 0 else 6
    if opts and opts.placement == "side" then
        local x, y, w, h, side = positionEngine.computeSide(self._root, anchor, menuWidth, approxHeight, scale, opts.gap or 6)
        self._menu.Size = UDim2.fromOffset(w, h)
        if side == "left" then
            self._menu.AnchorPoint = Vector2.new(1, 0)
            self._menu.Position = UDim2.fromOffset(x + w, y)
        elseif side == "above" then
            self._menu.AnchorPoint = Vector2.new(0, 1)
            self._menu.Position = UDim2.fromOffset(x, y + h)
        else
            self._menu.AnchorPoint = Vector2.new(0, 0)
            self._menu.Position = UDim2.fromOffset(x, y)
        end
    else
        local x, y, w, h = positionEngine.compute(self._root, anchor, menuWidth, approxHeight, scale, menuGap, ((opts and opts.placement) or (if isElementMenu then "right_aligned" else "adaptive_below")) :: any)
        self._menu.AnchorPoint = Vector2.new(0, 0)
        self._menu.Size = UDim2.fromOffset(w, h)
        self._menu.Position = UDim2.fromOffset(x, y)
    end

    self._menuCleanup = positionEngine.bindAnchorLifecycle(anchor, function() self:Reflow() end,
        function()
            if keepStackOpen then self:CloseContextMenu(false) else self:Close() end
        end, self._root, self._window._uiScale, self._window._mainFrame)

    if isElementMenu and runtime.UserInputService then
        self._menuKeyConn = runtime.UserInputService.InputBegan:Connect(function(inp, processed)
            if processed or runtime.focusedBox() then return end
            if not self._menu.Visible or inp.UserInputType ~= Enum.UserInputType.Keyboard or #visibleItems == 0 then
                return
            end
            if inp.KeyCode == Enum.KeyCode.Down then
                focusIdx = if focusIdx >= #visibleItems then 1 else focusIdx + 1
                paintMenuFocus()
            elseif inp.KeyCode == Enum.KeyCode.Up then
                focusIdx = if focusIdx <= 1 then #visibleItems else focusIdx - 1
                paintMenuFocus()
            elseif inp.KeyCode == Enum.KeyCode.Return and focusIdx >= 1 and visibleItems[focusIdx] then
                invokeItem(visibleItems[focusIdx].item)
            end
        end)
    end

    if opts and opts.animated440 then
        motionEngine.openScaleFade(self._menu, self._menuScale, 0, self._window._animations ~= false, myToken, function() return self._menuToken end, motionEngine.MODAL_DURATION)
    elseif isElementMenu then
        local dur = (opts and opts.duration) or 0.24
        local eStyle = (opts and opts.easingStyle) or Enum.EasingStyle.Exponential
        local eDir = (opts and opts.easingDirection) or Enum.EasingDirection.Out
        motionEngine.openScaleFade(self._menu, self._menuScale, 0, self._window._animations ~= false, myToken, function() return self._menuToken end, dur, eStyle, eDir)
    else
        self._menuScale.Scale = 1
        self._menu.BackgroundTransparency = 0
        self._menu.Visible = true
    end
    self:_refreshDimmer()
    local owner=self._window:_apiOwner(anchor)
    if owner then
        self.apiOwner=owner
        owner.open=true
        owner.emit("Opened",owner.source or "User")
    end
end

function popover:CreateModal(options: { [string]: any })
    options = options or {}
    if self._menu.Visible then
        self:CloseContextMenu(false)
    end
    if self._activeModal then
        self._activeModal:Destroy()
        self._activeModal = nil
    end

    self._modalToken += 1
    local myToken = self._modalToken
    local tb = self._window._themeBinder
    local topEntry = self._stack[#self._stack]
    local targetAnchor = options.AnchorTarget or (if topEntry then topEntry.panel else self._window._mainFrame)
    local modalZ = math.max(84, self._zCursor + 8)
    local modalW = math.clamp(tonumber(options.Width) or 260, 240, 320)
    local modalRadius = tonumber(options.CornerRadius) or 12

    local mask = instance.create("TextButton", {
        Name = "ModalBackdrop",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(0, 0),
        Visible = true,
        ZIndex = modalZ,
        Parent = self._root,
    }) :: TextButton
    mask.Active = true
    pcall(function() mask.InputSink = Enum.InputSink.All end)
    instance.corner(mask, if topEntry then style.Radii.Window + 4 else style.Radii.Window)

    local function syncBounds()
        if not mask.Parent then return end
        local ref = if targetAnchor and targetAnchor.Parent then targetAnchor else self._window._mainFrame
        if not ref or not ref.Parent then return end
        local s = math.max(0.5, self._window._scale or 1)
        local rootPos = self._root.AbsolutePosition
        local rPos = ref.AbsolutePosition
        local rSize = ref.AbsoluteSize
        local rx = (rPos.X - rootPos.X) / s
        local ry = (rPos.Y - rootPos.Y) / s
        local rw = if rSize.X > 0 then (rSize.X / s) else ref.Size.X.Offset
        local rh = if rSize.Y > 0 then (rSize.Y / s) else ref.Size.Y.Offset
        mask.Position = UDim2.fromOffset(math.round(rx), math.round(ry))
        mask.Size = UDim2.fromOffset(math.round(rw), math.round(rh))
    end
    syncBounds()

    local card = instance.create("Frame", {
        Name = "ModalCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(modalW, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("filledSection"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = modalZ + 2,
        Parent = mask,
    }) :: Frame
    card.Active = true
    pcall(function() card.InputSink = Enum.InputSink.All end)
    instance.corner(card, modalRadius)
    instance.padding(card, 14, 14, 14, 14)
    instance.list(card, { Padding = UDim.new(0, 10) })
    tb:bind(card, "BackgroundColor3", "filledSection")

    local cardScale = instance.create("UIScale", {
        Name = "ModalScale",
        Scale = 0.96,
        Parent = card,
    }) :: UIScale

    local head = instance.create("Frame", {
        Name = "ModalHead",
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        ZIndex = modalZ + 3,
        Parent = card,
    })

    local titleOffsetX = 0
    if typeof(options.Icon) == "string" and options.Icon ~= "" then
        local titleIcon = icons.create(options.Icon, {
            Name = "TitleIcon",
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(0, 0, 0.5, -7),
            ZIndex = modalZ + 3,
            Parent = head,
        })
        if titleIcon then
            tb:bind(titleIcon, "ImageColor3", "text")
            titleOffsetX = 20
        end
    end

    local titleLbl = instance.create("TextLabel", {
        Name = "Title",
        Text = tostring(options.Title or ""),
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(titleOffsetX, 0),
        Size = UDim2.new(1, -(titleOffsetX + 26), 1, 0),
        ZIndex = modalZ + 3,
        Parent = head,
    }) :: TextLabel
    style.applySemiBold(titleLbl)
    tb:bind(titleLbl, "TextColor3", "text")

    local closeBtn = instance.create("TextButton", {
        Name = "CloseBtn",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.new(1, -22, 0, 0),
        ZIndex = modalZ + 4,
        Parent = head,
    })
    instance.corner(closeBtn, style.Radii.Control)
    local closeIc = icons.create("x", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12),
        ZIndex = modalZ + 4,
        Parent = closeBtn,
    })
    if closeIc then tb:bind(closeIc, "ImageColor3", "muted") end
    instance.attachHover(closeBtn, tb, "transparent", "hover", nil, runtime, function()
        return self._window._animations
    end)

    if typeof(options.Body) == "string" and options.Body ~= "" then
        local bodyLbl = instance.create("TextLabel", {
            Name = "Body",
            Text = options.Body,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 2,
            ZIndex = modalZ + 3,
            Parent = card,
        })
        tb:bind(bodyLbl, "TextColor3", "muted")
    end

    local inputBox: TextBox? = nil
    local errorLbl: TextLabel? = nil
    if typeof(options.Input) == "table" then
        local inpCfg = options.Input
        local box = instance.create("TextBox", {
            Name = "ModalInput",
            Text = tostring(inpCfg.Default or ""),
            PlaceholderText = tostring(inpCfg.Placeholder or "Config name"),
            PlaceholderColor3 = tb:get("muted"),
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("selected"),
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            Size = UDim2.new(1, 0, 0, 30),
            LayoutOrder = 3,
            ZIndex = modalZ + 3,
            Parent = card,
        }) :: TextBox
        instance.corner(box, style.Radii.Control)
        instance.padding(box, 0, 10, 0, 10)
        tb:bind(box, "BackgroundColor3", "selected")
        tb:bind(box, "TextColor3", "text")
        tb:bind(box, "PlaceholderColor3", "muted")
        inputBox = box

        local err = instance.create("TextLabel", {
            Name = "ErrorLabel",
            Text = "",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Visible = false,
            LayoutOrder = 4,
            ZIndex = modalZ + 3,
            Parent = card,
        }) :: TextLabel
        tb:bind(err, "TextColor3", "muted")
        errorLbl = err
    end

    local foot = instance.create("Frame", {
        Name = "ModalFoot",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        LayoutOrder = 5,
        ZIndex = modalZ + 3,
        Parent = card,
    })
    instance.list(foot, {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 8),
    })

    local cancelBtnModal = instance.create("TextButton", {
        Name = "CancelBtn",
        Text = tostring(options.CancelText or "Cancel"),
        AutoButtonColor = false,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("selected"),
        BorderSizePixel = 0,
        Size = UDim2.new(0.5, -4, 1, 0),
        LayoutOrder = 1,
        ZIndex = modalZ + 4,
        Parent = foot,
    })
    instance.corner(cancelBtnModal, style.Radii.Control)
    tb:bind(cancelBtnModal, "TextColor3", "text")
    instance.attachHover(cancelBtnModal, tb, "selected", "hover", nil, runtime, function()
        return self._window._animations
    end)

    local function getConfirmRestColor()
        local sel = tb:get("selected")
        local txt = tb:get("text")
        if sel and txt and typeof(sel.R) == "number" and typeof(txt.R) == "number" then
            if typeof(Color3) == "table" and (Color3 :: any).new then
                return (Color3 :: any).new(
                    sel.R + (txt.R - sel.R) * 0.14,
                    sel.G + (txt.G - sel.G) * 0.14,
                    sel.B + (txt.B - sel.B) * 0.14
                )
            end
        end
        return sel
    end

    local confirmBtnModal = instance.create("TextButton", {
        Name = "ConfirmBtn",
        Text = tostring(options.ConfirmText or "Confirm"),
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = getConfirmRestColor(),
        BorderSizePixel = 0,
        Size = UDim2.new(0.5, -4, 1, 0),
        LayoutOrder = 2,
        ZIndex = modalZ + 4,
        Parent = foot,
    })
    instance.corner(confirmBtnModal, style.Radii.Control)
    tb:bind(confirmBtnModal, "TextColor3", "text")

    local themeConn = tb:onChange(function()
        if confirmBtnModal.Parent then
            confirmBtnModal.BackgroundColor3 = getConfirmRestColor()
        end
    end)

    local modalState: any = {
        _mask = mask,
        _card = card,
        _closed = false,
        _syncBounds = syncBounds,
    }

    function modalState:SetError(msg: string?)
        if errorLbl and errorLbl.Parent then
            if typeof(msg) == "string" and msg ~= "" then
                errorLbl.Text = msg
                errorLbl.Visible = true
            else
                errorLbl.Text = ""
                errorLbl.Visible = false
            end
        end
    end

    function modalState:Destroy()
        if self._closed then return end
        self._closed = true
        if themeConn then
            if typeof(themeConn) == "function" then themeConn() else (themeConn :: any):Disconnect() end
            themeConn = nil
        end
        if inputBox and inputBox.Parent and typeof((inputBox :: any).ReleaseFocus) == "function" then
            pcall(function() inputBox:ReleaseFocus() end)
        end
        runtime.cancelTweens(mask)
        runtime.cancelTweens(card)
        runtime.cancelTweens(cardScale)
        if mask.Parent then
            mask:Destroy()
        end
        if self._popoverRef and self._popoverRef._activeModal == self then
            self._popoverRef._activeModal = nil
        end
    end
    modalState._popoverRef = self

    local modalDur = if typeof(options.Duration) == "number" then options.Duration else motionEngine.MODAL_DURATION
    local modalEaseStyle = options.EasingStyle
    local modalEaseDir = options.EasingDirection
    local modalTweenInfo = if modalEaseStyle or modalEaseDir or options.Duration ~= nil
        then runtime.makeTweenInfo(modalDur, tostring(if modalEaseStyle then modalEaseStyle.Name else "Sine"), tostring(if modalEaseDir then modalEaseDir.Name else "InOut"))
        else runtime.Presets.Modal

    function modalState:Close(invokeCancel: boolean?)
        if self._closed then return end
        self._closed = true
        if themeConn then
            if typeof(themeConn) == "function" then themeConn() else (themeConn :: any):Disconnect() end
            themeConn = nil
        end
        if inputBox and inputBox.Parent and typeof((inputBox :: any).ReleaseFocus) == "function" then
            pcall(function() inputBox:ReleaseFocus() end)
        end
        mask.Active = false
        if self._popoverRef._activeModal == self then
            self._popoverRef._activeModal = nil
        end
        self._popoverRef:_refreshDimmer()

        local animated = self._popoverRef._window._animations ~= false
        if animated then
            runtime.tween(mask, modalTweenInfo, { BackgroundTransparency = 1 }, true)
        else
            mask.BackgroundTransparency = 1
        end
        motionEngine.closeScaleFade(card, cardScale, animated, function()
            if mask.Parent then
                mask:Destroy()
            end
        end, myToken, function() return self._popoverRef._modalToken end, modalDur, modalEaseStyle, modalEaseDir)

        if invokeCancel and typeof(options.OnCancel) == "function" then
            pcall(options.OnCancel)
        end
    end

    local function submitModal()
        if modalState._closed then return end
        local val: string? = if inputBox then inputBox.Text else nil
        if inputBox and typeof(options.Input) == "table" and typeof(options.Input.Validate) == "function" then
            local called, okVal, errOrNorm = pcall(options.Input.Validate, val or "")
            if not called then modalState:SetError("Validation failed") return end
            if not okVal then
                modalState:SetError(tostring(errOrNorm or "Invalid input"))
                return
            end
            val = errOrNorm or val
        end
        modalState:SetError(nil)
        if typeof(options.OnConfirm) == "function" then
            local okCall, res = pcall(options.OnConfirm, val)
            if not okCall then
                runtime.warn("[SubUI Modal Error]: " .. tostring(res), self._root)
                return
            end
            if res == false then
                return
            end
        end
        if self._activeModal == modalState then
            modalState:Close(false)
        end
    end

    cancelBtnModal.MouseButton1Click:Connect(function()
        modalState:Close(true)
    end)
    closeBtn.MouseButton1Click:Connect(function()
        modalState:Close(true)
    end)
    mask.MouseButton1Click:Connect(function()
        modalState:Close(true)
    end)
    confirmBtnModal.MouseButton1Click:Connect(submitModal)
    if inputBox then
        inputBox.FocusLost:Connect(function(enterPressed)
            if enterPressed and not modalState._closed then
                submitModal()
            end
        end)
        inputBox:GetPropertyChangedSignal("Text"):Connect(function()
            if errorLbl and errorLbl.Visible then
                modalState:SetError(nil)
            end
        end)
    end

    self._activeModal = modalState
    self:_refreshDimmer()

    local animated = self._window._animations ~= false
    if animated then
        runtime.tween(mask, modalTweenInfo, { BackgroundTransparency = 0.38 }, true)
    else
        mask.BackgroundTransparency = 0.38
    end
    motionEngine.openScaleFade(card, cardScale, 0, animated, myToken, function() return self._modalToken end, modalDur, modalEaseStyle, modalEaseDir)

    if inputBox and (not options.Input or options.Input.AutoFocus ~= false) then
        task.defer(function()
            if inputBox and inputBox.Parent and not modalState._closed and self._activeModal == modalState then
                pcall(function()
                    inputBox:CaptureFocus()
                    if #inputBox.Text > 0 then
                        inputBox.CursorPosition = #inputBox.Text + 1
                    end
                end)
            end
        end)
    end

    return modalState
end

function popover:ConfirmTextOnly(
    title: string,
    text: string,
    onConfirm: () -> (),
    onCancel: (() -> ())?,
    opts: { ConfirmText: string?, CancelText: string?, Width: number? }?
)
    self:_closeDialog()
    if self._activeModal then
        self._activeModal:Destroy()
        self._activeModal = nil
    end

    self._modalToken += 1
    local myToken = self._modalToken
    local tb = self._window._themeBinder
    local topEntry = self._stack[#self._stack]
    local targetAnchor = if topEntry then topEntry.panel else self._window._mainFrame
    local modalZ = math.max(84, self._zCursor + 8)
    local modalW = (opts and opts.Width) or style.Layout.ResetDialogWidth

    local mask = instance.create("TextButton", {
        Name = "ResetConfirmBackdrop",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(0, 0),
        Visible = true,
        ZIndex = modalZ,
        Parent = self._root,
    }) :: TextButton
    mask.Active = true
    pcall(function() mask.InputSink = Enum.InputSink.All end)
    instance.corner(mask, if topEntry then style.Radii.SettingsPopup else style.Radii.Window)

    local function syncBounds()
        if not mask.Parent then return end
        local ref = if targetAnchor and targetAnchor.Parent then targetAnchor else self._window._mainFrame
        if not ref or not ref.Parent then return end
        local s = math.max(0.5, self._window._scale or 1)
        local rootPos = self._root.AbsolutePosition
        local rPos = ref.AbsolutePosition
        local rSize = ref.AbsoluteSize
        local rx = (rPos.X - rootPos.X) / s
        local ry = (rPos.Y - rootPos.Y) / s
        local rw = if rSize.X > 0 then (rSize.X / s) else ref.Size.X.Offset
        local rh = if rSize.Y > 0 then (rSize.Y / s) else ref.Size.Y.Offset
        mask.Position = UDim2.fromOffset(math.round(rx), math.round(ry))
        mask.Size = UDim2.fromOffset(math.round(rw), math.round(rh))
    end
    syncBounds()

    local card = instance.create("Frame", {
        Name = "ResetConfirmCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(modalW, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("filledSection"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = modalZ + 2,
        Parent = mask,
    }) :: Frame
    card.Active = true
    pcall(function() card.InputSink = Enum.InputSink.All end)
    instance.corner(card, style.Radii.ResetDialog)
    instance.padding(card, style.Layout.ResetDialogPadding, style.Layout.ResetDialogPadding, style.Layout.ResetDialogPadding, style.Layout.ResetDialogPadding)
    instance.list(card, { Padding = UDim.new(0, 8) })
    tb:bind(card, "BackgroundColor3", "filledSection")

    local cardScale = instance.create("UIScale", {
        Name = "ResetConfirmScale",
        Scale = 0.96,
        Parent = card,
    }) :: UIScale

    local titleLbl = instance.create("TextLabel", {
        Name = "Title",
        Text = title,
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.PopupTitle,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
        ZIndex = modalZ + 3,
        Parent = card,
    }) :: TextLabel
    tb:bind(titleLbl, "TextColor3", "text")

    local bodyLbl = instance.create("TextLabel", {
        Name = "Body",
        Text = text,
        Font = Enum.Font.Gotham,
        TextSize = style.Text.Meta,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 2,
        ZIndex = modalZ + 3,
        Parent = card,
    }) :: TextLabel
    tb:bind(bodyLbl, "TextColor3", "muted")

    local foot = instance.create("Frame", {
        Name = "Foot",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        ZIndex = modalZ + 3,
        Parent = card,
    }) :: Frame
    instance.list(foot, {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 8),
    })

    local cancelBtn = instance.create("TextButton", {
        Name = "CancelBtn",
        Text = (opts and opts.CancelText) or "Cancel",
        AutoButtonColor = false,
        Font = Enum.Font.Gotham,
        TextSize = style.Text.Meta,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = tb:get("selected"),
        BorderSizePixel = 0,
        Size = UDim2.new(0.5, -4, 1, 0),
        LayoutOrder = 1,
        ZIndex = modalZ + 4,
        Parent = foot,
    }) :: TextButton
    instance.corner(cancelBtn, style.Radii.Control)
    tb:bind(cancelBtn, "TextColor3", "text")
    instance.attachHover(cancelBtn, tb, "selected", "hover", nil, runtime, function()
        return self._window._animations
    end)

    local function getResetContrastColor(): Color3
        return cs.resolveColor(tb, nil, "selectionChip", 0.14)
    end

    local resetBtn = instance.create("TextButton", {
        Name = "ResetBtn",
        Text = (opts and opts.ConfirmText) or "Reset",
        AutoButtonColor = false,
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.Meta,
        TextColor3 = tb:get("text"),
        BackgroundColor3 = getResetContrastColor(),
        BorderSizePixel = 0,
        Size = UDim2.new(0.5, -4, 1, 0),
        LayoutOrder = 2,
        ZIndex = modalZ + 4,
        Parent = foot,
    }) :: TextButton
    instance.corner(resetBtn, style.Radii.Control)
    tb:bind(resetBtn, "TextColor3", "text")

    local themeConn = tb:onChange(function()
        if resetBtn.Parent then
            resetBtn.BackgroundColor3 = getResetContrastColor()
        end
    end)

    local modalState: any = {
        _mask = mask,
        _card = card,
        _closed = false,
        _syncBounds = syncBounds,
        _popoverRef = self,
    }

    function modalState:Destroy()
        if self._closed then return end
        self._closed = true
        if themeConn then
            if typeof(themeConn) == "function" then themeConn() else (themeConn :: any):Disconnect() end
            themeConn = nil
        end
        runtime.cancelTweens(mask)
        runtime.cancelTweens(card)
        runtime.cancelTweens(cardScale)
        if mask.Parent then mask:Destroy() end
        if self._popoverRef and self._popoverRef._activeModal == self then
            self._popoverRef._activeModal = nil
        end
    end

    function modalState:Close(invokeCancel: boolean?)
        if self._closed then return end
        self._closed = true
        if themeConn then
            if typeof(themeConn) == "function" then themeConn() else (themeConn :: any):Disconnect() end
            themeConn = nil
        end
        mask.Active = false
        if self._popoverRef._activeModal == self then
            self._popoverRef._activeModal = nil
        end
        self._popoverRef:_refreshDimmer()
        local animated = self._popoverRef._window._animations ~= false
        if animated then
            runtime.tween(mask, runtime.Presets.Modal, { BackgroundTransparency = 1 }, true)
        else
            mask.BackgroundTransparency = 1
        end
        motionEngine.closeScaleFade(card, cardScale, animated, function()
            if mask.Parent then mask:Destroy() end
        end, myToken, function() return self._popoverRef._modalToken end, motionEngine.MODAL_DURATION)
        if invokeCancel and onCancel then
            pcall(onCancel)
        end
    end

    cancelBtn.MouseButton1Click:Connect(function()
        modalState:Close(true)
    end)
    mask.MouseButton1Click:Connect(function()
        modalState:Close(true)
    end)
    resetBtn.MouseButton1Click:Connect(function()
        modalState:Close(false)
        if onConfirm then
            pcall(onConfirm)
        end
    end)

    self._activeModal = modalState
    self:_refreshDimmer()
    local animated = self._window._animations ~= false
    if animated then
        runtime.tween(mask, runtime.Presets.Modal, { BackgroundTransparency = 0.38 }, true)
    else
        mask.BackgroundTransparency = 0.38
    end
    motionEngine.openScaleFade(card, cardScale, 0, animated, myToken, function() return self._modalToken end, motionEngine.MODAL_DURATION)
    return modalState
end

function popover:Confirm(title: string, text: string, onConfirm: () -> (), opts: { Icon: string?, ConfirmText: string?, CancelText: string?, Duration: number?, EasingStyle: any?, EasingDirection: any? }?)
    self:_closeDialog()
    return self:CreateModal({
        Title = title,
        Icon = (opts and opts.Icon) or "alert-triangle",
        Body = text,
        ConfirmText = (opts and opts.ConfirmText) or "Confirm",
        CancelText = (opts and opts.CancelText) or "Cancel",
        Duration = opts and opts.Duration,
        EasingStyle = opts and opts.EasingStyle,
        EasingDirection = opts and opts.EasingDirection,
        OnConfirm = function()
            if onConfirm then
                onConfirm()
            end
        end,
    })
end

-- Component E — Updates (delegated to updatesModal.lua)
function popover:OpenUpdates(anchor: GuiObject, versionStr: string, onRead: (() -> ())?, provided: any?)
    updatesModal.open(self, anchor, versionStr, onRead, provided)
end

-- Component F — UI Settings (delegated to settingsModal.lua)
function popover:OpenSettings(anchor: GuiObject, initialTab: string?)
    settingsModal.open(self, anchor, initialTab)
end
function popover:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    if self._escConn then
        pcall(function() self._escConn:Disconnect() end)
        self._escConn = nil
    end
    for _, conn in ipairs(self._boundsConns) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(self._boundsConns)
    if self._menu then motionEngine.cancel(self._menu) end
    if self._dialogCard then motionEngine.cancel(self._dialogCard) end
    for _, entry in ipairs(self._stack) do
        if entry.panel then motionEngine.cancel(entry.panel) end
    end
    for _, entry in ipairs(self._closing) do
        if entry.panel then motionEngine.cancel(entry.panel) end
    end
    local prevAnim = self._window._animations
    self._window._animations = false
    self:Close()
    self._window._animations = prevAnim
end

return popover
