--!strict
-- src/components/toggle.lua
-- Scaled V18 switch toggle (40px row, 38x20 pill, 16x16 knob, 120ms slide, optional Lucide/rbxassetid Icon)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local dropdown = require(script.Parent.dropdown)

local toggle = {}
toggle.__index = toggle

function toggle.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry

    local flag = props.Flag or props.flag or (props.Name or props.name or "Toggle")
    local defaultVal = if props.Default ~= nil then props.Default elseif props.default ~= nil then props.default else false
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    registry:register({
        flag = flag,
        type = "toggle",
        default = defaultVal,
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

    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = settingsSpec ~= nil and settingsSpec ~= false
    if hasSettings then
        local specTbl = if typeof(settingsSpec) == "table" then settingsSpec else {}
        local subItems: { any } = specTbl.Controls or {
            { type = "segmented", flag = flag .. "_mode", title = "Mode", default = "Standard", options = { "Standard", "Fast", "Safe" } },
            { type = "slider", flag = flag .. "_adj", title = "Adjustment", default = 50, min = 0, max = 100, step = 1, unit = "%" },
            { type = "checkbox", flag = flag .. "_extra", title = "Additional option", default = false },
        }
        for _, item in ipairs(subItems) do
            local subFlag = item.flag or (flag .. "_" .. tostring(item.title or "opt"))
            local kind = item.type or "toggle"
            if kind == "segmented" or kind == "dropdown" then
                local opts = item.options or { "Standard", "Fast" }
                registry:register({ flag = subFlag, type = "select", default = item.default or opts[1], options = opts, persist = item.persist })
            elseif kind == "slider" then
                registry:register({
                    flag = subFlag,
                    type = "range",
                    default = item.default or (item.min or 0),
                    min = item.min or 0,
                    max = item.max or 100,
                    step = item.step or 1,
                    unit = item.unit or "",
                    persist = item.persist,
                })
            else
                registry:register({ flag = subFlag, type = "check", default = item.default == true, persist = item.persist })
            end
        end
    end
    local hasStatusDot = props.StatusDot == true or props.statusDot == true

    local statusDot: Frame? = nil
    if hasStatusDot then
        statusDot = instance.create("Frame", {
            Name = "ActiveStatusDot",
            Size = UDim2.fromOffset(6, 6),
            Position = UDim2.new(0, textLeft, 0.5, -3),
            BackgroundColor3 = tb:get("statusActive"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = row,
        }) :: Frame
        instance.corner(statusDot :: Frame, 3)
        textLeft += 12
    end

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Toggle",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(-1), -- 13px
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + (if hasSettings then 82 else 48)), 1, 0),
        Parent = row,
    })
    tb:bind(label, "TextColor3", "text")

    local gearBtn: TextButton? = nil
    if hasSettings then
        gearBtn = instance.create("TextButton", {
            Name = "GearBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(style.Layout.GearHit, style.Layout.GearHit),
            Position = UDim2.new(1, -72, 0.5, -math.floor(style.Layout.GearHit / 2)),
            Parent = row,
        }) :: TextButton
        instance.corner(gearBtn :: TextButton, style.Radii.Control)
        local gIcon = icons.create("settings", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(14, 14),
            Parent = gearBtn,
        })
        if gIcon then
            tb:bind(gIcon, "ImageColor3", "muted")
        end
        instance.attachHover(gearBtn :: TextButton, tb, "transparent", "hover", nil, runtime, function()
            return window._animations
        end)
    end

    -- Padded 42x28 hitbox around 34x18 visual switch (keeps visual compact while meeting hit target floor)
    local switchHit = instance.create("TextButton", {
        Name = "SwitchHit",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(style.Layout.ToggleHitW, style.Layout.ToggleHitH),
        Position = UDim2.new(1, -40, 0.5, -math.floor(style.Layout.ToggleHitH / 2)),
        Parent = row,
    }) :: TextButton

    local switch = instance.create("Frame", {
        Name = "Switch",
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(34, 18),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BorderSizePixel = 0,
        Parent = switchHit,
    })
    instance.corner(switch, 9)
    local swStroke = instance.stroke(switch, tb:get("border"), 1, style.Alpha.Border)

    local knob = instance.create("Frame", {
        Name = "Knob",
        BackgroundColor3 = tb:get("muted"),
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.fromOffset(3, 3),
        BorderSizePixel = 0,
        Parent = switch,
    })
    instance.corner(knob, 6)

    local self = setmetatable({
        _window = window,
        _parentGroup = parentGroup,
        _flag = flag,
        _row = row,
        _switch = switchHit,
        _knob = knob,
        _statusDot = statusDot,
        _gearBtn = gearBtn,
        _settingsSpec = settingsSpec,
        _props = props,
        _callback = props.Callback or props.callback or function() end,
    }, toggle)

    if gearBtn then
        gearBtn.MouseButton1Click:Connect(function()
            self:_openSettings()
        end)
    end

    local function updateVisual(val: boolean, animate: boolean?)
        local anim = if animate ~= nil then (animate and window._animations) else false
        local targetX = if val then 19 else 3
        local targetBg = if val then tb:get("accent") else tb:get("input")
        local targetKnob = if val then tb:get("ink") else tb:get("muted")

        runtime.tween(knob, runtime.Presets.Toggle, {
            Position = UDim2.fromOffset(targetX, 3),
            BackgroundColor3 = targetKnob,
        }, anim)
        runtime.tween(switch, runtime.Presets.Toggle, {
            BackgroundColor3 = targetBg,
        }, anim)
        runtime.tween(swStroke, runtime.Presets.Toggle, {
            Color = tb:get("border"),
            Transparency = if val then 1 else style.Alpha.Border,
        }, anim)
        if statusDot then
            statusDot.BackgroundColor3 = tb:get("statusActive")
            runtime.tween(statusDot, runtime.Presets.Toggle, {
                BackgroundTransparency = if val then 0 else 1,
            }, anim)
            if parentGroup and parentGroup._tab and parentGroup._tab._category and parentGroup._tab._category._syncActiveDot then
                parentGroup._tab._category._syncActiveDot()
            end
        end
    end

    switchHit.MouseButton1Click:Connect(function()
        registry:set(flag, not registry:get(flag))
    end)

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

function toggle:_openSettings()
    if not self._settingsSpec then return end
    local window = self._window
    local tb = window._themeBinder
    local reg = window._registry
    local spec = if typeof(self._settingsSpec) == "table" then self._settingsSpec else {}
    local title = spec.Title or ((self._props.Title or self._flag) .. " settings")
    local items: { any } = spec.Controls or {
        { type = "segmented", flag = self._flag .. "_mode", title = "Mode", default = "Standard", options = { "Standard", "Fast", "Safe" } },
        { type = "slider", flag = self._flag .. "_adj", title = "Adjustment", default = 50, min = 0, max = 100, step = 1, unit = "%" },
        { type = "checkbox", flag = self._flag .. "_extra", title = "Additional option", default = false },
    }
    local anchor: GuiObject = self._gearBtn or self._row
    local baseH = 92 + (#items * 46)
    local popH = math.min(340, baseH)
    local dragConns: { RBXScriptConnection } = {}
    local resetVisuals: { () -> () } = {}
    local function cleanupDrags()
        for _, c in ipairs(dragConns) do c:Disconnect() end
        table.clear(dragConns)
    end

    window._popover:Open(title, anchor, "toggle_settings_" .. self._flag, 280, popH, function(body: ScrollingFrame)
        for idx, item in ipairs(items) do
            local subFlag = item.flag or (self._flag .. "_" .. tostring(item.title or "opt"))
            local kind = item.type or "toggle"
            if kind == "segmented" or kind == "dropdown" then
                local opts = item.options or { "Standard", "Fast" }
                reg:register({ flag = subFlag, type = "select", default = item.default or opts[1], options = opts, persist = item.persist })
                local r = instance.create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                    LayoutOrder = idx,
                    Parent = body,
                })
                instance.list(r, { Padding = UDim.new(0, 4) })

                local headRow = instance.create("Frame", {
                    Size = UDim2.new(1, 0, 0, 38),
                    BackgroundColor3 = tb:get("hover"),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = 1,
                    Parent = r,
                })
                instance.corner(headRow, style.Radii.Control)
                instance.padding(headRow, 0, 6, 0, 6)
                instance.attachRowHover(headRow, tb, runtime, function() return window._animations end)

                local l = instance.create("TextLabel", {
                    Text = item.title or "Mode",
                    Font = Enum.Font.GothamMedium,
                    TextSize = style.Text.Label,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(0.45, 0, 1, 0),
                    Parent = headRow,
                })
                tb:bind(l, "TextColor3", "text")

                local dropBtn = instance.create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundColor3 = tb:get("input"),
                    Size = UDim2.new(0.52, 0, 0, 28),
                    Position = UDim2.new(0.48, 0, 0.5, -14),
                    Parent = headRow,
                }) :: TextButton
                instance.corner(dropBtn, style.Radii.Input)
                instance.padding(dropBtn, 0, 22, 0, 9)
                instance.attachHover(dropBtn, tb, "input", "hover", nil, runtime, function() return window._animations end)

                local dropVal = instance.create("TextLabel", {
                    Text = tostring(reg:get(subFlag)),
                    Font = Enum.Font.GothamMedium,
                    TextSize = style.Text.Meta,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1),
                    Parent = dropBtn,
                })
                tb:bind(dropVal, "TextColor3", "text")

                local dChev = icons.create("chevron-down", {
                    Size = UDim2.fromOffset(13, 13),
                    Position = UDim2.new(1, 4, 0.5, -6),
                    Parent = dropBtn,
                })
                if dChev then tb:bind(dChev, "ImageColor3", "muted") end

                dropBtn.MouseButton1Click:Connect(function()
                    dropdown.openSingleMenu(
                        window,
                        dropBtn,
                        item.title or "Mode",
                        "toggle_nested_" .. subFlag,
                        opts,
                        function() return tostring(reg:get(subFlag)) end,
                        function(opt)
                            reg:set(subFlag, opt)
                            dropVal.Text = opt
                            if item.callback then pcall(item.callback, opt) end
                        end,
                        true
                    )
                end)
                table.insert(resetVisuals, function()
                    dropVal.Text = tostring(reg:get(subFlag))
                end)
            elseif kind == "slider" then
                local mn = tonumber(item.min) or 0
                local mx = tonumber(item.max) or 100
                if mn > mx then mn, mx = mx, mn end
                local st = tonumber(item.step) or 1
                if st <= 0 then st = 0 end
                local unit = item.unit or ""
                reg:register({ flag = subFlag, type = "range", default = item.default or mn, min = mn, max = mx, step = st, unit = unit, persist = item.persist })
                local r = instance.create("Frame", {
                    Size = UDim2.new(1, 0, 0, 48),
                    BackgroundColor3 = tb:get("hover"),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = idx,
                    Parent = body,
                })
                instance.corner(r, style.Radii.Control)
                instance.padding(r, 6, 6, 6, 6)
                instance.attachRowHover(r, tb, runtime, function() return window._animations end)

                local l = instance.create("TextLabel", {
                    Text = item.title or "Value",
                    Font = Enum.Font.GothamMedium,
                    TextSize = style.Text.Label,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(0.7, 0, 0, 18),
                    Parent = r,
                })
                tb:bind(l, "TextColor3", "text")

                local valLbl = instance.create("TextLabel", {
                    Text = tostring(reg:get(subFlag)) .. unit,
                    Font = Enum.Font.GothamBold,
                    TextSize = style.Text.Meta,
                    TextColor3 = tb:get("accent"),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0.7, 0, 0, 0),
                    Size = UDim2.new(0.3, 0, 0, 18),
                    Parent = r,
                })
                tb:bind(valLbl, "TextColor3", "accent")

                local track = instance.create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 0, 1, -18),
                    Size = UDim2.new(1, 0, 0, 18),
                    Parent = r,
                })
                local rail = instance.create("Frame", {
                    Position = UDim2.new(0, 4, 0.5, -3),
                    Size = UDim2.new(1, -8, 0, 6),
                    BackgroundColor3 = tb:get("overlayTrack"),
                    BorderSizePixel = 0,
                    Parent = track,
                })
                instance.corner(rail, 3)
                tb:bind(rail, "BackgroundColor3", "overlayTrack")

                local initPct = math.clamp((reg:get(subFlag) - mn) / math.max(1e-6, mx - mn), 0, 1)
                local fill = instance.create("Frame", {
                    BackgroundColor3 = tb:get("fill"),
                    Size = UDim2.fromScale(initPct, 1),
                    BorderSizePixel = 0,
                    Parent = rail,
                })
                instance.corner(fill, 3)
                tb:bind(fill, "BackgroundColor3", "fill")

                local thumb = instance.create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(initPct, 0.5),
                    Size = UDim2.fromOffset(8, 14),
                    BackgroundColor3 = tb:get("accent"),
                    BorderSizePixel = 0,
                    ZIndex = 3,
                    Parent = rail,
                })
                instance.corner(thumb, style.Radii.Thumb)
                tb:bind(thumb, "BackgroundColor3", "accent")

                local draggingSub = false
                local activeSubInput: InputObject? = nil
                local setSubFromX = runtime.frameThrottle(function(x: number)
                    if not draggingSub then return end
                    local pct = math.clamp((x - rail.AbsolutePosition.X) / math.max(1, rail.AbsoluteSize.X), 0, 1)
                    local v = if st and st > 0 then (mn + math.round((pct * (mx - mn)) / st) * st) else (mn + pct * (mx - mn))
                    v = math.clamp(v, mn, mx)
                    local p = math.clamp((v - mn) / math.max(1e-6, mx - mn), 0, 1)
                    reg:set(subFlag, v)
                    fill.Size = UDim2.fromScale(p, 1)
                    thumb.Position = UDim2.fromScale(p, 0.5)
                    valLbl.Text = tostring(v) .. unit
                    if item.callback then pcall(item.callback, v) end
                end)

                local function stopSubDrag()
                    if not draggingSub then return end
                    draggingSub = false
                    activeSubInput = nil
                    cleanupDrags()
                end

                track.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        stopSubDrag()
                        draggingSub = true
                        activeSubInput = inp
                        setSubFromX(inp.Position.X)
                        if runtime.UserInputService then
                            table.insert(dragConns, runtime.UserInputService.InputEnded:Connect(function(endInp)
                                if endInp == activeSubInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeSubInput and activeSubInput.UserInputType == Enum.UserInputType.MouseButton1) then
                                    stopSubDrag()
                                end
                            end))
                            table.insert(dragConns, runtime.UserInputService.InputChanged:Connect(function(chgInp)
                                if draggingSub and (chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeSubInput) then
                                    setSubFromX(chgInp.Position.X)
                                end
                            end))
                            if typeof((runtime.UserInputService :: any).WindowFocusReleased) ~= "nil" then
                                table.insert(dragConns, runtime.UserInputService.WindowFocusReleased:Connect(stopSubDrag))
                            end
                        end
                    end
                end)
                table.insert(resetVisuals, function()
                    local v = reg:get(subFlag)
                    local p = math.clamp((v - mn) / math.max(1e-6, mx - mn), 0, 1)
                    fill.Size = UDim2.fromScale(p, 1)
                    thumb.Position = UDim2.fromScale(p, 0.5)
                    valLbl.Text = tostring(v) .. unit
                end)
            else
                reg:register({ flag = subFlag, type = "check", default = item.default == true, persist = item.persist })
                local r = instance.create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    Size = UDim2.new(1, 0, 0, 38),
                    BackgroundColor3 = tb:get("hover"),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = idx,
                    Parent = body,
                })
                instance.corner(r, style.Radii.Control)
                instance.padding(r, 0, 6, 0, 6)
                instance.attachRowHover(r, tb, runtime, function() return window._animations end)

                local l = instance.create("TextLabel", {
                    Text = item.title or "Option",
                    Font = Enum.Font.GothamMedium,
                    TextSize = style.Text.Label,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -34, 1, 0),
                    Parent = r,
                })
                tb:bind(l, "TextColor3", "text")

                local chk = instance.create("Frame", {
                    Size = UDim2.fromOffset(18, 18),
                    Position = UDim2.new(1, -18, 0.5, -9),
                    BackgroundColor3 = if reg:get(subFlag) then tb:get("accent") else tb:get("input"),
                    BorderSizePixel = 0,
                    Parent = r,
                })
                instance.corner(chk, style.Radii.Control)
                local chkStroke = instance.stroke(chk, if reg:get(subFlag) then tb:get("accent") else tb:get("border"), 1, style.Alpha.Border)
                local chkIcon = icons.create("check", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(13, 13),
                    ImageColor3 = tb:get("ink"),
                    ImageTransparency = if reg:get(subFlag) then 0 else 1,
                    Parent = chk,
                })
                r.MouseButton1Click:Connect(function()
                    local nv = not reg:get(subFlag)
                    reg:set(subFlag, nv)
                    chk.BackgroundColor3 = if nv then tb:get("accent") else tb:get("input")
                    chkStroke.Color = if nv then tb:get("accent") else tb:get("border")
                    if chkIcon then chkIcon.ImageTransparency = if nv then 0 else 1 end
                    if item.callback then pcall(item.callback, nv) end
                end)
                table.insert(resetVisuals, function()
                    local v = reg:get(subFlag) == true
                    chk.BackgroundColor3 = if v then tb:get("accent") else tb:get("input")
                    chkStroke.Color = if v then tb:get("accent") else tb:get("border")
                    if chkIcon then chkIcon.ImageTransparency = if v then 0 else 1 end
                end)
            end
        end

        local div = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = tb:get("hairline"),
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            LayoutOrder = 98,
            Parent = body,
        })
        tb:bind(div, "BackgroundColor3", "hairline")

        local foot = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            LayoutOrder = 99,
            Parent = body,
        })
        local resetBtn = instance.create("TextButton", {
            Text = "Reset defaults",
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.Meta,
            TextColor3 = tb:get("muted"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(92, 26),
            Position = UDim2.fromOffset(2, 2),
            Parent = foot,
        })
        resetBtn.MouseButton1Click:Connect(function()
            for _, item in ipairs(items) do
                local subFlag = item.flag or (self._flag .. "_" .. tostring(item.title or "opt"))
                reg:reset(subFlag)
            end
            for _, repaint in ipairs(resetVisuals) do repaint() end
            window:Notify("Sub-settings reset")
        end)
        local doneBtn = instance.create("TextButton", {
            Text = "Done",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = style.Text.Meta,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.fromOffset(64, 26),
            Position = UDim2.new(1, -64, 0, 2),
            Parent = foot,
        })
        instance.corner(doneBtn, style.Radii.Control)
        doneBtn.MouseButton1Click:Connect(function()
            window._popover:Close()
        end)
    end, cleanupDrags, {
        hideHeader = false,
        hideScrollbar = true,
        dimTransparency = 0.40,
        duration = 0.10,
        animType = "slide",
        gap = 14,
        placement = "adaptive_right",
        cornerRadius = 10,
    })
end

function toggle:Set(val: boolean)
    self._window._registry:set(self._flag, val)
end

function toggle:Get(): boolean
    return self._window._registry:get(self._flag)
end

return toggle
