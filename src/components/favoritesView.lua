--!strict
-- src/components/favoritesView.lua
-- Extracted Favorites workspace renderer (empty state + synchronized live control clones)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local favoritesView = {}

function favoritesView.render(win: any)
    local tb = win._themeBinder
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
        Font = Enum.Font.GothamMedium,
        TextSize = win:_fontSize(-3),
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
        TextSize = win:_fontSize(3),
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 15),
        Size = UDim2.new(1, 0, 0, 20),
        Parent = pageHeader,
    })
    tb:bind(pgTitle, "TextColor3", "text")

    local pinnedList = {}
    for _, entry in ipairs(win._controlEntries) do
        if entry.flag and win._pins[entry.flag] then
            table.insert(pinnedList, entry)
        end
    end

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
        local esStroke = instance.stroke(emptyCard, tb:get("border"), 1, style.Alpha.Border)
        tb:bind(emptyCard, "BackgroundColor3", "panel")
        tb:bind(esStroke, "Color", "border")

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

        local starIcon = icons.create("star", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(18, 18),
            Parent = iconBadge,
        })
        if starIcon then tb:bind(starIcon, "ImageColor3", "muted") end

        local esTitle = instance.create("TextLabel", {
            Text = "No pinned controls yet",
            Font = Enum.Font.GothamBold,
            TextSize = win:_fontSize(0),
            TextColor3 = tb:get("text"),
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 76),
            Size = UDim2.new(1, 0, 0, 18),
            Parent = emptyCard,
        })
        tb:bind(esTitle, "TextColor3", "text")

        local esSub = instance.create("TextLabel", {
            Text = "Right-click any control to pin it here for quick access.",
            Font = Enum.Font.Gotham,
            TextSize = win:_fontSize(-2),
            TextColor3 = tb:get("muted"),
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 98),
            Size = UDim2.new(1, 0, 0, 16),
            Parent = emptyCard,
        })
        tb:bind(esSub, "TextColor3", "muted")
        return
    end

    local card = instance.create("Frame", {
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
    local cardStroke = instance.stroke(card, tb:get("border"), 1, style.Alpha.Border)
    instance.padding(card, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding)
    instance.list(card, { Padding = UDim.new(0, style.Layout.ControlGap) })
    tb:bind(card, "BackgroundColor3", "panel")
    tb:bind(cardStroke, "Color", "border")

    local hdr = instance.create("TextLabel", {
        Text = "Pinned controls",
        Font = Enum.Font.GothamBold,
        TextSize = win:_fontSize(0),
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 26),
        Parent = card,
    })
    tb:bind(hdr, "TextColor3", "text")

    for favIdx, entry in ipairs(pinnedList) do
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
                renderedLive = true
                local clonedRow = cloned._row
                local hasList = clonedRow:FindFirstChildOfClass("UIListLayout") ~= nil
                local headHost = if hasList then clonedRow:FindFirstChild("Head") else nil
                local actionHost: GuiObject = (headHost or clonedRow) :: GuiObject
                if not hasList then
                    local rowPad = clonedRow:FindFirstChildOfClass("UIPadding")
                    if rowPad then
                        (rowPad :: UIPadding).PaddingRight = UDim.new(0, 30)
                    end
                end
                local favMenuBtn = instance.create("TextButton", {
                    Name = "ContextMenuBtn",
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundColor3 = tb:get("hover"),
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(20, 20),
                    Position = if hasList then UDim2.new(1, -20, 0.5, -10) else UDim2.new(1, 4, 0.5, -10),
                    ZIndex = 12,
                    Parent = actionHost,
                }) :: TextButton
                instance.corner(favMenuBtn, 4)
                local favDots = icons.create("more-horizontal", {
                    Name = "DotsIcon",
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(12, 12),
                    ImageTransparency = 0.45,
                    ImageColor3 = tb:get("muted"),
                    ZIndex = 13,
                    Parent = favMenuBtn,
                })
                if favDots then tb:bind(favDots, "ImageColor3", "muted") end
                instance.attachHover(favMenuBtn, tb, "transparent", "hover", nil, runtime, function() return win._animations end)

                favMenuBtn.MouseButton1Click:Connect(function()
                    win._popover:OpenContextMenu(favMenuBtn, {
                        {
                            label = "Go to " .. entry.tab._name,
                            icon = "arrow-right",
                            onClick = function()
                                entry.group:SetFolded(false)
                                entry.tab:Select()
                            end,
                        },
                        {
                            label = "Unpin from Favorites",
                            icon = "star",
                            checked = true,
                            onClick = function()
                                win._pins[entry.flag] = nil
                                if entry._syncStar then entry._syncStar() end
                                if win._configManager then win._configManager:MarkDirty() end
                                win:_renderFavorites()
                            end,
                        },
                    }, {
                        width = 165,
                        elementMenu = true,
                        noBackdrop = true,
                        gap = 0,
                        placement = "right_aligned",
                    })
                end)
            elseif cloneHolder and cloneHolder.Parent then
                cloneHolder:Destroy()
            end
        end

        if not renderedLive then
            local jumpRow = instance.create("TextButton", {
                Text = "",
                BackgroundColor3 = tb:get("row"),
                Size = UDim2.new(1, 0, 0, 38),
                Parent = card,
            })
            instance.corner(jumpRow, 5)
            instance.padding(jumpRow, 0, 10, 0, 10)
            instance.attachHover(jumpRow, tb, "row", "hover", nil, runtime, function() return win._animations end)

            local lbl = instance.create("TextLabel", {
                Text = entry.label,
                Font = Enum.Font.GothamMedium,
                TextSize = win:_fontSize(0),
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
                TextSize = win:_fontSize(-2),
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Right,
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0.65, 0),
                Size = UDim2.fromScale(0.35, 1),
                Parent = jumpRow,
            })
            tb:bind(tabLbl, "TextColor3", "muted")

            jumpRow.MouseButton1Click:Connect(function()
                entry.group:SetFolded(false)
                entry.tab:Select()
            end)
        end
    end
end

return favoritesView
