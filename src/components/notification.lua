--!strict
-- src/components/notification.lua
-- Bottom-right toast notification manager

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)

local notification = {}
notification.__index = notification

export type NotificationStack = {
    Notify: (self: NotificationStack, props: { title: string?, message: string, duration: number? } | string) -> (),
    Destroy: (self: NotificationStack) -> (),
}

function notification.new(parentGui: Instance, themeBinder: any): NotificationStack
    local holder = instance.create("Frame", {
        Name = "NotificationHolder",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -12, 1, -14),
        Size = UDim2.fromOffset(260, 400),
        BackgroundTransparency = 1,
        ZIndex = 50,
        Parent = parentGui,
    })

    local listLayout = instance.list(holder, {
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 6),
    })

    local self = setmetatable({
        _holder = holder,
        _themeBinder = themeBinder,
        _toasts = {} :: { Instance },
    }, notification)

    return (self :: any) :: NotificationStack
end

function notification:Notify(props: { title: string?, message: string, duration: number?, icon: (string | number)? } | string)
    local msg = if typeof(props) == "table" then props.message else props
    local ttl = if typeof(props) == "table" and props.duration then props.duration else 3.2
    local heading = if typeof(props) == "table" and props.title then props.title else nil
    local iconName = if typeof(props) == "table" and props.icon then props.icon else "check"

    local toast = instance.create("Frame", {
        Name = "Toast",
        Size = UDim2.new(1, 0, 0, if heading then 48 else 34),
        BackgroundColor3 = Color3.fromRGB(48, 48, 48),
        BorderSizePixel = 0,
        ZIndex = 51,
        Parent = self._holder,
    })
    instance.corner(toast, 4)
    instance.stroke(toast, Color3.fromRGB(60, 60, 60), 1)
    instance.padding(toast, 6, 8, 6, 8)
    self._themeBinder:bind(toast, "BackgroundColor3", "pop")

    local leadIcon = icons.create(iconName, {
        Name = "LeadIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 0, 0.5, -7),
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
        TextColor3 = Color3.fromRGB(221, 221, 221),
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if leadIcon then 20 else 0, 0),
        Size = UDim2.new(1, if leadIcon then -40 else -20, 1, 0),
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
        ZIndex = 52,
        Parent = close,
    })
    if closeIcon then
        self._themeBinder:bind(closeIcon, "ImageColor3", "muted")
    end

    table.insert(self._toasts, toast)
    while #self._toasts > 4 do
        local old = table.remove(self._toasts, 1)
        if old then old:Destroy() end
    end

    local dismissed = false
    local function dismiss()
        if dismissed then return end
        dismissed = true
        toast:Destroy()
        local idx = table.find(self._toasts, toast)
        if idx then table.remove(self._toasts, idx) end
    end

    close.MouseButton1Click:Connect(dismiss)
    task.delay(ttl, dismiss)
end

function notification:Destroy()
    self._holder:Destroy()
    table.clear(self._toasts)
end

return notification
