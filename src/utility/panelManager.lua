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

function panelManager.new(window: any)
    local self = setmetatable({
        _window = window,
        _panels = {} :: { [string]: any },
        _groupPanels = {} :: { [any]: any },
        _derivedCount = 0,
    }, panelManager)
    return self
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
        return self._panels[panelId]
    end

    local viewFrame = group._panel or group._frame or group._container
    local origParent = if viewFrame then viewFrame.Parent else nil
    local origOrder = if viewFrame then viewFrame.LayoutOrder else 0

    local hostLayer = win._overlayRoot or win._mainFrame
    local tb = win._themeBinder
    local sz = o.Size or Vector2.new(380, 280)
    local pos = o.Position or Vector2.new(40, 40)

    local floatWin = instance.create("Frame", {
        Name = "DetachedPanel_" .. panelId,
        Size = UDim2.fromOffset(math.clamp(sz.X, 180, 640), math.clamp(sz.Y, 140, 560)),
        Position = UDim2.fromOffset(pos.X, pos.Y),
        BorderSizePixel = 0,
        ZIndex = 400,
        Parent = hostLayer,
    }) :: Frame
    instance.corner(floatWin, 8)
    instance.stroke(floatWin, nil, 1, 0)
    if tb then
        tb:bind(floatWin, "BackgroundColor3", "panel")
        local st = floatWin:FindFirstChildOfClass("UIStroke")
        if st then tb:bind(st, "Color", "border") end
    end

    local header = instance.create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 30),
        BorderSizePixel = 0,
        Parent = floatWin,
    }) :: Frame
    if tb then tb:bind(header, "BackgroundColor3", "sidebar") end

    local titleLbl = instance.create("TextLabel", {
        Name = "Title",
        Size = UDim2.new(1, -70, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1,
        Text = o.Title or group._title or "Panel",
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = header,
    }) :: TextLabel
    if tb then tb:bind(titleLbl, "TextColor3", "text") end

    local body = instance.create("ScrollingFrame", {
        Name = "Body",
        Size = UDim2.new(1, -12, 1, -38),
        Position = UDim2.fromOffset(6, 34),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = floatWin,
    }) :: Frame

    if viewFrame then
        viewFrame.Parent = body
    end

    local floatPosition = Vector2.new(pos.X, pos.Y)
    local floatSize = Vector2.new(math.clamp(sz.X, 380, 640), math.clamp(sz.Y, 280, 560))
    local stopDrag = drag.makeDraggable(header, floatWin, {
        scaleFn = function() return win._scale or 1 end,
        onEnd = function()
            floatPosition = Vector2.new(floatWin.Position.X.Offset, floatWin.Position.Y.Offset)
            floatSize = Vector2.new(floatWin.Size.X.Offset, floatWin.Size.Y.Offset)
        end,
    })

    local detached = true
    local edge = "Float"
    local panelObj: { [string]: any } = {
        Id = panelId,
        IsExplicitId = isExplicit,
    }

    function panelObj:IsDetached(): boolean
        return detached
    end

    function panelObj:SetPosition(p: Vector2)
        floatWin.Position = UDim2.fromOffset(p.X, p.Y)
        floatPosition = p
    end

    function panelObj:SetSize(s: Vector2)
        floatSize = Vector2.new(math.clamp(s.X, 380, 640), math.clamp(s.Y, 280, 560))
        floatWin.Size = UDim2.fromOffset(floatSize.X, floatSize.Y)
    end

    function panelObj:Reattach()
        if not detached then return end
        detached = false
        if stopDrag then pcall(stopDrag) end
        if viewFrame and origParent then
            viewFrame.Parent = origParent
            viewFrame.LayoutOrder = origOrder
        end
        pcall(function() floatWin:Destroy() end)
        mgr._panels[panelId] = nil
        mgr._groupPanels[group] = nil
    end

    function panelObj:Dock(targetEdge: string, sizePx: number?): boolean
        return win:DockPanel(panelObj, targetEdge, sizePx)
    end

    function panelObj:Undock()
        edge = "Float"
        local restorePosition = self._floatPosition or floatPosition
        local restoreSize = self._floatSize or floatSize
        floatWin.Position = UDim2.fromOffset(restorePosition.X, restorePosition.Y)
        floatWin.Size = UDim2.fromOffset(restoreSize.X, restoreSize.Y)
    end

    function panelObj:Destroy()
        self:Reattach()
    end

    panelObj._frame = floatWin
    panelObj._getEdge = function() return edge end
    panelObj._setEdge = function(e: string) edge = e end
    self._panels[panelId] = panelObj
    self._groupPanels[group] = panelObj
    local savedDock = win._docks and win._docks[panelId]
    if savedDock then
        self:DockPanel(panelObj, savedDock.edge, savedDock.size)
    end
    return panelObj
end

function panelManager:SetVisible(visible: boolean)
    for _, panel in pairs(self._panels) do
        if panel._frame then panel._frame.Visible = visible end
    end
end

function panelManager:Destroy()
    local panels = {}
    for _, panel in pairs(self._panels) do table.insert(panels, panel) end
    for _, panel in ipairs(panels) do pcall(function() panel:Reattach() end) end
    table.clear(self._panels)
    table.clear(self._groupPanels)
end

function panelManager:DockPanel(panelOrId: any, targetEdge: string, sizePx: number?): boolean
    if not VALID_EDGES[targetEdge] then
        return false
    end
    local panel = if typeof(panelOrId) == "string" then self._panels[panelOrId] else panelOrId
    if not panel or not panel._frame or not panel:IsDetached() then
        return false
    end
    local win = self._window
    local host = win._overlayRoot or win._mainFrame
    local scale = math.max(0.5, win._scale or 1)
    local vp = runtime.getViewportSize()
    local hostW = if host and host.AbsoluteSize.X > 0 then host.AbsoluteSize.X / scale else vp.X / scale
    local hostH = if host and host.AbsoluteSize.Y > 0 then host.AbsoluteSize.Y / scale else vp.Y / scale
    local clampedSize = math.clamp(sizePx or 280, 160, 640)

    local f = panel._frame :: Frame
    if panel._getEdge() == "Float" then
        panel._floatPosition = Vector2.new(f.Position.X.Offset, f.Position.Y.Offset)
        panel._floatSize = Vector2.new(f.Size.X.Offset, f.Size.Y.Offset)
    end
    local finalEdge = targetEdge
    if (finalEdge == "Left" or finalEdge == "Right") and hostW < clampedSize + 180 then
        finalEdge = "Float"
    elseif (finalEdge == "Top" or finalEdge == "Bottom") and hostH < clampedSize + 140 then
        finalEdge = "Float"
    end

    if finalEdge == "Left" then
        f.Position = UDim2.fromOffset(0, 0)
        f.Size = UDim2.new(0, clampedSize, 1, 0)
    elseif finalEdge == "Right" then
        f.Position = UDim2.new(1, -clampedSize, 0, 0)
        f.Size = UDim2.new(0, clampedSize, 1, 0)
    elseif finalEdge == "Top" then
        f.Position = UDim2.fromOffset(0, 0)
        f.Size = UDim2.new(1, 0, 0, clampedSize)
    elseif finalEdge == "Bottom" then
        f.Position = UDim2.new(0, 0, 1, -clampedSize)
        f.Size = UDim2.new(1, 0, 0, clampedSize)
    else
        f.Position = UDim2.fromOffset(panel._floatPosition and panel._floatPosition.X or f.Position.X.Offset, panel._floatPosition and panel._floatPosition.Y or f.Position.Y.Offset)
        f.Size = UDim2.fromOffset(panel._floatSize and panel._floatSize.X or 380, panel._floatSize and panel._floatSize.Y or 280)
    end

    panel._setEdge(finalEdge)
    if panel.IsExplicitId and win._configManager and win._configManager.SetDockPreference then
        win._configManager:SetDockPreference(panel.Id, finalEdge, clampedSize)
    end
    return true
end

return panelManager
