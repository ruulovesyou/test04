--!strict
-- src/components/feedback/tooltip.lua
-- SubUI V19 centralized Tooltip manager (light-gray 85% surface, 10x5 triangle pointer, 500ms click/focus/longpress, instant switch, 440ms Expo Out scale+fade)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local security = require(utility.security)
local lifecycle = require(utility.lifecycle)
local positionEngine = require(utility.positionEngine)
local motionEngine = require(utility.motionEngine)
local cs = require(utility.componentStyle)

local tooltip = {}
tooltip.__index = tooltip

local function resolveLightTooltipColors(tb: any): (Color3, Color3)
    local isLight = cs.isLightTheme(tb)
    if isLight then
        return Color3.fromRGB(28, 28, 32), Color3.fromRGB(245, 245, 247)
    end
    local accent = tb:get("accent")
    local surface = accent:Lerp(Color3.fromRGB(232, 232, 232), 0.55)
    local ink = tb:get("ink")
    local darkText = if ink then ink:Lerp(Color3.fromRGB(20, 20, 20), 0.5) else Color3.fromRGB(24, 24, 24)
    return surface, darkText
end

function tooltip.new(window: any)
    local tb = window._themeBinder
    local root = window._overlayRoot or window._mainFrame
    local resolved = cs.resolve(window, "tooltip", nil)
    local bgCol, txtCol = resolveLightTooltipColors(tb)
    local bgTrans = if resolved.opacity == "opaque" then 0 elseif resolved.opacity == "subtle" then 0.25 else 0.15

    local secCtx = window._security or security.getContextFor(root, nil)
    local frame = instance.create("Frame", {
        Name = if secCtx and secCtx.randomizeNames then security.randomName(12) else "SharedTooltip",
        Size = UDim2.fromOffset(0, 24),
        AutomaticSize = Enum.AutomaticSize.None,
        ClipsDescendants = false,
        BackgroundColor3 = bgCol,
        BackgroundTransparency = bgTrans,
        BorderSizePixel = 0,
        Active = false,
        Visible = false,
        ZIndex = 95,
        Parent = root,
    }) :: Frame
    pcall(function() (frame :: any).Interactable = false end)
    instance.corner(frame, cs.resolveRadius(resolved.radius, 6))
    instance.padding(frame, 4, 6, 4, 6)

    -- Subtle shadow layer (borderless, asset-free)
    local subtleShadow = instance.create("Frame", {
        Name = "TooltipDropShadow",
        Size = UDim2.new(1, 4, 1, 4),
        Position = UDim2.fromOffset(-2, 2),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.82,
        BorderSizePixel = 0,
        Active = false,
        ZIndex = 94,
        Parent = frame,
    }) :: Frame
    pcall(function() (subtleShadow :: any).Interactable = false end)
    instance.corner(subtleShadow, 7)

    local tipScale = instance.create("UIScale", {
        Name = "TooltipScale",
        Scale = 1,
        Parent = frame,
    }) :: UIScale

    -- 10x5 triangular pointer (asset-free rotated diamond clipped inside 10x5 frame)
    local arrowWrap = instance.create("Frame", {
        Name = "ArrowWrap",
        Size = UDim2.fromOffset(10, 5),
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, -9),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Active = false,
        ZIndex = 96,
        Parent = frame,
    }) :: Frame
    local arrowDiamond = instance.create("Frame", {
        Name = "ArrowDiamond",
        Size = UDim2.fromOffset(7, 7),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 1, 0),
        Rotation = 45,
        BackgroundColor3 = bgCol,
        BackgroundTransparency = bgTrans,
        BorderSizePixel = 0,
        Active = false,
        ZIndex = 96,
        Parent = arrowWrap,
    }) :: Frame

    local label = instance.create("TextLabel", {
        Name = "TipText",
        Text = "",
        Font = cs.resolveFont(resolved.weight),
        TextSize = cs.resolveTextSize(resolved.fontSize, 11),
        LineHeight = 1.5,
        TextColor3 = txtCol,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.None,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Active = false,
        ZIndex = 96,
        Parent = frame,
    }) :: TextLabel

    local self = setmetatable({
        _window = window,
        _frame = frame,
        _shadow = subtleShadow,
        _scale = tipScale,
        _arrowWrap = arrowWrap,
        _arrowDiamond = arrowDiamond,
        _label = label,
        _style = resolved,
        _bgTrans = bgTrans,
        _token = 0,
        _destroyed = false,
        _scope = lifecycle.new(secCtx),
        _activeTarget = nil :: GuiObject?,
        _globalConns = {} :: { RBXScriptConnection },
    }, tooltip)

    local function syncTheme()
        local sCol, tCol = resolveLightTooltipColors(tb)
        frame.BackgroundColor3 = sCol
        arrowDiamond.BackgroundColor3 = sCol
        label.TextColor3 = tCol
    end
    instance.own(frame, tb:onChange(syncTheme))

    -- Dismiss on Escape or outside interaction (non-consuming, zero hide delay)
    local uis = runtime.UserInputService
    if uis then
        table.insert(self._globalConns, uis.InputBegan:Connect(function(inp)
            if not self._frame.Visible and not self._pendingTarget then return end
            if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.Escape then
                self:Hide(true)
            elseif inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                local target = self._pendingTarget or self._activeTarget
                if target and target.Parent and inp.Position then
                    local p, s = target.AbsolutePosition, target.AbsoluteSize
                    local inside = s.X > 0 and inp.Position.X >= p.X and inp.Position.X <= p.X + s.X
                        and inp.Position.Y >= p.Y and inp.Position.Y <= p.Y + s.Y
                    if inside then
                        return
                    end
                end
                self:Hide(true)
            end
        end))
    end

    return self
end

local function isAncestryVisible(target: GuiObject): boolean
    local cur: Instance? = target
    while cur do
        if cur:IsA("GuiObject") and not cur.Visible then
            return false
        end
        cur = cur.Parent
    end
    return target.Parent ~= nil
end

function tooltip:Show(target: GuiObject, text: string, opts: { shortcut: string?, showDisabled: boolean?, style: { [string]: any }? }?)
    self:Hide(false)
    if not text or text == "" or not target or not target.Parent or not self._window._mainFrame.Visible then
        return
    end
    local resolved = if opts and opts.style then opts.style else self._style
    local allowDisabled = (opts and opts.showDisabled == true) or (resolved.showDisabled == "enabled")
    if allowDisabled then
        if not isAncestryVisible(target) or not self._window._popover:CanInteract(target) then
            return
        end
    else
        if not instance.isInteractive(target) or not self._window._popover:CanInteract(target) then
            return
        end
    end

    local root = self._window._overlayRoot or self._window._mainFrame
    local displayText = text
    if opts and typeof(opts.shortcut) == "string" and opts.shortcut ~= "" and resolved.shortcut ~= "none" then
        displayText = text .. "  (" .. opts.shortcut .. ")"
    end

    self._activeTarget = target
    self._label.Text = displayText
    local textSizePx = self._label.TextSize
    local bounds = runtime.getTextSize(displayText, textSizePx, self._label.Font, Vector2.new(256, 10000))
    local baseLine = math.max(12, textSizePx + 2)
    local estLines = math.max(1, math.ceil(bounds.Y / baseLine))
    local boxW = math.max(48, math.min(268, math.ceil(bounds.X) + 14))
    local boxH = math.max(22, math.ceil(estLines * textSizePx * 1.5) + 8)
    local gap = if resolved.offset == "none" then 0 elseif resolved.offset == "wide" then 10 else 6
    local showArrow = (resolved.arrow ~= "none" and resolved.arrow ~= false)

    local function place()
        local s = math.max(0.5, self._window._scale or 1)
        local x, y, w, h, side, arrowRelX = positionEngine.computeAnchored(root, target, boxW, boxH, s, gap, "below")
        self._frame.Position = UDim2.fromOffset(x, y)
        self._frame.Size = UDim2.fromOffset(w, h)
        self._arrowWrap.Visible = showArrow
        if showArrow then
            if side == "above" then
                self._arrowWrap.AnchorPoint = Vector2.new(0.5, 0)
                self._arrowWrap.Position = UDim2.new(0, arrowRelX, 1, 4)
                self._arrowDiamond.Position = UDim2.new(0.5, 0, 0, 0)
            else
                self._arrowWrap.AnchorPoint = Vector2.new(0.5, 1)
                self._arrowWrap.Position = UDim2.new(0, arrowRelX, 0, -4)
                self._arrowDiamond.Position = UDim2.new(0.5, 0, 1, 0)
            end
        end
    end

    place()
    self._cleanupAnchor = positionEngine.bindAnchorLifecycle(target, place, function() self:Hide(false) end, root, self._window._uiScale, self._window._mainFrame)

    self._token += 1
    local myToken = self._token
    local dur = runtime.Presets.Tooltip.Time
    local easeName, easeDir = cs.resolveEasing(resolved)
    runtime.cancelTweens(self._frame, { Position = true })
    if self._window._animations ~= false then
        local rest = self._frame.Position
        self._frame.Position = rest + UDim2.fromOffset(0, 4)
        runtime.tween(self._frame, runtime.Presets.Tooltip, {Position = rest}, true)
    end
    motionEngine.openScaleFade(
        self._frame,
        self._scale,
        self._bgTrans,
        self._window._animations ~= false,
        myToken,
        function() return self._token end,
        dur,
        (Enum.EasingStyle :: any)[easeName] or Enum.EasingStyle.Exponential,
        (Enum.EasingDirection :: any)[easeDir] or Enum.EasingDirection.Out
    )
end

function tooltip:_cancelPending()
    self._pendingTarget = nil
    if self._cancelShow then self._cancelShow(); self._cancelShow = nil end
    if self._moveConn then self._moveConn:Disconnect(); self._moveConn = nil end
end

function tooltip:Hide(animated: boolean?)
    self:_cancelPending()
    self._token += 1
    local myToken = self._token
    self._activeTarget = nil
    if self._cleanupAnchor then
        self._cleanupAnchor()
        self._cleanupAnchor = nil
    end

    if animated == true and self._frame.Visible and self._window._animations ~= false then
        local dur = runtime.Presets.Tooltip.Time
        local easeName, easeDir = cs.resolveEasing(self._style)
        motionEngine.closeScaleFade(
            self._frame,
            self._scale,
            true,
            function()
                if self._token == myToken then
                    self._frame.Visible = false
                    self._scale.Scale = 1
                end
            end,
            myToken,
            function() return self._token end,
            dur,
            (Enum.EasingStyle :: any)[easeName] or Enum.EasingStyle.Exponential,
            (Enum.EasingDirection :: any)[easeDir] or Enum.EasingDirection.Out
        )
    else
        motionEngine.cancel(self._frame)
        motionEngine.cancelFadeTree(self._frame)
        runtime.cancelTweens(self._frame)
        runtime.cancelTweens(self._scale)
        self._frame.Visible = false
        self._scale.Scale = 1
        self._frame.BackgroundTransparency = self._bgTrans
    end
end

function tooltip:Attach(target: GuiObject, text: string?, opts: { trigger: string?, shortcut: string?, delay: number?, showDisabled: boolean? }?)
    self._attached=self._attached or setmetatable({},{__mode="k"})
    local existing=self._attached[target]
    if existing then
        if self._activeTarget==target or self._pendingTarget==target then self:Hide(false) end
        existing.configure(text, opts)
        return
    end
    if not text or text == "" then return end
    local data={text=text}
    self._attached[target]=data
    local triggerMode = (opts and opts.trigger) or self._style.trigger or "click"
    local baseDelay = if opts and typeof(opts.delay) == "number" then opts.delay else 0.50

    local function scheduleShow(overrideDelay: number?, touch: InputObject?)
        self:_cancelPending()
        local isSwitching = self._frame.Visible and self._activeTarget ~= target
        local waitSec = if not touch and isSwitching and self._style.switchDelay == "instant" then 0 else (overrideDelay or baseDelay)
        self._token += 1
        local myToken = self._token
        if waitSec <= 0 then
            if target.Parent then
                if data.text and data.text~="" then self:Show(target, data.text, opts) end
            end
        else
            self._pendingTarget = target
            self._cancelShow = self._scope:delay(waitSec, function()
                if self._token ~= myToken or self._pendingTarget ~= target then return end
                self._cancelShow = nil
                self:_cancelPending()
                if not self._destroyed and self._token == myToken and target.Parent then
                    if data.text and data.text~="" then self:Show(target, data.text, opts) end
                end
            end)
        end
    end

    -- Click activation (default) + Touch long-press
    local touchInput
    instance.own(target, function()
        self._attached[target] = nil
        if self._pendingTarget == target then self:_cancelPending() end
    end)
    instance.own(target, target.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            if triggerMode == "click" or triggerMode == "both" then
                if self._frame.Visible and self._activeTarget == target then
                    self:Hide(true)
                else
                    scheduleShow(baseDelay)
                end
            else
                self:Hide(false)
            end
        elseif inp.UserInputType == Enum.UserInputType.Touch and self._style.touch == "longpress" then
            if typeof(inp.GetAttribute) == "function" and inp:GetAttribute("_sbuiTouchConsumed") then return end
            touchInput = inp
            scheduleShow(0.50, inp)
            local start = inp.Position
            local uis = runtime.UserInputService
            if start and uis then
                self._moveConn = uis.InputChanged:Connect(function(changed)
                    if changed == inp and (math.abs(changed.Position.X-start.X) > 8 or math.abs(changed.Position.Y-start.Y) > 8) then
                        self:_cancelPending()
                    end
                end)
            end
        end
    end))

    instance.own(target, target.InputEnded:Connect(function(inp)
        if inp == touchInput then
            touchInput = nil
            if self._pendingTarget == target then self:_cancelPending() end
        end
    end))

    local hoverBound = false
    data.configure = function(nextText, nextOptions)
        data.text, opts = nextText, nextOptions
        triggerMode = (opts and opts.trigger) or self._style.trigger or "click"
        baseDelay = if opts and typeof(opts.delay)=="number" then opts.delay else 0.50
        if not hoverBound and (triggerMode=="hover" or triggerMode=="both") then
            hoverBound = true
            instance.own(target, target.MouseEnter:Connect(function()
                if triggerMode=="hover" or triggerMode=="both" then scheduleShow(baseDelay) end
            end))
            instance.own(target, target.MouseLeave:Connect(function()
                if (triggerMode=="hover" or triggerMode=="both") and (self._pendingTarget==target or self._activeTarget==target) then self:Hide(true) end
            end))
        end
    end
    data.configure(text,opts)

    -- Keyboard focus trigger
    if self._style.focus == "enabled" then
        cs.attachFocusFeedback(target, function(isFocused)
            if isFocused then
                scheduleShow(baseDelay)
            elseif self._activeTarget == target then
                self:Hide(true)
            end
        end)
    end
end

-- Automatic full-text tooltip for truncated labels
function tooltip:AttachTruncated(labelObj: TextLabel)
    if self._style.truncated == "none" or self._style.truncated == false then
        return
    end
    instance.own(labelObj, labelObj.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            local fits = true
            pcall(function() fits = (labelObj :: any).TextFits ~= false end)
            if not fits and labelObj.Text ~= "" then
                self:Show(labelObj, labelObj.Text, { showDisabled = true })
            end
        end
    end))
end

function tooltip:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self:Hide(false)
    if self._scope then
        self._scope:clean()
    end
    for _, c in ipairs(self._globalConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(self._globalConns)
    if self._frame then
        runtime.cancelTweensRecursive(self._frame)
        if self._frame.Parent then
            pcall(function() self._frame:Destroy() end)
        end
    end
end

return tooltip
