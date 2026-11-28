--!strict
-- src/components/notification.lua
-- Bottom-right toast stack with 150ms EaseOut slide-up & fade entrance matching HTML

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)

local notification = {}
notification.__index = notification

export type NotificationStack = {
    Notify: (self: NotificationStack, props: { title: string?, message: string, duration: number?, icon: (string | number)? } | string) -> (),
    Destroy: (self: NotificationStack) -> (),
}

function notification.new(parentGui: Instance, themeBinder: any, animatedFn: (() -> boolean)?): NotificationStack
    local holder = instance.create("Frame", {
        Name = "NotificationHolder",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -12, 1, -14),
        Size = UDim2.fromOffset(260, 260),
        BackgroundTransparency = 1,
        ZIndex = 50,
        Parent = parentGui,
    })

    instance.list(holder, {
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 5),
    })

    local self = setmetatable({
        _holder = holder,
        _themeBinder = themeBinder,
        _animatedFn = animatedFn,
        _toasts = {} :: { Frame },
    }, notification)

    return (self :: any) :: NotificationStack
end

function notification:Notify(props: { title: string?, message: string, duration: number?, icon: (string | number)? } | string)
    local msg = if typeof(props) == "table" then props.message else props
    local ttl = if typeof(props) == "table" and props.duration then props.duration else 3.2
    local heading = if typeof(props) == "table" and props.title then props.title else nil
    local iconName = if typeof(props) == "table" and props.icon then props.icon else "check"
    local animated = if self._animatedFn then self._animatedFn() else true

    local slot = instance.create("Frame", {
        Name = "ToastSlot",
        Size = UDim2.new(1, 0, 0, if heading then 48 else 34),
        BackgroundTransparency = 1,
        ZIndex = 50,
        Parent = self._holder,
    })

    local toast = instance.create("Frame", {
        Name = "Toast",
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromOffset(0, if animated then 6 else 0),
        BackgroundColor3 = self._themeBinder:get("pop"),
        BackgroundTransparency = if animated then 1 else 0,
        BorderSizePixel = 0,
        ZIndex = 51,
        Parent = slot,
    })
    instance.corner(toast, 4)
    local stroke = instance.stroke(toast, self._themeBinder:get("hover"), 1, if animated then 1 else 0.45)
    instance.padding(toast, 8, 10, 8, 10)
    self._themeBinder:bind(toast, "BackgroundColor3", "pop")
    self._themeBinder:bind(stroke, "Color", "hover")

    local leadIcon = icons.create(iconName, {
        Name = "LeadIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 0, 0.5, -7),
        ImageTransparency = if animated then 1 else 0,
        ZIndex = 52,
        Parent = toast,
    })
    if leadIcon then
        self._themeBinder:bind(leadIcon, "ImageColor3", "accent")
    end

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
        TextSize = 11,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if leadIcon then 22 else 0, 0),
        Size = UDim2.new(1, if leadIcon then -40 else -18, 1, 0),
        ZIndex = 52,
        Parent = toast,
    })
    self._themeBinder:bind(text, "TextColor3", "text")

    local close = instance.create("TextButton", {
        Name = "Close",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(1, -16, 0.5, -8),
        ZIndex = 52,
        Parent = toast,
    })
    local closeIcon = icons.create("x", {
        Name = "CloseIcon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12),
        ImageTransparency = if animated then 1 else 0,
        ZIndex = 52,
        Parent = close,
    })
    if closeIcon then
        self._themeBinder:bind(closeIcon, "ImageColor3", "muted")
    end

    if animated then
        local enterInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(toast, enterInfo, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0 }, true)
        runtime.tween(stroke, enterInfo, { Transparency = 0.45 }, true)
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
    local function dismiss()
        if dismissed then return end
        dismissed = true
        local idx = table.find(self._toasts, slot)
        if idx then table.remove(self._toasts, idx) end

        if self._animatedFn and self._animatedFn() then
            local exitInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            runtime.tween(toast, exitInfo, { Position = UDim2.fromOffset(0, 5), BackgroundTransparency = 1 }, true)
            runtime.tween(text, exitInfo, { TextTransparency = 1 }, true)
            if leadIcon then runtime.tween(leadIcon, exitInfo, { ImageTransparency = 1 }, true) end
            if closeIcon then runtime.tween(closeIcon, exitInfo, { ImageTransparency = 1 }, true) end
            task.delay(0.15, function()
                if slot.Parent then slot:Destroy() end
            end)
        else
            slot:Destroy()
        end
    end

    close.MouseButton1Click:Connect(dismiss)
    task.delay(ttl, dismiss)
end

function notification:Destroy()
    self._holder:Destroy()
    table.clear(self._toasts)
end

return notification
