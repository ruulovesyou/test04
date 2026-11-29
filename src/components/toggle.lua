--!strict
-- src/components/toggle.lua
-- Scaled V18 switch toggle (40px row, 38x20 pill, 16x16 knob, 120ms slide, optional Lucide/rbxassetid Icon)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local toggle = {}
toggle.__index = toggle

function toggle.new(parentGroup: any, props: { [string]: any })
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

    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = props.Title or props.title or props.Name or props.name or "Toggle",
        TextColor3 = tb:get("text"),
        Font = Enum.Font.GothamMedium,
        TextSize = window:_fontSize(0),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1, -(textLeft + (if hasSettings then 78 else 48)), 1, 0),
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
            Size = UDim2.fromOffset(24, 24),
            Position = UDim2.new(1, -68, 0.5, -12),
            Parent = row,
        }) :: TextButton
        instance.corner(gearBtn :: TextButton, 4)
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

    local switch = instance.create("TextButton", {
        Name = "Switch",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        Size = UDim2.fromOffset(38, 20),
        Position = UDim2.new(1, -38, 0.5, -10),
        Parent = row,
    })
    instance.corner(switch, 10)
    local swStroke = instance.stroke(switch, tb:get("border"), 1, style.Alpha.Border)

    local knob = instance.create("Frame", {
        Name = "Knob",
        BackgroundColor3 = tb:get("muted"),
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.fromOffset(3, 3),
        BorderSizePixel = 0,
        Parent = switch,
    })
    instance.corner(knob, 7)

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _switch = switch,
        _knob = knob,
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
        local targetX = if val then 21 else 3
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
    end

    switch.MouseButton1Click:Connect(function()
        registry:set(flag, not registry:get(flag))
    end)

    registry:on(flag, function(val, old)
        updateVisual(val, true)
        self._callback(val, old)
    end)

    tb:onChange(function()
        updateVisual(registry:get(flag), false)
    end)

    window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.RowHeight))
    end)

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
    local popH = math.min(290, 88 + (#items * 44))

    window._popover:Open(title, anchor, "toggle_settings_" .. self._flag, 320, popH, function(body: ScrollingFrame)
        for _, item in ipairs(items) do
            local subFlag = item.flag or (self._flag .. "_" .. tostring(item.title or "opt"))
            local kind = item.type or "toggle"
            if kind == "segmented" or kind == "dropdown" then
                local opts = item.options or { "Standard", "Fast" }
                reg:register({ flag = subFlag, type = "select", default = item.default or opts[1], options = opts })
                local r = instance.create("Frame", {
                    Size = UDim2.new(1, 0, 0, 36),
                    BackgroundColor3 = tb:get("row"),
                    BorderSizePixel = 0,
                    Parent = body,
                })
                instance.corner(r, 4)
                instance.padding(r, 0, 8, 0, 8)
                tb:bind(r, "BackgroundColor3", "row")
                local l = instance.create("TextLabel", {
                    Text = item.title or "Mode",
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(0.45, 0, 1, 0),
                    Parent = r,
                })
                tb:bind(l, "TextColor3", "text")
                local btn = instance.create("TextButton", {
                    Text = tostring(reg:get(subFlag)),
                    Font = Enum.Font.GothamMedium,
                    TextSize = 11,
                    TextColor3 = tb:get("text"),
                    BackgroundColor3 = tb:get("input"),
                    Size = UDim2.new(0.52, 0, 0, 24),
                    Position = UDim2.new(0.48, 0, 0.5, -12),
                    Parent = r,
                })
                instance.corner(btn, 4)
                tb:bind(btn, "BackgroundColor3", "input")
                tb:bind(btn, "TextColor3", "text")
                btn.MouseButton1Click:Connect(function()
                    local cur = reg:get(subFlag)
                    local idx = table.find(opts, cur) or 1
                    local nextOpt = opts[(idx % #opts) + 1]
                    reg:set(subFlag, nextOpt)
                    btn.Text = nextOpt
                    if item.callback then item.callback(nextOpt) end
                end)
            elseif kind == "slider" then
                local mn = item.min or 0
                local mx = item.max or 100
                local st = item.step or 1
                local unit = item.unit or ""
                reg:register({ flag = subFlag, type = "range", default = item.default or mn, min = mn, max = mx, step = st, unit = unit })
                local r = instance.create("Frame", {
                    Size = UDim2.new(1, 0, 0, 38),
                    BackgroundColor3 = tb:get("row"),
                    BorderSizePixel = 0,
                    Parent = body,
                })
                instance.corner(r, 4)
                instance.padding(r, 0, 8, 0, 8)
                tb:bind(r, "BackgroundColor3", "row")
                local l = instance.create("TextLabel", {
                    Text = item.title or "Value",
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(0.42, 0, 1, 0),
                    Parent = r,
                })
                tb:bind(l, "TextColor3", "text")
                local valLbl = instance.create("TextLabel", {
                    Text = tostring(reg:get(subFlag)) .. unit,
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    TextColor3 = tb:get("accent"),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(1, -44, 0, 0),
                    Size = UDim2.fromOffset(44, 38),
                    Parent = r,
                })
                tb:bind(valLbl, "TextColor3", "accent")
                local rail = instance.create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundColor3 = tb:get("rail"),
                    Size = UDim2.new(0.55, -50, 0, 6),
                    Position = UDim2.new(0.42, 0, 0.5, -3),
                    Parent = r,
                })
                instance.corner(rail, 3)
                tb:bind(rail, "BackgroundColor3", "rail")
                local fill = instance.create("Frame", {
                    BackgroundColor3 = tb:get("accent"),
                    Size = UDim2.fromScale(math.clamp((reg:get(subFlag) - mn) / math.max(1e-6, mx - mn), 0, 1), 1),
                    BorderSizePixel = 0,
                    Parent = rail,
                })
                instance.corner(fill, 3)
                tb:bind(fill, "BackgroundColor3", "accent")
                rail.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        local pct = math.clamp((inp.Position.X - rail.AbsolutePosition.X) / math.max(1, rail.AbsoluteSize.X), 0, 1)
                        local v = math.clamp(mn + math.round((pct * (mx - mn)) / st) * st, mn, mx)
                        reg:set(subFlag, v)
                        fill.Size = UDim2.fromScale((v - mn) / math.max(1e-6, mx - mn), 1)
                        valLbl.Text = tostring(v) .. unit
                        if item.callback then item.callback(v) end
                    end
                end)
            else
                reg:register({ flag = subFlag, type = "toggle", default = item.default == true })
                local r = instance.create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    Size = UDim2.new(1, 0, 0, 34),
                    BackgroundColor3 = tb:get("row"),
                    BorderSizePixel = 0,
                    Parent = body,
                })
                instance.corner(r, 4)
                instance.padding(r, 0, 8, 0, 8)
                tb:bind(r, "BackgroundColor3", "row")
                local l = instance.create("TextLabel", {
                    Text = item.title or "Option",
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -34, 1, 0),
                    Parent = r,
                })
                tb:bind(l, "TextColor3", "text")
                local chk = instance.create("Frame", {
                    Size = UDim2.fromOffset(16, 16),
                    Position = UDim2.new(1, -16, 0.5, -8),
                    BackgroundColor3 = if reg:get(subFlag) then tb:get("accent") else tb:get("input"),
                    BorderSizePixel = 0,
                    Parent = r,
                })
                instance.corner(chk, 4)
                r.MouseButton1Click:Connect(function()
                    local nv = not reg:get(subFlag)
                    reg:set(subFlag, nv)
                    chk.BackgroundColor3 = if nv then tb:get("accent") else tb:get("input")
                    if item.callback then item.callback(nv) end
                end)
            end
        end

        local foot = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            Parent = body,
        })
        local resetBtn = instance.create("TextButton", {
            Text = "Reset defaults",
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(92, 26),
            Position = UDim2.fromOffset(0, 2),
            Parent = foot,
        })
        resetBtn.MouseButton1Click:Connect(function()
            for _, item in ipairs(items) do
                if item.flag then reg:reset(item.flag) end
            end
            window:Notify("Sub-settings reset")
            window._popover:Close()
        end)
        local doneBtn = instance.create("TextButton", {
            Text = "Done",
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.fromOffset(64, 26),
            Position = UDim2.new(1, -64, 0, 2),
            Parent = foot,
        })
        instance.corner(doneBtn, 4)
        doneBtn.MouseButton1Click:Connect(function()
            window._popover:Close()
        end)
    end)
end

function toggle:Set(val: boolean)
    self._window._registry:set(self._flag, val)
end

function toggle:Get(): boolean
    return self._window._registry:get(self._flag)
end

return toggle
