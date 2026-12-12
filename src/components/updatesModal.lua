--!strict
-- src/components/updatesModal.lua
-- SubUI V19 Component E — Updates overlay (370px, 14px radius, 20px gap, scale+fade, borderless)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local style = require(utility.style)

local updatesModal = {}

function updatesModal.open(popMgr: any, anchor: GuiObject, versionStr: string, onRead: (() -> ())?)
    local win = popMgr._window
    local tb = win._themeBinder
    local fw = win._framework

    popMgr:Open("Updates", anchor, "update", 370, 294, function(body)
        if onRead then pcall(onRead) end

        -- Filled Surface 1: Version block (#252525)
        local verCard = instance.create("Frame", {
            Name = "VersionBlock",
            Size = UDim2.new(1, 0, 0, 56),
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
            Text = "SubUI v" .. versionStr,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(0.55, 0, 0, 18),
            ZIndex = 64,
            Parent = verCard,
        })
        tb:bind(verTitle, "TextColor3", "text")

        local verMeta = instance.create("TextLabel", {
            Text = "Obsidian Glass  •  V19",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 19),
            Size = UDim2.new(0.65, 0, 0, 14),
            ZIndex = 64,
            Parent = verCard,
        })
        tb:bind(verMeta, "TextColor3", "muted")

        local statusText = instance.create("TextLabel", {
            Name = "UpdateStatus",
            Text = if popMgr._updateState == "Up to date" then "Up to date" elseif popMgr._updateState == "Update available" then "Update available" else "Status unknown",
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Position = UDim2.new(0.55, 0, 0, 2),
            Size = UDim2.new(0.45, 0, 0, 16),
            ZIndex = 64,
            Parent = verCard,
        }) :: TextLabel
        tb:bind(statusText, "TextColor3", "muted")

        -- Filled Surface 2: Scrollable Release Notes block (#252525)
        local notesCard = instance.create("Frame", {
            Name = "ReleaseNotesBlock",
            Size = UDim2.new(1, 0, 0, 134),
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
            Text = "Release notes",
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            ZIndex = 64,
            Parent = notesCard,
        })
        tb:bind(notesHdr, "TextColor3", "text")

        local notesScroll = instance.create("ScrollingFrame", {
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, 0, 1, -22),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ZIndex = 64,
            Parent = notesCard,
        })
        tb:bind(notesScroll, "ScrollBarImageColor3", "muted")

        local defaultNotes = "• SecureMode V2: Standard/Balanced/Strict profiles, 3-layer ZeroAsset (incl. FontFace & VideoFrame), cloneref service isolation, and transactional re-execution cleanup\n• Gen2 API & Elements: Console, Stat, Divider, Progress steps, Lock/MoveTo, and lazy section grouping\n• Performance & UI: 30-60 FPS adaptive motion, invisible scrollbars, wider dropdowns, and full lifecycle disposal"
        local notesBody = instance.create("TextLabel", {
            Text = if fw and typeof(fw.ReleaseNotes) == "string" and fw.ReleaseNotes ~= "" then fw.ReleaseNotes else defaultNotes,
            Font = Enum.Font.Gotham,
            TextSize = 11,
            LineHeight = 1.35,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 65,
            Parent = notesScroll,
        }) :: TextLabel
        tb:bind(notesBody, "TextColor3", "muted")

        -- Footer
        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 63,
            Parent = body,
        })

        local checking = false
        local checkBtn = instance.create("TextButton", {
            Name = "CheckUpdatesBtn",
            Text = "Check updates",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.fromOffset(112, 28),
            Position = UDim2.new(0, 0, 0.5, -14),
            ZIndex = 64,
            Parent = foot,
        }) :: TextButton
        instance.corner(checkBtn, style.Radii.Control)
        tb:bind(checkBtn, "TextColor3", "text")
        instance.attachHover(checkBtn, tb, "hover", "selected", nil, runtime, function() return win._animations end)

        checkBtn.MouseButton1Click:Connect(function()
            if checking then return end
            checking = true
            checkBtn.Active = false
            checkBtn.Text = "Checking..."
            statusText.Text = "Checking..."
            popMgr._updateState = "Checking"

            task.spawn(function()
                local checkFn = if fw and typeof(fw.CheckUpdates) == "function" then fw.CheckUpdates else nil
                if checkFn then
                    local ok, res = pcall(checkFn, versionStr)
                    if not body.Parent then return end
                    checking = false
                    checkBtn.Active = true
                    if ok and typeof(res) == "table" then
                        local latest = tostring(res.latest or res.version or versionStr)
                        if latest == versionStr then
                            popMgr._updateState = "Up to date"
                            statusText.Text = "Up to date"
                            checkBtn.Text = "Check updates"
                        else
                            popMgr._updateState = "Update available"
                            statusText.Text = "v" .. latest .. " available"
                            checkBtn.Text = "Check updates"
                            if typeof(res.notes) == "string" and res.notes ~= "" then
                                notesBody.Text = res.notes
                            end
                        end
                    else
                        popMgr._updateState = "Failed"
                        statusText.Text = "Check failed"
                        checkBtn.Text = "Retry"
                    end
                else
                    task.wait(0.15)
                    if not body.Parent then return end
                    checking = false
                    checkBtn.Active = true
                    popMgr._updateState = "Failed"
                    statusText.Text = "Service unavailable"
                    checkBtn.Text = "Retry"
                end
            end)
        end)

        local doneBtn = instance.create("TextButton", {
            Name = "DoneBtn",
            Text = "Done",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.fromOffset(68, 28),
            Position = UDim2.new(1, -68, 0.5, -14),
            ZIndex = 64,
            Parent = foot,
        })
        instance.corner(doneBtn, style.Radii.Control)
        tb:bind(doneBtn, "TextColor3", "ink")
        tb:bind(doneBtn, "BackgroundColor3", "accent")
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
