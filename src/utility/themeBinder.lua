--!strict
-- src/utility/themeBinder.lua
-- Manages reactive theme property bindings and theme-change callbacks

local themeBinder = {}
themeBinder.__index = themeBinder

export type Binding = {
    instance: Instance,
    property: string,
    token: string,
}

export type ThemeBinder = {
    bind: (self: ThemeBinder, inst: Instance, property: string, token: string) -> (),
    onChange: (self: ThemeBinder, fn: (palette: { [string]: any }) -> ()) -> () -> (),
    get: (self: ThemeBinder, token: string) -> Color3,
    palette: (self: ThemeBinder) -> { [string]: any }?,
    apply: (self: ThemeBinder, palette: { [string]: any }) -> (),
    destroy: (self: ThemeBinder) -> (),
}

function themeBinder.new(): ThemeBinder
    local self = setmetatable({
        _bindings = {} :: { Binding },
        _callbacks = {} :: { (palette: { [string]: any }) -> () },
        _currentPalette = nil :: { [string]: any }?,
    }, themeBinder)
    return (self :: any) :: ThemeBinder
end

function themeBinder:bind(inst: Instance, property: string, token: string)
    table.insert(self._bindings, {
        instance = inst,
        property = property,
        token = token,
    })
    if self._currentPalette and self._currentPalette[token] then
        (inst :: any)[property] = self._currentPalette[token]
    end
end

function themeBinder:onChange(fn: (palette: { [string]: any }) -> ()): () -> ()
    table.insert(self._callbacks, fn)
    if self._currentPalette then
        pcall(fn, self._currentPalette)
    end
    return function()
        local idx = table.find(self._callbacks, fn)
        if idx then
            table.remove(self._callbacks, idx)
        end
    end
end

function themeBinder:get(token: string): Color3
    if self._currentPalette and self._currentPalette[token] then
        return self._currentPalette[token]
    end
    return Color3.fromRGB(221, 221, 221)
end

function themeBinder:palette(): { [string]: any }?
    return self._currentPalette
end

function themeBinder:apply(palette: { [string]: any })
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

    for _, fn in ipairs(table.clone(self._callbacks)) do
        pcall(fn, palette)
    end
end

function themeBinder:destroy()
    table.clear(self._bindings)
    table.clear(self._callbacks)
    self._currentPalette = nil
end

return themeBinder
