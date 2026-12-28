--!strict
-- src/components/navigation/window.lua
-- Scaled responsive UI Framework V19 Window (PC/Mobile auto-scale, Logo/Keybind/TextSize, 1,835 Lucide + rbxassetid icons)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local security = require(utility.security)
local trust = require(utility.trustEngine)
local themeBinder = require(utility.themeBinder)
local registry = require(utility.registry)
local drag = require(utility.drag)
local inputModality = require(utility.inputModality)
local panelManager = require(utility.panelManager)
local icons = require(utility.icons)
local Signal = require(utility.signal)
local style = require(utility.style)
local cs = require(utility.componentStyle)
local positionEngine = require(utility.positionEngine)
local lifecycle = require(utility.lifecycle)
local configManager = require(utility.configManager)
local storage = require(utility.storage)
local mountainData = require(script.Parent.Parent.Parent.assets.mountainData)

local layoutEngine = require(utility.layoutEngine)
local focusNavigator = require(utility.focusNavigator)
local uiDiagnostics = require(utility.uiDiagnostics)
local themeTools = require(utility.themeTools)
local themeStudio = require(script.Parent.Parent.settings.themeStudio)
local color = require(script.Parent.Parent.Parent.themes.color)
local themes = require(script.Parent.Parent.Parent.themes)
local notification = require(script.Parent.Parent.feedback.notification)
local popover = require(script.Parent.Parent.feedback.popover)
local tooltip = require(script.Parent.Parent.feedback.tooltip)
local tab = require(script.Parent.Parent.navigation.tab)
local favoritesView = require(script.Parent.Parent.navigation.favoritesView)
local searchPortal = require(script.Parent.Parent.navigation.searchPortal)

local window = {}
window.__index = window

local SIDEBAR_EXPANDED = style.Layout.SidebarExpanded
local SIDEBAR_COLLAPSED = style.Layout.SidebarCollapsed
local TOPBAR_HEIGHT = style.Layout.TopbarHeight
local RIGHT_CONTROLS_W = style.Layout.RightControlsWidth
local COLLAPSE_BREAKPOINT = 740

local function getViewportSize(): Vector2
    return runtime.getViewportSize()
end

local function getUsableViewport(screenGui: ScreenGui?, vpOverride: Vector2?, insetOverride: Vector2?): Vector2
    local vp = vpOverride or getViewportSize()
    local inset = insetOverride
    if not inset then
        local tl, br = runtime.getGuiInset()
        local ignoreTop = false
        if screenGui then
            local ok, ign = pcall(function() return screenGui.IgnoreGuiInset end)
            ignoreTop = ok and ign == true
        end
        inset = Vector2.new(
            math.max(0, (if ignoreTop then 0 else tl.X) + br.X),
            math.max(0, (if ignoreTop then 0 else tl.Y) + br.Y)
        )
    end
    return Vector2.new(math.max(1, vp.X - inset.X), math.max(1, vp.Y - inset.Y))
end

-- Hybrid proportional Auto scale:
-- Reference: 1920x1080 -> 1.00. Uses both usable viewport dimensions (geometric mean,
-- exponent 0.45) with a 16:9 width cap so ultrawides (e.g. 3440x1080) never inflate
-- height, bounded continuously to [0.85, 1.30] with zero step discontinuities.
local function computeAutoScale(baseW: number, baseH: number, vpOverride: Vector2?, insetOverride: Vector2?, screenGui: ScreenGui?): number
    local usable = getUsableViewport(screenGui, vpOverride, insetOverride)
    local ref = runtime.AUTO_SCALE_REF
    local effW = math.min(usable.X, usable.Y * runtime.AUTO_SCALE_ASPECT_CAP)
    local ratio = math.sqrt((effW / ref.X) * (usable.Y / ref.Y))
    local raw = math.max(0.01, ratio) ^ runtime.AUTO_SCALE_EXP
    return math.clamp(math.round(raw * 100) / 100, runtime.MIN_AUTO_SCALE, runtime.MAX_AUTO_SCALE)
end
window.computeAutoScale = computeAutoScale

function window.new(framework: any, props: { [string]: any }?)
    props = props or {}
    local winTitle = tostring(props.Title or props.title or props.Name or props.name or "SubUI")
    local initialTheme = props.Theme or props.theme or "Original"
    local initialPalette = themes.resolve(initialTheme)
    local initialSize: UDim2 = props.Size or props.size or UDim2.fromOffset(980, 640)
    local toggleKey = props.ToggleKey or props.toggleKey or props.Keybind or props.keybind
    local logoInput = props.Logo or props.logo or props.Icon or props.icon or "layout-grid"
    local isCustomLogo = icons.isCustomAsset(logoInput)
    local explicitScale = props.Scale or props.scale
    local unclamped = (props.Unclamped or props.unclamped) == true
    local textSize = math.clamp(tonumber(props.TextSize or props.textSize) or 14, 11, 20)
    local preferredParent = props.Parent or props.parent
    local securityCtx = security.resolveContext(props, framework)
    local secureMode = securityCtx.enabled
    local zeroAssetMode = securityCtx.zeroAsset

    -- Preflight BEFORE touching any existing window or creating instances
    local preOk, preErr = security.preflight(securityCtx, preferredParent)
    if not preOk then
        error("[SubUI Security] " .. tostring(preErr), 2)
    end

    local slotTx = security.prepareSlot(securityCtx)
    local initScope = lifecycle.new(securityCtx)
    local screenGui: ScreenGui? = nil
    local trace = if typeof(debug) == "table" and typeof(debug.traceback) == "function"
        then debug.traceback else tostring
    local buildOk, builtOrErr = xpcall(function()
    return security.withContext(securityCtx, function()
    local isSizeObj = (typeof(initialSize) == "UDim2" or typeof(initialSize) == "table")
    local baseW = math.max(380, if isSizeObj and initialSize.X then initialSize.X.Offset else 980)
    local baseH = math.max(280, if isSizeObj and initialSize.Y then initialSize.Y.Offset else 640)
    local autoScale = typeof(explicitScale) ~= "number"
    local startScale = if autoScale then computeAutoScale(baseW, baseH) else math.clamp(explicitScale, runtime.MIN_SCALE, runtime.MAX_SCALE)

    local vp = getViewportSize()
    local startX = math.max(0, math.round(((vp.X / startScale) - baseW) * 0.5))
    local startY = math.max(0, math.round(((vp.Y / startScale) - baseH) * 0.5))

    local displayOrder = 10 + (if framework and typeof(framework._windows) == "table" then #framework._windows * 2 else 0)
    screenGui = instance.create("ScreenGui", {
        Name = if securityCtx.randomizeNames then security.randomName(16) else ("SubUI_" .. winTitle:gsub("%s+", "")),
        ResetOnSpawn = false,
        DisplayOrder = displayOrder,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }) :: ScreenGui
    security.registerContext(screenGui :: ScreenGui, securityCtx)
    security.mountGui(screenGui :: ScreenGui, securityCtx, preferredParent)

    -- Retain controls and their bindings without leaving inactive pages in
    -- the live GUI hierarchy. Both trees share one security context.
    local inactiveRoot = instance.create("Folder")
    security.registerContext(inactiveRoot, securityCtx)
    initScope:add(function()
        runtime.cancelTweensRecursive(inactiveRoot)
        security.unregisterContext(inactiveRoot)
        inactiveRoot:Destroy()
    end)

    local tb = initScope:add(themeBinder.new())
    local reg = initScope:add(registry.new())
    local layoutSignal = initScope:add(Signal.new())

    -- Window positions and sizes are both in logical units. Scale their parent
    -- so screen-space pointer deltas and persisted offsets use the same origin.
    local windowRoot = instance.create("Frame", {
        Name = "WindowRoot", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        ZIndex = 2, Parent = screenGui,
    })
    local main = instance.create("Frame", {
        Name = if securityCtx.randomizeNames then security.randomName(12) else "WindowFrame",
        Size = UDim2.fromOffset(baseW, baseH),
        Position = UDim2.fromOffset(startX, startY),
        BackgroundColor3 = initialPalette.main,
        BackgroundTransparency = style.Alpha.Window,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 2,
        Parent = windowRoot,
    })
    instance.corner(main, style.Radii.MainWindow)
    local mainStroke = instance.stroke(main, initialPalette.border, 1, 0)
    tb:bind(main, "BackgroundColor3", "main")
    tb:bind(mainStroke, "Color", "border")
    runtime.trackWindow(initScope, main)

    local uiScale = instance.create("UIScale", {
        Name = "WindowScale",
        Scale = startScale,
        Parent = windowRoot,
    }) :: UIScale

    local top = instance.create("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, TOPBAR_HEIGHT),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        BorderSizePixel = 0,
        ZIndex = 10,
        Parent = main,
    })

    local topFill = instance.create("Frame", {
        Name = "TopBarFill",
        Size = UDim2.new(1, 0, 1, 10),
        BackgroundColor3 = initialPalette.sidebar,
        BackgroundTransparency = style.Alpha.Topbar,
        BorderSizePixel = 0,
        ZIndex = 10,
        Parent = top,
    })
    instance.corner(topFill, style.Radii.MainWindow)
    tb:bind(topFill, "BackgroundColor3", "sidebar")


    local brand = instance.create("Frame", {
        Name = "Brand",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(SIDEBAR_EXPANDED, TOPBAR_HEIGHT),
        ZIndex = 11,
        Parent = top,
    })


    local brandInner = instance.create("Frame", {
        Name = "Inner",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 12,
        Parent = brand,
    })
    local brandPad = instance.padding(brandInner, 0, 0, 0, 0)

    local logoPx = if isCustomLogo then 20 else 18
    local brandIcon = icons.create(logoInput, {
        Name = "BrandIcon",
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(logoPx, logoPx),
        Position = UDim2.new(0, 12, 0.5, 0),
        ZIndex = 12,
        Parent = brandInner,
    })
    if brandIcon and not isCustomLogo then
        tb:bind(brandIcon, "ImageColor3", "accent")
    end

    local brandTitleLeft = if brandIcon then (12 + logoPx + 10) else 12
    local brandLabel = instance.create("TextLabel", {
        Name = "BrandTitle",
        Text = winTitle,
        Font = Enum.Font.GothamBold,
        TextSize = math.max(14, textSize),
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(brandTitleLeft, 0),
        Size = UDim2.new(1, -(brandTitleLeft + 44), 1, 0),
        ZIndex = 12,
        Parent = brandInner,
    })
    tb:bind(brandLabel, "TextColor3", "text")

    local topBtnDefs: { { btn: TextButton, baseXScale: number, baseXOffset: number } } = {}
    local function makeTopIconBtn(name: string, iconName: string, pos: UDim2): (TextButton, ImageLabel?)
        local btn = instance.create("TextButton", {
            Name = name,
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0, 0.5),
            Size = UDim2.fromOffset(30, 30),
            Position = UDim2.new(pos.X.Scale, pos.X.Offset, 0.5, 0),
            ZIndex = 12,
            Parent = top,
        }) :: TextButton
        instance.corner(btn, style.Radii.Control)
        table.insert(topBtnDefs, { btn = btn, baseXScale = pos.X.Scale, baseXOffset = pos.X.Offset })

        local ic = icons.create(iconName, {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            ZIndex = 13,
            Parent = btn,
        })
        if ic then
            instance.setRole(btn, "Icon", ic)
            tb:bind(ic, "ImageColor3", "muted")
        end
        return btn, ic
    end

    -- ChatGPT-style sidebar toggle hosted inside Brand so it crossfades directly over BrandIcon
    -- when collapsed and glides to the right end of the sidebar header when expanded.
    local collapseBtn = instance.create("TextButton", {
        Name = "CollapseBtn",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.new(1, -8, 0.5, 0),
        ZIndex = 14,
        Parent = brand,
    }) :: TextButton
    instance.corner(collapseBtn, style.Radii.Control)

    local collapseIcon = icons.create("panel-left", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(16, 16),
        ZIndex = 15,
        Parent = collapseBtn,
    })
    if collapseIcon then
        instance.setRole(collapseBtn, "Icon", collapseIcon)
        tb:bind(collapseIcon, "ImageColor3", "muted")
    end

    local searchWrap = instance.create("Frame", {
        Name = "SearchWrap",
        Position = UDim2.new(0, SIDEBAR_EXPANDED + 10, 0, 8),
        Size = UDim2.new(1, -(SIDEBAR_EXPANDED + 10 + RIGHT_CONTROLS_W), 0, 30),
        BackgroundColor3 = initialPalette.main,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        ZIndex = 12,
        Parent = main,
    })
    instance.corner(searchWrap, style.Radii.Input)
    tb:bind(searchWrap, "BackgroundColor3", "main")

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
        TextColor3 = tb:get("text"),
        PlaceholderColor3 = tb:get("muted"),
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
        BackgroundColor3 = initialPalette.pop,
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
        BackgroundColor3 = tb:get("accent"),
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
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = body,
    })
    local sidebarFill = instance.create("Frame", {
        Name = "SidebarFill",
        Position = UDim2.fromOffset(0, -style.Radii.MainWindow),
        Size = UDim2.new(1, style.Radii.MainWindow, 1, style.Radii.MainWindow),
        BackgroundColor3 = initialPalette.sidebar,
        BackgroundTransparency = style.Alpha.Sidebar,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = sidebar,
    })
    instance.corner(sidebarFill, style.Radii.MainWindow)
    tb:bind(sidebarFill, "BackgroundColor3", "sidebar")

    local sidebarContent = instance.create("Frame", {
        Name = "SidebarContent",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = sidebar,
    })
    instance.padding(sidebarContent, 10, 6, 8, 6)


    local nav = instance.create("ScrollingFrame", {
        Name = "Navigation",
        Size = UDim2.new(1, 0, 1, -50),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = sidebarContent,
    })
    tb:bind(nav, "ScrollBarImageColor3", "muted")
    instance.list(nav, { Padding = UDim.new(0, 3) })

    local favBtn = instance.create("TextButton", {
        Name = "Favorites_NavButton",
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = tb:get("hover"),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        LayoutOrder = 0,
        Parent = nav,
    })
    instance.corner(favBtn, style.Radii.SidebarItem)
    local favPad = instance.padding(favBtn, 0, 8, 0, 11)

    local favActiveBar = instance.create("Frame", {
        Name = "ActiveIndicator",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, -9, 0.5, 0),
        Size = UDim2.fromOffset(style.Layout.ActiveIndicatorWidth, 8),
        BackgroundColor3 = tb:get("accent"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        Parent = favBtn,
    })
    instance.corner(favActiveBar, 2)

    local favIcon = icons.create("star", {
        Name = "FavIcon",
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 2, 0.5, -8),
        ImageColor3 = tb:get("muted"),
        Parent = favBtn,
    })

    local favLabel = instance.create("TextLabel", {
        Name = "FavLabel",
        Text = "Favorites",
        Font = Enum.Font.GothamMedium,
        TextSize = textSize,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(29, 0),
        Size = UDim2.new(1, -29, 1, 0),
        Parent = favBtn,
    })

    local localPlayer = runtime.getLocalPlayer()
    local profileName = if localPlayer then (localPlayer.DisplayName or localPlayer.Name) else "[Guest]"
    local profileUserId = if localPlayer then localPlayer.UserId else 0

    local ROLE_STYLES: { [string]: { label: string, token: string, icon: string } } = {
        developer = { label = "Developer", token = "roleDeveloper", icon = "code-xml" },
        premium = { label = "Premium", token = "rolePremium", icon = "crown" },
        tester = { label = "Tester", token = "statusActive", icon = "flask-conical" },
        free = { label = "Free", token = "roleFree", icon = "user-round" },
    }
    local ROLE_ALIASES: { [string]: string } = {
        dev = "developer",
        staff = "developer",
        owner = "developer",
        vip = "premium",
        pro = "premium",
        qa = "tester",
    }
    local function resolveRoleColor(token: string, customColor: Color3?): Color3
        if customColor then return customColor end
        local pal = tb:palette()
        if pal and pal[token] then return pal[token] end
        if initialPalette[token] then return initialPalette[token] end
        return if pal and pal.muted then pal.muted else tb:get("muted")
    end
    local function resolveRoleSpec(input: any): { label: string, token: string, customColor: Color3?, color: Color3, icon: string }
        if typeof(input) == "table" then
            local base = ROLE_STYLES[string.lower(tostring(input.Base or input.base or "free"))] or ROLE_STYLES.free
            local customCol = if typeof(input.Color or input.color) == "Color3" then (input.Color or input.color) else nil
            return {
                label = tostring(input.Label or input.label or input.Title or input.title or base.label),
                token = base.token,
                customColor = customCol,
                color = resolveRoleColor(base.token, customCol),
                icon = tostring(input.Icon or input.icon or base.icon),
            }
        end
        local key = string.lower(tostring(input or "free"))
        key = ROLE_ALIASES[key] or key
        local base = ROLE_STYLES[key] or ROLE_STYLES.free
        return {
            label = base.label,
            token = base.token,
            customColor = nil,
            color = resolveRoleColor(base.token, nil),
            icon = base.icon,
        }
    end
    local rawRole: any = props.Role or props.role or props.Plan or props.plan or "Free"
    local roleMap = props.RolesByUserId or props.UserRoles or {}
    local mappedRole = roleMap[profileUserId] or roleMap[tostring(profileUserId)]
    if mappedRole ~= nil then rawRole = mappedRole end
    local roleSpec = resolveRoleSpec(rawRole)

    local profile = instance.create("Frame", {
        Name = "ProfileFooter",
        Size = UDim2.new(1, 0, 0, style.Layout.ProfileHeight),
        Position = UDim2.new(0, 0, 1, -style.Layout.ProfileHeight),
        BackgroundTransparency = 1,
        Parent = sidebarContent,
    })
    instance.padding(profile, 6, 2, 2, 2)

    local avatar = instance.create("Frame", {
        Name = "Avatar",
        Size = UDim2.fromOffset(36, 36),
        Position = UDim2.new(0, 0, 0.5, -18),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = profile,
    })
    instance.corner(avatar, 18)
    tb:bind(avatar, "BackgroundColor3", "input")

    local avatarIcon = icons.create("user", {
        Name = "AvatarIcon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(18, 18),
        Parent = avatar,
    })
    if avatarIcon then
        tb:bind(avatarIcon, "ImageColor3", "text")
    end

    local avatarImage = instance.create("ImageLabel", {
        Name = "AvatarImage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Crop,
        Image = "",
        Visible = false,
        ZIndex = 2,
        Parent = avatar,
    }) :: ImageLabel
    instance.corner(avatarImage, 18)

    local privacyOn = props.PrivacyMode == true or props.privacy == true
    local hasAvatarThumb = false
    if not zeroAssetMode and profileUserId and profileUserId > 0 then
        local playersSvc = runtime.Players
        if playersSvc and typeof((playersSvc :: any).GetUserThumbnailAsync) == "function" then
            task.spawn(function()
                local okThumb, thumbUrl, isReady = pcall(function()
                    return (playersSvc :: any):GetUserThumbnailAsync(
                        profileUserId,
                        Enum.ThumbnailType.HeadShot,
                        Enum.ThumbnailSize.Size100x100
                    )
                end)
                if okThumb and isReady and typeof(thumbUrl) == "string" and thumbUrl ~= "" and avatarImage.Parent then
                    avatarImage.Image = thumbUrl
                    hasAvatarThumb = true
                    if not privacyOn then
                        avatarImage.Visible = true
                        if avatarIcon then avatarIcon.Visible = false end
                    end
                end
            end)
        end
    end

    local identityHolder = instance.create("Frame", {
        Name = "Identity",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(44, 0),
        Size = UDim2.new(1, -44, 1, 0),
        ClipsDescendants = true,
        Parent = profile,
    })

    local identityStack = instance.create("Frame", {
        Name = "IdentityStack",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        Parent = identityHolder,
    })
    instance.list(identityStack, {
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 1.5),
    })

    local nameRow = instance.create("Frame", {
        Name = "NameRow",
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        Parent = identityStack,
    })
    instance.list(nameRow, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 5),
    })

    local nameLine = instance.create("TextLabel", {
        Name = "Username",
        Text = profileName,
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 18),
        LayoutOrder = 1,
        Parent = nameRow,
    }) :: TextLabel
    instance.create("UISizeConstraint", {
        MaxSize = Vector2.new(88, 18),
        Parent = nameLine,
    })
    tb:bind(nameLine, "TextColor3", "text")

    local privacyBtn = instance.create("TextButton", {
        Name = "PrivacyToggle",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(14, 14),
        LayoutOrder = 2,
        Parent = nameRow,
    }) :: TextButton
    local privacyIcon = icons.create("eye", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12),
        Parent = privacyBtn,
    })
    if privacyIcon then
        tb:bind(privacyIcon, "ImageColor3", "muted")
    end

    local roleRow = instance.create("Frame", {
        Name = "RoleRow",
        Size = UDim2.new(1, 0, 0, 14),
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Parent = identityStack,
    })
    instance.list(roleRow, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
    })

    local roleIcon = icons.create(roleSpec.icon, {
        Name = "RoleIcon",
        Size = UDim2.fromOffset(11, 11),
        ImageColor3 = roleSpec.color,
        LayoutOrder = 1,
        Parent = roleRow,
    })
    if roleIcon and roleIcon:IsA("TextLabel") then
        roleIcon.TextColor3 = roleSpec.color
    end

    local roleLabel = instance.create("TextLabel", {
        Name = "RoleLabel",
        Text = roleSpec.label,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = roleSpec.color,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -15, 0, 14),
        LayoutOrder = 2,
        Parent = roleRow,
    })

    local function applyRoleColor()
        local c = resolveRoleColor(roleSpec.token, roleSpec.customColor)
        roleSpec.color = c
        roleLabel.TextColor3 = c
        if roleIcon then
            if roleIcon:IsA("TextLabel") then
                roleIcon.TextColor3 = c
            elseif roleIcon:IsA("ImageLabel") then
                roleIcon.ImageColor3 = c
            end
        end
    end
    local function applyRoleSpec(specInput: any)
        roleSpec = resolveRoleSpec(specInput)
        roleLabel.Text = roleSpec.label
        if roleIcon then
            icons.setIcon(roleIcon, roleSpec.icon)
        end
        applyRoleColor()
    end
    initScope:add(tb:onChange(applyRoleColor))

    local function applyPrivacyState(masked: boolean)
        privacyOn = masked
        if masked then
            nameLine.Text = string.rep("•", math.clamp(#profileName, 4, 8))
            if privacyIcon then icons.setIcon(privacyIcon, "eye-off") end
            avatarImage.Visible = false
            if avatarIcon then avatarIcon.Visible = true end
        else
            nameLine.Text = profileName
            if privacyIcon then icons.setIcon(privacyIcon, "eye") end
            if hasAvatarThumb then
                avatarImage.Visible = true
                if avatarIcon then avatarIcon.Visible = false end
            else
                avatarImage.Visible = false
                if avatarIcon then avatarIcon.Visible = true end
            end
        end
    end
    applyPrivacyState(privacyOn)

    privacyBtn.MouseButton1Click:Connect(function()
        applyPrivacyState(not privacyOn)
    end)

    local contentArea = instance.create("Frame", {
        Name = "ContentArea",
        Size = UDim2.new(1, -SIDEBAR_EXPANDED, 1, 0),
        Position = UDim2.fromOffset(SIDEBAR_EXPANDED, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = body,
    })

    local sidebarCornerFill = instance.create("Frame", {
        Name = "SidebarCornerFill",
        Size = UDim2.fromOffset(style.Radii.Workspace, style.Radii.Workspace),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = initialPalette.sidebar,
        BackgroundTransparency = style.Alpha.Sidebar,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = contentArea,
    })
    tb:bind(sidebarCornerFill, "BackgroundColor3", "sidebar")

    local workspaceSurface = instance.create("Frame", {
        Name = "WorkspaceSurface",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = initialPalette.main,
        BorderSizePixel = 0,
        ZIndex = 1,
        Parent = contentArea,
    })
    instance.corner(workspaceSurface, style.Radii.Workspace)
    tb:bind(workspaceSurface, "BackgroundColor3", "main")

    for _, corner in ipairs({
        { Name = "TopRight", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0) },
        { Name = "BottomLeft", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0) },
    }) do
        local squareCorner = instance.create("Frame", {
            Name = "WorkspaceSquare" .. corner.Name,
            AnchorPoint = corner.AnchorPoint,
            Position = corner.Position,
            Size = UDim2.fromOffset(style.Radii.Workspace, style.Radii.Workspace),
            BackgroundColor3 = initialPalette.main,
            BorderSizePixel = 0,
            ZIndex = 1,
            Parent = contentArea,
        })
        tb:bind(squareCorner, "BackgroundColor3", "main")
    end

    local bottomRightClip = instance.create("Frame", {
        Name = "WorkspaceSquareBottomRight",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 0, 1, 0),
        Size = UDim2.fromOffset(style.Radii.Workspace, style.Radii.Workspace),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 1,
        Parent = contentArea,
    })
    local bottomRightFill = instance.create("Frame", {
        Name = "BottomRightFill",
        Position = UDim2.fromOffset(-style.Radii.MainWindow, -style.Radii.MainWindow),
        Size = UDim2.new(1, style.Radii.MainWindow, 1, style.Radii.MainWindow),
        BackgroundColor3 = initialPalette.main,
        BorderSizePixel = 0,
        ZIndex = 1,
        Parent = bottomRightClip,
    })
    instance.corner(bottomRightFill, style.Radii.MainWindow)
    tb:bind(bottomRightFill, "BackgroundColor3", "main")

    local MOUNTAIN_ASPECT = mountainData.ASPECT
    local MOUNTAIN_MAX_HEIGHT_RATIO = 0.55
    local rawMountainAsset = if props.MountainBackground ~= nil
        then props.MountainBackground
        elseif props.mountainBackground ~= nil then props.mountainBackground
        else style.Assets.MountainBackground
    local mountainAsset = ""
    if typeof(rawMountainAsset) == "string" and rawMountainAsset ~= "" then
        local localUri = security.resolveCustomAsset(rawMountainAsset, true)
        if localUri then
            mountainAsset = localUri
        elseif not zeroAssetMode and string.match(rawMountainAsset, "^rbxassetid://%d+$") then
            mountainAsset = rawMountainAsset
        end
    else
        mountainAsset = mountainData.resolve(security, storage)
    end

    local mountainLayer = instance.create("Frame", {
        Name = "MountainLayer",
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Active = false,
        Selectable = false,
        ZIndex = 2,
        Parent = contentArea,
    })
    local mountainImage = instance.create("ImageLabel", {
        Name = "MountainImage",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.fromScale(1, 1),
        Size = UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = false,
        Selectable = false,
        ScaleType = Enum.ScaleType.Stretch,
        Image = mountainAsset,
        ImageColor3 = initialPalette.muted,
        ImageTransparency = if initialPalette.isLight == true then 0.52 else 0.35,
        Visible = mountainAsset ~= "",
        ZIndex = 2,
        Parent = mountainLayer,
    })
    instance.setRole(contentArea, "MountainLayer", mountainLayer)
    instance.setRole(mountainLayer, "MountainImage", mountainImage)
    tb:bind(mountainImage, "ImageColor3", "muted")
    local function applyMountainTheme(palette: { [string]: any }?)
        mountainImage.ImageTransparency = if palette ~= nil and palette.isLight == true then 0.52 else 0.35
    end
    applyMountainTheme(initialPalette)
    initScope:add(tb:onChange(applyMountainTheme))

    local favPage = instance.create("ScrollingFrame", {
        Name = "Favorites_Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        ZIndex = 3,
        Parent = inactiveRoot,
    })
    tb:bind(favPage, "ScrollBarImageColor3", "muted")
    instance.padding(favPage, style.Layout.PagePadding, style.Layout.PagePadding, style.Layout.PagePadding, style.Layout.PagePadding)
    instance.list(favPage, { Padding = UDim.new(0, 12) })

    local resizeGrip = instance.create("TextButton", {
        AutoButtonColor = false,
        Name = "ResizeGrip",
        Text = "",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.zero,
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.fromOffset(0, 0),
        ZIndex = 100,
        Parent = screenGui,
    })
    -- One cubic arc in screen pixels, separated from the window by a 3px gap.
    -- The hitbox stays fixed while UIScale changes only the visible radius.
    local resizeCurve, redrawCurve
    local opacityKey = "GroupTransparency"
    local curveStroke, curveGap = 2.2, 3
    if Path2DControlPoint then
        local group
        local ok = pcall(function()
            group = instance.create("CanvasGroup", {
                BackgroundTransparency = 1, GroupTransparency = 0.5,
                Size = UDim2.fromScale(1, 1), ZIndex = 101, Parent = resizeGrip,
            })
            local path = instance.create("Path2D", {
                Color3 = tb:get("muted"), Thickness = curveStroke, Visible = true,
                Closed = false, ZIndex = 102, Parent = group,
            })
            local function cap()
                local dot = instance.create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(curveStroke / 28, curveStroke / 28),
                    BackgroundColor3 = tb:get("muted"), ZIndex = 102, Parent = group,
                })
                instance.corner(dot, 1)
                tb:bind(dot, "BackgroundColor3", "muted")
                return dot
            end
            local a, b = cap(), cap()
            local function point(x, y) return UDim2.fromScale(x / 28, y / 28) end
            local function draw(radius)
                local halfAngle = math.asin(9.5 / (math.sqrt(2) * radius))
                local angle = math.pi / 4 - halfAngle
                local c, s = math.cos(angle), math.sin(angle)
                local offset = 14 - radius / math.sqrt(2)
                local high, low = offset + c * radius, offset + s * radius
                local arm = 4 * radius / 3 * math.tan(halfAngle / 2)
                a.Position, b.Position = point(high, low), point(low, high)
                path:SetControlPoints({
                    Path2DControlPoint.new(a.Position, point(0, 0), point(-s * arm, c * arm)),
                    Path2DControlPoint.new(b.Position, point(c * arm, -s * arm), point(0, 0)),
                })
            end
            draw(math.max(6, style.Radii.MainWindow * startScale + curveGap + curveStroke / 2))
            tb:bind(path, "Color3", "muted")
            resizeCurve, redrawCurve = group, draw
        end)
        if not ok and group then group:Destroy() end
    end
    if not resizeCurve then
        opacityKey = "TextTransparency"
        resizeCurve = instance.create("TextLabel", {
            Name = "ResizeCurve", Text = "◜", Font = Enum.Font.Gotham,
            TextSize = 12, TextColor3 = tb:get("muted"), TextTransparency = 0.5,
            BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12),
            Position = UDim2.fromOffset(8, 8), Rotation = 180, ZIndex = 101, Parent = resizeGrip,
        })
        tb:bind(resizeCurve, "TextColor3", "muted")
    end
    instance.setRole(resizeGrip, "ResizeCurve", resizeCurve)

    local PILL_H = 32
    local PILL_RADIUS = 16
    local PILL_TOUCH_H = 44
    local titleBounds = runtime.getTextSize(winTitle, 12, Enum.Font.GothamBold, Vector2.new(400, PILL_H))
    local pillTextW = if titleBounds and titleBounds.X > 0 then titleBounds.X else (#winTitle * 7.2)
    local pillW = math.clamp(math.ceil(pillTextW + 14 + 14 + 10 + 10 + 12 + 14), 116, 240)

    local reopen = instance.create("TextButton", {
        Name = if secureMode then runtime.randomName(12) else "ReopenPill",
        Text = "",
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(pillW, PILL_H),
        Position = UDim2.new(0.5, 0, 0, 18),
        Visible = false,
        ZIndex = 90,
        Parent = screenGui,
    }) :: TextButton

    -- Soft ambient drop shadow (ZeroAsset-safe: 6x 1px Gaussian-like steps, ~30% peak, 2px offset)
    local shadowLayers = {
        { name = "Shadow1", spread = 6, tr = 0.975, z = 84 },
        { name = "Shadow2", spread = 5, tr = 0.965, z = 85 },
        { name = "Shadow3", spread = 4, tr = 0.955, z = 86 },
        { name = "Shadow4", spread = 3, tr = 0.94, z = 87 },
        { name = "Shadow5", spread = 2, tr = 0.92, z = 88 },
        { name = "Shadow6", spread = 1, tr = 0.90, z = 89 },
    }
    for _, layer in ipairs(shadowLayers) do
        local sh = instance.create("Frame", {
            Name = layer.name,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 2),
            Size = UDim2.new(1, layer.spread * 2, 0, PILL_H + layer.spread * 2),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = layer.tr,
            BorderSizePixel = 0,
            Active = false,
            ZIndex = layer.z,
            Parent = reopen,
        }) :: Frame
        pcall(function() (sh :: any).Interactable = false end)
        instance.corner(sh, PILL_RADIUS + layer.spread)
    end

    local reopenSurface = instance.create("Frame", {
        Name = "Surface",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 0, 0, PILL_H),
        BackgroundColor3 = tb:get("pop"),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Active = false,
        ZIndex = 90,
        Parent = reopen,
    }) :: Frame
    pcall(function() (reopenSurface :: any).Interactable = false end)
    instance.corner(reopenSurface, PILL_RADIUS)
    tb:bind(reopenSurface, "BackgroundColor3", "pop")

    local reopenScale = instance.create("UIScale", {
        Name = "ReopenScale",
        Scale = 1,
        Parent = reopen,
    }) :: UIScale

    local reopenLead = icons.create(logoInput, {
        Name = "LeadIcon",
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 14, 0.5, 0),
        Active = false,
        ZIndex = 91,
        Parent = reopenSurface,
    })
    if reopenLead then
        pcall(function() (reopenLead :: any).Interactable = false end)
        if not isCustomLogo then tb:bind(reopenLead, "ImageColor3", "text") end
    end

    local reopenLabel = instance.create("TextLabel", {
        Name = "Title",
        Text = winTitle,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Active = false,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 38, 0.5, 0),
        Size = UDim2.new(1, -74, 1, 0),
        ZIndex = 91,
        Parent = reopenSurface,
    })
    pcall(function() (reopenLabel :: any).Interactable = false end)
    tb:bind(reopenLabel, "TextColor3", "text")

    local reopenMax = icons.create("maximize-2", {
        Name = "RestoreIcon",
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.new(1, -14, 0.5, 0),
        Active = false,
        ZIndex = 91,
        Parent = reopenSurface,
    })
    if reopenMax then
        pcall(function() (reopenMax :: any).Interactable = false end)
        tb:bind(reopenMax, "ImageColor3", "muted")
    end

    local overlayRoot = instance.create("Frame", {
        Name = if securityCtx.randomizeNames then security.randomName(12) else "OverlayRoot",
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
    local function syncScaleGeometry(actual: number)
        if overlayScale.Scale ~= actual then overlayScale.Scale = actual end
        local inverse = 1 / actual
        if overlayRoot.Size.X.Scale ~= inverse or overlayRoot.Size.Y.Scale ~= inverse then
            overlayRoot.Size = UDim2.fromScale(inverse, inverse)
        end
    end
    syncScaleGeometry(startScale)
    -- Drive all top-bar geometry from the animated sidebar width, including
    -- the narrow layout where a fully expanded brand would cover the input.
    local function alignHeader()
        local side = sidebar.Size.X.Offset
        local reserved = RIGHT_CONTROLS_W + 10 + 100 -- gutter and minimum search width
        local headerW = math.clamp(main.Size.X.Offset - reserved, SIDEBAR_COLLAPSED, math.max(side, SIDEBAR_COLLAPSED))
        if brand.Size.X.Offset ~= headerW then
            brand.Size = UDim2.fromOffset(headerW, TOPBAR_HEIGHT)
            searchWrap.Position = UDim2.fromOffset(headerW + 10, 8)
            searchWrap.Size = UDim2.new(1, -(headerW + 10 + RIGHT_CONTROLS_W), 0, 30)
        end
        if contentArea.Position.X.Offset ~= side then
            contentArea.Position = UDim2.fromOffset(side, 0)
            contentArea.Size = UDim2.new(1, -side, 1, 0)
        end
        local paneW = math.max(0, main.Size.X.Offset - side)
        local paneH = math.max(0, main.Size.Y.Offset - TOPBAR_HEIGHT)
        local nextH = math.round(math.min(paneW / MOUNTAIN_ASPECT, paneH * MOUNTAIN_MAX_HEIGHT_RATIO))
        if mountainImage.Size.X.Scale ~= 1 or mountainImage.Size.Y.Offset ~= nextH then
            mountainImage.Size = UDim2.new(1, 0, 0, nextH)
        end
    end
    brand.ClipsDescendants = true
    initScope:connect(sidebar:GetPropertyChangedSignal("Size"), alignHeader)
    initScope:connect(main:GetPropertyChangedSignal("Size"), alignHeader)
    alignHeader()
    searchPop.Parent = overlayRoot
    -- Keep the input in the window's UIScale and layout coordinate space.
    -- Only the popup belongs to the screen-space overlay.
    initScope:connect(searchWrap.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if main.Visible and searchWrap.Interactable ~= false and not searchBox:IsFocused() then searchBox:CaptureFocus() end
    end)
    instance.shadow(searchPop, 24, 0.48, overlayRoot)

    local self = setmetatable({
        _framework = framework,
        _scope = initScope,
        _destroyed = false,
        _capturingKey = false,
        _gui = screenGui,
        _mainFrame = main,
        _docks = {},
        _uiScale = uiScale,
        _overlayScale = overlayScale,
        _resizeGrip = resizeGrip,
        _defaultW = baseW,
        _defaultH = baseH,
        _baseW = baseW,
        _baseH = baseH,
        _autoScale = autoScale,
        _unclamped = unclamped,
        _scale = startScale,
        _textSize = textSize,
        _reopenBtn = reopen,
        _reopenSurface = reopenSurface,
        _reopenPillW = pillW,
        _reopenPillH = PILL_H,
        _reopenTouchH = PILL_TOUCH_H,
        _reopenScale = reopenScale,
        _reopenCentered = true,
        _reopenRelPos = nil :: { rx: number, ry: number }?,
        _overlayRoot = overlayRoot,
        _syncScaleGeometry = syncScaleGeometry,
        _brand = brand,
        _brandPad = brandPad,
        _brandIcon = brandIcon,
        _logoPx = logoPx,
        _brandLabel = brandLabel,
        _collapseBtn = collapseBtn,
        _collapseIcon = collapseIcon,
        _searchWrap = searchWrap,
        _searchIcon = searchIcon,
        _searchBox = searchBox,
        _settingsButton = settingsBtn,
        _updateButton = updateBtn,
        _updatesData = props.Updates or props.updates,
        _commands = {},
        _searchClearBtn = searchClearBtn,
        _searchPop = searchPop,
        _sidebar = sidebar,
        _applyRole = applyRoleSpec,
        _profileUserId = profileUserId,
        _getRoleSpec = function()
            roleSpec.color = resolveRoleColor(roleSpec.token, roleSpec.customColor)
            return roleSpec
        end,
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
        _mountainLayer = mountainLayer,
        _mountainImage = mountainImage,
        _windowRoot = windowRoot,
        _inactiveRoot = inactiveRoot,
        _themeBinder = tb,
        _registry = reg,
        _apiFlags = {},
        _apiRows = setmetatable({}, {__mode="k"}),
        _strictComponents = true,
        _layoutSignal = layoutSignal,
        _motionSignal = initScope:add(Signal.new()),
        _tabs = {},
        _categories = {},
        _connections = {} :: { RBXScriptConnection },
        _controlEntries = {} :: { any },
        _entriesByFlag = {} :: { [string]: any },
        _recentSearches = {} :: { any },
        _searchRevision = 0,
        _pins = {} :: { [string]: boolean },
        _profiles = {} :: { [string]: any },
        _profile = "Default",
        _keybinds = {} :: { any },
        _pendingSelectedTab = nil :: string?,
        _pendingCategories = {} :: { [string]: boolean },
        _themeName = if typeof(initialTheme) == "table" then "Custom" else initialPalette.name,
        _density = "Standard",
        _collapsed = false,
        _collapsedAuto = false,
        _collapseHovered = false,
        _collapseRev = 0,
        _sidebarWideState = nil :: boolean?,
        _touch = false,
        _animations = props.Animations ~= false and props.animations ~= false,
        Unloaded = false,
        Flags = setmetatable({}, {
            __index = function(_, key: string)
                return reg:get(key)
            end,
            __newindex = function(_, key: string, val: any)
                reg:set(key, val)
            end,
        }),
        _state = "initializing",
        _detached = false,
        _security = securityCtx,
        _slotTx = slotTx,
        _secureMode = secureMode,
        _zeroAsset = zeroAssetMode,
        _navOrderCounter = 1,
        _diagnostics = {} :: { any },
    }, window)
    runtime._setMotion(self._animations, self._gui)
    runtime._setMotion(self._animations, inactiveRoot)

    for _, btn in ipairs({ updateBtn, settingsBtn, minBtn, hideBtn }) do
        instance.attachHover(btn, tb, "transparent", "hover", nil, runtime, function()
            return self._animations
        end)
    end

    local SIDEBAR_TOGGLE_TWEEN = TweenInfo.new(0.21, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local function setIconAlpha(inst: any, alpha: number, anim: boolean)
        if not inst then return end
        local prop = if inst:IsA("TextLabel") then "TextTransparency" else "ImageTransparency"
        runtime.tween(inst, SIDEBAR_TOGGLE_TWEEN, { [prop] = alpha }, anim)
    end
    local function setIconColor(inst: any, color: Color3, anim: boolean)
        if not inst then return end
        local prop = if inst:IsA("TextLabel") then "TextColor3" else "ImageColor3"
        runtime.tween(inst, SIDEBAR_TOGGLE_TWEEN, { [prop] = color }, anim)
    end
    local function paintCollapseState(animated: boolean)
        local anim = animated and self._animations == true
        local hovered = self._collapseHovered == true
        local collapsedNow = self._collapsed == true
        local showToggle = (not collapsedNow) or hovered
        local showLogo = (not collapsedNow) or (not hovered)

        runtime.tween(collapseBtn, SIDEBAR_TOGGLE_TWEEN, {
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = if hovered then 0 else 1,
        }, anim)
        setIconAlpha(collapseIcon, if showToggle then 0 else 1, anim)
        setIconColor(collapseIcon, if hovered then tb:get("text") else tb:get("muted"), anim)
        if brandIcon then
            brandIcon.Visible = true
            setIconAlpha(brandIcon, if showLogo then 0 else 1, anim)
            if not isCustomLogo then
                setIconColor(brandIcon, tb:get("accent"), anim)
            end
        end
    end
    self._paintCollapseState = paintCollapseState
    paintCollapseState(false)

    collapseBtn.MouseEnter:Connect(function()
        self._collapseHovered = true
        paintCollapseState(true)
    end)
    collapseBtn.MouseLeave:Connect(function()
        self._collapseHovered = false
        paintCollapseState(true)
    end)
    initScope:add(tb:onChange(function()
        paintCollapseState(false)
    end))

    local popMgr = initScope:add(popover.new(self))
    local tipMgr = initScope:add(tooltip.new(self))
    local notifStack = initScope:add(notification.new(screenGui, tb, function()
        return self._animations
    end))
    self._panelManager = initScope:add(panelManager.new(self))
    self._popover = popMgr
    self._tooltip = tipMgr
    self._notification = notifStack

    local function isDefaultCentered(pos: UDim2): boolean
        return math.abs(pos.X.Scale - 0.5) < 1e-4 and pos.X.Offset == 0
            and pos.Y.Scale == 0 and pos.Y.Offset == 18
    end

    local function syncReopenRelative(vp: Vector2, x: number, y: number)
        self._reopenRelPos = {
            rx = math.clamp(x / math.max(1, vp.X), 0, 1),
            ry = math.clamp(y / math.max(1, vp.Y), 0, 1),
        }
    end

    local function clampRestore(fromViewportChange: boolean?)
        local vp = runtime.getViewportSize()
        local pos, size = reopen.Position, reopen.Size
        local half = size.X.Offset * 0.5
        local maxY = math.max(0, vp.Y - size.Y.Offset)
        local minX = math.min(half, vp.X * 0.5)
        local maxX = math.max(vp.X * 0.5, vp.X - half)

        if self._reopenCentered and isDefaultCentered(pos) then
            local clampedY = math.clamp(18, 0, maxY)
            if clampedY ~= pos.Y.Offset then
                reopen.Position = UDim2.new(0.5, 0, 0, math.round(clampedY))
            end
            return
        end

        self._reopenCentered = false
        local rawX: number
        local rawY: number
        if fromViewportChange and self._reopenRelPos then
            rawX = self._reopenRelPos.rx * vp.X
            rawY = self._reopenRelPos.ry * vp.Y
        else
            rawX = vp.X * pos.X.Scale + pos.X.Offset
            rawY = vp.Y * pos.Y.Scale + pos.Y.Offset
        end
        local x = math.round(math.clamp(rawX, minX, maxX))
        local y = math.round(math.clamp(rawY, 0, maxY))
        reopen.Position = UDim2.fromOffset(x, y)
        if not fromViewportChange then
            syncReopenRelative(vp, x, y)
        end
    end
    self._clampRestore = clampRestore
    local lastRadius
    local function alignResizeGrip()
        if self._batchingScale or not resizeGrip.Parent then return end
        local visible = not self._touch and main.Visible
        if resizeGrip.Visible ~= visible then resizeGrip.Visible = visible end
        if not visible then return end
        local p, size, origin = main.AbsolutePosition, main.AbsoluteSize, overlayRoot.AbsolutePosition
        local radius = style.Radii.MainWindow * uiScale.Scale
        local curveRadius = math.max(6, radius + curveGap + curveStroke / 2)
        local inset = math.max(14, radius - curveRadius / math.sqrt(2) + 14)
        if redrawCurve and radius ~= lastRadius then
            lastRadius = radius
            redrawCurve(curveRadius)
            local subPixel = (math.round(inset) - inset) / 28
            resizeCurve.Position = UDim2.fromScale(subPixel, subPixel)
        end
        local x = math.round(p.X + size.X - origin.X - inset)
        local y = math.round(p.Y + size.Y - origin.Y - inset)
        if resizeGrip.Position.X.Offset ~= x or resizeGrip.Position.Y.Offset ~= y then
            resizeGrip.Position = UDim2.fromOffset(x, y)
        end
    end
    self._alignResizeGrip = alignResizeGrip
    initScope:connect(main:GetPropertyChangedSignal("AbsolutePosition"), alignResizeGrip)
    initScope:connect(main:GetPropertyChangedSignal("AbsoluteSize"), alignResizeGrip)
    initScope:connect(main:GetPropertyChangedSignal("Visible"), alignResizeGrip)
    initScope:connect(overlayRoot:GetPropertyChangedSignal("AbsolutePosition"), alignResizeGrip)
    initScope:connect(uiScale:GetPropertyChangedSignal("Scale"), alignResizeGrip)
    local hoveringGrip, draggingGrip = false, false
    local function syncGripOpacity()
        if not resizeGrip.Parent then return end
        local emphasized = hoveringGrip or draggingGrip
        runtime.tween(resizeCurve, runtime.Presets.Fast, { [opacityKey] = if emphasized then 0 else 0.5 }, self._animations)
    end
    local function paintGrip(hover)
        if hoveringGrip == hover then return end
        hoveringGrip = hover
        syncGripOpacity()
    end
    initScope:connect(resizeGrip.MouseEnter, function() paintGrip(true) end)
    initScope:connect(resizeGrip.MouseLeave, function() paintGrip(false) end)
    initScope:connect(resizeGrip:GetPropertyChangedSignal("Visible"), function()
        if not resizeGrip.Visible then paintGrip(false) end
    end)
    alignResizeGrip()
    clampRestore()
    local ws = runtime.Workspace
    self._vpConn = nil
    self._camConn = nil
    initScope:add(function()
        if self._vpConn then self._vpConn:Disconnect(); self._vpConn = nil end
        if self._camConn then self._camConn:Disconnect(); self._camConn = nil end
    end)
    local lastViewport = vp
    local function syncResponsiveCollapse(vpX: number)
        local shouldStayWide = layoutEngine.atBreakpoint(vpX, COLLAPSE_BREAKPOINT, self._sidebarWideState)
        if shouldStayWide == self._sidebarWideState then return end
        self._sidebarWideState = shouldStayWide
        if not shouldStayWide and not self._collapsed then
            self._collapsedAuto = true
            self:SetCollapsed(true, true)
        elseif shouldStayWide and self._collapsedAuto then
            self._collapsedAuto = false
            self:SetCollapsed(false, true)
        end
    end
    local function onViewportChanged()
        if self._destroyed then return end
        local viewport = runtime.tryViewportSize()
        if not viewport or (viewport.X == lastViewport.X and viewport.Y == lastViewport.Y) then return end
        lastViewport = viewport
        if self._stopPillDrag then self._stopPillDrag(false) end
        clampRestore(true)
        if self._stopGesture then self._stopGesture() end
        syncResponsiveCollapse(viewport.X)
        self:_applyScale(if self._autoScale then nil else self._scale, nil, true)
        if self._tabs then
            for _, t in ipairs(self._tabs) do
                if t._selected and t.Reflow then t:Reflow(); break end
            end
        end
        self._panelManager:Reflow()
        self._notification:ReflowViewport()
        self._popover:Reflow()
        if self._searchPortal and self._searchPortal.Reflow then self._searchPortal:Reflow() end
        if self._focusNavigator and self._focusNavigator._syncRingBounds then self._focusNavigator:_syncRingBounds() end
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

    syncResponsiveCollapse(vp.X)

    local function beginGesture(stop)
        self._stopGesture = stop
        runtime.cancelTweens(uiScale)
        if uiScale.Scale ~= self._scale then uiScale.Scale = self._scale end
    end
    local dragOpts = {
        onGesture = beginGesture,
        onCancel = function() self._stopGesture = nil end,
        scaleFn = function() return self._scale end,
        animationsFn = function() return self._animations end,
        unclampedFn = function() return self._unclamped == true end,
        canStart = function() return not self._stopGesture and instance.isInteractive(brand) and popMgr:CanInteract(brand) end,
        onEnd = function()
            self._stopGesture = nil
            self._windowDock = nil
            self._freePosition = nil
            if not self._unclamped then
                local viewport = runtime.getViewportSize()
                local function snap(x, limit)
                    for _, stop in ipairs({0, limit, limit / 2}) do
                        if math.abs(stop - x) <= 10 then return math.round(stop) end
                    end
                    return x
                end
                main.Position = UDim2.fromOffset(snap(main.Position.X.Offset, viewport.X / self._scale - main.Size.X.Offset),
                    snap(main.Position.Y.Offset, viewport.Y / self._scale - main.Size.Y.Offset))
            end
            if self._configManager then self._configManager:MarkDirty() end
        end,
    }
    local cleanupBrandDrag = initScope:add(drag.makeDraggable(brand, main, dragOpts))
    local cleanupTopDrag = initScope:add(drag.makeDraggable(topFill, main, dragOpts))
    self._cleanupDrag = function()
        pcall(cleanupBrandDrag)
        pcall(cleanupTopDrag)
    end
    local function bindCorner(grip, left, top, resizeX, resizeY)
        return initScope:add(drag.makeResizable(grip, main, Vector2.new(380, 280), {
            left = left, top = top, resizeX = resizeX, resizeY = resizeY,
            scaleFn = function() return self._scale end,
            animationsFn = function() return self._animations end,
            canStart = function()
                return not self._stopGesture and not self._touch and main.Visible
                    and instance.isInteractive(grip) and popMgr:CanInteract(grip)
            end,
            onGesture = function(stop)
                beginGesture(stop)
                if grip == resizeGrip then draggingGrip = true; syncGripOpacity() end
            end,
            onCancel = function()
                self._stopGesture = nil
                if grip == resizeGrip then draggingGrip = false; syncGripOpacity() end
            end,
            onResize = function()
                -- Defer full detached panel reflow until resize completes.
            end,
            onEnd = function()
                self._stopGesture = nil
                if grip == resizeGrip then draggingGrip = false; syncGripOpacity() end
                if self._destroyed then return end
                if resizeX ~= false then self._baseW = math.max(380, main.Size.X.Offset) end
                if resizeY ~= false then self._baseH = math.max(280, main.Size.Y.Offset) end
                if self._windowDock then
                    local edge = self._windowDock
                    local vpNow = runtime.getViewportSize()
                    local sc = math.max(0.5, self._scale or 1)
                    local vw, vh = vpNow.X / sc, vpNow.Y / sc
                    local w, h = main.Size.X.Offset, main.Size.Y.Offset
                    local px, py = main.Position.X.Offset, main.Position.Y.Offset
                    local aligned = if edge == "Left" then math.abs(px) <= 1
                        elseif edge == "Right" then math.abs(px - (vw - w)) <= 1
                        elseif edge == "Top" then math.abs(py) <= 1
                        elseif edge == "Bottom" then math.abs(py - (vh - h)) <= 1
                        elseif edge == "Center" then math.abs(px - (vw - w) / 2) <= 1 and math.abs(py - (vh - h) / 2) <= 1
                        else false
                    if not aligned then
                        self._windowDock = nil
                        self._freePosition = nil
                    end
                end
                if next(self._panelManager._panels) then self._panelManager:Reflow() end
                if self._configManager then self._configManager:MarkDirty() end
            end,
        }))
    end
    self._cleanupResize = bindCorner(resizeGrip, false, false)
    local cornerGrips: { { btn: TextButton, left: boolean, top: boolean } } = {}
    for _, corner in ipairs({"NW", "NE", "SW"}) do
        local left, top = corner ~= "NE", corner ~= "SW"
        local gSz = 14
        local grip = instance.create("TextButton", {
            Name = "ResizeGrip" .. corner, Text = "", BackgroundTransparency = 1,
            Size = UDim2.fromOffset(gSz, gSz), ZIndex = 20, Parent = main,
            Position = UDim2.new(if left then 0 else 1, if left then 0 else -gSz, if top then 0 else 1, if top then 0 else -gSz),
        }) :: TextButton
        bindCorner(grip, left, top)
        table.insert(cornerGrips, { btn = grip, left = left, top = top })
    end
    self._cornerResizeGrips = cornerGrips
    local edgeGrips = {}
    for _, edge in ipairs({"N", "S", "E", "W"}) do
        local horizontalEdge = edge == "N" or edge == "S"
        local edgeGrip = instance.create("TextButton", {
            Name = "ResizeEdge" .. edge, Text = "", BackgroundTransparency = 1,
            Size = if horizontalEdge then UDim2.new(1, -28, 0, 5) else UDim2.new(0, 5, 1, -28),
            Position = if edge == "N" then UDim2.new(0, 14, 0, 0)
                elseif edge == "S" then UDim2.new(0, 14, 1, -5)
                elseif edge == "E" then UDim2.new(1, -5, 0, 14)
                else UDim2.new(0, 0, 0, 14),
            ZIndex = 19, Parent = main,
        }) :: TextButton
        bindCorner(edgeGrip, edge == "W", edge == "N", not horizontalEdge, horizontalEdge)
        table.insert(edgeGrips, edgeGrip)
    end
    self._edgeResizeGrips = edgeGrips

    self._topbarButtons = { collapseBtn, updateBtn, settingsBtn, minBtn, hideBtn }
    self._topBtnDefs = topBtnDefs
    instance.connectClick(collapseBtn, function() self:SetCollapsed(not self._collapsed) end)
    instance.connectClick(settingsBtn, function()
        popMgr:OpenSettings(settingsBtn)
    end)
    instance.connectClick(updateBtn, function()
        popMgr:OpenUpdates(updateBtn, tostring(framework.Version or "18.0"), function()
            updateDot.Visible = false
        end, self._updatesData)
    end)

    instance.connectClick(minBtn, function() self:SetVisible(false) end)
    instance.connectClick(hideBtn, function() self:SetVisible(false) end)

    -- Draggable ReopenPill with tap-vs-drag threshold, frameThrottle, and active-only connections
    local pillMoved = false
    local pillSuppressClick = false
    local pillHovered = false
    local pillPressed = false
    local pillDragging = false

    local function paintReopen(animated: boolean)
        local baseBg = tb:get("pop")
        local targetBg: Color3
        local targetIconCol: Color3
        local targetScale: number
        if pillPressed then
            targetBg = tb:get("selected")
            targetIconCol = tb:get("text")
            targetScale = 0.97
        elseif pillHovered or pillDragging then
            targetBg = tb:get("hover")
            targetIconCol = tb:get("text")
            targetScale = 1
        else
            targetBg = baseBg
            targetIconCol = tb:get("muted")
            targetScale = 1
        end
        local anim = animated and self._animations
        runtime.tween(reopenSurface, runtime.Presets.Button, { BackgroundColor3 = targetBg }, anim)
        if reopenMax then
            runtime.tween(reopenMax, runtime.Presets.Button, { ImageColor3 = targetIconCol }, anim)
        end
        if reopen.Visible then
            runtime.tween(reopenScale, runtime.Presets.Button, { Scale = targetScale }, anim)
        end
    end
    initScope:add(tb:onChange(function() paintReopen(false) end))

    reopen.MouseEnter:Connect(function()
        pillHovered = true
        paintReopen(true)
    end)
    reopen.MouseLeave:Connect(function()
        pillHovered = false
        if not pillDragging then
            pillPressed = false
        end
        paintReopen(true)
    end)
    if (reopen :: any).MouseButton1Down then
        reopen.MouseButton1Down:Connect(function()
            pillPressed = true
            paintReopen(true)
        end)
    end
    if (reopen :: any).MouseButton1Up then
        reopen.MouseButton1Up:Connect(function()
            pillPressed = false
            paintReopen(true)
        end)
    end

    do
        local pillDragStart = Vector2.zero
        local pillStartPos = reopen.Position
        local pillStartCentered = true
        local pillStartRelPos: { rx: number, ry: number }? = nil
        local pillUis = runtime.UserInputService
        local pillActiveConns: { RBXScriptConnection } = {}
        local function updatePillPos(px: number, py: number)
            if not pillDragging or not pillMoved then return end
            local deltaX = px - pillDragStart.X
            local deltaY = py - pillDragStart.Y
            reopen.Position = UDim2.new(
                pillStartPos.X.Scale, pillStartPos.X.Offset + deltaX,
                pillStartPos.Y.Scale, pillStartPos.Y.Offset + deltaY
            )
            clampRestore(false)
        end
        local applyPillDrag, pillThrottle = runtime.frameThrottle(updatePillPos)

        local function stopPillDrag(completed: boolean?)
            if not pillDragging then return end
            if completed then pillThrottle.flush() else pillThrottle.cancel() end
            local wasMoved = pillMoved
            pillDragging = false
            pillMoved = false
            pillPressed = false
            for _, c in ipairs(pillActiveConns) do pcall(function() c:Disconnect() end) end
            table.clear(pillActiveConns)
            if wasMoved then
                if completed then
                    pillSuppressClick = true
                    if self._configManager then self._configManager:MarkDirty() end
                else
                    self._reopenCentered = pillStartCentered
                    self._reopenRelPos = pillStartRelPos
                    reopen.Position = pillStartPos
                    clampRestore(false)
                end
            elseif completed and not self._mainFrame.Visible then
                -- Reopen directly on release so Roblox MouseButton1Click ordering cannot swallow taps.
                paintReopen(false)
                self:SetVisible(true)
                return
            end
            paintReopen(true)
        end
        self._stopPillDrag = stopPillDrag

        reopen.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                if not pillUis then return end
                stopPillDrag(false)
                pillDragging = true
                pillMoved = false
                pillSuppressClick = false
                pillDragStart = Vector2.new(inp.Position.X, inp.Position.Y)
                pillStartPos = reopen.Position
                pillStartCentered = self._reopenCentered
                pillStartRelPos = if self._reopenRelPos then { rx = self._reopenRelPos.rx, ry = self._reopenRelPos.ry } else nil
                paintReopen(true)
                if pillUis then
                    table.insert(pillActiveConns, pillUis.InputChanged:Connect(function(cInp)
                        if not pillDragging then return end
                        if cInp == inp or (inp.UserInputType == Enum.UserInputType.MouseButton1 and cInp.UserInputType == Enum.UserInputType.MouseMovement) then
                            local px, py = cInp.Position.X, cInp.Position.Y
                            if not pillMoved then
                                local dx, dy = px - pillDragStart.X, py - pillDragStart.Y
                                if (dx * dx + dy * dy) < 36 then return end
                                pillMoved = true
                                self._reopenCentered = false
                                updatePillPos(px, py)
                            else
                                applyPillDrag(px, py)
                            end
                        end
                    end))
                    if pillUis.WindowFocusReleased then
                        table.insert(pillActiveConns, pillUis.WindowFocusReleased:Connect(function() stopPillDrag(false) end))
                    end
                    table.insert(pillActiveConns, pillUis.InputEnded:Connect(function(eInp)
                        if eInp == inp or (inp.UserInputType == Enum.UserInputType.MouseButton1 and eInp.UserInputType == Enum.UserInputType.MouseButton1) then
                            stopPillDrag(eInp.UserInputState ~= Enum.UserInputState.Cancel)
                        end
                    end))
                end
            end
        end)
        initScope:add(function() stopPillDrag(false) end)
    end
    reopen.MouseButton1Click:Connect(function()
        if pillSuppressClick then
            pillSuppressClick = false
            return
        end
        if pillDragging or pillMoved then return end
        if not self._mainFrame.Visible then
            self:SetVisible(true)
        end
    end)

    local favHovered = false
    local function paintFav(animated: boolean)
        local isSel = self._favActive
        local bg = if isSel then tb:get("selected") elseif favHovered then tb:get("hover") else tb:get("panel")
        local tr = if isSel then 0.2 elseif favHovered then 0.45 else 1
        local fg = if isSel then tb:get("text") else tb:get("muted")
        favLabel.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium

        local anim = animated and self._animations
        local info = TweenInfo.new(style.Timing.Hover, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        runtime.tween(favBtn, info, { BackgroundColor3 = bg, BackgroundTransparency = tr }, anim)
        runtime.tween(favLabel, info, { TextColor3 = fg }, anim)
        if favIcon then runtime.tween(favIcon, info, { ImageColor3 = fg }, anim) end
    end
    self._paintFav = paintFav

    favBtn.MouseEnter:Connect(function() favHovered = true; paintFav(true) end)
    favBtn.MouseLeave:Connect(function() favHovered = false; paintFav(true) end)
    initScope:add(tb:onChange(function() paintFav(false) end))
    favBtn.MouseButton1Click:Connect(function() self:_showFavorites() end)

    self._searchPortal = searchPortal.attach(self, initScope)
    if runtime.UserInputService then
        local function resolveInputToken(input: InputObject): string?
            if input.UserInputType == Enum.UserInputType.Keyboard then
                return input.KeyCode.Name
            elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
                return "MouseButton1"
            elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
                return "MouseButton2"
            elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
                return "MouseButton3"
            end
            return nil
        end

        self:_trackConnection(runtime.UserInputService.InputBegan:Connect(function(input, gp)
            local uis = runtime.UserInputService
            local focused = runtime.focusedBox()
            if focused == searchBox and self._searchPortal then
                self._searchPortal:HandleKey(input.KeyCode)
                return
            end
            if gp or focused or self._capturingKey then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                local ctrlHeld = uis:IsKeyDown(Enum.KeyCode.LeftControl) or uis:IsKeyDown(Enum.KeyCode.RightControl)
                if ctrlHeld and input.KeyCode == Enum.KeyCode.K and self._mainFrame.Visible and not self._capturingKey and popMgr:CanInteract(searchBox) then
                    searchBox:CaptureFocus()
                    return
                end
            end
            -- Popover owns Escape, including the top level of a nested stack.
            if self._keyboardNavigation and input.KeyCode ~= Enum.KeyCode.Escape and self._mainFrame.Visible and self._focusNavigator:HandleInput(input) then return end
            local keyName = resolveInputToken(input)
            if keyName and not gp and not self._capturingKey and self._keybinds then
                for _, kb in ipairs(table.clone(self._keybinds)) do
                    if not kb.removed and kb.onInputBegan then
                        kb.onInputBegan(keyName, input)
                    end
                end
            end
        end))
        self:_trackConnection(runtime.UserInputService.InputEnded:Connect(function(input)
            local keyName = resolveInputToken(input)
            if keyName and self._keybinds then
                for _, kb in ipairs(table.clone(self._keybinds)) do
                    if not kb.removed and kb.onInputEnded then
                        kb.onInputEnded(keyName, input)
                    end
                end
            end
        end))
    end

    initScope:add(function()
        for _, conn in ipairs(self._connections) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(self._connections)
    end)

    self._toggleKey = toggleKey
    self._toggleKeyConn = nil
    if runtime.UserInputService then
        self._toggleKeyConn = initScope:add(runtime.UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if not self._toggleKey or gameProcessed or runtime.focusedBox() or self._capturingKey then return end
            if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == self._toggleKey then
                self:SetVisible(not self._mainFrame.Visible)
            end
        end))

        local modality = self:_ensureInputModality()
        initScope:add(modality:OnChanged(function(mode)
            if not self._touchExplicit then
                self:SetTouch(mode == "Touch", true)
            end
        end))
        if modality:Get() == "Touch" and not self._touchExplicit then
            self:SetTouch(true, true)
        end
        local uis = runtime.UserInputService :: any
        if typeof(uis.GetPropertyChangedSignal) == "function" then
            local function scrollFocusedAboveKeyboard()
                if not uis.OnScreenKeyboardVisible then return end
                local box = runtime.focusedBox()
                if not box or not box:IsDescendantOf(self._gui) then return end
                local kbSize = uis.OnScreenKeyboardSize
                if not kbSize or kbSize.Y <= 0 then return end
                local kbTop = runtime.getViewportSize().Y - kbSize.Y
                local boxBottom = box.AbsolutePosition.Y + box.AbsoluteSize.Y + 12
                if boxBottom > kbTop then
                    local cur: Instance? = box.Parent
                    while cur and cur ~= self._gui do
                        if cur:IsA("ScrollingFrame") then
                            local sf = cur :: ScrollingFrame
                            sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, math.max(0, sf.CanvasPosition.Y + (boxBottom - kbTop)))
                            break
                        end
                        cur = cur.Parent
                    end
                end
            end
            pcall(function()
                initScope:add(uis:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Connect(scrollFocusedAboveKeyboard))
            end)
            pcall(function()
                initScope:add(uis:GetPropertyChangedSignal("OnScreenKeyboardSize"):Connect(scrollFocusedAboveKeyboard))
            end)
        end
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
        self:_applyScale(if autoScale then nil else startScale, nil, true)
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

    -- Attach dynamic ZeroAsset guard (Layers 2 & 3) and lifecycle-only respawn persistence
    security.attachAssetGuard(screenGui :: ScreenGui, securityCtx, initScope, inactiveRoot)
    security.attachRespawnPersistence(screenGui :: ScreenGui, securityCtx, initScope, {
        isDestroyed = function()
            return self._destroyed == true or self._state == "disposing" or self._state == "rolling_back" or self._state == "disposed"
        end,
        isDetached = function()
            return self._detached == true
        end,
        onRecovered = function()
            if not self._destroyed then
                drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280), function() return self._unclamped == true end)
                if self._popover then self._popover:Reflow() end
            end
        end,
        onDestroyedExternally = function()
            self:Destroy()
        end,
    })

    -- Ensure external ScreenGui:Destroy() deterministically disposes window, slot, and connections
    local okDestSig, destSig = pcall(function() return (screenGui :: any).Destroying end)
    if okDestSig and destSig and typeof((destSig :: any).Connect) == "function" then
        initScope:connect(destSig, function()
            if self._state == "active" and not self._destroyed then
                self:Destroy()
            end
        end)
    end

    -- Final ZeroAsset audit before commit
    if zeroAssetMode then
        local auditRes = security.auditAssets(screenGui :: ScreenGui, securityCtx, true)
        if not auditRes.clean and securityCtx.failClosed then
            error("[SubUI Security] Strict ZeroAsset audit failed with " .. tostring(auditRes.count) .. " external asset(s)", 2)
        end
    end

    initScope:delay(0, function()
        if not self._destroyed then
            self:_finalizeTabSelection()
            cfgMgr:FinishInit()
        end
    end)

    -- Transactional commit: only now replace & dispose any prior window in this slot
    self._state = "active"
    security.commitSlot(slotTx, {
        destroy = function()
            self:Destroy()
        end,
        gui = screenGui,
    })

    if typeof(self._updatesData) == "table" and self._framework.UpdateManager and self._framework.UpdateManager.setStructuredUpdates then
        self._framework.UpdateManager.setStructuredUpdates(self._updatesData)
    end
    return self
    end)
    end, trace)

    if not buildOk then
        -- Atomic idempotent rollback: leave any prior window untouched and flush nothing to disk
        security.recordFailure("init", securityCtx.profile, tostring(builtOrErr), securityCtx)
        security.abortSlot(slotTx)
        if screenGui then
            runtime.cancelTweensRecursive(screenGui)
        end
        pcall(function() initScope:clean() end)
        security.unregisterContext(screenGui)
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
        local s = math.max(runtime.MIN_SCALE, self._scale or 1)
        return math.max(46, b + 8, math.ceil(44 / s))
    elseif self._density == "Compact" then
        return math.max(style.Layout.CompactRowHeight, b - 2)
    end
    return math.max(style.Layout.CompactRowHeight, b)
end

local function formatCopyValue(val: any): string?
    if val == nil then
        return nil
    end
    if typeof(val) == "Color3" then
        return string.format("#%02X%02X%02X", math.round(val.R * 255), math.round(val.G * 255), math.round(val.B * 255))
    elseif typeof(val) == "table" then
        if val.key ~= nil then
            return tostring(val.key)
        end
        local parts = {}
        for _, item in ipairs(val) do
            table.insert(parts, tostring(item))
        end
        return table.concat(parts, ", ")
    end
    return tostring(val)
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
    self._searchRevision = (self._searchRevision or 0) + 1
    instance.own(row, function()
        self._searchRevision = (self._searchRevision or 0) + 1
        local nav = self._focusNavigator
        local current = nav and nav:GetFocused()
        if current and (current == row or current:IsDescendantOf(row)) then nav:SetFocus(nil) end
        local recent = table.find(self._recentSearches, entry)
        if recent then table.remove(self._recentSearches, recent) end
        local idx = table.find(self._controlEntries, entry)
        if idx then table.remove(self._controlEntries, idx) end
        if flag and self._entriesByFlag[flag] == entry then
            self._entriesByFlag[flag] = nil
            self._registry:unregister(flag)
            self._pins[flag] = nil
        end
        if grp and grp._elements then
            local i = table.find(grp._elements, elem)
            if i then table.remove(grp._elements, i) end
        end
    end)
    if flag and flag ~= "" then
        self._entriesByFlag[flag] = entry
    end

    local p = props or (if elem and elem._props then elem._props else nil)
    if p then
        local tipText = p.Tooltip or p.tooltip
        if typeof(tipText) == "string" and tipText ~= "" and self._tooltip then
            self._tooltip:Attach(row, tipText, {
                shortcut = p.Shortcut or p.shortcut,
                showDisabled = true,
            })
        end
        if self._tooltip then
            local rowLbl = instance.getRole(row, "Label")
            if rowLbl and rowLbl:IsA("TextLabel") then
                self._tooltip:AttachTruncated(rowLbl)
            end
        end

        local dep = p.Depends or p.depends
        if typeof(dep) == "table" and dep.flag then
            local isAutoY = (row.AutomaticSize == Enum.AutomaticSize.Y)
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
                    if isAutoY then
                        row.ClipsDescendants = false
                        row.AutomaticSize = Enum.AutomaticSize.Y
                        row.Size = UDim2.new(1, 0, 0, targetH)
                    elseif anim then
                        row.ClipsDescendants = true
                        row.Size = UDim2.new(1, 0, 0, 0)
                        runtime.tween(row, runtime.Presets.Toggle, { Size = UDim2.new(1, 0, 0, targetH) }, true)
                        self._scope:delay(style.Timing.Toggle + 0.02, function()
                            if row.Parent and entry._visibilityToken == token then row.ClipsDescendants = false end
                        end)
                    else
                        row.Size = UDim2.new(1, 0, 0, targetH)
                    end
                else
                    if isAutoY then
                        row.AutomaticSize = Enum.AutomaticSize.None
                        row.Size = UDim2.new(1, 0, 0, 0)
                        row.Visible = false
                    elseif anim then
                        row.ClipsDescendants = true
                        runtime.tween(row, runtime.Presets.Toggle, { Size = UDim2.new(1, 0, 0, 0) }, true)
                        self._scope:delay(style.Timing.Toggle + 0.02, function()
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

    if flag and flag ~= "" and kind ~= "paragraph" then
        -- Wire shared always-visible Favorite accessory if present on the component
        if elem and elem._rowMeta and elem._rowMeta.favBtn then
            local rMeta = elem._rowMeta
            local function syncFav(state: boolean?)
                local pinned = if state ~= nil then state else (self._pins[flag] == true)
                if rMeta.setFavorited then
                    rMeta.setFavorited(pinned)
                end
            end
            syncFav(self._pins[flag] == true)
            entry._syncStar = function()
                syncFav(self._pins[flag] == true)
            end
            entry.toggleFavorite = function()
                if not instance.isInteractive(row) or not self._popover:CanInteract(row) then return end
                if self._pins[flag] then
                    self._pins[flag] = nil
                    if self._favoriteCache and self._favoriteCache.items and self._favoriteCache.items[entry] then
                        pcall(function() self._favoriteCache.items[entry]:Destroy() end)
                        self._favoriteCache.items[entry] = nil
                    end
                else
                    self._pins[flag] = true
                end
                syncFav(self._pins[flag] == true)
                if self._configManager then self._configManager:MarkDirty() end
                if self._favActive then self:_renderFavorites() end
            end
            rMeta.favBtn.MouseButton1Click:Connect(entry.toggleFavorite)
        end

        -- Preserve explicitly configured context menu functionality (default ellipsis removed)
        local customActions = p and (p.ContextActions or p.contextActions)
        local hasExplicitMenu = (typeof(customActions) == "table" and #customActions > 0) or (p and p.ContextMenu == true)
        if hasExplicitMenu then
            local menuStyle = cs.resolve(self, "contextmenu", p)
            local function openRowContextMenu()
                if not instance.isInteractive(row) or not self._popover:CanInteract(row) then return end
                local items: { any } = {}
                if typeof(customActions) == "table" then
                    for _, act in ipairs(customActions) do
                        if typeof(act) == "table" and typeof(act.label or act.Label) == "string" and typeof(act.onClick or act.OnClick or act.Callback) == "function" then
                            table.insert(items, {
                                label = act.label or act.Label,
                                icon = act.icon or act.Icon,
                                disabled = act.disabled or act.Disabled,
                                destructive = act.destructive or act.Destructive,
                                confirm = act.confirm or act.Confirm,
                                onClick = act.onClick or act.OnClick or act.Callback,
                            })
                        end
                    end
                end
                if #items > 0 then
                    self._popover:OpenContextMenu(row, items, {
                        width = if typeof(menuStyle.width) == "number" then menuStyle.width else 165,
                        elementMenu = true,
                        noBackdrop = true,
                        gap = 0,
                        placement = "right_aligned",
                    })
                end
            end
            local touchPressToken = 0
            local touchStart: Vector3? = nil
            row.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton2 then
                    openRowContextMenu()
                elseif input.UserInputType == Enum.UserInputType.Touch then
                    touchPressToken += 1
                    local tok = touchPressToken
                    touchStart = input.Position
                    task.delay(0.5, function()
                        if touchPressToken == tok and touchStart and row.Parent and not self._destroyed and not (typeof(input.GetAttribute) == "function" and input:GetAttribute("_sbuiTouchConsumed")) then
                            if typeof(input.SetAttribute) == "function" then input:SetAttribute("_sbuiTouchConsumed", true) end
                            touchStart = nil
                            openRowContextMenu()
                        end
                    end)
                end
            end)
            row.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch and touchStart then
                    if (input.Position - touchStart).Magnitude > 8 then
                        touchPressToken += 1
                        touchStart = nil
                    end
                end
            end)
            row.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch then
                    touchPressToken += 1
                    touchStart = nil
                end
            end)
        end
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
    if entry.elem then entry.elem.Locked = disabled end
    if entry.elem and entry.elem._setDisabled then
        entry.elem._setDisabled(disabled)
    else
        instance.setDisabled(entry.row, disabled)
    end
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
            if self._tooltip and entry.props then
                local tipText = entry.props.Tooltip or entry.props.tooltip
                if typeof(tipText) == "string" and tipText ~= "" then
                    self._tooltip:Attach(blocker, tipText, {
                        shortcut = entry.props.Shortcut or entry.props.shortcut,
                        showDisabled = true,
                    })
                end
            end
            entry._disabledOverlay = blocker
        end
        entry._disabledOverlay.Visible = true
    elseif entry._disabledOverlay then
        entry._disabledOverlay.Visible = false
    end
end

function window:_setFavoritesActive(active: boolean)
    if self._favActive == active then return end
    if not active then self._favPage.Visible = false end
    self._favPage.Parent = if active then self._contentArea else self._inactiveRoot
    if active then self._favPage.Visible = true end
    self._favActive = active
    if self._paintFav then self._paintFav(self._mainFrame.Visible) end
end

function window:_orderedEntries()
    return table.clone(self._controlEntries)
end

function window:_apiOwner(anchor)
    while anchor do
        if self._apiRows[anchor] then return self._apiRows[anchor] end
        anchor=anchor.Parent
    end
end

function window:_revealEntry(entry)
    if not entry.row or not entry.row.Parent or not table.find(self._tabs, entry.tab) then return end
    local ancestor = entry.group
    while ancestor do
        ancestor:SetFolded(false)
        ancestor = ancestor._parentGroup
    end
    if entry.tab._category then self:_expandCategory(entry.tab._category) end
    entry.tab:Select()
    local page = entry.row.Parent
    while page and not page:IsA("ScrollingFrame") do page = page.Parent end
    page = page or entry.tab._page
    if page and entry.row.Parent then
        local relY = (entry.row.AbsolutePosition.Y - page.AbsolutePosition.Y) / math.max(0.5, self._scale)
        page.CanvasPosition = Vector2.new(0, math.max(0, page.CanvasPosition.Y + relY - 80))
    end
end

function window:_renderFavorites()
    favoritesView.render(self)
end

function window:_showFavorites()
    self._popover:Close()
    for _, t in ipairs(self._tabs) do
        t:Deselect()
    end
    self:_setFavoritesActive(true)
    self:_renderFavorites()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:_onTabSelected(_t: any)
    if self._configManager then self._configManager:MarkDirty() end
end

function window:_applyLoadedProfile(profileData: { [string]: any }, opts: { silentCallback: boolean? }?)
    if typeof(profileData) ~= "table" then return end
    local cm = self._configManager
    local prevInit = if cm then cm._initializing else true
    if cm then cm._initializing = true end
    local ok, reason = pcall(self._applyProfileValues, self, profileData, opts)
    if cm then cm._initializing = prevInit end
    if not ok then error(reason, 0) end
end

function window:_applyProfileValues(profileData, opts)
    local silentCb = if opts and opts.silentCallback ~= nil then opts.silentCallback else true

    local ws = if typeof(profileData.workspace) == "table" then profileData.workspace else {}
    if self._framework.UpdateManager and self._framework.UpdateManager.setReadState then
        self._framework.UpdateManager.setReadState(ws.updatesRead)
    end
    self._docks = table.clone(ws.docks or {})
    if typeof(ws.theme) == "string" then
        self:SetTheme(ws.theme)
    elseif self._themeBinder:palette() == nil then
        self:SetTheme(self._themeName or "Original")
    end
    if ws.customTheme then
        local palette = table.clone(themes.get(ws.customTheme.base))
        for key, hex in pairs(ws.customTheme.tokens) do palette[key] = color.fromHex(hex) end
        if typeof(palette.main) == "Color3" and (not ws.customTheme.tokens or ws.customTheme.tokens.isLight == nil) then
            palette.isLight = themeTools.isLightColor(palette.main)
        end
        self._themeRevision = (self._themeRevision or 0) + 1
        self._themeName = "Custom"
        self._savedTheme, self._customTheme = ws.customTheme, palette
        self._themeBinder:apply(palette, false)
    end
    if typeof(ws.density) == "string" then
        self:SetDensity(ws.density)
    end
    if typeof(ws.animations) == "boolean" then
        self:SetAnimations(ws.animations)
    end
    if typeof(ws.unclamped) == "boolean" then
        self:SetUnclamped(ws.unclamped)
    end
    if typeof(ws.touch) == "boolean" then
        local isExplicit = if typeof(ws.touchExplicit) == "boolean" then ws.touchExplicit else false
        self:SetTouch(ws.touch, not isExplicit)
    elseif not self._touchExplicit and self._inputModality then
        self:SetTouch(self._inputModality:Get() == "Touch", true)
    end
    if typeof(ws.collapsed) == "boolean" then
        self:SetCollapsed(ws.collapsed)
    end
    if typeof(ws.size) == "table" and typeof(ws.size[1]) == "number" and typeof(ws.size[2]) == "number" then
        self._baseW = math.max(380, ws.size[1])
        self._baseH = math.max(280, ws.size[2])
    end
    local restoredScale = if ws.autoScale == true then nil elseif typeof(ws.scale) == "number" then ws.scale
        elseif self._autoScale then nil else self._scale
    self:_applyScale(restoredScale, nil, true)
    if typeof(ws.position) == "table" and typeof(ws.position[1]) == "number" and typeof(ws.position[2]) == "number" then
        self._mainFrame.Position = UDim2.fromOffset(ws.position[1], ws.position[2])
    end
    drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280), function() return self._unclamped == true end)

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
        for flag, spec in pairs(self._registry._controls) do
            if spec.persist ~= false and profileData.controls[flag] == nil then
                self._registry:reset(flag, { silentCallback = silentCb, source = "restore" })
            end
        end
        self._registry:restore(profileData.controls, {
            silentCallback = silentCb,
            source = "restore",
            stageUnregistered = true,
        })
    end

    if ws.restorePosition and self._reopenBtn then
        local rp = ws.restorePosition
        local vp = runtime.getViewportSize()
        if rp.centered == true then
            self._reopenCentered = true
            self._reopenRelPos = nil
            self._reopenBtn.Position = UDim2.new(0.5, 0, 0, 18)
            self._clampRestore(false)
        elseif typeof(rp.rx) == "number" and typeof(rp.ry) == "number" then
            self._reopenCentered = false
            self._reopenRelPos = { rx = math.clamp(rp.rx, 0, 1), ry = math.clamp(rp.ry, 0, 1) }
            if typeof(rp.x) == "number" and typeof(rp.y) == "number"
                and (not rp.vw or (math.round(vp.X) == rp.vw and math.round(vp.Y) == rp.vh)) then
                self._reopenBtn.Position = UDim2.fromOffset(rp.x, rp.y)
                self._clampRestore(false)
            else
                self._clampRestore(true)
            end
        elseif typeof(rp[1]) == "number" and typeof(rp[2]) == "number" then
            self._reopenCentered = false
            self._reopenBtn.Position = UDim2.fromOffset(rp[1], rp[2])
            self._clampRestore(false)
        end
    end
end

function window:CreateModal(options: { [string]: any })
    if self._popover then
        return self._popover:CreateModal(options)
    end
    return nil
end

function window:_finalizeTabSelection()
    if self._pendingSelectedTab ~= nil and not self._favActive and #self._tabs > 0 then
        local anySelected = false
        for _, t in ipairs(self._tabs) do
            if t._selected then
                anySelected = true
                break
            end
        end
        self._pendingSelectedTab = nil
        if not anySelected then
            if self._tabs[1]._category then
                self:_expandCategory(self._tabs[1]._category)
            end
            self._tabs[1]:Select()
        end
    end
end

function window:GetConfigManager()
    return self._configManager
end

function window:OpenSettings(page: string?)
    return self._popover:OpenSettings(self._settingsButton, page)
end

function window:OpenUpdates()
    return self._popover:OpenUpdates(self._updateButton, tostring(self._framework.Version), nil, self._updatesData)
end

function window:SetUpdates(data: any)
    self._updatesData = data
    if typeof(data) == "table" then
        local manager = self._framework and self._framework.UpdateManager
        if manager and manager.setStructuredUpdates then manager.setStructuredUpdates(data) end
    end
    return self
end

function window:ShowUpdates()
    return self:OpenUpdates()
end

function window:HideUpdates()
    if self._popover then return self._popover:Close() end
end

function window:LoadConfiguration()
    self:_finalizeTabSelection()
    if self._configManager then
        self._configManager:FinishInit()
    end
end

function window:CreateCategory(name: any, iconInput: (string | number)?)
    if typeof(name) == "table" then
        iconInput = name.Icon or name.icon or iconInput
        name = name.Title or name.title or name.Name or name.name
    end
    name = tostring(name or "Category")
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
        Visible = false,
        Parent = catFrame,
    })
    instance.padding(subList, 4, 2, 4, 16)
    local subListLayout = instance.list(subList, { Padding = UDim.new(0, 2) })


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

    catObj._activeCount = 0
    tb:bind(catActiveDot, "BackgroundColor3", "statusActive")
    catObj._syncActiveDot = function(delta)
        local wasActive = catObj._activeCount > 0
        catObj._activeCount += delta
        local anyActive = catObj._activeCount > 0
        if wasActive == anyActive then return end
        runtime.tween(catActiveDot, runtime.Presets.Toggle, {
            BackgroundTransparency = if anyActive then 0 else 1,
        }, self._animations)
    end

    local animToken = 0
    local savedScrollY: number? = nil
    local lastOpen = false

    local function measureSubListHeight(): number
        local visibleCount = 0
        local totalChildH = 0
        for _, child in ipairs(subList:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible then
                visibleCount += 1
                local scale = math.max(0.5, (self._uiScale and self._uiScale.Scale) or self._scale or 1)
                local h = if child.AbsoluteSize.Y > 0 then (child.AbsoluteSize.Y / scale) else child.Size.Y.Offset
                totalChildH += math.max(0, h)
            end
        end
        if visibleCount == 0 then
            return 0
        end
        local pad = style.Layout.AccordionPad
        local scale = math.max(0.5, (self._uiScale and self._uiScale.Scale) or self._scale or 1)
        local layoutY = if subListLayout and subListLayout.AbsoluteContentSize and subListLayout.AbsoluteContentSize.Y > 0
            then (subListLayout.AbsoluteContentSize.Y / scale)
            else 0
        local measured = if layoutY > 0 then layoutY else (totalChildH + math.max(0, visibleCount - 1) * 2)
        return math.ceil(measured + pad)
    end

    local function clampRestoreScroll(targetY: number)
        local nav = self._sidebarNav
        if not nav then return end
        local scale = math.max(0.5, (self._uiScale and self._uiScale.Scale) or self._scale or 1)
        local canvasH = (nav.AbsoluteCanvasSize and nav.AbsoluteCanvasSize.Y) or 0
        local viewH = (nav.AbsoluteSize and nav.AbsoluteSize.Y) or 0
        local maxY = math.max(0, (canvasH - viewH) / scale)
        nav.CanvasPosition = Vector2.new(nav.CanvasPosition.X, math.clamp(targetY, 0, maxY))
    end

    local function updateCatVisual(animated: boolean)
        local open = catObj._open and not self._collapsed
        local openChanged = (open ~= lastOpen)
        lastOpen = open
        animToken += 1
        local myToken = animToken

        local nav = self._sidebarNav
        if openChanged and not open and nav then
            savedScrollY = nav.CanvasPosition.Y
        end

        if open then
            subList.Visible = not self._collapsed
        end

        local headerH = style.Layout.AccordionHeaderHeight
        local targetH = if open then (headerH + measureSubListHeight()) else headerH
        local info = runtime.Presets.Spring

        catLabel.Font = if open then Enum.Font.GothamBold else Enum.Font.GothamMedium
        local headerBg = tb:get("hover")
        local headerTr = if catObj._hovered then 0.35 elseif open then 0.7 else 1
        local fg = if open then tb:get("text") else tb:get("muted")

        local anim = animated and self._animations
        runtime.cancelTweens(catFrame, { Size = true })
        runtime.tween(catFrame, info, { Size = UDim2.new(1, 0, 0, targetH) }, anim)
        runtime.tween(catBtn, TweenInfo.new(style.Timing.Hover, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = headerBg,
            BackgroundTransparency = headerTr,
        }, anim)
        runtime.tween(catLabel, info, { TextColor3 = fg }, anim)
        if catIcon and not isCustomIcon then runtime.tween(catIcon, info, { ImageColor3 = fg }, anim) end
        if catChev then runtime.tween(catChev, info, { Rotation = if open then 90 else 0, ImageColor3 = fg }, anim) end

        if not open then
            if anim then
                runtime._afterMotion(catFrame, info.Time, function()
                    if animToken == myToken and not (catObj._open and not self._collapsed) and subList.Parent then
                        subList.Visible = false
                    end
                end)
            else
                subList.Visible = false
            end
        elseif openChanged and savedScrollY ~= nil then
            local restoreY = savedScrollY
            if anim then
                runtime._afterMotion(catFrame, info.Time, function()
                    if animToken == myToken and catObj._open and not self._collapsed then
                        clampRestoreScroll(restoreY)
                    end
                end)
            else
                clampRestoreScroll(restoreY)
            end
        end
    end

    if subListLayout and typeof(subListLayout.GetPropertyChangedSignal) == "function" then
        self._scope:add(subListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if catObj._open and not self._collapsed then
                updateCatVisual(false)
            end
        end))
    end
    if (subList :: any).ChildAdded then
        self._scope:add(subList.ChildAdded:Connect(function()
            if catObj._open and not self._collapsed then
                updateCatVisual(false)
            end
        end))
    end
    if (subList :: any).ChildRemoved then
        self._scope:add(subList.ChildRemoved:Connect(function()
            if catObj._open and not self._collapsed then
                updateCatVisual(false)
            end
        end))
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
        self:_registerNavigationTab(t)
        local pendingTab = self._pendingSelectedTab
        if pendingTab and ((t._id or t._name) == pendingTab or t._name == pendingTab) then
            self._pendingSelectedTab = nil
            local savedCats = self._pendingCategories
            if savedCats and next(savedCats) ~= nil then
                catObj._open = true
                catObj._updateVisual(false)
            else
                self:_expandCategory(catObj)
            end
            t:Select()
            if savedCats then
                for _, c in ipairs(self._categories) do
                    if typeof(savedCats[c._name]) == "boolean" then
                        c._open = savedCats[c._name] or (c == catObj)
                        c._updateVisual(false)
                    end
                end
            end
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

    self._scope:add(tb:onChange(function() updateCatVisual(false) end))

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

function window:SetCollapsed(collapsed: boolean, fromResponsive: boolean?)
    if not fromResponsive then
        self._collapsedAuto = false
    end
    self._collapsed = collapsed
    self._collapseRev = (self._collapseRev or 0) + 1
    local rev = self._collapseRev
    local sideW = if collapsed then SIDEBAR_COLLAPSED else SIDEBAR_EXPANDED
    local anim = self._animations == true
    local info = TweenInfo.new(0.21, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    -- Keep text nodes visible during fade-out and hide them only after completion (cancelled by rev check).
    if not collapsed then
        self._brandLabel.Visible = true
        self._identityHolder.Visible = true
        self._favLabel.Visible = true
    end
    self._favActiveBar.Visible = false

    runtime.tween(self._brandLabel, info, { TextTransparency = if collapsed then 1 else 0 }, anim)
    runtime.tween(self._favLabel, info, { TextTransparency = if collapsed then 1 else 0 }, anim)

    local collapseBtnTarget = if collapsed then UDim2.new(0.5, 0, 0.5, 0) else UDim2.new(1, -8, 0.5, 0)
    local collapseBtnAnchor = if collapsed then Vector2.new(0.5, 0.5) else Vector2.new(1, 0.5)
    if self._collapseBtn then
        local curAnchor = self._collapseBtn.AnchorPoint
        if curAnchor ~= collapseBtnAnchor then
            -- Convert current visual center to keep motion continuous when AnchorPoint flips.
            local curW = math.max(self._brand.Size.X.Offset, SIDEBAR_COLLAPSED)
            local btnW = self._collapseBtn.Size.X.Offset
            local curCenterX = self._collapseBtn.Position.X.Scale * curW + self._collapseBtn.Position.X.Offset - curAnchor.X * btnW + btnW * 0.5
            self._collapseBtn.AnchorPoint = collapseBtnAnchor
            self._collapseBtn.Position = UDim2.new(0, math.round(curCenterX + (collapseBtnAnchor.X - 0.5) * btnW), 0.5, 0)
        end
        runtime.tween(self._collapseBtn, info, { Position = collapseBtnTarget }, anim)
    end

    if collapsed then
        if self._brandIcon then
            local iconTarget = UDim2.new(0.5, -math.floor(self._logoPx / 2), 0.5, 0)
            runtime.tween(self._brandIcon, info, { Position = iconTarget }, anim)
        end
        self._favPad.PaddingLeft = UDim.new(0, 0)
        self._favPad.PaddingRight = UDim.new(0, 0)
        if self._favIcon then
            self._favIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            self._favIcon.Position = UDim2.fromScale(0.5, 0.5)
        end
    else
        if self._brandIcon then
            local iconTarget = UDim2.new(0, 12, 0.5, 0)
            runtime.tween(self._brandIcon, info, { Position = iconTarget }, anim)
        end
        self._favPad.PaddingLeft = UDim.new(0, 11)
        self._favPad.PaddingRight = UDim.new(0, 8)
        if self._favIcon then
            self._favIcon.AnchorPoint = Vector2.new(0, 0)
            self._favIcon.Position = UDim2.new(0, 2, 0.5, -8)
        end
    end

    if self._paintCollapseState then
        self._paintCollapseState(anim)
    end

    for _, t in ipairs(self._tabs) do t:_setCollapsed(collapsed, anim) end
    for _, c in ipairs(self._categories) do c._setCollapsed(collapsed) end

    runtime.tween(self._sidebar, info, { Size = UDim2.new(0, sideW, 1, 0) }, anim)

    if collapsed then
        if anim and self._scope and typeof(self._scope.delay) == "function" then
            self._scope:delay(0.21, function()
                if self._collapseRev ~= rev or not self._collapsed then return end
                self._brandLabel.Visible = false
                self._identityHolder.Visible = false
                self._favLabel.Visible = false
            end)
        else
            self._brandLabel.Visible = false
            self._identityHolder.Visible = false
            self._favLabel.Visible = false
        end
    end

    self._popover:Reflow()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetDensity(density: string)
    local nextDensity = if density == "Compact" then "Compact" else "Standard"
    if nextDensity == self._density then return end
    self._density = nextDensity
    self._layoutSignal:Fire()
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetTouch(enabled: boolean, fromModality: boolean?)
    if not fromModality then
        self._touchExplicit = true
    end
    local wasTouch = self._touch == true
    if wasTouch ~= (enabled == true) and self._stopGesture then self._stopGesture() end
    self._touch = enabled == true
    if self._resizeGrip then
        self._resizeGrip.Active = not self._touch
        self._resizeGrip.Visible = not self._touch and self._mainFrame.Visible
    end
    for _, grip in ipairs(self._cornerResizeGrips or {}) do
        grip.btn.Visible = not self._touch
        grip.btn.Active = not self._touch
    end
    for _, grip in ipairs(self._edgeResizeGrips or {}) do
        grip.Visible = not self._touch
        grip.Active = not self._touch
    end
    if self._alignResizeGrip then self._alignResizeGrip() end
    if self._reopenBtn then
        local targetPillH = if self._touch then (self._reopenTouchH or 44) else (self._reopenPillH or 32)
        local curW = self._reopenPillW or self._reopenBtn.Size.X.Offset
        if self._reopenBtn.Size.Y.Offset ~= targetPillH then
            self._reopenBtn.Size = UDim2.fromOffset(curW, targetPillH)
            if self._clampRestore then self._clampRestore(true) end
        end
    end
    local topSz = if self._touch then 34 else 30
    local padShift = if self._touch then -2 else 0
    if self._collapseBtn then
        local cSz = if self._touch then 36 else 32
        if self._collapseBtn.Size.X.Offset ~= cSz or self._collapseBtn.Size.Y.Offset ~= cSz then
            self._collapseBtn.Size = UDim2.fromOffset(cSz, cSz)
        end
    end
    for _, def in ipairs(self._topBtnDefs or {}) do
        if def.btn.Size.X.Offset ~= topSz or def.btn.Size.Y.Offset ~= topSz then
            def.btn.Size = UDim2.fromOffset(topSz, topSz)
            def.btn.Position = UDim2.new(def.baseXScale, def.baseXOffset + padShift, 0.5, 0)
        end
    end
    if wasTouch and not self._touch then
        self:_applyScale(if self._autoScale then nil else self._scale, nil, true)
        self._popover:Reflow()
    end
    self._layoutSignal:Fire()
    if self._configManager and not fromModality then self._configManager:MarkDirty() end
end

function window:_recordDiagnostic(entry: { [string]: any })
    if not self._diagnostics then self._diagnostics = {} end
    if #self._diagnostics >= 64 then
        table.remove(self._diagnostics, 1)
    end
    local spec = entry.flag and self._registry:getSpec(entry.flag)
    table.insert(self._diagnostics, {
        flag = if entry.flag then trust.bounded(entry.flag, 96) else nil,
        family = trust.bounded(entry.family, 64), mode = trust.bounded(entry.mode, 64),
        timestamp = entry.timestamp or os.clock(),
        error = if spec and spec.sensitive then "Sensitive callback failed" else trust.bounded(entry.error, 1024),
    })
end

function window:GetDiagnostics(): { any }
    return registry.copyValue(self._diagnostics or {})
end

function window:ClearDiagnostics()
    if self._diagnostics then table.clear(self._diagnostics) end
end

function window:SetToggleKey(keyCode: Enum.KeyCode?)
    self._toggleKey = keyCode
    if self._configManager then self._configManager:MarkDirty() end
end

function window:SetAnimations(enabled: boolean)
    local changed = self._animations ~= (enabled == true)
    self._animations = enabled == true
    runtime._setMotion(self._animations, self._gui)
    runtime._setMotion(self._animations, self._inactiveRoot)
    if changed then self._motionSignal:Fire() end
    if self._configManager then self._configManager:MarkDirty() end
end
window._setMotion = window.SetAnimations

function window:SetUnclamped(enabled: boolean)
    local nextVal = enabled == true
    if self._unclamped == nextVal then return end
    self._unclamped = nextVal
    if not nextVal and self._mainFrame then
        drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280), nil)
    end
    if self._configManager then self._configManager:MarkDirty() end
end

function window:_scaleCenter(): Vector2
    local frame = self._mainFrame
    return Vector2.new(
        (frame.Position.X.Offset + frame.Size.X.Offset * 0.5) * self._scale,
        (frame.Position.Y.Offset + frame.Size.Y.Offset * 0.5) * self._scale
    )
end

-- Only a slider gesture supplies a fixed screen center. Viewport changes
-- constrain the rendered size without overwriting the user's preferred size.
function window:_applyScale(scale: number?, center: Vector2?, fitViewport: boolean?)
    local nextScale = if scale == nil then computeAutoScale(self._baseW, self._baseH, nil, nil, self._gui)
        else math.clamp(scale, runtime.MIN_SCALE, runtime.MAX_SCALE)
    local modeChanged = self._autoScale ~= (scale == nil)
    local changed = math.abs(self._scale - nextScale) > 0.0001
    runtime.cancelTweens(self._uiScale)
    if not fitViewport and not modeChanged and not changed and math.abs(self._uiScale.Scale - nextScale) < 0.0001 then
        return false
    end
    local anchor = center or self:_scaleCenter()
    local frame = self._mainFrame
    local vp = getUsableViewport(self._gui)
    local vw, vh = math.max(1, math.floor(vp.X / nextScale)), math.max(1, math.floor(vp.Y / nextScale))
    local w, h = math.min(self._baseW, vw), math.min(self._baseH, vh)
    local x = math.clamp(math.round(anchor.X / nextScale - w / 2), 0, vw - w)
    local y = math.clamp(math.round(anchor.Y / nextScale - h / 2), 0, vh - h)
    local edge = self._windowDock
    if edge then
        x = if edge == "Left" then 0 elseif edge == "Right" then vw - w else math.round((vw - w) / 2)
        y = if edge == "Top" then 0 elseif edge == "Bottom" then vh - h else math.round((vh - h) / 2)
    end
    self._scale, self._autoScale = nextScale, scale == nil
    -- Batch scale and logical geometry writes so resize grip alignment fires once.
    self._batchingScale = true
    if math.abs(self._uiScale.Scale - nextScale) > 0.00001 then self._uiScale.Scale = nextScale end
    self._syncScaleGeometry(nextScale)
    if frame.Size.X.Offset ~= w or frame.Size.Y.Offset ~= h then frame.Size = UDim2.fromOffset(w, h) end
    if frame.Position.X.Offset ~= x or frame.Position.Y.Offset ~= y then frame.Position = UDim2.fromOffset(x, y) end
    self._batchingScale = false
    if self._alignResizeGrip then self._alignResizeGrip() end
    if self._syncScaleVisual then self._syncScaleVisual(false) end
    if self._layoutSignal then self._layoutSignal:Fire() end
    return true
end

function window:SetScale(scale: number?)
    if self._stopGesture then self._stopGesture() end
    if self:_applyScale(scale) then
        self._panelManager:Reflow()
        self._popover:Reflow()
        if self._configManager then self._configManager:MarkDirty() end
    end
end

function window:_ensurePanelManager()
    return self._panelManager
end

function window:DetachGroup(group: any, opts: any?)
    return self._panelManager:DetachGroup(group, opts)
end

function window:Dock(edge: string): boolean
    if edge ~= "Left" and edge ~= "Right" and edge ~= "Top" and edge ~= "Bottom" and edge ~= "Center" then return false end
    local frame = self._mainFrame
    self._freePosition = self._freePosition or frame.Position
    self._windowDock = edge
    local viewport = runtime.getViewportSize()
    local scale = math.max(0.5, self._scale or 1)
    local dx = math.max(0, viewport.X / scale - frame.Size.X.Offset)
    local dy = math.max(0, viewport.Y / scale - frame.Size.Y.Offset)
    local x = if edge == "Left" then 0 elseif edge == "Right" then dx else dx / 2
    local y = if edge == "Top" then 0 elseif edge == "Bottom" then dy else dy / 2
    frame.Position = UDim2.fromOffset(math.round(x), math.round(y))
    if self._configManager then self._configManager:MarkDirty() end
    return true
end

function window:Undock(): boolean
    if not self._freePosition then return false end
    self._mainFrame.Position = self._freePosition
    self._freePosition = nil
    self._windowDock = nil
    drag.clampWindow(self._mainFrame, function() return self._scale end, nil, function() return self._unclamped == true end)
    if self._configManager then self._configManager:MarkDirty() end
    return true
end

function window:DockPanel(panel: any, edge: string, size: number?)
    return self._panelManager:DockPanel(panel, edge, size)
end

function window:SetVisible(visible: boolean)
    if self._mainFrame.Visible == visible and self._reopenBtn.Visible == not visible then return end
    if self._stopGesture then self._stopGesture() end
    if self._stopPillDrag then self._stopPillDrag(false) end
    if not visible and self._cancelKeyCapture then self._cancelKeyCapture() end
    self._panelManager:SetVisible(visible)
    if self._tooltip then self._tooltip:Hide() end
    self._popover:Close()
    local focused = runtime.focusedBox()
    if focused and focused:IsDescendantOf(self._gui) then focused:ReleaseFocus() end
    runtime.cancelTweens(self._uiScale)
    if visible then
        local wasHidden = not self._mainFrame.Visible
        self._reopenBtn.Visible = false
        self._windowRoot.Parent = self._gui
        self._mainFrame.Visible = true
        if self._alignResizeGrip then self._alignResizeGrip() end
        drag.clampWindow(self._mainFrame, function() return self._scale end, Vector2.new(380, 280), function() return self._unclamped == true end)
        if wasHidden then
            for _, tab in ipairs(self._tabs) do
                if tab._page.Visible then tab:Reflow() end
            end
        end
        if wasHidden and self._animations then
            self._uiScale.Scale = self._scale * 0.95
            runtime.tween(self._uiScale, runtime.Presets.Spring, { Scale = self._scale }, true)
        else
            self._uiScale.Scale = self._scale
        end
    else
        if self._configManager then self._configManager:Flush() end
        self._mainFrame.Visible = false
        self._windowRoot.Parent = self._inactiveRoot
        self._clampRestore(false)
        self._reopenBtn.Visible = true
        self._reopenScale.Scale = if self._animations then 0.94 else 1
        runtime.tween(self._reopenScale, runtime.Presets.Button, { Scale = 1 }, self._animations)
    end
end

function window:SetTheme(themeNameOrTable: any)
    self._customTheme, self._savedTheme = nil, nil
    self._themeRevision = (self._themeRevision or 0) + 1
    local palette = themes.resolve(themeNameOrTable)
    self._themeName = if typeof(themeNameOrTable) == "table" then "Custom" else palette.name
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
    self:_registerNavigationTab(t)
    if self._collapsed then
        t:_setCollapsed(true)
    end
    local pendingTab = self._pendingSelectedTab
    if pendingTab and ((t._id or t._name) == pendingTab or t._name == pendingTab) then
        self._pendingSelectedTab = nil
        t:Select()
    elseif #self._tabs == 1 and not pendingTab then
        t:Select()
    end
    return t
end

function window:Navigate(tabOrName: any): boolean
    for _, t in ipairs(self._tabs) do
        if t == tabOrName or t._name == tabOrName or t._id == tabOrName then
            t:Select()
            return true
        end
    end
    return false
end

function window:ChangeTheme(themeNameOrTable: any)
    self:SetTheme(themeNameOrTable)
end

function window:ToggleHide()
    self:SetVisible(not self._mainFrame.Visible)
end

function window:Unload()
    self:Destroy()
end

function window:StartTour(steps: { any }, opts: { OnStep: ((number, any) -> ())?, OnFinish: ((string) -> ())? }?)
    local index = 1
    local options = opts or {}
    local tour: any = {}
    local finished = false
    local function finish(reason)
        if finished then return end
        finished = true
        if options.OnFinish then pcall(options.OnFinish, reason) end
    end
    local function emitStep()
        local step = steps[index]
        if not step then return end
        self:Notify({ Title = step.Title or "Guide", Content = step.Text, Text = step.Text })
        if options.OnStep then pcall(options.OnStep, index, step) end
    end
    function tour:GetStep() return index end
    function tour:Next()
        if finished then return end
        if index < #steps then index += 1; emitStep() else finish("completed") end
    end
    function tour:Previous() if finished then return end; index = math.max(1, index - 1); emitStep() end
    function tour:Cancel() finish("cancelled") end
    if #steps == 0 then finish("completed") else emitStep() end
    return tour
end

function window:Notify(props: any) return self._notification:Notify(props) end
window.Toast = window.Notify

function window:RegisterCommand(props: any)
    assert(typeof(props.Title) == "string" and typeof(props.Callback) == "function", "Command needs Title and Callback")
    local command = { kind = "command", label = props.Title, callback = props.Callback }
    local commands = self._commands
    table.insert(commands, command)
    self._searchRevision = (self._searchRevision or 0) + 1
    return function()
        command.callback = nil
        local idx = table.find(commands, command)
        if idx then table.remove(commands, idx) end
        self._searchRevision = (self._searchRevision or 0) + 1
    end
end

function window:OpenCommandPalette(query: string?)
    if not self._mainFrame.Visible or not self._popover:CanInteract(self._searchBox) then return false end
    self._searchBox:CaptureFocus()
    self._searchBox.Text = ">" .. (query or "")
    return true
end
function window:Confirm(title: string, text: string, onConfirm: () -> ()) self._popover:Confirm(title, text, onConfirm) end
function window:Get(flag: string): any return self._registry:get(flag) end
function window:Set(flag: string, value: any, silent: boolean?): any return self._registry:set(flag, value, {silentCallback = silent == true, source="Programmatic"}) end
function window:GetFlag(flag: string): any return self._registry:get(flag) end
function window:SetFlag(flag: string, value: any, silent: boolean?): any return self:Set(flag, value, silent) end
function window:On(flag: string, callback: (val: any, old: any) -> ()): any return self._registry:on(flag, callback) end
function window:Reset(flag: string): any return self._registry:reset(flag) end
function window:Snapshot(options: { IncludeSensitive: boolean? }?): { [string]: any }
    return self._registry:snapshot(false, typeof(options) == "table" and options.IncludeSensitive == true)
end
function window:Restore(data: { [string]: any }) self._registry:restore(data) end

function window:Transaction(fn: (tx: any) -> ()): (boolean, string?)
    return self._registry:transaction(fn)
end

function window:Subscribe(flags: { string }, fn: (values: { [string]: any }, changed: { string }) -> ()): () -> ()
    return self._registry:subscribe(flags, fn)
end

function window:Computed(deps: { string }, computeFn: (values: { [string]: any }) -> any)
    return self._registry:computed(deps, computeFn)
end

function window:GetResourceCounts(): { connections: number, instances: number, timers: number, tweens: number, children: number }
    if self._scope and typeof(self._scope.counts) == "function" then
        return self._scope:counts()
    end
    return { connections = 0, instances = 0, timers = 0, tweens = 0, children = 0 }
end

function window:OpenThemeStudio()
    return themeStudio.open(self)
end

function window:CollectUIDiagnostics(opts: any?)
    return uiDiagnostics.collect(self, opts)
end

function window:ExportIssueBundle(opts: any?)
    return uiDiagnostics.exportIssueBundle(self, opts)
end

function window:_ensureFocusNavigator()
    if not self._focusNavigator then
        self._focusNavigator = focusNavigator.new(self, self._scope, self:_ensureInputModality(), self._themeBinder)
    end
    return self._focusNavigator
end

function window:_registerNavigationTab(t)
    if not self._keyboardNavigation then return end
    local scope = self._scope:child("navigation-tab")
    self:_ensureFocusNavigator():RegisterGroup(scope, {t._navBtn}, "tabs")
    instance.own(t._navBtn, function() scope:clean() end)
end

function window:EnableKeyboardNavigation()
    local nav = self:_ensureFocusNavigator()
    if not self._keyboardNavigation then
        self._keyboardNavigation = true
        if self._topbarButtons then
            nav:RegisterGroup(self._scope:child("navigation-topbar"), self._topbarButtons, "topbar")
        end
        for _, t in ipairs(self._tabs) do self:_registerNavigationTab(t) end
        nav._onSwitchTab = function(delta)
            for index, t in ipairs(self._tabs) do
                if t._selected then
                    local target = self._tabs[(index - 1 + delta) % #self._tabs + 1]
                    target:Select()
                    nav:SetFocus(target._navBtn)
                    return
                end
            end
        end
        nav._onToggleFavorite = function(target)
            for _, entry in ipairs(self._controlEntries) do
                if entry.toggleFavorite and target:IsDescendantOf(entry.row) then entry.toggleFavorite(); return end
            end
        end
        nav._onOpenSearch = function()
            if self._popover:CanInteract(self._searchBox) then self._searchBox:CaptureFocus() end
        end
        nav:SyncOverlays(self._popover)
    end
    return nav
end

function window:_ensureInputModality()
    if not self._inputModality then
        self._inputModality = inputModality.new(self, self._scope)
    end
    return self._inputModality
end

function window:GetInputModality(): string
    return self:_ensureInputModality():Get()
end

function window:OnInputModalityChanged(fn: (mode: string) -> ()): () -> ()
    return self:_ensureInputModality():OnChanged(fn)
end

function window:GetSecurityDiagnostics(): { [string]: any }
    return security.getDiagnostics(self._security)
end

function window:SetRole(roleOrSpec: any)
    if typeof(self._applyRole) == "function" then
        self._applyRole(roleOrSpec)
    end
end

function window:SetUserRoles(roleMap: { [any]: any }?, fallbackRole: any?)
    if typeof(roleMap) ~= "table" then return end
    local uid = self._profileUserId or 0
    local matched = roleMap[uid] or roleMap[tostring(uid)]
    if matched ~= nil then
        self:SetRole(matched)
    elseif fallbackRole ~= nil then
        self:SetRole(fallbackRole)
    end
end

function window:GetRole(): { label: string, color: Color3, icon: string }?
    if typeof(self._getRoleSpec) == "function" then
        return self._getRoleSpec()
    end
    return nil
end

function window:AuditAssets(): { clean: boolean, count: number, violations: { any } }
    if not self._gui then
        return { clean = true, count = 0, violations = {} }
    end
    return security.auditAssets(self._gui, self._security, self._zeroAsset == true, self._inactiveRoot)
end

function window:Detach()
    if self._destroyed or self._state == "disposing" or self._state == "disposed" then
        return
    end
    self._detached = true
    if self._gui then
        pcall(function() self._gui.Parent = nil end)
    end
end

function window:Destroy()
    if self._destroyed or self._state == "disposing" or self._state == "rolling_back" or self._state == "disposed" then
        return
    end
    self._state = "disposing"
    self._destroyed = true
    self.Unloaded = true
    self._detached = true
    local failures = {}
    local function cleanup(stage: string, fn: () -> ())
        if not pcall(fn) then table.insert(failures, stage) end
    end
    if self._stopGesture then cleanup("gesture", self._stopGesture) end
    for _, command in ipairs(self._commands) do command.callback = nil end
    table.clear(self._commands)

    if self._configManager then
        cleanup("configManager", function() self._configManager:Destroy() end)
        self._configManager = nil
    end
    for _,t in ipairs(table.clone(self._tabs)) do
        for _,grp in ipairs(table.clone(t._groups or {})) do
            if grp.Destroy then cleanup("group", function() grp:Destroy() end) end
        end
    end
    if self._gui then
        cleanup("tweens", function() runtime.cancelTweensRecursive(self._gui) end)
    end
    if self._scope then
        cleanup("scope", function() self._scope:clean() end)
    end
    if self._cleanupDrag then
        cleanup("cleanupDrag", self._cleanupDrag)
        self._cleanupDrag = nil
    end
    if self._cleanupResize then
        cleanup("cleanupResize", self._cleanupResize)
        self._cleanupResize = nil
    end
    if self._toggleKeyConn then
        cleanup("toggleKeyConn", function() self._toggleKeyConn:Disconnect() end)
        self._toggleKeyConn = nil
    end
    if self._vpConn then
        cleanup("vpConn", function() self._vpConn:Disconnect() end)
        self._vpConn = nil
    end
    if self._camConn then
        cleanup("camConn", function() self._camConn:Disconnect() end)
        self._camConn = nil
    end
    for _, conn in ipairs(self._connections) do
        cleanup("connection", function() conn:Disconnect() end)
    end
    table.clear(self._connections)

    if self._popover then cleanup("popover", function() self._popover:Destroy() end) end
    if self._tooltip then cleanup("tooltip", function() self._tooltip:Destroy() end) end
    if self._layoutSignal then cleanup("layoutSignal", function() self._layoutSignal:Destroy() end) end
    if self._themeBinder then cleanup("themeBinder", function() self._themeBinder:destroy() end) end
    if self._registry then cleanup("registry", function() self._registry:destroy() end) end
    if self._notification then cleanup("notification", function() self._notification:Destroy() end) end
    if self._framework and self._framework._unregisterWindow then
        cleanup("framework", function() self._framework:_unregisterWindow(self) end)
    end

    cleanup("slot", function() security.releaseSlot(self._slotTx) end)
    cleanup("context", function() security.unregisterContext(self._gui) end)

    if self._gui then
        cleanup("gui", function() self._gui:Destroy() end)
    end

    -- Release internal reference tables to prevent retained cycles
    if self._tabs then table.clear(self._tabs) end
    if self._categories then table.clear(self._categories) end
    if self._controlEntries then table.clear(self._controlEntries) end
    if self._entriesByFlag then table.clear(self._entriesByFlag) end
    if self._recentSearches then table.clear(self._recentSearches) end
    if self._pins then table.clear(self._pins) end
    if self._profiles then table.clear(self._profiles) end
    if self._keybinds then table.clear(self._keybinds) end

    self._state = "disposed"
    return #failures == 0, failures
end

return window
