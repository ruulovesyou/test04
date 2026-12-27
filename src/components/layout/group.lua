--!strict
-- src/components/layout/group.lua
-- Scaled V18 collapsible card panel (11px padding, 30px header, Lucide & rbxassetid icon support)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local button = require(script.Parent.Parent.actions.button)
local toggle = require(script.Parent.Parent.selection.toggle)
local checkbox = require(script.Parent.Parent.selection.checkbox)
local segmented = require(script.Parent.Parent.selection.segmented)
local inputCtrl = require(script.Parent.Parent.inputs.input)
local display = require(script.Parent.Parent.display.display)
local slider = require(script.Parent.Parent.numeric.slider)
local dualSlider = require(script.Parent.Parent.numeric.dualSlider)
local dropdown = require(script.Parent.Parent.selection.dropdown)
local colorpicker = require(script.Parent.Parent.inputs.colorpicker)
local keybind = require(script.Parent.Parent.inputs.keybind)
local paragraph = require(script.Parent.Parent.display.paragraph)
local console = require(script.Parent.Parent.display.console)

local componentDescriptor = require(utility.componentDescriptor)
local lifecycle = require(utility.lifecycle)
local stackContainer = require(script.Parent.Parent.layout.container)
local radioGroup = require(script.Parent.Parent.selection.radioGroup)
local checkboxGroup = require(script.Parent.Parent.selection.checkboxGroup)
local autocomplete = require(script.Parent.Parent.inputs.autocomplete)
local imageViewer = require(script.Parent.Parent.display.imageViewer)
local tagInput = require(script.Parent.Parent.inputs.tagInput)
local review = require(script.Parent.Parent.display.reviewTools)
local factory = require(script.Parent.Parent.Parent.api.factory)
local group = {}
group.__index = group

local function normalizeColumn(value: any): string?
    if typeof(value) ~= "string" then return nil end
    local key = string.lower(value)
    if key == "left" then return "Left" end
    if key == "right" then return "Right" end
    if key == "auto" then return "Auto" end
    if key == "full" then return "Full" end
    return nil
end

function group.new(parentTab: any, propsOrTitle: any, optionalIcon: any, owner: any?)
    local props: { [string]: any } = if typeof(propsOrTitle) == "string"
        then { Title = propsOrTitle, Icon = optionalIcon }
        else (propsOrTitle or {})
    props = factory.sectionProps(props)
    local window = parentTab._window
    local tb = window._themeBinder
    local titleText = props.Title or props.title or props.Name or props.name or "Group"
    local iconInput = props.Icon or props.icon
    local isCustomIcon = icons.isCustomAsset(iconInput)

    local targetColumn = if owner then owner._container else parentTab:_nextStack(props.Column or props.column)

    local panel = instance.create("Frame", {
        Name = titleText .. "_Panel",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = tb:get("panel"),
        BackgroundTransparency = style.Alpha.Panel,
        BorderSizePixel = 0,
        Parent = targetColumn,
    })
    instance.corner(panel, style.Radii.Panel)
    instance.padding(panel, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding, style.Layout.GroupPadding)
    instance.list(panel, { Padding = UDim.new(0, 6) })
    tb:bind(panel, "BackgroundColor3", "panel")

    local header = instance.create("TextButton", {
        Name = "Header",
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, style.Layout.GroupHeaderHeight),
        LayoutOrder = 1,
        Parent = panel,
    })
    instance.corner(header, style.Radii.Control)
    instance.padding(header, 0, 6, 0, 6)

    local groupIcon = icons.create(iconInput, {
        Name = "GroupIcon",
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 0, 0.5, -7),
        Parent = header,
    })
    if groupIcon and not isCustomIcon then
        tb:bind(groupIcon, "ImageColor3", "muted")
    end
    if groupIcon then
        instance.setRole(header, "GroupIcon", groupIcon)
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
    instance.setRole(header, "HeaderLabel", headerLabel)

    local chevron = icons.create("chevron-down", {
        Name = "Chevron",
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
    instance.list(container, { Padding = UDim.new(0, style.Layout.ControlGap) })

    local self = setmetatable({
        _tab = parentTab,
        _window = window,
        _title = titleText,
        _columnPref = normalizeColumn(props.Column or props.column) or "Legacy",
        _panel = panel,
        _header = header,
        _panelId = props.PanelId or props.panelId or props.Id or props.id,
        _container = container,
        _chevron = chevron,
        _folded = false,
        _elements = {},
    }, group)

    if not owner then window._panelManager:BindGroup(self, header) end
    if props.Folded or props.folded then self:SetFolded(true) end
    header.MouseButton1Click:Connect(function()
        if not instance.isInteractive(header) or (window._popover and not window._popover:CanInteract(panel)) then return end
        if self._suppressNextHeaderClick then self._suppressNextHeaderClick = false; return end
        self:SetFolded(not self._folded)
    end)

    return factory.section(self,owner or parentTab,props)
end

function group:Detach(opts: any?)
    return self._window:DetachGroup(self, opts)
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

function group:CreateContainer(props: { [string]: any }?)
    return stackContainer.newStack(self, props or {})
end

function group:CreateNote(text: string)
    return self:CreateParagraph({ Title = "Note", Text = text, Persist = false })
end

function group:SetFolded(folded: boolean)
    if self._folded == folded and self._container.Visible == (not folded) then
        return
    end
    local page = self._tab and self._tab._page
    if folded and page and page:IsA("ScrollingFrame") then
        self._savedScrollY = page.CanvasPosition.Y
    end
    self._folded = folded
    self._container.Visible = not folded
    if self._panel then
        self._panel.ClipsDescendants = folded
    end
    if self._chevron then
        runtime.cancelTweens(self._chevron, { Rotation = true })
        runtime.tween(
            self._chevron,
            runtime.Presets.Toggle,
            { Rotation = if folded then -90 else 0 },
            self._window._animations
        )
    end
    if self._tab and typeof(self._tab.Reflow) == "function" and self._tab._groups and #self._tab._groups > 0 then
        self._tab:Reflow()
    end
    if not folded and page and page:IsA("ScrollingFrame") and self._savedScrollY ~= nil then
        local targetY = self._savedScrollY
        task.defer(function()
            if not page.Parent or self._folded then return end
            local scale = math.max(0.5, (self._window._uiScale and self._window._uiScale.Scale) or self._window._scale or 1)
            local canvasH = (page.AbsoluteCanvasSize and page.AbsoluteCanvasSize.Y) or 0
            local viewH = (page.AbsoluteSize and page.AbsoluteSize.Y) or 0
            local maxY = math.max(0, (canvasH - viewH) / scale)
            page.CanvasPosition = Vector2.new(page.CanvasPosition.X, math.clamp(targetY, 0, maxY))
        end)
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
    flag = flag or elem._flag
    elem._kind = kind
    table.insert(self._elements, elem)
    if elem and elem._row then
        elem._row.LayoutOrder = #self._elements
        if self._preferWidth and props then self._preferWidth(elem._row, props.Width) end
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
        if elem._row and not elem.Destroy then
            function elem:Destroy() elem._row:Destroy() end
        end
        if elem._row and not elem.Remove then
            function elem:Remove() elem:Destroy() end
        end
        if elem.Locked == nil then
            elem.Locked = false
        end
        if elem.Lock == nil then
            function elem:Lock(reason: string?)
                elem.Locked = true
                if elem._cancelPriority then elem._cancelPriority() end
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

local function renderClone(self, container: Frame, kind: string, props: { [string]: any })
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
    cloneProps._mirror = true
    local proxy = {
        _container = container,
        _tab = self._tab,
        _window = self._window,
        _title = self._title,
        _registerElement = function() end,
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
    elseif kind == "RadioGroup" then
        return radioGroup.new(proxy,cloneProps)
    elseif kind == "CheckboxGroup" then
        return checkboxGroup.new(proxy,cloneProps)
    elseif kind == "Autocomplete" then
        return autocomplete.new(proxy,cloneProps)
    elseif kind == "TagInput" then
        return tagInput.new(proxy,cloneProps)
    end
    return nil
end

function group:_buildLiveClone(container,kind,props)
    local api=props._api
    local desc = componentDescriptor.get(kind)
    if desc and not api then
        if typeof(desc.clone) ~= "function" then return nil end
        local scope = self._window._scope:child("favorite:"..kind)
        local ok, view = pcall(desc.clone, {
            window=self._window, group=self, parent=container, scope=scope,
            theme=self._window._themeBinder, registry=self._window._registry, role="favorite",
        }, table.clone(props))
        if not ok or typeof(view)~="table" or not view.root or not view.root:IsDescendantOf(container) then
            scope:clean()
            return nil
        end
        if view.destroy then scope:add(view.destroy) end
        instance.own(view.root, function() scope:clean() end)
        local flag = props.Flag or props.flag
        if flag and view.update then
            scope:add(self._window._registry:on(flag, function(value) pcall(view.update, value) end))
            pcall(view.update, self._window._registry:get(flag))
        end
        return {_row=view.root}
    end
    local current = if api then table.clone(api.view) else props
    if api then
        for k,v in pairs(api.props) do
            if k ~= "Callback" and k ~= "Mode" then current[k] = v end
        end
    end
    local clone=renderClone(self,container,kind,current)
    if clone and api then
        api.mirrors[clone]=true
        clone._row.Visible=api.props.Visible
        instance.setDisabled(clone._row,api.props.Disabled)
        self._window._apiRows[clone._row]=api
        instance.own(clone._row,function()
            api.mirrors[clone]=nil
            self._window._apiRows[clone._row]=nil
        end)
    end
    return clone
end

-- Retain the legacy first identifier, disambiguating only implicit collisions.
local function controlProps(grp: any, props: any, kind: string)
    local p = props or {}
    if p.Flag or p.flag then return p end
    p = table.clone(p)
    local base = p.Name or p.name or kind
    local candidate, n = base, 1
    while grp._window._registry:getSpec(candidate) or grp._window._entriesByFlag[candidate] do
        n += 1
        candidate = base .. "_" .. n
    end
    p.Flag = candidate
    return p
end

function group:CreateButton(props: { [string]: any }?)
    local p = controlProps(self, props, "Button")
    return self:_registerElement(button.new(self, p), p.Flag or p.flag or p.Name or p.name, p.Title or p.title or p.Name or p.name, "button", p)
end
function group:CreateToggle(props: { [string]: any }?)
    local p = controlProps(self, props, "Toggle")
    return self:_registerElement(toggle.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "toggle", p)
end
function group:CreateCheckbox(props: { [string]: any }?)
    local p = controlProps(self, props, "Checkbox")
    return self:_registerElement(checkbox.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "checkbox", p)
end
function group:CreateNested(props: { [string]: any }?)
    return segmented.newNested(self, props or {})
end
function group:CreateInput(props: { [string]: any }?)
    local p = controlProps(self, props, "Input")
    local mode = p.Mode or p.mode or "text"
    return self:_registerElement(inputCtrl.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, if mode == "stepper" then "stepper" else "input", p)
end
function group:CreateProgress(props: { [string]: any }?)
    local p = controlProps(self, props, "Progress")
    return self:_registerElement(display.newProgress(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "progress", p)
end
function group:CreateStatus(props: { [string]: any }?)
    local p = controlProps(self, props, "Status")
    return self:_registerElement(display.newStatus(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "status", p)
end
function group:CreateSlider(props: { [string]: any }?)
    local p = controlProps(self, props, "Slider")
    return self:_registerElement(slider.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "slider", p)
end
function group:CreateDropdown(props: { [string]: any }?)
    local p = controlProps(self, props, "Dropdown")
    local kind = if p.Multi or p.multi or p.Priority or p.priority then "multi" else "dropdown"
    return self:_registerElement(dropdown.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, kind, p)
end
function group:CreateColorPicker(props: { [string]: any }?)
    local p = controlProps(self, props, "ColorPicker")
    return self:_registerElement(colorpicker.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "color", p)
end
function group:CreateKeybind(props: { [string]: any }?)
    local p = controlProps(self, props, "Keybind")
    return self:_registerElement(keybind.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "keybind", p)
end
function group:CreateParagraph(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(paragraph.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "paragraph", p)
end
function group:CreateStat(props: { [string]: any }?)
    local p = controlProps(self, props, "Stat")
    return self:_registerElement(display.newStat(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "stat", p)
end
function group:CreateConsole(props: { [string]: any }?)
    local p = controlProps(self, props, "Console")
    return self:_registerElement(console.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "console", p)
end
function group:CreateDivider(props: { [string]: any }?)
    local p = props or {}
    return self:_registerElement(display.newDivider(self, p), nil, "Divider", "divider", p)
end

local DISPLAY_TRANSIENT_KINDS: { [string]: boolean } = {
    paragraph = true, text = true, stat = true, status = true,
    progress = true, console = true, divider = true, ImageViewer = true, button = true,
}

function group:CreateCustom(kind: string, props: { [string]: any }?)
    local desc = componentDescriptor.get(kind)
    if not desc then
        error("unknown_component_kind:" .. tostring(kind))
    end
    local win = self._window
    local scope = if win and win._scope and win._scope.child then win._scope:child("custom:" .. kind) else lifecycle.new(nil, "custom:" .. kind)
    assert(not self._disposed, "Cannot add to destroyed layout")
    local row
    local ok, result = pcall(function()
        row = instance.create("Frame", {
            Name = "CustomRow", BackgroundTransparency = 1, Size = UDim2.new(1,0,0,0),
            AutomaticSize = Enum.AutomaticSize.Y, Parent = self._container,
        })
        local function context(vs)
            return {
                window = win, group = self, parent = row, scope = vs, theme = win._themeBinder,
                registry = win._registry, role = "primary", inputModality = win._inputModality,
                focusNavigator = win._focusNavigator,
            }
        end
        local handle = componentDescriptor.mountWithBoundary(desc, context, props or {}, scope)
        local p = handle._props
        local label = p.Title or p.title or kind
        if desc.searchText then
            local valid, text = pcall(desc.searchText, p)
            if valid and typeof(text) == "string" then label = text end
        end
        return self:_registerElement(handle, handle._flag, label, kind, p)
    end)
    if not ok then
        scope:clean()
        if row then row:Destroy() end
        local onError = props and (props.OnError or props.onError)
        if typeof(onError) == "function" then pcall(onError,{source="internal", message="Invalid component"}) end
        error(result, 2)
    end
    return result
end

function group:ResetControls(opts: { IncludeNested: boolean?, Confirm: boolean?, ConfirmText: string? }?): (number, string?)
    local o = opts or {}
    local flagsToReset: { string } = {}
    local function collect(grp: any)
        for _, item in ipairs(grp._elements or {}) do
            local f = item.flag or item._flag
            if f and item._resettable ~= false and not DISPLAY_TRANSIENT_KINDS[item.kind or item._kind or ""] then
                if self._window._registry:getSpec(f) then
                    table.insert(flagsToReset, f)
                end
            end
        end
        if o.IncludeNested == true and grp._nestedGroups then
            for _, childGrp in ipairs(grp._nestedGroups) do
                collect(childGrp)
            end
        end
    end
    collect(self)
    if #flagsToReset == 0 then
        return 0
    end
    local function doReset()
        return self._window:Transaction(function(tx)
            for _, f in ipairs(flagsToReset) do
                tx:Reset(f)
            end
        end)
    end
    if o.Confirm == true and self._window and self._window._popover and typeof(self._window._popover.Confirm) == "function" then
        self._window._popover:Confirm("Reset Controls", o.ConfirmText or "Reset all controls in this group to their defaults?", doReset)
        return 0
    end
    local ok, err = doReset()
    return if ok then #flagsToReset else 0, err
end

function group:_widgetFlag(kind: string, props: any): string
    local base = table.concat({ self._tab._id, self._title, kind, props.Title or props.Name or tostring(#self._elements + 1) }, "/")
    return controlProps(self, {}, base).Flag
end

function group:CreateImageViewer(props: { [string]: any }?)
    return imageViewer.new(self, props or {})
end

function group:CreateTagInput(props: any?) return tagInput.new(self, props or {}) end

function group:CreateHotbar(props: any?) return review.hotbar(self, props or {}) end
function group:CreateBreadcrumbs(props: any?) return review.breadcrumbs(self, props or {}) end
function group:CreateBadge(props: any?) return review.badge(self, props or {}) end
function group:CreateLivePreview(props: any?) return review.livePreview(self, props or {}) end
function group:CreateDiffViewer(props: any?) return review.diffViewer(self, props or {}) end
function group:CreateHistoryPanel(props: any?) return review.historyPanel(self, props or {}) end
function group:CreateSnapshotCompare(props: any?) return review.snapshotCompare(self, props or {}) end

local internalRenderers = {
    Grid = function(self, props: { [string]: any }?)
        return stackContainer.newGrid(self, props or {})
    end,
    Segmented = function(self, props: { [string]: any }?)
        local p = controlProps(self, props, "Segmented")
        return self:_registerElement(segmented.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "segmented", p)
    end,
    Dual = function(self, props: { [string]: any }?)
        local p = controlProps(self, props, "DualSlider")
        return self:_registerElement(dualSlider.new(self, p), p.Flag or p.flag, p.Title or p.title or p.Name or p.name, "dual", p)
    end,
    RadioGroup = function(self, props: { [string]: any }?)
        return radioGroup.new(self, props or {})
    end,
    CheckboxGroup = function(self, props: { [string]: any }?)
        return checkboxGroup.new(self, props or {})
    end,
    Autocomplete = function(self, props: { [string]: any }?)
        return autocomplete.new(self, props or {})
    end,
}

factory.install(group, internalRenderers)
return group
