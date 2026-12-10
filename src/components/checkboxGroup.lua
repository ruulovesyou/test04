--!strict
-- src/components/checkboxGroup.lua
-- Multi-select ordered unique Checkbox Group

local utility = script.Parent.Parent.utility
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
    local flag = p.Flag or p.flag or ("cbg_" .. tostring(math.random(1000, 9999)))
    local title = tostring(p.Title or p.title or "Checkbox Group")
    local rawOpts = p.Options or p.options or {}
    local cb = p.Callback or p.callback

    local options = {}
    local validSet: { [string]: boolean } = {}
    for _, item in ipairs(rawOpts) do
        if typeof(item) == "string" then
            table.insert(options, { Id = item, Title = item })
            validSet[item] = true
        elseif typeof(item) == "table" and (item.Id or item.id) then
            local id = tostring(item.Id or item.id)
            table.insert(options, { Id = id, Title = tostring(item.Title or item.title or id) })
            validSet[id] = true
        end
    end

    local def = normalizeList(p.Default or p.default or {}, validSet)
    reg:register({ flag = flag, type = "table", default = def, persist = p.Persist ~= false and p.persist ~= false })

    local rowMeta = componentRow.create(win, parentGroup._container, p, { flag = flag, title = title, stacked = true })
    local listFrame = instance.create("Frame", {
        Name = "CheckboxOptions",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = rowMeta.controlSlot,
    }) :: Frame
    instance.list(listFrame, { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 5) })

    local buttons: { [string]: TextButton } = {}
    local function paint(arr: any)
        local set = {}
        if typeof(arr) == "table" then
            for _, id in ipairs(arr) do set[id] = true end
        end
        for id, btn in pairs(buttons) do
            tb:bind(btn, "BackgroundColor3", if set[id] then "selected" else "row")
            tb:bind(btn, "TextColor3", if set[id] then "text" else "muted")
        end
    end

    for _, opt in ipairs(options) do
        local btn = instance.create("TextButton", {
            Name = "Check_" .. opt.Id,
            Size = UDim2.new(1, 0, 0, 26),
            Text = opt.Title,
            TextSize = 12,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Parent = listFrame,
        }) :: TextButton
        instance.corner(btn, 6)
        buttons[opt.Id] = btn
        btn.MouseButton1Click:Connect(function()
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

    reg:on(flag, function(val, old, meta)
        paint(val)
        if cb and not (meta and meta.silentCallback) then
            pcall(cb, table.clone(val or {}), old)
        end
    end)
    paint(reg:get(flag))

    local self = setmetatable({ _flag = flag, _row = rowMeta.row, _window = win }, checkboxGroup)
    function self:Set(v: any) reg:set(flag, normalizeList(v, validSet)) end
    function self:Get(): { string } return table.clone(reg:get(flag) or {}) end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy() pcall(function() rowMeta.row:Destroy() end) end
    parentGroup:_registerElement(self, flag, title, "CheckboxGroup", p)
    return self
end

return checkboxGroup
