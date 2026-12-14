--!strict
-- Enter adds a unique tag. Each row removes its own value.
local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local componentRow = require(utility.componentRow)
local tagInput = {}

function tagInput.new(group: any, p: any)
    local win = group._window
    local reg, tb = win._registry, win._themeBinder
    local flag = p.Flag or p.flag or group:_widgetFlag("tags", p)
    local title = p.Title or p.Name or "Tags"
    local function normalize(values)
        local list = {}
        if typeof(values) == "table" then
            for _, value in ipairs(values) do
                if typeof(value) ~= "string" then continue end
                local tag = value:match("^%s*(.-)%s*$")
                if tag ~= "" and not table.find(list, tag) then table.insert(list, tag) end
                if #list >= (p.MaxTags or 24) then break end
            end
        end
        return list
    end
    reg:register({ flag = flag, type = "tags", normalize = normalize, default = p.Default or {},
        persist = p.Persist ~= false and p.persist ~= false })
    local row = componentRow.create(win, group._container, p, { flag = flag, title = title, stacked = true })
    instance.list(row.controlSlot, { Padding = UDim.new(0, 3) })
    local box = instance.create("TextBox", {
        Name = "TagEntry", Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 12,
        Active = true, TextEditable = true, Interactable = true, ClearTextOnFocus = false,
        PlaceholderText = p.Placeholder or "Add a tag with Enter", BorderSizePixel = 0, Parent = row.controlSlot,
    })
    instance.corner(box, 6)
    tb:bind(box, "BackgroundColor3", "input")
    tb:bind(box, "TextColor3", "text")
    local self = { _row = row.row, _rowMeta = row, _flag = flag, _textBox = box, _window = win }
    function self:Get() return table.clone(reg:get(flag)) end
    function self:Set(values, silent) reg:set(flag, values, {silentCallback = silent}) end
    function self:RemoveTag(tag)
        local values = self:Get()
        local index = table.find(values, tag)
        if index then table.remove(values, index); self:Set(values) end
    end
    local rows = {}
    local function paint(values)
        for i, value in ipairs(values) do
            if not rows[i] then
                local item = instance.create("TextButton", {
                    Name = "Tag", LayoutOrder = i, BorderSizePixel = 0, TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 24), Parent = row.controlSlot,
                })
                rows[i] = item
                instance.corner(item, 5)
                tb:bind(item, "BackgroundColor3", "hover")
                tb:bind(item, "TextColor3", "text")
                item.MouseButton1Click:Connect(function()
                    if instance.isInteractive(item) then self:RemoveTag(self:Get()[i]) end
                end)
            end
            rows[i].Visible = true
            rows[i].Text = "×  " .. value
            runtime.tween(rows[i], runtime.Presets.Component, {BackgroundTransparency = 0.3}, win._animations)
        end
        for i = #values + 1, #rows do rows[i].Visible = false end
    end
    box.FocusLost:Connect(function(enter)
        if enter and instance.isInteractive(box) then
            local values = self:Get()
            table.insert(values, box.Text)
            box.Text = ""
            reg:set(flag,values)
        end
    end)
    instance.own(row.row, reg:on(flag, function(value, old, meta)
        paint(value)
        local cb = p.Callback or p.callback
        if cb and not (meta and meta.silentCallback) then pcall(cb, table.clone(value), old) end
    end))
    paint(self:Get())
    group:_registerElement(self, flag, title, "TagInput", p)
    return self
end
return tagInput
