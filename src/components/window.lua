--!strict
-- src/components/window.lua
-- Scaled responsive UI Framework V19 Window (PC/Mobile auto-scale, Logo/Keybind/TextSize, 1,835 Lucide + rbxassetid icons)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local themeBinder = require(utility.themeBinder)
local registry = require(utility.registry)
local drag = require(utility.drag)
local icons = require(utility.icons)
local Signal = require(utility.signal)
local style = require(utility.style)
local positionEngine = require(utility.positionEngine)
local lifecycle = require(utility.lifecycle)
local configManager = require(utility.configManager)

local themes = require(script.Parent.Parent.themes)
local notification = require(script.Parent.notification)
local popover = require(script.Parent.popover)
local tooltip = require(script.Parent.tooltip)
local tab = require(script.Parent.tab)

local window = {}
window.__index = window

local SIDEBAR_EXPANDED = style.Layout.SidebarExpanded
local SIDEBAR_COLLAPSED = style.Layout.SidebarCollapsed
local TOPBAR_HEIGHT = style.Layout.TopbarHeight
local RIGHT_CONTROLS_W = style.Layout.RightControlsWidth

local function getViewportSize(): Vector2
    return runtime.getViewportSize()
end

local function computeAutoScale(baseW: number, baseH: number): number
    local vp = getViewportSize()
    if vp.X < baseW + 48 or vp.Y < baseH + 72 then
        local fitX = (vp.X - 28) / math.max(1, baseW)
        local fitY = (vp.Y - 56) / math.max(1, baseH)
        return math.clamp(math.min(fitX, fitY), 0.52, 0.96)
    elseif vp.X >= 2200 and vp.Y >= 1200 then
        return 1.12
    end
    return 1.0
end

function window.new(framework: any, props: { [string]: any }?)
    props = props or {}
    local winTitle = tostring(props.Title or props.title or props.Name or props.name or "UI Framework V19")
    local initialTheme = props.Theme or props.theme or "Original"
    local initialSize: UDim2 = props.Size or props.size or UDim2.fromOffset(980, 640)
    local toggleKey = props.ToggleKey or props.toggleKey or props.Keybind or props.keybind
    local logoInput = props.Logo or props.logo or props.Icon or props.icon or "layout-grid"
    local isCustomLogo = icons.isCustomAsset(logoInput)
    local explicitScale = props.Scale or props.scale
    local textSize = math.clamp(tonumber(props.TextSize or props.textSize) or 14, 11, 20)

    local initScope = lifecycle.new()
    local screenGui: ScreenGui? = nil
    local buildOk, builtOrErr = xpcall(function()
    local baseW = math.max(380, if typeof(initialSize) == "table" and initialSize.X then initialSize.X.Offset else 980)
    local baseH = math.max(280, if typeof(initialSize) == "table" and initialSize.Y then initialSize.Y.Offset else 640)
    local autoScale = typeof(explicitScale) ~= "number"
    local startScale = if autoScale then computeAutoScale(baseW, baseH) else math.clamp(explicitScale, 0.5, 1.5)

    local vp = getViewportSize()
    local startX = math.max(16, math.round(((vp.X / startScale) - baseW) * 0.5))
    local startY = math.max(28, math.round(((vp.Y / startScale) - baseH) * 0.5))

    local guiParent = runtime.getGuiParent(props.Parent or props.parent)
    local displayOrder = 10 + (if framework and typeof(framework._windows) == "table" then #framework._windows * 2 else 0)
    screenGui = instance.create("ScreenGui", {
        Name = "SubUI_" .. winTitle:gsub("%s+", ""),
        ResetOnSpawn = false,
        DisplayOrder = displayOrder,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = guiParent,
    }) :: ScreenGui

    local tb = themeBinder.new()
    local reg = registry.new()
    local layoutSignal = Signal.new()

    local main = instance.create("Frame", {
        Name = "WindowFrame",
        Size = UDim2.fromOffset(baseW, baseH),
        Position = UDim2.fromOffset(startX, startY),
        BackgroundColor3 = Color3.fromRGB(16, 16, 16),
        BackgroundTransparency = style.Alpha.Window,
        BorderSizePixel = 0,
        ClipsDescendants = false,
        ZIndex = 2,
        Parent = screenGui,
    })
    instance.corner(main, style.Radii.Window)
    local mainStroke = instance.stroke(main, Color3.fromRGB(53, 53, 53), 1, style.Alpha.Border)
    tb:bind(main, "BackgroundColor3", "main")
    tb:bind(mainStroke, "Color", "border")

    local uiScale = instance.create("UIScale", {
        Name = "WindowScale",
        Scale = startScale,
        Parent = main,
    }) :: UIScale

    local top = instance.create("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, TOPBAR_HEIGHT),
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BackgroundTransparency = style.Alpha.Topbar,
        BorderSizePixel = 0,
        ZIndex = 10,
        Parent = main,
    })
    instance.corner(top, style.Radii.Window)
    tb:bind(top, "BackgroundColor3", "sidebar")

    local topBottomMask = instance.create("Frame", {
        Name = "TopBottomSquare",
        Size = UDim2.new(1, 0, 0, 10),
        Position = UDim2.new(0, 0, 1, -10),
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BackgroundTransparency = style.Alpha.Topbar,
        BorderSizePixel = 0,
        ZIndex = 10,
        Parent = top,
    })
    tb:bind(topBottomMask, "BackgroundColor3", "sidebar")

    local topHairline = instance.create("Frame", {
        Name = "TopDivider",
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = Color3.fromRGB(53, 53, 53),
        BackgroundTransparency = style.Alpha.Divider,
        BorderSizePixel = 0,
        ZIndex = 12,
        Parent = top,
    })
    tb:bind(topHairline, "BackgroundColor3", "border")

    local brand = instance.create("Frame", {
        Name = "Brand",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(SIDEBAR_EXPANDED, TOPBAR_HEIGHT),
        ZIndex = 11,
        Parent = top,
    })

    local brandRightLine = instance.create("Frame", {
        Name = "BrandDivider",
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BackgroundColor3 = Color3.fromRGB(53, 53, 53),
        BackgroundTransparency = style.Alpha.Divider,
        BorderSizePixel = 0,
        ZIndex = 12,
        Parent = brand,
    })
    tb:bind(brandRightLine, "BackgroundColor3", "border")

    local brandInner = instance.create("Frame", {
        Name = "Inner",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 12,
        Parent = brand,
    })
    local brandPad = instance.padding(brandInner, 0, 12, 0, 14)

    local logoPx = if isCustomLogo then 20 else 18
    local brandIcon = icons.create(logoInput, {
        Name = "BrandIcon",
        Size = UDim2.fromOffset(logoPx, logoPx),
        Position = UDim2.new(0, 0, 0.5, -math.floor(logoPx / 2)),
        ZIndex = 12,
        Parent = brandInner,
    })
    if brandIcon and not isCustomLogo then
        tb:bind(brandIcon, "ImageColor3", "accent")
    end

    local brandLabel = instance.create("TextLabel", {
        Name = "BrandTitle",
        Text = winTitle,
        Font = Enum.Font.GothamBold,
        TextSize = math.max(14, textSize),
        TextColor3 = Color3.fromRGB(232, 232, 232),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if brandIcon then (logoPx + 10) else 0, 0),
        Size = UDim2.new(1, if brandIcon then -(logoPx + 10) else 0, 1, 0),
        ZIndex = 12,
        Parent = brandInner,
    })
    tb:bind(brandLabel, "TextColor3", "text")

    local function makeTopIconBtn(name: string, iconName: string, pos: UDim2): (TextButton, ImageLabel?)
        local btn = instance.create("TextButton", {
            Name = name,
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = Color3.fromRGB(42, 42, 42),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(30, 30),
            Position = pos,
            ZIndex = 12,
            Parent = top,
        }) :: TextButton
        instance.corner(btn, style.Radii.Control)

        local ic = icons.create(iconName, {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            ZIndex = 13,
            Parent = btn,
        })
        if ic then
            tb:bind(ic, "ImageColor3", "muted")
        end
        return btn, ic
    end

    local collapseBtn, collapseIcon = makeTopIconBtn("CollapseBtn", "chevrons-left", UDim2.new(0, SIDEBAR_EXPANDED + 8, 0.5, -15))

    local searchWrap = instance.create("Frame", {
        Name = "SearchWrap",
        Position = UDim2.new(0, SIDEBAR_EXPANDED + 44, 0, 8),
        Size = UDim2.new(1, -(SIDEBAR_EXPANDED + 44 + RIGHT_CONTROLS_W), 0, 30),
        BackgroundColor3 = Color3.fromRGB(38, 38, 38),
        BackgroundTransparency = style.Alpha.Input,
        BorderSizePixel = 0,
        ZIndex = 12,
        Parent = top,
    })
    instance.corner(searchWrap, style.Radii.Input)
    local searchStroke = instance.stroke(searchWrap, Color3.fromRGB(53, 53, 53), 1, 0.25)
    tb:bind(searchWrap, "BackgroundColor3", "input")
    tb:bind(searchStroke, "Color", "border")

    local searchIcon = icons.create("search", {
        Name = "SearchIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 10, 0.5, -7),
        ZIndex = 13,
        Parent = searchWrap,
    })
    if searchIcon then
        tb:bind(searchIcon, "ImageColor3", "muted")
    end

    local searchClearBtn = instance.create("TextButton", {
        Name = "ClearSearch",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.new(1, -26, 0.5, -11),
        Visible = false,
        ZIndex = 14,
        Parent = searchWrap,
    }) :: TextButton
    instance.corner(searchClearBtn, 4)
    local clearIcon = icons.create("x", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(13, 13),
        ZIndex = 15,
        Parent = searchClearBtn,
    })
    if clearIcon then
        tb:bind(clearIcon, "ImageColor3", "muted")
    end

    local searchBox = instance.create("TextBox", {
        Name = "SearchInput",
        Text = "",
        PlaceholderText = "Search features...",
        Font = Enum.Font.Gotham,
        TextSize = textSize - 1,
        TextColor3 = Color3.fromRGB(232, 232, 232),
        PlaceholderColor3 = Color3.fromRGB(160, 160, 160),
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(31, 0),
        Size = UDim2.new(1, -58, 1, 0),
        ZIndex = 13,
        Parent = searchWrap,
    }) :: TextBox
    tb:bind(searchBox, "TextColor3", "text")
    tb:bind(searchBox, "PlaceholderColor3", "muted")

    local searchPop = instance.create("ScrollingFrame", {
        Name = "SearchPopup",
        Position = UDim2.fromOffset(SIDEBAR_EXPANDED + 44, TOPBAR_HEIGHT + 4),
        Size = UDim2.fromOffset(380, 0),
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        ZIndex = 70,
        Parent = main,
    })
    instance.corner(searchPop, 15)
    instance.padding(searchPop, 8, 8, 8, 8)
    instance.list(searchPop, { Padding = UDim.new(0, 2) })
    tb:bind(searchPop, "BackgroundColor3", "pop")
    tb:bind(searchPop, "ScrollBarImageColor3", "muted")

    local updateBtn = makeTopIconBtn("UpdateBtn", "upload", UDim2.new(1, -142, 0.5, -15))
    local updateDot = instance.create("Frame", {
        Name = "Dot",
        Size = UDim2.fromOffset(5, 5),
        Position = UDim2.new(1, -8, 0, 4),
        BackgroundColor3 = Color3.fromRGB(208, 208, 208),
        BorderSizePixel = 0,
        ZIndex = 14,
        Parent = updateBtn,
    })
    instance.corner(updateDot, 3)
    tb:bind(updateDot, "BackgroundColor3", "accent")

    local settingsBtn = makeTopIconBtn("SettingsBtn", "settings", UDim2.new(1, -106, 0.5, -15))
    local minBtn = makeTopIconBtn("MinimizeBtn", "minus", UDim2.new(1, -70, 0.5, -15))
    local hideBtn = makeTopIconBtn("HideButton", "x", UDim2.new(1, -34, 0.5, -15))

    local body = instance.create("Frame", {
        Name = "Body",
        Size = UDim2.new(1, 0, 1, -TOPBAR_HEIGHT),
        Position = UDim2.fromOffset(0, TOPBAR_HEIGHT),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = main,
    })

    local sidebar = instance.create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, SIDEBAR_EXPANDED, 1, 0),
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BackgroundTransparency = style.Alpha.Sidebar,
        BorderSizePixel = 0,
        Parent = body,
    })
    instance.padding(sidebar, 10, 8, 8, 8)
    tb:bind(sidebar, "BackgroundColor3", "sidebar")

    local sidebarRightLine = instance.create("Frame", {
        Name = "SidebarDivider",
        Size = UDim2.new(0, 1, 1, 18),
        Position = UDim2.new(1, 8, 0, -10),
        BackgroundColor3 = Color3.fromRGB(53, 53, 53),
        BackgroundTransparency = style.Alpha.Divider,
        BorderSizePixel = 0,
        Parent = sidebar,
    })
    tb:bind(sidebarRightLine, "BackgroundColor3", "border")

    local nav = instance.create("ScrollingFrame", {
        Name = "Navigation",
        Size = UDim2.new(1, 0, 1, -50),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = sidebar,
    })
    tb:bind(nav, "ScrollBarImageColor3", "muted")
    instance.list(nav, { Padding = UDim.new(0, 3) })

    local favBtn = instance.create("TextButton", {
        Name = "Favorites_NavButton",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = Color3.fromRGB(48, 48, 48),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        LayoutOrder = 0,
        Parent = nav,
    })
    instance.corner(favBtn, style.Radii.SidebarItem)
    local favPad = instance.padding(favBtn, 0, 10, 0, 11)

    local favActiveBar = instance.create("Frame", {
        Name = "ActiveIndicator",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, -9, 0.5, 0),
        Size = UDim2.fromOffset(style.Layout.ActiveIndicatorWidth, 8),
        BackgroundColor3 = tb:get("accent"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = favBtn,
    })
    instance.corner(favActiveBar, 2)

    local favIcon = icons.create("star", {
        Name = "FavIcon",
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 2, 0.5, -8),
        ImageColor3 = Color3.fromRGB(160, 160, 160),
        Parent = favBtn,
    })

    local favLabel = instance.create("TextLabel", {
        Name = "FavLabel",
        Text = "Favorites",
        Font = Enum.Font.GothamMedium,
        TextSize = textSize,
        TextColor3 = Color3.fromRGB(160, 160, 160),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(29, 0),
        Size = UDim2.new(1, -29, 1, 0),
        Parent = favBtn,
    })

    local localPlayer = runtime.getLocalPlayer()
    local profileName = if localPlayer then (localPlayer.DisplayName or localPlayer.Name) else "[Guest]"
    local profileId = if localPlayer then tostring(localPlayer.UserId) else "0"

    local profile = instance.create("Frame", {
        Name = "ProfileFooter",
        Size = UDim2.new(1, 0, 0, style.Layout.ProfileHeight),
        Position = UDim2.new(0, 0, 1, -style.Layout.ProfileHeight),
        BackgroundTransparency = 1,
        Parent = sidebar,
    })
    instance.padding(profile, 8, 4, 2, 4)

    local profileHairline = instance.create("Frame", {
        Name = "ProfileDivider",
        Size = UDim2.new(1, 8, 0, 1),
        Position = UDim2.fromOffset(-4, -8),
        BackgroundColor3 = Color3.fromRGB(53, 53, 53),
        BackgroundTransparency = style.Alpha.Divider,
        BorderSizePixel = 0,
        Parent = profile,
    })
    tb:bind(profileHairline, "BackgroundColor3", "border")

    local avatar = instance.create("Frame", {
        Name = "Avatar",
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.new(0, 0, 0.5, -14),
        BackgroundColor3 = Color3.fromRGB(38, 38, 38),
        BorderSizePixel = 0,
        Parent = profile,
    })
    instance.corner(avatar, 14)
    local avStroke = instance.stroke(avatar, Color3.fromRGB(53, 53, 53), 1, style.Alpha.Border)
    tb:bind(avatar, "BackgroundColor3", "input")
    tb:bind(avStroke, "Color", "border")

    local avatarIcon = icons.create("user", {
        Name = "AvatarIcon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        Parent = avatar,
    })
    if avatarIcon then
        tb:bind(avatarIcon, "ImageColor3", "text")
    end

    local identityHolder = instance.create("Frame", {
        Name = "Identity",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(36, 0),
        Size = UDim2.new(1, -36, 1, 0),
        Parent = profile,
    })

    local nameLine = instance.create("TextLabel", {
        Text = profileName,
        Font = Enum.Font.GothamBold,
        TextSize = math.max(12, textSize - 2),
        TextColor3 = Color3.fromRGB(232, 232, 232),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 2),
        Size = UDim2.new(1, 0, 0, 16),
        Parent = identityHolder,
    })
    tb:bind(nameLine, "TextColor3", "text")

    local idLine = instance.create("TextLabel", {
        Text = (props.Plan or props.plan or "Active") .. "  •  ID " .. profileId,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = Color3.fromRGB(160, 160, 160),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 18),
        Size = UDim2.new(1, 0, 0, 13),
        Parent = identityHolder,
    })
    tb:bind(idLine, "TextColor3", "muted")

    local contentArea = instance.create("Frame", {
        Name = "ContentArea",
        Size = UDim2.new(1, -SIDEBAR_EXPANDED, 1, 0),
        Position = UDim2.fromOffset(SIDEBAR_EXPANDED, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = body,
    })

    local favPage = instance.create("ScrollingFrame", {
        Name = "Favorites_Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        Parent = contentArea,
    })
    tb:bind(favPage, "ScrollBarImageColor3", "muted")
    instance.padding(favPage, style.Layout.PagePadding, style.Layout.PagePadding, style.Layout.PagePadding, style.Layout.PagePadding)
    instance.list(favPage, { Padding = UDim.new(0, 12) })

    local resizeGrip = instance.create("TextButton", {
        Name = "ResizeGrip",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.new(1, -22, 1, -22),
        ZIndex = 20,
        Parent = main,
    })
    local gripH = instance.create("Frame", {
        Size = UDim2.fromOffset(10, 2),
        Position = UDim2.new(1, -15, 1, -6),
        BackgroundColor3 = Color3.fromRGB(160, 160, 160),
        BorderSizePixel = 0,
        ZIndex = 21,
        Parent = resizeGrip,
    })
    local gripV = instance.create("Frame", {
        Size = UDim2.fromOffset(2, 10),
        Position = UDim2.new(1, -6, 1, -15),
        BackgroundColor3 = Color3.fromRGB(160, 160, 160),
        BorderSizePixel = 0,
        ZIndex = 21,
        Parent = resizeGrip,
    })
    tb:bind(gripH, "BackgroundColor3", "muted")
    tb:bind(gripV, "BackgroundColor3", "muted")

    local reopen = instance.create("TextButton", {
        Name = "ReopenPill",
        Text = "",
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BackgroundTransparency = style.Alpha.Overlay,
        Size = UDim2.fromOffset(172, 36),
        Position = UDim2.new(0.5, 0, 0, 18),
        Visible = false,
        ZIndex = 90,
        Parent = screenGui,
    }) :: TextButton
    instance.corner(reopen, 18)
    local reopenStroke = instance.stroke(reopen, Color3.fromRGB(53, 53, 53), 1, style.Alpha.OverlayBorder)
    instance.shadow(reopen, 22, style.Alpha.Shadow, screenGui)
    tb:bind(reopen, "BackgroundColor3", "pop")
    tb:bind(reopenStroke, "Color", "border")

    local reopenScale = instance.create("UIScale", {
        Name = "ReopenScale",
        Scale = 1,
        Parent = reopen,
    }) :: UIScale

    local reopenLead = icons.create(logoInput, {
        Name = "LeadIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 13, 0.5, -7),
        ZIndex = 91,
        Parent = reopen,
    })
    if reopenLead and not isCustomLogo then tb:bind(reopenLead, "ImageColor3", "accent") end

    local reopenLabel = instance.create("TextLabel", {
        Name = "Title",
        Text = winTitle,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(232, 232, 232),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(34, 0),
        Size = UDim2.new(1, -64, 1, 0),
        ZIndex = 91,
        Parent = reopen,
    })
    tb:bind(reopenLabel, "TextColor3", "text")

    local reopenMax = icons.create("maximize-2", {
        Name = "RestoreIcon",
        Size = UDim2.fromOffset(13, 13),
        Position = UDim2.new(1, -24, 0.5, -6),
        ZIndex = 91,
        Parent = reopen,
    })
    if reopenMax then tb:bind(reopenMax, "ImageColor3", "muted") end

    local overlayRoot = instance.create("Frame", {
        Name = "OverlayRoot",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 60,
        Parent = screenGui,
    })
    local overlayScale = instance.create("UIScale", {
        Name = "OverlayScale",
        Scale = startScale,
        Parent = overlayRoot,
    }) :: UIScale
    uiScale:GetPropertyChangedSignal("Scale"):Connect(function()
        overlayScale.Scale = uiScale.Scale
        overlayRoot.Size = UDim2.fromScale(1 / uiScale.Scale, 1 / uiScale.Scale)
    end)
    overlayRoot.Size = UDim2.fromScale(1 / startScale, 1 / startScale)
    searchPop.Parent = overlayRoot
    instance.shadow(searchPop, 24, 0.48, overlayRoot)
    -- Keep the search field in the overlay layer so the modal catcher can
    -- isolate the window while the query field remains editable.
    local searchLayoutAnchor = instance.create("Frame", {
        Name = "SearchLayoutAnchor",
        Position = searchWrap.Position,
        Size = searchWrap.Size,
        BackgroundTransparency = 1,
        Parent = searchWrap.Parent,
    }) :: Frame
    searchWrap.Parent = overlayRoot
    local function syncSearchField()
        local scale = uiScale.Scale
        local offset = searchLayoutAnchor.AbsolutePosition - overlayRoot.AbsolutePosition
        searchWrap.Position = UDim2.fromOffset(offset.X / scale, offset.Y / scale)
        searchWrap.Size = UDim2.fromOffset(searchLayoutAnchor.AbsoluteSize.X / scale, searchLayoutAnchor.AbsoluteSize.Y / scale)
        searchWrap.Visible = main.Visible
    end
    instance.watch(searchWrap, searchLayoutAnchor:GetPropertyChangedSignal("AbsolutePosition"), syncSearchField)
    instance.watch(searchWrap, searchLayoutAnchor:GetPropertyChangedSignal("AbsoluteSize"), syncSearchField)
    instance.watch(searchWrap, main:GetPropertyChangedSignal("Visible"), syncSearchField)
    syncSearchField()

    local self = setmetatable({
        _framework = framework,
        _scope = initScope,
        _destroyed = false,
        _capturingKey = false,
        _gui = screenGui,
        _mainFrame = main,
        _uiScale = uiScale,
        _baseW = baseW,
        _baseH = baseH,
        _autoScale = autoScale,
        _scale = startScale,
        _textSize = textSize,
        _reopenBtn = reopen,
        _reopenScale = reopenScale,
        _overlayRoot = overlayRoot,
        _brand = brand,
        _brandPad = brandPad,
        _brandIcon = brandIcon,
        _logoPx = logoPx,
        _brandLabel = brandLabel,
        _collapseBtn = collapseBtn,
        _collapseIcon = collapseIcon,
        _searchWrap = searchWrap,
        _searchLayoutAnchor = searchLayoutAnchor,
        _searchIcon = searchIcon,
        _searchBox = searchBox,
        _searchClearBtn = searchClearBtn,
        _searchPop = searchPop,
        _sidebar = sidebar,
        _sidebarNav = nav,
        _favBtn = favBtn,
        _favActiveBar = favActiveBar,
        _favPad = favPad,
        _favIcon = favIcon,
        _favLabel = favLabel,
        _favPage = favPage,
        _favActive = false,
        _identityHolder = identityHolder,
        _contentArea = contentArea,
        _themeBinder = tb,
        _registry = reg,
        _layoutSignal = layoutSignal,
        _tabs = {},
        _categories = {},
        _connections = {} :: { RBXScriptConnection },
        _controlEntries = {} :: { any },
        _entriesByFlag = {} :: { [string]: any },
        _recentSearches = {} :: { any },
        _pins = {} :: { [string]: boolean },
        _profiles = {} :: { [string]: any },
        _profile = "Default",
        _keybinds = {} :: { any },
        _pendingSelectedTab = nil :: string?,
        _pendingCategories = {} :: { [string]: boolean },
        _themeName = initialTheme,
        _density = "Standard",
        _collapsed = false,
        _touch = false,
        _animations = true,
        _navOrderCounter = 1,
    }, window)

    for _, btn in ipairs({ collapseBtn, updateBtn, settingsBtn, minBtn, hideBtn }) do
        instance.attachHover(btn, tb, "transparent", "hover", nil, runtime, function()
            return self._animations
        end)
    end
    instance.attachHover(reopen, tb, "pop", "hover", nil, runtime, function()
        return self._animations
    end)

    local popMgr = popover.new(self)
    local tipMgr = tooltip.new(self)
    local notifStack = notification.new(screenGui, tb, function()
        return self._animations
    end)
    self._popover = popMgr
    self._tooltip = tipMgr
    self._notification = notifStack

    local ws = runtime.Workspace
    self._vpConn = nil
    self._camConn = nil
    local function onViewportChanged()
        if self._destroyed then return end
        if self._autoScale then
            self._scale = computeAutoScale(self._baseW, self._baseH)
            self._uiScale.Scale = self._scale
        end
        drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280))
        self._popover:Reflow()
    end
    local function bindCamera(cam: Camera?)
        if self._vpConn then self._vpConn:Disconnect(); self._vpConn = nil end
        if cam then
            self._vpConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(onViewportChanged)
        end
    end
    if ws then
        bindCamera(ws.CurrentCamera)
        self._camConn = ws:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
            bindCamera(ws.CurrentCamera)
            onViewportChanged()
        end)
    end

    if vp.X < 740 then
        self:SetCollapsed(true)
    end

    self._cleanupDrag = drag.makeDraggable(brand, main, {
        scaleFn = function() return self._scale end,
        canStart = function() return instance.isInteractive(brand) and popMgr:CanInteract(brand) end,
        onEnd = function()
            if self._configManager then self._configManager:MarkDirty() end
        end,
    })
    self._cleanupResize = drag.makeResizable(resizeGrip, main, Vector2.new(380, 280), {
        scaleFn = function() return self._scale end,
        canStart = function() return instance.isInteractive(resizeGrip) and popMgr:CanInteract(resizeGrip) end,
        onResize = function()
            for _, t in ipairs(self._tabs) do
                if t._selected then t:Reflow() end
            end
            self._popover:Reflow()
        end,
        onEnd = function()
            self._baseW = math.max(380, main.Size.X.Offset)
            self._baseH = math.max(280, main.Size.Y.Offset)
            if self._configManager then self._configManager:MarkDirty() end
        end,
    })

    collapseBtn.MouseButton1Click:Connect(function() self:SetCollapsed(not self._collapsed) end)
    settingsBtn.MouseButton1Click:Connect(function()
        searchPop.Visible = false
        searchWrap.ZIndex = 12
        searchIcon.ZIndex = 13
        searchBox.ZIndex = 13
        searchClearBtn.ZIndex = 14
        popMgr:SetExternalDimming(nil)
        popMgr:OpenSettings(settingsBtn)
    end)
    updateBtn.MouseButton1Click:Connect(function()
        searchPop.Visible = false
        searchWrap.ZIndex = 12
        searchIcon.ZIndex = 13
        searchBox.ZIndex = 13
        searchClearBtn.ZIndex = 14
        popMgr:SetExternalDimming(nil)
        popMgr:OpenUpdates(updateBtn, tostring(framework.Version or "18.0"), function()
            updateDot.Visible = false
        end)
    end)

    minBtn.MouseButton1Click:Connect(function() self:SetVisible(false) end)
    hideBtn.MouseButton1Click:Connect(function() self:SetVisible(false) end)
    reopen.MouseButton1Click:Connect(function() self:SetVisible(true) end)

    local favHovered = false
    local function paintFav(animated: boolean)
        local isSel = self._favActive
        local bg = if isSel then tb:get("selected") elseif favHovered then tb:get("hover") else tb:get("panel")
        local tr = if isSel then 0.2 elseif favHovered then 0.45 else 1
        local fg = if isSel then tb:get("text") else tb:get("muted")
        favLabel.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
        favActiveBar.BackgroundColor3 = tb:get("accent")

        local anim = animated and self._animations
        local info = TweenInfo.new(style.Timing.Hover, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(favBtn, info, { BackgroundColor3 = bg, BackgroundTransparency = tr }, anim)
        runtime.tween(favLabel, info, { TextColor3 = fg }, anim)
        if favIcon then runtime.tween(favIcon, info, { ImageColor3 = fg }, anim) end
        runtime.tween(favActiveBar, TweenInfo.new(style.Timing.Toggle, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = if isSel then 0 else 1,
            Size = UDim2.fromOffset(style.Layout.ActiveIndicatorWidth, if isSel then 16 else 8),
        }, anim)
    end
    self._paintFav = paintFav

    favBtn.MouseEnter:Connect(function() favHovered = true; paintFav(true) end)
    favBtn.MouseLeave:Connect(function() favHovered = false; paintFav(true) end)
    tb:onChange(function() paintFav(false) end)
    favBtn.MouseButton1Click:Connect(function() self:_showFavorites() end)

    -- Object-Pooled & High-Craft Search Popup (zero Instance.new / Destroy churn while typing!)
    local MAX_SEARCH_SLOTS = 12
    local kindIconMap: { [string]: string } = {
        toggle = "toggle-right",
        checkbox = "check-square",
        segmented = "columns-2",
        input = "text-cursor-input",
        stepper = "sliders-horizontal",
        progress = "loader",
        status = "activity",
        slider = "sliders-horizontal",
        dual = "sliders-horizontal",
        dropdown = "chevron-down",
        multi = "layers",
        color = "palette",
        keybind = "keyboard",
        button = "mouse-pointer-click",
        paragraph = "file-text",
        tab = "folder",
        control = "search",
    }

    local searchHeader = instance.create("Frame", {
        Name = "SearchHeader",
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Visible = false,
        LayoutOrder = 0,
        ZIndex = 37,
        Parent = searchPop,
    })
    instance.padding(searchHeader, 0, 6, 0, 6)

    local searchHdrTitle = instance.create("TextLabel", {
        Text = "",
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(0.6, 1),
        ZIndex = 38,
        Parent = searchHeader,
    })
    tb:bind(searchHdrTitle, "TextColor3", "muted")

    local searchHdrCount = instance.create("TextLabel", {
        Text = "",
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Right,
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.6, 0),
        Size = UDim2.fromScale(0.4, 1),
        ZIndex = 38,
        Parent = searchHeader,
    })
    tb:bind(searchHdrCount, "TextColor3", "muted")

    local searchEmpty = instance.create("TextLabel", {
        Name = "EmptyNotice",
        Text = "No matching controls found.",
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34),
        Visible = false,
        LayoutOrder = 1,
        ZIndex = 37,
        Parent = searchPop,
    })
    instance.padding(searchEmpty, 0, 8, 0, 8)
    tb:bind(searchEmpty, "TextColor3", "muted")

    type SearchSlot = {
        btn: TextButton,
        accentBar: Frame,
        icon: ImageLabel?,
        label: TextLabel,
        badge: TextLabel,
        targetEntry: any,
    }
    local searchPool: { SearchSlot } = {}
    local activeSearchIdx = 1
    local currentMatchCount = 0
    local suppressSearchPaint = false

    local function escapeRichText(text: string): string
        return text
            :gsub("&", "&amp;")
            :gsub("<", "&lt;")
            :gsub(">", "&gt;")
            :gsub('"', "&quot;")
            :gsub("'", "&apos;")
    end

    local function emphasizeMatch(text: string, query: string): string
        if query == "" then return escapeRichText(text) end
        local lowerText = text:lower()
        local lowerQuery = query:lower()
        local cursor = 1
        local pieces: { string } = {}
        while cursor <= #text do
            local startPos, endPos = lowerText:find(lowerQuery, cursor, true)
            if not startPos then
                table.insert(pieces, escapeRichText(text:sub(cursor)))
                break
            end
            if startPos > cursor then
                table.insert(pieces, escapeRichText(text:sub(cursor, startPos - 1)))
            end
            table.insert(pieces, "<b>" .. escapeRichText(text:sub(startPos, endPos)) .. "</b>")
            cursor = endPos + 1
        end
        return table.concat(pieces)
    end

    local function setSearchVisible(visible: boolean)
        searchPop.Visible = visible
        if visible then
            searchWrap.ZIndex = 68
            searchIcon.ZIndex = 69
            searchBox.ZIndex = 69
            searchClearBtn.ZIndex = 70
            self._popover:SetExternalDimming(0.75, function()
                setSearchVisible(false)
                searchBox:ReleaseFocus()
            end)
        else
            searchWrap.ZIndex = 12
            searchIcon.ZIndex = 13
            searchBox.ZIndex = 13
            searchClearBtn.ZIndex = 14
            self._popover:SetExternalDimming(nil)
        end
    end

    local function highlightSearchSlot(idx: number)
        activeSearchIdx = idx
        for i = 1, MAX_SEARCH_SLOTS do
            local slot = searchPool[i]
            if slot.btn.Visible then
                local isSel = (i == activeSearchIdx)
                slot.btn.BackgroundColor3 = if isSel then tb:get("selected") else tb:get("hover")
                slot.btn.BackgroundTransparency = if isSel then 0 else 1
                slot.accentBar.BackgroundColor3 = tb:get("accent")
                slot.accentBar.BackgroundTransparency = 1
                slot.label.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
                if slot.icon then
                    slot.icon.ImageColor3 = if isSel then tb:get("accent") else tb:get("muted")
                end
            end
        end
    end

    local function activateSearchEntry(entry: any)
        if not entry then return end
        -- Push to recent searches (max 5, deduplicated)
        for i = #self._recentSearches, 1, -1 do
            if self._recentSearches[i] == entry then
                table.remove(self._recentSearches, i)
            end
        end
        table.insert(self._recentSearches, 1, entry)
        if #self._recentSearches > 5 then
            table.remove(self._recentSearches, #self._recentSearches)
        end

        suppressSearchPaint = true
        setSearchVisible(false)
        searchBox.Text = ""
        suppressSearchPaint = false
        if entry.kind == "tab" then
            if entry.tab._category then
                self:_expandCategory(entry.tab._category)
            end
            entry.tab:Select()
            return
        end
        entry.group:SetFolded(false)
        if entry.tab._category then
            self:_expandCategory(entry.tab._category)
        end
        entry.tab:Select()
        if entry.row and entry.row.Parent then
            local page = entry.tab._page
            if page then
                local relY = (entry.row.AbsolutePosition.Y - page.AbsolutePosition.Y) / math.max(0.5, self._scale)
                page.CanvasPosition = Vector2.new(0, math.max(0, page.CanvasPosition.Y + relY - 80))
            end
            local hl = instance.stroke(entry.row, tb:get("accent"), 1.5, 0)
            runtime.tween(hl, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Transparency = 1,
            }, self._animations)
            task.delay(1.25, function()
                if hl and hl.Parent then hl:Destroy() end
            end)
        end
    end

    for slotIdx = 1, MAX_SEARCH_SLOTS do
        local resBtn = instance.create("TextButton", {
            Name = "ResultSlot_" .. tostring(slotIdx),
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("selected"),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 38),
            Visible = false,
            LayoutOrder = slotIdx,
            ZIndex = 37,
            Parent = searchPop,
        }) :: TextButton
        instance.corner(resBtn, style.Radii.Control)
        instance.padding(resBtn, 0, 10, 0, 12)

        local selBar = instance.create("Frame", {
            Name = "FocusMarker",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, -10, 0.5, 0),
            Size = UDim2.fromOffset(2, 16),
            BackgroundColor3 = tb:get("accent"),
            BackgroundTransparency = 1,
            Visible = false,
            BorderSizePixel = 0,
            ZIndex = 38,
            Parent = resBtn,
        })
        instance.corner(selBar, 1)

        local ic = icons.create("search", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            ZIndex = 38,
            Parent = resBtn,
        })
        if ic then tb:bind(ic, "ImageColor3", "muted") end

        local lbl = instance.create("TextLabel", {
            Text = "",
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            RichText = true,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(22, 0),
            Size = UDim2.new(0.58, -22, 1, 0),
            ZIndex = 38,
            Parent = resBtn,
        }) :: TextLabel
        tb:bind(lbl, "TextColor3", "text")

        -- Clean secondary text on the right (no bulky pill container)
        local badge = instance.create("TextLabel", {
            Text = "",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            RichText = true,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.58, 0),
            Size = UDim2.fromScale(0.42, 1),
            ZIndex = 38,
            Parent = resBtn,
        }) :: TextLabel
        tb:bind(badge, "TextColor3", "muted")

        local slot: SearchSlot = {
            btn = resBtn,
            accentBar = selBar,
            icon = ic,
            label = lbl,
            badge = badge,
            targetEntry = nil,
        }
        searchPool[slotIdx] = slot

        resBtn.MouseEnter:Connect(function()
            highlightSearchSlot(slotIdx)
        end)

        resBtn.MouseButton1Click:Connect(function()
            activateSearchEntry(slot.targetEntry)
        end)
    end

    local function placeSearch(height: number)
        local x, y, w, h = positionEngine.compute(
            overlayRoot,
            searchWrap,
            380,
            height,
            self._scale or 1,
            4,
            "below_left"
        )
        searchPop.Position = UDim2.fromOffset(x, y)
        searchPop.Size = UDim2.fromOffset(w, h)
    end

    instance.own(searchPop, positionEngine.bindAnchorLifecycle(searchWrap, function()
        if searchPop.Visible then placeSearch(searchPop.Size.Y.Offset) end
    end, function()
        setSearchVisible(false)
    end, overlayRoot, uiScale, main))

    local function paintSearch(showRecentsOnEmpty: boolean?)
        local rawText = searchBox.Text
        searchClearBtn.Visible = (rawText ~= "")
        local q = rawText:gsub("^%s+", ""):gsub("%s+$", ""):lower()

        local matches = {}
        local totalMatches = 0
        local isRecentMode = false

        if q == "" then
            if showRecentsOnEmpty and #self._recentSearches > 0 then
                isRecentMode = true
                for _, entry in ipairs(self._recentSearches) do
                    totalMatches += 1
                    table.insert(matches, entry)
                end
            else
                setSearchVisible(false)
                return
            end
        else
            for _, t in ipairs(self._tabs) do
                local catName = if t._category then t._category._name else ""
                local hay = (t._name .. " " .. catName):lower()
                if hay:find(q, 1, true) then
                    totalMatches += 1
                    if #matches < MAX_SEARCH_SLOTS then
                        table.insert(matches, {
                            label = t._name,
                            tab = t,
                            kind = "tab",
                        })
                    end
                end
            end
            for _, entry in ipairs(self._controlEntries) do
                if entry.row and entry.row.Parent and entry.row.Visible ~= false then
                    local catName = if entry.tab._category then entry.tab._category._name else ""
                    local hay = (entry.label .. " " .. entry.tab._name .. " " .. entry.group._title .. " " .. catName):lower()
                    if hay:find(q, 1, true) then
                        totalMatches += 1
                        if #matches < MAX_SEARCH_SLOTS then
                            table.insert(matches, entry)
                        end
                    end
                end
            end
        end

        currentMatchCount = #matches
        if #matches == 0 then
            searchHeader.Visible = false
            searchEmpty.Visible = true
            for i = 1, MAX_SEARCH_SLOTS do
                searchPool[i].btn.Visible = false
                searchPool[i].targetEntry = nil
            end
            searchPop.ScrollBarThickness = 0
            placeSearch(48)
            setSearchVisible(true)
            return
        end

        searchEmpty.Visible = false
        searchHeader.Visible = false

        for i = 1, MAX_SEARCH_SLOTS do
            local slot = searchPool[i]
            local entry = matches[i]
            if entry then
                slot.targetEntry = entry
                slot.label.Text = emphasizeMatch(entry.label, q)
                local catPrefix = if entry.tab._category then (entry.tab._category._name .. " / ") else ""
                local pathText = if entry.kind == "tab" then (catPrefix .. "Page") else (catPrefix .. entry.tab._name)
                slot.badge.Text = emphasizeMatch(pathText, q)
                local iconName = kindIconMap[entry.kind or "control"] or "search"
                local asset = icons.get(iconName)
                if slot.icon and asset then
                    slot.icon.Image = asset
                end
                slot.btn.Visible = true
            else
                slot.btn.Visible = false
                slot.targetEntry = nil
            end
        end
        highlightSearchSlot(1)

        local contentH = (#matches * 38) + 16
        local h = math.min(168, contentH)
        searchPop.ScrollBarThickness = if contentH > 168 then 2 else 0
        placeSearch(h)
        setSearchVisible(true)
    end

    searchClearBtn.MouseButton1Click:Connect(function()
        suppressSearchPaint = true
        searchBox.Text = ""
        setSearchVisible(false)
        suppressSearchPaint = false
    end)

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        if suppressSearchPaint then return end
        paintSearch(true)
    end)
    searchBox.Focused:Connect(function()
        runtime.tween(searchStroke, runtime.Presets.Fast, { Color = tb:get("accent"), Transparency = 0.05 }, self._animations)
        paintSearch(true)
    end)
    searchBox.FocusLost:Connect(function(enterPressed)
        runtime.tween(searchStroke, runtime.Presets.Fast, { Color = tb:get("border"), Transparency = 0.25 }, self._animations)
        if enterPressed and searchPop.Visible and currentMatchCount > 0 then
            local slot = searchPool[activeSearchIdx]
            if slot and slot.targetEntry then
                activateSearchEntry(slot.targetEntry)
                return
            end
        end
        initScope:delay(0.15, function()
            if not self._destroyed and searchBox.Parent and not searchBox:IsFocused() then
                setSearchVisible(false)
            end
        end)
    end)

    if runtime.UserInputService then
        self:_trackConnection(runtime.UserInputService.InputBegan:Connect(function(input, gp)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
            local uis = runtime.UserInputService
            local ctrlHeld = uis:IsKeyDown(Enum.KeyCode.LeftControl) or uis:IsKeyDown(Enum.KeyCode.RightControl)
            if ctrlHeld and input.KeyCode == Enum.KeyCode.K and self._mainFrame.Visible then
                searchBox:CaptureFocus()
                return
            end
            if searchPop.Visible and currentMatchCount > 0 and searchBox:IsFocused() then
                if input.KeyCode == Enum.KeyCode.Down then
                    highlightSearchSlot(if activeSearchIdx >= currentMatchCount then 1 else activeSearchIdx + 1)
                elseif input.KeyCode == Enum.KeyCode.Up then
                    highlightSearchSlot(if activeSearchIdx <= 1 then currentMatchCount else activeSearchIdx - 1)
                elseif input.KeyCode == Enum.KeyCode.Escape then
                    setSearchVisible(false)
                    searchBox:ReleaseFocus()
                end
                return
            end
            if not gp and not self._capturingKey and self._keybinds then
                local keyName = input.KeyCode.Name
                for _, kb in ipairs(self._keybinds) do
                    if kb.onInputBegan then
                        kb.onInputBegan(keyName)
                    end
                end
            end
        end))
        self:_trackConnection(runtime.UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
            if not self._capturingKey and self._keybinds then
                local keyName = input.KeyCode.Name
                for _, kb in ipairs(self._keybinds) do
                    if kb.onInputEnded then
                        kb.onInputEnded(keyName)
                    end
                end
            end
        end))
    end

    self._toggleKeyConn = nil
    if toggleKey and runtime.UserInputService then
        self._toggleKeyConn = runtime.UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end
            if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == toggleKey then
                self:SetVisible(not self._mainFrame.Visible)
            end
        end)
    end

    if screenGui and typeof((screenGui :: any).Destroying) ~= "nil" then
        self:_trackConnection(screenGui.Destroying:Connect(function()
            self:Destroy()
        end))
    end

    local cfgMgr = configManager.new(self, props)
    self._configManager = cfgMgr
    local loadedProfile = cfgMgr:LoadInitial()
    cfgMgr:_syncWindowProfileCache()
    if loadedProfile then
        self:_applyLoadedProfile(loadedProfile)
    else
        self:SetTheme(initialTheme)
    end

    -- Mark any persisted control change dirty (debounced auto-save)
    self:_trackConnection(reg:on("*", function(flag, _val, _old, meta)
        if meta and meta.source == "restore" then return end
        if reg:isPersistent(flag) then
            cfgMgr:MarkDirty()
        end
    end))

    -- Flush pending config when local player leaves
    if runtime.Players and localPlayer then
        self:_trackConnection(runtime.Players.PlayerRemoving:Connect(function(plr)
            if plr == localPlayer then
                cfgMgr:Flush()
            end
        end))
    end

    initScope:delay(0, function()
        if not self._destroyed then
            cfgMgr:FinishInit()
        end
    end)

    return self
    end, debug.traceback)

    if not buildOk then
        initScope:clean()
        if screenGui then
            pcall(function() (screenGui :: any):Destroy() end)
        end
        error(builtOrErr, 2)
    end

    return builtOrErr
end

function window:_fontSize(delta: number?): number
    return math.max(10, self._textSize + (delta or 0))
end

function window:_trackConnection(conn: RBXScriptConnection, owner: Instance?): RBXScriptConnection
    table.insert(self._connections, conn)
    if owner then
        instance.own(owner, function()
            conn:Disconnect()
            local index = table.find(self._connections, conn)
            if index then table.remove(self._connections, index) end
        end)
    end
    return conn
end

function window:_rowHeight(base: number?): number
    local b = base or style.Layout.RowHeight
    if self._touch then
        return math.max(46, b + 8)
    elseif self._density == "Compact" then
        return math.max(style.Layout.CompactRowHeight, b - 2)
    end
    return math.max(style.Layout.CompactRowHeight, b)
end

function window:_registerControlRow(row: Frame, flag: string?, label: string, grp: any, elem: any, kind: string?, props: { [string]: any }?)
    local entry: any = {
        row = row,
        flag = flag,
        label = label,
        group = grp,
        tab = grp._tab,
        elem = elem,
        kind = kind or "control",
        props = props,
        _visibleOverride = nil :: boolean?,
        _disabledOverlay = nil :: TextButton?,
    }
    table.insert(self._controlEntries, entry)
    if flag and flag ~= "" then
        self._entriesByFlag[flag] = entry
    end

    local p = props or (if elem and elem._props then elem._props else nil)
    if p then
        local tipText = p.Tooltip or p.tooltip
        if typeof(tipText) == "string" and tipText ~= "" and self._tooltip then
            self._tooltip:Attach(row, tipText)
        end

        local dep = p.Depends or p.depends
        if typeof(dep) == "table" and dep.flag then
            local targetH = if row.Size.Y.Offset > 0 then row.Size.Y.Offset else self:_rowHeight(style.Layout.RowHeight)
            local function evalDepends(animated: boolean?)
                entry._visibilityToken = (entry._visibilityToken or 0) + 1
                local token = entry._visibilityToken
                runtime.cancelTweens(row, { Size = true })
                if entry._visibleOverride ~= nil then
                    row.Visible = entry._visibleOverride
                    return
                end
                local curVal = self._registry:get(dep.flag)
                local match = true
                if dep.equals ~= nil then
                    match = (curVal == dep.equals)
                elseif dep.notEquals ~= nil then
                    match = (curVal ~= dep.notEquals)
                else
                    match = curVal ~= nil and curVal ~= false
                end

                local anim = (animated == true) and self._animations
                if match then
                    row.Visible = true
                    if anim then
                        row.ClipsDescendants = true
                        row.Size = UDim2.new(1, 0, 0, 0)
                        runtime.tween(row, runtime.Presets.Toggle, { Size = UDim2.new(1, 0, 0, targetH) }, true)
                        task.delay(style.Timing.Toggle + 0.02, function()
                            if row.Parent and entry._visibilityToken == token then row.ClipsDescendants = false end
                        end)
                    else
                        row.Size = UDim2.new(1, 0, 0, targetH)
                    end
                else
                    if anim then
                        row.ClipsDescendants = true
                        runtime.tween(row, runtime.Presets.Toggle, { Size = UDim2.new(1, 0, 0, 0) }, true)
                        task.delay(style.Timing.Toggle + 0.02, function()
                            if row.Parent and entry._visibilityToken == token then
                                row.Visible = false
                            end
                        end)
                    else
                        row.Size = UDim2.new(1, 0, 0, 0)
                        row.Visible = false
                    end
                end
            end
            evalDepends(false)
            self:_trackConnection(self._registry:on(dep.flag, function()
                evalDepends(true)
            end), row)
        end

        if p.Disabled == true or p.disabled == true then
            self:SetControlDisabled(flag or "", true, entry)
        end
    end

    if flag and flag ~= "" then
        -- Hover Favorites Star in reserved right gutter (parent to Head on UIListLayout rows so it never drops below controls)
        if kind ~= "paragraph" then
            local hasList = row:FindFirstChildOfClass("UIListLayout") ~= nil
            local headHost = if hasList then row:FindFirstChild("Head") else nil
            local starHost: GuiObject = (headHost or row) :: GuiObject

            if not hasList then
                local rowPad = row:FindFirstChildOfClass("UIPadding")
                if rowPad then
                    (rowPad :: UIPadding).PaddingRight = UDim.new(0, style.Layout.FavStarGutter)
                end
            elseif headHost then
                local cntLbl = headHost:FindFirstChild("Count")
                if cntLbl and cntLbl:IsA("TextLabel") then
                    cntLbl.Position = UDim2.new(0.65, -26, 0, 0)
                end
            end

            local starBtn = instance.create("TextButton", {
                Name = "FavStarBtn",
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(24, 24),
                Position = if hasList then UDim2.new(1, -22, 0.5, -12) else UDim2.new(1, 2, 0.5, -12),
                ZIndex = 12,
                Parent = starHost,
            }) :: TextButton
            local starIcon = icons.create("star", {
                Name = "StarIcon",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(13, 13),
                ImageTransparency = if self._pins[flag] then 0.1 else 1,
                ImageColor3 = if self._pins[flag] then self._themeBinder:get("accent") else self._themeBinder:get("muted"),
                ZIndex = 13,
                Parent = starBtn,
            })
            local rowHovered = false
            local function syncStar(animated: boolean)
                if not starIcon then return end
                local isPinned = self._pins[flag] == true
                local targetTrans = if isPinned then 0.05 elseif rowHovered then 0.25 else 1
                local targetCol = if isPinned then self._themeBinder:get("accent") else self._themeBinder:get("muted")
                runtime.tween(starIcon, runtime.Presets.Fast, {
                    ImageTransparency = targetTrans,
                    ImageColor3 = targetCol,
                }, animated and self._animations)
            end
            row.MouseEnter:Connect(function() rowHovered = true; syncStar(true) end)
            row.MouseLeave:Connect(function() rowHovered = false; syncStar(true) end)
            entry._syncStar = function() syncStar(true) end
            starBtn.MouseButton1Click:Connect(function()
                if self._pins[flag] then
                    self._pins[flag] = nil
                    self:Notify("Removed from favorites")
                else
                    self._pins[flag] = true
                    self:Notify("Added to favorites")
                end
                syncStar(true)
                if self._configManager then self._configManager:MarkDirty() end
                if self._favActive then self:_renderFavorites() end
            end)
        end

        row.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                local pinned = self._pins[flag] == true
                local items: { any } = {
                    {
                        label = if pinned then "Remove favorite" else "Add to favorites",
                        icon = "star",
                        onClick = function()
                            if self._pins[flag] then
                                self._pins[flag] = nil
                                self:Notify("Removed from favorites")
                            else
                                self._pins[flag] = true
                                self:Notify("Added to favorites")
                            end
                            if entry._syncStar then entry._syncStar() end
                            if self._configManager then self._configManager:MarkDirty() end
                            if self._favActive then self:_renderFavorites() end
                        end,
                    },
                }
                if elem and elem._openSettings then
                    table.insert(items, {
                        label = "Settings",
                        icon = "settings",
                        onClick = function()
                            elem:_openSettings()
                        end,
                    })
                end
                table.insert(items, {
                    label = "Reset defaults",
                    icon = "rotate-ccw",
                    onClick = function()
                        self:Reset(flag)
                        self:Notify("Default value restored")
                    end,
                })
                self._popover:OpenContextMenu(row, items)
            end
        end)
    end
end

function window:SetControlVisible(flag: string, visible: boolean)
    local entry = self._entriesByFlag[flag]
    if not entry or not entry.row then return end
    entry._visibleOverride = visible
    entry._visibilityToken = (entry._visibilityToken or 0) + 1
    runtime.cancelTweens(entry.row, { Size = true })
    entry.row.ClipsDescendants = false
    if visible and entry.row.Size.Y.Offset == 0 then
        entry.row.Size = UDim2.new(1, 0, 0, self:_rowHeight(style.Layout.RowHeight))
    end
    entry.row.Visible = visible
end

function window:SetControlDisabled(flag: string, disabled: boolean, entryOverride: any?)
    local entry = entryOverride or self._entriesByFlag[flag]
    if not entry or not entry.row then return end
    local tb = self._themeBinder
    entry.row:SetAttribute("SubUIDisabled", disabled or nil)
    if disabled then
        if not entry._disabledOverlay then
            local blocker = instance.create("TextButton", {
                Name = "DisabledOverlay",
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = tb:get("panel"),
                BackgroundTransparency = style.Alpha.Disabled,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 20,
                Parent = entry.row,
            }) :: TextButton
            instance.corner(blocker, style.Radii.Control)
            pcall(function() blocker.InputSink = Enum.InputSink.All end)
            tb:bind(blocker, "BackgroundColor3", "panel")
            entry._disabledOverlay = blocker
        end
        entry._disabledOverlay.Visible = true
    elseif entry._disabledOverlay then
        entry._disabledOverlay.Visible = false
    end
end

function window:_setFavoritesActive(active: boolean)
    self._favActive = active
    self._favPage.Visible = active
    if self._paintFav then self._paintFav(true) end
end

function window:_renderFavorites()
    local tb = self._themeBinder
    for _, ch in ipairs(self._favPage:GetChildren()) do
        if ch:IsA("GuiObject") then ch:Destroy() end
    end

    -- Clear Page Heading for Favorites
    local pageHeader = instance.create("Frame", {
        Name = "PageHeader",
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundTransparency = 1,
        LayoutOrder = 0,
        Parent = self._favPage,
    })
    local crumb = instance.create("TextLabel", {
        Text = "Workspace",
        Font = Enum.Font.GothamMedium,
        TextSize = self:_fontSize(-3),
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
        TextSize = self:_fontSize(3),
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 15),
        Size = UDim2.new(1, 0, 0, 20),
        Parent = pageHeader,
    })
    tb:bind(pgTitle, "TextColor3", "text")

    local pinnedList = {}
    for _, entry in ipairs(self._controlEntries) do
        if entry.flag and self._pins[entry.flag] then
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
            Parent = self._favPage,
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
            TextSize = self:_fontSize(0),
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
            TextSize = self:_fontSize(-2),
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
        Parent = self._favPage,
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
        TextSize = self:_fontSize(0),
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
                local jumpMini = instance.create("TextButton", {
                    Name = "JumpToSource",
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(20, 20),
                    Position = UDim2.new(0, 0, 0, 0),
                    ZIndex = 12,
                    Parent = cloneHolder,
                }) :: TextButton
                -- Subtle unpin/jump on right click of favorite row
                cloned._row.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton2 then
                        self._popover:OpenContextMenu(cloned._row, {
                            {
                                label = "Go to " .. entry.tab._name,
                                icon = "arrow-right",
                                onClick = function()
                                    entry.group:SetFolded(false)
                                    entry.tab:Select()
                                end,
                            },
                            {
                                label = "Remove favorite",
                                icon = "star",
                                onClick = function()
                                    self._pins[entry.flag] = nil
                                    if entry._syncStar then entry._syncStar() end
                                    if self._configManager then self._configManager:MarkDirty() end
                                    self:_renderFavorites()
                                    self:Notify("Removed from favorites")
                                end,
                            },
                        })
                    end
                end)
                jumpMini.Visible = false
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
            instance.attachHover(jumpRow, tb, "row", "hover", nil, runtime, function() return self._animations end)

            local lbl = instance.create("TextLabel", {
                Text = entry.label,
                Font = Enum.Font.GothamMedium,
                TextSize = self:_fontSize(0),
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
                TextSize = self:_fontSize(-2),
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

function window:_showFavorites()
    self._popover:Close()
    for _, t in ipairs(self._tabs) do
        t._selected = false
        t._page.Visible = false
        t._applyNavVisual(true)
    end
    self:_setFavoritesActive(true)
    self:_renderFavorites()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:_onTabSelected(_t: any)
    if self._configManager then self._configManager:MarkDirty() end
end

function window:_applyLoadedProfile(profileData: { [string]: any })
    if typeof(profileData) ~= "table" then return end
    local cm = self._configManager
    local prevInit = if cm then cm._initializing else true
    if cm then cm._initializing = true end

    local ws = if typeof(profileData.workspace) == "table" then profileData.workspace else {}
    if typeof(ws.theme) == "string" then
        self:SetTheme(ws.theme)
    end
    if ws.autoScale == true then
        self:SetScale(nil)
    elseif typeof(ws.scale) == "number" then
        self:SetScale(ws.scale)
    end
    if typeof(ws.density) == "string" then
        self:SetDensity(ws.density)
    end
    if typeof(ws.animations) == "boolean" then
        self._animations = ws.animations
    end
    if typeof(ws.touch) == "boolean" then
        self:SetTouch(ws.touch)
    end
    if typeof(ws.collapsed) == "boolean" then
        self:SetCollapsed(ws.collapsed)
    end
    if typeof(ws.size) == "table" and typeof(ws.size[1]) == "number" and typeof(ws.size[2]) == "number" then
        self._baseW = math.max(380, ws.size[1])
        self._baseH = math.max(280, ws.size[2])
        self._mainFrame.Size = UDim2.fromOffset(self._baseW, self._baseH)
    end
    if typeof(ws.position) == "table" and typeof(ws.position[1]) == "number" and typeof(ws.position[2]) == "number" then
        self._mainFrame.Position = UDim2.fromOffset(ws.position[1], ws.position[2])
    end
    drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280))

    if typeof(ws.favorites) == "table" then
        local newPins: { [string]: boolean } = {}
        for _, flag in ipairs(ws.favorites) do
            if typeof(flag) == "string" and flag ~= "" then
                newPins[flag] = true
            end
        end
        self._pins = newPins
        for _, entry in ipairs(self._controlEntries) do
            if entry._syncStar then entry._syncStar() end
        end
    end

    if typeof(ws.categories) == "table" then
        self._pendingCategories = table.clone(ws.categories)
        for _, cat in ipairs(self._categories) do
            if typeof(self._pendingCategories[cat._name]) == "boolean" then
                cat._open = self._pendingCategories[cat._name]
                cat._updateVisual(false)
            end
        end
    end

    if typeof(ws.selectedTab) == "string" and ws.selectedTab ~= "" then
        self._pendingSelectedTab = ws.selectedTab
        if ws.selectedTab == "__favorites" then
            self:_showFavorites()
        else
            for _, t in ipairs(self._tabs) do
                if (t._id or t._name) == ws.selectedTab or t._name == ws.selectedTab then
                    t:Select()
                    break
                end
            end
        end
    elseif self._favActive then
        self:_renderFavorites()
    end

    if typeof(profileData.controls) == "table" then
        self._registry:clearPendingValues()
        self._registry:restore(profileData.controls, {
            silentCallback = true,
            source = "restore",
            stageUnregistered = true,
        })
    end

    if cm then cm._initializing = prevInit end
end

function window:LoadConfiguration()
    if self._configManager then
        self._configManager:FinishInit()
    end
end

function window:CreateCategory(name: string, iconInput: (string | number)?)
    local tb = self._themeBinder
    local order = self._navOrderCounter
    self._navOrderCounter += 1
    local resolvedInput = iconInput or "folder"
    local isCustomIcon = icons.isCustomAsset(resolvedInput)

    local catFrame = instance.create("Frame", {
        Name = name .. "_Category",
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = order,
        Parent = self._sidebarNav,
    })
    instance.corner(catFrame, style.Radii.SidebarItem)

    local catBtn = instance.create("TextButton", {
        Name = "CategoryButton",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34),
        Parent = catFrame,
    })
    instance.corner(catBtn, style.Radii.SidebarItem)
    local catPad = instance.padding(catBtn, 0, 10, 0, 11)

    local catIcon = icons.create(resolvedInput, {
        Name = "CatIcon",
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 2, 0.5, -8),
        ImageColor3 = if isCustomIcon then Color3.fromRGB(255, 255, 255) else tb:get("muted"),
        Parent = catBtn,
    })

    local catLabel = instance.create("TextLabel", {
        Name = "CatLabel",
        Text = name,
        Font = Enum.Font.GothamMedium,
        TextSize = self:_fontSize(0),
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(29, 0),
        Size = UDim2.new(1, -46, 1, 0),
        Parent = catBtn,
    })

    local catChev = icons.create("chevron-right", {
        Name = "Chevron",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(13, 13),
        Position = UDim2.new(1, -6, 0.5, 0),
        ImageColor3 = tb:get("muted"),
        Parent = catBtn,
    })

    local catActiveDot = instance.create("Frame", {
        Name = "ActiveStatusDot",
        Size = UDim2.fromOffset(6, 6),
        Position = UDim2.new(1, -22, 0.5, -3),
        BackgroundColor3 = tb:get("statusActive"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = catBtn,
    })
    instance.corner(catActiveDot, 3)

    local subList = instance.create("Frame", {
        Name = "SubList",
        Position = UDim2.fromOffset(0, 34),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = catFrame,
    })
    instance.padding(subList, 4, 2, 4, 16)
    instance.list(subList, { Padding = UDim.new(0, 2) })

    local guideLine = instance.create("Frame", {
        Name = "HierarchyGuide",
        Position = UDim2.fromOffset(18, 38),
        Size = UDim2.new(0, 1, 1, -44),
        BackgroundColor3 = tb:get("border"),
        BackgroundTransparency = style.Alpha.Divider,
        BorderSizePixel = 0,
        Visible = false,
        Parent = catFrame,
    })
    tb:bind(guideLine, "BackgroundColor3", "border")

    local catObj: any = {
        _window = self,
        _name = name,
        _frame = catFrame,
        _btn = catBtn,
        _pad = catPad,
        _icon = catIcon,
        _label = catLabel,
        _chev = catChev,
        _activeDot = catActiveDot,
        _subList = subList,
        _tabs = {},
        _open = false,
        _hovered = false,
    }

    catObj._syncActiveDot = function()
        local anyActive = false
        for _, t in ipairs(catObj._tabs) do
            for _, grp in ipairs(t._groups or {}) do
                for _, el in ipairs(grp._elements or {}) do
                    if el._statusDot and el._flag and self._registry:get(el._flag) == true then
                        anyActive = true
                        break
                    end
                end
                if anyActive then break end
            end
            if anyActive then break end
        end
        catActiveDot.BackgroundColor3 = tb:get("statusActive")
        runtime.tween(catActiveDot, runtime.Presets.Toggle, {
            BackgroundTransparency = if anyActive then 0 else 1,
        }, self._animations)
    end

    local function updateCatVisual(animated: boolean)
        local open = catObj._open and not self._collapsed
        local subCount = #catObj._tabs
        local targetH = if open then (34 + 8 + (subCount * 34)) else 34
        local info = runtime.Presets.Spring

        catLabel.Font = if open then Enum.Font.GothamBold else Enum.Font.GothamMedium
        local headerBg = tb:get("hover")
        local headerTr = if catObj._hovered then 0.35 elseif open then 0.7 else 1
        local fg = if open then tb:get("text") else tb:get("muted")
        guideLine.Visible = open and subCount > 0

        local anim = animated and self._animations
        runtime.tween(catFrame, info, { Size = UDim2.new(1, 0, 0, targetH) }, anim)
        runtime.tween(catBtn, TweenInfo.new(style.Timing.Hover, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = headerBg,
            BackgroundTransparency = headerTr,
        }, anim)
        runtime.tween(catLabel, info, { TextColor3 = fg }, anim)
        if catIcon and not isCustomIcon then runtime.tween(catIcon, info, { ImageColor3 = fg }, anim) end
        if catChev then runtime.tween(catChev, info, { Rotation = if open then 90 else 0, ImageColor3 = fg }, anim) end
    end

    catObj._updateVisual = updateCatVisual

    catObj._setCollapsed = function(collapsed: boolean)
        catLabel.Visible = not collapsed
        if catChev then catChev.Visible = not collapsed end
        subList.Visible = not collapsed
        if collapsed then
            catPad.PaddingLeft = UDim.new(0, 0)
            catPad.PaddingRight = UDim.new(0, 0)
            if catIcon then
                catIcon.AnchorPoint = Vector2.new(0.5, 0.5)
                catIcon.Position = UDim2.fromScale(0.5, 0.5)
            end
        else
            catPad.PaddingLeft = UDim.new(0, 11)
            catPad.PaddingRight = UDim.new(0, 10)
            if catIcon then
                catIcon.AnchorPoint = Vector2.new(0, 0)
                catIcon.Position = UDim2.new(0, 0, 0.5, -8)
            end
        end
        updateCatVisual(false)
    end

    catObj.CreateTab = function(_, propsOrTitle: any, optionalIcon: any?)
        local t = tab.new(self, propsOrTitle, optionalIcon, catObj)
        table.insert(catObj._tabs, t)
        table.insert(self._tabs, t)
        local pendingTab = self._pendingSelectedTab
        if pendingTab and ((t._id or t._name) == pendingTab or t._name == pendingTab) then
            self:_expandCategory(catObj)
            t:Select()
        elseif #self._tabs == 1 and not pendingTab then
            self:_expandCategory(catObj)
            t:Select()
        else
            updateCatVisual(false)
        end
        return t
    end

    catBtn.MouseEnter:Connect(function() catObj._hovered = true; updateCatVisual(true) end)
    catBtn.MouseLeave:Connect(function() catObj._hovered = false; updateCatVisual(true) end)
    catBtn.MouseButton1Click:Connect(function()
        if self._collapsed then
            self:SetCollapsed(false)
            self:_expandCategory(catObj)
        elseif catObj._open then
            catObj._open = false
            updateCatVisual(true)
            if self._configManager then self._configManager:MarkDirty() end
        else
            self:_expandCategory(catObj)
        end
    end)

    tb:onChange(function() updateCatVisual(false) end)

    table.insert(self._categories, catObj)
    if self._pendingCategories and typeof(self._pendingCategories[name]) == "boolean" then
        catObj._open = self._pendingCategories[name]
    end
    if self._collapsed then
        catObj._setCollapsed(true)
    else
        updateCatVisual(false)
    end
    return catObj
end

function window:_expandCategory(targetCat: any)
    for _, c in ipairs(self._categories) do
        c._open = (c == targetCat)
        c._updateVisual(true)
    end
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetCollapsed(collapsed: boolean)
    self._collapsed = collapsed
    local sideW = if collapsed then SIDEBAR_COLLAPSED else SIDEBAR_EXPANDED
    local info = runtime.Presets.Spring

    self._brandLabel.Visible = not collapsed
    self._identityHolder.Visible = not collapsed
    self._favLabel.Visible = not collapsed
    self._favActiveBar.Visible = not collapsed

    if collapsed then
        self._brandPad.PaddingLeft = UDim.new(0, 0)
        self._brandPad.PaddingRight = UDim.new(0, 0)
        if self._brandIcon then
            self._brandIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            self._brandIcon.Position = UDim2.fromScale(0.5, 0.5)
        end
        self._favPad.PaddingLeft = UDim.new(0, 0)
        self._favPad.PaddingRight = UDim.new(0, 0)
        if self._favIcon then
            self._favIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            self._favIcon.Position = UDim2.fromScale(0.5, 0.5)
        end
    else
        self._brandPad.PaddingLeft = UDim.new(0, 14)
        self._brandPad.PaddingRight = UDim.new(0, 12)
        if self._brandIcon then
            self._brandIcon.AnchorPoint = Vector2.new(0, 0)
            self._brandIcon.Position = UDim2.new(0, 0, 0.5, -math.floor(self._logoPx / 2))
        end
        self._favPad.PaddingLeft = UDim.new(0, 11)
        self._favPad.PaddingRight = UDim.new(0, 10)
        if self._favIcon then
            self._favIcon.AnchorPoint = Vector2.new(0, 0)
            self._favIcon.Position = UDim2.new(0, 2, 0.5, -8)
        end
    end

    if self._collapseIcon then
        local ic = icons.get(if collapsed then "chevrons-right" else "chevrons-left")
        if ic then self._collapseIcon.Image = ic end
    end

    for _, t in ipairs(self._tabs) do t:_setCollapsed(collapsed) end
    for _, c in ipairs(self._categories) do c._setCollapsed(collapsed) end

    runtime.tween(self._brand, info, { Size = UDim2.fromOffset(sideW, TOPBAR_HEIGHT) }, self._animations)
    runtime.tween(self._collapseBtn, info, { Position = UDim2.new(0, sideW + 8, 0.5, -15) }, self._animations)
    runtime.tween(self._searchLayoutAnchor, info, {
        Position = UDim2.new(0, sideW + 44, 0, 8),
        Size = UDim2.new(1, -(sideW + 44 + RIGHT_CONTROLS_W), 0, 30),
    }, self._animations)
    runtime.tween(self._sidebar, info, { Size = UDim2.new(0, sideW, 1, 0) }, self._animations)
    runtime.tween(self._contentArea, info, {
        Position = UDim2.fromOffset(sideW, 0),
        Size = UDim2.new(1, -sideW, 1, 0),
    }, self._animations)
    self._popover:Reflow()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetDensity(density: string)
    self._density = if density == "Compact" then "Compact" else "Standard"
    self._layoutSignal:Fire()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetTouch(enabled: boolean)
    self._touch = enabled == true
    self._layoutSignal:Fire()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetScale(scale: number?)
    if scale == nil then
        self._autoScale = true
        self._scale = computeAutoScale(self._baseW, self._baseH)
    else
        self._autoScale = false
        self._scale = math.clamp(scale, 0.5, 1.5)
    end
    self._uiScale.Scale = self._scale
    drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280))
    self._popover:Reflow()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetVisible(visible: boolean)
    if self._tooltip then self._tooltip:Hide() end
    self._popover:Close()
    self._searchPop.Visible = false
    self._searchWrap.ZIndex = 12
    self._searchIcon.ZIndex = 13
    self._searchBox.ZIndex = 13
    self._searchClearBtn.ZIndex = 14
    if visible then
        if self._reopenBtn.Visible and self._animations then
            runtime.tween(self._reopenBtn, runtime.Presets.Spring, { Position = UDim2.new(0.5, 0, 0, -44) }, true)
            task.delay(style.Timing.Tab, function()
                if self._mainFrame.Visible then self._reopenBtn.Visible = false end
            end)
        else
            self._reopenBtn.Visible = false
        end
        self._mainFrame.Visible = true
        drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280))
        if self._animations then
            self._uiScale.Scale = self._scale * 0.95
            runtime.tween(self._uiScale, runtime.Presets.Spring, { Scale = self._scale }, true)
        else
            self._uiScale.Scale = self._scale
        end
    else
        if self._configManager then self._configManager:Flush() end
        self._mainFrame.Visible = false
        self._reopenBtn.Visible = true
        if self._animations then
            self._reopenBtn.Position = UDim2.new(0.5, 0, 0, -44)
            self._reopenScale.Scale = 0.92
            runtime.tween(self._reopenBtn, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                Position = UDim2.new(0.5, 0, 0, 18),
            }, true)
            runtime.tween(self._reopenScale, runtime.Presets.Spring, { Scale = 1 }, true)
        else
            self._reopenBtn.Position = UDim2.new(0.5, 0, 0, 18)
            self._reopenScale.Scale = 1
        end
    end
end

function window:SetTheme(themeNameOrTable: any)
    if typeof(themeNameOrTable) == "string" then
        self._themeName = themeNameOrTable
    else
        self._themeName = "Custom"
    end
    local palette = themes.resolve(themeNameOrTable)
    local shouldAnimate = self._themeInitialized == true and self._animations == true
    self._themeInitialized = true
    self._themeBinder:apply(palette, shouldAnimate)
    if self._configManager then self._configManager:MarkDirty() end
end

function window:CreateTab(propsOrTitle: any, optionalIcon: any)
    local t = tab.new(self, propsOrTitle, optionalIcon, nil)
    t._navBtn.LayoutOrder = self._navOrderCounter
    self._navOrderCounter += 1
    table.insert(self._tabs, t)
    if self._collapsed then
        t:_setCollapsed(true)
    end
    local pendingTab = self._pendingSelectedTab
    if pendingTab and ((t._id or t._name) == pendingTab or t._name == pendingTab) then
        t:Select()
    elseif #self._tabs == 1 and not pendingTab then
        t:Select()
    end
    return t
end

function window:Notify(props: any) self._notification:Notify(props) end
function window:Confirm(title: string, text: string, onConfirm: () -> ()) self._popover:Confirm(title, text, onConfirm) end
function window:Get(flag: string): any return self._registry:get(flag) end
function window:Set(flag: string, value: any): any return self._registry:set(flag, value) end
function window:On(flag: string, callback: (val: any, old: any) -> ()): any return self._registry:on(flag, callback) end
function window:Reset(flag: string): any return self._registry:reset(flag) end
function window:Snapshot(): { [string]: any } return self._registry:snapshot() end
function window:Restore(data: { [string]: any }) self._registry:restore(data) end

function window:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    if self._configManager then self._configManager:Destroy() end
    if self._scope then self._scope:clean() end
    if self._cleanupDrag then self._cleanupDrag() end
    if self._cleanupResize then self._cleanupResize() end
    if self._toggleKeyConn then self._toggleKeyConn:Disconnect(); self._toggleKeyConn = nil end
    if self._vpConn then self._vpConn:Disconnect(); self._vpConn = nil end
    if self._camConn then self._camConn:Disconnect(); self._camConn = nil end
    for _, conn in ipairs(self._connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(self._connections)
    if self._popover then self._popover:Destroy() end
    if self._tooltip then self._tooltip:Destroy() end
    if self._layoutSignal then self._layoutSignal:Destroy() end
    if self._themeBinder then self._themeBinder:destroy() end
    if self._registry then self._registry:destroy() end
    if self._notification then self._notification:Destroy() end
    if self._framework and self._framework._unregisterWindow then
        self._framework:_unregisterWindow(self)
    end
    if self._gui then pcall(function() self._gui:Destroy() end) end
end

return window
