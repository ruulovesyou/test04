--!strict
-- src/components/settings/settingsModal.lua
-- SubUI V19 Component F — UI Settings overlay (320px, 344px height, Themes / UI Settings / Save Configs)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local cs = require(utility.componentStyle)
local themeTools = require(utility.themeTools)
local themes = require(script.Parent.Parent.Parent.themes)

local settingsModal = {}
local lerpColor = cs.lerpColor

function settingsModal.open(popMgr: any, anchor: GuiObject, initialTab: string?)
    if initialTab then
        popMgr._settingsTab = if initialTab == "Save Configs" then "Configs" else initialTab
    elseif popMgr._settingsTab == "Save Configs" then
        popMgr._settingsTab = "Configs"
    end
    local win = popMgr._window
    local tb = win._themeBinder
    local dragConns: { RBXScriptConnection } = {}
    local finishScaleDrag, syncScale
    local settingsConns: { RBXScriptConnection } = {}
    local function cleanupSettingsDrags()
        for _, c in ipairs(dragConns) do c:Disconnect() end
        table.clear(dragConns)
        if popMgr._menu and popMgr._menu.Visible then
            popMgr:CloseContextMenu(false)
        end
    end

    popMgr:Open("Settings", anchor, "settings", 320, 376, function(body)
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

        local tabNames = { "Themes", "UI Settings", "Configs" }
        local tabBtns: { TextButton } = {}
        local tabPages: { [string]: Frame } = {}

        local MAX_SETTINGS_SCROLL = 248
        local contentScroll = instance.create("ScrollingFrame", {
            Name = "SettingsScroll",
            Size = UDim2.new(1, 0, 0, MAX_SETTINGS_SCROLL),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            ScrollBarImageTransparency = 1,
            ScrollingEnabled = true,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            Visible = (popMgr._settingsTab ~= "Configs"),
            LayoutOrder = 2,
            ZIndex = 63,
            Parent = body,
        })
        tb:bind(contentScroll, "ScrollBarImageColor3", "muted")
        instance.setRole(body, "SettingsScroll", contentScroll)
        local function fitSettingsScroll()
            local scale = math.max(0.5, win._uiScale.Scale)
            local available = math.max(56, body.AbsoluteSize.Y / scale - 80)
            local height = math.min(MAX_SETTINGS_SCROLL, available)
            if contentScroll.Size.Y.Offset ~= height then
                contentScroll.Size = UDim2.new(1, 0, 0, height)
            end
            local cfgPageFrame = tabPages["Configs"]
            if cfgPageFrame and cfgPageFrame.Size.Y.Offset ~= height then
                cfgPageFrame.Size = UDim2.new(1, 0, 0, height)
            end
        end
        fitSettingsScroll()
        table.insert(settingsConns, body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSettingsScroll))
        table.insert(settingsConns, win._uiScale:GetPropertyChangedSignal("Scale"):Connect(fitSettingsScroll))

        for _, name in ipairs(tabNames) do
            if name == "Configs" then
                local pageFrame = instance.create("Frame", {
                    Name = "Page_Configs",
                    Size = UDim2.new(1, 0, 0, contentScroll.Size.Y.Offset),
                    BackgroundTransparency = 1,
                    Visible = (popMgr._settingsTab == "Configs"),
                    LayoutOrder = 2,
                    ZIndex = 63,
                    Parent = body,
                })
                tabPages[name] = pageFrame
            else
                local pageFrame = instance.create("Frame", {
                    Name = "Page_" .. name,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Visible = (name == popMgr._settingsTab),
                    ZIndex = 64,
                    Parent = contentScroll,
                })
                instance.list(pageFrame, { Padding = UDim.new(0, 4) })
                tabPages[name] = pageFrame
            end
        end

        local builtTabs: { [string]: boolean } = {}
        local ensureTabBuilt: (name: string) -> ()
        local updateThemeSelectionVisual: (() -> ())? = nil
        local syncUiControls: ((animated: boolean?) -> ())? = nil
        local rebuildConfigsList: ((animated: boolean?) -> ())? = nil
        local cfgMgr = win._configManager

        local function syncAllUiSettings(animated: boolean?)
            if updateThemeSelectionVisual then updateThemeSelectionVisual() end
            if syncUiControls then syncUiControls(animated) end
        end

        local function switchSettingsTab(targetName: string, animated: boolean)
            if targetName == "Save Configs" then targetName = "Configs" end
            if popMgr._menu and popMgr._menu.Visible then
                popMgr:CloseContextMenu(false)
            end
            popMgr._settingsTab = targetName
            ensureTabBuilt(targetName)
            contentScroll.CanvasPosition = Vector2.zero
            contentScroll.Visible = (targetName ~= "Configs")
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
            instance.own(tBtn, tb:onChange(function()
                runtime.cancelTweens(tBtn)
                local sel = (popMgr._settingsTab == name)
                tBtn.BackgroundColor3 = if sel then tb:get("selected") else tb:get("hover")
                tBtn.BackgroundTransparency = if sel then 0 else 1
                tBtn.TextColor3 = if sel then tb:get("text") else tb:get("muted")
            end))
            instance.connectClick(tBtn, function()
                switchSettingsTab(name, true)
            end)
        end

        -- TAB 1: THEMES
        local function buildThemesTab()
        local themesPage = tabPages["Themes"]
        local themeRows: { [string]: { row: TextButton, label: TextLabel } } = {}

        updateThemeSelectionVisual = function()
            for tName, item in pairs(themeRows) do
                runtime.cancelTweens(item.row)
                local isSel = (win._themeName == tName)
                item.label.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                item.row.BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover")
                item.row.BackgroundTransparency = if isSel then 0.25 else 1
            end
        end
        instance.own(themesPage, tb:onChange(updateThemeSelectionVisual))

        local THEME_TAGS: { [string]: string } = {
            Original = "Carbon",
            Midnight = "Blue hour",
            Porcelain = "Chalk",
        }

        for idx, tName in ipairs(themes.list()) do
            local pal = themes.get(tName)
            local isSel = (win._themeName == tName)
            local tRow = instance.create("TextButton", {
                Name = "Theme_" .. tName,
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                BackgroundTransparency = if isSel then 0.25 else 1,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 32),
                LayoutOrder = idx,
                ZIndex = 64,
                Parent = themesPage,
            }) :: TextButton
            instance.corner(tRow, 6)
            instance.padding(tRow, 0, 10, 0, 10)

            for sIdx, key in ipairs({ "main", "panel", "hover", "accent" }) do
                local dot = instance.create("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Size = UDim2.fromOffset(9, 9),
                    Position = UDim2.new(0, (sIdx - 1) * 12, 0.5, 0),
                    BackgroundColor3 = pal[key],
                    BorderSizePixel = 0,
                    ZIndex = 65,
                    Parent = tRow,
                })
                instance.corner(dot, 5)
                local dotStroke = instance.stroke(dot, tb:get("border"), 1, 0.35)
                tb:bind(dotStroke, "Color", "border")
            end

            local tag = THEME_TAGS[tName]
            local lbl = instance.create("TextLabel", {
                Text = tName,
                Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(54, 0),
                Size = UDim2.new(1, if tag then -124 else -54, 1, 0),
                ZIndex = 65,
                Parent = tRow,
            }) :: TextLabel
            tb:bind(lbl, "TextColor3", "text")

            if tag then
                local tagLbl = instance.create("TextLabel", {
                    Name = "PaletteTag",
                    Text = tag,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(66, 16),
                    ZIndex = 65,
                    Parent = tRow,
                }) :: TextLabel
                tb:bind(tagLbl, "TextColor3", "muted")
            end

            themeRows[tName] = { row = tRow, label = lbl }

            tRow.MouseEnter:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundColor3 = tb:get("hover"), BackgroundTransparency = 0.55 }, win._animations)
                end
            end)
            tRow.MouseLeave:Connect(function()
                if win._themeName ~= tName then
                    runtime.tween(tRow, runtime.Presets.Fast, { BackgroundTransparency = 1 }, win._animations)
                end
            end)
            instance.connectClick(tRow, function()
                win:SetTheme(tName)
                if updateThemeSelectionVisual then updateThemeSelectionVisual() end
            end)
        end
        end

        -- TAB 2: UI SETTINGS
        local function buildUiSettingsTab()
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
        instance.padding(scaleCard, 8, 8, 8, 8)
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
            Position = UDim2.new(0, 4, 0.5, -1.5),
            Size = UDim2.new(1, -8, 0, 3),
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
            Size = UDim2.fromOffset(10, 16),
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            ZIndex = 67,
            Parent = scaleRail,
        })
        instance.corner(scaleHandle, 4)
        tb:bind(scaleHandle, "BackgroundColor3", "accent")

        local MIN_SCALE, MAX_SCALE = runtime.MIN_SCALE, runtime.MAX_SCALE
        local lastScale, lastAuto, lastBg, lastText
        local STEP_SCALE = 0.01

        local function syncScaleVisual(animated: boolean)
            local s = math.clamp(win._scale, MIN_SCALE, MAX_SCALE)
            local pct = (s - MIN_SCALE) / (MAX_SCALE - MIN_SCALE)
            local isAuto = win._autoScale == true
            local bg = if isAuto then tb:get("accent") else tb:get("hover")
            local fg = if isAuto then tb:get("ink") else tb:get("muted")
            if s == lastScale and isAuto == lastAuto and bg == lastBg and fg == lastText then return end
            lastScale, lastAuto, lastBg, lastText = s, isAuto, bg, fg
            scaleReadout.Text = string.format("%.2fx", s)
            autoPill.BackgroundColor3 = bg
            autoPill.TextColor3 = fg

            scaleTrack.Active = not isAuto
            scaleFill.BackgroundTransparency = if isAuto then 0.55 else 0
            scaleHandle.BackgroundTransparency = if isAuto then 0.55 else 0

            if animated and win._animations then
                runtime.tween(scaleFill, runtime.Presets.Fast, { Size = UDim2.new(pct, 0, 1, 0) }, true)
                runtime.tween(scaleHandle, runtime.Presets.Fast, { Position = UDim2.fromScale(pct, 0.5) }, true)
            else
                runtime.cancelTweens(scaleFill)
                runtime.cancelTweens(scaleHandle)
                scaleFill.Size = UDim2.new(pct, 0, 1, 0)
                scaleHandle.Position = UDim2.fromScale(pct, 0.5)
            end
        end

        instance.setRole(body, "ScaleTrack", scaleTrack)
        instance.setRole(body, "ScaleRail", scaleRail)
        syncScale = syncScaleVisual
        win._syncScaleVisual = syncScale
        local activeScaleInput: InputObject? = nil
        local left, width, capturedCenter = 0, 1, Vector2.zero
        local center: Vector2? = nil
        local dirty = false
        local updateScaleFromX, throttle = runtime.frameThrottle(function(x: number)
            if not activeScaleInput or win._autoScale or win._destroyed then return end
            local pct = math.clamp((x - left) / width, 0, 1)
            local value = MIN_SCALE + math.round(pct * (MAX_SCALE - MIN_SCALE) / STEP_SCALE) * STEP_SCALE
            if win:_applyScale(value, capturedCenter) then dirty = true end
        end)

        local function stopScaleDrag(closing: boolean?)
            if not activeScaleInput then return end
            if closing then throttle.cancel() else throttle.flush() end
            activeScaleInput, center = nil, nil
            win._stopGesture = nil
            cleanupSettingsDrags()
            if dirty and not win._destroyed then
                if not closing then
                    win._panelManager:Reflow()
                    popMgr:Reflow()
                end
                if win._configManager then win._configManager:MarkDirty() end
            end
            dirty = false
        end
        finishScaleDrag = stopScaleDrag

        scaleTrack.InputBegan:Connect(function(input)
            if win._autoScale or win._stopGesture or not popMgr:CanInteract(scaleTrack) then return end
            local mouse = input.UserInputType == Enum.UserInputType.MouseButton1
            if not mouse and input.UserInputType ~= Enum.UserInputType.Touch then return end
            local uis = runtime.UserInputService
            if not uis or scaleRail.AbsoluteSize.X <= 0 then return end
            runtime.cancelTweens(win._uiScale)
            win:_applyScale(win._scale)
            syncScaleVisual(false)
            activeScaleInput = input
            win._stopGesture = stopScaleDrag
            center = win:_scaleCenter()
            capturedCenter = center
            left, width = scaleRail.AbsolutePosition.X, scaleRail.AbsoluteSize.X
            updateScaleFromX(input.Position.X)
            table.insert(dragConns, uis.InputEnded:Connect(function(ended)
                if ended == input or (mouse and ended.UserInputType == Enum.UserInputType.MouseButton1) then
                    stopScaleDrag()
                end
            end))
            table.insert(dragConns, uis.InputChanged:Connect(function(move)
                if (mouse and move.UserInputType == Enum.UserInputType.MouseMovement) or move == input then
                    updateScaleFromX(move.Position.X)
                end
            end))
            if uis.WindowFocusReleased then
                table.insert(dragConns, uis.WindowFocusReleased:Connect(stopScaleDrag))
            end
        end)

        instance.connectClick(autoPill, function()
            stopScaleDrag()
            win:SetScale(if win._autoScale then win._scale else nil)
        end)

        syncScaleVisual(false)

        local uiOrder = 2
        local function makeSettingRow(labelText: string): Frame
            local r = instance.create("Frame", {
                Name = "Setting_" .. labelText,
                Size = UDim2.new(1, 0, 0, 32),
                BackgroundColor3 = tb:get("hover"),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                LayoutOrder = uiOrder,
                ZIndex = 64,
                Parent = uiPage,
            }) :: Frame
            uiOrder += 1
            instance.corner(r, 6)
            instance.padding(r, 0, 4, 0, 4)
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

            local function switchColors(v: boolean): (Color3, Color3)
                local track = if v then tb:get("accent") else tb:get("overlayTrack")
                local cInk = tb:get("ink")
                local cText = tb:get("text")
                local thumb = if (themeTools.contrastRatio(track, cInk) or 0) >= (themeTools.contrastRatio(track, cText) or 0)
                    then cInk
                    else cText
                return track, thumb
            end
            local initTrack, initKnob = switchColors(cur)

            local sw = instance.create("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = initTrack,
                Size = UDim2.fromOffset(34, 18),
                Position = UDim2.new(1, -34, 0.5, -9),
                ZIndex = 65,
                Parent = r,
            })
            instance.corner(sw, 9)

            local knob = instance.create("Frame", {
                BackgroundColor3 = initKnob,
                Size = UDim2.fromOffset(12, 12),
                Position = UDim2.fromOffset(if cur then 19 else 3, 3),
                BorderSizePixel = 0,
                ZIndex = 66,
                Parent = sw,
            })
            instance.corner(knob, 6)

            local function paintSw(v: boolean, anim: boolean)
                local track, thumb = switchColors(v)
                runtime.tween(sw, runtime.Presets.Button, {
                    BackgroundColor3 = track,
                }, anim)
                runtime.tween(knob, runtime.Presets.Button, {
                    Position = UDim2.fromOffset(if v then 19 else 3, 3),
                    BackgroundColor3 = thumb,
                }, anim)
            end

            instance.connectClick(sw, function()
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
        instance.connectClick(densityBtn, function()
            local nextD = if win._density == "Standard" then "Compact" else "Standard"
            win:SetDensity(nextD)
            densityBtn.Text = nextD
        end)

        local syncCollapse = addInPlaceSwitch("Collapse sidebar", function() return win._collapsed end, function(v) win:SetCollapsed(v) end)
        local syncAnim = addInPlaceSwitch("Animations", function() return win._animations end, function(v)
            win:SetAnimations(v)
        end)
        local syncUnclamped = addInPlaceSwitch("Free drag", function() return win._unclamped == true end, function(v)
            if win.SetUnclamped then win:SetUnclamped(v) else win._unclamped = v end
        end)
        local syncTouch = addInPlaceSwitch("Mobile Mode", function() return win._touch end, function(v) win:SetTouch(v) end)
        syncUiControls = function(animated: boolean?)
            densityBtn.Text = win._density
            syncScaleVisual(animated == true)
            syncCollapse(animated)
            syncAnim(animated)
            syncUnclamped(animated)
            syncTouch(animated)
        end
        instance.own(uiPage, tb:onChange(function()
            if syncUiControls then syncUiControls(false) end
        end))
        end

        -- TAB 3: CONFIGS
        local function buildConfigsTab()
        local cfgPage = tabPages["Configs"]
        local selectedConfig: string? = nil
        local wasEmpty: boolean? = nil
        local hintToken = 0
        local rowEntries: { { name: string, row: TextButton, label: TextLabel, zap: ImageLabel?, dots: TextButton } } = {}

        local toolbar = instance.create("Frame", {
            Name = "ConfigsToolbar",
            Size = UDim2.new(1, 0, 0, 24),
            Position = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 1,
            ZIndex = 64,
            Parent = cfgPage,
        })

        local savedLbl = instance.create("TextLabel", {
            Name = "SavedConfigsLabel",
            Text = "Saved configs",
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -104, 1, 0),
            Position = UDim2.fromOffset(2, 0),
            ZIndex = 65,
            Parent = toolbar,
        })
        tb:bind(savedLbl, "TextColor3", "muted")

        local toolbarRight = instance.create("Frame", {
            Name = "ToolbarActions",
            Size = UDim2.fromOffset(102, 24),
            Position = UDim2.new(1, -102, 0, 0),
            BackgroundTransparency = 1,
            ZIndex = 65,
            Parent = toolbar,
        })
        instance.list(toolbarRight, {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 4),
        })

        local createBtn = instance.create("TextButton", {
            Name = "CreateBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(68, 24),
            LayoutOrder = 1,
            ZIndex = 65,
            Parent = toolbarRight,
        }) :: TextButton
        instance.corner(createBtn, 6)
        local createIcon = icons.create("plus", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 8, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            ZIndex = 66,
            Parent = createBtn,
        })
        if createIcon then tb:bind(createIcon, "ImageColor3", "muted") end
        local createLbl = instance.create("TextLabel", {
            Name = "Label",
            Text = "Create",
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(24, 0),
            Size = UDim2.new(1, -28, 1, 0),
            ZIndex = 66,
            Parent = createBtn,
        }) :: TextLabel
        tb:bind(createLbl, "TextColor3", "muted")

        local function attachToolbarHover(btn: TextButton, lbl: TextLabel?, ic: ImageLabel?)
            local hovered = false
            local function paint(pressed: boolean?)
                local targetBgTrans = if pressed then 0.05 elseif hovered then 0.35 else 1
                local targetBg = if pressed then tb:get("selected") else tb:get("hover")
                local targetFg = if hovered or pressed then tb:get("text") else tb:get("muted")
                runtime.tween(btn, runtime.Presets.Fast, {
                    BackgroundColor3 = targetBg,
                    BackgroundTransparency = targetBgTrans,
                }, win._animations)
                if lbl then
                    runtime.tween(lbl, runtime.Presets.Fast, { TextColor3 = targetFg }, win._animations)
                end
                if ic then
                    runtime.tween(ic, runtime.Presets.Fast, { ImageColor3 = targetFg }, win._animations)
                end
            end
            if btn.MouseEnter then btn.MouseEnter:Connect(function() hovered = true; paint(false) end) end
            if btn.MouseLeave then btn.MouseLeave:Connect(function() hovered = false; paint(false) end) end
            if btn.MouseButton1Down then btn.MouseButton1Down:Connect(function() paint(true) end) end
            if btn.MouseButton1Up then btn.MouseButton1Up:Connect(function() paint(false) end) end
        end
        attachToolbarHover(createBtn, createLbl, createIcon)

        local refreshBtn = instance.create("TextButton", {
            Name = "RefreshBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(24, 24),
            LayoutOrder = 2,
            ZIndex = 65,
            Parent = toolbarRight,
        }) :: TextButton
        instance.corner(refreshBtn, 6)
        local refreshIcon = icons.create("refresh-cw", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            ZIndex = 66,
            Parent = refreshBtn,
        })
        if refreshIcon then tb:bind(refreshIcon, "ImageColor3", "muted") end
        attachToolbarHover(refreshBtn, nil, refreshIcon)

        local listWrap = instance.create("Frame", {
            Name = "ConfigListWrap",
            Size = UDim2.new(1, 0, 0, 148),
            Position = UDim2.fromOffset(0, 28),
            BackgroundTransparency = 1,
            ZIndex = 64,
            Parent = cfgPage,
        })

        local configScroll = instance.create("ScrollingFrame", {
            Name = "ConfigScroll",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ZIndex = 64,
            Parent = listWrap,
        }) :: ScrollingFrame
        tb:bind(configScroll, "ScrollBarImageColor3", "muted")
        instance.list(configScroll, { Padding = UDim.new(0, 2) })

        local function updateScrollBarVisibility()
            if not configScroll.Parent then return end
            local absWin = (configScroll :: any).AbsoluteWindowSize
            local absCan = (configScroll :: any).AbsoluteCanvasSize
            if absWin and absCan and absWin.Y > 0 then
                configScroll.ScrollBarThickness = if absCan.Y > absWin.Y + 1 then 2 else 0
            end
        end
        configScroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(updateScrollBarVisibility)
        configScroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(updateScrollBarVisibility)

        local emptyState = instance.create("Frame", {
            Name = "EmptyState",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
            ZIndex = 65,
            Parent = listWrap,
        })
        local emptyInner = instance.create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(160, 44),
            BackgroundTransparency = 1,
            ZIndex = 65,
            Parent = emptyState,
        })
        local emptyIcon = icons.create("folder", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 0),
            Size = UDim2.fromOffset(18, 18),
            ZIndex = 66,
            Parent = emptyInner,
        })
        if emptyIcon then tb:bind(emptyIcon, "ImageColor3", "muted") end
        local emptyLbl = instance.create("TextLabel", {
            Name = "Text",
            Text = "No saved configs",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Center,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 66,
            Parent = emptyInner,
        })
        tb:bind(emptyLbl, "TextColor3", "muted")

        -- Autoload Section (compact inline row: label -> transparent dropdown -> toggle, 8px spacing)
        local autoloadWrap = instance.create("Frame", {
            Name = "AutoloadSection",
            Size = UDim2.new(1, 0, 0, 28),
            Position = UDim2.fromOffset(0, 180),
            BackgroundTransparency = 1,
            ZIndex = 64,
            Parent = cfgPage,
        })

        local alTop = instance.create("Frame", {
            Name = "AutoloadRow",
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 1,
            ZIndex = 65,
            Parent = autoloadWrap,
        })
        local alLbl = instance.create("TextLabel", {
            Name = "Label",
            Text = "Autoload",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(2, 0),
            Size = UDim2.new(0, 54, 1, 0),
            ZIndex = 65,
            Parent = alTop,
        })
        tb:bind(alLbl, "TextColor3", "text")

        local alDropBtn = instance.create("TextButton", {
            Name = "AutoloadDropdown",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, -101, 0, 24),
            Position = UDim2.new(0, 64, 0.5, -12),
            ZIndex = 66,
            Parent = autoloadWrap,
        }) :: TextButton
        instance.padding(alDropBtn, 0, 4, 0, 4)

        local alDropLbl = instance.create("TextLabel", {
            Name = "SelectedName",
            Text = "None",
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -16, 1, 0),
            ZIndex = 66,
            Parent = alDropBtn,
        }) :: TextLabel
        tb:bind(alDropLbl, "TextColor3", "muted")

        local alChevron = icons.create("chevron-down", {
            Name = "Chevron",
            Size = UDim2.fromOffset(12, 12),
            Position = UDim2.new(1, -12, 0.5, -6),
            ZIndex = 66,
            Parent = alDropBtn,
        })
        if alChevron then tb:bind(alChevron, "ImageColor3", "muted") end
        if alDropBtn.MouseEnter then
            alDropBtn.MouseEnter:Connect(function()
                if alDropBtn.Active then
                    runtime.tween(alDropLbl, runtime.Presets.Fast, { TextColor3 = tb:get("text") }, win._animations)
                end
            end)
        end
        if alDropBtn.MouseLeave then
            alDropBtn.MouseLeave:Connect(function()
                runtime.tween(alDropLbl, runtime.Presets.Fast, { TextColor3 = tb:get("muted") }, win._animations)
            end)
        end

        local alSwitch = instance.create("TextButton", {
            Name = "AutoloadSwitch",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("selected"),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(29, 16),
            Position = UDim2.new(1, -29, 0.5, -8),
            ZIndex = 65,
            Parent = alTop,
        }) :: TextButton
        instance.corner(alSwitch, 8)
        tb:bind(alSwitch, "BackgroundColor3", "selected")
        local alThumb = instance.create("Frame", {
            Name = "Thumb",
            Size = UDim2.fromOffset(12, 12),
            Position = UDim2.fromOffset(2, 2),
            BackgroundColor3 = tb:get("accent"),
            BorderSizePixel = 0,
            ZIndex = 66,
            Parent = alSwitch,
        })
        instance.corner(alThumb, 6)
        tb:bind(alThumb, "BackgroundColor3", "accent")

        local function getConfigNames(): { string }
            if cfgMgr and cfgMgr.ListConfigs then
                return cfgMgr:ListConfigs()
            end
            local list = {}
            for name in pairs(win._profiles or {}) do
                table.insert(list, name)
            end
            table.sort(list)
            return list
        end

        local function getAutoloadState(): { enabled: boolean, config: string? }
            if cfgMgr and cfgMgr.GetAutoload then
                return cfgMgr:GetAutoload()
            end
            return { enabled = false, config = nil }
        end

        local function triggerEmptyCreateHint()
            hintToken += 1
            local myHint = hintToken
            if not createBtn.Parent then return end
            local anim = win._animations ~= false
            runtime.tween(createBtn, runtime.Presets.Hint, {
                BackgroundColor3 = tb:get("hover"),
                BackgroundTransparency = 0.25,
            }, anim)
            if createIcon then
                runtime.tween(createIcon, runtime.Presets.Hint, { ImageColor3 = tb:get("text") }, anim)
            end
            runtime.tween(createLbl, runtime.Presets.Hint, { TextColor3 = tb:get("text") }, anim)

            win._scope:delay(0.48, function()
                if hintToken ~= myHint or not createBtn.Parent then return end
                runtime.tween(createBtn, runtime.Presets.Hint, {
                    BackgroundTransparency = 1,
                }, anim)
                if createIcon then
                    runtime.tween(createIcon, runtime.Presets.Hint, { ImageColor3 = tb:get("muted") }, anim)
                end
                runtime.tween(createLbl, runtime.Presets.Hint, { TextColor3 = tb:get("muted") }, anim)
            end)
        end

        local function updateRowSelectionVisuals(animated: boolean)
            local al = getAutoloadState()
            for _, entry in ipairs(rowEntries) do
                local isSel = (selectedConfig == entry.name)
                local isAuto = al.enabled and (al.config == entry.name)
                if animated and entry.selected == isSel and entry.autoload == isAuto then continue end
                entry.selected, entry.autoload = isSel, isAuto
                if entry.zap then
                    entry.zap.Visible = isAuto
                end
                local targetBgTrans = if isSel then 0 else 1
                local targetText = if isSel then tb:get("text") else lerpColor(tb:get("muted"), tb:get("text"), 0.25)
                runtime.tween(entry.row, runtime.Presets.Fast, {
                    BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                    BackgroundTransparency = targetBgTrans,
                }, animated and win._animations)
                runtime.tween(entry.label, runtime.Presets.Fast, {
                    TextColor3 = targetText,
                }, animated and win._animations)
            end
        end

        local function updateAutoloadVisuals(animated: boolean)
            local configs = getConfigNames()
            local hasConfigs = (#configs > 0)
            local al = getAutoloadState()

            alSwitch.Active = hasConfigs
            alDropBtn.Active = hasConfigs
            alSwitch.BackgroundTransparency = if hasConfigs then 0 else 0.55
            alThumb.BackgroundTransparency = if hasConfigs then 0 else 0.55
            alDropBtn.BackgroundTransparency = 1
            alDropLbl.TextTransparency = if hasConfigs then 0 else 0.45
            if alChevron and alChevron:IsA("ImageLabel") then
                (alChevron :: ImageLabel).ImageTransparency = if hasConfigs then 0 else 0.45
            end
            alLbl.TextTransparency = if hasConfigs then 0 else 0.45

            local isOn = hasConfigs and al.enabled
            local selCol = tb:get("selected")
            local txtCol = tb:get("text")
            local onTrack = lerpColor(selCol, txtCol, 0.26)
            runtime.tween(alSwitch, runtime.Presets.Toggle, {
                BackgroundColor3 = if isOn then onTrack else selCol,
            }, animated and win._animations)
            runtime.tween(alThumb, runtime.Presets.Toggle, {
                Position = UDim2.fromOffset(if isOn then 15 else 2, 2),
            }, animated and win._animations)

            if not hasConfigs then
                alDropLbl.Text = "No configs"
            elseif al.config and table.find(configs, al.config) then
                alDropLbl.Text = al.config
            else
                alDropLbl.Text = configs[1]
            end
        end

        -- rebuildConfigsList forward-declared above

        local function openRenameModal(targetName: string)
            if not cfgMgr then return end
            popMgr:CreateModal({
                Title = "Rename Config",
                Input = {
                    Placeholder = "Config name",
                    Default = targetName,
                    AutoFocus = true,
                    Validate = function(raw)
                        return cfgMgr:ValidateConfigName(raw)
                    end,
                },
                CancelText = "Cancel",
                ConfirmText = "Rename",
                OnConfirm = function(newName)
                    if not newName or newName == targetName then
                        return true
                    end
                    if cfgMgr:HasConfig(newName) then
                        popMgr:CreateModal({
                            Title = "Overwrite Config",
                            Icon = "save",
                            Body = string.format('Replace "%s" with "%s"?', newName, targetName),
                            CancelText = "Cancel",
                            ConfirmText = "Overwrite",
                            OnConfirm = function()
                                local ok, err = cfgMgr:RenameConfig(targetName, newName, true)
                                if ok then
                                    if selectedConfig == targetName then selectedConfig = newName end
                                    rebuildConfigsList(true)
                                    win:Notify("Renamed config: " .. newName)
                                else
                                    win:Notify("Rename failed: " .. tostring(err or "error"))
                                end
                            end,
                        })
                        return false
                    end
                    local ok, err = cfgMgr:RenameConfig(targetName, newName, false)
                    if ok then
                        if selectedConfig == targetName then selectedConfig = newName end
                        rebuildConfigsList(true)
                        win:Notify("Renamed config: " .. newName)
                        return true
                    end
                    win:Notify("Rename failed: " .. tostring(err or "error"))
                    return false
                end,
            })
        end

        local function openCreateModal()
            if not cfgMgr then return end
            popMgr:CreateModal({
                Title = "Create Config",
                Input = {
                    Placeholder = "Config name",
                    Default = "",
                    AutoFocus = true,
                    Validate = function(raw)
                        return cfgMgr:ValidateConfigName(raw)
                    end,
                },
                CancelText = "Cancel",
                ConfirmText = "Create",
                OnConfirm = function(cfgName)
                    if not cfgName then return false end
                    if cfgMgr:HasConfig(cfgName) then
                        popMgr:CreateModal({
                            Title = "Overwrite Config",
                            Icon = "save",
                            Body = string.format('Replace "%s" with your current settings?', cfgName),
                            CancelText = "Cancel",
                            ConfirmText = "Overwrite",
                            OnConfirm = function()
                                local ok, err = cfgMgr:CreateConfig(cfgName, true)
                                if ok then
                                    selectedConfig = cfgName
                                    rebuildConfigsList(true)
                                    win:Notify("Created config: " .. cfgName)
                                else
                                    win:Notify("Create failed: " .. tostring(err or "error"))
                                end
                            end,
                        })
                        return false
                    end
                    local ok, err = cfgMgr:CreateConfig(cfgName, false)
                    if ok then
                        selectedConfig = cfgName
                        rebuildConfigsList(true)
                        win:Notify("Created config: " .. cfgName)
                        return true
                    end
                    win:Notify("Create failed: " .. tostring(err or "error"))
                    return false
                end,
            })
        end

        local function openImportModal(targetName: string)
            if not cfgMgr then return end
            popMgr:CreateModal({
                Title = "Import JSON",
                Input = {
                    Placeholder = "Paste config JSON...",
                    Default = "",
                    AutoFocus = true,
                    Validate = function(raw)
                        local ok, _, err = cfgMgr:ValidateConfigJson(raw)
                        if ok then return true, raw, nil end
                        return false, nil, err or "Invalid JSON"
                    end,
                },
                CancelText = "Cancel",
                ConfirmText = "Import",
                OnConfirm = function(rawJson)
                    if not rawJson then return false end
                    popMgr:CreateModal({
                        Title = "Overwrite Config",
                        Icon = "download",
                        Body = string.format('Overwrite "%s" with imported JSON?', targetName),
                        CancelText = "Cancel",
                        ConfirmText = "Overwrite",
                        OnConfirm = function()
                            local ok, err = cfgMgr:ImportConfigJson(targetName, rawJson)
                            if ok then
                                rebuildConfigsList(false)
                                win:Notify("Imported JSON into: " .. targetName)
                            else
                                win:Notify("Import failed: " .. tostring(err or "invalid JSON"))
                            end
                        end,
                    })
                    return true
                end,
            })
        end

        local function openRowContextMenu(dotsBtn: TextButton, rowConfigName: string)
            if not cfgMgr then return end
            popMgr:OpenContextMenu(dotsBtn, {
                {
                    label = "Load",
                    icon = "folder-open",
                    onClick = function()
                        local ok, err = cfgMgr:LoadConfigByName(rowConfigName, { silentCallback = false })
                        if ok then
                            syncAllUiSettings(true)
                            rebuildConfigsList(false)
                            win:Notify("Loaded config: " .. rowConfigName)
                        else
                            win:Notify("Load failed: " .. tostring(err or "not found"))
                        end
                    end,
                },
                {
                    label = "Overwrite",
                    icon = "save",
                    onClick = function()
                        popMgr:CreateModal({
                            Title = "Overwrite Config",
                            Icon = "save",
                            Body = string.format('Replace "%s" with your current settings?', rowConfigName),
                            CancelText = "Cancel",
                            ConfirmText = "Overwrite",
                            OnConfirm = function()
                                local ok, err = cfgMgr:OverwriteConfig(rowConfigName)
                                if ok then
                                    rebuildConfigsList(false)
                                    win:Notify("Overwrote config: " .. rowConfigName)
                                else
                                    win:Notify("Overwrite failed: " .. tostring(err or "error"))
                                end
                            end,
                        })
                    end,
                },
                {
                    label = "Rename",
                    icon = "pencil",
                    onClick = function()
                        openRenameModal(rowConfigName)
                    end,
                },
                {
                    label = "Import",
                    icon = "download",
                    onClick = function()
                        openImportModal(rowConfigName)
                    end,
                },
                {
                    label = "Export",
                    icon = "upload",
                    onClick = function()
                        local ok, _, targetInfo = cfgMgr:ExportConfigJson(rowConfigName)
                        if ok then
                            if targetInfo == "clipboard" or (typeof(targetInfo) == "string" and targetInfo:sub(1, 9) == "clipboard") then
                                win:Notify("Exported JSON to clipboard: " .. rowConfigName)
                            elseif typeof(targetInfo) == "string" and targetInfo:sub(1, 5) == "file:" then
                                win:Notify("Exported JSON: " .. targetInfo:sub(6))
                            else
                                win:Notify("Exported JSON: " .. rowConfigName)
                            end
                        else
                            win:Notify("Export failed: " .. tostring(targetInfo or "error"))
                        end
                    end,
                },
                {
                    label = "Delete",
                    icon = "trash-2",
                    onClick = function()
                        popMgr:CreateModal({
                            Title = "Delete Config",
                            Icon = "trash-2",
                            Body = string.format('Delete "%s"?\nThis cannot be undone.', rowConfigName),
                            CancelText = "Cancel",
                            ConfirmText = "Delete",
                            OnConfirm = function()
                                local ok, err = cfgMgr:DeleteConfig(rowConfigName)
                                if ok then
                                    if selectedConfig == rowConfigName then
                                        selectedConfig = nil
                                    end
                                    rebuildConfigsList(true)
                                    win:Notify("Deleted config: " .. rowConfigName)
                                else
                                    win:Notify("Delete failed: " .. tostring(err or "error"))
                                end
                            end,
                        })
                    end,
                },
            }, {
                width = 128,
                rowHeight = 25,
                cornerRadius = 5,
                hideScrollbar = true,
                keepStackOpen = true,
                animated440 = true,
                placement = "adaptive_below",
                gap = 4,
            })
        end

        rebuildConfigsList = function(animated: boolean?)
            local oldRows = {}
            for _, entry in ipairs(rowEntries) do oldRows[entry.name] = entry end
            table.clear(rowEntries)

            local configs = getConfigNames()
            local isEmpty = (#configs == 0)
            emptyState.Visible = isEmpty
            configScroll.Visible = not isEmpty

            if selectedConfig and not table.find(configs, selectedConfig) then
                selectedConfig = nil
            end

            local al = getAutoloadState()
            for idx, cfgName in ipairs(configs) do
                local existing = oldRows[cfgName]
                if existing then
                    existing.row.LayoutOrder = idx
                    table.insert(rowEntries, existing)
                    oldRows[cfgName] = nil
                    continue
                end
                local isSel = (selectedConfig == cfgName)
                local isAuto = al.enabled and (al.config == cfgName)

                local row = instance.create("TextButton", {
                    Name = "ConfigRow_" .. cfgName,
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover"),
                    BackgroundTransparency = if isSel then 0 else 1,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, 26),
                    LayoutOrder = idx,
                    ZIndex = 65,
                    Parent = configScroll,
                }) :: TextButton
                instance.corner(row, 6)
                instance.padding(row, 0, 8, 0, 6)

                local zapIcon = icons.create("zap", {
                    Name = "AutoloadZap",
                    Size = UDim2.fromOffset(11, 11),
                    Position = UDim2.new(1, -38, 0.5, -5),
                    Visible = isAuto,
                    ZIndex = 66,
                    Parent = row,
                })
                if zapIcon then tb:bind(zapIcon, "ImageColor3", "muted") end

                local nameLbl = instance.create("TextLabel", {
                    Name = "ConfigName",
                    Text = cfgName,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = if isSel then tb:get("text") else lerpColor(tb:get("muted"), tb:get("text"), 0.25),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -44, 1, 0),
                    ZIndex = 66,
                    Parent = row,
                }) :: TextLabel

                local dotsBtn = instance.create("TextButton", {
                    Name = "MoreBtn",
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundColor3 = tb:get("hover"),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.fromOffset(22, 22),
                    Position = UDim2.new(1, -22, 0.5, -11),
                    ZIndex = 66,
                    Parent = row,
                }) :: TextButton
                instance.corner(dotsBtn, 5)
                local dotsIcon = icons.create("more-horizontal", {
                    Name = "Icon",
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(13, 13),
                    ZIndex = 67,
                    Parent = dotsBtn,
                })
                if dotsIcon then tb:bind(dotsIcon, "ImageColor3", "muted") end

                row.MouseEnter:Connect(function()
                    if selectedConfig ~= cfgName then
                        runtime.tween(row, runtime.Presets.Fast, {
                            BackgroundColor3 = tb:get("hover"),
                            BackgroundTransparency = 0.45,
                        }, win._animations)
                    end
                end)
                row.MouseLeave:Connect(function()
                    if selectedConfig ~= cfgName then
                        runtime.tween(row, runtime.Presets.Fast, {
                            BackgroundTransparency = 1,
                        }, win._animations)
                    end
                end)
                instance.connectClick(row, function()
                    selectedConfig = cfgName
                    updateRowSelectionVisuals(true)
                end)

                dotsBtn.MouseEnter:Connect(function()
                    runtime.tween(dotsBtn, runtime.Presets.Fast, {
                        BackgroundColor3 = tb:get("hover"),
                        BackgroundTransparency = 0.2,
                    }, win._animations)
                    if dotsIcon then
                        runtime.tween(dotsIcon, runtime.Presets.Fast, { ImageColor3 = tb:get("text") }, win._animations)
                    end
                end)
                dotsBtn.MouseLeave:Connect(function()
                    runtime.tween(dotsBtn, runtime.Presets.Fast, { BackgroundTransparency = 1 }, win._animations)
                    if dotsIcon then
                        runtime.tween(dotsIcon, runtime.Presets.Fast, { ImageColor3 = tb:get("muted") }, win._animations)
                    end
                end)
                instance.connectClick(dotsBtn, function()
                    openRowContextMenu(dotsBtn, cfgName)
                end)

                table.insert(rowEntries, {
                    name = cfgName,
                    selected = isSel, autoload = isAuto,
                    row = row,
                    label = nameLbl,
                    zap = zapIcon,
                    dots = dotsBtn,
                })
            end

            for _, entry in pairs(oldRows) do entry.row:Destroy() end
            updateRowSelectionVisuals(true)
            updateScrollBarVisibility()
            updateAutoloadVisuals(animated == true)

            if isEmpty and (wasEmpty == false or wasEmpty == nil) then
                triggerEmptyCreateHint()
            end
            wasEmpty = isEmpty
        end

        instance.connectClick(createBtn, openCreateModal)
        instance.connectClick(refreshBtn, function()
            if cfgMgr and cfgMgr.RefreshConfigs then
                local ok, err = cfgMgr:RefreshConfigs()
                rebuildConfigsList(true)
                if not ok and err ~= "disabled" then
                    win:Notify("Refresh failed: " .. tostring(err or "error"))
                end
            else
                rebuildConfigsList(true)
            end
        end)

        instance.connectClick(alSwitch, function()
            local configs = getConfigNames()
            if #configs == 0 or not cfgMgr then return end
            local al = getAutoloadState()
            local ok, err = cfgMgr:SetAutoloadEnabled(not al.enabled)
            if ok then
                updateAutoloadVisuals(true)
                updateRowSelectionVisuals(true)
            else
                win:Notify("Autoload update failed: " .. tostring(err or "error"))
            end
        end)

        instance.connectClick(alDropBtn, function()
            local configs = getConfigNames()
            if #configs == 0 or not cfgMgr then return end
            local al = getAutoloadState()
            local designated = al.config or configs[1]
            local items = {}
            for _, cfgName in ipairs(configs) do
                local isDesignated = (cfgName == designated)
                table.insert(items, {
                    label = cfgName,
                    icon = if isDesignated then "check" else "",
                    checked = isDesignated,
                    onClick = function()
                        local ok, err = cfgMgr:SetAutoloadConfig(cfgName)
                        if ok then
                            updateAutoloadVisuals(true)
                            updateRowSelectionVisuals(true)
                        else
                            win:Notify("Autoload update failed: " .. tostring(err or "error"))
                        end
                    end,
                })
            end
            local dropW = math.max(148, math.round(alDropBtn.AbsoluteSize.X / math.max(0.5, win._scale or 1)))
            if dropW <= 148 then dropW = 280 end
            popMgr:OpenContextMenu(alDropBtn, items, {
                width = dropW,
                keepStackOpen = true,
                animated440 = true,
                placement = "adaptive_below",
                gap = 4,
            })
        end)

        local cfgThemeConn = tb:onChange(function()
            if cfgPage.Parent then
                updateRowSelectionVisuals(false)
                updateAutoloadVisuals(false)
            end
        end)
        instance.own(body, cfgThemeConn)

        rebuildConfigsList(false)
        end

        ensureTabBuilt = function(targetName: string)
            if targetName == "Save Configs" then targetName = "Configs" end
            if builtTabs[targetName] then return end
            builtTabs[targetName] = true
            if targetName == "Themes" then
                buildThemesTab()
            elseif targetName == "UI Settings" then
                buildUiSettingsTab()
            elseif targetName == "Configs" then
                buildConfigsTab()
            end
        end

        ensureTabBuilt(popMgr._settingsTab or "Themes")

        local foot = instance.create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundTransparency = 1,
            LayoutOrder = 99,
            ZIndex = 63,
            Parent = body,
        })

        local resetBtn = instance.create("TextButton", {
            Name = "ResetDefaultsBtn",
            Text = "Reset defaults",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(102, 26),
            Position = UDim2.new(0, 0, 0.5, -13),
            ZIndex = 64,
            Parent = foot,
        })
        tb:bind(resetBtn, "TextColor3", "muted")
        resetBtn.MouseEnter:Connect(function()
            runtime.tween(resetBtn, runtime.Presets.Fast, { TextColor3 = tb:get("text") }, win._animations)
        end)
        resetBtn.MouseLeave:Connect(function()
            runtime.tween(resetBtn, runtime.Presets.Fast, { TextColor3 = tb:get("muted") }, win._animations)
        end)
        instance.connectClick(resetBtn, function()
            popMgr:Confirm("Reset defaults", "Restore settings to their default values?", function()
                if cfgMgr then
                    cfgMgr:ResetDefaults()
                    syncAllUiSettings(true)
                    if rebuildConfigsList then rebuildConfigsList(false) end
                else
                    win:SetTheme("Original")
                    win:SetDensity("Standard")
                    win:SetScale(nil)
                    win:SetCollapsed(false)
                    win:SetTouch(false)
                    win:SetAnimations(true)
                    if win.SetUnclamped then win:SetUnclamped(false) else win._unclamped = false end
                    syncAllUiSettings(true)
                end
                win:Notify("Defaults restored")
            end, { Icon = "rotate-ccw", ConfirmText = "Reset", CancelText = "Cancel" })
        end)

        local doneBtn = instance.create("TextButton", {
            Name = "DoneBtn",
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
        instance.connectClick(doneBtn, function() popMgr:Close() end)
    end, function()
        if win._syncScaleVisual == syncScale then win._syncScaleVisual = nil end
        if finishScaleDrag then finishScaleDrag(true) end
        for _, conn in ipairs(settingsConns) do conn:Disconnect() end
        table.clear(settingsConns)
    end, {
        hideScrollbar = true,
        dimTransparency = 0.20,
        duration = 0.16,
        animType = "slide",
        gap = 0,
        placement = "right_aligned",
        cornerRadius = 14,
        borderToken = "border",
        padding = 10,
    })
end

return settingsModal
