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
    local searchBox = win._searchBox
    local searchClearBtn = win._searchClearBtn
    local searchPop = win._searchPop
    local overlayRoot = win._overlayRoot
    local uiScale = win._uiScale
    local main = win._mainFrame

    local searchHeader = instance.create("TextButton", {
        Text = "", AutoButtonColor = false,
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
    local matches, offset, q = {}, 0, ""
    local activeSearchIdx = 1
    local currentMatchCount = 0
    local cancelBlur: (() -> ())? = nil
    local editing = false
    local revision = 0
    local desiredHeight = 0
    local disconnectAnchor: (() -> ())? = nil

    local function placeSearch(height: number)
        desiredHeight = height
        local x, y, w, h = positionEngine.compute(
            overlayRoot, searchWrap, 380, height, uiScale.Scale, 4, "below_left"
        )
        if searchPop.Position.X.Offset ~= x or searchPop.Position.Y.Offset ~= y then
            searchPop.Position = UDim2.fromOffset(x, y)
        end
        if searchPop.Size.X.Offset ~= w or searchPop.Size.Y.Offset ~= h then
            searchPop.Size = UDim2.fromOffset(w, h)
        end
    end

    local dismiss
    local function setSearchVisible(visible: boolean)
        if not visible then
            table.clear(matches)
            currentMatchCount, activeSearchIdx = 0, 1
            for _, slot in ipairs(searchPool) do slot.targetEntry = nil end
        end
        if visible == searchPop.Visible then return end
        searchPop.Visible = visible
        searchWrap.ZIndex = if visible then 68 else 12
        if visible then
            disconnectAnchor = positionEngine.bindAnchorLifecycle(searchWrap, function()
                if searchPop.Visible then placeSearch(desiredHeight) end
            end, function() dismiss(false) end, overlayRoot, uiScale)
            win._popover:SetExternalDimming(0.75, function() dismiss(false) end)
        else
            if disconnectAnchor then disconnectAnchor(); disconnectAnchor = nil end
            win._popover:SetExternalDimming(nil)
        end
    end

    local function invalidateBlur()
        revision += 1
        if cancelBlur then cancelBlur(); cancelBlur = nil end
    end
    dismiss = function(clear: boolean)
        invalidateBlur()
        editing = false
        setSearchVisible(false)
        if clear then searchBox.Text = "" end
        searchClearBtn.Visible = searchBox.Text ~= ""
        if searchBox:IsFocused() then searchBox:ReleaseFocus(false) end
    end
    initScope:add(function()
        revision += 1
        editing = false
        if disconnectAnchor then disconnectAnchor(); disconnectAnchor = nil end
    end)

    local function highlightSearchSlot(idx: number, refresh: boolean?)
        local previous = activeSearchIdx
        activeSearchIdx = idx
        for i, slot in ipairs(searchPool) do
            if not refresh and i ~= previous and i ~= idx then continue end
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
        if not entry or not searchPop.Visible or not main.Visible then return end
        dismiss(true)
        if entry.kind == "command" then
            if entry.callback and not pcall(entry.callback) then
                win:_recordDiagnostic({family="Search", mode="Command", error="Command callback failed"})
            end
            return
        end
        if not table.find(win._tabs, entry.tab) or (entry.row and not entry.row.Parent) then return end
        for i = #win._recentSearches, 1, -1 do
            if win._recentSearches[i] == entry or (entry.kind == "tab" and win._recentSearches[i].kind == "tab" and win._recentSearches[i].tab == entry.tab) then
                table.remove(win._recentSearches, i)
            end
        end
        table.insert(win._recentSearches, 1, entry)
        if #win._recentSearches > 5 then
            table.remove(win._recentSearches, #win._recentSearches)
        end

        if entry.kind == "tab" then
            if entry.tab._category then
                win:_expandCategory(entry.tab._category)
            end
            entry.tab:Select()
            return
        end
        win:_revealEntry(entry)
        if entry.row and entry.row.Parent then
            local hl = instance.stroke(entry.row, tb:get("accent"), 1.5, 0)
            if win._animations ~= false then
                runtime.tween(hl, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Transparency = 1,
                }, true)
            end
            initScope:delay(1.25, function()
                if hl and hl.Parent then hl:Destroy() end
            end)
        end
    end

    local function createSlot(slotIdx: number)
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

    local function renderPage(selectLast: boolean?)
        currentMatchCount = math.min(MAX_SEARCH_SLOTS, #matches - offset)
        searchPop.CanvasPosition = Vector2.zero
        if #matches == 0 then
            searchHeader.Visible = false
            searchEmpty.Visible = true
            for _, slot in ipairs(searchPool) do
                slot.btn.Visible = false
                slot.targetEntry = nil
            end
            searchPop.ScrollBarThickness = 0
            placeSearch(48)
            setSearchVisible(true)
            return
        end

        searchEmpty.Visible = false
        searchHeader.Visible = #matches > MAX_SEARCH_SLOTS
        if searchHeader.Visible then
            searchHdrTitle.Text = if offset+currentMatchCount < #matches then "Next results" else "First results"
            searchHdrCount.Text = string.format("%d–%d / %d",offset+1,offset+currentMatchCount,#matches)
        end

        -- Grow to the largest page actually shown, then reuse those rows.
        for i = #searchPool + 1, currentMatchCount do createSlot(i) end
        for i, slot in ipairs(searchPool) do
            local entry = matches[i+offset]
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
        highlightSearchSlot(if selectLast then currentMatchCount else 1, true)

        local contentH = (currentMatchCount * 38) + math.max(0, currentMatchCount - 1) * 2 + 16 + (if searchHeader.Visible then 22 else 0)
        local h = math.min(174, contentH)
        searchPop.ScrollBarThickness = if contentH > 174 then 2 else 0
        placeSearch(h)
        setSearchVisible(true)
    end

    local lastQ: string? = nil
    local lastKind: string? = nil
    local lastTabCount = 0
    local lastEntryCount = 0
    local lastCmdCount = 0
    local lastSearchRev = -1

    local function paintSearch(showRecentsOnEmpty: boolean?)
        local rawText = searchBox.Text
        searchClearBtn.Visible = rawText ~= ""
        if not editing or not searchBox:IsFocused() or not main.Visible or win._destroyed then return end
        q = rawText:gsub("^%s+", ""):gsub("%s+$", ""):lower()

        offset = 0

        local searchRev = win._searchRevision or 0
        if q:sub(1, 1) == ">" then
            local cmdQ = q:sub(2):gsub("^%s+", "")
            local cmdCount = #win._commands
            local canNarrow = lastKind == "cmd" and lastCmdCount == cmdCount and lastSearchRev == searchRev and lastQ ~= nil and lastQ ~= "" and cmdQ:sub(1, #lastQ) == lastQ
            if canNarrow then
                local writeIdx = 0
                for _, command in ipairs(matches) do
                    if command._searchText and command._searchText:find(cmdQ, 1, true) then
                        writeIdx += 1
                        matches[writeIdx] = command
                    end
                end
                for i = #matches, writeIdx + 1, -1 do matches[i] = nil end
            else
                table.clear(matches)
                for _, command in ipairs(win._commands) do
                    if command._searchLabel ~= command.label then
                        command._searchLabel = command.label
                        command._searchText = command.label:lower()
                    end
                    if command._searchText:find(cmdQ, 1, true) then
                        table.insert(matches, command)
                    end
                end
            end
            q = cmdQ
            lastQ, lastKind, lastCmdCount, lastSearchRev = cmdQ, "cmd", cmdCount, searchRev
        elseif q == "" then
            table.clear(matches)
            lastQ, lastKind = nil, nil
            if showRecentsOnEmpty and #win._recentSearches > 0 then
                for _, entry in ipairs(win._recentSearches) do
                    table.insert(matches, entry)
                end
            else
                setSearchVisible(false)
                return
            end
        else
            local tabCount, entryCount = #win._tabs, #win._controlEntries
            local canNarrow = lastKind == "all" and lastTabCount == tabCount and lastEntryCount == entryCount
                and lastSearchRev == searchRev and lastQ ~= nil and lastQ ~= "" and q:sub(1, #lastQ) == lastQ
            if canNarrow then
                local writeIdx = 0
                for _, m in ipairs(matches) do
                    if m.kind == "tab" then
                        local t = m.tab
                        local catName = if t._category then t._category._name else ""
                        if t._searchName ~= t._name or t._searchCat ~= catName then
                            t._searchName, t._searchCat = t._name, catName
                            t._searchText = (t._name .. " " .. catName):lower()
                        end
                        if t._searchText:find(q, 1, true) then
                            writeIdx += 1
                            matches[writeIdx] = m
                        end
                    elseif m.row and m.row.Parent and m.row.Visible ~= false and m.searchText and m.searchText:find(q, 1, true) then
                        writeIdx += 1
                        matches[writeIdx] = m
                    end
                end
                for i = #matches, writeIdx + 1, -1 do matches[i] = nil end
            else
                table.clear(matches)
                for _, t in ipairs(win._tabs) do
                    local catName = if t._category then t._category._name else ""
                    if t._searchName ~= t._name or t._searchCat ~= catName then
                        t._searchName, t._searchCat = t._name, catName
                        t._searchText = (t._name .. " " .. catName):lower()
                    end
                    if t._searchText:find(q, 1, true) then
                        table.insert(matches, {
                            label = t._name,
                            tab = t,
                            kind = "tab",
                        })
                    end
                end
                for _, entry in ipairs(win._controlEntries) do
                    if entry.row and entry.row.Parent and entry.row.Visible ~= false then
                        local catName = if entry.tab._category then entry.tab._category._name else ""
                        local tabName, groupName = entry.tab._name, entry.group._title
                        if entry.searchLabel ~= entry.label or entry.searchTab ~= tabName or entry.searchGroup ~= groupName or entry.searchCategory ~= catName then
                            entry.searchLabel, entry.searchTab, entry.searchGroup, entry.searchCategory = entry.label, tabName, groupName, catName
                            entry.searchText = (entry.label .. " " .. tabName .. " " .. groupName .. " " .. catName):lower()
                        end
                        if entry.searchText:find(q, 1, true) then
                            table.insert(matches, entry)
                        end
                    end
                end
            end
            lastQ, lastKind, lastTabCount, lastEntryCount, lastSearchRev = q, "all", tabCount, entryCount, searchRev
        end

        renderPage()
    end

    local function turnPage(back: boolean)
        if #matches <= MAX_SEARCH_SLOTS then return end
        local pages = math.ceil(#matches / MAX_SEARCH_SLOTS)
        local nextOffset = ((offset / MAX_SEARCH_SLOTS + (if back then -1 else 1)) % pages) * MAX_SEARCH_SLOTS
        if not searchBox:IsFocused() then searchBox:CaptureFocus() end
        if not searchPop.Visible or nextOffset >= #matches then return end
        offset = nextOffset
        renderPage(back)
    end
    searchHeader.MouseButton1Click:Connect(function() turnPage(false) end)

    searchClearBtn.MouseButton1Click:Connect(function() dismiss(true) end)
    searchBox:GetPropertyChangedSignal("Text"):Connect(function() paintSearch(true) end)
    searchBox.Focused:Connect(function()
        if not searchBox:IsFocused() then return end
        if not main.Visible or not win._popover:CanInteract(searchBox) then dismiss(false); return end
        invalidateBlur()
        editing = true
        local searchStroke = searchWrap:FindFirstChildOfClass("UIStroke")
        if searchStroke then
            runtime.tween(searchStroke, runtime.Presets.Fast, { Color = tb:get("accent"), Transparency = 0.05 }, win._animations)
        end
        paintSearch(true)
    end)
    searchBox.FocusLost:Connect(function(enterPressed)
        if searchBox:IsFocused() then return end
        local searchStroke = searchWrap:FindFirstChildOfClass("UIStroke")
        if searchStroke then
            runtime.tween(searchStroke, runtime.Presets.Fast, { Color = tb:get("border"), Transparency = 0.25 }, win._animations)
        end
        if not editing then return end
        editing = false
        if enterPressed and searchPop.Visible and currentMatchCount > 0 then
            local slot = searchPool[activeSearchIdx]
            if slot and slot.targetEntry then
                activateSearchEntry(slot.targetEntry)
                return
            end
        end
        if not searchPop.Visible then return end
        -- Let the result click complete after focus leaves the editor.
        local lostRevision = revision
        cancelBlur = initScope:delay(0.15, function()
            cancelBlur = nil
            if revision == lostRevision and not win._destroyed and not searchBox:IsFocused() then
                dismiss(false)
            end
        end)
    end)

    return {
        Dismiss = function() dismiss(false) end,
        Reflow = function()
            if searchPop.Visible then placeSearch(desiredHeight) end
        end,
        Refresh = function()
            if editing and searchBox:IsFocused() then paintSearch(true) else setSearchVisible(false) end
        end,
        HandleKey = function(_, keyCode: Enum.KeyCode): boolean
            if keyCode == Enum.KeyCode.Escape and searchBox:IsFocused() then
                dismiss(false)
                return true
            end
            if searchPop.Visible and currentMatchCount > 0 and searchBox:IsFocused() then
                if keyCode == Enum.KeyCode.Return or keyCode == Enum.KeyCode.KeypadEnter then
                    local slot = searchPool[activeSearchIdx]
                    if slot and slot.targetEntry then
                        activateSearchEntry(slot.targetEntry)
                    end
                elseif keyCode == Enum.KeyCode.Down then
                    if activeSearchIdx == currentMatchCount and #matches > MAX_SEARCH_SLOTS then turnPage(false)
                else highlightSearchSlot(if activeSearchIdx >= currentMatchCount then 1 else activeSearchIdx + 1) end
                elseif keyCode == Enum.KeyCode.Up then
                    if activeSearchIdx == 1 and #matches > MAX_SEARCH_SLOTS then turnPage(true)
                else highlightSearchSlot(if activeSearchIdx <= 1 then currentMatchCount else activeSearchIdx - 1) end

                end
                return true
            end
            return false
        end,
    }
end

return searchPortal
