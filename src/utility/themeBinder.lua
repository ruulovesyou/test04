--!strict
-- src/utility/themeBinder.lua
-- Reactive theme property bindings with O(1) swap cleanup and smooth animated theme crossfades

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local themeBinder = {}
themeBinder.__index = themeBinder

export type Binding = {
    instance: Instance,
    property: string,
    token: string,
    cleanup: RBXScriptConnection?,
}

export type ThemeBinder = {
    bind: (self: ThemeBinder, inst: Instance, property: string, token: string) -> (),
    onChange: (self: ThemeBinder, fn: (palette: { [string]: any }) -> ()) -> () -> (),
    get: (self: ThemeBinder, token: string) -> Color3,
    palette: (self: ThemeBinder) -> { [string]: any }?,
    apply: (self: ThemeBinder, palette: { [string]: any }, animated: boolean?) -> (),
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
    local binding = {
        instance = inst,
        property = property,
        token = token,
    }
    table.insert(self._bindings, binding)
    binding.cleanup = inst.Destroying:Connect(function()
        local index = table.find(self._bindings, binding)
        if index then table.remove(self._bindings, index) end
        binding.cleanup:Disconnect()
    end)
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

function themeBinder:apply(palette: { [string]: any }, animated: boolean?)
    self._currentPalette = palette
    local bindings = self._bindings
    local n = #bindings
    local i = 1
    local tweenInfo = runtime.Presets.Spring

    while i <= n do
        local b = bindings[i]
        if b.instance and b.instance.Parent ~= nil then
            local color = palette[b.token]
            if color then
                if animated then
                    runtime.tween(b.instance, tweenInfo, { [b.property] = color }, true)
                else
                    runtime.cancelTweens(b.instance, { [b.property] = true });
                    (b.instance :: any)[b.property] = color
                end
            end
            i += 1
        else
            -- O(1) swap-remove dead binding
            if b.cleanup then b.cleanup:Disconnect() end
            bindings[i] = bindings[n]
            bindings[n] = nil
            n -= 1
        end
    end

    for _, fn in ipairs(table.clone(self._callbacks)) do
        pcall(fn, palette)
    end
end

function themeBinder:destroy()
    for _, binding in ipairs(self._bindings) do
        if binding.cleanup then binding.cleanup:Disconnect() end
    end
    table.clear(self._bindings)
    table.clear(self._callbacks)
    self._currentPalette = nil
end

return themeBinder
