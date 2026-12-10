--!strict
-- src/components/notification.lua
-- Scaled V18 toast stack supporting { Title, Content/Message, Duration, Icon (Lucide or rbxassetid) }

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
    Title: string?,
    title: string?,
    Content: string?,
    content: string?,
    Message: string?,
    message: string?,
    Duration: number?,
    duration: number?,
    Icon: (string | number)?,
    icon: (string | number)?,
} | string

export type NotificationStack = {
    Notify: (self: NotificationStack, props: NotifyInput) -> (),
    Destroy: (self: NotificationStack) -> (),
}

function notification.new(parentGui: Instance, themeBinder: any, animatedFn: (() -> boolean)?): NotificationStack
    local secCtx = security.getContextFor(parentGui, nil)
    local holder = instance.create("Frame", {
        Name = if secCtx and secCtx.randomizeNames then security.randomName(12) else "NotificationHolder",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.fromOffset(320, 340),
        BackgroundTransparency = 1,
        ZIndex = 100,
        Parent = parentGui,
    })

    instance.list(holder, {
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 6),
    })

    local self = setmetatable({
        _holder = holder,
        _themeBinder = themeBinder,
        _animatedFn = animatedFn,
        _scope = lifecycle.new(secCtx),
        _destroyed = false,
        _toasts = {} :: { Frame },
    }, notification)

    return (self :: any) :: NotificationStack
end

function notification:Notify(props: NotifyInput)
    if self._destroyed or props == nil then return end
    local isTbl = typeof(props) == "table"
    local p: any = if isTbl then props else {}
    local rawMsg = if isTbl then (p.Content or p.content or p.Message or p.message or "") else tostring(props)
    local rawHeading = if isTbl then (p.Title or p.title) else nil
    local msg = runtime.escapeRichText(tostring(rawMsg))
    local heading = if rawHeading ~= nil then runtime.escapeRichText(tostring(rawHeading)) else nil
    local actions = if isTbl then (p.Actions or p.actions) else nil
    local hasActions = typeof(actions) == "table" and #actions > 0
    local ttl = if isTbl and (p.Duration or p.duration) then math.max(0.5, tonumber(p.Duration or p.duration) or (if hasActions then 6 else 3.5)) else (if hasActions then 6 else 3.5)
    local iconInput = if isTbl and (p.Icon or p.icon) then (p.Icon or p.icon) else "check"
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local animated = if self._animatedFn then self._animatedFn() else true

    local leadW = if isCustomIcon then 32 else 27
    local plainText = (if rawHeading ~= nil then (tostring(rawHeading) .. "\n") else "") .. tostring(rawMsg)
    local textBounds = runtime.getTextSize(plainText, 13, Enum.Font.Gotham, Vector2.new(320 - 24 - leadW - 22, 1000))
    local slotH = math.max(if heading then 60 else 44, math.ceil(textBounds.Y) + 22)

    local slot = instance.create("Frame", {
        Name = "ToastSlot",
        Size = UDim2.new(1, 0, 0, slotH),
        BackgroundTransparency = 1,
        ZIndex = 50,
        Parent = self._holder,
    })

    local toast = instance.create("Frame", {
        Name = "Toast",
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromOffset(0, if animated then 6 else 0),
        BackgroundColor3 = self._themeBinder:get("pop"),
        BackgroundTransparency = if animated then 1 else style.Alpha.Overlay,
        ClipsDescendants = true,
        BorderSizePixel = 0,
        ZIndex = 51,
        Parent = slot,
    })
    instance.shadow(toast, 24, style.Alpha.Shadow, slot)
    instance.corner(toast, style.Radii.Overlay)
    instance.padding(toast, 10, 12, 10, 12)
    self._themeBinder:bind(toast, "BackgroundColor3", "pop")

    local iconSize = if isCustomIcon then 22 else 17
    local leadIcon = icons.create(iconInput, {
        Name = "LeadIcon",
        Size = UDim2.fromOffset(iconSize, iconSize),
        Position = UDim2.new(0, 0, 0.5, -math.floor(iconSize / 2)),
        ImageTransparency = if animated then 1 else 0,
        ZIndex = 52,
        Parent = toast,
    })
    if leadIcon and not isCustomIcon then
        self._themeBinder:bind(leadIcon, "ImageColor3", "accent")
    end

    local textLeft = if leadIcon then (iconSize + 10) else 0
    local text = instance.create("TextLabel", {
        Name = "Message",
        Text = (if heading then "<b>" .. heading .. "</b>\n" else "") .. msg,
        RichText = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = self._themeBinder:get("text"),
        TextTransparency = if animated then 1 else 0,
        TextWrapped = true,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        LineHeight = 1.2,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 22), 1, 0),
        ZIndex = 52,
        Parent = toast,
    })
    self._themeBinder:bind(text, "TextColor3", "text")

    local close = instance.create("TextButton", {
        Name = "Close",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(1, -20, 0.5, -10),
        ZIndex = 52,
        Parent = toast,
    })
    local closeIcon = icons.create("x", {
        Name = "CloseIcon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        ImageTransparency = if animated then 1 else 0,
        ZIndex = 52,
        Parent = close,
    })
    if closeIcon then
        self._themeBinder:bind(closeIcon, "ImageColor3", "muted")
    end

    if animated then
        local enterInfo = TweenInfo.new(style.Timing.Overlay, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(toast, enterInfo, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = style.Alpha.Overlay }, true)
        runtime.tween(text, enterInfo, { TextTransparency = 0 }, true)
        if leadIcon then runtime.tween(leadIcon, enterInfo, { ImageTransparency = 0 }, true) end
        if closeIcon then runtime.tween(closeIcon, enterInfo, { ImageTransparency = 0 }, true) end
    end

    table.insert(self._toasts, slot)
    while #self._toasts > 4 do
        local old = table.remove(self._toasts, 1)
        if old then old:Destroy() end
    end

    local dismissed = false
    local settled = false
    local function dismiss()
        if dismissed or not slot.Parent then return end
        dismissed = true
        settled = true
        local idx = table.find(self._toasts, slot)
        if idx then table.remove(self._toasts, idx) end

        if self._animatedFn and self._animatedFn() then
            local exitInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            runtime.tween(toast, exitInfo, { Position = UDim2.fromOffset(0, 5), BackgroundTransparency = 1 }, true)
            runtime.tween(text, exitInfo, { TextTransparency = 1 }, true)
            if leadIcon then runtime.tween(leadIcon, exitInfo, { ImageTransparency = 1 }, true) end
            if closeIcon then runtime.tween(closeIcon, exitInfo, { ImageTransparency = 1 }, true) end
            self._scope:delay(0.15, function()
                if slot.Parent then slot:Destroy() end
            end)
        else
            slot:Destroy()
        end
    end

    close.MouseButton1Click:Connect(dismiss)
    self._scope:delay(ttl, dismiss)
end

function notification:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    if self._scope then
        self._scope:clean()
    end
    if self._holder then
        runtime.cancelTweensRecursive(self._holder)
        if self._holder.Parent then
            pcall(function() self._holder:Destroy() end)
        end
    end
    table.clear(self._toasts)
end

return notification
