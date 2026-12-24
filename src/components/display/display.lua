--!strict
-- src/components/display/display.lua
-- V18 live Progress bar (.progressbox) and live Status dot (.statusdot) controls

local utility = script.Parent.Parent.Parent.utility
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
    local rawSteps = tonumber(props.Steps or props.steps) or 0
    local totalSteps = if math.abs(rawSteps) < math.huge then math.max(0, math.floor(rawSteps)) else 0
    local steps = math.min(128, totalSteps)
    local rangeTbl = props.Range or props.range
    local min = if typeof(rangeTbl) == "table" and tonumber(rangeTbl[1]) then tonumber(rangeTbl[1]) :: number else (tonumber(props.Min or props.min) or 0)
    local max = if typeof(rangeTbl) == "table" and tonumber(rangeTbl[2]) then tonumber(rangeTbl[2]) :: number
        elseif tonumber(props.Max or props.max) then tonumber(props.Max or props.max) :: number
        elseif steps >= 2 then totalSteps
        else 100
    if min > max then min, max = max, min end
    local defaultVal = if props.Value ~= nil then props.Value elseif props.value ~= nil then props.value elseif props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else min
    local showReadout = (props.ShowReadout ~= false and props.showReadout ~= false)
    local customText: string? = props.Text or props.text
    local formatter: ((number, number, number) -> string)? = props.Format or props.format
    local indeterminate = props.Indeterminate == true or props.indeterminate == true
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "progress",
        default = defaultVal,
        min = min,
        max = max,
        persist = props.Persist == true,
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

    local leadIcon = icons._render("Standard", iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0, 1),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    if leadIcon then instance.setRole(row, "RowIcon", leadIcon) end
    local textLeft = if leadIcon then 22 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Progress",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.ComponentName,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 52), 0, 18),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")
    instance.setRole(row, "Label", label)

    local pctLabel = instance.create("TextLabel", {
        Name = "PctLabel",
        Text = "0%",
        TextColor3 = tb:get("muted"),
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.ComponentName,
        TextXAlignment = Enum.TextXAlignment.Right,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -64, 0, 0),
        Size = UDim2.fromOffset(64, 18),
        Visible = showReadout,
        Parent = row,
    })
    tb:bind(pctLabel, "TextColor3", "muted")

    local rail = instance.create("Frame", {
        Name = "ProgressRail",
        Position = UDim2.new(0, 0, 1, -6),
        Size = UDim2.new(1, 0, 0, 5),
        BackgroundColor3 = tb:get("rail"),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = row,
    })
    instance.corner(rail, 3)
    tb:bind(rail, "BackgroundColor3", "rail")

    local fill = instance.create("Frame", {
        Name = "ProgressFill",
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = tb:get("accent"),
        BorderSizePixel = 0,
        Visible = (steps < 2),
        Parent = rail,
    })
    instance.corner(fill, 3)
    tb:bind(fill, "BackgroundColor3", "accent")

    local stepBars: { Frame } = {}
    if steps >= 2 then
        rail.BackgroundTransparency = 1
        local gap = if steps > 32 then 0 else 3
        local layout = instance.list(rail, {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, gap),
        })
        for i = 1, steps do
            local seg = instance.create("Frame", {
                Name = "Step_" .. i,
                Size = UDim2.new(1 / steps, -gap, 1, 0),
                BackgroundColor3 = tb:get("rail"),
                BorderSizePixel = 0,
                LayoutOrder = i,
                Parent = rail,
            }) :: Frame
            instance.corner(seg, 3)
            stepBars[i] = seg
        end
        local function fitGaps()
            local width = rail.AbsoluteSize.X
            if width <= 0 then return end
            local nextGap = math.clamp(math.floor(width / steps) - 1, 0, 3)
            if nextGap == gap then return end
            gap = nextGap
            layout.Padding = UDim.new(0, gap)
            for _, bar in ipairs(stepBars) do bar.Size = UDim2.new(1 / steps, -gap, 1, 0) end
        end
        rail:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitGaps)
        fitGaps()
    end

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _min = min,
        _max = max,
        _steps = steps,
        _val = defaultVal,
        _fill = fill,
        _pctLabel = pctLabel,
        _customText = customText,
        _formatter = formatter,
        _indeterminate = indeterminate,
        _props = props,
        value = defaultVal,
        progress = 0,
    }, display)

    local visibilityConns = {}
    local function clearVisibility()
        for _, conn in ipairs(visibilityConns) do conn:Disconnect() end
        table.clear(visibilityConns)
    end
    local animRunning = false
    local syncQueued = false
    local function stopIndeterminate()
        animRunning = false
        runtime.cancelTweens(fill, { Position = true })
    end
    local function isEffectivelyVisible(): boolean
        if not row.Parent or window._destroyed or not row.Visible then return false end
        local rowPos, rowSize = row.AbsolutePosition, row.AbsoluteSize
        if rowSize.X <= 0 or rowSize.Y <= 0 then return false end
        local rowRight, rowBottom = rowPos.X + rowSize.X, rowPos.Y + rowSize.Y
        local ancestor: Instance? = row.Parent
        while ancestor do
            if ancestor:IsA("GuiObject") then
                if not ancestor.Visible then return false end
                if ancestor.ClipsDescendants then
                    local pos, size = ancestor.AbsolutePosition, ancestor.AbsoluteSize
                    if rowRight <= pos.X or rowPos.X >= pos.X + size.X or rowBottom <= pos.Y or rowPos.Y >= pos.Y + size.Y then
                        return false
                    end
                end
            elseif ancestor:IsA("LayerCollector") and not ancestor.Enabled then
                return false
            end
            ancestor = ancestor.Parent
        end
        return true
    end
    local function startIndeterminate()
        if not self._indeterminate or not isEffectivelyVisible() or not runtime.allowDecorative() then
            stopIndeterminate()
            return
        end
        fill.Visible = true
        fill.Size = UDim2.fromScale(0.35, 1)
        if not window._animations then
            if animRunning then stopIndeterminate() end
            fill.Position = UDim2.fromScale(0.325, 0)
            return
        end
        if animRunning then return end
        animRunning = true
        fill.Position = UDim2.fromScale(0, 0)
        runtime.tween(fill, runtime.makeTweenInfo(0.75, "Sine", "InOut", -1, true), { Position = UDim2.fromScale(0.65, 0) }, true)
    end
    local function scheduleSync()
        if syncQueued then return end
        syncQueued = true
        task.defer(function()
            syncQueued = false
            if row.Parent and not window._destroyed then
                startIndeterminate()
            end
        end)
    end
    local function watchProgress()
        clearVisibility()
        if not self._indeterminate or self._steps >= 2 or not row.Parent or window._destroyed then
            stopIndeterminate()
            return
        end
        local ancestor: Instance? = row
        while ancestor do
            if ancestor:IsA("GuiObject") then
                table.insert(visibilityConns, ancestor:GetPropertyChangedSignal("Visible"):Connect(scheduleSync))
                table.insert(visibilityConns, ancestor:GetPropertyChangedSignal("AbsolutePosition"):Connect(scheduleSync))
                table.insert(visibilityConns, ancestor:GetPropertyChangedSignal("AbsoluteSize"):Connect(scheduleSync))
                if ancestor:IsA("ScrollingFrame") then
                    table.insert(visibilityConns, ancestor:GetPropertyChangedSignal("CanvasPosition"):Connect(scheduleSync))
                end
            end
            ancestor = ancestor.Parent
        end
        table.insert(visibilityConns, row.AncestryChanged:Connect(watchProgress))
        table.insert(visibilityConns, window._motionSignal:Connect(scheduleSync))
        startIndeterminate()
    end
    instance.own(row, function()
        clearVisibility()
        stopIndeterminate()
    end)
    instance.own(row, runtime._observePerformance(function(degraded: boolean)
        if degraded then stopIndeterminate() else startIndeterminate() end
    end))

    local function formatReadout(val: number, pct: number): string
        if self._customText ~= nil then
            return tostring(self._customText)
        elseif typeof(self._formatter) == "function" then
            local ok, res = pcall(self._formatter, val, self._min, self._max)
            if ok and res ~= nil then return tostring(res) end
        elseif self._indeterminate then
            return ""
        elseif self._steps >= 2 then
            return tostring(math.round(val)) .. "/" .. tostring(totalSteps)
        end
        return tostring(math.round(pct * 100)) .. "%"
    end

    local lastCount
    local function renderProgress(val: number, animated: boolean?)
        local clamped = math.clamp(tonumber(val) or self._min, self._min, self._max)
        self._val = clamped
        self.value = clamped
        local pct = math.clamp((clamped - self._min) / math.max(1e-6, self._max - self._min), 0, 1)
        self.progress = pct
        pctLabel.Text = formatReadout(clamped, pct)

        local anim = animated ~= false and window._animations and instance.isInteractive(row) and runtime.allowDecorative()
        if self._steps >= 2 then
            stopIndeterminate()
            local activeCount = math.round(pct * self._steps)
            local lo = if lastCount then math.min(activeCount,lastCount) + 1 else 1
            local hi = if lastCount then math.max(activeCount,lastCount) else #stepBars
            lastCount = activeCount
            for i = lo, hi do
                local seg = stepBars[i]
                local col = if i <= activeCount then tb:get("accent") else tb:get("rail")
                runtime.tween(seg, runtime.Presets.Fast, { BackgroundColor3 = col }, anim)
            end
        elseif self._indeterminate then
            if #visibilityConns == 0 then watchProgress() end
        else
            clearVisibility()
            stopIndeterminate()
            fill.Visible = true
            fill.Position = UDim2.fromScale(0, 0)
            runtime.tween(fill, runtime.Presets.Fast, { Size = UDim2.fromScale(pct, 1) }, anim)
        end
    end

    function self:Set(val: number)
        local wasIndeterminate = self._indeterminate
        if props._api then
            props._api.props.Indeterminate = false
            props._api.view.Indeterminate = false
        end
        self._indeterminate = false
        local clamped = registry:set(self._flag, val)
        if wasIndeterminate then renderProgress(clamped, false) end
        self._val = clamped
        self.value = clamped
    end

    function self:Get(): number
        return registry:get(self._flag)
    end

    function self:SetRange(newMin: number, newMax: number)
        if newMin > newMax then newMin, newMax = newMax, newMin end
        self._min = newMin
        self._max = newMax
        local spec = registry:getSpec(self._flag)
        spec.min, spec.max = newMin, newMax
        local cur = math.clamp(tonumber(registry:get(self._flag)) or newMin, newMin, newMax)
        registry:set(self._flag, cur)
        renderProgress(cur, false)
    end

    function self:SetText(txt: string?)
        self._customText = txt
        lastCount = nil
        renderProgress(self._val, false)
    end

    function self:SetIndeterminate(state: boolean)
        self._indeterminate = (state == true)
        renderProgress(self._val, true)
    end

    instance.own(row, registry:on(flag, function(val)
        renderProgress(val, true)
    end))
    instance.own(row, tb:onChange(function()
        renderProgress(self._val, false)
    end))

    renderProgress(registry:get(flag), false)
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
    local defaultText = props.Default or props.default or props.Text or props.text or "Idle"
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "status",
        default = tostring(defaultText),
        persist = props.Persist == true,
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

    local leadIcon = icons._render("Standard", iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0.5, -7),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    if leadIcon then instance.setRole(row, "RowIcon", leadIcon) end
    local textLeft = if leadIcon then 22 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Status",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.ComponentName,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 110), 1, 0),
        Parent = row,
    })
    instance.setRole(row, "Label", label)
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
        TextSize = style.Text.ComponentName,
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
        local animate = window._animations and instance.isInteractive(row)
        runtime.tween(dot, runtime.Presets.Fast, { BackgroundColor3 = dotCol }, animate)
        runtime.tween(statusText, runtime.Presets.Fast, { TextColor3 = txtCol }, animate)
    end

    function self:Set(text: string, active: boolean?)
        local oldActive, oldText = lastActive, registry:get(self._flag)
        lastActive = active
        local str = registry:set(self._flag, tostring(text))
        if oldText == str and oldActive ~= active then applyStatusVisual(str, active) end
    end

    function self:Get(): string
        return registry:get(self._flag)
    end

    instance.own(row, registry:on(flag, function(val)
        applyStatusVisual(val, lastActive)
    end))

instance.own(row, tb:onChange(function()
        applyStatusVisual(registry:get(self._flag) or self._val, lastActive)
    end))

instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    applyStatusVisual(registry:get(flag), if props.Active ~= nil then props.Active else props.active)
    return self
end

function display.newStat(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local flag = props.Flag or props.flag or (props.Name or props.name or "Stat")
    local titleText = props.Title or props.title or props.Name or props.name or "Stat"
    local initialVal = if props.Value ~= nil then props.Value elseif props.value ~= nil then props.value elseif props.Default ~= nil then props.Default else 0
    local unitText = tostring(props.Unit or props.unit or "")
    local formatter: ((any) -> string)? = props.Format or props.format
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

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

    local leadIcon = icons._render("Standard", iconInput, {
        Name = "RowIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0.5, -7),
        Parent = row,
    })
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    if leadIcon then instance.setRole(row, "RowIcon", leadIcon) end
    local textLeft = if leadIcon then 22 else 0

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.ComponentName,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + 110), 1, 0),
        Parent = row,
    })
    instance.setRole(row, "Label", label)
    tb:bind(label, "TextColor3", "text")

    local valLabel = instance.create("TextLabel", {
        Name = "StatValue",
        Text = "",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.ComponentName,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -108, 0, 0),
        Size = UDim2.new(0, 108, 1, 0),
        Parent = row,
    })
    tb:bind(valLabel, "TextColor3", "text")

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _val = initialVal,
        _props = props,
        value = initialVal,
    }, display)

    local function formatStat(v: any, delta: string?): string
        local base: string
        if typeof(formatter) == "function" then
            local ok, res = pcall(formatter, v)
            base = if ok and res ~= nil then tostring(res) else tostring(v)
        elseif typeof(v) == "number" then
            base = tostring(v) .. unitText
        else
            base = tostring(v) .. unitText
        end
        if typeof(delta) == "string" and delta ~= "" then
            return base .. " (" .. delta .. ")"
        end
        return base
    end

    function self:Set(v: any, delta: string?)
        self._val = v
        self.value = v
        valLabel.Text = formatStat(v, delta)
    end

    function self:Get(): any
        return self._val
    end

    self:Set(initialVal, props.Delta or props.delta)
    instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end))

    return self
end

function display.newDivider(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local height = math.max(4, math.round(tonumber(props.Height or props.height) or 10))
    local showRule = props.Rule == true or props.rule == true

    local row = instance.create("Frame", {
        Name = "Divider_Row",
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame

    if showRule then
        local rule = instance.create("Frame", {
            Name = "Rule",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 8, 0.5, 0),
            Size = UDim2.new(1, -16, 0, 1),
            BackgroundColor3 = tb:get("border"),
            BackgroundTransparency = 0.65,
            BorderSizePixel = 0,
            Parent = row,
        })
        tb:bind(rule, "BackgroundColor3", "border")
    end

    return {
        _window = window,
        _row = row,
        _props = props,
    }
end

return display
