--!strict
-- src/components/window.lua
-- Pixel-accurate UI Framework V18 Window: topbar, search, settings, accordion sidebar, favorites, resize & themes

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local themeBinder = require(utility.themeBinder)
local registry = require(utility.registry)
local drag = require(utility.drag)
local icons = require(utility.icons)
local Signal = require(utility.signal)

local themes = require(script.Parent.Parent.themes)
local notification = require(script.Parent.notification)
local popover = require(script.Parent.popover)
local tab = require(script.Parent.tab)

local window = {}
window.__index = window

local SIDEBAR_EXPANDED = 156
local SIDEBAR_COLLAPSED = 44

function window.new(framework: any, props: { [string]: any })
    props = props or {}
    local winTitle = props.Title or props.title or props.Name or props.name or "UI Framework V18"
    local initialTheme = props.Theme or props.theme or "Original"
    local initialSize = props.Size or props.size or UDim2.fromOffset(920, 590)
    local toggleKey = props.ToggleKey or props.toggleKey

    local guiParent = runtime.getGuiParent()
    local screenGui = instance.create("ScreenGui", {
        Name = "SubUI_" .. winTitle:gsub("%s+", ""),
        ResetOnSpawn = false,
        DisplayOrder = 10,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = guiParent,
    })

    local tb = themeBinder.new()
    local reg = registry.new()
    local layoutSignal = Signal.new()

    -- Outer Window frame (#window: 920x590, padding 9px, outer bg)
    local main = instance.create("Frame", {
        Name = "WindowFrame",
        Size = initialSize,
        Position = UDim2.fromOffset(24, 24),
        BackgroundColor3 = Color3.fromRGB(16, 16, 16),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = screenGui,
    })
    instance.corner(main, 5)
    local mainStroke = instance.stroke(main, Color3.fromRGB(48, 48, 48), 1, 0.5)
    instance.padding(main, 9, 9, 9, 9)
    tb:bind(main, "BackgroundColor3", "outer")
    tb:bind(mainStroke, "Color", "hover")

    local uiScale = instance.create("UIScale", {
        Name = "WindowScale",
        Scale = 1,
        Parent = main,
    }) :: UIScale

    -- Top bar (.top: height 36px, flush above .body)
    local top = instance.create("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        ZIndex = 10,
        Parent = main,
    })

    -- Brand drag tab (.brand: width 156px, height 36px, panel bg, flush with sidebar below)
    local brand = instance.create("Frame", {
        Name = "Brand",
        BackgroundColor3 = Color3.fromRGB(34, 34, 34),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(SIDEBAR_EXPANDED, 36),
        ZIndex = 11,
        Parent = top,
    })
    instance.corner(brand, 4)
    tb:bind(brand, "BackgroundColor3", "panel")

    -- Flatten bottom corners of brand so it merges seamlessly with sidebar below
    local brandBottomBridge = instance.create("Frame", {
        Name = "BottomBridge",
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.new(0, 0, 1, -6),
        BackgroundColor3 = Color3.fromRGB(34, 34, 34),
        BorderSizePixel = 0,
        ZIndex = 10,
        Parent = brand,
    })
    tb:bind(brandBottomBridge, "BackgroundColor3", "panel")

    local brandInner = instance.create("Frame", {
        Name = "Inner",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 12,
        Parent = brand,
    })
    local brandPad = instance.padding(brandInner, 0, 10, 0, 12)

    local brandIcon = icons.create(props.Icon or props.icon or "layout-grid", {
        Name = "BrandIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0.5, -7),
        ZIndex = 12,
        Parent = brandInner,
    })
    if brandIcon then
        tb:bind(brandIcon, "ImageColor3", "text")
    end

    local brandLabel = instance.create("TextLabel", {
        Name = "BrandTitle",
        Text = winTitle,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if brandIcon then 23 else 0, 0),
        Size = UDim2.new(1, if brandIcon then -23 else 0, 1, 0),
        ZIndex = 12,
        Parent = brandInner,
    })
    tb:bind(brandLabel, "TextColor3", "text")

    -- Helper for 26x26 topbar icon buttons (.ib)
    local function makeTopIconBtn(name: string, iconName: string, pos: UDim2): (TextButton, ImageLabel?)
        local btn = instance.create("TextButton", {
            Name = name,
            Text = "",
            BackgroundColor3 = Color3.fromRGB(56, 56, 56),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(26, 26),
            Position = pos,
            ZIndex = 12,
            Parent = top,
        }) :: TextButton
        instance.corner(btn, 4)

        local ic = icons.create(iconName, {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(14, 14),
            ZIndex = 13,
            Parent = btn,
        })
        if ic then
            tb:bind(ic, "ImageColor3", "muted")
        end
        return btn, ic
    end

    -- Collapse sidebar button
    local collapseBtn, collapseIcon = makeTopIconBtn("CollapseBtn", "chevrons-left", UDim2.new(0, SIDEBAR_EXPANDED + 5, 0.5, -13))

    -- Global Search bar (.searchwrap)
    local searchWrap = instance.create("Frame", {
        Name = "SearchWrap",
        Position = UDim2.new(0, SIDEBAR_EXPANDED + 36, 0, 4),
        Size = UDim2.new(1, -(SIDEBAR_EXPANDED + 36 + 126), 0, 28),
        BackgroundTransparency = 1,
        ZIndex = 12,
        Parent = top,
    })

    local searchIcon = icons.create("search", {
        Name = "SearchIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 4, 0.5, -7),
        ZIndex = 13,
        Parent = searchWrap,
    })
    if searchIcon then
        tb:bind(searchIcon, "ImageColor3", "muted")
    end

    local searchBox = instance.create("TextBox", {
        Name = "SearchInput",
        Text = "",
        PlaceholderText = "Search features...",
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        PlaceholderColor3 = Color3.fromRGB(153, 153, 153),
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(24, 0),
        Size = UDim2.new(1, -26, 1, 0),
        ZIndex = 13,
        Parent = searchWrap,
    }) :: TextBox
    tb:bind(searchBox, "TextColor3", "text")
    tb:bind(searchBox, "PlaceholderColor3", "muted")

    -- Search Results Popover (.searchpop: 340px wide, max-height 250px)
    local searchPop = instance.create("ScrollingFrame", {
        Name = "SearchPopup",
        Position = UDim2.fromOffset(SIDEBAR_EXPANDED + 36, 36),
        Size = UDim2.fromOffset(340, 0),
        BackgroundColor3 = Color3.fromRGB(48, 48, 48),
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        ZIndex = 36,
        Parent = main,
    })
    instance.corner(searchPop, 4)
    instance.padding(searchPop, 4, 4, 4, 4)
    local spStroke = instance.stroke(searchPop, Color3.fromRGB(56, 56, 56), 1, 0.35)
    instance.list(searchPop, { Padding = UDim.new(0, 2) })
    tb:bind(searchPop, "BackgroundColor3", "pop")
    tb:bind(spStroke, "Color", "hover")

    -- 4 Topbar Right Buttons: Updates, Settings, Minimize, Hide
    local updateBtn = makeTopIconBtn("UpdateBtn", "upload", UDim2.new(1, -119, 0.5, -13))
    local updateDot = instance.create("Frame", {
        Name = "Dot",
        Size = UDim2.fromOffset(5, 5),
        Position = UDim2.new(1, -8, 0, 3),
        BackgroundColor3 = Color3.fromRGB(204, 204, 204),
        BorderSizePixel = 0,
        ZIndex = 14,
        Parent = updateBtn,
    })
    instance.corner(updateDot, 3)
    tb:bind(updateDot, "BackgroundColor3", "accent")

    local settingsBtn = makeTopIconBtn("SettingsBtn", "settings", UDim2.new(1, -88, 0.5, -13))
    local minBtn = makeTopIconBtn("MinimizeBtn", "minus", UDim2.new(1, -57, 0.5, -13))
    local hideBtn = makeTopIconBtn("HideButton", "x", UDim2.new(1, -26, 0.5, -13))

    -- Body Container (.body: flush at y = 36px, main bg, rounded 0 4 4 4)
    local body = instance.create("Frame", {
        Name = "Body",
        Size = UDim2.new(1, 0, 1, -36),
        Position = UDim2.fromOffset(0, 36),
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = main,
    })
    instance.corner(body, 4)
    tb:bind(body, "BackgroundColor3", "main")

    -- Sidebar (aside: width 156px, panel bg, padding 8px 5px)
    local sidebar = instance.create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, SIDEBAR_EXPANDED, 1, 0),
        BackgroundColor3 = Color3.fromRGB(34, 34, 34),
        BorderSizePixel = 0,
        Parent = body,
    })
    instance.corner(sidebar, 4)
    instance.padding(sidebar, 8, 5, 6, 5)
    tb:bind(sidebar, "BackgroundColor3", "panel")

    local nav = instance.create("ScrollingFrame", {
        Name = "Navigation",
        Size = UDim2.new(1, 0, 1, -46),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = sidebar,
    })
    tb:bind(nav, "ScrollBarImageColor3", "muted")
    instance.list(nav, { Padding = UDim.new(0, 3) })

    -- Favorites Nav Button at top of sidebar (matching HTML star Favorites)
    local favBtn = instance.create("TextButton", {
        Name = "Favorites_NavButton",
        Text = "",
        BackgroundColor3 = Color3.fromRGB(48, 48, 48),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        LayoutOrder = 0,
        Parent = nav,
    })
    instance.corner(favBtn, 4)
    local favPad = instance.padding(favBtn, 0, 8, 0, 9)

    local favIcon = icons.create("star", {
        Name = "FavIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 0, 0.5, -7),
        ImageColor3 = Color3.fromRGB(153, 153, 153),
        Parent = favBtn,
    })

    local favLabel = instance.create("TextLabel", {
        Name = "FavLabel",
        Text = "Favorites",
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(153, 153, 153),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(23, 0),
        Size = UDim2.new(1, -23, 1, 0),
        Parent = favBtn,
    })

    -- LocalPlayer Profile Footer (.profile: 29x29 avatar + 3-line identity)
    local localPlayer = runtime.getLocalPlayer()
    local profileName = if localPlayer then (localPlayer.DisplayName or localPlayer.Name) else "[Guest]"
    local profileId = if localPlayer then tostring(localPlayer.UserId) else "0"

    local profile = instance.create("Frame", {
        Name = "ProfileFooter",
        Size = UDim2.new(1, 0, 0, 42),
        Position = UDim2.new(0, 0, 1, -42),
        BackgroundTransparency = 1,
        Parent = sidebar,
    })
    instance.padding(profile, 4, 4, 2, 4)

    local avatar = instance.create("Frame", {
        Name = "Avatar",
        Size = UDim2.fromOffset(29, 29),
        Position = UDim2.new(0, 0, 0.5, -14),
        BackgroundColor3 = Color3.fromRGB(56, 56, 56),
        BorderSizePixel = 0,
        Parent = profile,
    })
    instance.corner(avatar, 15)
    tb:bind(avatar, "BackgroundColor3", "hover")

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
        Position = UDim2.fromOffset(37, 0),
        Size = UDim2.new(1, -37, 1, 0),
        Parent = profile,
    })

    local statusLine = instance.create("TextLabel", {
        Text = props.Plan or props.plan or "Active",
        Font = Enum.Font.Gotham,
        TextSize = 9,
        TextColor3 = Color3.fromRGB(153, 153, 153),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 1),
        Size = UDim2.new(1, 0, 0, 11),
        Parent = identityHolder,
    })
    tb:bind(statusLine, "TextColor3", "muted")

    local nameLine = instance.create("TextLabel", {
        Text = profileName,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 12),
        Size = UDim2.new(1, 0, 0, 14),
        Parent = identityHolder,
    })
    tb:bind(nameLine, "TextColor3", "text")

    local idLine = instance.create("TextLabel", {
        Text = "ID " .. profileId,
        Font = Enum.Font.Gotham,
        TextSize = 9,
        TextColor3 = Color3.fromRGB(153, 153, 153),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 26),
        Size = UDim2.new(1, 0, 0, 11),
        Parent = identityHolder,
    })
    tb:bind(idLine, "TextColor3", "muted")

    -- Main Content Area
    local contentArea = instance.create("Frame", {
        Name = "ContentArea",
        Size = UDim2.new(1, -SIDEBAR_EXPANDED, 1, 0),
        Position = UDim2.fromOffset(SIDEBAR_EXPANDED, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = body,
    })

    -- Favorites Page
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
    instance.padding(favPage, 9, 9, 9, 9)
    instance.list(favPage, { Padding = UDim.new(0, 6) })

    -- Resize Grip (.resize: crisp bottom-right L-bracket matching CSS :after)
    local resizeGrip = instance.create("TextButton", {
        Name = "ResizeGrip",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -18, 1, -18),
        ZIndex = 20,
        Parent = main,
    })
    local gripH = instance.create("Frame", {
        Size = UDim2.fromOffset(9, 1),
        Position = UDim2.new(1, -12, 1, -4),
        BackgroundColor3 = Color3.fromRGB(153, 153, 153),
        BorderSizePixel = 0,
        ZIndex = 21,
        Parent = resizeGrip,
    })
    local gripV = instance.create("Frame", {
        Size = UDim2.fromOffset(1, 9),
        Position = UDim2.new(1, -4, 1, -12),
        BackgroundColor3 = Color3.fromRGB(153, 153, 153),
        BorderSizePixel = 0,
        ZIndex = 21,
        Parent = resizeGrip,
    })
    tb:bind(gripH, "BackgroundColor3", "muted")
    tb:bind(gripV, "BackgroundColor3", "muted")

    -- Reopen Pill Button (.reopen: top 14, left 14, #292929)
    local reopen = instance.create("TextButton", {
        Name = "ReopenPill",
        Text = "Show interface",
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        BackgroundColor3 = Color3.fromRGB(41, 41, 41),
        Size = UDim2.fromOffset(118, 32),
        Position = UDim2.fromOffset(14, 14),
        Visible = false,
        Parent = screenGui,
    })
    instance.corner(reopen, 4)
    local reopenStroke = instance.stroke(reopen, Color3.fromRGB(56, 56, 56), 1, 0.35)
    tb:bind(reopen, "BackgroundColor3", "pop")
    tb:bind(reopen, "TextColor3", "text")
    tb:bind(reopenStroke, "Color", "hover")

    local self = setmetatable({
        _gui = screenGui,
        _mainFrame = main,
        _uiScale = uiScale,
        _reopenBtn = reopen,
        _brand = brand,
        _brandPad = brandPad,
        _brandIcon = brandIcon,
        _brandLabel = brandLabel,
        _collapseBtn = collapseBtn,
        _collapseIcon = collapseIcon,
        _searchWrap = searchWrap,
        _searchBox = searchBox,
        _searchPop = searchPop,
        _sidebar = sidebar,
        _sidebarNav = nav,
        _favBtn = favBtn,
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
        _controlEntries = {} :: { any },
        _pins = {} :: { [string]: boolean },
        _profiles = {} :: { [string]: any },
        _profile = "Default",
        _themeName = initialTheme,
        _density = "Standard",
        _scale = 1.0,
        _collapsed = false,
        _touch = false,
        _animations = true,
        _navOrderCounter = 1,
    }, window)

    -- Hover feedback on all topbar icon buttons
    for _, btn in ipairs({ collapseBtn, updateBtn, settingsBtn, minBtn, hideBtn }) do
        instance.attachHover(btn, tb, "transparent", "hover", nil, runtime, function()
            return self._animations
        end)
    end

    local popMgr = popover.new(self)
    local notifStack = notification.new(main, tb, function()
        return self._animations
    end)
    self._popover = popMgr
    self._notification = notifStack

    -- Draggable & viewport-clamped Resizable
    self._cleanupDrag = drag.makeDraggable(brand, main, {
        scaleFn = function() return self._scale end,
        onStart = function()
            popMgr:Close()
            searchPop.Visible = false
        end,
    })
    self._cleanupResize = drag.makeResizable(resizeGrip, main, Vector2.new(320, 240), {
        scaleFn = function() return self._scale end,
        onStart = function()
            popMgr:Close()
            searchPop.Visible = false
        end,
        onResize = function()
            for _, t in ipairs(self._tabs) do
                if t._selected then t:Reflow() end
            end
        end,
    })

    -- Topbar button actions
    collapseBtn.MouseButton1Click:Connect(function()
        self:SetCollapsed(not self._collapsed)
    end)

    settingsBtn.MouseButton1Click:Connect(function()
        searchPop.Visible = false
        popMgr:OpenSettings(settingsBtn)
    end)

    updateBtn.MouseButton1Click:Connect(function()
        searchPop.Visible = false
        popMgr:Open("Updates", updateBtn, "update", 240, 126, function(b)
            local function rowLine(k: string, v: string, order: number)
                local r = instance.create("Frame", {
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundTransparency = 1,
                    LayoutOrder = order,
                    ZIndex = 32,
                    Parent = b,
                })
                local l = instance.create("TextLabel", {
                    Text = k,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 11,
                    TextColor3 = tb:get("text"),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(0.6, 1),
                    ZIndex = 33,
                    Parent = r,
                })
                local rv = instance.create("TextLabel", {
                    Text = v,
                    Font = Enum.Font.Gotham,
                    TextSize = 11,
                    TextColor3 = tb:get("muted"),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    Position = UDim2.fromScale(0.6, 0),
                    Size = UDim2.fromScale(0.4, 1),
                    ZIndex = 33,
                    Parent = r,
                })
                tb:bind(l, "TextColor3", "text")
                tb:bind(rv, "TextColor3", "muted")
            end
            rowLine("Installed", "v" .. tostring(framework.Version or "18.0"), 1)
            rowLine("Status", "Up to date", 2)
            updateDot.Visible = false
        end)
    end)

    minBtn.MouseButton1Click:Connect(function()
        self:SetVisible(false)
    end)
    hideBtn.MouseButton1Click:Connect(function()
        self:SetVisible(false)
    end)
    reopen.MouseButton1Click:Connect(function()
        self:SetVisible(true)
    end)

    -- Favorites button wiring
    local favHovered = false
    local function paintFav(animated: boolean)
        local isSel = self._favActive
        local bg = if favHovered and not isSel then tb:get("hover") elseif isSel then tb:get("selected") else tb:get("panel")
        local tr = if isSel or favHovered then 0 else 1
        local fg = if isSel then tb:get("text") else tb:get("muted")
        favLabel.Font = if isSel then Enum.Font.GothamBold else Enum.Font.GothamMedium
        local info = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        if animated and self._animations then
            runtime.tween(favBtn, info, { BackgroundColor3 = bg, BackgroundTransparency = tr }, true)
            runtime.tween(favLabel, info, { TextColor3 = fg }, true)
            if favIcon then runtime.tween(favIcon, info, { ImageColor3 = fg }, true) end
        else
            favBtn.BackgroundColor3 = bg
            favBtn.BackgroundTransparency = tr
            favLabel.TextColor3 = fg
            if favIcon then favIcon.ImageColor3 = fg end
        end
    end
    self._paintFav = paintFav

    favBtn.MouseEnter:Connect(function()
        favHovered = true
        paintFav(true)
    end)
    favBtn.MouseLeave:Connect(function()
        favHovered = false
        paintFav(true)
    end)
    tb:onChange(function()
        paintFav(false)
    end)
    favBtn.MouseButton1Click:Connect(function()
        self:_showFavorites()
    end)

    -- Live Search Popup wiring
    local function paintSearch()
        for _, ch in ipairs(searchPop:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        local q = searchBox.Text:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        if q == "" then
            searchPop.Visible = false
            return
        end

        local matches = {}
        for _, entry in ipairs(self._controlEntries) do
            local hay = (entry.label .. " " .. entry.tab._name .. " " .. entry.group._title):lower()
            if hay:find(q, 1, true) then
                table.insert(matches, entry)
                if #matches >= 12 then break end
            end
        end

        if #matches == 0 then
            local empty = instance.create("TextLabel", {
                Text = "No results.",
                Font = Enum.Font.Gotham,
                TextSize = 11,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 26),
                ZIndex = 37,
                Parent = searchPop,
            })
            instance.padding(empty, 0, 6, 0, 6)
            searchPop.Size = UDim2.fromOffset(math.min(340, math.max(180, searchWrap.AbsoluteSize.X)), 34)
            searchPop.Visible = true
            return
        end

        for idx, entry in ipairs(matches) do
            local resBtn = instance.create("TextButton", {
                Name = "Result_" .. tostring(idx),
                Text = "",
                BackgroundColor3 = if idx == 1 then tb:get("hover") else tb:get("pop"),
                BackgroundTransparency = if idx == 1 then 0 else 1,
                Size = UDim2.new(1, 0, 0, 27),
                LayoutOrder = idx,
                ZIndex = 37,
                Parent = searchPop,
            })
            instance.corner(resBtn, 3)
            instance.padding(resBtn, 0, 7, 0, 7)
            instance.attachHover(resBtn, tb, "transparent", "hover", nil, runtime, function()
                return self._animations
            end)

            local ic = icons.create("search", {
                Size = UDim2.fromOffset(12, 12),
                Position = UDim2.new(0, 0, 0.5, -6),
                ZIndex = 38,
                Parent = resBtn,
            })
            if ic then tb:bind(ic, "ImageColor3", "muted") end

            local lbl = instance.create("TextLabel", {
                Text = entry.label,
                Font = Enum.Font.GothamMedium,
                TextSize = 11,
                TextColor3 = tb:get("text"),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(18, 0),
                Size = UDim2.new(0.62, -18, 1, 0),
                ZIndex = 38,
                Parent = resBtn,
            })
            tb:bind(lbl, "TextColor3", "text")

            local ctx = instance.create("TextLabel", {
                Text = entry.tab._name,
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextColor3 = tb:get("muted"),
                TextXAlignment = Enum.TextXAlignment.Right,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0.62, 0),
                Size = UDim2.fromScale(0.38, 1),
                ZIndex = 38,
                Parent = resBtn,
            })
            tb:bind(ctx, "TextColor3", "muted")

            resBtn.MouseButton1Click:Connect(function()
                searchPop.Visible = false
                searchBox.Text = ""
                entry.group:SetFolded(false)
                entry.tab:Select()
                -- Flash highlight border on matched control row (matching HTML 1.3s .highlight)
                if entry.row and entry.row.Parent then
                    local hl = instance.stroke(entry.row, tb:get("muted"), 1, 0)
                    task.delay(1.3, function()
                        if hl and hl.Parent then hl:Destroy() end
                    end)
                end
            end)
        end

        local w = math.min(340, math.max(200, searchWrap.AbsoluteSize.X))
        local h = math.min(250, #matches * 29 + 8)
        searchPop.Size = UDim2.fromOffset(w, h)
        searchPop.Visible = true
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(paintSearch)
    searchBox.Focused:Connect(paintSearch)
    searchBox.FocusLost:Connect(function()
        task.delay(0.15, function()
            if not searchBox:IsFocused() then
                searchPop.Visible = false
            end
        end)
    end)

    -- ToggleKey hotkey support
    self._toggleKeyConn = nil
    if toggleKey and runtime.UserInputService then
        self._toggleKeyConn = runtime.UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end
            if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == toggleKey then
                self:SetVisible(not self._mainFrame.Visible)
            end
        end)
    end

    self:SetTheme(initialTheme)
    return self
end

function window:_rowHeight(base: number?): number
    local b = base or 33
    if self._touch then
        return math.max(43, b + 10)
    elseif self._density == "Compact" then
        return math.max(28, b - 5)
    end
    return b
end

function window:_registerControlRow(row: Frame, flag: string?, label: string, grp: any, elem: any)
    local entry = {
        row = row,
        flag = flag,
        label = label,
        group = grp,
        tab = grp._tab,
        elem = elem,
    }
    table.insert(self._controlEntries, entry)

    -- Right-click context menu on every control row (Pin to Favorites + Reset default)
    if flag and flag ~= "" then
        row.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                local pinned = self._pins[flag] == true
                self._popover:OpenContextMenu(row, {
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
                            if self._favActive then
                                self:_renderFavorites()
                            end
                        end,
                    },
                    {
                        label = "Reset defaults",
                        icon = "rotate-ccw",
                        onClick = function()
                            self:Reset(flag)
                            self:Notify("Default value restored")
                        end,
                    },
                })
            end
        end)
    end
end

function window:_setFavoritesActive(active: boolean)
    self._favActive = active
    self._favPage.Visible = active
    if self._paintFav then
        self._paintFav(true)
    end
end

function window:_renderFavorites()
    local tb = self._themeBinder
    for _, ch in ipairs(self._favPage:GetChildren()) do
        if ch:IsA("GuiObject") then ch:Destroy() end
    end

    local pinnedList = {}
    for _, entry in ipairs(self._controlEntries) do
        if entry.flag and self._pins[entry.flag] then
            table.insert(pinnedList, entry)
        end
    end

    if #pinnedList == 0 then
        local empty = instance.create("TextLabel", {
            Text = "No pinned features. Right-click any control to add it to Favorites.",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 28),
            Parent = self._favPage,
        })
        tb:bind(empty, "TextColor3", "muted")
        return
    end

    local card = instance.create("Frame", {
        Name = "FavoritesPanel",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("panel"),
        BorderSizePixel = 0,
        Parent = self._favPage,
    })
    instance.corner(card, 5)
    instance.padding(card, 8, 8, 8, 8)
    instance.list(card, { Padding = UDim.new(0, 5) })
    tb:bind(card, "BackgroundColor3", "panel")

    local hdr = instance.create("TextLabel", {
        Text = "Favorites",
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 22),
        Parent = card,
    })
    tb:bind(hdr, "TextColor3", "text")

    for _, entry in ipairs(pinnedList) do
        local jumpRow = instance.create("TextButton", {
            Text = "",
            BackgroundColor3 = tb:get("row"),
            Size = UDim2.new(1, 0, 0, 32),
            Parent = card,
        })
        instance.corner(jumpRow, 4)
        instance.padding(jumpRow, 0, 8, 0, 8)
        instance.attachHover(jumpRow, tb, "row", "hover", nil, runtime, function() return self._animations end)

        local lbl = instance.create("TextLabel", {
            Text = entry.label,
            Font = Enum.Font.GothamMedium,
            TextSize = 11,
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
            TextSize = 10,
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

function window:_showFavorites()
    self._popover:Close()
    for _, t in ipairs(self._tabs) do
        t._selected = false
        t._page.Visible = false
        t._applyNavVisual(true)
    end
    self:_setFavoritesActive(true)
    self:_renderFavorites()
end

-- Accordion Category matching HTML .cat (.open -> background main, header bg row, rotating chevron, smooth height reveal)
function window:CreateCategory(name: string, iconName: string?)
    local tb = self._themeBinder
    local order = self._navOrderCounter
    self._navOrderCounter += 1

    local catFrame = instance.create("Frame", {
        Name = name .. "_Category",
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = tb:get("panel"),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = order,
        Parent = self._sidebarNav,
    })
    instance.corner(catFrame, 4)

    local catBtn = instance.create("TextButton", {
        Name = "CategoryButton",
        Text = "",
        BackgroundColor3 = tb:get("row"),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        Parent = catFrame,
    })
    local catPad = instance.padding(catBtn, 0, 8, 0, 9)

    local catIcon = icons.create(iconName or "folder", {
        Name = "CatIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 0, 0.5, -7),
        ImageColor3 = tb:get("muted"),
        Parent = catBtn,
    })

    local catLabel = instance.create("TextLabel", {
        Name = "CatLabel",
        Text = name,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = tb:get("muted"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(23, 0),
        Size = UDim2.new(1, -36, 1, 0),
        Parent = catBtn,
    })

    local catChev = icons.create("chevron-right", {
        Name = "Chevron",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(11, 11),
        Position = UDim2.new(1, -5, 0.5, 0),
        ImageColor3 = tb:get("muted"),
        Parent = catBtn,
    })

    local subList = instance.create("Frame", {
        Name = "SubList",
        Position = UDim2.fromOffset(0, 32),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = catFrame,
    })
    instance.padding(subList, 3, 5, 5, 5)
    instance.list(subList, { Padding = UDim.new(0, 2) })

    local catObj: any = {
        _window = self,
        _name = name,
        _frame = catFrame,
        _btn = catBtn,
        _pad = catPad,
        _icon = catIcon,
        _label = catLabel,
        _chev = catChev,
        _subList = subList,
        _tabs = {},
        _open = false,
        _hovered = false,
    }

    local function updateCatVisual(animated: boolean)
        local open = catObj._open and not self._collapsed
        local targetH = if open then (32 + 8 + (#catObj._tabs * 29)) else 32
        local info = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

        catLabel.Font = if open then Enum.Font.GothamBold else Enum.Font.GothamMedium
        local headerBg = if open then tb:get("row") elseif catObj._hovered then tb:get("hover") else tb:get("panel")
        local headerTr = if open or catObj._hovered then 0 else 1
        local fg = if open then tb:get("text") else tb:get("muted")

        catFrame.BackgroundColor3 = tb:get("main")
        catFrame.BackgroundTransparency = if open then 0 else 1

        if animated and self._animations then
            runtime.tween(catFrame, info, { Size = UDim2.new(1, 0, 0, targetH) }, true)
            runtime.tween(catBtn, info, { BackgroundColor3 = headerBg, BackgroundTransparency = headerTr }, true)
            runtime.tween(catLabel, info, { TextColor3 = fg }, true)
            if catIcon then runtime.tween(catIcon, info, { ImageColor3 = fg }, true) end
            if catChev then runtime.tween(catChev, info, { Rotation = if open then 90 else 0, ImageColor3 = fg }, true) end
        else
            catFrame.Size = UDim2.new(1, 0, 0, targetH)
            catBtn.BackgroundColor3 = headerBg
            catBtn.BackgroundTransparency = headerTr
            catLabel.TextColor3 = fg
            if catIcon then catIcon.ImageColor3 = fg end
            if catChev then
                catChev.Rotation = if open then 90 else 0
                catChev.ImageColor3 = fg
            end
        end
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
            catPad.PaddingLeft = UDim.new(0, 9)
            catPad.PaddingRight = UDim.new(0, 8)
            if catIcon then
                catIcon.AnchorPoint = Vector2.new(0, 0)
                catIcon.Position = UDim2.new(0, 0, 0.5, -7)
            end
        end
        updateCatVisual(false)
    end

    catObj.CreateTab = function(_, propsOrTitle: any)
        local t = tab.new(self, propsOrTitle, nil, catObj)
        table.insert(catObj._tabs, t)
        table.insert(self._tabs, t)
        if #self._tabs == 1 then
            self:_expandCategory(catObj)
            t:Select()
        else
            updateCatVisual(false)
        end
        return t
    end

    catBtn.MouseEnter:Connect(function()
        catObj._hovered = true
        updateCatVisual(true)
    end)
    catBtn.MouseLeave:Connect(function()
        catObj._hovered = false
        updateCatVisual(true)
    end)
    catBtn.MouseButton1Click:Connect(function()
        if self._collapsed then
            self:SetCollapsed(false)
            self:_expandCategory(catObj)
        elseif catObj._open then
            catObj._open = false
            updateCatVisual(true)
        else
            self:_expandCategory(catObj)
        end
    end)

    tb:onChange(function()
        updateCatVisual(false)
    end)

    table.insert(self._categories, catObj)
    updateCatVisual(false)
    return catObj
end

function window:_expandCategory(targetCat: any)
    for _, c in ipairs(self._categories) do
        c._open = (c == targetCat)
        c._updateVisual(true)
    end
end

function window:SetCollapsed(collapsed: boolean)
    self._collapsed = collapsed
    local sideW = if collapsed then SIDEBAR_COLLAPSED else SIDEBAR_EXPANDED
    local info = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    self._brandLabel.Visible = not collapsed
    self._identityHolder.Visible = not collapsed
    self._favLabel.Visible = not collapsed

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
        self._brandPad.PaddingLeft = UDim.new(0, 12)
        self._brandPad.PaddingRight = UDim.new(0, 10)
        if self._brandIcon then
            self._brandIcon.AnchorPoint = Vector2.new(0, 0)
            self._brandIcon.Position = UDim2.new(0, 0, 0.5, -7)
        end
        self._favPad.PaddingLeft = UDim.new(0, 9)
        self._favPad.PaddingRight = UDim.new(0, 8)
        if self._favIcon then
            self._favIcon.AnchorPoint = Vector2.new(0, 0)
            self._favIcon.Position = UDim2.new(0, 0, 0.5, -7)
        end
    end

    if self._collapseIcon then
        local ic = icons.get(if collapsed then "chevrons-right" else "chevrons-left")
        if ic then self._collapseIcon.Image = ic end
    end

    for _, t in ipairs(self._tabs) do
        t:_setCollapsed(collapsed)
    end
    for _, c in ipairs(self._categories) do
        c._setCollapsed(collapsed)
    end

    runtime.tween(self._brand, info, { Size = UDim2.fromOffset(sideW, 36) }, self._animations)
    runtime.tween(self._collapseBtn, info, { Position = UDim2.new(0, sideW + 5, 0.5, -13) }, self._animations)
    runtime.tween(self._searchWrap, info, {
        Position = UDim2.new(0, sideW + 36, 0, 4),
        Size = UDim2.new(1, -(sideW + 36 + 126), 0, 28),
    }, self._animations)
    self._searchPop.Position = UDim2.fromOffset(sideW + 36, 36)
    runtime.tween(self._sidebar, info, { Size = UDim2.new(0, sideW, 1, 0) }, self._animations)
    runtime.tween(self._contentArea, info, {
        Position = UDim2.fromOffset(sideW, 0),
        Size = UDim2.new(1, -sideW, 1, 0),
    }, self._animations)
end

function window:SetDensity(density: string)
    self._density = if density == "Compact" then "Compact" else "Standard"
    self._layoutSignal:Fire()
end

function window:SetTouch(enabled: boolean)
    self._touch = enabled == true
    self._layoutSignal:Fire()
end

function window:SetScale(scale: number)
    self._scale = math.clamp(scale, 0.75, 1.25)
    self._uiScale.Scale = self._scale
    drag.clampWindow(self._mainFrame, function() return self._scale end)
end

function window:SetVisible(visible: boolean)
    self._popover:Close()
    self._searchPop.Visible = false
    self._mainFrame.Visible = visible
    self._reopenBtn.Visible = not visible
    if visible then
        drag.clampWindow(self._mainFrame, function() return self._scale end)
    end
end

function window:SetTheme(themeNameOrTable: any)
    if typeof(themeNameOrTable) == "string" then
        self._themeName = themeNameOrTable
    else
        self._themeName = "Custom"
    end
    local palette = themes.resolve(themeNameOrTable)
    self._themeBinder:apply(palette)
end

function window:CreateTab(propsOrTitle: any, optionalIcon: any)
    local t = tab.new(self, propsOrTitle, optionalIcon, nil)
    t._navBtn.LayoutOrder = self._navOrderCounter
    self._navOrderCounter += 1
    table.insert(self._tabs, t)
    if #self._tabs == 1 then
        t:Select()
    end
    return t
end

function window:Notify(props: { title: string?, message: string, duration: number?, icon: (string | number)? } | string)
    self._notification:Notify(props)
end

function window:Confirm(title: string, text: string, onConfirm: () -> ())
    self._popover:Confirm(title, text, onConfirm)
end

function window:Get(flag: string): any
    return self._registry:get(flag)
end

function window:Set(flag: string, value: any): any
    return self._registry:set(flag, value)
end

function window:On(flag: string, callback: (val: any, old: any) -> ()): any
    return self._registry:on(flag, callback)
end

function window:Reset(flag: string): any
    return self._registry:reset(flag)
end

function window:Snapshot(): { [string]: any }
    return self._registry:snapshot()
end

function window:Restore(data: { [string]: any })
    self._registry:restore(data)
end

function window:Destroy()
    if self._cleanupDrag then self._cleanupDrag() end
    if self._cleanupResize then self._cleanupResize() end
    if self._toggleKeyConn then self._toggleKeyConn:Disconnect() end
    self._popover:Destroy()
    self._layoutSignal:Destroy()
    self._themeBinder:destroy()
    self._registry:destroy()
    self._notification:Destroy()
    self._gui:Destroy()
end

return window
