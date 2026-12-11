--!strict
-- src/utility/componentRow.lua
-- Shared responsive component row anatomy: Favorite Star (fixed left column) -> Element Name -> Settings Gear -> Primary Control
-- Handles adaptive inline/stacked breakpoint (280px), independent accessory hitboxes, and zero overlap.

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")
local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")
local icons = if script and script.Parent then require(script.Parent.icons) else require("./icons")
local style = if script and script.Parent then require(script.Parent.style) else require("./style")
local cs = if script and script.Parent then require(script.Parent.componentStyle) else require("./componentStyle")
local layoutEngine = if script and script.Parent then require(script.Parent.layoutEngine) else require("./layoutEngine")

local componentRow = {}

export type RowOptions = {
    flag: string?,
    title: string?,
    stacked: boolean?,
    hasSettings: boolean?,
    hideAccessories: boolean?,
    minHeight: number?,
    controlHeight: number?,
    hoverSurface: boolean?,
    controlWidthScale: number?,
    controlMinWidth: number?,
    controlMaxWidth: number?,
    adaptiveField: boolean?,
}

export type BuiltRow = {
    row: Frame,
    topRow: Frame,
    bottomRow: Frame?,
    nameLabel: TextLabel,
    controlSlot: Frame,
    favBtn: TextButton?,
    gearBtn: TextButton?,
    setFavorited: ((boolean) -> ())?,
    setSettingsActive: ((boolean) -> ())?,
    setStatusActive: ((boolean) -> ())?,
    addStatusDot: (() -> Frame)?,
    addHeaderButton: ((iconName: string, name: string, onClick: () -> ()) -> TextButton)?,
    recalcLayout: () -> (),
    isStacked: () -> boolean,
}

local function attachAccessoryFeedback(
    btn: TextButton,
    tb: any,
    getIconColor: () -> Color3,
    setIconColor: (Color3) -> (),
    isLockedBright: () -> boolean,
    animFn: () -> boolean
)
    local hovered = false
    local scaleObj = instance.create("UIScale", {
        Name = "AccessoryScale",
        Scale = 1,
        Parent = btn,
    }) :: UIScale

    local info = runtime.makeTweenInfo(0.24, "Exponential", "Out")
    local function paint(animated: boolean)
        local isLight = cs.isLightTheme(tb)
        local base = getIconColor()
        local targetCol = if hovered and not isLockedBright()
            then cs.shiftColor(base, 0.25, isLight)
            else base
        local anim = animated and animFn()
        if anim then
            setIconColor(targetCol)
            runtime.tween(btn, info, {
                BackgroundTransparency = if hovered then 0.55 else 1,
                BackgroundColor3 = tb:get("hover"),
            }, true)
        else
            setIconColor(targetCol)
            btn.BackgroundTransparency = if hovered then 0.55 else 1
            btn.BackgroundColor3 = tb:get("hover")
        end
    end

    btn.MouseEnter:Connect(function()
        if not instance.isInteractive(btn) then return end
        hovered = true
        paint(true)
    end)
    btn.MouseLeave:Connect(function()
        hovered = false
        paint(true)
    end)
    cs.attachPressScale(btn, scaleObj, animFn, 0.90)

    return paint
end

function componentRow.create(
    window: any,
    parentContainer: Instance,
    props: { [string]: any }?,
    opts: RowOptions?
): BuiltRow
    local p = props or {}
    local o = opts or {}
    local tb = window._themeBinder
    local tweenInfo = runtime.Presets.Component

    local flag = o.flag or p.Flag or p.flag or p.Name or p.name or "Control"
    local titleText = o.title or p.Title or p.title or p.Name or p.name or "Control"
    local hideAcc = o.hideAccessories == true or p.HideAccessories == true
    local hasSettings = (not hideAcc) and (o.hasSettings == true)
    local showFav = not hideAcc
    local forceStacked = o.stacked == true
    local disableStack = (o.stacked == false or p.DisableStack == true or p.Inline == true)
    local adaptiveField = o.adaptiveField ~= false
    local fieldScale = o.controlWidthScale or (if hideAcc then style.Layout.SettingsFieldScale else style.Layout.FieldScale)
    local fieldMinW = if disableStack then math.min(o.controlMinWidth or style.Layout.FieldMinWidth, 96) else (o.controlMinWidth or style.Layout.FieldMinWidth)
    local fieldMaxW = o.controlMaxWidth or style.Layout.FieldMaxWidth
    local padH = if p.Compact == true then 2 else style.Layout.RowPadH
    local padV = if p.Compact == true then 2 else style.Layout.RowPadV
    local ctrlH = o.controlHeight or 0
    local baseMinH = if p.Compact == true then 28 else (o.minHeight or style.Layout.RowHeight)
    local minH = math.max(baseMinH, if ctrlH > 0 then (ctrlH + padV * 2) else 0)
    local innerMinH = math.max(22, minH - padV * 2, ctrlH)

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, minH),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentContainer,
    }) :: Frame
    instance.corner(row, style.Radii.Control)
    instance.padding(row, padV, padH, padV, padH)
    local rowLayout = instance.list(row, { Padding = UDim.new(0, style.Layout.RowSpacing) })
    local syncRowHeight = layoutEngine.bindVerticalContent(row, rowLayout)

    if o.hoverSurface ~= false and p.HoverSurface ~= false then
        instance.attachRowHover(row, tb, runtime, function() return window._animations end)
    end

    local topRow = instance.create("Frame", {
        Name = "Head",
        Size = UDim2.new(1, 0, 0, innerMinH),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 1,
        Parent = row,
    }) :: Frame

    local bottomRow = instance.create("Frame", {
        Name = "BottomRow",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        LayoutOrder = 2,
        Parent = row,
    }) :: Frame

    -- 1. Left-Aligned Favorite Star (hover-revealed on mouse, tap/long-press revealed on touch, always visible when favorited)
    local favBtn: TextButton? = nil
    local favStarOutline: GuiObject? = nil
    local favStarFilled: TextLabel? = nil
    local isFavorited = false
    local rowHovered = false
    local touchRevealed = false
    local accessoryRevealed = false
    local touchHideToken = 0
    local repaintFav: ((boolean) -> ())? = nil
    local favColumnW = if showFav then (style.Layout.AccessoryHit + style.Layout.FavoriteToNameGap) else 0
    local extraHeaderButtons: { { button: TextButton, icon: GuiObject?, hiddenByDefault: boolean } } = {}

    local function isFavVisible(): boolean
        if not showFav then return false end
        return isFavorited or rowHovered or touchRevealed or accessoryRevealed
    end

    if showFav then
        favBtn = instance.create("TextButton", {
            Name = "FavoriteBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(style.Layout.AccessoryHit, style.Layout.AccessoryHit),
            Visible = true,
            ZIndex = 5,
            Parent = topRow,
        }) :: TextButton
        instance.corner(favBtn :: TextButton, style.Radii.Accessory)

        local favIconPx = style.Layout.FavoriteIcon
        favStarOutline = icons.create("star", {
            Name = "StarOutline",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(favIconPx, favIconPx),
            ImageColor3 = tb:get("muted"),
            Visible = true,
            ZIndex = 6,
            Parent = favBtn,
        })
        favStarFilled = instance.create("TextLabel", {
            Name = "StarFilled",
            Text = "\u{2605}",
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(14, 14),
            Visible = false,
            ZIndex = 6,
            Parent = favBtn,
        }) :: TextLabel

        repaintFav = attachAccessoryFeedback(
            favBtn :: TextButton,
            tb,
            function()
                return if isFavorited then tb:get("text") else tb:get("muted")
            end,
            function(col)
                if favStarOutline then icons.setColor(favStarOutline, col) end
                if favStarFilled then favStarFilled.TextColor3 = col end
            end,
            function() return isFavorited end,
            function() return window._animations end
        )
    end

    -- 2. Left Name Container (slides right when Favorite star is visible, truncates with Ellipsis)
    local nameContainer = instance.create("Frame", {
        Name = "NameRegion",
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = topRow,
    }) :: Frame

    local statusDot: Frame? = nil
    local statusActive = false
    local nameLabel = instance.create("TextLabel", {
        Name = "Label",
        Text = titleText,
        TextColor3 = tb:get("text"),
        Font = Enum.Font.Gotham,
        TextSize = style.Text.ComponentName,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.fromScale(1, 1),
        Parent = nameContainer,
    }) :: TextLabel
    tb:bind(nameLabel, "TextColor3", "text")

    -- 3. Right Cluster: [ExtraHeaderBtns | Settings Gear | 8px | ControlSlot]
    local rightCluster = instance.create("Frame", {
        Name = "RightCluster",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(0, innerMinH),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = topRow,
    }) :: Frame
    instance.list(rightCluster, {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 0),
    })

    local gearBtn: TextButton? = nil
    local gearIcon: GuiObject? = nil
    local settingsActive = false
    local repaintGear: ((boolean) -> ())? = nil

    if hasSettings then
        gearBtn = instance.create("TextButton", {
            Name = "SettingsBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(style.Layout.AccessoryHit, style.Layout.AccessoryHit),
            LayoutOrder = 12,
            ZIndex = 5,
            Parent = rightCluster,
        }) :: TextButton
        instance.corner(gearBtn :: TextButton, style.Radii.Accessory)

        gearIcon = icons.create("settings", {
            Name = "GearIcon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(style.Layout.AccessoryIcon, style.Layout.AccessoryIcon),
            ImageColor3 = tb:get("muted"),
            ZIndex = 6,
            Parent = gearBtn,
        })

        repaintGear = attachAccessoryFeedback(
            gearBtn :: TextButton,
            tb,
            function()
                return if settingsActive then tb:get("text") else tb:get("muted")
            end,
            function(col)
                if gearIcon then icons.setColor(gearIcon, col) end
            end,
            function() return settingsActive end,
            function() return window._animations end
        )
    end

    local controlGapFrame: Frame? = nil
    if hasSettings then
        controlGapFrame = instance.create("Frame", {
            Name = "ControlGap",
            Size = UDim2.fromOffset(style.Layout.AccessoryToControlGap, 1),
            BackgroundTransparency = 1,
            LayoutOrder = 19,
            Parent = rightCluster,
        }) :: Frame
    end

    local controlSlot = instance.create("Frame", {
        Name = "ControlSlot",
        Size = UDim2.fromOffset(0, innerMinH),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 20,
        Parent = if forceStacked then bottomRow else rightCluster,
    }) :: Frame

    if forceStacked then
        controlSlot.Size = UDim2.new(1, 0, 0, 0)
        controlSlot.AutomaticSize = Enum.AutomaticSize.Y
        bottomRow.Visible = true
        if controlGapFrame then
            controlGapFrame.Visible = false
        end
    end

    local currentlyStacked = forceStacked
    local extraHeaderOrder = 1
    local savedInlineSize: UDim2? = nil
    local savedInlineAuto: Enum.AutomaticSize? = nil
    local lastAvailW = -1
    local lastRightW = -1

    local function recalcLayout()
        if not row.Parent then return end
        local scale = math.max(0.5, window._scale or 1)
        local availW = if topRow.AbsoluteSize.X > 0 then (topRow.AbsoluteSize.X / scale) else 320
        local rightW = if rightCluster.AbsoluteSize.X > 0 then (rightCluster.AbsoluteSize.X / scale) else 0
        if availW == lastAvailW and rightW == lastRightW then
            return
        end
        lastAvailW = availW
        lastRightW = rightW

        if not forceStacked then
            local shouldStack = (not disableStack) and (availW < style.Layout.ResponsiveBreakpoint)
            if shouldStack ~= currentlyStacked then
                currentlyStacked = shouldStack
                if shouldStack then
                    if not adaptiveField then
                        savedInlineSize = controlSlot.Size
                        savedInlineAuto = controlSlot.AutomaticSize
                    end
                    bottomRow.Visible = true
                    controlSlot.Parent = bottomRow
                    controlSlot.Size = UDim2.new(1, 0, 0, innerMinH)
                    controlSlot.AutomaticSize = Enum.AutomaticSize.Y
                    if controlGapFrame then controlGapFrame.Visible = false end
                else
                    bottomRow.Visible = false
                    controlSlot.Parent = rightCluster
                    if adaptiveField then
                        controlSlot.AutomaticSize = Enum.AutomaticSize.None
                    else
                        controlSlot.AutomaticSize = savedInlineAuto or Enum.AutomaticSize.X
                        controlSlot.Size = savedInlineSize or UDim2.fromOffset(0, innerMinH)
                    end
                    if controlGapFrame then controlGapFrame.Visible = true end
                end
            end

            if not currentlyStacked and adaptiveField then
                local targetW = math.clamp(math.round(availW * fieldScale), fieldMinW, fieldMaxW)
                controlSlot.AutomaticSize = Enum.AutomaticSize.None
                controlSlot.Size = UDim2.fromOffset(targetW, innerMinH)
            elseif currentlyStacked and adaptiveField then
                controlSlot.AutomaticSize = Enum.AutomaticSize.None
                controlSlot.Size = UDim2.new(1, 0, 0, innerMinH)
            end
        end

        local effRightW = rightW
        if effRightW == 0 then
            if hasSettings then
                effRightW += style.Layout.AccessoryHit + (if not currentlyStacked then style.Layout.AccessoryToControlGap else 0)
            end
            if not currentlyStacked and controlSlot.Size.X.Offset > 0 then
                effRightW += controlSlot.Size.X.Offset
            end
        end
        local gapW = if effRightW > 0 then style.Layout.NameToControlGap else 0
        local activeFavW = if isFavVisible() then favColumnW else 0
        local nameW = math.max(0, math.floor(availW - activeFavW - effRightW - gapW))
        nameContainer.Position = UDim2.fromOffset(activeFavW, 0)
        nameContainer.Size = UDim2.new(0, nameW, 1, 0)
        syncRowHeight()
    end

    local function syncFavVisibility(animated: boolean)
        if not showFav or not favBtn then return end
        local visible = isFavVisible()
        local fb = favBtn :: TextButton
        fb.Visible = true
        fb.Active = visible
        pcall(function() (fb :: any).Interactable = visible end)
        local activeFavW = favColumnW
        local scale = math.max(0.5, window._scale or 1)
        local availW = if topRow.AbsoluteSize.X > 0 then (topRow.AbsoluteSize.X / scale) else 320
        local rightW = if rightCluster.AbsoluteSize.X > 0 then (rightCluster.AbsoluteSize.X / scale) else 0
        local effRightW = rightW
        if effRightW == 0 then
            if hasSettings then
                effRightW += style.Layout.AccessoryHit + (if not currentlyStacked then style.Layout.AccessoryToControlGap else 0)
            end
            if not currentlyStacked and controlSlot.Size.X.Offset > 0 then
                effRightW += controlSlot.Size.X.Offset
            end
        end
        local gapW = if effRightW > 0 then style.Layout.NameToControlGap else 0
        local nameW = math.max(0, math.floor(availW - activeFavW - effRightW - gapW))
        if animated and window._animations then
            runtime.tween(nameContainer, tweenInfo, {
                Position = UDim2.fromOffset(activeFavW, 0),
                Size = UDim2.new(0, nameW, 1, 0),
            }, true)
        else
            nameContainer.Position = UDim2.fromOffset(activeFavW, 0)
            nameContainer.Size = UDim2.new(0, nameW, 1, 0)
        end
        if favStarOutline then
            pcall(function() (favStarOutline :: any).ImageTransparency = if visible then 0 else 1 end)
        end
        if favStarFilled then
            favStarFilled.TextTransparency = if visible then 0 else 1
        end
    end

    if showFav then
        instance.own(row, row.MouseEnter:Connect(function()
            if not instance.isInteractive(row) then return end
            rowHovered = true
            syncFavVisibility(true)
        end))
        instance.own(row, row.MouseLeave:Connect(function()
            rowHovered = false
            syncFavVisibility(true)
        end))

        -- Mobile / touch support: tap or long-press on row reveals the favorite star for 3.5s
        local function revealForTouch(durationSec: number)
            touchRevealed = true
            touchHideToken += 1
            local myTok = touchHideToken
            syncFavVisibility(true)
            task.delay(durationSec, function()
                if touchHideToken == myTok and row.Parent then
                    touchRevealed = false
                    syncFavVisibility(true)
                end
            end)
        end

        instance.own(row, row.InputBegan:Connect(function(inp: InputObject)
            if inp.UserInputType ~= Enum.UserInputType.Touch and inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            if not instance.isInteractive(row) then return end
            accessoryRevealed = true
            if window._activeAccessoryHide and window._activeAccessoryRow ~= row then
                pcall(window._activeAccessoryHide)
            end
            window._activeAccessoryRow = row
            window._activeAccessoryHide = function()
                accessoryRevealed = false
                syncFavVisibility(true)
                for _, entry in ipairs(extraHeaderButtons) do
                    if entry.hiddenByDefault then
                        entry.button.Active = false
                        pcall(function() (entry.button :: any).Interactable = false end)
                        if entry.icon then
                            pcall(function() (entry.icon :: any).ImageTransparency = 1 end)
                            pcall(function() (entry.icon :: any).TextTransparency = 1 end)
                        end
                    end
                end
            end
            syncFavVisibility(true)
            for _, entry in ipairs(extraHeaderButtons) do
                if entry.hiddenByDefault then
                    entry.button.Active = true
                    pcall(function() (entry.button :: any).Interactable = true end)
                    if entry.icon then
                        pcall(function() (entry.icon :: any).ImageTransparency = 0 end)
                        pcall(function() (entry.icon :: any).TextTransparency = 0 end)
                    end
                end
            end
            if inp.UserInputType ~= Enum.UserInputType.Touch then return end
            local startPos = Vector2.new(inp.Position.X, inp.Position.Y)
            local released = false
            local moved = false
            local endConn: RBXScriptConnection? = nil
            local chgConn: RBXScriptConnection? = nil
            local uis = runtime.UserInputService

            local function cleanupTouch()
                if endConn then pcall(function() (endConn :: RBXScriptConnection):Disconnect() end); endConn = nil end
                if chgConn then pcall(function() (chgConn :: RBXScriptConnection):Disconnect() end); chgConn = nil end
            end

            if uis then
                chgConn = uis.InputChanged:Connect(function(c)
                    if c == inp then
                        if (Vector2.new(c.Position.X, c.Position.Y) - startPos).Magnitude > 12 then
                            moved = true
                            cleanupTouch()
                        end
                    end
                end)
                endConn = uis.InputEnded:Connect(function(e)
                    if e == inp then
                        released = true
                        cleanupTouch()
                        if not moved then
                            revealForTouch(3.5)
                        end
                    end
                end)
            else
                revealForTouch(3.5)
            end

            task.delay(0.45, function()
                if not released and not moved and row.Parent then
                    cleanupTouch()
                    revealForTouch(4.5)
                end
            end)
        end))
    end

    instance.own(row, topRow:GetPropertyChangedSignal("AbsoluteSize"):Connect(recalcLayout))
    instance.own(row, rightCluster:GetPropertyChangedSignal("AbsoluteSize"):Connect(recalcLayout))
    instance.own(row, tb:onChange(function()
        if repaintFav then repaintFav(false) end
        if repaintGear then repaintGear(false) end
    end))

    local function setFavorited(state: boolean)
        isFavorited = (state == true)
        if favStarOutline then favStarOutline.Visible = not isFavorited end
        if favStarFilled then favStarFilled.Visible = isFavorited end
        syncFavVisibility(true)
        if repaintFav then repaintFav(true) end
    end

    local function setSettingsActive(state: boolean)
        settingsActive = (state == true)
        if repaintGear then repaintGear(true) end
    end

    local function setStatusActive(state: boolean)
        statusActive = (state == true)
        if statusDot then
            statusDot.BackgroundColor3 = tb:get("statusActive")
            local leftOff = if statusActive then 12 else 0
            runtime.tween(nameLabel, tweenInfo, {
                Position = UDim2.fromOffset(leftOff, 0),
                Size = UDim2.new(1, -leftOff, 1, 0),
            }, window._animations)
            runtime.tween(statusDot, tweenInfo, {
                BackgroundTransparency = if statusActive then 0 else 1,
            }, window._animations)
        end
    end

    local function addStatusDot(): Frame
        if statusDot then return statusDot end
        statusDot = instance.create("Frame", {
            Name = "ActiveStatusDot",
            Size = UDim2.fromOffset(6, 6),
            Position = UDim2.new(0, 0, 0.5, -3),
            BackgroundColor3 = tb:get("statusActive"),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = nameContainer,
        }) :: Frame
        instance.corner(statusDot :: Frame, 3)
        return statusDot :: Frame
    end

    local function addHeaderButton(iconName: string, btnName: string, onClick: () -> ()): TextButton
        extraHeaderOrder += 1
        local b = instance.create("TextButton", {
            Name = btnName,
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(20, 20),
            LayoutOrder = extraHeaderOrder,
            ZIndex = 5,
            Parent = rightCluster,
        }) :: TextButton
        instance.corner(b, style.Radii.Accessory)
        local ic = icons.create(iconName, {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(11, 11),
            ImageColor3 = tb:get("muted"),
            Parent = b,
        })
        if ic then tb:bind(ic, "ImageColor3", "muted") end
        instance.attachHover(b, tb, "transparent", "hover", nil, runtime, function() return window._animations end)
        b.MouseButton1Click:Connect(onClick)
        local hiddenByDefault = string.find(btnName, "Desc", 1, true) ~= nil
        table.insert(extraHeaderButtons, { button = b, icon = ic, hiddenByDefault = hiddenByDefault })
        if hiddenByDefault then
            b.Active = false
            pcall(function() (b :: any).Interactable = false end)
            if ic then
                pcall(function() (ic :: any).ImageTransparency = 1 end)
                pcall(function() (ic :: any).TextTransparency = 1 end)
            end
        end
        return b
    end

    recalcLayout()

    return {
        row = row,
        topRow = topRow,
        bottomRow = bottomRow,
        nameLabel = nameLabel,
        controlSlot = controlSlot,
        favBtn = favBtn,
        gearBtn = gearBtn,
        setFavorited = setFavorited,
        setSettingsActive = setSettingsActive,
        setAccessoryVisibility = function(visible: boolean)
            accessoryRevealed = visible == true
            syncFavVisibility(true)
            for _, entry in ipairs(extraHeaderButtons) do
                if entry.hiddenByDefault then
                    entry.button.Active = accessoryRevealed
                    pcall(function() (entry.button :: any).Interactable = accessoryRevealed end)
                    if entry.icon then
                        pcall(function() (entry.icon :: any).ImageTransparency = if accessoryRevealed then 0 else 1 end)
                        pcall(function() (entry.icon :: any).TextTransparency = if accessoryRevealed then 0 else 1 end)
                    end
                end
            end
        end,
        setStatusActive = setStatusActive,
        addStatusDot = addStatusDot,
        addHeaderButton = addHeaderButton,
        recalcLayout = recalcLayout,
        isStacked = function() return currentlyStacked end,
    }
end

return componentRow
