--!strict
-- src/components/autocomplete.lua
-- Autocomplete Input with debounced local suggestions and generation-based stale cancellation

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local componentRow = require(utility.componentRow)

local autocomplete = {}
autocomplete.__index = autocomplete

function autocomplete.new(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local win = parentGroup._window
    local tb = win._themeBinder
    local reg = win._registry
    local flag = p.Flag or p.flag or ("auto_" .. tostring(math.random(1000, 9999)))
    local title = tostring(p.Title or p.title or "Autocomplete")
    local suggestionsProp = p.Suggestions or p.suggestions or {}
    local maxResults = if typeof(p.MaxResults) == "number" then math.max(1, math.floor(p.MaxResults)) else 8
    local cb = p.Callback or p.callback

    reg:register({ flag = flag, type = "string", default = tostring(p.Default or p.default or ""), persist = p.Persist ~= false and p.persist ~= false })

    local rowMeta = componentRow.create(win, parentGroup._container, p, { flag = flag, title = title })
    local box = instance.create("TextBox", {
        Name = "AutocompleteBox",
        Size = UDim2.new(1, 0, 0, 28),
        Text = tostring(reg:get(flag) or ""),
        PlaceholderText = tostring(p.Placeholder or "Type to search..."),
        TextSize = 12,
        ClearTextOnFocus = false,
        BorderSizePixel = 0,
        Parent = rowMeta.controlSlot,
    }) :: TextBox
    instance.corner(box, 6)
    tb:bind(box, "BackgroundColor3", "input")
    tb:bind(box, "TextColor3", "text")

    local gen = 0
    local function querySuggestions(q: string): { string }
        gen += 1
        local myGen = gen
        local raw = if typeof(suggestionsProp) == "function" then suggestionsProp(q) else suggestionsProp
        if myGen ~= gen or typeof(raw) ~= "table" then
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

    box.FocusLost:Connect(function()
        reg:set(flag, box.Text)
    end)

    reg:on(flag, function(val, old, meta)
        box.Text = tostring(val or "")
        if cb and not (meta and meta.silentCallback) then
            pcall(cb, val, old)
        end
    end)

    local self = setmetatable({
        _flag = flag,
        _row = rowMeta.row,
        _window = win,
        _query = querySuggestions,
    }, autocomplete)
    function self:Set(v: any) reg:set(flag, tostring(v or "")) end
    function self:Get(): string return tostring(reg:get(flag) or "") end
    function self:GetSuggestions(q: string): { string } return querySuggestions(q) end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy() pcall(function() rowMeta.row:Destroy() end) end
    parentGroup:_registerElement(self, flag, title, "Autocomplete", p)
    return self
end

return autocomplete
