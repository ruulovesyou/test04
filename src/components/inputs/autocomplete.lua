--!strict
-- src/components/inputs/autocomplete.lua
-- Autocomplete Input with debounced local suggestions and generation-based stale cancellation

local utility = script.Parent.Parent.Parent.utility
local runtime = require(utility.runtime)
local instance = require(utility.instance)
local componentRow = require(utility.componentRow)

local autocomplete = {}
autocomplete.__index = autocomplete

function autocomplete.new(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local win = parentGroup._window
    local tb = win._themeBinder
    local reg = win._registry
    local flag = p.Flag or p.flag or parentGroup:_widgetFlag("autocomplete", p)
    local title = tostring(p.Title or p.title or "Autocomplete")
    local suggestionsProp = p.Suggestions or p.suggestions or {}
    local maxResults = if typeof(p.MaxResults) == "number" then math.max(1, math.floor(p.MaxResults)) else 8
    local cb = p.Callback or p.callback

    reg:register({ flag = flag, type = "text", default = tostring(p.Default or p.default or ""), sensitive = p.Password == true or p.Sensitive == true or p.password == true or p.sensitive == true, persist = p.Persist ~= false and p.persist ~= false })

    local rowMeta = componentRow.create(win, parentGroup._container, p, { flag = flag, title = title, stacked = true })
    instance.list(rowMeta.controlSlot, { Padding = UDim.new(0, 3) })
    local box = instance.create("TextBox", {
        Name = "AutocompleteBox",
        Size = UDim2.new(1, 0, 0, 28),
        Text = tostring(reg:get(flag) or ""),
        PlaceholderText = tostring(p.Placeholder or "Type to search..."),
        Font = Enum.Font.Gotham,
        TextSize = 12,
        ClearTextOnFocus = false, TextEditable = true, Active = true, Interactable = true,
        BorderSizePixel = 0,
        Parent = rowMeta.controlSlot,
    }) :: TextBox
    instance.corner(box, 6)
    instance.padding(box, 0, 8, 0, 8)
    tb:bind(box, "BackgroundColor3", "input")
    tb:bind(box, "TextColor3", "text")
    tb:bind(box, "PlaceholderColor3", "muted")

    local gen = 0
    local function querySuggestions(q: string): { string }
        local raw = suggestionsProp
        if typeof(raw) == "function" then
            local ok, result = pcall(raw, q)
            raw = if ok then result else {}
        end
        if typeof(raw) ~= "table" then
            return {}
        end
        local out = {}
        local ql = string.lower(q)
        for _, item in ipairs(raw) do
            local s = tostring(item)
            if ql == "" or string.find(string.lower(s), ql, 1, true) then
                table.insert(out, s)
                if #out >= maxResults then break end
            end
        end
        return out
    end

    local results = instance.create("Frame", {
        Name = "Suggestions", LayoutOrder = 2, Visible = false, BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0), Parent = rowMeta.controlSlot,
    })
    instance.list(results, { Padding = UDim.new(0, 2) })
    local matches, rows = {}, {}
    local selected, editing, pressing = 1, false, false
    local function paint()
        for i, btn in ipairs(rows) do
            btn.Visible = matches[i] ~= nil
            btn.Text = matches[i] or ""
            if not btn.Visible then continue end
            runtime.tween(btn, runtime.Presets.Component, {
                BackgroundTransparency = if i == selected then 0 else 0.65,
            }, win._animations)
        end
    end
    local pending
    local function invalidate()
        gen += 1
        if pending and task.cancel then pcall(task.cancel, pending) end
        pending = nil
    end
    local function finish(value,cancelled)
        editing, pressing = false, false
        invalidate()
        results.Visible = false
        box.Text = value
        reg:set(flag, value)
        if p._api and not cancelled then p._api.emit("Submitted","User",value) end
        if runtime.focusedBox() == box then box:ReleaseFocus(false) end
    end
    local function populate(ticket)
        if ticket ~= gen or not editing then return end
        pending = nil
        local found = querySuggestions(box.Text)
        if gen ~= ticket or not editing then return end
        table.clear(matches)
        for i, item in ipairs(found) do
            matches[i] = item
            if rows[i] then continue end
            local btn = instance.create("TextButton", {
                Name = "Match" .. i, Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.Gotham, TextSize = 12,
                AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Parent = results,
            })
            rows[i] = btn
            instance.corner(btn, 5)
            tb:bind(btn, "BackgroundColor3", "selected")
            tb:bind(btn, "TextColor3", "text")
            btn.MouseEnter:Connect(function() selected = i; paint() end)
            btn.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    pressing = true
                    if matches[i] and instance.isInteractive(btn) and (not win._popover or win._popover:CanInteract(btn)) then finish(matches[i]) end
                end
            end)
            btn.MouseButton1Click:Connect(function()
                if editing and matches[i] and instance.isInteractive(btn) and (not win._popover or win._popover:CanInteract(btn)) then finish(matches[i]) end
            end)
        end
        selected = 1
        results.Visible = #matches > 0
        results.Size = UDim2.new(1, 0, 0, math.max(0, #matches * 26 - 2))
        paint()
    end
    local function refresh()
        invalidate()
        if not editing then return end
        local ticket = gen
        if typeof(suggestionsProp) == "function" then
            table.clear(matches)
            results.Visible = false
            pending = task.delay(0.12, function() populate(ticket) end)
        else
            populate(ticket)
        end
    end
    local keyConn: RBXScriptConnection? = nil
    local function disconnectKey()
        if keyConn then keyConn:Disconnect(); keyConn = nil end
    end
    box:GetPropertyChangedSignal("Text"):Connect(refresh)
    box.Focused:Connect(function()
        editing = true
        refresh()
        if not keyConn and runtime.UserInputService then
            keyConn = runtime.UserInputService.InputBegan:Connect(function(inp)
                if not editing or runtime.focusedBox() ~= box or not instance.isInteractive(box) then return end
                local k = inp.KeyCode
                if k == Enum.KeyCode.Escape then disconnectKey(); finish(reg:get(flag) or "",true)
                elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter then disconnectKey(); finish(matches[selected] or box.Text)
                elseif #matches > 0 and (k == Enum.KeyCode.Up or k == Enum.KeyCode.Down) then
                    selected = (selected - 1 + (if k == Enum.KeyCode.Up then -1 else 1)) % #matches + 1
                    paint()
                end
            end)
        end
    end)
    box.FocusLost:Connect(function(enter)
        if not editing then disconnectKey(); return end
        if enter then disconnectKey(); finish(matches[selected] or box.Text); return end
        local ticket = gen
        task.defer(function()
            if box.Parent and editing and not pressing and ticket == gen and runtime.focusedBox() ~= box then
                disconnectKey()
                finish(box.Text)
            end
        end)
    end)
    instance.own(rowMeta.row, function() invalidate(); editing = false; disconnectKey() end)

    instance.own(rowMeta.row, reg:on(flag, function(val, old, meta)
        box.Text = tostring(val or "")
        if cb and not (meta and meta.silentCallback) then
            pcall(cb, val, old)
        end
    end))

    local self = setmetatable({
        _flag = flag,
        _row = rowMeta.row,
        _window = win,
        _query = querySuggestions, _textBox = box, _results = results, _matches = matches,
    }, autocomplete)
    function self:Set(v: any, silent: boolean?) reg:set(flag, tostring(v or ""), {silentCallback = silent}) end
    function self:Get(): string return tostring(reg:get(flag) or "") end
    self._rowMeta=rowMeta
    function self:SetSuggestions(list)
        assert(typeof(list)=="table" or typeof(list)=="function","Expected suggestions or provider")
        suggestionsProp=if typeof(list)=="table" then table.clone(list) else list
        refresh()
    end
    local errorLabel=instance.create("TextLabel",{Name="ValidationError",Visible=false,
        Size=UDim2.new(1,0,0,16),BackgroundTransparency=1,TextSize=11,LayoutOrder=3,Parent=rowMeta.row})
    tb:bind(errorLabel,"TextColor3","statusError")
    function self:SetError(message)
        errorLabel.Text=message or ""
        errorLabel.Visible=errorLabel.Text~=""
    end
    instance.watch(results,results:GetPropertyChangedSignal("Visible"),function()
        if p._api then p._api.emit(if results.Visible then "Opened" else "Closed","User") end
    end)
    function self:GetSuggestions(q: string): { string } return querySuggestions(q) end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy() pcall(function() rowMeta.row:Destroy() end) end
    parentGroup:_registerElement(self, flag, title, "Autocomplete", p)
    return self
end

return autocomplete
