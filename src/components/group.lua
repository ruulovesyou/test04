--!strict
-- src/components/group.lua
-- Scaled V18 collapsible card panel (11px padding, 30px header, Lucide & rbxassetid icon support)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local button = require(script.Parent.button)
local toggle = require(script.Parent.toggle)
local checkbox = require(script.Parent.checkbox)
local segmented = require(script.Parent.segmented)
local inputCtrl = require(script.Parent.input)
local display = require(script.Parent.display)
local slider = require(script.Parent.slider)
local dualSlider = require(script.Parent.dualSlider)
local dropdown = require(script.Parent.dropdown)
local colorpicker = require(script.Parent.colorpicker)
local keybind = require(script.Parent.keybind)
local paragraph = require(script.Parent.paragraph)
local console = require(script.Parent.console)
local container = require(script.Parent.container)
local componentDescriptor = require(script.Parent.Parent.utility.componentDescriptor)
local radioGroup = require(script.Parent.radioGroup)
local checkboxGroup = require(script.Parent.checkboxGroup)
local priorityList = require(script.Parent.priorityList)
local autocomplete = require(script.Parent.autocomplete)
local imageViewer = require(script.Parent.imageViewer)

local group = {}
group.__index = group

local VALID_COLUMNS = { Left = true, Right = true, Auto = true, Full = true }

local function normalizeColumn(value: any): string?
    if typeof(value) ~= "string" then return nil end
    local key = string.lower(value)
    if key == "left" then return "Left" end
    if key == "right" then return "Right" end
    if key == "auto" then return "Auto" end
    if key == "full" then return "Full" end
    return nil
end

function group.new(parentTab: any, propsOrTitle: any, optionalIcon: any)
    local props: { [string]: any } = if typeof(propsOrTitle) == "string"
        then { Title = propsOrTitle, Icon = optionalIcon }
        else (propsOrTitle or {})
    local window = parentTab._window
    local tb = window._themeBinder
    local isNested = parentTab._nestedHost == true
    local titleValue = props.Title or props.title
    local hasTitle = typeof(titleValue) == "string" and titleValue ~= ""
    local titleText = if hasTitle then titleValue else "Group"
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)
    local directionInput = string.lower(tostring(props.direction or props.Direction or "column"))
    local direction = if directionInput == "horizontal" or directionInput == "row" then "row" else "column"
    local showHeader = if props.header ~= nil then props.header ~= false elseif props.Header ~= nil then props.Header ~= false else (not isNested or hasTitle)
    local surface = if props.surface ~= nil then props.surface == true elseif props.Surface ~= nil then props.Surface == true else (not isNested or hasTitle)
    local panelPadding = if surface or hasTitle then style.Layout.GroupPadding else 0

    local requestedColumn = normalizeColumn(props.Column or props.column)
    local targetColumn = parentTab:_nextStack(requestedColumn)
    local rawPanelId = props.Id or props.id or props.PanelId or props.panelId
    local panelId = if typeof(rawPanelId) == "string" and rawPanelId ~= "" then rawPanelId
        elseif not isNested then string.gsub(tostring(parentTab._id or parentTab._name or "tab") .. "_" .. titleText, "[^%w_%-]", "_")
        else nil

    local panel = instance.create("Frame", {
        Name = titleText .. "_Panel",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("panel"),
        BackgroundTransparency = if surface then style.Alpha.Panel else 1,
        BorderSizePixel = 0,
        Parent = targetColumn,
    })
    instance.corner(panel, style.Radii.Panel)
    instance.padding(panel, panelPadding, panelPadding, panelPadding, panelPadding)
    instance.list(panel, { Padding = UDim.new(0, 6) })
    tb:bind(panel, "BackgroundColor3", "panel")

    local header = instance.create("TextButton", {
        Name = "Header",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, style.Layout.GroupHeaderHeight),
        LayoutOrder = 1,
        Visible = showHeader,
        Parent = panel,
    })
    instance.corner(header, style.Radii.Control)
    instance.padding(header, 0, 6, 0, 6)

    local groupIcon = icons.create(iconInput, {
        Name = "GroupIcon",
        Role = "standard",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0.5, -7),
        Parent = header,
    })
    if groupIcon and not isCustomIcon then
        tb:bind(groupIcon, "ImageColor3", "muted")
    end

    local headerLabel = instance.create("TextLabel", {
        Name = "HeaderLabel",
        Text = titleText,
        Font = Enum.Font.GothamBold,
        TextSize = style.Text.GroupTitle,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if groupIcon then 23 else 0, 0),
        Size = UDim2.new(1, if groupIcon then -44 else -20, 1, 0),
        Parent = header,
    })
    tb:bind(headerLabel, "TextColor3", "text")

    local chevron = icons.create("chevron-down", {
        Name = "Chevron",
        Role = "chevron",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(1, -8, 0.5, 0),
        Parent = header,
    })
    if chevron then
        tb:bind(chevron, "ImageColor3", "muted")
    end

    local container = instance.create("Frame", {
        Name = "ControlsContainer",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        Parent = panel,
    })
    instance.list(container, {
        FillDirection = if direction == "row" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
        Padding = UDim.new(0, tonumber(props.gap or props.Gap) or style.Layout.ControlGap),
    })

    local self = setmetatable({
        _tab = parentTab,
        _window = window,
        _title = titleText,
        _hasTitle = hasTitle,
        _nested = isNested,
        _direction = direction,
        _gap = tonumber(props.gap or props.Gap) or style.Layout.ControlGap,
        _weight = math.max(0.01, tonumber(props.weight or props.Weight) or 1),
        _panelId = panelId,
        _header = header,
        _surface = surface,
        _columnPref = requestedColumn or "Legacy",
        _panel = panel,
        _container = container,
        _chevron = chevron,
        _folded = false,
        _elements = {},
        _children = {},
    }, group)

    header.MouseButton1Click:Connect(function()
        if self._suppressNextHeaderClick then
            self._suppressNextHeaderClick = false
            return
        end
        self:SetFolded(not self._folded)
    end)

    if window._panelManager then
        window._panelManager:BindGroup(self, header)
        local savedDock = panelId and window._docks and window._docks[panelId]
        if savedDock then
            window._panelManager:DetachGroup(self, {
                Title = titleText,
                Size = Vector2.new(savedDock.size, savedDock.size),
            })
        end
    end

    return self
end

function group:SetColumn(column: string): boolean
    local normalized = normalizeColumn(column)
    if not normalized then return false end
    self._columnPref = normalized
    self._columnExplicit = true
    if self._tab and self._tab.Reflow then self._tab:Reflow() end
    if self._window._configManager then self._window._configManager:MarkDirty() end
    return true
end

function group:GetColumn(): string
    return if self._columnPref == "Legacy" then "Auto" else self._columnPref
end

function group:SetFolded(folded: boolean)
    self._folded = folded
    self._container.Visible = not folded
    if self._chevron then
        runtime.tween(
            self._chevron,
            runtime.Presets.Toggle,
            { Rotation = if folded then -90 else 0 },
            self._window._animations
        )
    end
end

local function syncGroupOrder(grp: any)
    for idx, item in ipairs(grp._elements) do
        if item and item._row then
            item._row.LayoutOrder = idx
        end
    end
end

function group:_registerElement(elem: any, flag: string?, label: string?, kind: string?, props: { [string]: any }?)
    table.insert(self._elements, elem)
    if elem and elem._row then
        elem._row.LayoutOrder = #self._elements
        self._window:_registerControlRow(elem._row, flag, label or flag or "", self, elem, kind or "control", props)
    end
    if typeof(elem) == "table" then
        local grp = self
        if elem.MoveTo == nil then
            function elem:MoveTo(targetIndex: number)
                local cur = table.find(grp._elements, elem)
                if not cur then return end
                local clamped = math.clamp(math.floor(targetIndex), 1, #grp._elements)
                if cur == clamped then return end
                table.remove(grp._elements, cur)
                table.insert(grp._elements, clamped, elem)
                syncGroupOrder(grp)
            end
        end
        if elem.MoveToTop == nil then
            function elem:MoveToTop() elem:MoveTo(1) end
        end
        if elem.MoveToBottom == nil then
            function elem:MoveToBottom() elem:MoveTo(#grp._elements) end
        end
        if elem.MoveUp == nil then
            function elem:MoveUp()
                local cur = table.find(grp._elements, elem)
                if cur and cur > 1 then elem:MoveTo(cur - 1) end
            end
        end
        if elem.MoveDown == nil then
            function elem:MoveDown()
                local cur = table.find(grp._elements, elem)
                if cur and cur < #grp._elements then elem:MoveTo(cur + 1) end
            end
        end
        if elem.Locked == nil then
            elem.Locked = false
        end
        if elem.Lock == nil then
            function elem:Lock(reason: string?)
                elem.Locked = true
                if typeof(reason) == "string" and elem._descLabel then
                    if elem._savedDescText == nil then
                        elem._savedDescText = elem._descLabel.Text
                    end
                    elem._descLabel.Text = reason
                end
                if flag and grp._window and grp._window.SetControlDisabled then
                    grp._window:SetControlDisabled(flag, true)
                elseif elem._row then
                    instance.setDisabled(elem._row, true)
                end
            end
        end
        if elem.Unlock == nil then
            function elem:Unlock()
                elem.Locked = false
                if elem._descLabel and elem._savedDescText ~= nil then
                    elem._descLabel.Text = elem._savedDescText
                    elem._savedDescText = nil
                end
                if flag and grp._window and grp._window.SetControlDisabled then
                    grp._window:SetControlDisabled(flag, false)
                elseif elem._row then
                    instance.setDisabled(elem._row, false)
                end
            end
        end
    end
    return elem
end

function group:_buildLiveClone(container: Frame, kind: string, props: { [string]: any })
    local cloneProps = table.clone(props or {})
    -- Callback and OnActivated are silenced on clone so registry:on / hotkeys don't fire twice
    cloneProps.Callback = function() end
    cloneProps.callback = nil
    cloneProps.OnActivated = nil
    cloneProps.onActivated = nil
    cloneProps.Depends = nil
    cloneProps.depends = nil
    local liveEntry = if (cloneProps.Flag or cloneProps.flag) then self._window._entriesByFlag[cloneProps.Flag or cloneProps.flag] else nil
    if liveEntry and liveEntry.elem and liveEntry.elem._options then
        cloneProps.Options = liveEntry.elem._options
    end
    local proxy = {
        _container = container,
        _tab = self._tab,
        _window = self._window,
        _title = self._title,
    }
    if kind == "toggle" then
        return toggle.new(proxy, cloneProps)
    elseif kind == "checkbox" then
        return checkbox.new(proxy, cloneProps)
    elseif kind == "segmented" then
        return segmented.new(proxy, cloneProps)
    elseif kind == "slider" then
        return slider.new(proxy, cloneProps)
    elseif kind == "dual" then
        return dualSlider.new(proxy, cloneProps)
    elseif kind == "dropdown" or kind == "multi" then
        return dropdown.new(proxy, cloneProps)
    elseif kind == "input" or kind == "stepper" then
        return inputCtrl.new(proxy, cloneProps)
    elseif kind == "color" then
        return colorpicker.new(proxy, cloneProps)
    elseif kind == "keybind" then
        return keybind.new(proxy, cloneProps)
    end
    return nil
end

function group:CreateButton(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(button.new(self, p), p.Flag or p.flag or p.Name or p.name, p.Title or p.title or p.Name or p.name, "button", p)
end
function group:CreateToggle(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(toggle.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "toggle", p)
end
function group:CreateCheckbox(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(checkbox.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "checkbox", p)
end
function group:CreateSegmented(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(segmented.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "segmented", p)
end
function group:CreateNested(props: { [string]: any }?)
    return segmented.newNested(self, props or {})
end
function group:CreateInput(props: { [string]: any }?)
    local p = props or {}
    local mode = p.Mode or p.mode or "text"
    return self:_registerElement(inputCtrl.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, if mode == "stepper" then "stepper" else "input", p)
end
function group:CreateProgress(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(display.newProgress(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "progress", p)
end
function group:CreateStatus(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(display.newStatus(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "status", p)
end
function group:CreateSlider(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(slider.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "slider", p)
end
function group:CreateDropdown(props: { [string]: any }?)
    local p = props or {}
    local kind = if p.Multi or p.multi then "multi" else "dropdown"
    return self:_registerElement(dropdown.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, kind, p)
end
function group:CreateColorPicker(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(colorpicker.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "color", p)
end
function group:CreateKeybind(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(keybind.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "keybind", p)
end
function group:CreateParagraph(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(paragraph.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "paragraph", p)
end
function group:CreateText(props: { [string]: any }?)
    return self:CreateParagraph(props)
end
function group:CreateStat(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(display.newStat(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "stat", p)
end
function group:CreateConsole(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(console.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "console", p)
end
function group:CreateDivider(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(display.newDivider(self, p), nil, "Divider", "divider", p)
end
function group:CreateMulti(props: { [string]: any }?)
    local p = table.clone(props or {})
    p.Multi = true
    return self:CreateDropdown(p)
end
function group:CreateDual(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(dualSlider.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "dual", p)
end
function group:CreateRadioGroup(props: { [string]: any }?)
    return radioGroup.new(self, props or {})
end
function group:CreateCheckboxGroup(props: { [string]: any }?)
    return checkboxGroup.new(self, props or {})
end
function group:CreatePriorityList(props: { [string]: any }?)
    return priorityList.new(self, props or {})
end
function group:CreateAutocomplete(props: { [string]: any }?)
    return autocomplete.new(self, props or {})
end
function group:CreateImageViewer(props: { [string]: any }?)
    return imageViewer.new(self, props or {})
end
function group:CreateContainer(props: { [string]: any }?)
    return container.newStack(self, props or {})
end
function group:CreateGrid(props: { [string]: any }?)
    return container.newGrid(self, props or {})
end

function group:ResetControls(): number
    local count = 0
    for _, elem in ipairs(self._elements or {}) do
        local flag = elem and elem._flag
        if typeof(flag) == "string" and flag ~= "" then
            local spec = self._window._registry:getSpec(flag)
            if spec and spec.persist ~= false then
                self._window._registry:reset(flag)
                count += 1
            end
        end
    end
    return count
end

function group:CreateCustom(kind: string, props: { [string]: any }?)
    local desc = componentDescriptor.get(kind)
    if not desc then return nil end
    local ok, mounted = pcall(function()
        return desc.mount({
            window = self._window,
            group = self,
            parent = self._container,
            scope = self._window._scope,
            theme = self._window._themeBinder,
            registry = self._window._registry,
            role = "primary",
            inputModality = self._window._inputModality,
            focusNavigator = self._window._ensureFocusNavigator and self._window:_ensureFocusNavigator() or nil,
        }, props or {})
    end)
    if ok and typeof(mounted) == "table" then
        table.insert(self._elements, mounted)
        return mounted
    end
    return nil
end

local function reflowNestedChildren(parent: any)
    if parent._direction ~= "row" then return end
    local totalWeight = 0
    for _, child in ipairs(parent._children or {}) do
        totalWeight += child._weight or 1
    end
    if totalWeight <= 0 then return end
    for _, child in ipairs(parent._children or {}) do
        if child._panel then
            child._panel.Size = UDim2.new((child._weight or 1) / totalWeight, 0, 0, 0)
            child._panel.AutomaticSize = Enum.AutomaticSize.Y
        end
    end
end

function group:CreateGroup(propsOrTitle: any, optionalIcon: any)
    local nestedHost = {
        _window = self._window,
        _nestedHost = true,
        _name = self._title,
        _nextStack = function()
            return self._container
        end,
    }
    local child = group.new(nestedHost, propsOrTitle, optionalIcon)
    table.insert(self._children, child)
    reflowNestedChildren(self)
    return child
end

function group:CreateSection(propsOrTitle: any, optionalIcon: any)
    return self:CreateGroup(propsOrTitle, optionalIcon)
end

function group:Detach(opts: { Title: string?, Size: Vector2?, Position: Vector2? }?)
    if not self._window or not self._window.DetachGroup then return nil end
    return self._window:DetachGroup(self, opts)
end

-- Positional shorthand API (all accept optional trailing Lucide/rbxassetid icon and extraProps!)
function group:AddParagraph(flag: string, title: string, text: string, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = title; p.Text = text
    if icon ~= nil then p.Icon = icon end
    return self:CreateParagraph(p)
end
function group:AddDropdown(flag: string, label: string, default: string, options: { string }, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default; p.Options = options
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateDropdown(p)
end
function group:AddMulti(flag: string, label: string, default: { string }, options: { string }, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default; p.Options = options
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateMulti(p)
end
function group:AddToggle(flag: string, label: string, default: boolean, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateToggle(p)
end
function group:AddCheckbox(flag: string, label: string, default: boolean, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateCheckbox(p)
end
function group:AddSegment(flag: string, label: string, default: string, options: { string }, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default; p.Options = options
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateSegmented(p)
end
function group:AddInput(flag: string, label: string, default: string, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Mode = "text"; p.Flag = flag; p.Title = label; p.Default = default
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateInput(p)
end
function group:AddNumber(flag: string, label: string, default: number, min: number?, max: number?, step: number?, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Mode = "number"; p.Flag = flag; p.Title = label; p.Default = default
    if min ~= nil then p.Min = min end
    if max ~= nil then p.Max = max end
    if step ~= nil then p.Step = step elseif p.Step == nil then p.Step = 1 end
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateInput(p)
end
function group:AddStepper(flag: string, label: string, default: number, min: number?, max: number?, step: number?, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Mode = "stepper"; p.Flag = flag; p.Title = label; p.Default = default
    if min ~= nil then p.Min = min end
    if max ~= nil then p.Max = max end
    if step ~= nil then p.Step = step elseif p.Step == nil then p.Step = 1 end
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateInput(p)
end
function group:AddProgress(flag: string, label: string, default: number?, min: number?, max: number?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label
    if default ~= nil then p.Default = default elseif p.Default == nil then p.Default = 0 end
    if min ~= nil then p.Min = min elseif p.Min == nil then p.Min = 0 end
    if max ~= nil then p.Max = max elseif p.Max == nil then p.Max = 100 end
    if icon ~= nil then p.Icon = icon end
    return self:CreateProgress(p)
end
function group:AddStatus(flag: string, label: string, defaultText: string?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label
    if defaultText ~= nil then p.Default = defaultText elseif p.Default == nil then p.Default = "Idle" end
    if icon ~= nil then p.Icon = icon end
    return self:CreateStatus(p)
end
function group:AddSlider(flag: string, label: string, default: number, min: number, max: number, step: number?, callback: ((any, any) -> ())?, unit: string?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default; p.Min = min; p.Max = max
    if step ~= nil then p.Step = step elseif p.Step == nil then p.Step = 1 end
    if callback ~= nil then p.Callback = callback end
    if unit ~= nil then p.Unit = unit elseif p.Unit == nil then p.Unit = "" end
    if icon ~= nil then p.Icon = icon end
    return self:CreateSlider(p)
end
function group:AddDual(flag: string, label: string, default: { number }, min: number, max: number, step: number?, callback: ((any, any) -> ())?, unit: string?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default; p.Min = min; p.Max = max
    if step ~= nil then p.Step = step elseif p.Step == nil then p.Step = 1 end
    if callback ~= nil then p.Callback = callback end
    if unit ~= nil then p.Unit = unit elseif p.Unit == nil then p.Unit = "" end
    if icon ~= nil then p.Icon = icon end
    return self:CreateDual(p)
end
function group:AddColor(flag: string, label: string, default: Color3 | string, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateColorPicker(p)
end
function group:AddKeybind(flag: string, label: string, default: any, callback: ((any, any) -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateKeybind(p)
end
function group:AddButton(flag: string, label: string, buttonText: string?, callback: (() -> ())?, icon: any?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Name = flag; p.Flag = flag; p.Title = label
    if buttonText ~= nil then p.ButtonText = buttonText elseif p.ButtonText == nil then p.ButtonText = "Run" end
    if callback ~= nil then p.Callback = callback end
    if icon ~= nil then p.Icon = icon end
    return self:CreateButton(p)
end

function group:AddRadio(flag: string, label: string, default: string?, options: { any }, callback: ((any, any) -> ())?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default; p.Options = options
    if callback ~= nil then p.Callback = callback end
    return self:CreateRadioGroup(p)
end
function group:AddCheckboxGroup(flag: string, label: string, default: { string }, options: { any }, callback: ((any, any) -> ())?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Default = default; p.Options = options
    if callback ~= nil then p.Callback = callback end
    return self:CreateCheckboxGroup(p)
end
function group:AddPriorityList(flag: string, label: string, items: { any }, callback: ((any, any) -> ())?, extraProps: { [string]: any }?)
    local p: { [string]: any } = if extraProps then table.clone(extraProps) else {}
    p.Flag = flag; p.Title = label; p.Items = items
    if callback ~= nil then p.OnReorder = callback end
    return self:CreatePriorityList(p)
end

return group
