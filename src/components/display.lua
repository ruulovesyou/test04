--!strict
-- src/components/display.lua
-- V18 live Progress bar (.progressbox) and live Status dot (.statusdot) controls

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local display = {}
display.__index = display

function display.newProgress(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local flag = props.Flag or props.flag or (props.Name or props.name or "Progress")
    local min = props.Min or props.min or 0
    local max = props.Max or props.max or 100
    local defaultVal = props.Default or props.default or min
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "progress",
        default = defaultVal,
        min = min,
        max = max,
        persist = false,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.DisplayRowHeight)),
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, style.Radii.Control)
    instance.padding(row, 6, 8, 8, 8)
    instance.attachRowHover(row, tb, runtime, function() return window._animations end)

    local leadIcon = icons.create(iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0, 1),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 22 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Progress",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 52), 0, 18),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local pctLabel = instance.create("TextLabel", {
        Name = "PctLabel",
        Text = "0%",
        TextColor3 = tb:get("muted"),
        Font = Enum.Font.GothamBold,
        TextSize = window:_fontSize(-2),
        TextXAlignment = Enum.TextXAlignment.Right,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -50, 0, 0),
        Size = UDim2.fromOffset(50, 18),
        Parent = row,
    })
    tb:bind(pctLabel, "TextColor3", "muted")

    local rail = instance.create("Frame", {
        Name = "ProgressRail",
        Position = UDim2.new(0, 0, 1, -6),
        Size = UDim2.new(1, 0, 0, 5),
        BackgroundColor3 = tb:get("rail"),
        BorderSizePixel = 0,
        Parent = row,
    })
    instance.corner(rail, 3)
    tb:bind(rail, "BackgroundColor3", "rail")

    local fill = instance.create("Frame", {
        Name = "ProgressFill",
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        Parent = rail,
    })
    instance.corner(fill, 3)
    tb:bind(fill, "BackgroundColor3", "accent")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _min = min,
        _max = max,
        _val = defaultVal,
        _fill = fill,
        _pctLabel = pctLabel,
        _props = props,
    }, display)

    function self:Set(val: number)
        local clamped = registry:set(self._flag, val)
        self._val = clamped
    end

    function self:Get(): number
        return registry:get(self._flag)
    end

    instance.own(row, registry:on(flag, function(val)
        local clamped = math.clamp(tonumber(val) or self._min, self._min, self._max)
        self._val = clamped
        local pct = math.clamp((clamped - self._min) / math.max(1e-6, self._max - self._min), 0, 1)
        pctLabel.Text = tostring(math.round(pct * 100)) .. "%"
        runtime.tween(fill, runtime.Presets.Fast, { Size = UDim2.fromScale(pct, 1) }, window._animations)
    end))

    self:Set(defaultVal)
instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.DisplayRowHeight))
    end))

    return self
end

function display.newStatus(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local flag = props.Flag or props.flag or (props.Name or props.name or "Status")
    local defaultText = props.Default or props.default or "Idle"
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "status",
        default = tostring(defaultText),
        persist = false,
    })

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight)),
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, style.Radii.Control)
    instance.padding(row, 4, 8, 4, 8)
    instance.attachRowHover(row, tb, runtime, function() return window._animations end)

    local leadIcon = icons.create(iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0.5, -7),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 22 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Status",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 110), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local statusHolder = instance.create("Frame", {
        Name = "StatusRight",
        Size = UDim2.fromOffset(105, 22),
        Position = UDim2.new(1, -105, 0.5, -11),
        BackgroundTransparency = 1,
        Parent = row,
    })

    local dot = instance.create("Frame", {
        Name = "Dot",
        Size = UDim2.fromOffset(7, 7),
        Position = UDim2.new(1, -7, 0.5, -3),
        BackgroundColor3 = tb:get("muted"),
        BorderSizePixel = 0,
        Parent = statusHolder,
    })
    instance.corner(dot, 4)

    local statusText = instance.create("TextLabel", {
        Name = "StatusText",
        Text = tostring(defaultText),
        TextColor3 = tb:get("muted"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Right,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -14, 1, 0),
        Parent = statusHolder,
    })
    tb:bind(statusText, "TextColor3", "muted")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _val = tostring(defaultText),
        _props = props,
    }, display)

    local lastActive: boolean? = nil
    local function applyStatusVisual(textVal: any, active: boolean?)
        local str = tostring(textVal or "Idle")
        self._val = str
        statusText.Text = str
        if active ~= nil then
            lastActive = active
        end
        local isLive = if active ~= nil then active elseif lastActive ~= nil then lastActive else (str ~= "Idle" and str ~= "Off")
        local dotCol = if isLive then tb:get("accent") else tb:get("muted")
        local txtCol = if isLive then tb:get("text") else tb:get("muted")
        runtime.tween(dot, runtime.Presets.Fast, { BackgroundColor3 = dotCol }, window._animations)
        runtime.tween(statusText, runtime.Presets.Fast, { TextColor3 = txtCol }, window._animations)
    end

    function self:Set(text: string, active: boolean?)
        lastActive = active
        local str = tostring(registry:set(self._flag, tostring(text)))
        applyStatusVisual(str, active)
    end

    function self:Get(): string
        return registry:get(self._flag)
    end

    instance.own(row, registry:on(flag, function(val)
        applyStatusVisual(val, nil)
    end))

instance.own(row, tb:onChange(function()
        applyStatusVisual(registry:get(self._flag) or self._val, lastActive)
    end))

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    self:Set(tostring(defaultText))
    return self
end

return display
