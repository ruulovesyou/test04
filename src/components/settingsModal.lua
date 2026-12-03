--!strict
-- src/components/settingsModal.lua
-- SubUI V19 Component F — UI Settings overlay (320px, 344px height, Themes / UI Settings / Save Configs)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local themes = require(script.Parent.Parent.themes)

local settingsModal = {}

function settingsModal.open(popMgr: any, anchor: GuiObject, initialTab: string?)
    if initialTab then
        popMgr._settingsTab = initialTab
    end
    local win = popMgr._window
    local tb = win._themeBinder
    local dragConns: { RBXScriptConnection } = {}
    local function cleanupSettingsDrags()
        for _, c in ipairs(dragConns) do c:Disconnect() end
        table.clear(dragConns)
    end

    popMgr:Open("Settings", anchor, "settings", 320, 344, function(body)
        local tabBar = instance.create("Frame", {
            Name = "SettingsTabs",
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            ZIndex = 63,
            Parent = body,
        })
        instance.list(tabBar, {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 6),
        })

        local tabNames = { "Themes", "UI Settings", "Save Configs" }
        local tabBtns: { TextButton } = {}
        local tabPages: { [string]: Frame } = {}

        local contentScroll = instance.create("ScrollingFrame", {
            Name = "SettingsScroll",
            Size = UDim2.new(1, 0, 0, 210),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            LayoutOrder = 2,
            ZIndex = 63,
            Parent = body,
        })
        tb:bind(contentScroll, "ScrollBarImageColor3", "muted")

        for _, name in ipairs(tabNames) do
            local pageFrame = instance.create("Frame", {
                Name = "Page_" .. name,
                Size = UDim2.new(1, -2, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = (name == popMgr._settingsTab),
                ZIndex = 64,
                Parent = contentScroll,
            })
            instance.list(pageFrame, { Padding = UDim.new(0, 4) })
            tabPages[name] = pageFrame
        end

        local function switchSettingsTab(targetName: string, animated: boolean)
            popMgr._settingsTab = targetName
            contentScroll.CanvasPosition = Vector2.zero
            for i, name in ipairs(tabNames) do
                local isSel = (name == targetName)
                local btn = tabBtns[i]
                if btn then
                    btn.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                    runtime.tween(btn, runtime.Presets.Fast, {
                        BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                        BackgroundTransparency = if isSel then 0 else 1,
                        TextColor3 = if isSel then tb:get("text") else tb:get("muted"),
                    }, animated and win._animations)
                end
                tabPages[name].Visible = isSel
            end
        end

        for idx, name in ipairs(tabNames) do
            local isSel = (popMgr._settingsTab == name)
            local tBtn = instance.create("TextButton", {
                Name = "Tab_" .. name,
                Text = name,
                AutoButtonColor = false,
                Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = if isSel then tb:get("text") else tb:get("muted"),
                BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                BackgroundTransparency = if isSel then 0 else 1,
                Size = UDim2.new(1 / 3, -4, 1, 0),
                LayoutOrder = idx,
                ZIndex = 64,
                Parent = tabBar,
            }) :: TextButton
            instance.corner(tBtn, 6)
            tabBtns[idx] = tBtn
            tBtn.MouseButton1Click:Connect(function()
                switchSettingsTab(name, true)
            end)
        end

        -- TAB 1: THEMES
        local themesPage = tabPages["Themes"]
        local themeRows: { [string]: { row: TextButton, label: TextLabel, check: ImageLabel? } } = {}

        local function updateThemeSelectionVisual()
            for tName, item in pairs(themeRows) do
                local isSel = (win._themeName == tName)
                item.label.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                item.row.BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover")
                item.row.BackgroundTransparency = if isSel then 0.2 else 1
                if item.check then
                    item.check.Visible = isSel
                    item.check.ImageColor3 = tb:get("accent")
                end
            end
        end

        for idx, tName in ipairs(themes.list()) do
            local pal = themes.get(tName)
            local isSel = (win._themeName == tName)
            local tRow = instance.create("TextButton", {
                Name = "Theme_" .. tName,
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                BackgroundTransparency = if isSel then 0.2 else 1,
                Size = UDim2.new(1, 0, 0, 32),
                LayoutOrder = idx,
                ZIndex = 64,
                Parent = themesPage,
            }) :: TextButton
            instance.corner(tRow, 6)
            instance.padding(tRow, 0, 8, 0, 8)

            for sIdx, key in ipairs({ "main", "panel", "hover", "accent" }) do
                local dot = instance.create("Frame", {
                    Size = UDim2.fromOffset(9, 9),
                    Position = UDim2.new(0, (sIdx - 1) * 11, 0.5, -4),
                    BackgroundColor3 = pal[key],
                    BorderSizePixel = 0,
                    ZIndex = 65,
                    Parent = tRow,
                })
                instance.corner(dot, 5)
            end

            local lbl = instance.create("TextLabel", {
                Text = tName,
                Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(52, 0),
                Size = UDim2.new(1, -74, 1, 0),
                ZIndex = 65,
                Parent = tRow,
            }) :: TextLabel
            tb:bind(lbl, "TextColor3", "text")

            local chk = icons.create("check", {
                Size = UDim2.fromOffset(14, 14),
                Position = UDim2.new(1, -14, 0.5, -7),
                Visible = isSel,
                ZIndex = 65,
                Parent = tRow,
            })
            if chk then tb:bind(chk, "ImageColor3", "accent") end

            themeRows[tName] = { row = tRow, label = lbl, check = chk }

            tRow.MouseEnter:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundColor3 = tb:get("hover"), BackgroundTransparency = 0.35 }, win._animations)
                end
            end)
            tRow.MouseLeave:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundTransparency = 1 }, win._animations)
                end
            end)
            tRow.MouseButton1Click:Connect(function()
                win:SetTheme(tName)
                updateThemeSelectionVisual()
            end)
        end

        -- TAB 2: UI SETTINGS
        local uiPage = tabPages["UI Settings"]

        local scaleCard = instance.create("Frame", {
            Name = "UIScaleCard",
            Size = UDim2.new(1, 0, 0, 56),
            BackgroundColor3 = tb:get("filledSection"),
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 64,
            Parent = uiPage,
        })
        instance.corner(scaleCard, 10)
        instance.padding(scaleCard, 8, 10, 8, 10)
        tb:bind(scaleCard, "BackgroundColor3", "filledSection")

        local scaleTitle = instance.create("TextLabel", {
            Text = "UI scale",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(0.45, 0, 0, 18),
            ZIndex = 65,
            Parent = scaleCard,
        })
        tb:bind(scaleTitle, "TextColor3", "text")

        local scaleReadout = instance.create("TextLabel", {
            Name = "ScaleValue",
            Text = string.format("%.2fx", win._scale),
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("selected"),
            Size = UDim2.fromOffset(46, 20),
            Position = UDim2.new(1, -46, 0, 0),
            ZIndex = 65,
            Parent = scaleCard,
        })
        instance.corner(scaleReadout, 5)
        tb:bind(scaleReadout, "BackgroundColor3", "selected")
        tb:bind(scaleReadout, "TextColor3", "text")

        local autoPill = instance.create("TextButton", {
            Name = "AutoScaleBtn",
            Text = "Auto",
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            AutoButtonColor = false,
            TextColor3 = if win._autoScale then tb:get("ink") else tb:get("muted"),
            BackgroundColor3 = if win._autoScale then tb:get("accent") else tb:get("hover"),
            Size = UDim2.fromOffset(44, 20),
            Position = UDim2.new(1, -96, 0, 0),
            ZIndex = 65,
            Parent = scaleCard,
        })
        instance.corner(autoPill, 5)

        local scaleTrack = instance.create("TextButton", {
            Name = "ScaleTrack",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, 0, 0, 20),
            ZIndex = 65,
            Parent = scaleCard,
        })

        local scaleRail = instance.create("Frame", {
            Position = UDim2.new(0, 4, 0.5, -2),
            Size = UDim2.new(1, -8, 0, 5),
            BackgroundColor3 = tb:get("overlayTrack"),
            BorderSizePixel = 0,
            ZIndex = 65,
            Parent = scaleTrack,
        })
        instance.corner(scaleRail, 3)
        tb:bind(scaleRail, "BackgroundColor3", "overlayTrack")

        local scaleFill = instance.create("Frame", {
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 66,
            Parent = scaleRail,
        })
        instance.corner(scaleFill, 3)
        tb:bind(scaleFill, "BackgroundColor3", "accent")

        local scaleHandle = instance.create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(8, 14),
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            ZIndex = 67,
            Parent = scaleRail,
        })
        instance.corner(scaleHandle, 4)
        tb:bind(scaleHandle, "BackgroundColor3", "accent")

        local MIN_SCALE = 0.60
        local MAX_SCALE = 1.40
        local STEP_SCALE = 0.05

        local function syncScaleVisual(animated: boolean)
            local s = math.clamp(win._scale, MIN_SCALE, MAX_SCALE)
            local pct = (s - MIN_SCALE) / (MAX_SCALE - MIN_SCALE)
            local isAuto = win._autoScale == true

            scaleReadout.Text = string.format("%.2fx", win._scale)
            autoPill.BackgroundColor3 = if isAuto then tb:get("accent") else tb:get("hover")
            autoPill.TextColor3 = if isAuto then tb:get("ink") else tb:get("muted")

            scaleTrack.Active = not isAuto
            scaleFill.BackgroundTransparency = if isAuto then 0.55 else 0
            scaleHandle.BackgroundTransparency = if isAuto then 0.55 else 0

            if animated and win._animations then
                runtime.tween(scaleFill, runtime.Presets.Fast, { Size = UDim2.new(pct, 0, 1, 0) }, true)
                runtime.tween(scaleHandle, runtime.Presets.Fast, { Position = UDim2.fromScale(pct, 0.5) }, true)
            else
                scaleFill.Size = UDim2.new(pct, 0, 1, 0)
                scaleHandle.Position = UDim2.fromScale(pct, 0.5)
            end
        end

        local draggingScale = false
        local activeScaleInput: InputObject? = nil
        local updateScaleFromX = runtime.frameThrottle(function(x: number)
            if not draggingScale or win._autoScale then return end
            local absX = scaleRail.AbsolutePosition.X
            local absW = math.max(1, scaleRail.AbsoluteSize.X)
            local pct = math.clamp((x - absX) / absW, 0, 1)
            local raw = MIN_SCALE + pct * (MAX_SCALE - MIN_SCALE)
            local stepped = MIN_SCALE + math.round((raw - MIN_SCALE) / STEP_SCALE) * STEP_SCALE
            win:SetScale(math.clamp(stepped, MIN_SCALE, MAX_SCALE))
            syncScaleVisual(false)
        end)

        local function stopScaleDrag()
            if not draggingScale then return end
            draggingScale = false
            activeScaleInput = nil
            cleanupSettingsDrags()
        end

        scaleTrack.InputBegan:Connect(function(input)
            if win._autoScale then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                stopScaleDrag()
                draggingScale = true
                activeScaleInput = input
                updateScaleFromX(input.Position.X)
                if runtime.UserInputService then
                    table.insert(dragConns, runtime.UserInputService.InputEnded:Connect(function(endInp)
                        if endInp == activeScaleInput or (endInp.UserInputType == Enum.UserInputType.MouseButton1 and activeScaleInput and activeScaleInput.UserInputType == Enum.UserInputType.MouseButton1) then
                            stopScaleDrag()
                        end
                    end))
                    table.insert(dragConns, runtime.UserInputService.InputChanged:Connect(function(chgInp)
                        if draggingScale and (chgInp.UserInputType == Enum.UserInputType.MouseMovement or chgInp == activeScaleInput) then
                            updateScaleFromX(chgInp.Position.X)
                        end
                    end))
                    if typeof((runtime.UserInputService :: any).WindowFocusReleased) ~= "nil" then
                        table.insert(dragConns, runtime.UserInputService.WindowFocusReleased:Connect(stopScaleDrag))
                    end
                end
            end
        end)

        autoPill.MouseButton1Click:Connect(function()
            if win._autoScale then
                win:SetScale(win._scale)
            else
                win:SetScale(nil)
            end
            syncScaleVisual(true)
        end)

        syncScaleVisual(false)

        local uiOrder = 2
        local function makeSettingRow(labelText: string): Frame
            local r = instance.create("Frame", {
                Name = "Setting_" .. labelText,
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = tb:get("hover"),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                LayoutOrder = uiOrder,
                ZIndex = 64,
                Parent = uiPage,
            }) :: Frame
            uiOrder += 1
            instance.corner(r, 6)
            instance.padding(r, 0, 8, 0, 8)
            instance.attachRowHover(r, tb, runtime, function() return win._animations end)

            local lbl = instance.create("TextLabel", {
                Text = labelText,
                Font = Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -110, 1, 0),
                ZIndex = 65,
                Parent = r,
            })
            tb:bind(lbl, "TextColor3", "text")
            return r
        end

        local function addInPlaceSwitch(labelText: string, getVal: () -> boolean, setVal: (boolean) -> ())
            local r = makeSettingRow(labelText)
            local cur = getVal()

            local sw = instance.create("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = if cur then tb:get("accent") else tb:get("hover"),
                Size = UDim2.fromOffset(34, 18),
                Position = UDim2.new(1, -34, 0.5, -9),
                ZIndex = 65,
                Parent = r,
            })
            instance.corner(sw, 9)

            local knob = instance.create("Frame", {
                BackgroundColor3 = if cur then tb:get("ink") else tb:get("muted"),
                Size = UDim2.fromOffset(12, 12),
                Position = UDim2.fromOffset(if cur then 19 else 3, 3),
                BorderSizePixel = 0,
                ZIndex = 66,
                Parent = sw,
            })
            instance.corner(knob, 6)

            local function paintSw(v: boolean, anim: boolean)
                runtime.tween(sw, runtime.Presets.Toggle, {
                    BackgroundColor3 = if v then tb:get("accent") else tb:get("hover"),
                }, anim)
                runtime.tween(knob, runtime.Presets.Toggle, {
                    Position = UDim2.fromOffset(if v then 19 else 3, 3),
                    BackgroundColor3 = if v then tb:get("ink") else tb:get("muted"),
                }, anim)
            end

            sw.MouseButton1Click:Connect(function()
                local nextV = not getVal()
                setVal(nextV)
                paintSw(nextV, win._animations)
            end)

            return function(animated: boolean?)
                paintSw(getVal(), if animated ~= nil then animated else false)
            end
        end

        local densityRow = makeSettingRow("Interface density")
        local densityBtn = instance.create("TextButton", {
            Text = win._density,
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.fromOffset(92, 24),
            Position = UDim2.new(1, -92, 0.5, -12),
            ZIndex = 65,
            Parent = densityRow,
        })
        instance.corner(densityBtn, 6)
        tb:bind(densityBtn, "TextColor3", "text")
        instance.attachHover(densityBtn, tb, "hover", "selected", nil, runtime, function() return win._animations end)
        densityBtn.MouseButton1Click:Connect(function()
            local nextD = if win._density == "Standard" then "Compact" else "Standard"
            win:SetDensity(nextD)
            densityBtn.Text = nextD
        end)

        local syncCollapse = addInPlaceSwitch("Collapse sidebar", function() return win._collapsed end, function(v) win:SetCollapsed(v) end)
        local syncAnim = addInPlaceSwitch("Animations", function() return win._animations end, function(v)
            win._animations = v
            if win._configManager then win._configManager:MarkDirty() end
        end)
        local syncTouch = addInPlaceSwitch("Touch targets", function() return win._touch end, function(v) win:SetTouch(v) end)
        local function syncAllUiSettings(animated: boolean?)
            updateThemeSelectionVisual()
            densityBtn.Text = win._density
            syncScaleVisual(animated == true)
            syncCollapse(animated)
            syncAnim(animated)
            syncTouch(animated)
        end

        -- TAB 3: SAVE CONFIGS
        local cfgPage = tabPages["Save Configs"]
        local cfgMgr = win._configManager
        local profiles = if cfgMgr then cfgMgr:ListProfiles() else { "Default", "Custom 1", "Custom 2" }

        local profRow = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 64,
            Parent = cfgPage,
        })
        instance.corner(profRow, 6)
        instance.padding(profRow, 0, 8, 0, 8)
        instance.attachRowHover(profRow, tb, runtime, function() return win._animations end)

        local profLbl = instance.create("TextLabel", {
            Text = "Active profile",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -110, 1, 0),
            ZIndex = 65,
            Parent = profRow,
        })
        tb:bind(profLbl, "TextColor3", "text")

        local statusLabel: TextLabel
        local profBtn = instance.create("TextButton", {
            Text = win._profile,
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.fromOffset(96, 24),
            Position = UDim2.new(1, -96, 0.5, -12),
            ZIndex = 65,
            Parent = profRow,
        })
        instance.corner(profBtn, 6)
        tb:bind(profBtn, "TextColor3", "text")
        instance.attachHover(profBtn, tb, "hover", "selected", nil, runtime, function() return win._animations end)

        local saveBtn = instance.create("TextButton", {
            Name = "SavePrimaryBtn",
            Text = "Save current settings",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.new(1, 0, 0, 32),
            LayoutOrder = 2,
            ZIndex = 64,
            Parent = cfgPage,
        }) :: TextButton
        instance.corner(saveBtn, 6)
        tb:bind(saveBtn, "TextColor3", "ink")
        tb:bind(saveBtn, "BackgroundColor3", "accent")

        local actRow = instance.create("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 64,
            Parent = cfgPage,
        })

        local loadBtn = instance.create("TextButton", {
            Name = "LoadBtn",
            Text = "Load",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.new(0.5, -4, 1, 0),
            Position = UDim2.fromOffset(0, 0),
            ZIndex = 65,
            Parent = actRow,
        }) :: TextButton
        instance.corner(loadBtn, 6)

        local delBtn = instance.create("TextButton", {
            Name = "DeleteBtn",
            Text = "Delete",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            BackgroundColor3 = tb:get("hover"),
            Size = UDim2.new(0.5, -4, 1, 0),
            Position = UDim2.new(0.5, 4, 0, 0),
            ZIndex = 65,
            Parent = actRow,
        }) :: TextButton
        instance.corner(delBtn, 6)

        local function refreshCfgButtons()
            local hasSnap = if cfgMgr then cfgMgr:HasSavedProfile(win._profile) else (win._profiles[win._profile] ~= nil)
            loadBtn.Active = hasSnap
            delBtn.Active = hasSnap
            loadBtn.BackgroundTransparency = if hasSnap then 0 else 0.55
            loadBtn.TextTransparency = if hasSnap then 0 else 0.5
            loadBtn.TextColor3 = if hasSnap then tb:get("text") else tb:get("muted")
            delBtn.BackgroundTransparency = if hasSnap then 0 else 0.55
            delBtn.TextTransparency = if hasSnap then 0 else 0.5
            if statusLabel then
                if cfgMgr then
                    local lastErr = cfgMgr:GetLastError()
                    if lastErr and lastErr ~= "recovered_from_backup" then
                        statusLabel.Text = "Storage error (" .. tostring(lastErr) .. ") for " .. win._profile .. "."
                    elseif not cfgMgr:IsPersistent() then
                        statusLabel.Text = if hasSnap
                            then ("Session snapshot ready for " .. win._profile .. " (in-memory only).")
                            else ("No snapshot saved for " .. win._profile .. " (in-memory only).")
                    else
                        statusLabel.Text = if hasSnap
                            then ("Saved on disk for " .. win._profile .. " (" .. cfgMgr._workspaceId .. ").")
                            else ("No saved config for " .. win._profile .. " yet.")
                    end
                else
                    statusLabel.Text = if hasSnap
                        then ("Session snapshot ready for " .. win._profile .. ".")
                        else ("No snapshot saved for " .. win._profile .. " (in-memory only).")
                end
            end
        end

        profBtn.MouseButton1Click:Connect(function()
            local idx = table.find(profiles, win._profile) or 1
            local nextProf = profiles[(idx % #profiles) + 1]
            if cfgMgr then
                cfgMgr:Flush()
                cfgMgr:ApplyProfile(nextProf, true)
                syncAllUiSettings(true)
            else
                win._profile = nextProf
            end
            profBtn.Text = win._profile
            refreshCfgButtons()
        end)

        statusLabel = instance.create("TextLabel", {
            Text = "",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 26),
            LayoutOrder = 4,
            ZIndex = 64,
            Parent = cfgPage,
        }) :: TextLabel
        instance.padding(statusLabel, 0, 4, 0, 4)
        tb:bind(statusLabel, "TextColor3", "muted")
        refreshCfgButtons()
        if cfgMgr and cfgMgr.OnSaved then
            instance.own(body, cfgMgr:OnSaved(function()
                if body.Parent then
                    refreshCfgButtons()
                end
            end))
        end

        saveBtn.MouseButton1Click:Connect(function()
            if cfgMgr then
                local ok, err = cfgMgr:SaveNow(true)
                refreshCfgButtons()
                if ok then
                    win:Notify("Saved profile: " .. win._profile)
                else
                    win:Notify("Save failed: " .. tostring(err or "unavailable"))
                end
            else
                win._profiles[win._profile] = win:Snapshot()
                refreshCfgButtons()
                win:Notify("Saved profile: " .. win._profile)
            end
        end)
        loadBtn.MouseButton1Click:Connect(function()
            if cfgMgr then
                local ok, err = cfgMgr:ReloadProfile(win._profile)
                refreshCfgButtons()
                if ok then
                    syncAllUiSettings(true)
                    win:Notify("Loaded profile: " .. win._profile)
                else
                    win:Notify("Load failed: " .. tostring(err or "not found"))
                end
                return
            end
            local snap = win._profiles[win._profile]
            if not snap or typeof(snap) ~= "table" then return end
            pcall(function() win:Restore(snap) end)
            win:Notify("Loaded profile: " .. win._profile)
        end)
        delBtn.MouseButton1Click:Connect(function()
            local hasSaved = if cfgMgr then cfgMgr:HasSavedProfile(win._profile) else (win._profiles[win._profile] ~= nil)
            if not hasSaved then return end
            popMgr:Confirm(
                "Delete saved configuration?",
                "This removes the saved snapshot for " .. win._profile .. ", not your current values.",
                function()
                    if cfgMgr then
                        local ok, err = cfgMgr:DeleteProfile(win._profile)
                        refreshCfgButtons()
                        if ok then
                            win:Notify("Saved configuration deleted")
                        else
                            win:Notify("Delete failed: " .. tostring(err or "unavailable"))
                        end
                    else
                        win._profiles[win._profile] = nil
                        refreshCfgButtons()
                        win:Notify("Saved configuration deleted")
                    end
                end
            )
        end)

        local divider = instance.create("Frame", {
            Name = "Divider",
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = tb:get("hairline"),
            BorderSizePixel = 0,
            LayoutOrder = 98,
            ZIndex = 63,
            Parent = body,
        })
        tb:bind(divider, "BackgroundColor3", "hairline")

        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundTransparency = 1,
            LayoutOrder = 99,
            ZIndex = 63,
            Parent = body,
        })

        local resetBtn = instance.create("TextButton", {
            Text = "Reset defaults",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(108, 26),
            Position = UDim2.new(0, 2, 0.5, -13),
            ZIndex = 64,
            Parent = foot,
        })
        tb:bind(resetBtn, "TextColor3", "muted")
        resetBtn.MouseButton1Click:Connect(function()
            popMgr:Confirm("Reset defaults?", "Reset interface theme, scale, and layout settings to defaults.", function()
                if cfgMgr then
                    cfgMgr:ResetDefaults()
                    syncAllUiSettings(true)
                    refreshCfgButtons()
                else
                    win:SetTheme("Original")
                    win:SetDensity("Standard")
                    win:SetScale(nil)
                    win:SetCollapsed(false)
                    win:SetTouch(false)
                    win._animations = true
                    syncAllUiSettings(true)
                end
                win:Notify("Defaults restored")
            end)
        end)

        local doneBtn = instance.create("TextButton", {
            Text = "Done",
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = tb:get("ink"),
            BackgroundColor3 = tb:get("accent"),
            Size = UDim2.fromOffset(64, 26),
            Position = UDim2.new(1, -64, 0.5, -13),
            ZIndex = 64,
            Parent = foot,
        })
        instance.corner(doneBtn, 6)
        tb:bind(doneBtn, "TextColor3", "ink")
        tb:bind(doneBtn, "BackgroundColor3", "accent")
        doneBtn.MouseButton1Click:Connect(function() popMgr:Close() end)
    end, cleanupSettingsDrags, {
        hideScrollbar = true,
        dimTransparency = 0.20,
        duration = 0.16,
        animType = "slide",
        gap = 0,
        placement = "right_aligned",
        cornerRadius = 14,
    })
end

return settingsModal
