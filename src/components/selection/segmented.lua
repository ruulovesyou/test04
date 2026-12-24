--!strict
-- src/components/selection/segmented.lua
-- V18 inline Segmented pill switcher (sliding active pill) & Nested inline sub-tabs

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)

local segmented = {}
segmented.__index = segmented

function segmented.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local tweenInfo = runtime.Presets.Component

    local flag = props.Flag or props.flag or (props.Name or props.name or "Segmented")
    local titleText = props.Title or props.title or props.Name or props.name or "Segment"
    local options: { string } = props.Options or props.options or { "Option A", "Option B" }
    local defaultVal = props.Default or props.default or options[1]
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)

    registry:register({
        persist = props.Persist ~= false and props.persist ~= false,
        flag = flag,
        type = "select",
        default = defaultVal,
        options = options,
    })

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local count = math.max(1, #options)
    local segW = math.clamp(count * 56, 96, 140)

    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        controlHeight = 26,
        controlMinWidth = math.min(segW, 72),
        controlMaxWidth = 140,
    })

    local track = instance.create("Frame", {
        Name = "SegmentTrack",
        Size = UDim2.new(1, 0, 0, 26),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        Parent = rowMeta.controlSlot,
    }) :: Frame
    instance.corner(track, style.Radii.Input)
    instance.padding(track, 3, 3, 3, 3)
    tb:bind(track, "BackgroundColor3", "input")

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

    local btnRow = instance.create("Frame", {
        Name = "ButtonRow",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = track,
    })

    local optionBtns: { TextButton } = {}
    local function buildOptions()
        for i, opt in ipairs(options) do
            local btn = instance.create("TextButton", {
                Name = "Opt_" .. opt,
                Text = opt,
                Font = Enum.Font.GothamMedium,
                TextSize = style.Text.ComponentName,
                TextColor3 = tb:get("muted"),
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1 / count, 1),
                Position = UDim2.fromScale((i - 1) / count, 0),
                ZIndex = 4,
                Parent = btnRow,
            }) :: TextButton
            optionBtns[i] = btn
            instance.connectClick(btn, function()
                if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
                registry:set(flag, opt)
            end)
        end
    end
    buildOptions()

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = rowMeta.row,
        _rowMeta = rowMeta,
        _options = options,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, segmented)

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
            componentSettings.open(window, rowMeta.gearBtn :: TextButton, flag, titleText, settingsSpec, rowMeta.setSettingsActive)
        end)
    end

    local function updateVisual(val: string, animate: boolean?)
        local anim = if animate ~= nil then (animate and window._animations) else false
        pill.Visible = table.find(options,val)~=nil
        local idx = table.find(options, val) or 1
        local targetPos = UDim2.fromScale((idx - 1) / count, 0)
        pill.BackgroundColor3 = cs.resolveColor(tb, nil, "selectionChip", 0.04)
        runtime.tween(pill, tweenInfo, { Position = targetPos }, anim)

        for i, btn in ipairs(optionBtns) do
            local isActive = pill.Visible and (i == idx)
            btn.Font = if isActive then Enum.Font.GothamMedium else Enum.Font.Gotham
            runtime.tween(btn, tweenInfo, {
                TextColor3 = if isActive then tb:get("text") else tb:get("muted"),
            }, anim)
        end
    end

    function self:_replaceOptions(list)
        for _,btn in pairs(optionBtns) do btn:Destroy() end
        table.clear(optionBtns)
        options=list
        self._options=options
        count=math.max(1,#options)
        pill.Size=UDim2.new(1/count,0,1,0)
        registry:getSpec(flag).options=options
        buildOptions()
        updateVisual(registry:get(flag),false)
    end
    instance.own(rowMeta.row, registry:on(flag, function(val, old, meta)
        updateVisual(val, not (meta and meta.silentCallback))
        if not (meta and meta.silentCallback) then
            pcall(self._callback, val, old)
        end
    end))

    instance.own(rowMeta.row, tb:onChange(function()
        updateVisual(registry:get(flag), false)
    end))

    updateVisual(registry:get(flag), false)
    return self
end

function segmented:Set(val: string, silent: boolean?) self._window:Set(self._flag, val, silent) end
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
    tb:bind(bar, "BackgroundColor3", "input")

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
            TextSize = style.Text.ComponentName,
            TextColor3 = tb:get("muted"),
            TextTruncate = Enum.TextTruncate.AtEnd,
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

        instance.connectClick(btn, function()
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

    local groups = {}
    nestedObj._groups=groups
    parentGroup._nestedGroups = parentGroup._nestedGroups or {}
    function nestedObj:SelectTab(name)
        assert(pages[name],"Unknown nested page: "..tostring(name))
        selectSubTab(name,true)
        return self:GetTab(name)
    end
    function nestedObj:GetTab(name: string)
        assert(not self._disposed,"Nested pages destroyed")
        if not pages[name] then name = tabsList[1] end
        if groups[name] then return groups[name] end
        local page = pages[name]
        local proxy = setmetatable({
            _container = page,
            _elements = {}, _nestedGroups = {},
            _tab = parentGroup._tab,
            _window = window,
            _title = parentGroup._title,
        }, getmetatable(parentGroup))
        groups[name] = proxy
        table.insert(parentGroup._nestedGroups, proxy)
        return proxy
    end
    function nestedObj:Destroy() holder:Destroy() end
    instance.own(holder, function()
        for _, child in pairs(groups) do
            local idx = table.find(parentGroup._nestedGroups, child)
            if idx then table.remove(parentGroup._nestedGroups, idx) end
        end
        table.clear(groups)
    end)
    return nestedObj
end

return segmented
