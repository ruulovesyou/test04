--!strict
local style = if script and script.Parent then require(script.Parent.Parent.Parent.utility.style) else require("../../utility/style")
-- src/components/selection/radioGroup.lua
-- Single-select Radio Group (radius 6, hover token / dark brightness 40, gap 5)

local utility = script.Parent.Parent.Parent.utility
local runtime = require(utility.runtime)
local instance = require(utility.instance)
local componentRow = require(utility.componentRow)

local radioGroup = {}
radioGroup.__index = radioGroup

local function normalizeOptions(raw: any): { { Id: string, Title: string } }
    local out = {}
    local seen: { [string]: boolean } = {}
    if typeof(raw) ~= "table" then return out end
    for _, item in ipairs(raw) do
        if typeof(item) == "string" then
            if not seen[item] then
                seen[item] = true
                table.insert(out, { Id = item, Title = item })
            end
        elseif typeof(item) == "table" and (item.Id or item.id) then
            local id = tostring(item.Id or item.id)
            if not seen[id] then
                seen[id] = true
                table.insert(out, { Id = id, Title = tostring(item.Title or item.title or id) })
            end
        end
    end
    return out
end

function radioGroup.new(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local win = parentGroup._window
    local tb = win._themeBinder
    local reg = win._registry
    local flag = p.Flag or p.flag or parentGroup:_widgetFlag("radioGroup", p)
    local title = tostring(p.Title or p.title or "Radio Group")
    local options = normalizeOptions(p.Options or p.options)
    local allowNone = p.AllowNone == true or p.allowNone == true
    local defaultVal = p.Default or p.default or (if not allowNone and options[1] then options[1].Id else nil)
    local cb = p.Callback or p.callback

    local optIds = {}
    for _, o in ipairs(options) do table.insert(optIds, o.Id) end

    reg:register({
        flag = flag,
        type = "radio",
        normalize = function(v)
            if allowNone and (v == nil or v == "") then return "" end
            return if table.find(optIds, v) then v else optIds[1]
        end,
        default = defaultVal,
        options = if #optIds > 0 then optIds else nil,
        persist = p.Persist ~= false and p.persist ~= false,
    })

    local rowMeta = componentRow.create(win, parentGroup._container, p, {
        flag = flag,
        title = title,
        stacked = true,
        hideAccessories = p.HideAccessories == true,
    })

    local listFrame = instance.create("Frame", {
        Name = "RadioOptions",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = rowMeta.controlSlot,
    }) :: Frame
    instance.list(listFrame, { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 5) })

    local buttons: { [string]: TextButton } = {}
    local function paintOne(id, selected)
        local btn = buttons[id]
        if not btn then return end
        tb:bind(btn, "BackgroundColor3", if selected then "selected" else "hover")
        runtime.tween(btn, runtime.Presets.Component, {BackgroundTransparency = if selected then 0 else 0.32}, win._animations and instance.isInteractive(btn))
        tb:bind(btn, "TextColor3", if selected then "text" else "muted")
    end
    local function paint(selectedId: any)
        for id in pairs(buttons) do paintOne(id, id == selectedId) end
    end

    local function buildOptions()
        for _, opt in ipairs(options) do
            local btn = instance.create("TextButton", {
                Name = "Radio_" .. opt.Id,
                Size = UDim2.new(1, 0, 0, if win._touch then 34 else 26),
                Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = opt.Title,
                TextSize = style.Text.ComponentName,
                AutoButtonColor = false,
                BorderSizePixel = 0,
                Parent = listFrame,
            }) :: TextButton
            instance.padding(btn, 0, 10, 0, 10)
            instance.corner(btn, 6)
            buttons[opt.Id] = btn
            instance.connectClick(btn, function()
                if not instance.isInteractive(rowMeta.row) or not win._popover:CanInteract(rowMeta.row) then return end
                local cur = reg:get(flag)
                if cur == opt.Id and allowNone then
                    reg:set(flag, nil)
                else
                    reg:set(flag, opt.Id)
                end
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
        paintOne(old, false)
        paintOne(val, true)
        if cb and not (meta and meta.silentCallback) then
            pcall(cb, val, old)
        end
    end))
    paint(reg:get(flag))

    local self = setmetatable({
        _flag = flag,
        _row = rowMeta.row,
        _window = win,
        _options = options,
    }, radioGroup)
    self._rowMeta=rowMeta
    function self:_replaceOptions(list)
        for _,btn in pairs(buttons) do btn:Destroy() end
        table.clear(buttons)
        options=normalizeOptions(list)
        table.clear(optIds)
        for _,opt in ipairs(options) do table.insert(optIds,opt.Id) end
        reg:getSpec(flag).options=optIds
        self._options=options
        buildOptions()
        paint(reg:get(flag))
    end
    function self:Set(v: any, silent: boolean?) reg:set(flag, v, {silentCallback = silent}) end
    function self:Get(): any return reg:get(flag) end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy() pcall(function() rowMeta.row:Destroy() end) end
    parentGroup:_registerElement(self, flag, title, "RadioGroup", p)
    return self
end

return radioGroup
