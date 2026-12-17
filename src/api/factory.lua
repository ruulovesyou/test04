--!strict
local schemas = require(script.Parent.schemas)
local handles = require(script.Parent.handle)
local instance = require(script.Parent.Parent.utility.instance)
local styles = require(script.Parent.Parent.utility.componentStyle)
local factory = {}
local variants = {
    Checkbox={Group="CheckboxGroup"}, Slider={Range="Dual"},
    Selection={Radio="RadioGroup", Segmented="Segmented", PriorityList="Dropdown"},
    Input={Autocomplete="Autocomplete"}, Container={Grid="Grid"},
}

local function settingsFlags(p)
    local settings = p.Settings or p.SubSettings
    if not settings then return {} end
    local items = typeof(settings)=="table" and (settings.Controls or settings.controls)
    if not items then return {p.Flag.."_mode", p.Flag.."_adj", p.Flag.."_extra"} end
    local flags={}
    for _, item in ipairs(items) do
        local flag = item.Flag or item.flag or (p.Flag.."_"..tostring(item.Title or item.title or "opt"))
        table.insert(flags,flag)
        local kind = string.lower(tostring(item.type or item.Type))
        if kind=="color" or kind=="colorpicker" then table.insert(flags,flag.."__alpha") end
    end
    return flags
end

function factory.install(group, extraRenderers: { [string]: any }?)
    local renderers = {}
    if typeof(extraRenderers) == "table" then
        for name, render in pairs(extraRenderers) do
            renderers[name] = render
        end
    end
    for name, render in pairs(group) do
        if name:match("^Create") then renderers[name:sub(7)] = render end
    end
    local function create(owner, family, input)
        assert(not rawget(owner,"_disposed"), "Cannot add to destroyed layout")
        local win = owner._window
        local reg = win._registry
        local p = schemas.normalize(family, input)
        local mode = p.Mode
        local key = (variants[family] or {})[mode] or family
        if family=="Section" then
            return group.new(owner._tab,p,nil,owner)
        end
        local render = renderers[key]
        assert(render, "Missing renderer for "..key)
        local view = schemas.copy(p)
        if family=="Input" then view.Mode=string.lower(mode) end
        if family=="Console" and view.Text==nil then view.Text=view.Default end
        if family=="ColorPicker" and view.Transparency~=nil then
            view.Alpha=1-math.clamp(view.Transparency,0,1)
            p.Alpha=view.Alpha
        end
        if mode=="PriorityList" then view.Priority=true view.Multi=true view.InlinePriority=true end
        if not p.Flag and not schemas.layout[family] and family~="Paragraph" and family~="Divider" and family~="ImageViewer" then
            if key=="RadioGroup" or key=="CheckboxGroup" or key=="Autocomplete" or key=="TagInput" then
                p.Flag=owner:_widgetFlag(if key=="TagInput" then "tags" else key:gsub("^%u",string.lower),p)
            else
                local base=p.Name or (if key=="Dual" then "DualSlider" else key)
                local flag, i=base,1
                while reg:getSpec(flag) or win._entriesByFlag[flag] do
                    i+=1
                    flag=base.."_"..i
                end
                p.Flag=flag
            end
        end
        view.Flag=p.Flag
        local children=if p.Flag and (schemas.state[family] or family=="Button") then settingsFlags(p) else {}
        if p.Flag then table.insert(children, p.Flag) end
        if family=="ColorPicker" then
            local opacity = styles.resolve(win, "colorpicker", view).opacity
            if opacity ~= "none" and opacity ~= false then table.insert(children,p.Flag.."__alpha") end
        end
        local claimed=reg:claim(win,children)
        -- Native registry subscribers paint each representation. Only the owner notifies clients.
        if schemas.state[family] then view.Callback=nil end
        local state=handles.state(win,p,family,view,claimed)
        view._api=state
        if family=="Button" or family=="ImageViewer" then
            view.Callback=function(...) state.action(...) end
        end
        local finish=instance.beginConstruction(owner._container)
        local ok,result=pcall(function()
            local item=render(owner,view)
            return handles.attach(item,owner,state)
        end)
        finish(ok)
        if not ok then
            if state.root then win._apiRows[state.root]=nil end
            reg:release(win,claimed,true)
            error(result,2)
        end
        for _, token in pairs(claimed) do token.pending=nil end
        return result
    end
    for family in pairs(schemas.modes) do
        group["Create"..family]=function(self,p) return create(self,family,p) end
    end
end

function factory.forwardToTab(tab, group)
    for family in pairs(schemas.modes) do
        local name = "Create" .. family
        if not tab[name] then
            tab[name] = function(self, p)
                return self:_ensureTargetGroup()[name](self:_ensureTargetGroup(), p)
            end
        end
    end
    for _, name in ipairs({
        "CreateNote", "CreateCustom",
        "CreateHotbar", "CreateBreadcrumbs", "CreateBadge",
        "CreateLivePreview", "CreateDiffViewer", "CreateHistoryPanel", "CreateSnapshotCompare",
    }) do
        if typeof(group[name]) == "function" and not tab[name] then
            tab[name] = function(self, ...)
                local owner = self:_ensureTargetGroup()
                return owner[name](owner, ...)
            end
        end
    end
end

function factory.sectionProps(p)
    return schemas.normalize("Section",p,false)
end

function factory.section(item,parent,p)
    local normalized=schemas.copy(p)
    return handles.attach(item,parent,handles.state(item._window,normalized,"Section",p,{}))
end
return factory
