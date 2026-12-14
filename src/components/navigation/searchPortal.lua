--!strict
-- src/components/navigation/searchPortal.lua
-- SubUI V19 Component H — Object-pooled Ctrl+K global search portal

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local positionEngine = require(utility.positionEngine)

local searchPortal = {}

local MAX_SEARCH_SLOTS = 12
local kindIconMap: { [string]: string } = {
    toggle = "toggle-right",
    checkbox = "check-square",
    segmented = "columns-2",
    input = "text-cursor-input",
    stepper = "sliders-horizontal",
    progress = "loader",
    status = "activity",
    slider = "sliders-horizontal",
    dual = "sliders-horizontal",
    dropdown = "chevron-down",
    multi = "layers",
    color = "palette",
    keybind = "keyboard",
    button = "mouse-pointer-click",
    paragraph = "file-text",
    radiogroup = "circle-dot",
    checkboxgroup = "check-square",
    autocomplete = "search",
    taginput = "tag",
    imageviewer = "image",
    prioritylist = "list-ordered",
    tab = "folder",
    control = "search",
}

local function emphasizeMatch(text: string, query: string): string
    if query == "" then return runtime.escapeRichText(text) end
    local lowerText = text:lower()
    local lowerQuery = query:lower()
    local cursor = 1
    local pieces: { string } = {}
    while cursor <= #text do
        local startPos, endPos = lowerText:find(lowerQuery, cursor, true)
        if not startPos then
            table.insert(pieces, runtime.escapeRichText(text:sub(cursor)))
            break
        end
        if startPos > cursor then
            table.insert(pieces, runtime.escapeRichText(text:sub(cursor, startPos - 1)))
        end
        table.insert(pieces, "<b>" .. runtime.escapeRichText(text:sub(startPos, endPos)) .. "</b>")
        cursor = endPos + 1
    end
    return table.concat(pieces)
end

function searchPortal.attach(win: any, initScope: any)
    local tb = win._themeBinder
    local searchWrap = win._searchWrap
    local searchIcon = win._searchIcon
    local searchBox = win._searchBox
    local searchClearBtn = win._searchClearBtn
    local searchPop = win._searchPop
    local overlayRoot = win._overlayRoot
    local uiScale = win._uiScale
    local main = win._mainFrame

    local searchHeader = instance.create("Frame", {
        Name = "SearchHeader",
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Visible = false,
        LayoutOrder = 0,
        ZIndex = 37,
        Parent = searchPop,
    })
    instance.padding(searchHeader, 0, 6, 0, 6)

    local searchHdrTitle = instance.create("TextLabel", {
        Text = "",
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.ComponentName,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(0.6, 1),
        ZIndex = 38,
        Parent = searchHeader,
    })
    tb:bind(searchHdrTitle, "TextColor3", "muted")

    local searchHdrCount = instance.create("TextLabel", {
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = style.Text.Description,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Right,
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.6, 0),
        Size = UDim2.fromScale(0.4, 1),
        ZIndex = 38,
        Parent = searchHeader,
    })
    tb:bind(searchHdrCount, "TextColor3", "muted")

    local searchEmpty = instance.create("TextLabel", {
        Name = "EmptyNotice",
        Text = "No matching controls found.",
        Font = Enum.Font.GothamMedium,
        TextSize = style.Text.ComponentName,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34),
        Visible = false,
        LayoutOrder = 1,
        ZIndex = 37,
        Parent = searchPop,
    })
    instance.padding(searchEmpty, 0, 8, 0, 8)
    tb:bind(searchEmpty, "TextColor3", "muted")

    type SearchSlot = {
        btn: TextButton,
        accentBar: Frame,
        icon: ImageLabel?,
        label: TextLabel,
        badge: TextLabel,
        targetEntry: any,
    }
    local searchPool: { SearchSlot } = {}
    local activeSearchIdx = 1
    local currentMatchCount = 0
    local suppressSearchPaint = false

    local function setSearchVisible(visible: boolean)
        searchPop.Visible = visible
        if visible then
            searchWrap.ZIndex = 68
            if searchIcon then searchIcon.ZIndex = 69 end
            searchBox.ZIndex = 69
            searchClearBtn.ZIndex = 70
            win._popover:SetExternalDimming(0.75, function()
                setSearchVisible(false)
                searchBox:ReleaseFocus()
            end)
        else
            searchWrap.ZIndex = 12
            if searchIcon then searchIcon.ZIndex = 13 end
            searchBox.ZIndex = 13
            searchClearBtn.ZIndex = 14
            win._popover:SetExternalDimming(nil)
        end
    end

    local function highlightSearchSlot(idx: number)
        activeSearchIdx = idx
        for i = 1, MAX_SEARCH_SLOTS do
            local slot = searchPool[i]
            if slot.btn.Visible then
                local isSel = (i == activeSearchIdx)
                slot.btn.BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover")
                slot.btn.BackgroundTransparency = if isSel then 0 else 1
                slot.accentBar.BackgroundColor3 = tb:get("accent")
                slot.accentBar.BackgroundTransparency = 1
                slot.label.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                if slot.icon then
                    icons.setColor(slot.icon, if isSel then tb:get("accent") else tb:get("muted"))
                end
            end
        end
    end

    local function activateSearchEntry(entry: any)
        if not entry then return end
        if entry.kind == "command" then
            setSearchVisible(false)
            searchBox.Text = ""
            if entry.callback then entry.callback() end
            return
        end
        for i = #win._recentSearches, 1, -1 do
            if win._recentSearches[i] == entry then
                table.remove(win._recentSearches, i)
            end
        end
        table.insert(win._recentSearches, 1, entry)
        if #win._recentSearches > 5 then
            table.remove(win._recentSearches, #win._recentSearches)
        end

        suppressSearchPaint = true
        setSearchVisible(false)
        searchBox.Text = ""
        suppressSearchPaint = false
        if entry.kind == "tab" then
            if entry.tab._category then
                win:_expandCategory(entry.tab._category)
            end
            entry.tab:Select()
            return
        end
        local ancestor = entry.group
        while ancestor do
            ancestor:SetFolded(false)
            ancestor = ancestor._parentGroup
        end
        if entry.tab._category then
            win:_expandCategory(entry.tab._category)
        end
        entry.tab:Select()
        if entry.row and entry.row.Parent then
            local page = entry.tab._page
            if page then
                local relY = (entry.row.AbsolutePosition.Y - page.AbsolutePosition.Y) / math.max(0.5, win._scale)
                page.CanvasPosition = Vector2.new(0, math.max(0, page.CanvasPosition.Y + relY - 80))
            end
            local hl = instance.stroke(entry.row, tb:get("accent"), 1.5, 0)
            runtime.tween(hl, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Transparency = 1,
            }, win._animations)
            initScope:delay(1.25, function()
                if hl and hl.Parent then hl:Destroy() end
            end)
        end
    end

    for slotIdx = 1, MAX_SEARCH_SLOTS do
        local resBtn = instance.create("TextButton", {
            Name = "ResultSlot_" .. tostring(slotIdx),
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("selected"),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 38),
            Visible = false,
            LayoutOrder = slotIdx,
            ZIndex = 37,
            Parent = searchPop,
        }) :: TextButton
        instance.corner(resBtn, style.Radii.Control)
        instance.padding(resBtn, 0, 10, 0, 12)

        local selBar = instance.create("Frame", {
            Name = "FocusMarker",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, -10, 0.5, 0),
            Size = UDim2.fromOffset(2, 16),
            BackgroundColor3 = tb:get("accent"),
            BackgroundTransparency = 1,
            Visible = false,
            BorderSizePixel = 0,
            ZIndex = 38,
            Parent = resBtn,
        })
        instance.corner(selBar, 1)

        local ic = icons._render("Inline", "search", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            ZIndex = 38,
            Parent = resBtn,
        })
        if ic then tb:bind(ic, "ImageColor3", "muted") end

        local lbl = instance.create("TextLabel", {
            Text = "",
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.ComponentName,
            RichText = true,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(22, 0),
            Size = UDim2.new(0.58, -22, 1, 0),
            ZIndex = 38,
            Parent = resBtn,
        }) :: TextLabel
        tb:bind(lbl, "TextColor3", "text")

        local badge = instance.create("TextLabel", {
            Text = "",
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.ComponentName,
            RichText = true,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.58, 0),
            Size = UDim2.fromScale(0.42, 1),
            ZIndex = 38,
            Parent = resBtn,
        }) :: TextLabel
        tb:bind(badge, "TextColor3", "muted")

        local slot: SearchSlot = {
            btn = resBtn,
            accentBar = selBar,
            icon = ic,
            label = lbl,
            badge = badge,
            targetEntry = nil,
        }
        searchPool[slotIdx] = slot

        resBtn.MouseEnter:Connect(function()
            highlightSearchSlot(slotIdx)
        end)

        resBtn.MouseButton1Click:Connect(function()
            activateSearchEntry(slot.targetEntry)
        end)
    end

    local function placeSearch(height: number)
        local x, y, w, h = positionEngine.compute(
            overlayRoot,
            searchWrap,
            380,
            height,
            win._scale or 1,
            4,
            "below_left"
        )
        searchPop.Position = UDim2.fromOffset(x, y)
        searchPop.Size = UDim2.fromOffset(w, h)
    end

    instance.own(searchPop, positionEngine.bindAnchorLifecycle(searchWrap, function()
        if searchPop.Visible then placeSearch(searchPop.Size.Y.Offset) end
    end, function()
        setSearchVisible(false)
    end, overlayRoot, uiScale, main))

    local function paintSearch(showRecentsOnEmpty: boolean?)
        local rawText = searchBox.Text
        searchClearBtn.Visible = (rawText ~= "")
        local q = rawText:gsub("^%s+", ""):gsub("%s+$", ""):lower()

        local matches = {}
        local totalMatches = 0

        if q:sub(1, 1) == ">" then
            q = q:sub(2):gsub("^%s+", "")
            for _, command in ipairs(win._commands) do
                if command.label:lower():find(q, 1, true) then
                    totalMatches += 1
                    if #matches < MAX_SEARCH_SLOTS then table.insert(matches, command) end
                end
            end
        elseif q == "" then
            if showRecentsOnEmpty and #win._recentSearches > 0 then
                for _, entry in ipairs(win._recentSearches) do
                    totalMatches += 1
                    table.insert(matches, entry)
                end
            else
                setSearchVisible(false)
                return
            end
        else
            for _, t in ipairs(win._tabs) do
                local catName = if t._category then t._category._name else ""
                local hay = (t._name .. " " .. catName):lower()
                if hay:find(q, 1, true) then
                    totalMatches += 1
                    if #matches < MAX_SEARCH_SLOTS then
                        table.insert(matches, {
                            label = t._name,
                            tab = t,
                            kind = "tab",
                        })
                    end
                end
            end
            for _, entry in ipairs(win:_orderedEntries()) do
                if entry.row and entry.row.Parent and entry.row.Visible ~= false then
                    local catName = if entry.tab._category then entry.tab._category._name else ""
                    local hay = (entry.label .. " " .. entry.tab._name .. " " .. entry.group._title .. " " .. catName):lower()
                    if hay:find(q, 1, true) then
                        totalMatches += 1
                        if #matches < MAX_SEARCH_SLOTS then
                            table.insert(matches, entry)
                        end
                    end
                end
            end
        end

        currentMatchCount = #matches
        if #matches == 0 then
            searchHeader.Visible = false
            searchEmpty.Visible = true
            for i = 1, MAX_SEARCH_SLOTS do
                searchPool[i].btn.Visible = false
                searchPool[i].targetEntry = nil
            end
            searchPop.ScrollBarThickness = 0
            placeSearch(48)
            setSearchVisible(true)
            return
        end

        searchEmpty.Visible = false
        searchHeader.Visible = false

        for i = 1, MAX_SEARCH_SLOTS do
            local slot = searchPool[i]
            local entry = matches[i]
            if entry then
                slot.targetEntry = entry
                slot.label.Text = emphasizeMatch(entry.label, q)
                local catPrefix = if entry.tab and entry.tab._category then (entry.tab._category._name .. " / ") else ""
                local pathText = if entry.kind == "command" then "Command" elseif entry.kind == "tab" then (catPrefix .. "Page") else (catPrefix .. entry.tab._name)
                slot.badge.Text = emphasizeMatch(pathText, q)
                local iconName = kindIconMap[string.lower(tostring(entry.kind or "control"))] or "search"
                if slot.icon then
                    icons.setIcon(slot.icon, iconName)
                end
                slot.btn.Visible = true
            else
                slot.btn.Visible = false
                slot.targetEntry = nil
            end
        end
        highlightSearchSlot(1)

        local contentH = (#matches * 38) + math.max(0, #matches - 1) * 2 + 16
        local h = math.min(174, contentH)
        searchPop.ScrollBarThickness = if contentH > 174 then 2 else 0
        placeSearch(h)
        setSearchVisible(true)
    end

    searchClearBtn.MouseButton1Click:Connect(function()
        suppressSearchPaint = true
        searchBox.Text = ""
        setSearchVisible(false)
        suppressSearchPaint = false
    end)

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        if suppressSearchPaint then return end
        paintSearch(true)
    end)
    searchBox.Focused:Connect(function()
        local searchStroke = searchWrap:FindFirstChildOfClass("UIStroke")
        if searchStroke then
            runtime.tween(searchStroke, runtime.Presets.Fast, { Color = tb:get("accent"), Transparency = 0.05 }, win._animations)
        end
        paintSearch(true)
    end)
    searchBox.FocusLost:Connect(function(enterPressed)
        local searchStroke = searchWrap:FindFirstChildOfClass("UIStroke")
        if searchStroke then
            runtime.tween(searchStroke, runtime.Presets.Fast, { Color = tb:get("border"), Transparency = 0.25 }, win._animations)
        end
        if enterPressed and searchPop.Visible and currentMatchCount > 0 then
            local slot = searchPool[activeSearchIdx]
            if slot and slot.targetEntry then
                activateSearchEntry(slot.targetEntry)
                return
            end
        end
        initScope:delay(0.15, function()
            if not win._destroyed and searchBox.Parent and not searchBox:IsFocused() then
                setSearchVisible(false)
            end
        end)
    end)

    return {
        HandleKey = function(_, keyCode: Enum.KeyCode): boolean
            if keyCode == Enum.KeyCode.Escape and searchBox:IsFocused() then
                setSearchVisible(false)
                searchBox:ReleaseFocus()
                return true
            end
            if searchPop.Visible and currentMatchCount > 0 and searchBox:IsFocused() then
                if keyCode == Enum.KeyCode.Return or keyCode == Enum.KeyCode.KeypadEnter then
                    local slot = searchPool[activeSearchIdx]
                    if slot and slot.targetEntry then
                        searchBox:ReleaseFocus(false)
                        activateSearchEntry(slot.targetEntry)
                    end
                elseif keyCode == Enum.KeyCode.Down then
                    highlightSearchSlot(if activeSearchIdx >= currentMatchCount then 1 else activeSearchIdx + 1)
                elseif keyCode == Enum.KeyCode.Up then
                    highlightSearchSlot(if activeSearchIdx <= 1 then currentMatchCount else activeSearchIdx - 1)

                end
                return true
            end
            return false
        end,
    }
end

return searchPortal
