--!strict
-- src/components/navigation/favoritesView.lua
-- Extracted Favorites workspace renderer (empty state + synchronized live control clones)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local favoritesView = {}

function favoritesView.pruneFlag(win: any, flag: string)
    local cache = win._favoriteCache
    if not cache or not cache.items then return end
    for entry, item in pairs(cache.items) do
        if entry.flag == flag then
            pcall(function() item:Destroy() end)
            cache.items[entry] = nil
        end
    end
end

function favoritesView.render(win: any)
    local tb = win._themeBinder
    local pinnedList, keep = {}, {}
    for _, entry in ipairs(win._controlEntries) do
        if entry.flag and win._pins[entry.flag] then
            table.insert(pinnedList, entry)
            keep[entry] = true
        end
    end
    local cache = win._favoriteCache
    local card = cache and cache.card
    if not card or not card.Parent or #pinnedList == 0 then
        cache = {items={}}
        win._favoriteCache = cache
        for _, ch in ipairs(win._favPage:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end

        local pageHeader = instance.create("Frame", {
            Name = "PageHeader",
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundTransparency = 1,
            LayoutOrder = 0,
            Parent = win._favPage,
        })
        local crumb = instance.create("TextLabel", {
            Text = "Workspace",
            Font = Enum.Font.Gotham,
            TextSize = style.Text.Description,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            Parent = pageHeader,
        })
        tb:bind(crumb, "TextColor3", "muted")
        local pgTitle = instance.create("TextLabel", {
            Text = "Favorites",
            Font = Enum.Font.GothamBold,
            TextSize = style.Text.PopupTitle,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 15),
            Size = UDim2.new(1, 0, 0, 20),
            Parent = pageHeader,
        })
        tb:bind(pgTitle, "TextColor3", "text")


        if #pinnedList == 0 then
            local emptyCard = instance.create("Frame", {
                Name = "EmptyState",
                Size = UDim2.new(1, 0, 0, 154),
                BackgroundColor3 = tb:get("panel"),
                BackgroundTransparency = style.Alpha.Panel,
                BorderSizePixel = 0,
                LayoutOrder = 1,
                Parent = win._favPage,
            })
            instance.corner(emptyCard, style.Radii.Panel)
            tb:bind(emptyCard, "BackgroundColor3", "panel")

            local iconBadge = instance.create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 28),
                Size = UDim2.fromOffset(38, 38),
                BackgroundColor3 = tb:get("input"),
                BorderSizePixel = 0,
                Parent = emptyCard,
            })
            instance.corner(iconBadge, style.Radii.Pill)
            tb:bind(iconBadge, "BackgroundColor3", "input")

            local starIcon = icons._render("Standard", "star", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(18, 18),
                Parent = iconBadge,
            })
            if starIcon then tb:bind(starIcon, "ImageColor3", "muted") end

            local esTitle = instance.create("TextLabel", {
                Text = "No favorites yet",
                Font = Enum.Font.GothamBold,
                TextSize = style.Text.PopupTitle,
                TextColor3 = tb:get("text"),
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 76),
                Size = UDim2.new(1, 0, 0, 18),
                Parent = emptyCard,
            })
            tb:bind(esTitle, "TextColor3", "text")

            local esSub = instance.create("TextLabel", {
                Text = "Hover over a control and select its star to add it here.",
                Font = Enum.Font.Gotham,
                TextSize = style.Text.Description,
                TextColor3 = tb:get("muted"),
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 98),
                Size = UDim2.new(1, 0, 0, 16),
                Parent = emptyCard,
            })
            tb:bind(esSub, "TextColor3", "muted")
            return
        end

        card = instance.create("Frame", {
            Name = "FavoritesPanel",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = tb:get("panel"),
            BackgroundTransparency = style.Alpha.Panel,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            Parent = win._favPage,
        })
        instance.corner(card, style.Radii.Panel)
        instance.padding(card, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding)
        instance.list(card, { Padding = UDim.new(0, style.Layout.ControlGap) })
        tb:bind(card, "BackgroundColor3", "panel")

        local hdr = instance.create("TextLabel", {
            Text = "Favorites",
            Font = Enum.Font.GothamBold,
            TextSize = style.Text.PopupTitle,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 26),
            Parent = card,
        })
        tb:bind(hdr, "TextColor3", "text")
        cache.card = card
    end
    for entry, item in pairs(cache.items) do
        if not keep[entry] or not item.Parent then
            item:Destroy()
            cache.items[entry] = nil
        end
    end

    for favIdx, entry in ipairs(pinnedList) do
        if cache.items[entry] then
            cache.items[entry].LayoutOrder = favIdx
            continue
        end
        local renderedLive = false
        if entry.props and entry.group and entry.group._buildLiveClone then
            local cloneHolder = instance.create("Frame", {
                Name = "FavLiveItem",
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = favIdx,
                Parent = card,
            })
            local ok, cloned = pcall(function()
                return entry.group:_buildLiveClone(cloneHolder, entry.kind, entry.props)
            end)
            if ok and cloned and cloned._row then
                cache.items[entry] = cloneHolder
                renderedLive = true
                if cloned._rowMeta and cloned._rowMeta.favBtn then
                    local rMeta = cloned._rowMeta
                    if rMeta.setFavorited then
                        rMeta.setFavorited(true)
                    end
                    rMeta.favBtn.MouseButton1Click:Connect(function()
                        if win._popover and not win._popover:CanInteract(rMeta.favBtn) then return end
                        win._pins[entry.flag] = nil
                        if entry._syncStar then entry._syncStar() end
                        if win._configManager then win._configManager:MarkDirty() end
                        win:_renderFavorites()
                    end)
                end
            elseif cloneHolder and cloneHolder.Parent then
                cloneHolder:Destroy()
            end
        end

        if not renderedLive then
            local jumpRow = instance.create("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = tb:get("row"),
                Size = UDim2.new(1, 0, 0, 38),
                Parent = card,
            })
            cache.items[entry] = jumpRow
            jumpRow.LayoutOrder = favIdx
            instance.corner(jumpRow, 5)
            instance.padding(jumpRow, 0, 10, 0, 10)
            instance.attachHover(jumpRow, tb, "row", "hover", nil, runtime, function() return win._animations end)

            local lbl = instance.create("TextLabel", {
                Text = entry.label,
                Font = Enum.Font.GothamMedium,
                TextSize = style.Text.ComponentName,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(0.65, 1),
                Parent = jumpRow,
            })
            tb:bind(lbl, "TextColor3", "text")

            local tabLbl = instance.create("TextLabel", {
                Text = entry.tab._name .. " >",
                Font = Enum.Font.Gotham,
                TextSize = style.Text.Description,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Right,
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0.65, 0),
                Size = UDim2.fromScale(0.35, 1),
                Parent = jumpRow,
            })
            tb:bind(tabLbl, "TextColor3", "muted")

            jumpRow.MouseButton1Click:Connect(function()
                if win._popover and not win._popover:CanInteract(jumpRow) then return end
                win:_revealEntry(entry)
            end)
        end
    end
end

return favoritesView
