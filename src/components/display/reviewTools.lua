--!strict
-- Read-only views over registry snapshots, using the standard text and button surfaces.
local instance = require(script.Parent.Parent.Parent.utility.instance)
local registry = require(script.Parent.Parent.Parent.utility.registry)
local copyValue = registry.copyValue
local review = {}

local function sensitive(win, key)
    local spec = win._registry:getSpec(key)
    return spec and spec.sensitive
end

local function describe(value: any, depth: number?): string
    if typeof(value) ~= "table" then return if value == nil then "∅" else tostring(value) end
    if (depth or 0) >= 8 then return "…" end
    local parts = {}
    for key, item in pairs(value) do
        table.insert(parts, tostring(key) .. "=" .. describe(item, (depth or 0) + 1))
    end
    table.sort(parts)
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function view(group, p, title, typeName)
    local ui = group:CreateParagraph({ Title = p.Title or title, Text = " ", Persist = false })
    function ui:Display(text)
        self:SetText(text)
        if p.Callback then pcall(p.Callback, self:Get()) end
    end
    if typeName then
        function ui:GetType() return typeName end
    end
    return ui
end

local function dependencies(flags)
    assert(typeof(flags)=="table" and #flags>0,"Expected non-empty Flags")
    for _, flag in ipairs(flags) do assert(typeof(flag)=="string" and flag~="", "Invalid flag") end
    return table.clone(flags)
end

function review.livePreview(group, p)
    local flags = dependencies(p.Flags)
    local ui = view(group, p, "Preview", "LivePreview")
    local win = group._window
    local current
    function ui:Get() return current end
    local displayQueued = false
    local function scheduleDisplay()
        if displayQueued then return end
        displayQueued = true
        task.defer(function()
            displayQueued = false
            if ui._row.Parent then
                ui:Display(current)
            end
        end)
    end
    local function update()
        local values = {}
        for _, flag in ipairs(flags) do
            if not sensitive(win, flag) then values[flag] = win:Get(flag) end
        end
        if p.Format then
            local ok, text = pcall(function() return tostring(p.Format(values)) end)
            current = if ok then text else "Preview unavailable"
            if not ok then win:_recordDiagnostic({family="LivePreview", mode="Format", error="Formatter failed"}) end
        else
            current = describe(values)
        end
        scheduleDisplay()
    end
    instance.own(ui._row, win:Subscribe(flags, update))
    update()
    return ui
end

function review.historyPanel(group, p)
    local flags = dependencies(p.Flags)
    local ui = view(group, p, "History", "HistoryPanel")
    local items = {}
    function ui:Get() return table.clone(items) end
    function ui:Clear()
        table.clear(items)
        ui:Display("No changes yet")
    end
    ui:Clear()
    instance.own(ui._row, group._window:Subscribe(flags, function(values, changed)
        for _, flag in ipairs(changed) do
            if sensitive(group._window, flag) then continue end
            table.insert(items, 1, flag .. " → " .. describe(values[flag]))
        end
        while #items > math.max(1, p.Limit or 8) do table.remove(items) end
        ui:Display(table.concat(items, "\n"))
    end))
    return ui
end

function review.diffViewer(group, p)
    local ui = view(group, p, "Changes", "DiffViewer")
    local changes = {}
    function ui:Get() return copyValue(changes) end
    function ui:Set(before, after)
        before, after = copyValue(before), copyValue(after)
        local keys, lines = {}, {}
        for key in pairs(before) do table.insert(keys, key) end
        for key in pairs(after) do if before[key] == nil then table.insert(keys, key) end end
        table.sort(keys)
        table.clear(changes)
        for _, key in ipairs(keys) do
            if sensitive(group._window, key) then continue end
            if not registry.valuesEqual(before[key], after[key]) then
                local a, b = describe(before[key]), describe(after[key])
                table.insert(changes, {Flag = key, Before = copyValue(before[key]), After = copyValue(after[key])})
                table.insert(lines, key .. "  " .. a .. " → " .. b)
            end
        end
        ui:Display(if #lines > 0 then table.concat(lines, "\n") else "No differences")
    end
    ui:Set(p.Before or {}, p.After or {})
    return ui
end

function review.snapshotCompare(group, p)
    local baseline = copyValue(p.Before or group._window:Snapshot())
    for key in pairs(baseline) do if sensitive(group._window, key) then baseline[key] = nil end end
    local ui = review.diffViewer(group, p)
    function ui:GetType() return "SnapshotCompare" end
    function ui:Capture(reset)
        local now = group._window:Snapshot()
        if reset then baseline = now end
        self:Set(baseline, now)
    end
    ui:Capture()
    local actions = group:CreateButton({
        Title = "Current settings", ButtonText = "Compare", Callback = function() ui:Capture() end,
        SecondaryActions = {{Title = "Set baseline", Callback = function() ui:Capture(true) end}},
    })
    instance.own(ui._row, function() if actions._row.Parent then actions:Destroy() end end)
    return ui
end

function review.badge(group, p)
    local value = p.Text or "New"
    local ui = group:CreateParagraph({Title = p.Title or "Status", Badge = value, Text = p.Description or ""})
    function ui:GetType() return "Badge" end
    function ui:Get() return value end
    function ui:Set(nextValue, silent)
        value = tostring(nextValue)
        self:SetBadge(value)
        if not silent and p.Callback then pcall(p.Callback, value) end
    end
    return ui
end

local function actionRow(group, items, navigation)
    local stack = group:CreateContainer({Direction = "Horizontal", Gap = 4})
    local buttons = {}
    for i, item in ipairs(items or {}) do
        local button = stack:CreateButton({
            Title = if navigation and i > 1 then "›" else tostring(i),
            ButtonText = item.Title, HideAccessories = true,
            Callback = function()
                if item.Tab then group._window:Navigate(item.Tab) end
                if item.Callback then item.Callback() end
            end,
        })
        table.insert(buttons, button)
    end
    local typeName = if navigation then "Breadcrumbs" else "Hotbar"
    local handle: any = { Buttons = buttons }
    function handle:Show() stack:Show() end
    function handle:Hide() stack:Hide() end
    function handle:SetVisible(vis: boolean) stack:SetVisible(vis) end
    function handle:IsVisible(): boolean return stack:IsVisible() end
    function handle:GetType(): string return typeName end
    function handle:On(eventName: string, fn: any) return stack:On(eventName, fn) end
    function handle:Destroy() stack:Destroy() end
    handle.Remove = handle.Destroy
    return handle
end

function review.hotbar(group, p) return actionRow(group, p.Actions, false) end
function review.breadcrumbs(group, p) return actionRow(group, p.Items, true) end

return review
