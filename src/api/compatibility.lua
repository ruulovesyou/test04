--!strict
-- Only translate legacy entry points. All construction goes through factory.create.
local compatibility = {}
local aliases = {
    Multi={"Dropdown","Multi"}, Dual={"Slider","Range"}, Segmented={"Selection","Segmented"},
    RadioGroup={"Selection","Radio"}, CheckboxGroup={"Checkbox","Group"},
    PriorityList={"Selection","PriorityList"}, Autocomplete={"Input","Autocomplete"},
    Grid={"Container","Grid"}, Text={"Paragraph","Text"}, Label={"Paragraph","Text"},
    Textbox={"Input","Text"}, MultiSelectDropdown={"Dropdown","Multi"}, ProgressBar={"Progress","Determinate"},
}

function compatibility.install(group, create)
    for name, pair in pairs(aliases) do
        group["Create"..name] = function(owner, input)
            local p = table.clone(input or {})
            p.Mode = pair[2]
            if pair[1]=="Dropdown" and (p.Priority==true or (p.Priority==nil and p.priority)) then p.Mode="Priority" end
            if name=="Textbox" and (p.Mode=="Text") and input then p.Mode=input.Mode or input.mode or "Text" end
            if name=="ProgressBar" and (p.Indeterminate or p.indeterminate) then p.Mode="Indeterminate" end
            return create(owner,pair[1],p,true)
        end
    end
end

function compatibility.forward(tab, group)
    for name, method in pairs(group) do
        if typeof(method)=="function" and (name:match("^Add") or name:match("^Create")) and not tab[name] then
            tab[name]=function(self, ...)
                local owner=self:_ensureTargetGroup()
                return owner[name](owner,...)
            end
        end
    end
end
return compatibility
