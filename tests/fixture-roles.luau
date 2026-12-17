-- The test observer records logical construction names without exposing them
-- on live instances or changing the production role registry.
local logicalNames = setmetatable({}, {__mode="k"})
local instanceFixture = fixtureRequire("src/utility/instance")
local createFixture = instanceFixture.create
instanceFixture.create = function(cls, props, children)
    local obj = createFixture(cls, props, children)
    logicalNames[obj] = props and props.Name
    return obj
end
local function childRole(parent, name)
    local child = instanceFixture.getRole(parent, name)
    if child and child.Parent == parent then return child end
    for _, obj in ipairs(parent:GetChildren()) do
        if logicalNames[obj] == name then return obj end
    end
    return nil
end
local function descRole(parent,name)
    for _,obj in ipairs(parent:GetDescendants()) do
        if logicalNames[obj] == name then return obj end
    end
    return nil
end
