--!strict
local style = if script and script.Parent then require(script.Parent.Parent.Parent.utility.style) else require("../../utility/style")
-- src/components/selection/checkboxGroup.lua
-- Multi-select ordered unique Checkbox Group

local utility = script.Parent.Parent.Parent.utility
local runtime = require(utility.runtime)
local instance = require(utility.instance)
local componentRow = require(utility.componentRow)

local checkboxGroup = {}
checkboxGroup.__index = checkboxGroup

local function normalizeList(val: any, validSet: { [string]: boolean }): { string }
    local out = {}
    local seen = {}
    if typeof(val) ~= "table" then return out end
    for _, v in ipairs(val) do
        local s = tostring(v)
        if validSet[s] and not seen[s] then
            seen[s] = true
            table.insert(out, s)
        end
    end
    return out
end

function checkboxGroup.new(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local win = parentGroup._window
    local tb = win._themeBinder
    local reg = win._registry
    local flag = p.Flag or p.flag or parentGroup:_widgetFlag("checkboxGroup", p)
    local title = tostring(p.Title or p.title or "Checkbox Group")
    local rawOpts = p.Options or p.options or {}
    local cb = p.Callback or p.callback

    local options = {}
    local validSet: { [string]: boolean } = {}
    local function populate(list)
    for _, item in ipairs(list) do
        if typeof(item) == "string" then
            if not validSet[item] then
                table.insert(options, { Id = item, Title = item })
                validSet[item] = true
            end
        elseif typeof(item) == "table" and (item.Id or item.id) then
            local id = tostring(item.Id or item.id)
            if not validSet[id] then
                table.insert(options, { Id = id, Title = tostring(item.Title or item.title or id) })
                validSet[id] = true
            end
        end
    end

    end
    populate(rawOpts)
    local def = normalizeList(p.Default or p.default or {}, validSet)
    reg:register({ flag = flag, type = "checks", normalize = function(v) return normalizeList(v, validSet) end, default = def, persist = p.Persist ~= false and p.persist ~= false })

    local rowMeta = componentRow.create(win, parentGroup._container, p, { flag = flag, title = title, stacked = true })
    local listFrame = instance.create("Frame", {
        Name = "CheckboxOptions",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = rowMeta.controlSlot,
    }) :: Frame
    if p.Chips then
        local leftPad = if p.HideAccessories == true then 0 else (style.Layout.AccessoryHit + style.Layout.FavoriteToNameGap)
        instance.padding(listFrame, 0, 0, 0, leftPad)
    end
    instance.list(listFrame, {
        FillDirection = if p.Chips then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Wraps = p.Chips == true,
        Padding = UDim.new(0, style.Layout.FilterChipGap),
    })

    local buttons: { [string]: TextButton } = {}
    local function paint(arr: any)
        local set = {}
        if typeof(arr) == "table" then
            for _, id in ipairs(arr) do set[id] = true end
        end
        for id, btn in pairs(buttons) do
            tb:bind(btn, "BackgroundColor3", if set[id] then "selected" else "row")
            runtime.tween(btn, runtime.Presets.Component, {BackgroundTransparency = if set[id] then 0 else 0.32}, win._animations)
            tb:bind(btn, "TextColor3", if set[id] then "text" else "muted")
        end
    end

    local function buildOptions()
        for idx, opt in ipairs(options) do
            local chipH = if win._touch then 34 else 26
            local btn = instance.create("TextButton", {
                Name = "Check_" .. opt.Id,
                Size = if p.Chips then UDim2.fromOffset(0, chipH) else UDim2.new(1, 0, 0, chipH),
                AutomaticSize = if p.Chips then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
                Font = Enum.Font.GothamMedium,
                TextXAlignment = if p.Chips then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = opt.Title,
                TextSize = style.Text.ComponentName,
                LayoutOrder = idx,
                AutoButtonColor = false,
                BorderSizePixel = 0,
                Parent = listFrame,
            }) :: TextButton
            instance.padding(btn, 0, 10, 0, 10)
            instance.corner(btn, 6)
            buttons[opt.Id] = btn
            instance.connectClick(btn, function()
                if not instance.isInteractive(rowMeta.row) or not win._popover:CanInteract(rowMeta.row) then return end
                local cur = normalizeList(reg:get(flag), validSet)
                local idx = table.find(cur, opt.Id)
                if idx then
                    table.remove(cur, idx)
                else
                    table.insert(cur, opt.Id)
                end
                reg:set(flag, cur)
            end)
        end
    end
    buildOptions()
    instance.own(rowMeta.row, win._layoutSignal:Connect(function()
        local height = if win._touch then 34 else 26
        for _, button in pairs(buttons) do
            local size = button.Size
            if size.Y.Offset ~= height then button.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, height) end
        end
    end))

    instance.own(rowMeta.row, reg:on(flag, function(val, old, meta)
        paint(val)
        if cb and not (meta and meta.silentCallback) then
            pcall(cb, table.clone(val or {}), old)
        end
    end))
    paint(reg:get(flag))

    local self = setmetatable({ _flag = flag, _row = rowMeta.row, _window = win, _options = rawOpts }, checkboxGroup)
    self._rowMeta=rowMeta
    function self:_replaceOptions(list)
        for _,btn in pairs(buttons) do btn:Destroy() end
        table.clear(buttons)
        table.clear(options)
        table.clear(validSet)
        self._options=list
        populate(list)
        buildOptions()
        paint(reg:get(flag))
    end
    function self:Set(v: any, silent: boolean?) reg:set(flag, normalizeList(v, validSet), {silentCallback = silent}) end
    function self:Get(): { string } return table.clone(reg:get(flag) or {}) end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy() pcall(function() rowMeta.row:Destroy() end) end
    parentGroup:_registerElement(self, flag, title, "CheckboxGroup", p)
    return self
end

return checkboxGroup
