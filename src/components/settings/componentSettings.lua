--!strict
-- src/components/settings/componentSettings.lua
-- Reusable Component Settings floating popup (280px, 12px corners, plain header, scrolling content, text-only Reset defaults / Done footer, icon-free reset confirm)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local style = require(utility.style)
local cs = require(utility.componentStyle)

local componentSettings = {}

function componentSettings.registerItems(registry: any, parentFlag: string, settingsSpec: any): { any }
    if settingsSpec == nil or settingsSpec == false then
        return {}
    end
    local specTbl = if typeof(settingsSpec) == "table" then settingsSpec else {}
    local subItems: { any } = specTbl.Controls or specTbl.controls or {
        { type = "dropdown", flag = parentFlag .. "_mode", title = "Mode", default = "Standard", options = { "Standard", "Fast", "Safe" } },
        { type = "slider", flag = parentFlag .. "_adj", title = "Adjustment", default = 50, min = 0, max = 100, step = 1, unit = "%" },
        { type = "checkbox", flag = parentFlag .. "_extra", title = "Additional option", default = false },
    }
    for _, item in ipairs(subItems) do
        local subFlag = item.Flag or item.flag or (parentFlag .. "_" .. tostring(item.Title or item.title or "opt"))
        local kind = string.lower(tostring(item.type or item.Type or "toggle"))
        local default = if item.default ~= nil then item.default else item.Default
        if kind == "segmented" or kind == "dropdown" or kind == "multi" then
            local opts = item.options or item.Options or { "Standard", "Fast" }
            registry:register({
                flag = subFlag,
                type = if kind == "multi" then "multi" else "select",
                default = if default ~= nil then default elseif kind == "multi" then {} else opts[1],
                options = opts,
                persist = if item.Persist ~= nil then item.Persist else item.persist,
            })
        elseif kind == "slider" or kind == "number" or kind == "stepper" then
            registry:register({
                flag = subFlag,
                type = if kind == "slider" then "range" else kind,
                default = if item.default ~= nil then item.default elseif item.Default ~= nil then item.Default else (item.min or item.Min or 0),
                min = item.min or item.Min or 0,
                max = item.max or item.Max or 100,
                step = item.step or item.Step or 1,
                unit = item.unit or item.Unit or "",
                persist = if item.Persist ~= nil then item.Persist else item.persist,
            })
        elseif kind == "keybind" or kind == "key" then
            registry:register({
                flag = subFlag,
                type = "key",
                default = item.default or item.Default or { key = "", mode = "Press" },
                persist = if item.Persist ~= nil then item.Persist else item.persist,
            })
        elseif kind == "color" or kind == "colorpicker" then
            registry:register({
                flag = subFlag,
                type = "color",
                default = item.default or item.Default or "#bbbbbb",
                persist = if item.Persist ~= nil then item.Persist else item.persist,
            })
        elseif kind == "input" or kind == "textbox" or kind == "text" then
            registry:register({
                flag = subFlag,
                type = "text",
                default = item.default or item.Default or "",
                persist = if item.Persist ~= nil then item.Persist else item.persist,
            })
        elseif kind ~= "button" then
            registry:register({
                flag = subFlag,
                type = if kind == "toggle" then "toggle" else "check",
                default = default == true,
                persist = if item.Persist ~= nil then item.Persist else item.persist,
            })
        end
    end
    return subItems
end

function componentSettings.open(
    window: any,
    anchor: GuiObject,
    parentFlag: string,
    parentTitle: string,
    settingsSpec: any,
    onActiveChanged: ((active: boolean) -> ())?
)
    if not settingsSpec then return end
    local tb = window._themeBinder
    local reg = window._registry
    local specTbl = if typeof(settingsSpec) == "table" then settingsSpec else {}
    local title = specTbl.Title or specTbl.title or (parentTitle .. " settings")
    local items = componentSettings.registerItems(reg, parentFlag, settingsSpec)

    -- Lazy-load component constructors to avoid circular module load
    local componentsFolder = script.Parent.Parent
    local toggle = require(componentsFolder.selection.toggle)
    local slider = require(componentsFolder.numeric.slider)
    local dropdown = require(componentsFolder.selection.dropdown)
    local inputCtrl = require(componentsFolder.inputs.input)
    local button = require(componentsFolder.actions.button)
    local keybind = require(componentsFolder.inputs.keybind)
    local colorpicker = require(componentsFolder.inputs.colorpicker)
    local checkbox = require(componentsFolder.selection.checkbox)
    local segmented = require(componentsFolder.selection.segmented)

    if onActiveChanged then
        pcall(onActiveChanged, true)
    end

    local padVal = style.Layout.SettingsPopupPadding
    local headerH = 20
    local footerH = 34
    local contentGap = 6
    local estContentH = math.max(36, #items * 38)
    local chromeH = padVal * 2 + headerH + 1 + footerH + 18
    local function maxHeight()
        local viewportH = runtime.getViewportSize().Y
        local rootH = window._overlayRoot.AbsoluteSize.Y
        local h = if rootH > 0 then math.min(rootH, viewportH) else viewportH
        return math.max(chromeH + 1, h / math.max(runtime.MIN_SCALE, window._scale or 1) - 80)
    end
    local maxAvailH = maxHeight()
    local totalH = math.min(maxAvailH, chromeH + estContentH)

    local function onPopupClosed()
        if onActiveChanged then
            pcall(onActiveChanged, false)
        end
    end

    window._popover:Open(title, anchor, "comp_settings_" .. parentFlag, style.Layout.SettingsPopupWidth, totalH, function(body: Frame)
        -- 1. Clean left-aligned header with subtle bottom hairline
        local headerLbl = instance.create("TextLabel", {
            Name = "SettingsTitle",
            Text = title,
            Font = Enum.Font.GothamBold,
            TextSize = style.Text.PopupTitle,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, headerH),
            LayoutOrder = 1,
            ZIndex = 65,
            Parent = body,
        }) :: TextLabel
        tb:bind(headerLbl, "TextColor3", "text")

        local headerLine = instance.create("Frame", {
            Name = "HeaderDivider",
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = tb:get("border"),
            BackgroundTransparency = 0.65,
            BorderSizePixel = 0,
            LayoutOrder = 2,
            ZIndex = 65,
            Parent = body,
        }) :: Frame
        tb:bind(headerLine, "BackgroundColor3", "border")

        -- 2. Scrolling content area (stays inside title + footer)
        local scrollH = math.max(1, totalH - chromeH)
        local scrollContent = instance.create("ScrollingFrame", {
            Name = "SettingsScroll",
            Size = UDim2.new(1, 0, 0, scrollH),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            ScrollBarImageTransparency = 1,
            TopImage = "",
            MidImage = "",
            BottomImage = "",
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            LayoutOrder = 3,
            ZIndex = 65,
            Parent = body,
        }) :: ScrollingFrame
        tb:bind(scrollContent, "ScrollBarImageColor3", "muted")
        local scrollList = instance.list(scrollContent, { Padding = UDim.new(0, contentGap) })

        local proxyGroup = {
            _container = scrollContent,
            _tab = { _window = window },
            _window = window,
            _title = title,
            _isSettingsPopup = true,
        }

        for _, item in ipairs(items) do
            local subFlag = item.Flag or item.flag or (parentFlag .. "_" .. tostring(item.Title or item.title or "opt"))
            local kind = string.lower(tostring(item.type or item.Type or "toggle"))
            local subProps: { [string]: any } = {
                Flag = subFlag,
                Title = item.Title or item.title or "Setting",
                Default = if item.default ~= nil then item.default else item.Default,
                Options = item.options or item.Options or (if kind == "multi" or kind == "dropdown" or kind == "segmented" then {"Standard", "Fast"} else nil),
                Persist = if item.Persist ~= nil then item.Persist else item.persist,
                Min = item.min or item.Min,
                Max = item.max or item.Max,
                Step = item.step or item.Step,
                Unit = item.unit or item.Unit,
                Callback = item.callback or item.Callback,
                ButtonText = item.buttonText or item.ButtonText,
                Placeholder = item.placeholder or item.Placeholder,
                HideAccessories = true,
                HoverSurface = false,
                Inline = true,
                Compact = true,
                SettingsField = true,
                StyleOverrides = {
                    width = style.Layout.SettingsFieldScale,
                    desc = "none",
                    description = "none",
                },
            }

            if kind == "dropdown" or kind == "multi" or kind == "segmented" then
                subProps.Multi = (kind == "multi")
                dropdown.new(proxyGroup, subProps)
            elseif kind == "slider" then
                slider.new(proxyGroup, subProps)
            elseif kind == "number" or kind == "stepper" or kind == "input" or kind == "textbox" or kind == "text" then
                subProps.Mode = if kind == "number" or kind == "stepper" then kind else "text"
                inputCtrl.new(proxyGroup, subProps)
            elseif kind == "button" then
                button.new(proxyGroup, subProps)
            elseif kind == "keybind" or kind == "key" then
                keybind.new(proxyGroup, subProps)
            elseif kind == "color" or kind == "colorpicker" then
                colorpicker.new(proxyGroup, subProps)
            elseif kind == "toggle" then
                toggle.new(proxyGroup, subProps)
            else
                checkbox.new(proxyGroup, subProps)
            end
        end

        -- 3. Footer with subtle divider and clear action hierarchy
        local foot = instance.create("Frame", {
            Name = "SettingsFooter",
            Size = UDim2.new(1, 0, 0, footerH),
            BackgroundTransparency = 1,
            LayoutOrder = 4,
            ZIndex = 65,
            Parent = body,
        }) :: Frame

        local footerLine = instance.create("Frame", {
            Name = "FooterDivider",
            Size = UDim2.new(1, 0, 0, 1),
            Position = UDim2.fromOffset(0, 0),
            BackgroundColor3 = tb:get("border"),
            BackgroundTransparency = 0.72,
            BorderSizePixel = 0,
            ZIndex = 65,
            Parent = foot,
        }) :: Frame
        tb:bind(footerLine, "BackgroundColor3", "border")

        local resetBtn = instance.create("TextButton", {
            Name = "ResetDefaultsBtn",
            Text = "Reset",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.ComponentName,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Center,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(60, 24),
            Position = UDim2.fromOffset(0, 9),
            ZIndex = 66,
            Parent = foot,
        }) :: TextButton
        instance.corner(resetBtn, style.Radii.Control)
        tb:bind(resetBtn, "TextColor3", "muted")
        tb:bind(resetBtn, "BackgroundColor3", "hover")
        resetBtn.MouseEnter:Connect(function()
            runtime.tween(resetBtn, runtime.Presets.Component, {
                TextColor3 = tb:get("text"),
                BackgroundTransparency = 0.45,
            }, window._animations)
        end)
        resetBtn.MouseLeave:Connect(function()
            runtime.tween(resetBtn, runtime.Presets.Component, {
                TextColor3 = tb:get("muted"),
                BackgroundTransparency = 1,
            }, window._animations)
        end)

        local doneBtn = instance.create("TextButton", {
            Name = "DoneBtn",
            Text = "Done",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.ComponentName,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Center,
            BackgroundColor3 = tb:get("input"),
            BackgroundTransparency = 0,
            Size = UDim2.fromOffset(64, 24),
            Position = UDim2.new(1, -64, 0, 9),
            ZIndex = 66,
            Parent = foot,
        }) :: TextButton
        instance.corner(doneBtn, style.Radii.Control)
        local doneStroke = instance.stroke(doneBtn, tb:get("border"), 1, 0.55)
        tb:bind(doneBtn, "TextColor3", "text")
        tb:bind(doneBtn, "BackgroundColor3", "input")
        tb:bind(doneStroke, "Color", "border")
        doneBtn.MouseEnter:Connect(function()
            runtime.tween(doneBtn, runtime.Presets.Component, {
                BackgroundColor3 = tb:get("selected"),
                TextColor3 = cs.shiftColor(tb:get("text"), 0.2, cs.isLightTheme(tb)),
            }, window._animations)
        end)
        doneBtn.MouseLeave:Connect(function()
            runtime.tween(doneBtn, runtime.Presets.Component, {
                BackgroundColor3 = tb:get("input"),
                TextColor3 = tb:get("text"),
            }, window._animations)
        end)

        doneBtn.MouseButton1Click:Connect(function()
            if not window._popover:CanInteract(doneBtn) then return end
            window._popover:Close()
        end)

        resetBtn.MouseButton1Click:Connect(function()
            if not window._popover:CanInteract(resetBtn) then return end
            window._popover:ConfirmTextOnly(
                "Reset defaults",
                "Restore this component's settings to their default values?",
                function()
                    for _, item in ipairs(items) do
                        local subFlag = item.Flag or item.flag or (parentFlag .. "_" .. tostring(item.Title or item.title or "opt"))
                        reg:reset(subFlag)
                    end
                    if specTbl.ResetPrimary == true then
                        reg:reset(parentFlag)
                    end
                end,
                nil,
                { ConfirmText = "Reset", CancelText = "Cancel" }
            )
        end)

        -- Sync scroll frame height to measured content when AutomaticSize updates
        local function syncMeasuredHeight()
            if window._popover._anchor ~= anchor or not scrollContent.Parent then return end
            local contentSize = scrollList.AbsoluteContentSize
            local scale = math.max(0.5, window._scale or 1)
            local measured = if contentSize then math.ceil(contentSize.Y / scale) else 0
            local nextScrollH = math.min(maxHeight() - chromeH, if measured > 0 then math.max(36, measured) else estContentH)
            if scrollContent.Size.Y.Offset ~= nextScrollH then
                scrollContent.Size = UDim2.new(1, 0, 0, nextScrollH)
                window._popover:ResizeHeight(chromeH + nextScrollH)
            end
        end
        instance.own(scrollContent, scrollList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncMeasuredHeight))
        instance.own(scrollContent, window._overlayRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncMeasuredHeight))
        instance.own(scrollContent, window._uiScale:GetPropertyChangedSignal("Scale"):Connect(syncMeasuredHeight))
    end, onPopupClosed, {
        hideHeader = true,
        hideScrollbar = true,
        rawBody = true,
        dimTransparency = 0.65,
        duration = 0.44,
        animType = "scale",
        scaleFade = true,
        easingStyle = Enum.EasingStyle.Sine,
        easingDirection = Enum.EasingDirection.InOut,
        surfaceToken = "pop",
        padding = padVal,
        gap = 6,
        placement = "right_aligned",
        cornerRadius = style.Radii.SettingsPopup,
    })
end

return componentSettings
