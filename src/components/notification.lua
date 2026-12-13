--!strict
-- src/components/notification.lua
-- Scaled V18 toast stack supporting { Title, Content/Message, Duration, Icon, Actions }

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local security = require(utility.security)
local lifecycle = require(utility.lifecycle)
local icons = require(utility.icons)
local style = require(utility.style)

local notification = {}
notification.__index = notification

export type NotifyInput = {
    Title: string?, title: string?, Content: string?, content: string?,
    Message: string?, message: string?, Duration: number?, duration: number?,
    Icon: (string | number)?, icon: (string | number)?, Variant: string?,
    Persistent: boolean?, ShowClose: boolean?, Animated: boolean?,
    Progress: number?, Value: number?, Max: number?, ProgressBar: boolean?, Actions: { any }?,
} | string

export type NotificationStack = {
    Notify: (self: NotificationStack, props: NotifyInput) -> any,
    Destroy: (self: NotificationStack) -> (),
}

function notification.new(parentGui: Instance, themeBinder: any, animatedFn: (() -> boolean)?): NotificationStack
    local secCtx = security.getContextFor(parentGui, nil)
    local holder = instance.create("Frame", {
        Name = if secCtx and secCtx.randomizeNames then security.randomName(12) else "NotificationHolder",
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.fromOffset(320, 340), BackgroundTransparency = 1, ZIndex = 100, Parent = parentGui,
    })
    instance.list(holder, { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 6) })
    local self = setmetatable({
        _holder = holder, _themeBinder = themeBinder, _animatedFn = animatedFn,
        _scope = lifecycle.new(secCtx), _destroyed = false, _toasts = {} :: { Frame }, _queue = {},
    }, notification)
    return (self :: any) :: NotificationStack
end

function notification:Notify(props: NotifyInput)
    if self._destroyed or props == nil then return end
    if #self._toasts >= 4 then
        local queue = self._queue
        local ticket: any = { props = props }
        table.insert(queue, ticket)
        local function dismiss()
            local index = table.find(queue, ticket)
            if index then table.remove(queue, index) elseif ticket.handle then ticket.handle.Dismiss() end
        end
        function ticket.IsActive() return not self._destroyed and (table.find(queue, ticket) ~= nil or (ticket.handle ~= nil and ticket.handle.IsActive())) end
        function ticket.SetProgress(first, second)
            local value = second or first
            ticket.value = value
            if ticket.handle then ticket.handle.SetProgress(value) end
        end
        ticket.Dismiss, ticket.Complete = dismiss, dismiss
        return ticket
    end
    local isTbl = typeof(props) == "table"
    local p: any = if isTbl then props else {}
    local rawMsg = if isTbl then (p.Content or p.content or p.Message or p.message or "") else tostring(props)
    local rawHeading = if isTbl then (p.Title or p.title) else nil
    local msg = runtime.escapeRichText(tostring(rawMsg))
    local heading = if rawHeading ~= nil then runtime.escapeRichText(tostring(rawHeading)) else nil
    local variant = if isTbl then string.lower(tostring(p.Variant or "")) else ""
    local persistent = isTbl and p.Persistent == true
    local ttl = if persistent then nil elseif isTbl and (p.Duration or p.duration) then math.max(0.5, tonumber(p.Duration or p.duration) or 3.5) else 3.5
    local variantIcons = { success = "circle-check", warning = "triangle-alert", error = "circle-x", progress = "loader-circle", action = "download", grouped = "package", paragraph = "file-text" }
    local iconInput = if isTbl and (p.Icon or p.icon) then (p.Icon or p.icon) else (variantIcons[variant] or "check")
    local actions: { any } = if isTbl and typeof(p.Actions) == "table" then p.Actions else {}
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local animated = (not isTbl or p.Animated ~= false) and (if self._animatedFn then self._animatedFn() else true)
    local hasProgress = isTbl and (p.ProgressBar == true or variant == "progress")
    local leadW = if isCustomIcon then 32 else 27
    local plainText = (if rawHeading ~= nil then (tostring(rawHeading) .. "\n") else "") .. tostring(rawMsg)
    local textBounds = runtime.getTextSize(plainText, style.Text.NotificationTitle, Enum.Font.Gotham, Vector2.new(320 - 24 - leadW - 22, 1000))
    local slotH = math.max(if heading then 60 else 44, math.ceil(textBounds.Y) + 22) + (if #actions > 0 then 30 else 0) + (if hasProgress then 6 else 0)
    local slot = instance.create("Frame", { Name = "ToastSlot", Size = UDim2.new(1, 0, 0, slotH), BackgroundTransparency = 1, ZIndex = 50, Parent = self._holder })
    local toast = instance.create("Frame", {
        Name = "Toast", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, if animated then 6 else 0),
        BackgroundColor3 = self._themeBinder:get("pop"), BackgroundTransparency = if animated then 1 else style.Alpha.Overlay,
        ClipsDescendants = true, BorderSizePixel = 0, ZIndex = 51, Parent = slot,
    })
    instance.shadow(toast, 24, style.Alpha.Shadow, slot)
    instance.corner(toast, style.Radii.Overlay)
    instance.padding(toast, 10, 12, 10, 12)
    self._themeBinder:bind(toast, "BackgroundColor3", "pop")
    local iconSize = if isCustomIcon then 22 else 17
    local leadIcon = icons.create(iconInput, { Name = "LeadIcon", Role = "notification", Size = UDim2.fromOffset(iconSize, iconSize), Position = UDim2.new(0, 0, 0.5, -math.floor(iconSize / 2)), ImageTransparency = if animated then 1 else 0, ZIndex = 52, Parent = toast })
    if leadIcon and not isCustomIcon then self._themeBinder:bind(leadIcon, "ImageColor3", "accent") end
    local textLeft = if leadIcon then (iconSize + 10) else 0
    local text = instance.create("TextLabel", {
        Name = "Message", Text = (if heading then "<b>" .. heading .. "</b>\n" else "") .. msg, RichText = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = self._themeBinder:get("text"), TextTransparency = if animated then 1 else 0,
        TextWrapped = true, Font = Enum.Font.Gotham, TextSize = style.Text.NotificationTitle, LineHeight = 1.2, BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0), Size = UDim2.new(1, -(textLeft + 22), 1, if #actions > 0 then -30 else 0), ZIndex = 52, Parent = toast,
    })
    self._themeBinder:bind(text, "TextColor3", "text")
    local close = instance.create("TextButton", { Name = "Close", Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -20, 0, 6), Visible = not isTbl or p.ShowClose ~= false, ZIndex = 52, Parent = toast })
    local closeIcon = icons.create("x", { Name = "CloseIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14), ImageTransparency = if animated then 1 else 0, ZIndex = 52, Parent = close })
    if closeIcon then self._themeBinder:bind(closeIcon, "ImageColor3", "muted") end
    local actionButtons: { TextButton } = {}
    if #actions > 0 then
        local actionBar = instance.create("Frame", { Name = "Actions", BackgroundTransparency = 1, Position = UDim2.new(0, textLeft, 1, -28), Size = UDim2.new(1, -(textLeft + 22), 0, 24), ZIndex = 53, Parent = toast })
        instance.list(actionBar, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Left, Padding = UDim.new(0, 6) })
        for i, action in ipairs(actions) do
            local title = tostring(action.Title or action.Text or action.Label or ("Action " .. i))
            local button = instance.create("TextButton", { Name = "Action" .. i, Text = title, AutoButtonColor = false, BackgroundColor3 = self._themeBinder:get("accent"), TextColor3 = self._themeBinder:get("text"), Font = Enum.Font.GothamMedium, TextSize = style.Text.ComponentValue, Size = UDim2.fromOffset(math.max(54, #title * 7 + 20), 22), ZIndex = 54, Parent = actionBar })
            instance.corner(button, style.Radii.Control)
            self._themeBinder:bind(button, "BackgroundColor3", "accent")
            self._themeBinder:bind(button, "TextColor3", "text")
            table.insert(actionButtons, button)
        end
    end
    local progressFill: Frame? = nil
    if hasProgress then
        local progressTrack = instance.create("Frame", { Name = "ProgressBar", BackgroundColor3 = self._themeBinder:get("rail"), BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 2), ZIndex = 54, Parent = toast })
        progressFill = instance.create("Frame", { Name = "Progress", BackgroundColor3 = self._themeBinder:get("accent"), BorderSizePixel = 0, Size = UDim2.new(math.clamp(tonumber(p.Progress or p.Value) or 0, 0, tonumber(p.Max) or 1) / math.max(1, tonumber(p.Max) or 1), 0, 1, 0), ZIndex = 55, Parent = progressTrack })
        self._themeBinder:bind(progressTrack, "BackgroundColor3", "rail")
        self._themeBinder:bind(progressFill, "BackgroundColor3", "accent")
    end
    if animated then
        local enterInfo = TweenInfo.new(style.Timing.Overlay, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(toast, enterInfo, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = style.Alpha.Overlay }, true)
        runtime.tween(text, enterInfo, { TextTransparency = 0 }, true)
        if leadIcon then runtime.tween(leadIcon, enterInfo, { ImageTransparency = 0 }, true) end
        if closeIcon then runtime.tween(closeIcon, enterInfo, { ImageTransparency = 0 }, true) end
    end
    table.insert(self._toasts, slot)
    local stopTimer
    local dismissed = false
    local function dismiss()
        if dismissed or not slot.Parent then return end
        dismissed = true
        if stopTimer then stopTimer() end
        local idx = table.find(self._toasts, slot); if idx then table.remove(self._toasts, idx) end
        if self._animatedFn and self._animatedFn() then
            local exitInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            runtime.tween(toast, exitInfo, { Position = UDim2.fromOffset(0, 5), BackgroundTransparency = 1 }, true)
            runtime.tween(text, exitInfo, { TextTransparency = 1 }, true)
            if leadIcon then runtime.tween(leadIcon, exitInfo, { ImageTransparency = 1 }, true) end
            if closeIcon then runtime.tween(closeIcon, exitInfo, { ImageTransparency = 1 }, true) end
            self._scope:delay(0.15, function() if slot.Parent then slot:Destroy() end end)
        else slot:Destroy() end
        local nextTicket = table.remove(self._queue, 1)
        if nextTicket and not self._destroyed then
            nextTicket.handle = self:Notify(nextTicket.props)
            if nextTicket.value then nextTicket.handle.SetProgress(nextTicket.value) end
        end
    end
    close.MouseButton1Click:Connect(dismiss)
    for i, button in ipairs(actionButtons) do
        local action = actions[i]
        button.MouseButton1Click:Connect(function()
            if dismissed or self._destroyed then return end
            if typeof(action.OnClick) == "function" then pcall(action.OnClick) elseif typeof(action.Callback) == "function" then pcall(action.Callback) end
            if action.DismissOnClick ~= false then dismiss() end
        end)
    end
    if ttl then stopTimer = self._scope:delay(ttl, dismiss) end
    return {
        Dismiss = dismiss,
        IsActive = function() return not self._destroyed and not dismissed end,
        SetProgress = function(first: any, second: number?)
            local value = second or first
            if progressFill then progressFill.Size = UDim2.new(math.clamp(value, 0, 1), 0, 1, 0) end
        end,
        Complete = dismiss,
    }
end

function notification:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    if self._scope then self._scope:clean() end
    if self._holder then
        runtime.cancelTweensRecursive(self._holder)
        if self._holder.Parent then pcall(function() self._holder:Destroy() end) end
    end
    table.clear(self._queue)
    table.clear(self._toasts)
end

return notification
