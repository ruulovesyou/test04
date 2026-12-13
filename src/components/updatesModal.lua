--!strict
-- Structured, theme-native release overview overlay.

local utility = script.Parent.Parent.utility
local manager = require(script.Parent.Parent.utility.updateManager)
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local style = require(utility.style)

local updatesModal = {}
local categories = { "All", "Added", "Improved", "Fixed", "Breaking" }

local function safeText(value: any, fallback: string?): string
    if typeof(value) == "string" then return value end
    return fallback or ""
end

local function normalize(data: any, fallbackVersion: string): any
    local releases = if typeof(data) == "table" and typeof(data.Releases) == "table" then data.Releases else {}
    local clean, seen = {}, {}
    for _, rel in ipairs(releases) do
        if typeof(rel) == "table" and typeof(rel.Version) == "string" and not seen[rel.Version] then
            seen[rel.Version] = true
            local changes = {}
            if typeof(rel.Changes) == "table" then
                for _, change in ipairs(rel.Changes) do
                    if typeof(change) == "table" and typeof(change.Title) == "string" then table.insert(changes, change) end
                end
            end
            table.insert(clean, { Version = rel.Version, Date = safeText(rel.Date), Summary = safeText(rel.Summary), Changes = changes })
        end
    end
    table.sort(clean, function(a, b)
        local cmp = utility.UpdateManager.compareVersions(a.Version, b.Version)
        return if cmp == nil then a.Version > b.Version else cmp > 0
    end)
    if #clean == 0 then
        local state = utility.UpdateManager.getState()
        local lines = {}
        for _, block in ipairs(state.blocks or {}) do table.insert(lines, "• " .. block.rawText) end
        table.insert(clean, { Version = state.remoteVersion or fallbackVersion, Date = state.releaseDate or "", Summary = state.title or "Release notes", Changes = { { Type = "Added", Scope = "Library", Title = table.concat(lines, " "), Description = "" } } })
    end
    return { Latest = safeText(data and data.Latest, clean[1].Version), Releases = clean }
end

function updatesModal.open(popMgr: any, anchor: GuiObject, versionStr: string, onRead: (() -> ())?, provided: any?)
    local win = popMgr._window
    local tb = win._themeBinder
    local data = normalize(provided or manager.getStructuredUpdates(), versionStr)
    local selectedVersion = data.Latest
    local selectedRelease = data.Releases[1]
    for _, rel in ipairs(data.Releases) do if rel.Version == selectedVersion then selectedRelease = rel; break end end
    local selectedCategory = "All"
    local generation = (popMgr._updatesGeneration or 0) + 1
    popMgr._updatesGeneration = generation
    local readState = manager.getReadState and manager.getReadState() or {}
    local feedConn: RBXScriptConnection? = nil
    if onRead then pcall(onRead) end

    popMgr:Open("Updates", anchor, "update", 420, 490, function(body: ScrollingFrame)
        local content = instance.create("Frame", { Name = "ReleaseNotesBlock", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 63, Parent = body })
        instance.list(content, { Padding = UDim.new(0, 5) })

        local header = instance.create("Frame", { Name = "OverviewHeader", Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 64, Parent = content })
        local title = instance.create("TextLabel", { Text = "UPDATES", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.fromOffset(72, 24), ZIndex = 65, Parent = header })
        tb:bind(title, "TextColor3", "text")
        local versionButton = instance.create("TextButton", { Name = "VersionSelector", Text = "v" .. selectedVersion .. "  ▾", Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, AutoButtonColor = false, Position = UDim2.fromOffset(76, 0), Size = UDim2.fromOffset(100, 24), ZIndex = 65, Parent = header })
        tb:bind(versionButton, "TextColor3", "muted")
        local close = instance.create("TextButton", { Name = "CloseBtn", Text = "×", Font = Enum.Font.Gotham, TextSize = 20, TextColor3 = tb:get("muted"), BackgroundTransparency = 1, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -2), Size = UDim2.fromOffset(26, 26), ZIndex = 66, Parent = header })
        tb:bind(close, "TextColor3", "muted")
        close.MouseButton1Click:Connect(function() popMgr:Close() end)

        local meta = instance.create("Frame", { Name = "ReleaseMeta", Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 64, Parent = content })
        local date = instance.create("TextLabel", { Name = "ReleaseDate", Text = "", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 13), ZIndex = 65, Parent = meta })
        tb:bind(date, "TextColor3", "muted")
        local summary = instance.create("TextLabel", { Name = "ReleaseSummary", Text = "", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, -8, 0, 28), ZIndex = 65, Parent = meta })
        tb:bind(summary, "TextColor3", "muted")

        local notesTitle = instance.create("TextLabel", { Text = "Release notes", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 3, ZIndex = 65, Parent = content })
        tb:bind(notesTitle, "TextColor3", "text")
        local filters = instance.create("Frame", { Name = "CategoryFilters", Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = 4, ZIndex = 65, Parent = content })
        local filterButtons = {}
        for i, category in ipairs(categories) do
            local button = instance.create("TextButton", { Name = "Filter_" .. category, Text = category, Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = tb:get("muted"), BackgroundColor3 = tb:get("selected"), BackgroundTransparency = 1, AutoButtonColor = false, Position = UDim2.fromOffset((i - 1) * 65, 1), Size = UDim2.fromOffset(61, 21), ZIndex = 66, Parent = filters })
            instance.corner(button, 4)
            tb:bind(button, "TextColor3", "muted")
            tb:bind(button, "BackgroundColor3", "selected")
            filterButtons[category] = button
        end

        local list = instance.create("ScrollingFrame", { Name = "ReleaseNotesScroll", Size = UDim2.new(1, 0, 1, -158), AutomaticSize = Enum.AutomaticSize.None, BackgroundColor3 = tb:get("filledSection"), BackgroundTransparency = 0, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollBarImageTransparency = 1, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0), LayoutOrder = 5, ZIndex = 64, Parent = content })
        instance.corner(list, 6)
        instance.padding(list, 8, 9, 8, 9)
        instance.list(list, { Padding = UDim.new(0, 7) })
        tb:bind(list, "BackgroundColor3", "filledSection")
        local rows, versionMenu = {}, nil

        local function render()
            for _, row in ipairs(rows) do row:Destroy() end
            table.clear(rows)
            local shown = 0
            local placeId = 0
            pcall(function() placeId = game.PlaceId end)
            for _, change in ipairs(selectedRelease.Changes) do
                local category = safeText(change.Type, "Added")
                local placeIds = change.PlaceIds
                local applies = typeof(placeIds) ~= "table" or #placeIds == 0 or table.find(placeIds, placeId) ~= nil
                if applies and (selectedCategory == "All" or selectedCategory == category) then
                    shown += 1
                    local row = instance.create("Frame", { Name = "Change_" .. tostring(shown), Size = UDim2.new(1, 0, 0, 36), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = shown, ZIndex = 65, Parent = list })
                    instance.list(row, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), VerticalAlignment = Enum.VerticalAlignment.Top })
                    local breaking = category == "Breaking" or category == "Removed"
                    local marker = instance.create("TextLabel", { Text = if breaking then "−" else "+", Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(if breaking then 223 else 121, if breaking then 119 else 185, if breaking then 119 else 138), BackgroundTransparency = 1, Size = UDim2.fromOffset(13, 18), ZIndex = 66, Parent = row })
                    local words = instance.create("Frame", { Name = "EntryText", Size = UDim2.new(1, -20, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 65, Parent = row })
                    instance.list(words, { Padding = UDim.new(0, 2) })
                    local entryTitle = instance.create("TextLabel", { Text = safeText(change.Title), Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 66, Parent = words })
                    tb:bind(entryTitle, "TextColor3", "text")
                    local descText = safeText(change.Description)
                    if descText ~= "" then
                        local desc = instance.create("TextLabel", { Text = descText, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 66, Parent = words })
                        tb:bind(desc, "TextColor3", "muted")
                    end
                    table.insert(rows, row)
                end
            end
            if shown == 0 then
                local empty = instance.create("TextLabel", { Text = "No changes", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), ZIndex = 65, Parent = list })
                tb:bind(empty, "TextColor3", "muted")
                table.insert(rows, empty)
            end
            for name, button in pairs(filterButtons) do
                local active = name == selectedCategory
                button.BackgroundTransparency = if active then 0.35 else 1
                button.TextColor3 = tb:get(if active then "text" else "muted")
            end
        end

        local dateText = function() date.Text = selectedRelease.Date end
        local function selectRelease(rel: any)
            selectedRelease = rel
            selectedVersion = rel.Version
            selectedCategory = "All"
            versionButton.Text = "v" .. selectedVersion .. "  ▾"
            dateText()
            summary.Text = rel.Summary
            render()
        end
        versionButton.MouseButton1Click:Connect(function()
            if versionMenu and versionMenu.Parent then versionMenu:Destroy(); versionMenu = nil; return end
            versionMenu = instance.create("Frame", { Name = "VersionHistory", Size = UDim2.fromOffset(130, math.min(180, #data.Releases * 27 + 10)), BackgroundColor3 = tb:get("pop"), BorderSizePixel = 0, Position = UDim2.fromOffset(72, 24), ZIndex = 80, Parent = header })
            instance.corner(versionMenu, style.Radii.Control)
            instance.list(versionMenu, { Padding = UDim.new(0, 2) })
            tb:bind(versionMenu, "BackgroundColor3", "pop")
            for index, rel in ipairs(data.Releases) do
                local item = instance.create("TextButton", { Text = "v" .. rel.Version, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 25), LayoutOrder = index, ZIndex = 81, Parent = versionMenu })
                tb:bind(item, "TextColor3", "text")
                item.MouseButton1Click:Connect(function() if versionMenu then versionMenu:Destroy(); versionMenu = nil end; selectRelease(rel) end)
            end
        end)
        for category, button in pairs(filterButtons) do
            button.MouseButton1Click:Connect(function() selectedCategory = category; render() end)
        end

        local footer = instance.create("Frame", { Name = "Footer", Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 6, ZIndex = 65, Parent = content })
        local latest = instance.create("TextLabel", { Name = "LatestVersion", Text = "Latest: v" .. data.Latest, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(0.4, 0, 1, 0), ZIndex = 66, Parent = footer })
        tb:bind(latest, "TextColor3", "muted")
        local read = instance.create("TextButton", { Name = "MarkReadBtn", Text = if readState[selectedVersion] then "Read" else "Mark as read", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), BackgroundTransparency = 1, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -65, 0, 1), Size = UDim2.fromOffset(92, 26), ZIndex = 66, Parent = footer })
        tb:bind(read, "TextColor3", "muted")
        local done = instance.create("TextButton", { Name = "DoneBtn", Text = "Close", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = tb:get("text"), BackgroundColor3 = tb:get("hover"), BackgroundTransparency = 0.2, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 1), Size = UDim2.fromOffset(56, 26), ZIndex = 66, Parent = footer })
        instance.corner(done, style.Radii.Control)
        tb:bind(done, "TextColor3", "text")
        tb:bind(done, "BackgroundColor3", "hover")
        done.MouseButton1Click:Connect(function() popMgr:Close() end)
        read.MouseButton1Click:Connect(function()
            readState[selectedVersion] = true
            manager.markRead(selectedVersion)
            if win._configManager and win._configManager:IsPersistent() then win._configManager:MarkDirty() end
            read.Text = "Read"
            if onRead then pcall(onRead) end
        end)
        selectRelease(selectedRelease)
        if manager.refreshStructured then manager.refreshStructured({ force = false }) end
    end, function()
        if feedConn then feedConn:Disconnect(); feedConn = nil end
    end, { hideHeader = true, hideScrollbar = true, dimTransparency = 0.20, duration = 0.24, animType = "scale", scaleFade = true, gap = 12, placement = "right_aligned", cornerRadius = 12, surfaceToken = "panel", padding = 12 })

    if manager.onStructuredChanged then
        feedConn = manager.onStructuredChanged(function(feed: any)
            if generation ~= popMgr._updatesGeneration then if feedConn then feedConn:Disconnect(); feedConn = nil end; return end
            data = normalize(feed, versionStr)
        end)
    end
end

return updatesModal
