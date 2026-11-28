--!strict
-- src/components/window.lua
-- Top-level Window component managing layout, themes, sidebar, and tabs

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local themeBinder = require(utility.themeBinder)
local registry = require(utility.registry)
local drag = require(utility.drag)
local icons = require(utility.icons)

local themes = require(script.Parent.Parent.themes)
local notification = require(script.Parent.notification)
local tab = require(script.Parent.tab)

local window = {}
window.__index = window

function window.new(framework: any, props: { [string]: any })
    props = props or {}
    local winTitle = props.Title or props.title or props.Name or props.name or "Framework V18"
    local initialTheme = props.Theme or props.theme or "Original"
    local initialSize = props.Size or props.size or UDim2.fromOffset(920, 590)
    local toggleKey = props.ToggleKey or props.toggleKey

    local guiParent = runtime.getGuiParent()
    local screenGui = instance.create("ScreenGui", {
        Name = "FrameworkV18_" .. winTitle:gsub("%s+", ""),
        ResetOnSpawn = false,
        DisplayOrder = 10,
        Parent = guiParent,
    })

    local tb = themeBinder.new()
    local reg = registry.new()

    -- Outer Window frame (920 x 590 default)
    local main = instance.create("Frame", {
        Name = "WindowFrame",
        Size = initialSize,
        Position = UDim2.fromOffset(24, 24),
        BackgroundColor3 = Color3.fromRGB(16, 16, 16),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = screenGui,
    })
    instance.corner(main, 6)
    instance.padding(main, 9, 9, 9, 9)
    tb:bind(main, "BackgroundColor3", "outer")

    -- Top bar (36px)
    local top = instance.create("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Parent = main,
    })

    local brand = instance.create("Frame", {
        Name = "Brand",
        BackgroundColor3 = Color3.fromRGB(34, 34, 34),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(156, 36),
        Parent = top,
    })
    instance.corner(brand, 4)
    instance.padding(brand, 0, 10, 0, 10)
    tb:bind(brand, "BackgroundColor3", "panel")

    local brandIcon = icons.create(props.Icon or props.icon or "layout-grid", {
        Name = "BrandIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0.5, -7),
        Parent = brand,
    })
    if brandIcon then
        tb:bind(brandIcon, "ImageColor3", "accent")
    end

    local brandLabel = instance.create("TextLabel", {
        Name = "BrandTitle",
        Text = winTitle,
        Font = Enum.Font.SourceSansBold,
        TextSize = 14,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if brandIcon then 22 else 0, 0),
        Size = UDim2.new(1, if brandIcon then -22 else 0, 1, 0),
        Parent = brand,
    })
    tb:bind(brandLabel, "TextColor3", "text")

    -- Topbar controls (close / hide / collapse)
    local hideBtn = instance.create("TextButton", {
        Name = "HideButton",
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(26, 26),
        Position = UDim2.new(1, -26, 0.5, -13),
        Parent = top,
    })
    local hideIcon = icons.create("x", {
        Name = "HideIcon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(15, 15),
        Parent = hideBtn,
    })
    if hideIcon then
        tb:bind(hideIcon, "ImageColor3", "muted")
    end

    -- Body Container
    local body = instance.create("Frame", {
        Name = "Body",
        Size = UDim2.new(1, 0, 1, -42),
        Position = UDim2.fromOffset(0, 42),
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BorderSizePixel = 0,
        Parent = main,
    })
    instance.corner(body, 4)
    tb:bind(body, "BackgroundColor3", "main")

    -- Sidebar (156px)
    local sidebar = instance.create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, 156, 1, 0),
        BackgroundColor3 = Color3.fromRGB(34, 34, 34),
        BorderSizePixel = 0,
        Parent = body,
    })
    instance.corner(sidebar, 4)
    instance.padding(sidebar, 8, 5, 8, 5)
    tb:bind(sidebar, "BackgroundColor3", "panel")

    local nav = instance.create("ScrollingFrame", {
        Name = "Navigation",
        Size = UDim2.new(1, 0, 1, -40),
        BackgroundTransparency = 1,
        ScrollBarThickness = 2,
        Parent = sidebar,
    })
    instance.list(nav, { Padding = UDim.new(0, 3) })

    -- LocalPlayer Profile footer
    local localPlayer = runtime.getLocalPlayer()
    local profileName = if localPlayer then (localPlayer.DisplayName or localPlayer.Name) else "[Guest]"
    local profileId = if localPlayer then tostring(localPlayer.UserId) else "0"

    local profile = instance.create("Frame", {
        Name = "ProfileFooter",
        Size = UDim2.new(1, 0, 0, 36),
        Position = UDim2.new(0, 0, 1, -36),
        BackgroundTransparency = 1,
        Parent = sidebar,
    })
    local avatar = instance.create("Frame", {
        Name = "Avatar",
        Size = UDim2.fromOffset(26, 26),
        Position = UDim2.new(0, 2, 0.5, -13),
        BackgroundColor3 = Color3.fromRGB(56, 56, 56),
        BorderSizePixel = 0,
        Parent = profile,
    })
    instance.corner(avatar, 13)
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

    local profileLabel = instance.create("TextLabel", {
        Name = "Identity",
        Text = profileName .. "\n<font size='10' color='#999999'>ID: " .. profileId .. "</font>",
        RichText = true,
        Font = Enum.Font.SourceSansBold,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(34, 0),
        Size = UDim2.new(1, -34, 1, 0),
        Parent = profile,
    })
    tb:bind(profileLabel, "TextColor3", "text")

    -- Content Area
    local contentArea = instance.create("Frame", {
        Name = "ContentArea",
        Size = UDim2.new(1, -162, 1, 0),
        Position = UDim2.fromOffset(162, 0),
        BackgroundTransparency = 1,
        Parent = body,
    })

    -- Resize grip
    local resizeGrip = instance.create("TextButton", {
        Name = "ResizeGrip",
        Text = "⋱",
        TextColor3 = Color3.fromRGB(153, 153, 153),
        Font = Enum.Font.SourceSansBold,
        TextSize = 14,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -18, 1, -18),
        ZIndex = 30,
        Parent = main,
    })

    -- Draggable & Resizable
    local cleanupDrag = drag.makeDraggable(brand, main)
    local cleanupResize = drag.makeResizable(resizeGrip, main, Vector2.new(320, 240))

    -- Reopen Pill Button
    local reopen = instance.create("TextButton", {
        Name = "ReopenPill",
        Text = "Show " .. winTitle,
        Font = Enum.Font.SourceSansBold,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(221, 221, 221),
        BackgroundColor3 = Color3.fromRGB(41, 41, 41),
        Size = UDim2.fromOffset(140, 34),
        Position = UDim2.fromOffset(14, 14),
        Visible = false,
        Parent = screenGui,
    })
    instance.corner(reopen, 4)

    local function setVisible(visible: boolean)
        main.Visible = visible
        reopen.Visible = not visible
    end

    hideBtn.MouseButton1Click:Connect(function()
        setVisible(false)
    end)

    reopen.MouseButton1Click:Connect(function()
        setVisible(true)
    end)

    local toggleKeyConn: RBXScriptConnection? = nil
    if toggleKey and runtime.UserInputService then
        toggleKeyConn = runtime.UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end
            if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == toggleKey then
                setVisible(not main.Visible)
            end
        end)
    end

    local notifStack = notification.new(screenGui, tb)

    local self = setmetatable({
        _gui = screenGui,
        _mainFrame = main,
        _reopenBtn = reopen,
        _sidebarNav = nav,
        _contentArea = contentArea,
        _themeBinder = tb,
        _registry = reg,
        _notification = notifStack,
        _tabs = {},
        _animations = true,
        _cleanupDrag = cleanupDrag,
        _cleanupResize = cleanupResize,
        _toggleKeyConn = toggleKeyConn,
    }, window)

    self:SetTheme(initialTheme)

    return self
end

function window:SetVisible(visible: boolean)
    self._mainFrame.Visible = visible
    self._reopenBtn.Visible = not visible
end

function window:SetTheme(themeNameOrTable: any)
    local palette = themes.resolve(themeNameOrTable)
    self._themeBinder:apply(palette)
end

function window:CreateTab(propsOrTitle: any, optionalIcon: any)
    local t = tab.new(self, propsOrTitle, optionalIcon)
    table.insert(self._tabs, t)
    if #self._tabs == 1 then
        t:Select()
    end
    return t
end

function window:Notify(props: { title: string?, message: string, duration: number? } | string)
    self._notification:Notify(props)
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
    self._themeBinder:destroy()
    self._registry:destroy()
    self._notification:Destroy()
    self._gui:Destroy()
end

return window
