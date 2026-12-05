--!strict
-- src/components/button.lua
-- SubUI V19 upgraded action button (inline 35% width, 30px pill, dark subtle surface, press scale, loading dots lock, destructive confirm)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)
local cs = require(utility.componentStyle)

local button = {}
button.__index = button

function button.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local resolved = cs.resolve(window, "button", props)

    local iconInput = props.Icon or props.icon
    local showLead = (not cs.isNone(resolved.leading)) and iconInput ~= nil
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local tweenInfo = cs.makeTweenInfo(resolved)

    local rowPadV = if resolved.spacing == "tight" then 2 else 4
    local row = instance.create("Frame", {
        Name = (props.Name or props.name or "Button") .. "_Row",
        Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.CompactRowHeight)),
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.corner(row, cs.resolveRadius(resolved.rowRadius, style.Radii.Control))
    instance.padding(row, rowPadV, 8, rowPadV, 8)

    local leadIcon = if showLead
        then icons.create(iconInput, {
            Name = "RowIcon",
            Size = UDim2.fromOffset(15, 15),
            Position = UDim2.new(0, 0, 0.5, -7),
            Parent = row,
        })
        else nil
    if leadIcon and not isCustomIcon then
        tb:bind(leadIcon, "ImageColor3", "muted")
    end
    local textLeft = if leadIcon then 22 else 0

    local btnScaleW = if typeof(resolved.width) == "number"
        then math.clamp(resolved.width, 0.2, 0.7)
        elseif resolved.width == "wide" then 0.5
        elseif resolved.width == "full" then 1.0
        else 0.35
    local btnH = if resolved.height == "compact" then 26 elseif resolved.height == "large" then 34 else 30

    local titleText = props.Title or props.title or props.Name or props.name or "Button"
    local label = instance.create("TextLabel", {
        Name = "Label",
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = cs.resolveFont(resolved.weight),
        TextSize = cs.resolveTextSize(resolved.labelFontSize, window:_fontSize(-1)),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textLeft, 0),
        Size = UDim2.new(1 - btnScaleW, -(textLeft + 10), 1, 0),
        Parent = row,
    }) :: TextLabel
    tb:bind(label, "TextColor3", "text")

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
        Size = UDim2.new(btnScaleW, 0, 0, btnH),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Parent = row,
    }) :: TextButton
    instance.corner(btn, cs.resolveRadius(resolved.radius, 15))
    instance.padding(btn, 0, 10, 0, 10)
    instance.create("UISizeConstraint", {
        MinSize = Vector2.new(76, btnH),
        MaxSize = Vector2.new(260, btnH),
        Parent = btn,
    })

    local btnScale = instance.create("UIScale", {
        Name = "ButtonScale",
        Scale = 1,
        Parent = btn,
    }) :: UIScale

    local dots = if resolved.loading ~= "none" and resolved.loading ~= false
        then cs.createAnimatedDots(btn, tb, "text", 4)
        else nil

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
        label.TextTransparency = if disabled then 0.5 else 0
    end

    btn.MouseEnter:Connect(function()
        if disabled or not instance.isInteractive(row) then return end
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
        end, 0.96)
    end

    cs.attachFocusFeedback(btn, function(isFocused)
        focused = isFocused
        paintButton(true)
    end)

    local self = setmetatable({
        _window = window,
        _row = row,
        _btn = btn,
        _label = label,
        _dots = dots,
        _style = resolved,
        _props = props,
        _setLoading = nil :: ((boolean) -> ())?,
        _setDisabled = nil :: ((boolean) -> ())?,
        _setText = nil :: ((string) -> ())?,
    }, button)

    local function setLoadingState(state: boolean)
        loading = state
        if dots then
            dots.setVisible(state)
        end
        btn.Text = if state then "" else savedText
        paintButton(true)
    end

    local function setDisabledState(state: boolean)
        disabled = state
        row:SetAttribute("SubUIDisabled", if state then true else nil)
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
            setLoadingState(true)
            task.spawn(function()
                local ok, err = xpcall(callback, debug.traceback)
                if not ok then
                    warn("[SubUI Button Error]: " .. tostring(err))
                end
                if btn.Parent then
                    setLoadingState(false)
                end
            end)
        else
            local ok, err = pcall(callback)
            if not ok then warn("[SubUI Button Error]: " .. tostring(err)) end
        end
    end

    btn.MouseButton1Click:Connect(function()
        if disabled or not instance.isInteractive(row) or not window._popover:CanInteract(row) then
            return
        end
        if loading and resolved.loadingLock ~= "none" and resolved.loadingLock ~= false then
            return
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
    end)

    instance.own(row, tb:onChange(function()
        paintButton(false)
    end))

    instance.own(row, window._layoutSignal:Connect(function()
        row.Size = UDim2.new(1, 0, 0, window:_rowHeight(style.Layout.CompactRowHeight))
    end))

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
    if self._setDisabled then
        self._setDisabled(state == true)
    end
end

return button
