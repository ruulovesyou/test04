--!strict
-- src/utility/focusNavigator.lua
-- Virtual keyboard + full gamepad navigation, focus ring, overlay trap, and CAS sinking

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")
local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")
local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local focusNavigator = {}
focusNavigator.__index = focusNavigator

local RING_STROKE_PX = 1.5
local THUMBSTICK_DEADZONE = 0.35

local nextId = 0
local function isTargetValid(target: any): boolean
    if not target then return false end
    local ok, valid = pcall(function()
        if (target :: any).Parent == nil then return false end
        if typeof((target :: any).IsA) == "function" and (target :: any):IsA("GuiObject") then
            return instance.isInteractive(target)
        end
        return true
    end)
    return ok and valid == true
end

function focusNavigator.new(window: any, scope: any, modality: any, themeBinder: any)
    nextId += 1
    local actionName = security.randomName(14)
    local self = setmetatable({
        _window = window,
        _scope = scope,
        _modality = modality,
        _themeBinder = themeBinder,
        _groups = {} :: { { scope: any, items: { GuiObject }, region: string } },
        _overlayStack = {} :: { { root: GuiObject, prevFocus: GuiObject?, onClose: (() -> ())? } },
        _current = nil :: GuiObject?,
        _ring = nil :: Frame?,
        _ringStroke = nil :: UIStroke?,
        _ringConns = {} :: { any },
        _ringVisible = false,
        _casBound = false,
        _gamepadSinkActive = false,
        _onSwitchTab = nil :: ((delta: number) -> ())?,
        _onToggleFavorite = nil :: ((target: GuiObject) -> ())?,
        _onOpenSearch = nil :: (() -> ())?,
    }, focusNavigator)

    -- Create one reusable focus ring in overlay layer if available
    local overlayHost = if window then (window._overlayRoot or window._overlayLayer or window._mainFrame) else nil
    if overlayHost then
        local ring = instance.create("Frame", {
            Name = "SubUIFocusRing",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 950,
            Parent = overlayHost,
        }) :: Frame
        pcall(function() (ring :: any).Interactable = false end)
        local stroke = instance.stroke(ring, Color3.fromRGB(212, 212, 212), RING_STROKE_PX, 0)
        if themeBinder and typeof(themeBinder.bind) == "function" then
            themeBinder:bind(stroke, "Color", "accent")
        end
        self._ring = ring
        self._ringStroke = stroke
        if scope and typeof(scope.track) == "function" then
            scope:track("instance", ring)
        end
    end

    if window and window._layoutSignal and typeof(window._layoutSignal.Connect) == "function" then
        local layoutConn = window._layoutSignal:Connect(function()
            if self._ringVisible then self:_syncRingBounds() end
        end)
        if scope and typeof(scope.add) == "function" then
            scope:add(layoutConn)
        end
    end
    local function syncGamepadSink()
        local isGamepad = modality and modality:Get() == "Gamepad"
        local isVisible = window and window._mainFrame and window._mainFrame.Visible ~= false
        local wantSink = isGamepad and isVisible
        if wantSink == self._casBound then
            return
        end
        local okCap = runtime.checkPresentationCapability("gamepadSink")
        if not okCap then
            self._gamepadSinkActive = false
            return
        end
        local cas = security.getService("ContextActionService")
        if not cas then
            self._gamepadSinkActive = false
            return
        end
        if wantSink then
            local okBind = pcall(function()
                (cas :: any):BindActionAtPriority(
                    actionName,
                    function(_name, state, inp)
                        if state == Enum.UserInputState.Begin and not runtime.focusedBox() and self:HandleInput(inp) then
                            return Enum.ContextActionResult.Sink
                        end
                        return Enum.ContextActionResult.Pass
                    end,
                    false,
                    (Enum.ContextActionPriority.High.Value :: number) + 50,
                    Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown,
                    Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
                    Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB,
                    Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY,
                    Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1
                )
            end)
            self._casBound = okBind
            self._gamepadSinkActive = okBind
        else
            pcall(function() (cas :: any):UnbindAction(actionName) end)
            self._casBound = false
            self._gamepadSinkActive = false
        end
    end

    if modality and typeof(modality.OnChanged) == "function" and scope then
        scope:add(modality:OnChanged(function(mode)
            if mode == "Gamepad" then
                self:SetRingVisible(true)
            elseif mode == "Touch" then
                self:SetRingVisible(false)
            end
            syncGamepadSink()
        end))
    end

    if window and window._mainFrame and scope and typeof(scope.add) == "function" then
        pcall(function()
            scope:add(window._mainFrame:GetPropertyChangedSignal("Visible"):Connect(syncGamepadSink))
        end)
    end

    if scope and typeof(scope.add) == "function" then
        scope:add(function()
            if self._casBound then
                pcall(function()
                    local cas = security.getService("ContextActionService")
                    if cas then cas:UnbindAction(actionName) end
                end)
                self._casBound = false
                self._gamepadSinkActive = false
            end
        end)
    end

    if scope and runtime.UserInputService then
        scope:add(runtime.UserInputService.InputChanged:Connect(function(input)
            if input.KeyCode ~= Enum.KeyCode.Thumbstick1 or not window._keyboardNavigation then return end
            local x, y = input.Position.X, input.Position.Y
            if math.max(math.abs(x), math.abs(y)) < THUMBSTICK_DEADZONE then self._stickHeld = false; return end
            if self._stickHeld or runtime.focusedBox() or window._capturingKey or not window._mainFrame.Visible then return end
            self._stickHeld = true
            if math.abs(x) > math.abs(y) then self:MoveSpatial(math.sign(x),0) else self:MoveSpatial(0,-math.sign(y)) end
        end))
        scope:add(function() self:SetFocus(nil) end)
    end
    syncGamepadSink()
    return self
end

function focusNavigator:IsGamepadSinkActive(): boolean
    return self._gamepadSinkActive
end

function focusNavigator:SetRingVisible(vis: boolean)
    self._ringVisible = vis == true
    if self._ring then
        self._ring.Visible = self._ringVisible and isTargetValid(self._current)
    end
end

function focusNavigator:_syncRingBounds()
    if not self._ring or not self._current or not isTargetValid(self._current) then
        if self._ring then self._ring.Visible = false end
        return
    end
    local target = self._current :: GuiObject
    local pos = target.AbsolutePosition
    local sz = target.AbsoluteSize
    local host = self._ring.Parent :: GuiObject?
    local hostPos = if host then host.AbsolutePosition else Vector2.zero
    local divScale = if self._window and (host == self._window._mainFrame or host == self._window._overlayRoot) then math.max(0.5, self._window._scale or 1) else 1
    self._ring.Position = UDim2.fromOffset((pos.X - hostPos.X) / divScale - 2, (pos.Y - hostPos.Y) / divScale - 2)
    self._ring.Size = UDim2.fromOffset(sz.X / divScale + 4, sz.Y / divScale + 4)
    self._ring.Visible = self._ringVisible
end

function focusNavigator:RegisterGroup(groupScope: any, focusables: { GuiObject }, region: string?)
    if not focusables or #focusables == 0 then return end
    local entry = { scope = groupScope, items = focusables, region = region or "content" }
    table.insert(self._groups, entry)
    if groupScope and typeof(groupScope.add) == "function" then
        groupScope:add(function()
            local idx = table.find(self._groups, entry)
            if idx then table.remove(self._groups, idx) end
            if self._current and table.find(focusables, self._current) then
                self:SetFocus(nil)
            end
        end)
    end
end

function focusNavigator:PushOverlay(root: GuiObject, onClose: (() -> ())?)
    table.insert(self._overlayStack, {
        root = root,
        prevFocus = self._current,
        onClose = onClose,
    })
end

function focusNavigator:PopOverlay()
    local top = table.remove(self._overlayStack)
    if top and top.prevFocus and isTargetValid(top.prevFocus) then
        self:SetFocus(top.prevFocus)
    else
        self:SetFocus(nil)
    end
end

function focusNavigator:GetFocused(): GuiObject?
    return self._current
end

function focusNavigator:SetFocus(target: GuiObject?)
    for _, c in ipairs(self._ringConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(self._ringConns)
    self._current = target
    if target and isTargetValid(target) then
        if typeof((target :: any).GetPropertyChangedSignal) == "function" then
            table.insert(self._ringConns, target:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
                self:_syncRingBounds()
            end))
            table.insert(self._ringConns, target:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                self:_syncRingBounds()
            end))
            table.insert(self._ringConns, target:GetPropertyChangedSignal("Visible"):Connect(function()
                if not target.Visible then self:SetFocus(nil) else self:_syncRingBounds() end
            end))
        end
        if typeof((target :: any).Destroying) ~= "nil" then
            table.insert(self._ringConns, target.Destroying:Connect(function()
                if self._current == target then self:SetFocus(nil) end
            end))
        end
    end
    self:_syncRingBounds()
end

function focusNavigator:SyncOverlays(pm)
    local roots = {}
    local function add(root, close)
        table.insert(roots, {root=root, close=close})
    end
    for _, entry in ipairs(pm._stack) do add(entry.panel, function() pm:CloseTop() end) end
    if pm._menu.Visible then add(pm._menu, function() pm:CloseContextMenu() end) end
    if pm._dialogMask.Visible then add(pm._dialogMask, function() pm:_closeDialog() end) end
    if pm._activeModal then add(pm._activeModal._mask, function() pm._activeModal:Close(true) end) end
    if #roots == 0 and #pm._closing > 0 then
        self:SetFocus(nil)
        return
    end
    local common = 0
    while roots[common+1] and self._overlayStack[common+1] and roots[common+1].root == self._overlayStack[common+1].root do
        common += 1
    end
    while #self._overlayStack > common do self:PopOverlay() end
    for i=common+1,#roots do
        self:PushOverlay(roots[i].root, roots[i].close)
        self:SetFocus(nil)
    end
end

function focusNavigator:GetCandidates(): { GuiObject }
    local out, seen = {}, {}
    local overlay = self._overlayStack[#self._overlayStack]
    local function add(item)
        if not seen[item] and isTargetValid(item) and (not overlay or item:IsDescendantOf(overlay.root)) then
            seen[item] = true
            table.insert(out, item)
        end
    end
    for _, grp in ipairs(self._groups) do
        if not (grp.scope and grp.scope:isDestroyed()) then
            for _, item in ipairs(grp.items) do add(item) end
        end
    end
    local function collect(root)
        for _, item in ipairs(root:GetDescendants()) do
            if instance.hasActivation(item) or item:IsA("TextBox") then add(item) end
        end
    end
    if overlay then
        collect(overlay.root)
    elseif self._window._keyboardNavigation then
        for _, entry in ipairs(self._window._controlEntries) do
            if isTargetValid(entry.row) then
                local elem = entry.elem
                if elem._focusables then
                    for _, item in ipairs(elem._focusables()) do add(item) end
                else
                    collect(entry.row)
                end
            end
        end
    end
    return out
end

function focusNavigator:MoveSpatial(dx, dy)
    local current = self._current
    local delta = dx + dy
    if not isTargetValid(current) then return self:Move(delta) end
    local function center(item)
        local pos, size = item.AbsolutePosition, item.AbsoluteSize
        return pos.X + size.X/2, pos.Y + size.Y/2
    end
    local x, y = center(current)
    local best, distance = nil, math.huge
    for _, item in ipairs(self:GetCandidates()) do
        local px, py = center(item)
        local forward = (px-x)*dx + (py-y)*dy
        local across = math.abs((px-x)*dy - (py-y)*dx)
        local score = forward + across*2
        if forward > 0 and score < distance then best, distance = item, score end
    end
    if not best then return self:Move(delta) end
    self:SetRingVisible(true)
    self:SetFocus(best)
    return best
end

function focusNavigator:Move(delta: number): GuiObject?
    local list = self:GetCandidates()
    if #list == 0 then
        self:SetFocus(nil)
        return nil
    end
    local idx = if self._current then table.find(list, self._current) else nil
    local nextIdx = if idx then ((idx - 1 + delta) % #list) + 1 else (if delta >= 0 then 1 else #list)
    local nextTarget = list[nextIdx]
    self:SetRingVisible(true)
    self:SetFocus(nextTarget)
    return nextTarget
end

function focusNavigator:HandleInput(inp: any): boolean
    if not inp or runtime.focusedBox() or self._window._capturingKey or not self._window._mainFrame.Visible then return false end
    local kc = inp.KeyCode
    local kcName = if kc then kc.Name else ""
    if #self._overlayStack > 0 and (kcName == "ButtonL1" or kcName == "ButtonR1" or kcName == "ButtonX" or kcName == "ButtonY") then return false end
    if kcName == "Tab" then
        local uis = runtime.UserInputService
        local shift = uis and (uis:IsKeyDown(Enum.KeyCode.LeftShift) or uis:IsKeyDown(Enum.KeyCode.RightShift))
        self:Move(if shift then -1 else 1)
        return true
    elseif kcName == "Down" or kcName == "DPadDown" then self:MoveSpatial(0,1); return true
    elseif kcName == "Up" or kcName == "DPadUp" then self:MoveSpatial(0,-1); return true
    elseif kcName == "Right" or kcName == "DPadRight" then self:MoveSpatial(1,0); return true
    elseif kcName == "Left" or kcName == "DPadLeft" then self:MoveSpatial(-1,0); return true
    elseif kcName == "Return" or kcName == "Space" or kcName == "ButtonA" then
        if self._current and isTargetValid(self._current) then
            for _, tab in ipairs(self._window._tabs) do
                if tab._navBtn == self._current then tab:Select(); return true end
            end
            local btn = self._current
            if btn:IsA("TextBox") then btn:CaptureFocus(); return true end
            return instance.activate(btn)
        end
    elseif kcName == "Escape" or kcName == "ButtonB" then
        local topOverlay = self._overlayStack[#self._overlayStack]
        if topOverlay and topOverlay.onClose then
            topOverlay.onClose()
            return true
        end
    elseif kcName == "ButtonL1" and self._onSwitchTab then
        self._onSwitchTab(-1)
        return true
    elseif kcName == "ButtonR1" and self._onSwitchTab then
        self._onSwitchTab(1)
        return true
    elseif kcName == "ButtonX" and self._onToggleFavorite and self._current then
        self._onToggleFavorite(self._current)
        return true
    elseif kcName == "ButtonY" and self._onOpenSearch then
        self._onOpenSearch()
        return true
    end
    return false
end

return focusNavigator
