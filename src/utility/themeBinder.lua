--!strict
-- src/utility/themeBinder.lua
-- Manages dynamic UI theme bindings across instantiated components

local themeBinder = {}
themeBinder.__index = themeBinder

export type Binding = {
    instance: Instance,
    property: string,
    token: string,
}

export type ThemeBinder = {
    bind: (self: ThemeBinder, inst: Instance, property: string, token: string) -> (),
    apply: (self: ThemeBinder, palette: { [string]: Color3 }) -> (),
    destroy: (self: ThemeBinder) -> (),
}

function themeBinder.new(): ThemeBinder
    local self = setmetatable({
        _bindings = {} :: { Binding },
        _currentPalette = nil :: { [string]: Color3 }?,
    }, themeBinder)
    return (self :: any) :: ThemeBinder
end

function themeBinder:bind(inst: Instance, property: string, token: string)
    local binding: Binding = {
        instance = inst,
        property = property,
        token = token,
    }
    table.insert(self._bindings, binding)

    if self._currentPalette and self._currentPalette[token] then
        (inst :: any)[property] = self._currentPalette[token]
    end
end

function themeBinder:apply(palette: { [string]: Color3 })
    self._currentPalette = palette
    local alive = {}

    for _, b in ipairs(self._bindings) do
        if b.instance and b.instance.Parent ~= nil then
            table.insert(alive, b)
            local color = palette[b.token]
            if color then
                (b.instance :: any)[b.property] = color
            end
        end
    end

    self._bindings = alive
end

function themeBinder:destroy()
    table.clear(self._bindings)
    self._currentPalette = nil
end

return themeBinder
