--!strict
-- src/components/tab.lua
-- Tab page element and sidebar navigator item

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local icons = require(utility.icons)
local group = require(script.Parent.group)

local tab = {}
tab.__index = tab

function tab.new(window: any, propsOrTitle: any, optionalIcon: any)
    local props: { [string]: any } = if typeof(propsOrTitle) == "string"
        then { Title = propsOrTitle, Icon = optionalIcon }
        else (propsOrTitle or {})
    local themeBinder = window._themeBinder

    local tabName = props.Title or props.title or props.Name or props.name or "Tab"
    local tabIcon = props.Icon or props.icon

    -- Sidebar item
    local navBtn = instance.create("TextButton", {
        Name = tabName .. "_NavButton",
        Text = "",
        BackgroundColor3 = Color3.fromRGB(48, 48, 48),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        Parent = window._sidebarNav,
    })
    instance.corner(navBtn, 4)
    instance.padding(navBtn, 0, 9, 0, 9)

    local navIcon = icons.create(tabIcon, {
        Name = "TabIcon",
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 0, 0.5, -7),
        ImageColor3 = Color3.fromRGB(153, 153, 153),
        Parent = navBtn,
    })

    local navLabel = instance.create("TextLabel", {
        Name = "TabLabel",
        Text = tabName,
        TextColor3 = Color3.fromRGB(153, 153, 153),
        Font = Enum.Font.SourceSansBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if navIcon then 20 else 0, 0),
        Size = UDim2.new(1, if navIcon then -20 else 0, 1, 0),
        Parent = navBtn,
    })

    -- Page stack
    local page = instance.create("ScrollingFrame", {
        Name = tabName .. "_Page",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        Visible = false,
        Parent = window._contentArea,
    })
    instance.padding(page, 9, 9, 9, 9)
    instance.list(page, {
        Padding = UDim.new(0, 9),
    })

    local self = setmetatable({
        _window = window,
        _name = tabName,
        _navBtn = navBtn,
        _navIcon = navIcon,
        _navLabel = navLabel,
        _page = page,
        _stack = page,
        _groups = {},
    }, tab)

    navBtn.MouseButton1Click:Connect(function()
        self:Select()
    end)

    return self
end

function tab:Select()
    for _, t in ipairs(self._window._tabs) do
        t._page.Visible = false
        t._navBtn.BackgroundTransparency = 1
        t._navLabel.TextColor3 = Color3.fromRGB(153, 153, 153)
        if t._navIcon then
            t._navIcon.ImageColor3 = Color3.fromRGB(153, 153, 153)
        end
    end
    self._page.Visible = true
    self._navBtn.BackgroundTransparency = 0
    self._navBtn.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
    self._navLabel.TextColor3 = Color3.fromRGB(221, 221, 221)
    if self._navIcon then
        self._navIcon.ImageColor3 = Color3.fromRGB(221, 221, 221)
    end
end

function tab:CreateGroup(propsOrTitle: any, optionalIcon: any)
    local grp = group.new(self, propsOrTitle, optionalIcon)
    table.insert(self._groups, grp)
    return grp
end

-- Passthroughs
function tab:CreateButton(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateButton(props)
end

function tab:CreateToggle(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateToggle(props)
end

function tab:CreateSlider(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateSlider(props)
end

function tab:CreateDropdown(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateDropdown(props)
end

function tab:CreateColorPicker(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateColorPicker(props)
end

function tab:CreateKeybind(props: { [string]: any })
    local defaultGroup = self._groups[1] or self:CreateGroup({ Title = self._name })
    return defaultGroup:CreateKeybind(props)
end

return tab
