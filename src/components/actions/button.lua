--!strict
-- src/components/actions/button.lua
-- SubUI V19 Button using shared componentRow (Name -> Favorite -> Settings -> Pill Action Button)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local cs = require(utility.componentStyle)
local componentRow = require(utility.componentRow)
local componentSettings = require(script.Parent.Parent.settings.componentSettings)

local button = {}
button.__index = button

function button.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local registry = window._registry
    local resolved = cs.resolve(window, "button", props)
    local tweenInfo = cs.makeTweenInfo(resolved)

    local flag = props.Flag or props.flag or (props.Name or props.name or "Button")
    local titleText = props.Title or props.title or props.Name or props.name or "Button"
    local settingsSpec = props.Settings or props.settings or props.SubSettings or props.subSettings
    local hasSettings = (settingsSpec ~= nil and settingsSpec ~= false) and not (parentGroup._isSettingsPopup == true or props.HideAccessories == true)

    if settingsSpec ~= nil and settingsSpec ~= false then
        componentSettings.registerItems(registry, flag, settingsSpec)
    end

    local btnH = if resolved.height == "compact" then 26 elseif resolved.height == "large" then 34 else 30
    local rowMeta = componentRow.create(window, parentGroup._container, props, {
        flag = flag,
        title = titleText,
        hasSettings = hasSettings,
        hideAccessories = (parentGroup._isSettingsPopup == true or props.HideAccessories == true),
        hoverSurface = false,
        controlHeight = btnH,
        controlWidthScale = if typeof(resolved.width) == "number" then resolved.width else nil,
    })

    local actionText = props.ButtonText or props.buttonText or "Run"
    local btn = instance.create("TextButton", {
        Name = "ActionButton",
        Text = actionText,
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.weight),
        TextSize = cs.resolveTextSize(resolved.fontSize, 11),
        TextXAlignment = if resolved.textAlign == "left" then Enum.TextXAlignment.Left elseif resolved.textAlign == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, btnH),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Parent = rowMeta.controlSlot,
    }) :: TextButton
    instance.corner(btn, if props.Radius then cs.resolveRadius(props.Radius, 6) else 6)
    instance.padding(btn, 0, 10, 0, 10)

    local btnScale = instance.create("UIScale", {
        Name = "ButtonScale",
        Scale = 1,
        Parent = btn,
    }) :: UIScale

    local hovered = false
    local focused = false
    local loading = false
    local disabled = props.Disabled == true or props.disabled == true
    local savedText = actionText

    local function paintButton(animated: boolean)
        local isLight = cs.isLightTheme(tb)
        local baseCol = if resolved.contrast == "dark"
            then cs.resolveColor(tb, resolved.buttonColor, "input", -0.05)
            elseif resolved.contrast == "high" then tb:get("accent")
            else cs.resolveColor(tb, resolved.buttonColor, "input", 0)
        local targetCol = baseCol
        if not disabled then
            if focused and resolved.focus == "surface" then
                targetCol = cs.shiftColor(baseCol, 0.12, isLight)
            elseif hovered and resolved.hover == "brightness" then
                targetCol = cs.shiftColor(baseCol, 0.08, isLight)
            end
        end
        local textCol = if resolved.contrast == "high" then tb:get("ink") else tb:get("text")
        local targetTextTrans = if loading then 1 elseif disabled then 0.55 else 0
        local targetBgTrans = if disabled then 0.45 else 0

        local anim = animated and window._animations
        runtime.tween(btn, tweenInfo, {
            BackgroundColor3 = targetCol,
            BackgroundTransparency = targetBgTrans,
            TextColor3 = textCol,
            TextTransparency = targetTextTrans,
        }, anim)
        rowMeta.nameLabel.TextTransparency = if disabled then 0.5 else 0
    end

    btn.MouseEnter:Connect(function()
        if disabled or not instance.isInteractive(rowMeta.row) then return end
        hovered = true
        paintButton(true)
    end)
    btn.MouseLeave:Connect(function()
        hovered = false
        paintButton(true)
    end)

    if resolved.press == "scale" then
        cs.attachPressScale(btn, btnScale, function()
            return (not disabled) and (not loading) and window._animations
        end, 0.95)
    end

    cs.attachFocusFeedback(btn, function(isFocused)
        focused = isFocused
        paintButton(true)
    end)

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _title = titleText,
        _row = rowMeta.row,
        _rowMeta = rowMeta,
        _btn = btn,
        _label = rowMeta.nameLabel,
        _gearBtn = rowMeta.gearBtn,
        _settingsSpec = settingsSpec,
        _style = resolved,
        _props = props,
        _setLoading = nil :: ((boolean) -> ())?,
        _setDisabled = nil :: ((boolean) -> ())?,
        _setText = nil :: ((string) -> ())?,
    }, button)

    if rowMeta.gearBtn then
        rowMeta.gearBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row) then return end
            componentSettings.open(window, rowMeta.gearBtn :: TextButton, flag, titleText, settingsSpec, rowMeta.setSettingsActive)
        end)
    end

    local loadingVisualToken = 0
    local function setLoadingVisual(state: boolean)
        if state and not self._dots and resolved.loading ~= "none" and resolved.loading ~= false and btn.Parent then
            self._dots = cs.createAnimatedDots(btn, tb, "text", 4)
        end
        if self._dots then
            self._dots.setVisible(state)
        end
        btn.Text = if state then "" else savedText
        paintButton(true)
    end

    local function setLoadingState(state: boolean)
        loadingVisualToken += 1
        loading = state
        setLoadingVisual(state)
    end

    local function setDisabledState(state: boolean)
        disabled = state
        instance.setDisabled(rowMeta.row, state)
        paintButton(true)
    end

    local function setTextState(nextText: string)
        savedText = tostring(nextText)
        if not loading then
            btn.Text = savedText
        end
    end

    self._setLoading = setLoadingState
    self._setDisabled = setDisabledState
    self._setText = setTextState

    local callback = props.Callback or props.callback or function() end
    local isDestructive = props.Destructive == true or props.destructive == true
    local confirmCfg = props.Confirm or props.confirm
    local needsConfirm = (resolved.confirmation == "always")
        or (resolved.confirmation == "destructive" and (isDestructive or confirmCfg ~= nil))

    local function executeAction()
        if disabled then return end
        if loading and resolved.loadingLock ~= "none" and resolved.loadingLock ~= false then
            return
        end
        if resolved.loadingLock ~= "none" and resolved.loadingLock ~= false then
            loading = true
            loadingVisualToken += 1
            local myTok = loadingVisualToken
            task.delay(0.08, function()
                if loading and loadingVisualToken == myTok and btn.Parent then
                    setLoadingVisual(true)
                end
            end)
            task.spawn(function()
                local trace = if typeof(debug) == "table" and typeof(debug.traceback) == "function"
                    then debug.traceback else tostring
                local ok, err = xpcall(callback, trace)
                if not ok then
                    runtime.warn("[SubUI Button Error]: " .. tostring(err), rowMeta.row)
                end
                if btn.Parent then
                    setLoadingState(false)
                else
                    loading = false
                    loadingVisualToken += 1
                end
            end)
        else
            local ok, err = pcall(callback)
            if not ok then runtime.warn("[SubUI Button Error]: " .. tostring(err), rowMeta.row) end
        end
    end

    local armedAt: number? = nil
    local expiry
    local function cancelInline()
        if expiry then expiry(); expiry = nil end
        if armedAt then armedAt = nil; btn.Text = savedText; paintButton(true) end
    end
    if props.InlineConfirm then
        btn.MouseLeave:Connect(cancelInline)
        instance.own(rowMeta.row, function() if expiry then expiry(); expiry=nil end end)
    end
    local function click(programmatic)
        if disabled or (not programmatic and (not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(rowMeta.row))) then
            return
        end
        if loading and resolved.loadingLock ~= "none" and resolved.loadingLock ~= false then
            return
        end
        if props.InlineConfirm then
            local now = os.clock()
            if not armedAt or now - armedAt > 4 then
                cancelInline()
                armedAt = now
                expiry = window._scope:delay(4, function()
                    expiry = nil
                    if armedAt == now and btn.Parent then cancelInline() end
                end)
                btn.Text = props.ConfirmText or "Confirm?"
                runtime.tween(btn, runtime.Presets.Component, { BackgroundColor3 = tb:get("hover") }, window._animations)
                return
            end
            cancelInline()
        end
        if needsConfirm then
            local cTbl = if typeof(confirmCfg) == "table" then confirmCfg else {}
            local dlgTitle = cTbl.Title or cTbl.title or ("Confirm " .. titleText)
            local dlgBody = cTbl.Body or cTbl.body or cTbl.Message or cTbl.message or ("Are you sure you want to " .. string.lower(actionText) .. "?")
            local dlgIcon = cTbl.Icon or cTbl.icon or "alert-triangle"
            local dur = cs.resolveDuration(resolved)
            local easeStyleName, easeDirName = cs.resolveEasing(resolved)
            window._popover:Confirm(dlgTitle, dlgBody, executeAction, {
                Icon = dlgIcon,
                ConfirmText = cTbl.ConfirmText or actionText,
                CancelText = cTbl.CancelText or "Cancel",
                Duration = dur,
                EasingStyle = (Enum.EasingStyle :: any)[easeStyleName],
                EasingDirection = (Enum.EasingDirection :: any)[easeDirName],
            })
        else
            executeAction()
        end
    end
    self._click=function() click(true) end
    instance.connectClick(btn, function() click(false) end)

    instance.own(rowMeta.row, tb:onChange(function()
        paintButton(false)
    end))

    local secondaryActions = props.SecondaryActions or props.secondaryActions
    if typeof(secondaryActions) == "table" and #secondaryActions > 0 then
        local splitH = if btn.Size.Y.Offset > 0 then btn.Size.Y.Offset else 28
        local splitBtn = instance.create("TextButton", {
            Name = "SplitChevron",
            Size = UDim2.fromOffset(22, splitH),
            Position = UDim2.new(1, -22, 0.5, -math.floor(splitH / 2)),
            Text = "▾",
            TextSize = 11,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Parent = rowMeta.controlSlot,
        }) :: TextButton
        instance.corner(splitBtn, 6)
        tb:bind(splitBtn, "BackgroundColor3", "row")
        tb:bind(splitBtn, "TextColor3", "muted")
        instance.attachHover(splitBtn, tb, "row", "hover", nil, runtime, function() return window._animations end)
        btn.Size = UDim2.new(1, -26, 0, splitH)
        instance.connectClick(splitBtn, function()
            if disabled or loading or not instance.isInteractive(rowMeta.row) or not window._popover:CanInteract(splitBtn) then return end
            local menuItems = {}
            for _, act in ipairs(secondaryActions) do
                if typeof(act) == "table" then
                    table.insert(menuItems, {
                        label = tostring(act.Title or act.label or "Action"),
                        icon = act.Icon or act.icon,
                        destructive = act.Danger == true or act.destructive == true,
                        disabled = act.Disabled == true or act.disabled == true,
                        confirm = act.Confirm or act.confirm,
                        onClick = function()
                            local cb = act.Callback or act.onClick
                            if typeof(cb) ~= "function" then return end
                            if not pcall(cb) then
                                window:_recordDiagnostic({flag=props.Flag, family="Button", mode="Split", error="Secondary action failed"})
                                return
                            end
                            if props._api then props._api.emit("Clicked","User") end
                        end,
                    })
                end
            end
            if #menuItems > 0 and window._popover and window._popover.OpenContextMenu then
                window._popover:OpenContextMenu(splitBtn, menuItems, { elementMenu = true })
            end
        end)
    end

    paintButton(false)
    return self
end

function button:SetText(text: string)
    if self._setText then
        self._setText(text)
    else
        self._btn.Text = text
    end
end

function button:SetLoading(state: boolean)
    if self._setLoading then
        self._setLoading(state == true)
    end
end

function button:SetDisabled(state: boolean)
    local entry = self._window._entriesByFlag[self._flag]
    if entry and entry.elem == self then
        self._window:SetControlDisabled(self._flag, state == true)
    elseif self._setDisabled then
        self._setDisabled(state == true)
    end
end

return button
