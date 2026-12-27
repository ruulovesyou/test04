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
    local limit = tonumber(p.MaxTags) or 24
    assert(limit>=1 and limit<math.huge,"MaxTags must be positive and finite")
    limit=math.floor(limit)
    local function normalize(values)
        local list, seen = {}, {}
        if typeof(values) == "table" then
            for _, value in ipairs(values) do
                if typeof(value) ~= "string" then continue end
                local tag = value:match("^%s*(.-)%s*$")
                if tag ~= "" and not seen[tag] then seen[tag] = true; table.insert(list, tag) end
                if #list >= limit then break end
            end
        end
        return list
    end
    reg:register({ flag = flag, type = "tags", normalize = normalize, default = p.Default or {},
        persist = p.Persist ~= false and p.persist ~= false })
    local row = componentRow.create(win, group._container, p, { flag = flag, title = title, stacked = true })
    instance.list(row.controlSlot, { Padding = UDim.new(0, 3) })
    local box = instance.create("TextBox", {
        Name = "TagEntry", Size = UDim2.new(1, 0, 0, 28), Text = "", Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1,
        Active = true, TextEditable = true, Interactable = true, ClearTextOnFocus = false,
        PlaceholderText = p.Placeholder or "Add a tag with Enter", BorderSizePixel = 0, Parent = row.controlSlot,
    })
    instance.corner(box, 6)
    instance.padding(box, 0, 8, 0, 8)
    tb:bind(box, "BackgroundColor3", "input")
    tb:bind(box, "TextColor3", "text")
    tb:bind(box, "PlaceholderColor3", "muted")
    local chipsHost = instance.create("Frame", {
        Name = "TagChips", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = 2, Visible = false, Parent = row.controlSlot,
    })
    local chipLayout = instance.list(chipsHost, {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
    })
    pcall(function() (chipLayout :: any).Wraps = true end)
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
        chipsHost.Visible = #values > 0
        for i, value in ipairs(values) do
            if not rows[i] then
                local item = instance.create("TextButton", {
                    Name = "Tag", LayoutOrder = i, BorderSizePixel = 0, AutoButtonColor = false, Font = Enum.Font.GothamMedium, TextSize = 11,
                    TextTruncate = Enum.TextTruncate.AtEnd, AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.fromOffset(0, 22), Parent = chipsHost,
                })
                rows[i] = item
                instance.corner(item, 5)
                instance.padding(item, 0, 8, 0, 8)
                tb:bind(item, "BackgroundColor3", "hover")
                tb:bind(item, "TextColor3", "text")
                item.MouseButton1Click:Connect(function()
                    if instance.isInteractive(item) and (not win._popover or win._popover:CanInteract(item)) then self:RemoveTag(self:Get()[i]) end
                end)
            end
            if rows[i].Visible and rows[i].Text == "× " .. value then continue end
            rows[i].Visible = true
            rows[i].Text = "× " .. value
            runtime.tween(rows[i], runtime.Presets.Component, {BackgroundTransparency = 0.3}, win._animations)
        end
        for i = #rows, #values + 17, -1 do rows[i]:Destroy(); rows[i] = nil end
        for i = #values + 1, #rows do rows[i].Visible = false end
    end
    local feedback = instance.create("TextLabel", {
        Name="ValidationError", Text="", Visible=false, BackgroundTransparency=1, Font=Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size=UDim2.new(1,0,0,16), TextSize=11, LayoutOrder=10000, Parent=row.controlSlot,
    })
    tb:bind(feedback,"TextColor3","statusError")
    box:GetPropertyChangedSignal("Text"):Connect(function() feedback.Visible=false end)
    box.FocusLost:Connect(function(enter)
        if enter and instance.isInteractive(box) and (not win._popover or win._popover:CanInteract(box)) then
            local values = self:Get()
            local tag = box.Text:match("^%s*(.-)%s*$")
            local reason = if tag=="" then "Enter a tag" elseif table.find(values,tag) then "Tag already added"
                elseif #values>=limit then "Tag limit reached" else nil
            if reason then
                feedback.Text, feedback.Visible = reason, true
                return
            end
            table.insert(values, tag)
            reg:set(flag,values)
            box.Text = ""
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
