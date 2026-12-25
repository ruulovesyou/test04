--!strict
local schemas: any = {}
schemas.Clear = table.freeze({})
schemas.modes = {
    Button = {"Standard", "Split"}, Toggle = {"Standard"}, Checkbox = {"Single", "Group"},
    Slider = {"Single", "Range"}, Dropdown = {"Single", "Multi", "Priority"},
    Selection = {"Radio", "Segmented", "PriorityList"},
    Input = {"Text", "Number", "Stepper", "Autocomplete"}, Keybind = {"Standard"},
    ColorPicker = {"Color"}, Paragraph = {"Paragraph", "Text"},
    Progress = {"Determinate", "Indeterminate"}, Status = {"Standard"}, Stat = {"Standard"},
    Console = {"Standard"}, ImageViewer = {"Standard"}, Divider = {"Standard"},
    Container = {"Vertical", "Horizontal", "Grid"}, Nested = {"Tabs"}, Section = {"Standard"},
    TagInput = {"Standard"},
}
schemas.state = { Toggle=true, Checkbox=true, Slider=true, Dropdown=true, Selection=true,
    Input=true, Keybind=true, ColorPicker=true, TagInput=true }
schemas.layout = {Section=true, Container=true, Nested=true}
local optional = {Description=true, Tooltip=true, Callback=true, Badge=true, Icon=true}
local kinds = {Title="string", Description="string", Tooltip="string", Callback="function",
    Visible="boolean", Disabled="boolean", Persist="boolean", LayoutOrder="number",
    Min="number", Max="number", Step="number", Flag="string", Mode="string", Options="table",
    ButtonText="string", Folded="boolean", Tabs="table", SecondaryActions="table"}
local function copy(value: any, seen: any?): any
    if typeof(value) ~= "table" or value == schemas.Clear or getmetatable(value) ~= nil then return value end
    local visited = seen or {}
    if visited[value] then return visited[value] end
    local out = {}
    visited[value] = out
    for k,v in pairs(value) do out[k] = copy(v, visited) end
    return out
end
schemas.copy = copy

function schemas.keys(input)
    assert(typeof(input) == "table", "Expected a property table")
    local out = {}
    for key,v in pairs(input) do
        assert(typeof(key) == "string", "Property names must be strings")
        local prop = key:gsub("^%l", string.upper)
        if input[prop] == nil or key == prop then out[prop] = copy(v) end
    end
    return out
end

local function validateOptions(family, mode, options)
    local seen = {}
    for i,item in ipairs(options) do
        local id = item
        if typeof(item) == "table" and (mode == "Radio" or mode == "Group") then
            id = item.Id or item.id
            if typeof(id)=="number" then id=tostring(id) end
        end
        assert(typeof(id) == "string" and not seen[id], family .. " invalid or duplicate option #" .. i)
        seen[id] = true
    end
end

local function dimensions(family,p)
    local function number(key,low,high,integer)
        if p[key]==nil then return end
        local n=tonumber(p[key])
        assert(n and math.abs(n)<math.huge, key.." must be finite")
        p[key]=math.clamp(if integer then math.floor(n) else n,low,high)
    end
    if family=="ImageViewer" then
        number("Height",60,420)
        number("MinZoom",0.5,math.huge)
        number("MaxZoom",p.MinZoom or 1,math.huge)
        if p.MinZoom and p.MinZoom>4 and not p.MaxZoom then p.MaxZoom=p.MinZoom end
    elseif family=="Console" then
        number("Height",48,math.huge)
        number("MaxLines",10,math.huge,true)
    elseif family=="TagInput" then
        if p.MaxTags~=nil then assert(tonumber(p.MaxTags) and tonumber(p.MaxTags)>=1, "MaxTags must be positive") end
        number("MaxTags",1,math.huge,true)
    elseif family=="Progress" then
        number("Steps",0,math.huge,true)
    end
end

local function validate(family, mode, p, patch)
    for k,v in pairs(p) do
        if v == schemas.Clear then
            assert(patch and optional[k], "Cannot clear " .. k)
        elseif kinds[k] then
            assert(typeof(v) == kinds[k], k .. " must be a " .. kinds[k])
            if kinds[k] == "number" then assert(math.abs(v) < math.huge, k .. " must be finite") end
        end
    end
    if patch and p.Text~=nil then assert(typeof(p.Text)=="string","Text must be a string") end
    if patch and p.Badge and p.Badge~=schemas.Clear then assert(typeof(p.Badge)=="string","Badge must be text") end
    if p.Asset~=nil then assert(typeof(p.Asset)=="number" or typeof(p.Asset)=="string","Invalid Asset") end
    if p.LayoutOrder then assert(p.LayoutOrder % 1 == 0, "LayoutOrder must be an integer") end
    if p.Flag then assert(p.Flag:find("%S") and p.Flag ~= "*", "Invalid Flag") end
    if p.Options~=nil and (family=="Dropdown" or family=="Selection" or mode=="Group") then
        validateOptions(family, mode, p.Options)
    end
    if p.Icon~=nil and p.Icon ~= schemas.Clear then
        assert(typeof(p.Icon)=="string" or typeof(p.Icon)=="number", "Invalid Icon")
    end
    if p.Suggestions~=nil then assert(typeof(p.Suggestions)=="table" or typeof(p.Suggestions)=="function","Invalid Suggestions") end
    if p.Default ~= nil and patch then
        local v = p.Default
        if family=="Toggle" or (family=="Checkbox" and mode=="Single") then
            assert(typeof(v)=="boolean","Boolean Default expected")
        elseif mode=="Range" then
            local a, b = if typeof(v)=="table" then tonumber(v[1]) else nil, if typeof(v)=="table" then tonumber(v[2]) else nil
            assert(a and b and a == a and b == b and math.abs(a) < math.huge and math.abs(b) < math.huge, "Range Default requires two finite numbers")
        elseif family=="Slider" or family=="Progress" or mode=="Stepper" or mode=="Number" then
            local n = tonumber(v)
            assert(n and n == n and math.abs(n) < math.huge, "Finite numeric Default expected")
        elseif mode=="Group" or mode=="PriorityList" or mode=="Multi" or mode=="Priority" or family=="TagInput" then
            assert(typeof(v)=="table", "List Default expected")
        elseif family=="ColorPicker" then
            assert(typeof(v)=="Color3" or (typeof(v)=="string" and v:match("^#?%x%x%x%x%x%x$")), "Expected Color3 or hex Default")
        elseif family=="Keybind" then
            assert(typeof(v)=="string" or typeof(v)=="EnumItem" or (typeof(v)=="table" and typeof(v.key)=="string"),"Invalid key Default")
        elseif family=="Selection" or family=="Dropdown" or family=="Input" then
            assert(typeof(v)=="string","String Default expected")
        end
    end
end

function schemas.normalize(family, input)
    local p = schemas.keys(input or {})
    local modes = schemas.modes[family]
    local requested = p.Mode
    if requested == nil then
        if family=="Dropdown" then requested = if p.Priority then "Priority" elseif p.Multi then "Multi" else "Single"
        elseif family=="Container" then requested = p.Direction
        elseif family=="Button" and p.SecondaryActions and #p.SecondaryActions>0 then requested="Split"
        elseif family=="Progress" and p.Indeterminate then requested="Indeterminate" end
    end
    local mode
    for _,candidate in ipairs(modes) do
        if string.lower(tostring(requested or modes[1])) == string.lower(candidate) then mode=candidate break end
    end
    assert(mode, "Invalid " .. family .. " Mode " .. tostring(requested))
    if schemas.layout[family] then p.Flag=nil end
    if schemas.state[family] then assert(p.Flag, family .. " requires a manual Flag") end
    p.Mode = mode
    if family=="Dropdown" then p.Priority=mode=="Priority" p.Multi=mode~="Single" end
    if family=="Container" then p.Direction=mode end
    if family=="Progress" then p.Indeterminate=mode=="Indeterminate" end
    if family=="Button" and mode=="Split" then
        p.SecondaryActions=p.SecondaryActions or p.Actions
        assert(typeof(p.SecondaryActions)=="table" and #p.SecondaryActions>0,"Split requires SecondaryActions")
    elseif family=="Button" then p.SecondaryActions=nil end
    if family=="Nested" and not p.Tabs then p.Tabs={"General","Advanced"} end
    if p.Visible==nil then p.Visible=true end
    if p.Disabled==nil then p.Disabled=false end
    if family=="Nested" and p.Tabs then
        local names={}
        assert(#p.Tabs>0,"Tabs cannot be empty")
        for _,name in ipairs(p.Tabs) do
            assert(typeof(name)=="string" and not names[name],"Invalid or duplicate tab")
            names[name]=true
        end
    end
    dimensions(family,p)
    validate(family,mode,p,false)
    if p.Default~=nil then validate(family,mode,{Default=p.Default},true) end
    return p
end

function schemas.patch(family, current, changes, allowed)
    local delta = schemas.keys(changes)
    for key in pairs(delta) do
        assert(key~="Mode" and key~="Type" and key~="Flag" and key~="Family", key.." is immutable")
        assert(allowed[key], "Unsupported "..family.." patch: "..key)
    end
    dimensions(family,delta)
    validate(family,current.Mode,delta,true)
    local nextProps = copy(current)
    for k,v in pairs(delta) do nextProps[k]=if v==schemas.Clear then nil else v end
    if delta.Min or delta.Max or delta.Step then
        if nextProps.Min ~= nil and nextProps.Max ~= nil then
            assert(nextProps.Min <= nextProps.Max, "Invalid bounds")
        end
        assert((nextProps.Step or 0) >= 0, "Invalid step")
    end
    if delta.Height~=nil or delta.MaxLines~=nil then
        assert((delta.Height==nil or typeof(delta.Height)=="number") and (delta.MaxLines==nil or typeof(delta.MaxLines)=="number"), "Invalid console dimensions")
    end
    return nextProps, delta
end
return schemas
