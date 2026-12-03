--!strict
-- src/components/segmented.lua
-- V18 inline Segmented pill switcher (sliding active pill) & Nested inline sub-tabs

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local segmented = {}
segmented.__index = segmented

function segmented.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Segmented")
    local options: { string } = props.Options or props.options or { "Option A", "Option B" }
    local defaultVal = props.Default or props.default or options[1]
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "select",
        default = defaultVal,
        options = options,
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
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 0, 0.5, -8),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 23 else 0

    local count = math.max(1, #options)
    local segW = math.clamp(count * 64, 118, 224)

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Segment",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + segW + 10), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local track = instance.create("Frame", {
        Name = "SegmentTrack",
        Size = UDim2.fromOffset(segW, 26),
        Position = UDim2.new(1, -segW, 0.5, -13),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        Parent = row,
    }) :: Frame
    instance.corner(track, style.Radii.Control)
    local trkStroke = instance.stroke(track, tb:get("border"), 1, style.Alpha.Border)
    instance.padding(track, 2, 2, 2, 2)
    tb:bind(track, "BackgroundColor3", "input")
    tb:bind(trkStroke, "Color", "border")

    local pill = instance.create("Frame", {
        Name = "ActivePill",
        Size = UDim2.new(1 / count, 0, 1, 0),
        Position = UDim2.fromScale(0, 0),
        BackgroundColor3 = tb:get("selected"),
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = track,
    }) :: Frame
    instance.corner(pill, 4)
    tb:bind(pill, "BackgroundColor3", "selected")

    local btnRow = instance.create("Frame", {
        Name = "ButtonRow",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = track,
    })

    local optionBtns: { TextButton } = {}
    for i, opt in ipairs(options) do
        local btn = instance.create("TextButton", {
            Name = "Opt_" .. opt,
            Text = opt,
            Font = Enum.Font.GothamMedium,
            TextSize = window:_fontSize(-2),
            TextColor3 = tb:get("muted"),
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1 / count, 1),
            Position = UDim2.fromScale((i - 1) / count, 0),
            ZIndex = 4,
            Parent = btnRow,
        }) :: TextButton
        optionBtns[i] = btn
        btn.MouseButton1Click:Connect(function()
            registry:set(flag, opt)
        end)
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, segmented)

    local function updateVisual(val: string, animate: boolean?)
        local anim = if animate ~= nil then (animate and window._animations) else false
        local idx = table.find(options, val) or 1
        local targetPos = UDim2.fromScale((idx - 1) / count, 0)
        runtime.tween(pill, runtime.Presets.Spring, { Position = targetPos }, anim)

        for i, btn in ipairs(optionBtns) do
            local isActive = (i == idx)
            btn.Font = if isActive then Enum.Font.GothamBold else Enum.Font.GothamMedium
            runtime.tween(btn, runtime.Presets.Fast, {
                TextColor3 = if isActive then tb:get("text") else tb:get("muted"),
            }, anim)
        end
    end

instance.own(row, registry:on(flag, function(val, old, meta)
        updateVisual(val, not (meta and meta.silentCallback))
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

instance.own(row, tb:onChange(function()
        updateVisual(registry:get(flag), false)
    end))

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    updateVisual(registry:get(flag), false)
    return self
end

function segmented:Set(val: string) self._window._registry:set(self._flag, val) end
function segmented:Get(): string return self._window._registry:get(self._flag) end

-- Inline Nested Sub-Tabs card container (e.g. [General | Advanced])
function segmented.newNested(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local tabsList: { string } = props.Tabs or props.tabs or { "General", "Advanced" }
    local count = math.max(1, #tabsList)

    local holder = instance.create("Frame", {
        Name = (props.Title or "Nested") .. "_Nested",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = parentGroup._container,
    }) :: Frame
    instance.list(holder, { Padding = UDim.new(0, 6) })

    local bar = instance.create("Frame", {
        Name = "NestedBar",
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        LayoutOrder = 1,
        Parent = holder,
    }) :: Frame
    instance.corner(bar, style.Radii.Control)
    instance.padding(bar, 3, 3, 3, 3)
    local barStroke = instance.stroke(bar, tb:get("border"), 1, style.Alpha.Border)
    tb:bind(bar, "BackgroundColor3", "input")
    tb:bind(barStroke, "Color", "border")

    local pill = instance.create("Frame", {
        Name = "ActivePill",
        Size = UDim2.new(1 / count, 0, 1, 0),
        Position = UDim2.fromScale(0, 0),
        BackgroundColor3 = tb:get("selected"),
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = bar,
    }) :: Frame
    instance.corner(pill, 4)
    tb:bind(pill, "BackgroundColor3", "selected")

    local btnLayer = instance.create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = bar,
    })

    local pages: { [string]: Frame } = {}
    local btns: { [string]: TextButton } = {}
    local activeName = tabsList[1]

    local function selectSubTab(name: string, animate: boolean)
        activeName = name
        local idx = table.find(tabsList, name) or 1
        runtime.tween(pill, runtime.Presets.Spring, { Position = UDim2.fromScale((idx - 1) / count, 0) }, animate and window._animations)
        for _, tName in ipairs(tabsList) do
            local isSel = (tName == name)
            if pages[tName] then pages[tName].Visible = isSel end
            local b = btns[tName]
            if b then
                b.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                runtime.tween(b, runtime.Presets.Fast, {
                    TextColor3 = if isSel then tb:get("text") else tb:get("muted"),
                }, animate and window._animations)
            end
        end
    end

    for i, tName in ipairs(tabsList) do
        local btn = instance.create("TextButton", {
            Name = "NestedTab_" .. tName,
            Text = tName,
            Font = Enum.Font.GothamMedium,
            TextSize = window:_fontSize(-1),
            TextColor3 = tb:get("muted"),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1 / count, 1),
            Position = UDim2.fromScale((i - 1) / count, 0),
            ZIndex = 4,
            Parent = btnLayer,
        }) :: TextButton
        btns[tName] = btn

        local subPage = instance.create("Frame", {
            Name = "NestedPage_" .. tName,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Visible = (i == 1),
            LayoutOrder = 2,
            Parent = holder,
        }) :: Frame
        instance.list(subPage, { Padding = UDim.new(0, 6) })
        pages[tName] = subPage

        btn.MouseButton1Click:Connect(function()
            selectSubTab(tName, true)
        end)
    end

instance.own(holder, tb:onChange(function()
        selectSubTab(activeName, false)
    end))

    selectSubTab(activeName, false)

    local nestedObj: any = {
        _holder = holder,
        _pages = pages,
        _parentGroup = parentGroup,
        _tab = parentGroup._tab,
        _window = window,
    }

    function nestedObj:GetTab(name: string)
        local page = pages[name] or pages[tabsList[1]]
        local proxy = setmetatable({
            _container = page,
            _tab = parentGroup._tab,
            _window = window,
            _title = parentGroup._title,
        }, { __index = parentGroup })
        return proxy
    end

    return nestedObj
end

return segmented
