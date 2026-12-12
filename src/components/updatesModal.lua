--!strict
-- src/components/updatesModal.lua
-- SubUI V19 Component E — Updates overlay (370px, 14px radius, 20px gap, scale+fade, borderless)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local style = require(utility.style)
local icons = require(utility.icons)
local updateManager = require(utility.updateManager)

local updatesModal = {}

function updatesModal.open(popMgr: any, anchor: GuiObject, versionStr: string, onRead: (() -> ())?)
    local win = popMgr._window
    local tb = win._themeBinder
    local fw = win._framework

    popMgr:Open("Updates", anchor, "update", 340, 304, function(body)
        if onRead then pcall(onRead) end

        -- Filled Surface 1: Version block (#252525)
        local verCard = instance.create("Frame", {
            Name = "VersionBlock",
            Size = UDim2.new(1, 0, 0, 62),
            BackgroundColor3 = tb:get("filledSection"),
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 63,
            Parent = body,
        })
        instance.corner(verCard, 10)
        instance.padding(verCard, 10, 12, 10, 12)
        tb:bind(verCard, "BackgroundColor3", "filledSection")

        local verTitle = instance.create("TextLabel", {
            Name = "VersionTitle",
            Text = "SubUI v" .. versionStr,
            Font = Enum.Font.GothamBold,
            TextSize = style.Text.NotificationTitle,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(0.50, 0, 0, 18),
            ZIndex = 64,
            Parent = verCard,
        })
        tb:bind(verTitle, "TextColor3", "text")

        local verMeta = instance.create("TextLabel", {
            Name = "VersionMeta",
            Text = "Latest stable release",
            Font = Enum.Font.Gotham,
            TextSize = style.Text.Description,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 20),
            Size = UDim2.new(1, 0, 0, 14),
            ZIndex = 64,
            Parent = verCard,
        })
        tb:bind(verMeta, "TextColor3", "muted")

        local lastRefreshLabel = instance.create("TextLabel", {
            Name = "LastRefreshLabel",
            Text = "Last updated: Never",
            Font = Enum.Font.Gotham,
            TextSize = style.Text.Description,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 35),
            Size = UDim2.new(1, 0, 0, 12),
            ZIndex = 64,
            Parent = verCard,
        }) :: TextLabel
        tb:bind(lastRefreshLabel, "TextColor3", "muted")

        local statusText = instance.create("TextLabel", {
            Name = "UpdateStatus",
            Text = "Checking for updates...",
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.ComponentValue,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.new(0.45, 0, 0, 2),
            Size = UDim2.new(0.55, 0, 0, 16),
            ZIndex = 64,
            Parent = verCard,
        }) :: TextLabel
        tb:bind(statusText, "TextColor3", "muted")

        -- Filled Surface 2: Scrollable Release Notes block (#252525)
        local notesCard = instance.create("Frame", {
            Name = "ReleaseNotesBlock",
            Size = UDim2.new(1, 0, 0, 138),
            BackgroundColor3 = tb:get("filledSection"),
            BorderSizePixel = 0,
            LayoutOrder = 2,
            ZIndex = 63,
            Parent = body,
        })
        instance.corner(notesCard, 10)
        instance.padding(notesCard, 10, 12, 10, 12)
        tb:bind(notesCard, "BackgroundColor3", "filledSection")

        local notesHdr = instance.create("TextLabel", {
            Name = "ReleaseNotesHeader",
            Text = "Release notes",
            Font = Enum.Font.GothamBold,
            TextSize = style.Text.NotificationTitle,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            ZIndex = 64,
            Parent = notesCard,
        })
        tb:bind(notesHdr, "TextColor3", "text")

        local notesScroll = instance.create("ScrollingFrame", {
            Name = "ReleaseNotesScroll",
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, 0, 1, -22),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ZIndex = 64,
            Parent = notesCard,
        }) :: ScrollingFrame
        tb:bind(notesScroll, "ScrollBarImageColor3", "muted")
        instance.list(notesScroll, { Padding = UDim.new(0, 4) })

        local renderedLabels: { TextLabel } = {}

        local function clearRenderedNotes()
            for _, lbl in ipairs(renderedLabels) do
                pcall(function() lbl:Destroy() end)
            end
            table.clear(renderedLabels)
        end

        local function renderMarkdownBlocks(blocks: { any }, fallbackMsg: string?)
            clearRenderedNotes()
            if not blocks or #blocks == 0 then
                local emptyLbl = instance.create("TextLabel", {
                    Name = "NotesFallback",
                    Text = fallbackMsg or "Loading release notes...",
                    Font = Enum.Font.Gotham,
                    TextSize = style.Text.Description,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextWrapped = true,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -6, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    LayoutOrder = 1,
                    ZIndex = 65,
                    Parent = notesScroll,
                }) :: TextLabel
                tb:bind(emptyLbl, "TextColor3", "muted")
                table.insert(renderedLabels, emptyLbl)
                return
            end

            for idx, blk in ipairs(blocks) do
                local isHeading = (blk.kind == "heading")
                local token = if isHeading then "text" else "muted"
                local fontSize = if isHeading then (if blk.level == 1 then style.Text.NotificationTitle else style.Text.Description) else style.Text.Description
                local lbl = instance.create("TextLabel", {
                    Name = "NoteBlock_" .. tostring(idx),
                    Text = blk.richText or blk.rawText or "",
                    RichText = true,
                    Font = if isHeading then Enum.Font.GothamBold else Enum.Font.Gotham,
                    TextSize = fontSize,
                    LineHeight = 1.25,
                    TextColor3 = tb:get(token),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextWrapped = true,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -6, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    LayoutOrder = idx,
                    ZIndex = 65,
                    Parent = notesScroll,
                }) :: TextLabel
                tb:bind(lbl, "TextColor3", token)
                table.insert(renderedLabels, lbl)
            end
        end

        -- Footer
        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 63,
            Parent = body,
        })

        local checkBtn = instance.create("TextButton", {
            Name = "CheckUpdatesBtn",
            Text = "",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.ComponentValue,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.fromOffset(24, 24),
            Position = UDim2.new(1, -116, 0.5, -12),
            ZIndex = 64,
            Parent = foot,
        }) :: TextButton
        instance.corner(checkBtn, style.Radii.Control)
        local refreshIcon = icons.create("rotate-cw", { Name = "RefreshIcon", Role = "inlineAction", Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = checkBtn })
        if refreshIcon then tb:bind(refreshIcon, "ImageColor3", "muted") end
        tb:bind(checkBtn, "TextColor3", "text")
        instance.attachHover(checkBtn, tb, "hover", "selected", nil, runtime, function() return win._animations end)

        local function applyState(st: any)
            if not body.Parent then
                return
            end
            statusText.Text = tostring(st.status or "Checking for updates...")
            popMgr._updateState = statusText.Text

            if st.checking then
                checkBtn.Active = false
                if refreshIcon then refreshIcon.Rotation = 0 end
            else
                checkBtn.Active = true
            end

            local metaParts: { string } = {}
            if st.title and st.title ~= "" then
                table.insert(metaParts, st.title)
            else
                table.insert(metaParts, "Latest stable release")
            end
            if st.remoteVersion and st.remoteVersion ~= "" then
                table.insert(metaParts, "Latest v" .. st.remoteVersion)
            end
            if st.releaseDate and st.releaseDate ~= "" then
                table.insert(metaParts, st.releaseDate)
            end
            verMeta.Text = table.concat(metaParts, "  •  ")

            if st.lastRefreshedAt and st.lastRefreshedAt ~= "" then
                lastRefreshLabel.Text = "Last updated: " .. st.lastRefreshedAt .. (if st.fromCache then " (cached)" else "")
            else
                lastRefreshLabel.Text = "Last updated: Never"
            end

            local fallbackMsg = if st.status == "Unable to connect"
                then "Unable to connect to GitHub. Click Check updates to retry."
                elseif st.checking then "Checking for updates..."
                else "No release notes available."
            renderMarkdownBlocks(st.blocks, fallbackMsg)
        end

        applyState(updateManager.getState())

        local stateConn = updateManager.onChanged(function(st)
            applyState(st)
        end)

        local destConn
        destConn = body.Destroying:Connect(function()
            if stateConn then pcall(function() stateConn:Disconnect() end) end
            if destConn then pcall(function() destConn:Disconnect() end) end
            clearRenderedNotes()
        end)

        checkBtn.MouseButton1Click:Connect(function()
            if fw and typeof(fw.CheckUpdates) == "function" then
                updateManager.setFetcher(function(_url)
                    local ok, res = pcall(fw.CheckUpdates, versionStr)
                    if ok and typeof(res) == "table" then
                        return string.format(
                            "Version: %s\nTitle: %s\n\n%s",
                            tostring(res.latest or res.version or versionStr),
                            tostring(res.title or "SubUI Update"),
                            tostring(res.notes or "- Up to date")
                        )
                    end
                    error("check_failed")
                end)
            end
            updateManager.checkUpdates({ force = true })
        end)

        local doneBtn = instance.create("TextButton", {
            Name = "DoneBtn",
            Text = "Done",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = style.Text.ComponentValue,
            TextColor3 = tb:get("ink"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(68, 28),
            Position = UDim2.new(1, -68, 0.5, -14),
            ZIndex = 64,
            Parent = foot,
        })
        instance.corner(doneBtn, style.Radii.Control)
        tb:bind(doneBtn, "TextColor3", "ink")
        doneBtn.MouseButton1Click:Connect(function() popMgr:Close() end)
    end, nil, {
        hideScrollbar = true,
        dimTransparency = 0.20,
        duration = 0.16,
        animType = "scale",
        gap = 20,
        placement = "right_aligned",
        cornerRadius = 14,
    })
end

return updatesModal
