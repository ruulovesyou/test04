--!strict
-- Structured Updates overview with a fixed header/footer and one scrolling region.

local utility = script.Parent.Parent.Parent.utility
local manager = require(script.Parent.Parent.Parent.utility.updateManager)
local instance = require(utility.instance)
local icons = require(utility.icons)
local runtime = require(utility.runtime)

local updatesModal = {}
local categories = { "All", "Added", "Improved", "Fixed", "Breaking" }
local latestVersionColor = Color3.fromRGB(139, 198, 160)
local olderVersionColor = Color3.fromRGB(213, 139, 139)

local function formatReleaseDate(value: string): string
    local year, month, day = value:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)")
    local monthNames = {
        ["01"] = "January", ["02"] = "February", ["03"] = "March", ["04"] = "April",
        ["05"] = "May", ["06"] = "June", ["07"] = "July", ["08"] = "August",
        ["09"] = "September", ["10"] = "October", ["11"] = "November", ["12"] = "December",
    }
    if year and month and day and monthNames[month] then
        return monthNames[month] .. " " .. tostring(tonumber(day)) .. ", " .. year
    end
    return value
end

local function text(value: any, fallback: string?): string
    return if typeof(value) == "string" then value else (fallback or "")
end

local function plainMarkdown(value: string): string
    local plain = value:gsub("%[([^%]]+)%]%([^%)]+%)", "%1")
        :gsub("%*%*(.-)%*%*", "%1")
        :gsub("__(.-)__", "%1")
        :gsub("`([^`]*)`", "%1")
    return (plain:gsub("%*+", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function parseLegacyMarkdown(state: any): { any }
    local raw = if typeof(state) == "table" then state.rawMarkdown else nil
    if typeof(raw) ~= "string" or raw == "" then return {} end
    local entries, current, sectionType = {}, nil, "Neutral"
    local function flush()
        if current and current.Title ~= "" then
            current.Title = plainMarkdown(current.Title)
            current.Description = plainMarkdown(table.concat(current._description, " "))
            current._description = nil
            table.insert(entries, current)
        end
        current = nil
    end
    for line in (raw .. "\n"):gmatch("([^\r\n]*)\r?\n") do
        local trimmed = line:match("^%s*(.-)%s*$") or ""
        local heading = trimmed:match("^#+%s+(.+)$")
        if heading then
            local lower = plainMarkdown(heading):lower()
            sectionType = if lower:find("breaking", 1, true) or lower:find("removed", 1, true) then "Breaking"
                elseif lower:find("improv", 1, true) then "Improved"
                elseif lower:find("fix", 1, true) then "Fixed"
                elseif lower:find("add", 1, true) or lower:find("new", 1, true) then "Added"
                else "Neutral"
        elseif trimmed == "" then
            if current and #current._description > 0 then flush() end
        else
            local marker = trimmed:sub(1, 1)
            local bullet = trimmed:match("^[-*•−+]%s+(.+)$")
            if bullet then
                flush()
                bullet = bullet:gsub("^[+−%-]%s*", "")
                local title, description = bullet:match("^%*%*(.-)%*%*:%s*(.*)$")
                if not title then title, description = bullet:match("^([^:]+):%s*(.*)$") end
                local lower = (title or bullet) .. " " .. (description or "")
                local changeType = if marker == "−" then "Breaking"
                    elseif lower:lower():find("breaking", 1, true) or lower:lower():find("removed", 1, true) then "Breaking"
                    elseif sectionType ~= "Neutral" then sectionType
                    else "Neutral"
                current = { Type = changeType, Title = title or bullet, Description = description or "", _description = {} }
                if description and description ~= "" then table.insert(current._description, description) end
            elseif current then
                table.insert(current._description, trimmed)
            end
        end
    end
    flush()
    return entries
end

local function normalize(data: any): any
    local releases, seen = {}, {}
    if typeof(data) == "table" and typeof(data.Releases) == "table" then
        for _, release in ipairs(data.Releases) do
            if typeof(release) == "table" and typeof(release.Version) == "string" and release.Version ~= "" and not seen[release.Version] then
                seen[release.Version] = true
                local changes = {}
                if typeof(release.Changes) == "table" then
                    for _, change in ipairs(release.Changes) do
                        if typeof(change) == "table" and typeof(change.Title) == "string" and change.Title ~= "" then
                            table.insert(changes, { Type = text(change.Type, "Added"), Scope = text(change.Scope, "Library"), Title = plainMarkdown(change.Title), Description = plainMarkdown(text(change.Description)), PlaceIds = if typeof(change.PlaceIds) == "table" then table.clone(change.PlaceIds) else {} })
                        end
                    end
                end
                table.insert(releases, { Version = release.Version, Date = text(release.Date), Summary = plainMarkdown(text(release.Summary)), Changes = changes })
            end
        end
    end
    table.sort(releases, function(a, b)
        local cmp = manager.compareVersions(a.Version, b.Version)
        return if cmp == nil then a.Version > b.Version else cmp > 0
    end)
    if #releases == 0 then
        local state = manager.getState()
        local changes = parseLegacyMarkdown(state)
        if state.remoteVersion and #changes > 0 then table.insert(releases, { Version = state.remoteVersion, Date = text(state.releaseDate), Summary = plainMarkdown(text(state.title)), Changes = changes }) end
    end
    local latest = if typeof(data) == "table" then text(data.Latest) else ""
    if latest == "" and releases[1] then latest = releases[1].Version end
    return { Latest = latest, Releases = releases }
end

function updatesModal.open(popMgr: any, anchor: GuiObject, _versionStr: string, onRead: (() -> ())?, provided: any?)
    local win = popMgr._window
    local tb = win._themeBinder
    local data = normalize(provided or manager.getStructuredUpdates())
    local selectedVersion = data.Latest
    local selectedRelease = data.Releases[1]
    for _, release in ipairs(data.Releases) do if release.Version == selectedVersion then selectedRelease = release; break end end
    selectedRelease = selectedRelease or { Version = "", Date = "", Summary = "No release notes available.", Changes = {} }
    local selectedCategory = "All"
    local function selectorWidth(version: string): number
        return math.clamp(58 + #version * 6, 82, 126)
    end
    local generation = (popMgr._updatesGeneration or 0) + 1
    popMgr._updatesGeneration = generation
    local readState = manager.getReadState and manager.getReadState() or {}
    local feedConn: RBXScriptConnection? = nil
    local stateConn: RBXScriptConnection? = nil
    local refreshFeed: (() -> ())? = nil
    if onRead then pcall(onRead) end

    popMgr:Open("Updates", anchor, "update", 420, 400, function(body: Frame)
        local bodyLayout = body:FindFirstChildOfClass("UIListLayout")
        if bodyLayout then bodyLayout:Destroy() end
        local header = instance.create("Frame", { Name = "UpdatesHeader", Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, ZIndex = 64, Parent = body })
        local title = instance.create("TextLabel", { Name = "UpdatesTitle", Text = "UPDATES", Font = Enum.Font.GothamMedium, TextSize = 22, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(160, 26), ZIndex = 65, Parent = header })
        tb:bind(title, "TextColor3", "text")
        local titleWidth = title.TextBounds.X
        if titleWidth <= 0 and runtime.TextService then
            local ok, measured = pcall(function()
                return runtime.TextService:GetTextSize(title.Text, title.TextSize, title.Font, Vector2.new(1000, title.Size.Y.Offset))
            end)
            if ok then titleWidth = measured.X end
        end
        if titleWidth <= 0 then titleWidth = #title.Text * title.TextSize * 0.62 end
        title.Size = UDim2.fromOffset(math.ceil(titleWidth), 26)
        local versionButton = instance.create("TextButton", { Name = "VersionSelector", Text = "v" .. selectedVersion, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = if selectedVersion == data.Latest then latestVersionColor else olderVersionColor, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, math.ceil(titleWidth) + 8, 0, 12), Size = UDim2.fromOffset(selectorWidth(selectedVersion), 26), ZIndex = 65, Parent = header })
        local chevron = icons.create("chevron-down", { Name = "VersionChevron", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(11, 11), ZIndex = 66, Parent = versionButton })
        if chevron then tb:bind(chevron, "ImageColor3", "muted") end
        local close = instance.create("TextButton", { Name = "CloseBtn", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -2), Size = UDim2.fromOffset(24, 24), ZIndex = 66, Parent = header })
        local closeIcon = icons.create("x", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(15, 15), ZIndex = 67, Parent = close })
        if closeIcon then tb:bind(closeIcon, "ImageColor3", "muted") end
        close.MouseButton1Click:Connect(function() popMgr:Close() end)
        local headerTween = runtime.makeTweenInfo(0.14, "Quad", "Out")
        close.MouseEnter:Connect(function()
            if closeIcon then runtime.tween(closeIcon, headerTween, { ImageColor3 = tb:get("text") }, true) end
        end)
        close.MouseLeave:Connect(function()
            if closeIcon then runtime.tween(closeIcon, headerTween, { ImageColor3 = tb:get("muted") }, true) end
        end)
        local dateIcon = icons.create("calendar", { Name = "ReleaseDateIcon", Position = UDim2.fromOffset(0, 48), Size = UDim2.fromOffset(11, 11), ZIndex = 66, Parent = header })
        if dateIcon then tb:bind(dateIcon, "ImageColor3", "muted") end
        local date = instance.create("TextLabel", { Name = "ReleaseDate", Text = "", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Position = UDim2.fromOffset(17, 47), Size = UDim2.new(1, -17, 0, 13), ZIndex = 65, Parent = header })
        tb:bind(date, "TextColor3", "muted")
        local releaseTitle = instance.create("TextLabel", { Name = "ReleaseTitle", Text = "", Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 25), Size = UDim2.new(1, -30, 0, 18), ZIndex = 65, Parent = header })
        tb:bind(releaseTitle, "TextColor3", "text")

        local notes = instance.create("TextLabel", { Name = "ReleaseNotesTitle", Text = "Release notes", Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 0, 18), ZIndex = 65, Parent = body })
        tb:bind(notes, "TextColor3", "text")
        local filters = instance.create("ScrollingFrame", { Name = "CategoryFilters", Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 65, Parent = body })
        local filterButtons, filterX = {}, 0
        for _, category in ipairs(categories) do
            local width = math.max(30, #category * 6 + 12)
            local button = instance.create("TextButton", { Name = "Filter_" .. category, Text = category, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), BackgroundColor3 = tb:get("selected"), BackgroundTransparency = 1, AutoButtonColor = false, Position = UDim2.fromOffset(filterX, 0), Size = UDim2.fromOffset(width, 24), ZIndex = 66, Parent = filters })
            instance.corner(button, 4)
            tb:bind(button, "TextColor3", "muted")
            tb:bind(button, "BackgroundColor3", "selected")
            filterButtons[category] = button
            filterX += width + 4
        end
        filters.CanvasSize = UDim2.fromOffset(filterX, 0)

        local list = instance.create("ScrollingFrame", { Name = "ReleaseNotesScroll", Position = UDim2.fromOffset(0, 132), Size = UDim2.new(1, 0, 1, -168), BackgroundColor3 = tb:get("filledSection"), BackgroundTransparency = 0, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollBarImageTransparency = 1, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 64, Parent = body })
        instance.corner(list, 6)
        instance.padding(list, 10, 10, 10, 10)
        instance.list(list, { Padding = UDim.new(0, 10) })
        tb:bind(list, "BackgroundColor3", "filledSection")

        local footer = instance.create("Frame", { Name = "Footer", Position = UDim2.new(0, 0, 1, -28), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, ZIndex = 65, Parent = body })
        local latest = instance.create("TextLabel", { Name = "LatestVersion", Text = if data.Latest ~= "" then "Latest: v" .. data.Latest else "Latest: unavailable", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(0.45, 0, 1, 0), ZIndex = 66, Parent = footer })
        tb:bind(latest, "TextColor3", "muted")
        local read = instance.create("TextButton", { Name = "MarkReadBtn", Text = if selectedVersion ~= "" and readState[selectedVersion] then "Read" else "Mark as read", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), BackgroundTransparency = 1, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -65, 0, 1), Size = UDim2.fromOffset(92, 26), ZIndex = 66, Parent = footer })
        tb:bind(read, "TextColor3", "muted")
        local done = instance.create("TextButton", { Name = "DoneBtn", Text = "Close", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = tb:get("text"), BackgroundColor3 = tb:get("hover"), BackgroundTransparency = 0.2, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 1), Size = UDim2.fromOffset(56, 26), ZIndex = 66, Parent = footer })
        instance.corner(done, 5)
        tb:bind(done, "TextColor3", "text")
        tb:bind(done, "BackgroundColor3", "hover")
        done.MouseButton1Click:Connect(function() popMgr:Close() end)
        read.MouseButton1Click:Connect(function()
            if selectedVersion ~= "" then manager.markRead(selectedVersion) end
            readState[selectedVersion] = true
            read.Text = "Read"
            if win._configManager and win._configManager:IsPersistent() then win._configManager:MarkDirty() end
            if onRead then pcall(onRead) end
        end)

        local rows = {}
        local function render()
            for _, row in ipairs(rows) do row:Destroy() end
            table.clear(rows)
            local placeId = 0
            pcall(function() placeId = game.PlaceId end)
            for _, change in ipairs(selectedRelease.Changes) do
                local category = text(change.Type, "Added")
                local placeIds = change.PlaceIds
                local applies = typeof(placeIds) ~= "table" or #placeIds == 0 or table.find(placeIds, placeId) ~= nil
                if applies and (selectedCategory == "All" or selectedCategory == category) then
                    local row = instance.create("Frame", { Name = "Change_" .. tostring(#rows + 1), Size = UDim2.new(1, -20, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = #rows + 1, ZIndex = 65, Parent = list })
                    local breaking = category == "Breaking" or category == "Removed"
                    local indicator = instance.create("TextLabel", { Text = if breaking then "−" else "+", Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = if breaking then Color3.fromRGB(223, 119, 119) else Color3.fromRGB(121, 185, 138), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 18), ZIndex = 66, Parent = row })
                    local words = instance.create("Frame", { Name = "EntryText", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 65, Parent = row })
                    instance.list(words, { Padding = UDim.new(0, 2) })
                    local entryTitle = instance.create("TextLabel", { Name = "EntryTitle", Text = plainMarkdown(text(change.Title)), Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = tb:get("text"), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 66, Parent = words })
                    tb:bind(entryTitle, "TextColor3", "text")
                    local description = plainMarkdown(text(change.Description))
                    if description ~= "" then
                        local desc = instance.create("TextLabel", { Name = "EntryDescription", Text = description, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 66, Parent = words })
                        tb:bind(desc, "TextColor3", "muted")
                    end
                    table.insert(rows, row)
                end
            end
            if #rows == 0 then
                local empty = instance.create("TextLabel", { Name = "EmptyState", Text = "No release notes available.", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = tb:get("muted"), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 18), ZIndex = 65, Parent = list })
                tb:bind(empty, "TextColor3", "muted")
                table.insert(rows, empty)
            end
            for name, button in pairs(filterButtons) do
                local active = name == selectedCategory
                button.BackgroundTransparency = if active then 0.35 else 1
                button.TextColor3 = tb:get(if active then "text" else "muted")
            end
        end

        local function selectRelease(release: any)
            selectedRelease = release
            selectedVersion = release.Version
            selectedCategory = "All"
            versionButton.Text = "v" .. selectedVersion
            versionButton.Size = UDim2.fromOffset(selectorWidth(selectedVersion), 26)
            date.Text = formatReleaseDate(release.Date)
            releaseTitle.Text = release.Summary
            versionButton.TextColor3 = if selectedVersion == data.Latest then latestVersionColor else olderVersionColor
            read.Text = if selectedVersion ~= "" and readState[selectedVersion] then "Read" else "Mark as read"
            render()
        end
        local versionMenu: ScrollingFrame? = nil
        local function rotateChevron(open: boolean)
            if chevron then runtime.tween(chevron, headerTween, { Rotation = if open then 180 else 0 }, true) end
        end
        local function closeVersionMenu()
            if versionMenu then versionMenu:Destroy(); versionMenu = nil end
            rotateChevron(false)
        end
        versionButton.MouseButton1Click:Connect(function()
            if versionMenu then closeVersionMenu(); return end
            if #data.Releases == 0 then return end
            local scale = math.max(0.5, win._scale or 1)
            local menuWidth = versionButton.AbsoluteSize.X / scale
            local bodyWidth = body.AbsoluteSize.X / scale
            local bodyHeight = body.AbsoluteSize.Y / scale
            local menuHeight = math.min(180, #data.Releases * 30 + 8, math.max(0, bodyHeight - 16))
            local bodyPos, triggerPos = body.AbsolutePosition, versionButton.AbsolutePosition
            local x = math.clamp((triggerPos.X - bodyPos.X) / scale, 8, math.max(8, bodyWidth - menuWidth - 8))
            local belowY = (triggerPos.Y - bodyPos.Y) / scale + versionButton.AbsoluteSize.Y / scale + 4
            local aboveY = (triggerPos.Y - bodyPos.Y) / scale - menuHeight - 4
            local y = if belowY + menuHeight <= bodyHeight - 8 then belowY else math.max(8, aboveY)
            versionMenu = instance.create("ScrollingFrame", {
                Name = "VersionHistory",
                Position = UDim2.fromOffset(math.round(x), math.round(y)),
                Size = UDim2.fromOffset(menuWidth, menuHeight),
                BackgroundColor3 = Color3.fromRGB(48, 48, 48),
                BackgroundTransparency = 0.12,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                ScrollBarImageTransparency = 0.25,
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(0, 0, 0, 0),
                ClipsDescendants = true,
                ZIndex = 80,
                Parent = body,
            }) :: ScrollingFrame
            instance.corner(versionMenu, 7)
            instance.padding(versionMenu, 4, 4, 4, 4)
            instance.list(versionMenu, { Padding = UDim.new(0, 2) })
            tb:bind(versionMenu, "ScrollBarImageColor3", "muted")
            for index, release in ipairs(data.Releases) do
                local selected = release.Version == selectedVersion
                local item = instance.create("TextButton", { Text = "v" .. release.Version, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = if release.Version == data.Latest then latestVersionColor else olderVersionColor, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = Color3.fromRGB(61, 61, 61), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = index, ZIndex = 81, Parent = versionMenu })
                instance.corner(item, 4)
                instance.padding(item, 0, 8, 0, 8)
                item.MouseEnter:Connect(function() item.BackgroundTransparency = 0.95 end)
                item.MouseLeave:Connect(function() item.BackgroundTransparency = 1 end)
                if selected then
                    local check = instance.create("TextLabel", { Name = "SelectedCheck", Text = "✓", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = latestVersionColor, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.fromOffset(16, 28), ZIndex = 82, Parent = item })
                    check.Active = false
                end
                item.MouseButton1Click:Connect(function() closeVersionMenu(); selectRelease(release) end)
            end
            runtime.tween(versionMenu, runtime.makeTweenInfo(0.15, "Quad", "Out"), {
                Position = UDim2.fromOffset(math.round(x), math.round(y)),
                BackgroundTransparency = 0,
            }, win._animations)
            rotateChevron(true)
        end)
        for category, button in pairs(filterButtons) do button.MouseButton1Click:Connect(function() closeVersionMenu(); selectedCategory = category; render() end) end
        date.Text = formatReleaseDate(selectedRelease.Date)
        releaseTitle.Text = selectedRelease.Summary
        render()
        refreshFeed = function()
            local nextData = normalize(manager.getStructuredUpdates())
            data = nextData
            latest.Text = if data.Latest ~= "" then "Latest: v" .. data.Latest else "Latest: unavailable"
            closeVersionMenu()
            local nextRelease = data.Releases[1]
            for _, release in ipairs(data.Releases) do
                if release.Version == data.Latest then nextRelease = release; break end
            end
            if nextRelease then selectRelease(nextRelease) else
                selectedVersion = ""
                selectedRelease = { Version = "", Date = "", Summary = "No release notes available.", Changes = {} }
                date.Text = ""
                releaseTitle.Text = selectedRelease.Summary
                render()
            end
        end
        if manager.refreshStructured then manager.refreshStructured({ force = false }) end
    end, function()
        if feedConn then feedConn:Disconnect(); feedConn = nil end
        if stateConn then stateConn:Disconnect(); stateConn = nil end
    end, { rawBody = true, hideHeader = true, dimTransparency = 0.20, duration = 0.24, animType = "scale", scaleFade = true, placement = "right_aligned", cornerRadius = 12, surfaceToken = "panel", padding = 16 })

    if manager.onChanged and provided == nil then
        stateConn = manager.onChanged(function()
            if refreshFeed then refreshFeed() end
        end)
    end
    if manager.onStructuredChanged then
        feedConn = manager.onStructuredChanged(function(feed: any)
            if generation ~= popMgr._updatesGeneration then if feedConn then feedConn:Disconnect(); feedConn = nil end; return end
            if provided == nil then
                data = normalize(feed)
                if refreshFeed then refreshFeed() end
            end
        end)
    end
end

return updatesModal
