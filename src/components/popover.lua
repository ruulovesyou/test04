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
local themes = require(script.Parent.Parent.themes)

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
        _inputState = setmetatable({}, { __mode = "k" }),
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
    for _, object in ipairs(win._gui:GetDescendants()) do
        if object:IsA("GuiObject") and object ~= self._backdrop and object ~= self._dialogMask then
            local block = active and not self:CanInteract(object)
            local saved = self._inputState[object]
            if block and not saved then
                local okInter, interVal = pcall(function() return (object :: any).Interactable end)
                local okSel, selVal = pcall(function() return object.Selectable end)
                saved = {
                    interactable = if okInter then interVal else nil,
                    selectable = if okSel then selVal else nil,
                }
                if object:IsA("TextBox") then
                    local okEd, edVal = pcall(function() return object.TextEditable end)
                    if okEd then saved.editable = edVal; pcall(function() object.TextEditable = false end) end
                end
                if object:IsA("ScrollingFrame") then
                    local okScr, scrVal = pcall(function() return object.ScrollingEnabled end)
                    if okScr then saved.scrolling = scrVal; pcall(function() object.ScrollingEnabled = false end) end
                end
                self._inputState[object] = saved
                object:SetAttribute("SubUIBlocked", true)
                if okInter then pcall(function() (object :: any).Interactable = false end) end
                if okSel then pcall(function() object.Selectable = false end) end
            elseif not block and saved then
                if saved.interactable ~= nil then pcall(function() (object :: any).Interactable = saved.interactable end) end
                if saved.selectable ~= nil then pcall(function() object.Selectable = saved.selectable end) end
                if saved.editable ~= nil then pcall(function() (object :: any).TextEditable = saved.editable end) end
                if saved.scrolling ~= nil then pcall(function() (object :: any).ScrollingEnabled = saved.scrolling end) end
                object:SetAttribute("SubUIBlocked", nil)
                self._inputState[object] = nil
            end
        end
    end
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

-- Component E — Updates (370px, 14px radius, 20px gap, 80% dim, 160ms scale+fade, borderless, two #252525 filled blocks)
function popover:OpenUpdates(anchor: GuiObject, versionStr: string, onRead: (() -> ())?)
    local win = self._window
    local tb = win._themeBinder
    local fw = win._framework

    self:Open("Updates", anchor, "update", 370, 294, function(body)
        if onRead then pcall(onRead) end

        -- Filled Surface 1: Version block (#252525)
        local verCard = instance.create("Frame", {
            Name = "VersionBlock",
            Size = UDim2.new(1, 0, 0, 56),
            BackgroundColor3 = tb:get("filledSection"),
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 63,
            Parent = body,
        })
        instance.corner(verCard, 10)
        instance.padding(verCard, 10, 12, 10, 12)
        tb:bind(verCard, "BackgroundColor3", "filledSection")

        local verTitle = instance.create("TextLabel", {
            Text = "SubUI v" .. versionStr,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(0.55, 0, 0, 18),
            ZIndex = 64,
            Parent = verCard,
        })
        tb:bind(verTitle, "TextColor3", "text")

        local verMeta = instance.create("TextLabel", {
            Text = "Obsidian Glass  •  V19",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 19),
            Size = UDim2.new(0.65, 0, 0, 14),
            ZIndex = 64,
            Parent = verCard,
        })
        tb:bind(verMeta, "TextColor3", "muted")

        local statusText = instance.create("TextLabel", {
            Name = "UpdateStatus",
            Text = if self._updateState == "Up to date" then "Up to date" elseif self._updateState == "Update available" then "Update available" else "Status unknown",
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Position = UDim2.new(0.55, 0, 0, 2),
            Size = UDim2.new(0.45, 0, 0, 16),
            ZIndex = 64,
            Parent = verCard,
        }) :: TextLabel
        tb:bind(statusText, "TextColor3", "muted")

        -- Filled Surface 2: Scrollable Release Notes block (#252525)
        local notesCard = instance.create("Frame", {
            Name = "ReleaseNotesBlock",
            Size = UDim2.new(1, 0, 0, 134),
            BackgroundColor3 = tb:get("filledSection"),
            BorderSizePixel = 0,
            LayoutOrder = 2,
            ZIndex = 63,
            Parent = body,
        })
        instance.corner(notesCard, 10)
        instance.padding(notesCard, 10, 12, 10, 12)
        tb:bind(notesCard, "BackgroundColor3", "filledSection")

        local notesHdr = instance.create("TextLabel", {
            Text = "Release notes",
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            ZIndex = 64,
            Parent = notesCard,
        })
        tb:bind(notesHdr, "TextColor3", "text")

        local notesScroll = instance.create("ScrollingFrame", {
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, 0, 1, -22),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ZIndex = 64,
            Parent = notesCard,
        })
        tb:bind(notesScroll, "ScrollBarImageColor3", "muted")

        local notesBody = instance.create("TextLabel", {
            Text = "• Redesign of 6 core overlays (Feature Settings, Updates, Single/Multi Select, UI Settings, Search Results)\n• Window-scoped dimming backdrop with nested overlay stack\n• Fixed 344px UI Settings with individual tabs and Auto scale lock",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            LineHeight = 1.35,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 65,
            Parent = notesScroll,
        }) :: TextLabel
        tb:bind(notesBody, "TextColor3", "muted")

        -- Footer
        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 63,
            Parent = body,
        })

        local checking = false
        local checkBtn = instance.create("TextButton", {
            Name = "CheckUpdatesBtn",
            Text = "Check updates",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.fromOffset(112, 28),
            Position = UDim2.new(0, 0, 0.5, -14),
            ZIndex = 64,
            Parent = foot,
        }) :: TextButton
        instance.corner(checkBtn, style.Radii.Control)
        tb:bind(checkBtn, "TextColor3", "text")
        instance.attachHover(checkBtn, tb, "hover", "selected", nil, runtime, function() return win._animations end)

        checkBtn.MouseButton1Click:Connect(function()
            if checking then return end
            checking = true
            checkBtn.Active = false
            checkBtn.Text = "Checking..."
            statusText.Text = "Checking..."
            self._updateState = "Checking"

            task.spawn(function()
                local checkFn = if fw and typeof(fw.CheckUpdates) == "function" then fw.CheckUpdates else nil
                if checkFn then
                    local ok, res = pcall(checkFn, versionStr)
                    if not body.Parent then return end
                    checking = false
                    checkBtn.Active = true
                    if ok and typeof(res) == "table" then
                        local latest = tostring(res.latest or res.version or versionStr)
                        if latest == versionStr then
                            self._updateState = "Up to date"
                            statusText.Text = "Up to date"
                            checkBtn.Text = "Check updates"
                        else
                            self._updateState = "Update available"
                            statusText.Text = "v" .. latest .. " available"
                            checkBtn.Text = "Check updates"
                            if typeof(res.notes) == "string" and res.notes ~= "" then
                                notesBody.Text = res.notes
                            end
                        end
                    else
                        self._updateState = "Failed"
                        statusText.Text = "Check failed"
                        checkBtn.Text = "Retry"
                    end
                else
                    task.wait(0.15)
                    if not body.Parent then return end
                    checking = false
                    checkBtn.Active = true
                    self._updateState = "Failed"
                    statusText.Text = "Service unavailable"
                    checkBtn.Text = "Retry"
                end
            end)
        end)

        local doneBtn = instance.create("TextButton", {
            Name = "DoneBtn",
            Text = "Done",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.fromOffset(68, 28),
            Position = UDim2.new(1, -68, 0.5, -14),
            ZIndex = 64,
            Parent = foot,
        })
        instance.corner(doneBtn, style.Radii.Control)
        tb:bind(doneBtn, "TextColor3", "ink")
        tb:bind(doneBtn, "BackgroundColor3", "accent")
        doneBtn.MouseButton1Click:Connect(function() self:Close() end)
    end, nil, {
        hideScrollbar = true,
        dimTransparency = 0.20,
        duration = 0.16,
        animType = "scale",
        gap = 20,
        placement = "right_aligned",
        cornerRadius = 14,
    })
end

-- Component F — UI Settings (320px, fixed 344px height, individual tab buttons, 0px gap, right-aligned, 80% dim, 160ms slide+fade)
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

    self:Open("Settings", anchor, "settings", 320, 344, function(body)
        -- Individual tab buttons (no shared segmented background wrapper)
        local tabBar = instance.create("Frame", {
            Name = "SettingsTabs",
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            ZIndex = 63,
            Parent = body,
        })
        instance.list(tabBar, {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 6),
        })

        local tabNames = { "Themes", "UI Settings", "Save Configs" }
        local tabBtns: { TextButton } = {}
        local tabPages: { [string]: Frame } = {}

        local contentScroll = instance.create("ScrollingFrame", {
            Name = "SettingsScroll",
            Size = UDim2.new(1, 0, 0, 210),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            LayoutOrder = 2,
            ZIndex = 63,
            Parent = body,
        })
        tb:bind(contentScroll, "ScrollBarImageColor3", "muted")

        for _, name in ipairs(tabNames) do
            local pageFrame = instance.create("Frame", {
                Name = "Page_" .. name,
                Size = UDim2.new(1, -2, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = (name == self._settingsTab),
                ZIndex = 64,
                Parent = contentScroll,
            })
            instance.list(pageFrame, { Padding = UDim.new(0, 4) })
            tabPages[name] = pageFrame
        end

        local function switchSettingsTab(targetName: string, animated: boolean)
            self._settingsTab = targetName
            contentScroll.CanvasPosition = Vector2.zero
            for i, name in ipairs(tabNames) do
                local isSel = (name == targetName)
                local btn = tabBtns[i]
                if btn then
                    btn.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                    runtime.tween(btn, runtime.Presets.Fast, {
                        BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                        BackgroundTransparency = if isSel then 0 else 1,
                        TextColor3 = if isSel then tb:get("text") else tb:get("muted"),
                    }, animated and win._animations)
                end
                tabPages[name].Visible = isSel
            end
        end

        for idx, name in ipairs(tabNames) do
            local isSel = (self._settingsTab == name)
            local tBtn = instance.create("TextButton", {
                Name = "Tab_" .. name,
                Text = name,
                AutoButtonColor = false,
                Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = if isSel then tb:get("text") else tb:get("muted"),
                BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                BackgroundTransparency = if isSel then 0 else 1,
                Size = UDim2.new(1 / 3, -4, 1, 0),
                LayoutOrder = idx,
                ZIndex = 64,
                Parent = tabBar,
            }) :: TextButton
            instance.corner(tBtn, 6)
            tabBtns[idx] = tBtn
            tBtn.MouseButton1Click:Connect(function()
                switchSettingsTab(name, true)
            end)
        end

        -- TAB 1: THEMES
        local themesPage = tabPages["Themes"]
        local themeRows: { [string]: { row: TextButton, label: TextLabel, check: ImageLabel? } } = {}

        local function updateThemeSelectionVisual()
            for tName, item in pairs(themeRows) do
                local isSel = (win._themeName == tName)
                item.label.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                item.row.BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover")
                item.row.BackgroundTransparency = if isSel then 0.2 else 1
                if item.check then
                    item.check.Visible = isSel
                    item.check.ImageColor3 = tb:get("accent")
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
                BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                BackgroundTransparency = if isSel then 0.2 else 1,
                Size = UDim2.new(1, 0, 0, 32),
                LayoutOrder = idx,
                ZIndex = 64,
                Parent = themesPage,
            }) :: TextButton
            instance.corner(tRow, 6)
            instance.padding(tRow, 0, 8, 0, 8)

            for sIdx, key in ipairs({ "main", "panel", "hover", "accent" }) do
                local dot = instance.create("Frame", {
                    Size = UDim2.fromOffset(9, 9),
                    Position = UDim2.new(0, (sIdx - 1) * 11, 0.5, -4),
                    BackgroundColor3 = pal[key],
                    BorderSizePixel = 0,
                    ZIndex = 65,
                    Parent = tRow,
                })
                instance.corner(dot, 5)
            end

            local lbl = instance.create("TextLabel", {
                Text = tName,
                Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(52, 0),
                Size = UDim2.new(1, -74, 1, 0),
                ZIndex = 65,
                Parent = tRow,
            }) :: TextLabel
            tb:bind(lbl, "TextColor3", "text")

            local chk = icons.create("check", {
                Size = UDim2.fromOffset(14, 14),
                Position = UDim2.new(1, -14, 0.5, -7),
                Visible = isSel,
                ZIndex = 65,
                Parent = tRow,
            })
            if chk then tb:bind(chk, "ImageColor3", "accent") end

            themeRows[tName] = { row = tRow, label = lbl, check = chk }

            tRow.MouseEnter:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundColor3 = tb:get("hover"), BackgroundTransparency = 0.35 }, win._animations)
                end
            end)
            tRow.MouseLeave:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundTransparency = 1 }, win._animations)
                end
            end)
            tRow.MouseButton1Click:Connect(function()
                win:SetTheme(tName)
                updateThemeSelectionVisual()
            end)
        end

        -- TAB 2: UI SETTINGS (#252525 filled UI Scale section with manual slider disabled when Auto is active)
        local uiPage = tabPages["UI Settings"]

        local scaleCard = instance.create("Frame", {
            Name = "UIScaleCard",
            Size = UDim2.new(1, 0, 0, 56),
            BackgroundColor3 = tb:get("filledSection"),
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 64,
            Parent = uiPage,
        })
        instance.corner(scaleCard, 10)
        instance.padding(scaleCard, 8, 10, 8, 10)
        tb:bind(scaleCard, "BackgroundColor3", "filledSection")

        local scaleTitle = instance.create("TextLabel", {
            Text = "UI scale",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(0.45, 0, 0, 18),
            ZIndex = 65,
            Parent = scaleCard,
        })
        tb:bind(scaleTitle, "TextColor3", "text")

        local scaleReadout = instance.create("TextLabel", {
            Name = "ScaleValue",
            Text = string.format("%.2fx", win._scale),
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("selected"),
            Size = UDim2.fromOffset(46, 20),
            Position = UDim2.new(1, -46, 0, 0),
            ZIndex = 65,
            Parent = scaleCard,
        })
        instance.corner(scaleReadout, 5)
        tb:bind(scaleReadout, "BackgroundColor3", "selected")
        tb:bind(scaleReadout, "TextColor3", "text")

        local autoPill = instance.create("TextButton", {
            Name = "AutoScaleBtn",
            Text = "Auto",
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            AutoButtonColor = false,
            TextColor3 = if win._autoScale then tb:get("ink") else tb:get("muted"),
            BackgroundColor3 = if win._autoScale then tb:get("accent") else tb:get("hover"),
            Size = UDim2.fromOffset(44, 20),
            Position = UDim2.new(1, -96, 0, 0),
            ZIndex = 65,
            Parent = scaleCard,
        })
        instance.corner(autoPill, 5)

        local scaleTrack = instance.create("TextButton", {
            Name = "ScaleTrack",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, 0, 0, 20),
            ZIndex = 65,
            Parent = scaleCard,
        })

        local scaleRail = instance.create("Frame", {
            Position = UDim2.new(0, 4, 0.5, -2),
            Size = UDim2.new(1, -8, 0, 5),
            BackgroundColor3 = tb:get("overlayTrack"),
            BorderSizePixel = 0,
            ZIndex = 65,
            Parent = scaleTrack,
        })
        instance.corner(scaleRail, 3)
        tb:bind(scaleRail, "BackgroundColor3", "overlayTrack")

        local scaleFill = instance.create("Frame", {
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 66,
            Parent = scaleRail,
        })
        instance.corner(scaleFill, 3)
        tb:bind(scaleFill, "BackgroundColor3", "accent")

        local scaleHandle = instance.create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(8, 14),
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            ZIndex = 67,
            Parent = scaleRail,
        })
        instance.corner(scaleHandle, 4)
        tb:bind(scaleHandle, "BackgroundColor3", "accent")

        local MIN_SCALE = 0.60
        local MAX_SCALE = 1.40
        local STEP_SCALE = 0.05

        local function syncScaleVisual(animated: boolean)
            local s = math.clamp(win._scale, MIN_SCALE, MAX_SCALE)
            local pct = (s - MIN_SCALE) / (MAX_SCALE - MIN_SCALE)
            local isAuto = win._autoScale == true

            scaleReadout.Text = string.format("%.2fx", win._scale)
            autoPill.BackgroundColor3 = if isAuto then tb:get("accent") else tb:get("hover")
            autoPill.TextColor3 = if isAuto then tb:get("ink") else tb:get("muted")

            -- Disable manual slider when Auto mode controls the scale
            scaleTrack.Active = not isAuto
            scaleFill.BackgroundTransparency = if isAuto then 0.55 else 0
            scaleHandle.BackgroundTransparency = if isAuto then 0.55 else 0

            if animated and win._animations then
                runtime.tween(scaleFill, runtime.Presets.Fast, { Size = UDim2.new(pct, 0, 1, 0) }, true)
                runtime.tween(scaleHandle, runtime.Presets.Fast, { Position = UDim2.fromScale(pct, 0.5) }, true)
            else
                scaleFill.Size = UDim2.new(pct, 0, 1, 0)
                scaleHandle.Position = UDim2.fromScale(pct, 0.5)
            end
        end

        local draggingScale = false
        local updateScaleFromX = runtime.frameThrottle(function(x: number)
            if not draggingScale or win._autoScale then return end
            local absX = scaleRail.AbsolutePosition.X
            local absW = math.max(1, scaleRail.AbsoluteSize.X)
            local pct = math.clamp((x - absX) / absW, 0, 1)
            local raw = MIN_SCALE + pct * (MAX_SCALE - MIN_SCALE)
            local stepped = MIN_SCALE + math.round((raw - MIN_SCALE) / STEP_SCALE) * STEP_SCALE
            win:SetScale(math.clamp(stepped, MIN_SCALE, MAX_SCALE))
            syncScaleVisual(false)
        end)

        scaleTrack.InputBegan:Connect(function(input)
            if win._autoScale then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                draggingScale = true
                updateScaleFromX(input.Position.X)
            end
        end)

        if runtime.UserInputService then
            table.insert(dragConns, runtime.UserInputService.InputEnded:Connect(function(input)
                if draggingScale and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                    draggingScale = false
                end
            end))
            table.insert(dragConns, runtime.UserInputService.InputChanged:Connect(function(input)
                if draggingScale and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    updateScaleFromX(input.Position.X)
                end
            end))
        end

        autoPill.MouseButton1Click:Connect(function()
            if win._autoScale then
                win:SetScale(win._scale)
            else
                win:SetScale(nil)
            end
            syncScaleVisual(true)
        end)

        syncScaleVisual(false)

        local uiOrder = 2
        local function makeSettingRow(labelText: string): Frame
            local r = instance.create("Frame", {
                Name = "Setting_" .. labelText,
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = tb:get("hover"),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                LayoutOrder = uiOrder,
                ZIndex = 64,
                Parent = uiPage,
            }) :: Frame
            uiOrder += 1
            instance.corner(r, 6)
            instance.padding(r, 0, 8, 0, 8)
            instance.attachRowHover(r, tb, runtime, function() return win._animations end)

            local lbl = instance.create("TextLabel", {
                Text = labelText,
                Font = Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -110, 1, 0),
                ZIndex = 65,
                Parent = r,
            })
            tb:bind(lbl, "TextColor3", "text")
            return r
        end

        local function addInPlaceSwitch(labelText: string, getVal: () -> boolean, setVal: (boolean) -> ())
            local r = makeSettingRow(labelText)
            local cur = getVal()

            local sw = instance.create("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = if cur then tb:get("accent") else tb:get("hover"),
                Size = UDim2.fromOffset(34, 18),
                Position = UDim2.new(1, -34, 0.5, -9),
                ZIndex = 65,
                Parent = r,
            })
            instance.corner(sw, 9)

            local knob = instance.create("Frame", {
                BackgroundColor3 = if cur then tb:get("ink") else tb:get("muted"),
                Size = UDim2.fromOffset(12, 12),
                Position = UDim2.fromOffset(if cur then 19 else 3, 3),
                BorderSizePixel = 0,
                ZIndex = 66,
                Parent = sw,
            })
            instance.corner(knob, 6)

            local function paintSw(v: boolean, anim: boolean)
                runtime.tween(sw, runtime.Presets.Toggle, {
                    BackgroundColor3 = if v then tb:get("accent") else tb:get("hover"),
                }, anim)
                runtime.tween(knob, runtime.Presets.Toggle, {
                    Position = UDim2.fromOffset(if v then 19 else 3, 3),
                    BackgroundColor3 = if v then tb:get("ink") else tb:get("muted"),
                }, anim)
            end

            sw.MouseButton1Click:Connect(function()
                local nextV = not getVal()
                setVal(nextV)
                paintSw(nextV, win._animations)
            end)
        end

        local densityRow = makeSettingRow("Interface density")
        local densityBtn = instance.create("TextButton", {
            Text = win._density,
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.fromOffset(92, 24),
            Position = UDim2.new(1, -92, 0.5, -12),
            ZIndex = 65,
            Parent = densityRow,
        })
        instance.corner(densityBtn, 6)
        tb:bind(densityBtn, "TextColor3", "text")
        instance.attachHover(densityBtn, tb, "hover", "selected", nil, runtime, function() return win._animations end)
        densityBtn.MouseButton1Click:Connect(function()
            local nextD = if win._density == "Standard" then "Compact" else "Standard"
            win:SetDensity(nextD)
            densityBtn.Text = nextD
        end)

        addInPlaceSwitch("Collapse sidebar", function() return win._collapsed end, function(v) win:SetCollapsed(v) end)
        addInPlaceSwitch("Animations", function() return win._animations end, function(v)
            win._animations = v
            if win._configManager then win._configManager:MarkDirty() end
        end)
        addInPlaceSwitch("Touch targets", function() return win._touch end, function(v) win:SetTouch(v) end)

        -- TAB 3: SAVE CONFIGS
        local cfgPage = tabPages["Save Configs"]
        local cfgMgr = win._configManager
        local profiles = if cfgMgr then cfgMgr:ListProfiles() else { "Default", "Custom 1", "Custom 2" }

        local profRow = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 64,
            Parent = cfgPage,
        })
        instance.corner(profRow, 6)
        instance.padding(profRow, 0, 8, 0, 8)
        instance.attachRowHover(profRow, tb, runtime, function() return win._animations end)

        local profLbl = instance.create("TextLabel", {
            Text = "Active profile",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -110, 1, 0),
            ZIndex = 65,
            Parent = profRow,
        })
        tb:bind(profLbl, "TextColor3", "text")

        local statusLabel: TextLabel
        local profBtn = instance.create("TextButton", {
            Text = win._profile,
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.fromOffset(96, 24),
            Position = UDim2.new(1, -96, 0.5, -12),
            ZIndex = 65,
            Parent = profRow,
        })
        instance.corner(profBtn, 6)
        tb:bind(profBtn, "TextColor3", "text")
        instance.attachHover(profBtn, tb, "hover", "selected", nil, runtime, function() return win._animations end)

        local saveBtn = instance.create("TextButton", {
            Name = "SavePrimaryBtn",
            Text = "Save current settings",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.new(1, 0, 0, 32),
            LayoutOrder = 2,
            ZIndex = 64,
            Parent = cfgPage,
        }) :: TextButton
        instance.corner(saveBtn, 6)
        tb:bind(saveBtn, "TextColor3", "ink")
        tb:bind(saveBtn, "BackgroundColor3", "accent")

        local actRow = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 64,
            Parent = cfgPage,
        })

        local loadBtn = instance.create("TextButton", {
            Name = "LoadBtn",
            Text = "Load",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.new(0.5, -4, 1, 0),
            Position = UDim2.fromOffset(0, 0),
            ZIndex = 65,
            Parent = actRow,
        }) :: TextButton
        instance.corner(loadBtn, 6)

        local delBtn = instance.create("TextButton", {
            Name = "DeleteBtn",
            Text = "Delete",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.new(0.5, -4, 1, 0),
            Position = UDim2.new(0.5, 4, 0, 0),
            ZIndex = 65,
            Parent = actRow,
        }) :: TextButton
        instance.corner(delBtn, 6)

        local function refreshCfgButtons()
            local hasSnap = if cfgMgr then cfgMgr:HasSavedProfile(win._profile) else (win._profiles[win._profile] ~= nil)
            loadBtn.Active = hasSnap
            delBtn.Active = hasSnap
            loadBtn.BackgroundTransparency = if hasSnap then 0 else 0.55
            loadBtn.TextTransparency = if hasSnap then 0 else 0.5
            loadBtn.TextColor3 = if hasSnap then tb:get("text") else tb:get("muted")
            delBtn.BackgroundTransparency = if hasSnap then 0 else 0.55
            delBtn.TextTransparency = if hasSnap then 0 else 0.5
            if statusLabel then
                if cfgMgr then
                    local lastErr = cfgMgr:GetLastError()
                    if lastErr and lastErr ~= "recovered_from_backup" then
                        statusLabel.Text = "Storage error (" .. tostring(lastErr) .. ") for " .. win._profile .. "."
                    elseif not cfgMgr:IsPersistent() then
                        statusLabel.Text = if hasSnap
                            then ("Session snapshot ready for " .. win._profile .. " (in-memory only).")
                            else ("No snapshot saved for " .. win._profile .. " (in-memory only).")
                    else
                        statusLabel.Text = if hasSnap
                            then ("Saved on disk for " .. win._profile .. " (" .. cfgMgr._workspaceId .. ").")
                            else ("No saved config for " .. win._profile .. " yet.")
                    end
                else
                    statusLabel.Text = if hasSnap
                        then ("Session snapshot ready for " .. win._profile .. ".")
                        else ("No snapshot saved for " .. win._profile .. " (in-memory only).")
                end
            end
        end

        profBtn.MouseButton1Click:Connect(function()
            local idx = table.find(profiles, win._profile) or 1
            local nextProf = profiles[(idx % #profiles) + 1]
            if cfgMgr then
                cfgMgr:Flush()
                cfgMgr:ApplyProfile(nextProf, true)
                local pal = themes.resolve(win._themeName)
                updateThemeSelectionVisual()
                densityBtn.Text = win._density
                syncScaleVisual(true)
                local _ = pal
            else
                win._profile = nextProf
            end
            profBtn.Text = win._profile
            refreshCfgButtons()
        end)

        statusLabel = instance.create("TextLabel", {
            Text = "",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 26),
            LayoutOrder = 4,
            ZIndex = 64,
            Parent = cfgPage,
        }) :: TextLabel
        instance.padding(statusLabel, 0, 4, 0, 4)
        tb:bind(statusLabel, "TextColor3", "muted")
        refreshCfgButtons()

        saveBtn.MouseButton1Click:Connect(function()
            if cfgMgr then
                local ok, err = cfgMgr:SaveNow(true)
                refreshCfgButtons()
                if ok then
                    win:Notify("Saved profile: " .. win._profile)
                else
                    win:Notify("Save failed: " .. tostring(err or "unavailable"))
                end
            else
                win._profiles[win._profile] = win:Snapshot()
                refreshCfgButtons()
                win:Notify("Saved profile: " .. win._profile)
            end
        end)
        loadBtn.MouseButton1Click:Connect(function()
            if cfgMgr then
                local ok, err = cfgMgr:ReloadProfile(win._profile)
                refreshCfgButtons()
                if ok then
                    updateThemeSelectionVisual()
                    densityBtn.Text = win._density
                    syncScaleVisual(true)
                    win:Notify("Loaded profile: " .. win._profile)
                else
                    win:Notify("Load failed: " .. tostring(err or "not found"))
                end
                return
            end
            local snap = win._profiles[win._profile]
            if not snap or typeof(snap) ~= "table" then return end
            pcall(function() win:Restore(snap) end)
            win:Notify("Loaded profile: " .. win._profile)
        end)
        delBtn.MouseButton1Click:Connect(function()
            local hasSaved = if cfgMgr then cfgMgr:HasSavedProfile(win._profile) else (win._profiles[win._profile] ~= nil)
            if not hasSaved then return end
            self:Confirm(
                "Delete saved configuration?",
                "This removes the saved snapshot for " .. win._profile .. ", not your current values.",
                function()
                    if cfgMgr then
                        cfgMgr:DeleteProfile(win._profile)
                    else
                        win._profiles[win._profile] = nil
                    end
                    refreshCfgButtons()
                    win:Notify("Saved configuration deleted")
                end
            )
        end)

        local divider = instance.create("Frame", {
            Name = "Divider",
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = tb:get("hairline"),
            BorderSizePixel = 0,
            LayoutOrder = 98,
            ZIndex = 63,
            Parent = body,
        })
        tb:bind(divider, "BackgroundColor3", "hairline")

        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundTransparency = 1,
            LayoutOrder = 99,
            ZIndex = 63,
            Parent = body,
        })

        local resetBtn = instance.create("TextButton", {
            Text = "Reset defaults",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(108, 26),
            Position = UDim2.new(0, 2, 0.5, -13),
            ZIndex = 64,
            Parent = foot,
        })
        tb:bind(resetBtn, "TextColor3", "muted")
        resetBtn.MouseButton1Click:Connect(function()
            self:Confirm("Reset defaults?", "Reset interface theme, scale, and layout settings to defaults.", function()
                if cfgMgr then
                    cfgMgr:ResetDefaults()
                    updateThemeSelectionVisual()
                    densityBtn.Text = win._density
                    syncScaleVisual(true)
                    refreshCfgButtons()
                else
                    win:SetTheme("Original")
                    win:SetDensity("Standard")
                    win:SetScale(nil)
                    win:SetCollapsed(false)
                    win:SetTouch(false)
                    win._animations = true
                end
                win:Notify("Defaults restored")
            end)
        end)

        local doneBtn = instance.create("TextButton", {
            Text = "Done",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.fromOffset(64, 26),
            Position = UDim2.new(1, -64, 0.5, -13),
            ZIndex = 64,
            Parent = foot,
        })
        instance.corner(doneBtn, 6)
        tb:bind(doneBtn, "TextColor3", "ink")
        tb:bind(doneBtn, "BackgroundColor3", "accent")
        doneBtn.MouseButton1Click:Connect(function() self:Close() end)
    end, cleanupSettingsDrags, {
        hideScrollbar = true,
        dimTransparency = 0.20,
        duration = 0.16,
        animType = "slide",
        gap = 0,
        placement = "right_aligned",
        cornerRadius = 14,
    })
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
