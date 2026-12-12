--!strict
-- src/components/favoritesView.lua
-- Favorites workspace with stable order, categories, pinned/regular sections, and grid/list layout.

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local favoritesView = {}
local DEFAULT_CATEGORY = "uncategorized"

local function dirty(win: any)
    if win._configManager then win._configManager:MarkDirty() end
end

local function disconnectDrag(win: any)
    for _, c in ipairs(win._favoriteDragConnections or {}) do pcall(function() c:Disconnect() end) end
    win._favoriteDragConnections = {}
end

local function categoryId(label: string): string
    local id = string.lower(string.gsub(label, "[^%w]+", "-"))
    id = string.gsub(string.gsub(id, "^-+", ""), "-+$", "")
    return if id == "" then DEFAULT_CATEGORY else id
end

local function ensureState(win: any)
    win._favoriteOrder = win._favoriteOrder or {}
    win._favoriteCategories = win._favoriteCategories or {}
    win._favoriteCategoryDefs = win._favoriteCategoryDefs or { [DEFAULT_CATEGORY] = { name = "Uncategorized", builtIn = true } }
    win._favoriteCategoryDefs[DEFAULT_CATEGORY] = win._favoriteCategoryDefs[DEFAULT_CATEGORY] or { name = "Uncategorized", builtIn = true }
    win._favoriteLayout = if win._favoriteLayout == "Grid" then "Grid" else "List"
    local seen: { [string]: boolean } = {}
    local order: { string } = {}
    for _, flag in ipairs(win._favoriteOrder) do
        if typeof(flag) == "string" and flag ~= "" and not seen[flag] then table.insert(order, flag); seen[flag] = true end
    end
    for _, entry in ipairs(win._controlEntries or {}) do
        if entry.flag and win._pins[entry.flag] and not seen[entry.flag] then table.insert(order, entry.flag); seen[entry.flag] = true end
        if entry.flag and win._pins[entry.flag] and typeof(win._favoriteCategories[entry.flag]) ~= "string" then win._favoriteCategories[entry.flag] = DEFAULT_CATEGORY end
    end
    win._favoriteOrder = order
end

local function entriesFor(win: any, filter: string?): { any }
    ensureState(win)
    local byFlag: { [string]: any } = {}
    for _, e in ipairs(win._controlEntries or {}) do if e.flag and win._pins[e.flag] then byFlag[e.flag] = e end end
    local out = {}
    for _, flag in ipairs(win._favoriteOrder) do
        local e = byFlag[flag]
        if e and (not filter or filter == "all" or win._favoriteCategories[flag] == filter) then table.insert(out, e) end
    end
    return out
end

local function replaceVisibleOrder(win: any, visible: { any })
    local visibleSet: { [string]: boolean } = {}
    for _, e in ipairs(visible) do visibleSet[e.flag] = true end
    local n = 1
    for i, flag in ipairs(win._favoriteOrder) do
        if visibleSet[flag] then win._favoriteOrder[i] = visible[n].flag; n += 1 end
    end
end

local function attachDrag(win: any, grip: TextButton, entry: any, visible: { any }, row: Frame)
    if not runtime.UserInputService then return end
    local active: InputObject? = nil
    local origin: Vector3? = nil
    local dragging = false
    table.insert(win._favoriteDragConnections, grip.InputBegan:Connect(function(input: InputObject)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then active = input; origin = input.Position end
    end))
    table.insert(win._favoriteDragConnections, runtime.UserInputService.InputChanged:Connect(function(input: InputObject)
        if not active or not origin or input ~= active then return end
        local delta = input.Position - origin
        if not dragging and math.abs(delta.Y) < 6 then return end
        dragging = true
        local target = 1
        for i, other in ipairs(visible) do
            local otherRow = win._favoriteRows[other.flag]
            if otherRow and other.flag ~= entry.flag and input.Position.Y > otherRow.AbsolutePosition.Y + otherRow.AbsoluteSize.Y / 2 then target = i + 1 end
        end
        local current = table.find(visible, entry)
        if current and current ~= target then
            table.remove(visible, current)
            if target > current then target -= 1 end
            table.insert(visible, math.clamp(target, 1, #visible + 1), entry)
            replaceVisibleOrder(win, visible)
            for i, item in ipairs(visible) do if win._favoriteRows[item.flag] then win._favoriteRows[item.flag].LayoutOrder = i end end
        end
    end))
    table.insert(win._favoriteDragConnections, runtime.UserInputService.InputEnded:Connect(function(input: InputObject)
        if active and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            active = nil; origin = nil; dragging = false; row.ZIndex = 1; dirty(win)
        end
    end))
end

local function renderCategories(win: any, parent: Frame, tb: any)
    local filter = win._favoriteFilter or "all"
    local row = instance.create("Frame", { Name = "CategoryFilters", Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = parent })
    instance.list(row, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4) })
    local function chip(id: string, label: string)
        local btn = instance.create("TextButton", { Name = "Category_" .. id, Text = label, AutoButtonColor = false, BackgroundColor3 = tb:get(if id == filter then "selected" else "input"), TextColor3 = tb:get("text"), Font = Enum.Font.GothamMedium, TextSize = style.Text.ComponentValue, Size = UDim2.fromOffset(math.max(52, #label * 7 + 16), 24), Parent = row }) :: TextButton
        instance.corner(btn, style.Radii.Control)
        btn.MouseButton1Click:Connect(function() win._favoriteFilter = id; favoritesView.render(win) end)
    end
    chip("all", "All")
    for id, def in pairs(win._favoriteCategoryDefs) do if id ~= DEFAULT_CATEGORY then chip(id, tostring(def.name or id)) end end
    chip(DEFAULT_CATEGORY, "Uncategorized")
    local edit = instance.create("Frame", { Name = "CategoryEditor", Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = parent })
    local box = instance.create("TextBox", { Name = "CategoryName", PlaceholderText = "New category...", Text = "", ClearTextOnFocus = false, BackgroundColor3 = tb:get("input"), TextColor3 = tb:get("text"), Font = Enum.Font.Gotham, TextSize = style.Text.Description, Size = UDim2.new(1, -170, 0, 26), Parent = edit }) :: TextBox
    instance.corner(box, style.Radii.Control)
    local function action(name: string, x: number, cb: () -> ())
        local b = instance.create("TextButton", { Name = name, Text = name, AutoButtonColor = false, BackgroundColor3 = tb:get("input"), TextColor3 = tb:get("text"), Font = Enum.Font.GothamMedium, TextSize = style.Text.Description, Position = UDim2.new(1, x, 0, 0), Size = UDim2.fromOffset(54, 26), Parent = edit }) :: TextButton
        instance.corner(b, style.Radii.Control); b.MouseButton1Click:Connect(cb)
    end
    action("Add", -166, function()
        local label = string.gsub(string.gsub(box.Text, "^%s+", ""), "%s+$", "")
        if label == "" then return end
        local id, base, n = categoryId(label), categoryId(label), 2
        while win._favoriteCategoryDefs[id] do id = base .. "-" .. tostring(n); n += 1 end
        win._favoriteCategoryDefs[id] = { name = label }; win._favoriteFilter = id; box.Text = ""; dirty(win); favoritesView.render(win)
    end)
    action("Rename", -110, function()
        local def = win._favoriteCategoryDefs[filter]
        if def and filter ~= DEFAULT_CATEGORY and filter ~= "all" and box.Text ~= "" then def.name = box.Text; box.Text = ""; dirty(win); favoritesView.render(win) end
    end)
    action("Delete", -54, function()
        if filter ~= DEFAULT_CATEGORY and filter ~= "all" and win._favoriteCategoryDefs[filter] then
            win._favoriteCategoryDefs[filter] = nil
            for flag, id in pairs(win._favoriteCategories) do if id == filter then win._favoriteCategories[flag] = DEFAULT_CATEGORY end end
            win._favoriteFilter = "all"; dirty(win); favoritesView.render(win)
        end
    end)
end

function favoritesView.render(win: any)
    ensureState(win); disconnectDrag(win); win._favoriteRows = {}
    local tb = win._themeBinder
    for _, child in ipairs(win._favPage:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
    local header = instance.create("Frame", { Name = "PageHeader", Size = UDim2.new(1, 0, 0, 104), BackgroundTransparency = 1, LayoutOrder = 0, Parent = win._favPage })
    instance.create("TextLabel", { Text = "Workspace", Font = Enum.Font.GothamMedium, TextSize = win:_fontSize(-3), TextColor3 = tb:get("muted"), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Parent = header })
    instance.create("TextLabel", { Text = "Favorites", Font = Enum.Font.GothamBold, TextSize = style.Text.PageTitle, TextColor3 = tb:get("text"), BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 15), Size = UDim2.new(0.5, 0, 0, 20), Parent = header })
    local layout = instance.create("TextButton", { Name = "LayoutToggle", Text = if win._favoriteLayout == "Grid" then "List" else "Grid", AutoButtonColor = false, BackgroundColor3 = tb:get("input"), TextColor3 = tb:get("text"), Font = Enum.Font.GothamMedium, TextSize = style.Text.ComponentValue, Position = UDim2.new(1, -66, 0, 12), Size = UDim2.fromOffset(66, 24), Parent = header }) :: TextButton
    instance.corner(layout, style.Radii.Control); layout.MouseButton1Click:Connect(function() win._favoriteLayout = if win._favoriteLayout == "Grid" then "List" else "Grid"; dirty(win); favoritesView.render(win) end)
    renderCategories(win, header, tb)
    local all = entriesFor(win, win._favoriteFilter or "all")
    if #all == 0 then
        instance.create("TextLabel", { Name = "EmptyState", Text = "No favorites yet\nUse the star on a control to add it here.", TextWrapped = true, Font = Enum.Font.Gotham, TextSize = style.Text.Description, TextColor3 = tb:get("muted"), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 1, Parent = win._favPage })
        return
    end
    local pinned, regular = {}, {}
    for _, e in ipairs(all) do if win._pins[e.flag] then table.insert(pinned, e) else table.insert(regular, e) end end
    local function section(name: string, items: { any }, order: number)
        if #items == 0 then return end
        local card = instance.create("Frame", { Name = name .. "Section", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = tb:get("panel"), BackgroundTransparency = style.Alpha.Panel, LayoutOrder = order, Parent = win._favPage })
        instance.corner(card, style.Radii.Panel); instance.padding(card, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding)
        instance.create("TextLabel", { Text = name, Font = Enum.Font.GothamBold, TextSize = style.Text.GroupTitle, TextColor3 = tb:get("text"), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), Parent = card })
        local list = instance.create("Frame", { Name = "Entries", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = card })
        if win._favoriteLayout == "Grid" then instance.create("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 48), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list }) else instance.list(list, { Padding = UDim.new(0, 4) }) end
        for i, entry in ipairs(items) do
            local row = instance.create("Frame", { Name = "Favorite_" .. tostring(entry.flag), Size = if win._favoriteLayout == "Grid" then UDim2.new(0.5, -6, 0, 48) else UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = i, Parent = list }) :: Frame
            win._favoriteRows[entry.flag] = row
            local grip = instance.create("TextButton", { Name = "DragGrip", Text = "⋮⋮", AutoButtonColor = false, BackgroundTransparency = 1, TextColor3 = tb:get("muted"), Font = Enum.Font.GothamBold, TextSize = style.Text.ComponentValue, Size = UDim2.fromOffset(22, 28), Position = UDim2.fromOffset(0, 7), ZIndex = 10, Parent = row }) :: TextButton
            local holder = instance.create("Frame", { Name = "Live", Size = UDim2.new(1, -22, 1, 0), Position = UDim2.fromOffset(22, 0), BackgroundTransparency = 1, Parent = row })
            local live = false
            if entry.group and entry.group._buildLiveClone then local ok, clone = pcall(function() return entry.group:_buildLiveClone(holder, entry.kind, entry.props) end); live = ok and clone ~= nil and clone._row ~= nil end
            if not live then
                local jump = instance.create("TextButton", { Name = "Jump", Text = entry.label, AutoButtonColor = false, BackgroundColor3 = tb:get("row"), TextColor3 = tb:get("text"), Font = Enum.Font.GothamMedium, TextSize = style.Text.ComponentValue, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromScale(1, 1), Parent = holder }) :: TextButton
                instance.corner(jump, style.Radii.Control); instance.padding(jump, 0, 8, 0, 8); instance.attachHover(jump, tb, "row", "hover", nil, runtime, function() return win._animations end); jump.MouseButton1Click:Connect(function() entry.group:SetFolded(false); entry.tab:Select() end)
            end
            attachDrag(win, grip, entry, items, row)
        end
    end
    section("Pinned", pinned, 1); section("Favorites", regular, 2)
end

return favoritesView
