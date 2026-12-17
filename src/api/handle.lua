--!strict
local utility = script.Parent.Parent.utility
local Signal = require(utility.signal)
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local schemas = require(script.Parent.schemas)
local copy = schemas.copy
local handles = {}
local function disconnected() end

local function remove(list,item)
    local i = list and table.find(list,item)
    if i then table.remove(list,i) end
end

function handles.state(win,p,family,view,claimed)
    local state = {win=win, props=p, family=family, view=view, claimed=claimed,
        signals={}, connections={}, mirrors=setmetatable({},{__mode="k"})}
    function state.emit(event,source,...)
        local signal=state.signals[event]
        if state.dead or not signal then return end
        local args=table.pack(...)
        args[args.n+1]={Source=source, Flag=p.Flag, Type=family, Mode=p.Mode}
        signal:Fire(table.unpack(args,1,args.n+1))
    end
    function state.action(...)
        if state.dead then return end
        if state.props.Callback then
            local ok, err = xpcall(state.props.Callback, function(e)
                if typeof(debug) == "table" and typeof(debug.traceback) == "function" then
                    return debug.traceback(tostring(e), 2)
                end
                return tostring(e)
            end, ...)
            if not ok then
                if win and typeof(win._recordDiagnostic) == "function" then
                    win:_recordDiagnostic({
                        flag = p.Flag,
                        family = family,
                        mode = p.Mode,
                        error = if p.Password or p.Sensitive or p.password or p.sensitive then "Sensitive callback failed" else tostring(err),
                        timestamp = os.clock(),
                    })
                end
                runtime.warn("Component callback failed")
            end
        end
        if family=="Button" then state.emit("Clicked",state.source or "User") end
    end
    function state.changed(value,old,meta)
        if state.dead or (meta and meta.silentCallback) then return end
        local source=meta and meta.source
        if source=="restore" or source=="config" or source=="profile" then source="Config"
        elseif source=="reset" then source="Reset"
        elseif source=="transaction" then source="Programmatic" end
        source=source or "User"
        state.action(copy(value),copy(old))
        state.emit("Changed",source,copy(value),copy(old))
        if (p.Mode=="Priority" or p.Mode=="PriorityList") and typeof(old)=="table" and #old==#value then
            for _,v in ipairs(old) do if not table.find(value,v) then return end end
            state.emit("Reordered",source,copy(value),copy(old))
        end
    end
    return state
end

local function presentation(item,root,p,delta,win)
    if delta.LayoutOrder~=nil then root.LayoutOrder=p.LayoutOrder end
    if delta.Title~=nil then
        local label=if rawget(item,"_header") and rawget(item,"_panel")
            then (instance.getRole(item._header,"HeaderLabel") or item._header:FindFirstChild("HeaderLabel"))
            else (instance.getRole(root,"Label") or root:FindFirstChild("Label",true) or root:FindFirstChild("Title",true))
        if item.SetTitle then item:SetTitle(p.Title)
        elseif label then label.Text=p.Title end
        item._title=p.Title
    end
    if delta.Description~=nil then
        local label=instance.getRole(root,"DescriptionText") or root:FindFirstChild("DescriptionText",true) or root:FindFirstChild("Description",true)
        if label and label:IsA("TextLabel") then
            label.Text=p.Description or ""
            label.Visible=p.Description~=nil and p.Description~=""
            local clip=instance.getRole(root,"DescriptionClip") or label.Parent
            if clip and clip.Visible then
                clip.Size=UDim2.new(1,0,0,if label.Visible then math.max(16,label.TextBounds.Y+4) else 0)
            end
        elseif item._bodyLabel and not p.Text then item:SetText(p.Description or "") end
        local info=instance.getRole(root,"DescTooltipBtn") or root:FindFirstChild("DescTooltipBtn",true)
        if info and win._tooltip then win._tooltip:Attach(info,p.Description,{trigger="click"}) end
    end
    if (delta.Tooltip~=nil or delta.Description~=nil) and win._tooltip then
        local tip=p.Tooltip
        if not tip and not (instance.getRole(root,"DescriptionText") or root:FindFirstChild("DescriptionText",true)) and not (instance.getRole(root,"DescTooltipBtn") or root:FindFirstChild("DescTooltipBtn",true)) then tip=p.Description end
        win._tooltip:Attach(root,tip,{showDisabled=true,shortcut=p.Shortcut})
    end
    if delta.Icon~=nil then
        local ic=if rawget(item,"_header")
            then (instance.getRole(item._header,"GroupIcon") or item._header:FindFirstChild("GroupIcon"))
            else (instance.getRole(root,"RowIcon") or root:FindFirstChild("RowIcon",true))
        if ic then
            ic.Visible=p.Icon~=nil
            if p.Icon then icons.setIcon(ic,p.Icon) end
        end
    end
end

local function closeOwned(state)
    local pop=state.win._popover
    if not pop or state.win._destroyed then return end
    for _,entry in ipairs(pop._stack) do
        if entry.apiOwner==state then pop:_closeInvalidEntry(entry) break end
    end
    if pop._menuAnchor and pop._menuAnchor:IsDescendantOf(state.root) then pop:CloseContextMenu(false) end
end

function handles.attach(item,owner,state)
    local family,p,view,win=state.family,state.props,state.view,state.win
    local mode,flag=p.Mode,p.Flag
    local defaultAlpha=p.Alpha or 1
    local reg=win._registry
    local spec=flag and reg:getSpec(flag)
    local layout=schemas.layout[family]
    local root=rawget(item,"_row") or rawget(item,"_panel") or rawget(item,"_holder") or rawget(item,"_container")
    assert(root,"Missing "..family.." view")
    state.root=root
    state.primary=item
    item._api=state
    win._apiRows[root]=state
    if spec then
        spec.apiOwner=state
        if p.Persist~=nil and not (spec.sensitive or p.Password or p.Sensitive) then spec.persist=p.Persist end
        p.Persist=spec.persist
        if p.Default==nil then p.Default=copy(spec.default) end
        if spec.min then p.Min=spec.min p.Max=spec.max p.Step=spec.step end
        if not p.Options and spec.options then p.Options=copy(spec.options) end
    end
    if mode=="Group" or mode=="Radio" or mode=="PriorityList" or family=="Dropdown" then p.Options=p.Options or {} end
    if family=="Stat" and p.Default==nil then p.Default=item:Get() end
    if family=="Console" and p.Default==nil then p.Default=item:Get() end
    local entry=flag and win._entriesByFlag[flag]
    if not entry then
        for _,e in ipairs(win._controlEntries) do if e.elem==item then entry=e break end end
    end
    if entry then p.Title=p.Title or entry.label end
    if family=="Section" then p.Title=item._title end
    if layout then
        if owner._elements then
            table.insert(owner._elements,item)
            root.LayoutOrder=#owner._elements
        end
        item._row=root
        if family~="Nested" then
            function item:GetChildren() return table.clone(self._elements) end
            function item:Clear()
                for _,child in ipairs(self:GetChildren()) do child:Destroy() end
            end
        end
        if family=="Container" then
            function item:SetFolded(value)
                self._folded=value==true
                root.Visible=state.props.Visible and not self._folded
            end
        end
    end
    if p.LayoutOrder then root.LayoutOrder=p.LayoutOrder end
    p.LayoutOrder=root.LayoutOrder
    local events={Updated=true,Destroyed=true,VisibilityChanged=true,DisabledChanged=true}
    if spec or family=="Stat" or family=="Console" then events.Changed=true end
    if family=="Button" then events.Clicked=true end
    if family=="Input" then events.Submitted=true end
    if family=="Dropdown" or family=="ColorPicker" or family=="Keybind" or mode=="Autocomplete" or mode=="Split" then
        events.Opened=true events.Closed=true
    end
    if mode=="Priority" or mode=="PriorityList" then events.Reordered=true end
    function item:On(event,fn)
        assert(not state.dead and events[event],"Unsupported event: "..tostring(event))
        assert(typeof(fn)=="function","Expected listener")
        local sig=state.signals[event] or Signal.new()
        state.signals[event]=sig
        local connection=sig:Connect(function(...)
            if state.dead then return end
            local args=table.pack(...)
            for i=1,args.n do args[i]=copy(args[i]) end
            fn(table.unpack(args,1,args.n))
        end)
        state.connections[connection]=true
        local disconnect=connection.Disconnect
        function connection:Disconnect()
            disconnect(self)
            state.connections[self]=nil
            self.Disconnect=disconnected
        end
        return connection
    end
    for name in pairs(events) do
        item["On"..name]=function(self,fn) return self:On(name,fn) end
    end
    function item:GetType() return family end
    function item:GetMode() return mode end
    function item:GetFlag() return flag end
    function item:IsVisible() return not state.dead and root.Visible end
    function item:IsDisabled() return state.dead or state.props.Disabled or self.Locked==true end
    function item:GetProperties()
        local out=copy(state.props)
        out.Visible=self:IsVisible()
        out.Disabled=self:IsDisabled()
        out.LayoutOrder=root.LayoutOrder
        return out
    end
    local function setVisible(value)
        assert(not state.dead,"Destroyed component")
        local before=root.Visible
        state.props.Visible=value
        if not value then closeOwned(state) end
        if entry and flag and win._entriesByFlag[flag]==entry then win:SetControlVisible(flag,value)
        else root.Visible=value and not (family=="Container" and item._folded==true) end
        for mirror in pairs(state.mirrors) do mirror._row.Visible=value end
        if before~=root.Visible then state.emit("VisibilityChanged","Programmatic",root.Visible) end
    end
    local function setDisabled(value)
        assert(not state.dead,"Destroyed component")
        local before=item:IsDisabled()
        state.props.Disabled=value
        if value then closeOwned(state) end
        if entry then win:SetControlDisabled(flag,value,entry) else instance.setDisabled(root,value) end
        for mirror in pairs(state.mirrors) do instance.setDisabled(mirror._row,value) end
        if before~=value then state.emit("DisabledChanged","Programmatic",value) end
    end
    function item:Show() setVisible(true) end
    function item:Hide() setVisible(false) end
    function item:SetVisible(value) setVisible(value==true) end
    function item:Enable() setDisabled(false) end
    function item:Disable() setDisabled(true) end
    function item:SetDisabled(value) setDisabled(value==true) end
    if family=="Container" and p.Folded then item:SetFolded(true) end
    if not p.Visible then setVisible(false) end
    if p.Disabled then setDisabled(true) end
    if p.Description and not p.Tooltip then presentation(item,root,p,{Tooltip=true},win) end

    local function invoke(source,fn,...)
        assert(not state.dead,"Destroyed component")
        local prev=state.source
        state.source=source
        local ok,res=pcall(fn,item,...)
        state.source=prev
        if not ok then error(res,2) end
        return res
    end
    local nativeSet,nativeGet=item.Set,item.Get
    if events.Changed then
        function item:Get() return copy(nativeGet(self)) end
        local function write(source,...)
            local old=item:Get()
            local result=invoke(source,nativeSet,...)
            if not spec and old~=item:Get() then state.changed(item:Get(),old,{source=source}) end
            return result
        end
        function item:Set(...) return write("Programmatic",...) end
        function item:Reset()
            if family=="ColorPicker" then return write("Reset",copy(state.props.Default),defaultAlpha)
            elseif family=="Stat" then return write("Reset",copy(state.props.Default),state.props.Delta)
            elseif family=="Status" then return write("Reset",copy(state.props.Default),state.props.Active) end
            return write("Reset",copy(state.props.Default))
        end
        if family=="Console" then
            for _,name in ipairs({"Append","Clear","SetMaxLines"}) do
                local fn=item[name]
                item[name]=function(self,...)
                    -- Avoid materializing the whole ring for unobserved log writes.
                    local changed=state.signals.Changed
                    if not state.props.Callback and not (changed and changed:HasListeners()) then
                        return invoke("Programmatic",fn,...)
                    end
                    local old=self:Get()
                    invoke("Programmatic",fn,...)
                    local current=self:Get()
                    if old~=current then state.changed(current,old,{source="Programmatic"}) end
                end
            end
        end
    end

    local options=family=="Dropdown" or family=="Selection" or mode=="Group"
    local allowed={Title=family~="Divider" and family~="Container" and family~="Nested",
        Description=not layout and family~="Divider", Tooltip=true, Visible=true, Disabled=true,
        LayoutOrder=true, Default=events.Changed, Callback=events.Changed or events.Clicked or family=="ImageViewer",
        Persist=spec~=nil and not (spec.sensitive or p.Password or p.Sensitive), Options=options, Min=family=="Slider" or family=="Progress",
        Max=family=="Slider" or family=="Progress", Step=family=="Slider",
        Text=family=="Paragraph" or family=="Progress" or family=="Console", Badge=family=="Paragraph",
        ButtonText=family=="Button", Height=family=="Console", MaxLines=family=="Console",
        Asset=family=="ImageViewer", Suggestions=mode=="Autocomplete",
        Icon=(instance.getRole(root,"RowIcon") or root:FindFirstChild("RowIcon",true))~=nil or (if rawget(item,"_header") then (instance.getRole(item._header,"GroupIcon") or item._header:FindFirstChild("GroupIcon"))~=nil else root:FindFirstChild("GroupIcon",true)~=nil)}
    local nativeRange=item.SetRange
    local nativeRefresh=item.Refresh
    function item:Update(changes)
        assert(not state.dead,"Destroyed component")
        local nextProps,delta=schemas.patch(family,state.props,changes,allowed)
        local disabled=delta.Disabled
        if disabled~=nil then nextProps.Disabled=state.props.Disabled end
        state.props=nextProps
        for k in pairs(delta) do
            if k~="Callback" then view[k]=copy(nextProps[k]) end
        end
        if delta.Default~=nil and spec then spec.default=copy(nextProps.Default) end
        if delta.Persist~=nil then spec.persist=delta.Persist end
        if entry and delta.Title then entry.label=delta.Title end
        presentation(self,root,nextProps,delta,win)
        for mirror in pairs(state.mirrors) do presentation(mirror,mirror._row,nextProps,delta,win) end
        if delta.Visible~=nil then setVisible(delta.Visible) end
        if disabled~=nil then setDisabled(disabled) end
        if delta.ButtonText then self:SetText(delta.ButtonText) end
        if delta.Badge~=nil then self:SetBadge(nextProps.Badge) end
        if delta.Text~=nil then
            if family=="Console" then self:Set(nextProps.Text) else self:SetText(nextProps.Text) end
        end
        if delta.Height then self:SetHeight(delta.Height) end
        if delta.MaxLines then self:SetMaxLines(delta.MaxLines) end
        if delta.Asset~=nil then self:SetImage(delta.Asset) end
        if delta.Suggestions then self:SetSuggestions(delta.Suggestions) end
        if delta.Min or delta.Max or delta.Step then
            if family=="Progress" then invoke("Programmatic",nativeRange,nextProps.Min,nextProps.Max)
            else
                spec.min,spec.max,spec.step=nextProps.Min,nextProps.Max,nextProps.Step
                self:_bounds(spec)
                for mirror in pairs(state.mirrors) do mirror:_bounds(spec) end
                self:Set(self:Get())
            end
        end
        if delta.Options then
            closeOwned(state)
            if family=="Dropdown" or mode=="PriorityList" then
                for mirror in pairs(state.mirrors) do mirror._options=copy(delta.Options) end
                invoke("Programmatic",nativeRefresh,copy(delta.Options))
                spec.default=copy(nextProps.Default)
            else
                self:_replaceOptions(copy(delta.Options))
                for mirror in pairs(state.mirrors) do mirror:_replaceOptions(copy(delta.Options)) end
                local current=self:Get()
                if mode=="Segmented" and not table.find(delta.Options,current) then current="" end
                if mode=="Radio" and nextProps.AllowNone and not table.find(spec.options,current) then current="" end
                self:Set(current)
            end
        end
        state.emit("Updated","Programmatic",copy(delta))
        return self
    end
    if options then
        function item:GetOptions() return copy(state.props.Options or {}) end
        function item:SetOptions(list) assert(typeof(list)=="table","Options required") return self:Update({Options=list}) end
        item.Refresh=item.SetOptions
    end
    if mode=="Autocomplete" then
        item.Refresh=item.SetSuggestions
    end
    if options then
        function item:Clear()
            assert(mode~="Radio" or state.props.AllowNone,"Radio Clear requires AllowNone")
            self:Set(if mode=="Group" or mode=="PriorityList" or mode=="Multi" or mode=="Priority" then {} else "")
        end
        if mode=="Priority" or mode=="Multi" then
            function item:SelectAll()
                local list=if mode=="Priority" then self:Get() else {}
                for _,v in ipairs(self:GetOptions()) do if not table.find(list,v) then table.insert(list,v) end end
                self:Set(list)
            end
        end
        if events.Reordered then
            function item:Reorder(order)
                local current=self:Get()
                assert(typeof(order)=="table" and #order==#current,"Expected a permutation of the selection")
                for _,v in ipairs(current) do assert(table.find(order,v),"Missing selected option") end
                self:Set(order)
            end
        end
    end
    if family=="Dropdown" then
        function item:Open()
            if self:IsDisabled() then error("Dropdown disabled") end
            if not state.open then
                invoke("Programmatic",self._open)
                assert(state.open,"Dropdown is hidden or blocked by another overlay")
            end
        end
        function item:Close() invoke("Programmatic",function() closeOwned(state) end) end
    elseif family=="Button" then
        function item:Click() return invoke("Programmatic",self._click) end
    elseif family=="Input" then
        function item:Focus() assert(not self:IsDisabled(),"Input disabled") self._textBox:CaptureFocus() end
        function item:Blur() self._textBox:ReleaseFocus(false) end
        function item:Clear() self:Set(if mode=="Text" or mode=="Autocomplete" then "" else 0) end
    end
    if allowed.Min then
        function item:SetRange(low,high)
            assert(typeof(low)=="number" and typeof(high)=="number","Expected two bounds")
            self:Update({Min=math.min(low,high),Max=math.max(low,high)})
        end
        if family=="Slider" then
            function item:SetStep(step) assert(typeof(step)=="number","Step required") self:Update({Step=step}) end
        end
    end
    -- Keep snapshots current even when callers use a renderer-specific setter.
    local function bindProperty(method,key)
        local original=item[method]
        if not original then return end
        item[method]=function(self,value,...)
            assert(not state.dead,"Destroyed component")
            local result=original(self,value,...)
            if key=="Zoom" then value=self:GetZoom()
            elseif key=="Height" then value=self._panel.Size.Y.Offset
            elseif key=="MaxLines" then value=self._maxLines end
            state.props[key]=copy(value)
            view[key]=copy(value)
            if key=="Title" and entry then entry.label=value end
            for mirror in pairs(state.mirrors) do
                if mirror[method] then mirror[method](mirror,copy(value),...) end
            end
            return result
        end
    end
    if family=="Paragraph" then
        bindProperty("SetTitle","Title")
        bindProperty("SetBadge","Badge")
        bindProperty("SetExpanded","Expanded")
    end
    if family=="Console" then bindProperty("SetHeight","Height") bindProperty("SetMaxLines","MaxLines") end
    if family=="ImageViewer" then bindProperty("SetImage","Asset") end
    if mode=="Autocomplete" then bindProperty("SetSuggestions","Suggestions") end
    if family=="Button" then bindProperty("SetLoading","Loading") end
    if item.SetText then bindProperty("SetText",if family=="Button" then "ButtonText" else "Text") end
    if family=="Progress" then bindProperty("SetIndeterminate","Indeterminate") end
    if family=="Section" or family=="Container" then bindProperty("SetFolded","Folded") end

    if family=="ImageViewer" then bindProperty("SetZoom","Zoom") end
    local function dispose()
        if state.dead or state.disposing then return end
        state.disposing=true
        item._disposed=true
        closeOwned(state)
        if family=="Section" and owner._groups and win._panelManager and not win._destroyed then win._panelManager:UnbindGroup(item) end
        if family=="Nested" then
            for _,page in pairs(item._groups) do
                page._disposed=true
                for _,child in ipairs(table.clone(page._elements)) do child:Destroy() end
            end
        elseif layout then item:Clear() end
        for mirror in pairs(state.mirrors) do mirror._row:Destroy() end
        if root.Parent then runtime.cancelTweensRecursive(root) end
        win._apiRows[root]=nil
        for id in pairs(state.claimed) do
            if win._entriesByFlag[id]==entry then win._entriesByFlag[id]=nil end
            win._pins[id]=nil
        end
        reg:release(win,state.claimed)
        if entry then remove(win._controlEntries,entry) remove(win._recentSearches,entry) end
        remove(owner._elements,item)
        if family=="Section" then
            remove(owner._groups,item)
            if owner._activeSection==item then owner._activeSection=nil end
        end
        state.emit("Destroyed","Programmatic")
        state.dead=true
        for conn in pairs(state.connections) do conn:Disconnect() end
        for _,sig in pairs(state.signals) do sig:Destroy() end
    end
    instance.own(root,dispose)
    function item:Destroy()
        if state.dead or state.disposing then return end
        dispose()
        root:Destroy()
        if family=="Section" and owner.Reflow and not win._destroyed then owner:Reflow() end
    end
    item.Remove=item.Destroy
    return item
end
return handles
