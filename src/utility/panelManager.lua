--!strict
-- src/utility/panelManager.lua
-- Detachable Group panels and workspace-scoped edge docking

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")
local drag = if script and script.Parent then require(script.Parent.drag) else require("./drag")
local storage = if script and script.Parent then require(script.Parent.storage) else require("./storage")
local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local panelManager = {}
panelManager.__index = panelManager

local VALID_EDGES: { [string]: boolean } = {
    Left = true, Right = true, Top = true, Bottom = true, Float = true,
}
local MIN_FLOAT_SIZE: any = if typeof(Vector2) == "table" and typeof(Vector2.new) == "function" then Vector2.new(380, 280) else { X = 380, Y = 280 }

function panelManager.new(window: any)
    local self = setmetatable({
        _window = window,
        _panels = {} :: { [string]: any },
        _groupPanels = {} :: { [any]: any },
        _groupBindings = {} :: { [any]: { cancel: () -> (), began: RBXScriptConnection } },
        _derivedCount = 0,
    }, panelManager)
    return self
end

local function pointInRect(point: Vector2, position: Vector2, size: Vector2): boolean
    return point.X >= position.X and point.Y >= position.Y
        and point.X <= position.X + size.X and point.Y <= position.Y + size.Y
end

function panelManager:_overlayPoint(point: Vector2): Vector2
    local root = self._window._overlayRoot
    local scale = math.max(0.5, self._window._scale or 1)
    local rootPos = if root then root.AbsolutePosition else Vector2.zero
    return Vector2.new((point.X - rootPos.X) / scale, (point.Y - rootPos.Y) / scale)
end

function panelManager:_mainRect(): (Vector2, Vector2)
    local main = self._window._mainFrame
    return main.AbsolutePosition, Vector2.new(main.AbsoluteSize.X, main.AbsoluteSize.Y)
end

function panelManager:_hostMetrics(): (Vector2, Vector2, number)
    local win = self._window
    local host = win._overlayRoot or win._mainFrame
    local scale = math.max(0.5, win._scale or 1)
    local measured = if host then host.AbsoluteSize else Vector2.zero
    local viewport = if measured.X > 0 and measured.Y > 0 then measured else runtime.getViewportSize()
    local rootPos = if host then host.AbsolutePosition else Vector2.zero
    local logicalSize = Vector2.new(
        viewport.X / scale,
        viewport.Y / scale
    )
    return rootPos, logicalSize, scale
end

function panelManager:_clampPosition(position: Vector2, size: Vector2): Vector2
    local _, hostSize = self:_hostMetrics()
    local margin = 0
    return Vector2.new(
        math.clamp(position.X, margin, math.max(margin, hostSize.X - size.X - margin)),
        math.clamp(position.Y, margin, math.max(margin, hostSize.Y - size.Y - margin))
    )
end

function panelManager:_setDropPreview(panel: any, visible: boolean)
    local zone = panel and panel._dropZone
    if not zone then return end
    if visible and panel._syncDropZone then panel._syncDropZone() end
    zone.Visible = visible
    if visible and not panel._dropTweened then
        panel._dropTweened = true
        zone.BackgroundTransparency = 1
        local animate = not (self._window and self._window._animations == false)
        runtime.tween(zone, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.78,
        }, animate)
    elseif not visible then
        panel._dropTweened = false
    end
end

function panelManager:IsDetached(group: any): boolean
    return self._groupPanels[group] ~= nil
end

function panelManager:UnbindGroup(group: any)
    local panel = self._groupPanels[group]
    if panel then panel:Reattach() end
    local binding = self._groupBindings[group]
    if binding then binding.cancel(); binding.began:Disconnect() end
    self._groupBindings[group] = nil
end

local HOLD_DETACH_SEC = 0.35

function panelManager:BindGroup(group: any, header: GuiObject)
    if self._groupBindings[group] then return end
    local win = self._window
    local uis = runtime.UserInputService
    if not uis then return end
    local pending: { input: InputObject, start: Vector2, last: Vector2, offset: Vector2, panel: any?, fromHold: boolean, moved: boolean, leftZone: boolean }? = nil
    local dragged = false
    local holdToken = 0

    local function readPoint(input: InputObject): Vector2
        if input.UserInputType == Enum.UserInputType.MouseMovement and typeof((uis :: any).GetMouseLocation) == "function" then
            return (uis :: any):GetMouseLocation()
        end
        return Vector2.new(input.Position.X, input.Position.Y)
    end

    local function detachFromHeader(point: Vector2, fromHold: boolean)
        if not pending then return end
        local scale = math.max(0.5, win._scale or 1)
        local size = Vector2.new(group._panel.AbsoluteSize.X / scale, group._panel.AbsoluteSize.Y / scale)
        local panel = self:DetachGroup(group, {
            Title = group._title,
            Size = Vector2.new(math.max(MIN_FLOAT_SIZE.X, size.X), math.max(MIN_FLOAT_SIZE.Y, size.Y)),
            Position = self:_overlayPoint(point - pending.offset),
        })
        pending.panel = panel
        pending.fromHold = fromHold
        dragged = panel ~= nil
        if dragged then
            group._suppressNextHeaderClick = true
            panel._dragOffset = pending.offset
        end
    end

    local changed, ended, blurred
    local onChanged, onEnded
    local function cancel()
        holdToken += 1
        if changed then changed:Disconnect(); changed = nil end
        if ended then ended:Disconnect(); ended = nil end
        if blurred then blurred:Disconnect(); blurred = nil end
        if pending and pending.panel and pending.panel:IsDetached() then
            self:_setDropPreview(pending.panel, false)
            pending.panel._dropTargeted = false
        end
        pending = nil
        dragged = false
    end

    local began = header.InputBegan:Connect(function(input)
        if pending then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if win._destroyed or win._mainFrame.Visible == false then return end
        if not win._popover:CanInteract(header) then return end
        group._suppressNextHeaderClick = false
        local point = readPoint(input)
        local existing = self._groupPanels[group]
        if existing then existing._cancelSnap() end
        local originPos = if existing and existing._frame then existing._frame.AbsolutePosition else group._panel.AbsolutePosition
        pending = {
            input = input,
            start = point,
            last = point,
            offset = point - originPos,
            panel = existing,
            fromHold = false,
            moved = false,
            leftZone = false,
        }
        changed = uis.InputChanged:Connect(onChanged)
        ended = uis.InputEnded:Connect(onEnded)
        if uis.WindowFocusReleased then blurred = uis.WindowFocusReleased:Connect(cancel) end
        holdToken += 1
        local myTok = holdToken
        if not existing and input.UserInputType ~= Enum.UserInputType.Touch then
            task.delay(HOLD_DETACH_SEC, function()
                if not pending or holdToken ~= myTok or dragged or win._destroyed or self:IsDetached(group) or not header.Parent then
                    return
                end
                local d = pending.last - pending.start
                if math.max(math.abs(d.X), math.abs(d.Y)) < 8 then
                    detachFromHeader(pending.last, true)
                end
            end)
        end
    end)
    onChanged = function(input)
        if not pending then return end
        if input ~= pending.input and not (pending.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then return end
        local point = readPoint(input)
        pending.last = point
        local delta = point - pending.start
        if not dragged then
            if math.max(math.abs(delta.X), math.abs(delta.Y)) < 8 then return end
            holdToken += 1
            if not self:IsDetached(group) then
                local mainPos, mainSize = self:_mainRect()
                if pointInRect(point, mainPos, mainSize) then return end
                detachFromHeader(point, false)
            else
                pending.panel = self._groupPanels[group]
                dragged = pending.panel ~= nil
                if dragged then
                    group._suppressNextHeaderClick = true
                    pending.panel._dragOffset = pending.offset
                end
            end
        end
        if dragged and pending.panel and pending.panel:IsDetached() then
            pending.moved = true
            pending.panel:SetPosition(self:_overlayPoint(point - pending.offset))
            local overZone = false
            if pending.fromHold then
                local dz = pending.panel._dropZone
                if dz and pending.moved then
                    local ovPoint = self:_overlayPoint(point)
                    local inDz = pointInRect(ovPoint, Vector2.new(dz.Position.X.Offset, dz.Position.Y.Offset), Vector2.new(dz.Size.X.Offset, dz.Size.Y.Offset))
                    if not inDz then
                        pending.leftZone = true
                    elseif pending.leftZone then
                        overZone = true
                    end
                end
            else
                local mainPos, mainSize = self:_mainRect()
                overZone = pointInRect(point, mainPos, mainSize)
            end
            self:_setDropPreview(pending.panel, overZone)
            pending.panel._dropTargeted = overZone
        end
    end
    onEnded = function(input)
        if not pending or (input ~= pending.input and not (pending.input.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1)) then return end
        local panel = pending.panel
        local target = dragged and panel and panel._dropTargeted
        cancel()
        if target and panel:IsDetached() then panel:SnapBack() end
    end
    self._groupBindings[group] = { began = began, cancel = cancel }
    instance.own(header, function()
        holdToken += 1
        self:UnbindGroup(group)
    end)
end

function panelManager:ResolvePanelId(group: any, explicitId: string?): (string, boolean)
    if typeof(explicitId) == "string" and #explicitId >= 1 and #explicitId <= 48 and string.match(explicitId, "^[%w_%-]+$") then
        return explicitId, true
    end
    local tabName = if group._tab and group._tab._name then tostring(group._tab._name) else "tab"
    local grpName = tostring(group._title or "group")
    local base = storage.sanitizeKey(tabName .. "_" .. grpName)
    if base == "" then base = "panel" end
    local id = base
    local n = 2
    while self._panels[id] ~= nil do
        id = base .. "_" .. tostring(n)
        n += 1
    end
    return id, false
end

function panelManager:DetachGroup(group: any, opts: { Title: string?, Size: Vector2?, Position: Vector2? }?)
    local mgr = self
    local win = self._window
    local o = opts or {}
    local existing = self._groupPanels[group]
    if existing and existing:IsDetached() then
        return existing
    end
    local panelId, isExplicit = self:ResolvePanelId(group, group._panelId)
    if self._panels[panelId] then
        panelId, isExplicit = self:ResolvePanelId(group, nil)
    end

    local viewFrame = group._panel or group._frame or group._container
    local origParent = if viewFrame then viewFrame.Parent else nil
    local origOrder = if viewFrame then viewFrame.LayoutOrder else 0
    local origBgTrans = if viewFrame and viewFrame:IsA("GuiObject") then viewFrame.BackgroundTransparency else nil
    local origAbsPos = if viewFrame then viewFrame.AbsolutePosition else Vector2.zero
    local initialScale = math.max(0.5, win._scale or 1)
    local delta = origAbsPos - win._mainFrame.AbsolutePosition
    local originalOffset = Vector2.new(delta.X/initialScale, delta.Y/initialScale)
    local originalSize = if viewFrame then Vector2.new(viewFrame.AbsoluteSize.X/initialScale, viewFrame.AbsoluteSize.Y/initialScale) else MIN_FLOAT_SIZE

    local hostLayer = win._overlayRoot or win._mainFrame
    local tb = win._themeBinder
    local sz = o.Size or Vector2.new(380, 280)
    local pos = o.Position or Vector2.new(40, 40)

    -- Borderless dropdown-style surface (pop token, 8px corners, soft shadow, scale+fade open)
    local floatWin = instance.create("Frame", {
        Name = "DetachedPanel_" .. panelId,
        Size = UDim2.fromOffset(math.clamp(sz.X, MIN_FLOAT_SIZE.X, 640), math.clamp(sz.Y, MIN_FLOAT_SIZE.Y, 560)),
        Position = UDim2.fromOffset(pos.X, pos.Y),
        BackgroundColor3 = if tb then tb:get("pop") else Color3.fromRGB(28, 28, 28),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        ZIndex = 50,
        Parent = hostLayer,
    }) :: Frame
    floatWin.Active = true
    instance.corner(floatWin, 8)
    instance.shadow(floatWin, 28, 0.72, hostLayer)
    if tb then
        tb:bind(floatWin, "BackgroundColor3", "pop")
    end

    local popScale = instance.create("UIScale", {
        Name = "PopScale",
        Scale = 1,
        Parent = floatWin,
    }) :: UIScale

    local header = instance.create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 52,
        Parent = floatWin,
    }) :: Frame
    instance.padding(header, 0, 8, 0, 10)
    local floatTitle = instance.create("TextLabel", {
        Name = "Title",
        Text = tostring(o.Title or (group._title or "Panel")),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = if tb then tb:get("text") else Color3.fromRGB(238, 238, 238),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -66, 1, 0),
        ZIndex = 53,
        Parent = header,
    }) :: TextLabel
    if tb then tb:bind(floatTitle, "TextColor3", "text") end

    local reattachBtn = instance.create("TextButton", {
        Name = "ReattachBtn",
        Text = "Dock",
        AutoButtonColor = false,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = if tb then tb:get("text") else Color3.fromRGB(238, 238, 238),
        BackgroundColor3 = if tb then tb:get("hover") else Color3.fromRGB(60, 60, 60),
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(52, 22),
        ZIndex = 53,
        Parent = header,
    }) :: TextButton
    instance.corner(reattachBtn, 5)
    if tb then
        tb:bind(reattachBtn, "TextColor3", "text")
        tb:bind(reattachBtn, "BackgroundColor3", "hover")
    end

    local body = instance.create("ScrollingFrame", {
        Name = "Body",
        Size = UDim2.new(1, -12, 1, -34),
        Position = UDim2.fromOffset(6, 30),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ScrollBarThickness = 2,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ZIndex = 51,
        Parent = floatWin,
    }) :: Frame
    if tb then tb:bind(body, "ScrollBarImageColor3", "muted") end

    if viewFrame then
        if group._panel and viewFrame == group._panel and viewFrame:IsA("GuiObject") then
            viewFrame.BackgroundTransparency = 1
        end
        viewFrame.Parent = body
    end

    if win._animations then
        popScale.Scale = 0.95
        floatWin.BackgroundTransparency = 0.25
        local openTween = runtime.makeTweenInfo(0.18, "Sine", "Out")
        runtime.tween(popScale, openTween, { Scale = 1 }, true)
        runtime.tween(floatWin, openTween, { BackgroundTransparency = 0 }, true)
    end

    local floatPosition = Vector2.new(pos.X, pos.Y)
    local floatSize = Vector2.new(math.clamp(sz.X, MIN_FLOAT_SIZE.X, 640), math.clamp(sz.Y, MIN_FLOAT_SIZE.Y, 560))
    local panelObj: { [string]: any } = {
        Id = panelId,
        IsExplicitId = isExplicit,
    }
    reattachBtn.MouseButton1Click:Connect(function()
        if panelObj.Reattach then panelObj:Reattach() end
    end)
    local dropZone = instance.create("Frame", {
        Name = "DockDropZone_" .. panelId,
        Position = UDim2.fromOffset(mgr:_overlayPoint(origAbsPos).X, mgr:_overlayPoint(origAbsPos).Y),
        Size = UDim2.fromOffset(math.max(160, originalSize.X), math.max(120, originalSize.Y)),
        BackgroundTransparency = 0.78,
        BorderSizePixel = 0,
        Visible = false,
        Active = false,
        ZIndex = 48,
        Parent = hostLayer,
    }) :: Frame
    if tb then tb:bind(dropZone, "BackgroundColor3", "accent") end
    instance.corner(dropZone, 8)
    instance.stroke(dropZone, nil, 1, 0.35)
    local function updateFloatingPreview()
        local zonePos = dropZone.Position
        local zoneSize = dropZone.Size
        local framePos = floatWin.Position
        local frameSize = floatWin.Size
        local centerX = framePos.X.Offset + frameSize.X.Offset * 0.5
        local centerY = framePos.Y.Offset + frameSize.Y.Offset * 0.5
        local targeted = centerX >= zonePos.X.Offset
            and centerX <= zonePos.X.Offset + zoneSize.X.Offset
            and centerY >= zonePos.Y.Offset
            and centerY <= zonePos.Y.Offset + zoneSize.Y.Offset
        panelObj._dropTargeted = targeted
        mgr:_setDropPreview(panelObj, targeted)
    end
    local dragOrigin = Vector2.zero
    local dragMoved = false
    local function movedTowardDockTarget(): boolean
        local zonePos = dropZone.Position
        local zoneSize = dropZone.Size
        local targetCenter = Vector2.new(
            zonePos.X.Offset + zoneSize.X.Offset * 0.5,
            zonePos.Y.Offset + zoneSize.Y.Offset * 0.5
        )
        local currentCenter = Vector2.new(
            floatWin.Position.X.Offset + floatWin.Size.X.Offset * 0.5,
            floatWin.Position.Y.Offset + floatWin.Size.Y.Offset * 0.5
        )
        local originCenter = Vector2.new(
            dragOrigin.X + floatWin.Size.X.Offset * 0.5,
            dragOrigin.Y + floatWin.Size.Y.Offset * 0.5
        )
        local currentDx = currentCenter.X - targetCenter.X
        local currentDy = currentCenter.Y - targetCenter.Y
        local originDx = originCenter.X - targetCenter.X
        local originDy = originCenter.Y - targetCenter.Y
        return currentDx * currentDx + currentDy * currentDy < originDx * originDx + originDy * originDy
    end
    local detached, edge, startEdge = true, "Float", "Float"
    local snapRevision, cancelDelay = 0, nil
    local function cancelSnap()
        if not panelObj._snapPending then return end
        panelObj._snapPending = false
        snapRevision += 1
        if cancelDelay then cancelDelay(); cancelDelay = nil end
        runtime.cancelTweens(floatWin, {Position=true,Size=true})
        if detached then panelObj._reflow() end
    end
    panelObj._cancelSnap = cancelSnap
    local stopDrag = drag.makeDraggable(header, floatWin, {
        scaleFn = function() return win._scale or 1 end,
        onStart = function()
            cancelSnap()
            startEdge = edge
            dragOrigin = Vector2.new(floatWin.Position.X.Offset, floatWin.Position.Y.Offset)
            dragMoved = false
            mgr:_setDropPreview(panelObj, false)
        end,
        onMove = function()
            local current = Vector2.new(floatWin.Position.X.Offset, floatWin.Position.Y.Offset)
            if not dragMoved and math.max(math.abs(current.X - dragOrigin.X), math.abs(current.Y - dragOrigin.Y)) > 0.5 then
                dragMoved = true
                if panelObj._getEdge() ~= "Float" then
                    panelObj._setEdge("Float")
                end
            end
            updateFloatingPreview()
        end,
        onCancel = function()
            edge, dragMoved = startEdge, false
            mgr:_setDropPreview(panelObj, false)
            panelObj._reflow()
        end,
        onEnd = function()
            if not dragMoved then panelObj._reflow(); return end
            floatPosition = Vector2.new(floatWin.Position.X.Offset, floatWin.Position.Y.Offset)
            panelObj._reflow()
            if startEdge ~= "Float" and win._configManager then
                win._configManager:SetDockPreference(panelId,"Float",panelObj._dockSize)
            end
            updateFloatingPreview()
            if dragMoved and panelObj._dropTargeted and movedTowardDockTarget()
                and (math.abs(floatWin.Position.X.Offset - dragOrigin.X) > 1
                    or math.abs(floatWin.Position.Y.Offset - dragOrigin.Y) > 1) then
                panelObj:SnapBack()
            else
                mgr:_setDropPreview(panelObj, false)
            end
            dragMoved = false
        end,
    })

    function panelObj:IsDetached(): boolean
        return detached
    end

    function panelObj:SetPosition(p: Vector2)
        if not detached then return end
        cancelSnap()
        if edge ~= "Float" then self:Undock() end
        floatPosition = p
        self._reflow()
    end

    function panelObj:SetSize(s: Vector2)
        if not detached then return end
        cancelSnap()
        floatSize = Vector2.new(math.clamp(s.X, MIN_FLOAT_SIZE.X, 640), math.clamp(s.Y, MIN_FLOAT_SIZE.Y, 560))
        self._reflow()
    end

    function panelObj:Reattach()
        if not detached then return end
        detached = false
        cancelSnap()
        self._dropTargeted = false
        if dropZone then dropZone.Visible = false end
        if stopDrag then pcall(stopDrag) end
        runtime.cancelTweens(floatWin)
        if viewFrame and origParent then
            if origBgTrans ~= nil and viewFrame:IsA("GuiObject") then
                viewFrame.BackgroundTransparency = origBgTrans
            end
            viewFrame.Parent = origParent
            viewFrame.LayoutOrder = origOrder
        end
        mgr._panels[panelId] = nil
        mgr._groupPanels[group] = nil
        if not mgr._closing and win._docks[panelId] then
            win._docks[panelId] = nil
            if win._configManager then win._configManager:MarkDirty() end
        end
        if group._onReattach then group._onReattach() end
        runtime.cancelTweens(dropZone)
        dropZone:Destroy()
        if group._tab and group._tab.Reflow then
            group._tab:Reflow()
        end
        floatWin:Destroy()
    end

    function panelObj:SnapBack()
        if not detached or self._snapPending then return end
        self._snapPending = true
        mgr:_setDropPreview(self, false)
        snapRevision += 1
        local ticket = snapRevision
        local targetPos = Vector2.new(dropZone.Position.X.Offset, dropZone.Position.Y.Offset)
        runtime.tween(floatWin, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(targetPos.X, targetPos.Y),
            Size = UDim2.fromOffset(math.max(MIN_FLOAT_SIZE.X, originalSize.X), math.max(MIN_FLOAT_SIZE.Y, originalSize.Y)),
        }, win._animations)
        cancelDelay = win._scope:delay(if win._animations then runtime.adaptDuration(0.24) else 0, function()
            cancelDelay = nil
            if detached and ticket == snapRevision and self._snapPending then self:Reattach() end
        end)
    end

    function panelObj:Dock(targetEdge: string, sizePx: number?): boolean
        return win:DockPanel(panelObj, targetEdge, sizePx)
    end

    function panelObj:Undock()
        mgr:DockPanel(self, "Float")
    end

    function panelObj:Destroy()
        self:Reattach()
    end

    panelObj._frame = floatWin
    panelObj._dropZone = dropZone
    panelObj._reflow = function()
        if not detached then return end
        if panelObj._snapPending then return end
        local _, hostSize = mgr:_hostMetrics()
        local w,h = math.min(floatSize.X,hostSize.X), math.min(floatSize.Y,hostSize.Y)
        local p = mgr:_clampPosition(floatPosition, Vector2.new(w,h))
        local x,y = p.X,p.Y
        -- Keep the preferred dock while a narrow viewport temporarily requires a floating fit.
        local dock = panelObj._dockSize or 280
        if (edge == "Left" or edge == "Right") and hostSize.X >= dock + 180 then
            w,h = dock,hostSize.Y
            x,y = if edge == "Right" then hostSize.X-w else 0, 0
        elseif (edge == "Top" or edge == "Bottom") and hostSize.Y >= dock + 140 then
            w,h = hostSize.X,dock
            x,y = 0, if edge == "Bottom" then hostSize.Y-h else 0
        end
        if floatWin.Size.X.Offset ~= w or floatWin.Size.Y.Offset ~= h then floatWin.Size = UDim2.fromOffset(w,h) end
        if floatWin.Position.X.Offset ~= x or floatWin.Position.Y.Offset ~= y then floatWin.Position = UDim2.fromOffset(x,y) end
        if dropZone.Visible then
            panelObj._syncDropZone()
        end
    end
    panelObj._syncDropZone = function()
        local slotPos = mgr:_overlayPoint(win._mainFrame.AbsolutePosition) + originalOffset
        if dropZone.Position.X.Offset ~= slotPos.X or dropZone.Position.Y.Offset ~= slotPos.Y then
            dropZone.Position = UDim2.fromOffset(slotPos.X, slotPos.Y)
        end
    end
    panelObj._getEdge = function() return edge end
    panelObj._setEdge = function(e: string) edge = e end
    self._panels[panelId] = panelObj
    self._groupPanels[group] = panelObj
    panelObj._reflow()
    local savedDock = win._docks and win._docks[panelId]
    if savedDock then
        self:DockPanel(panelObj, savedDock.edge, savedDock.size)
    end
    return panelObj
end

function panelManager:SetVisible(visible: boolean)
    if not visible then
        for _, binding in pairs(self._groupBindings) do binding.cancel() end
    end
    for _, panel in pairs(self._panels) do
        if panel._frame then panel._frame.Visible = visible end
        if panel._dropZone and not visible then panel._dropZone.Visible = false end
    end
end

function panelManager:Reflow()
    for _, panel in pairs(self._panels) do
        if panel._reflow then panel._reflow() end
    end
end

function panelManager:Destroy()
    self._closing = true
    local panels = {}
    for _, panel in pairs(self._panels) do table.insert(panels, panel) end
    for _, panel in ipairs(panels) do pcall(function() panel:Reattach() end) end
    for group in pairs(self._groupBindings) do self:UnbindGroup(group) end
    table.clear(self._panels)
    table.clear(self._groupPanels)
end

function panelManager:DockPanel(panelOrId: any, targetEdge: string, sizePx: number?): boolean
    if not VALID_EDGES[targetEdge] then
        return false
    end
    local panel = if typeof(panelOrId) == "string" then self._panels[panelOrId] else panelOrId
    if typeof(panel) ~= "table" or self._panels[panel.Id] ~= panel or not panel._frame or not panel:IsDetached() then
        return false
    end
    local win = self._window
    if sizePx ~= nil and (typeof(sizePx) ~= "number" or not (math.abs(sizePx) < math.huge)) then return false end
    panel._cancelSnap()
    local clampedSize = math.clamp(sizePx or 280, 160, 640)
    panel._setEdge(targetEdge)
    panel._dockSize = clampedSize
    panel._reflow()
    if win._configManager and win._configManager.SetDockPreference then
        win._configManager:SetDockPreference(panel.Id, targetEdge, clampedSize)
    end
    return true
end

return panelManager
