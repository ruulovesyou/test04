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
    _idx: number?,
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
        _byInstance = setmetatable({}, {__mode = "k"}),
        _instCleanups = setmetatable({}, {__mode = "k"}),
        _callbacks = {} :: { (palette: { [string]: any }) -> () },
        _currentPalette = nil :: { [string]: any }?,
    }, themeBinder)
    return (self :: any) :: ThemeBinder
end

function themeBinder:bind(inst: Instance, property: string, token: string)
    local resolvedProp = property
    if inst:IsA("TextLabel") then
        if resolvedProp == "ImageColor3" then
            resolvedProp = "TextColor3"
        elseif resolvedProp == "ImageTransparency" then
            resolvedProp = "TextTransparency"
        end
    end
    local bindings = self._bindings
    local map = self._byInstance[inst] or {}
    self._byInstance[inst] = map
    local previous = map[resolvedProp]
    if previous and previous._idx then
        previous.token = token
        if self._currentPalette and self._currentPalette[token] then
            runtime.cancelTweens(inst, { [resolvedProp] = true })
            local target: any = inst
            target[resolvedProp] = self._currentPalette[token]
        end
        return
    end
    local idx = #bindings + 1
    local binding: Binding = {
        instance = inst,
        property = resolvedProp,
        token = token,
        _idx = idx,
    }
    map[resolvedProp] = binding
    bindings[idx] = binding
    if not self._instCleanups[inst] then
        local conn: RBXScriptConnection? = nil
        conn = inst.Destroying:Connect(function()
            local instMap = self._byInstance[inst]
            if instMap then
                for _, b in pairs(instMap) do
                    local pos = b._idx
                    local n = #bindings
                    if pos and bindings[pos] == b then
                        if pos ~= n then
                            local last = bindings[n]
                            bindings[pos] = last
                            last._idx = pos
                        end
                        bindings[n] = nil
                    end
                    b._idx = nil
                end
                self._byInstance[inst] = nil
            end
            self._instCleanups[inst] = nil
            if conn then
                conn:Disconnect()
                conn = nil
            end
        end)
        self._instCleanups[inst] = conn
        binding.cleanup = conn
    end
    if self._currentPalette and self._currentPalette[token] then
        (inst :: any)[resolvedProp] = self._currentPalette[token]
    end
end

function themeBinder:onChange(fn: (palette: { [string]: any }) -> ()): () -> ()
    table.insert(self._callbacks, fn)
    if self._currentPalette then
        pcall(fn, self._currentPalette)
    end
    return function()
        local cbs = self._callbacks
        local idx = table.find(cbs, fn)
        if idx then
            local n = #cbs
            if idx ~= n then
                cbs[idx] = cbs[n]
            end
            cbs[n] = nil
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

local function isEffectivelyVisible(inst: Instance, visCache: { [Instance]: boolean }): boolean
    local cached = visCache[inst]
    if cached ~= nil then
        return cached
    end
    local cur: Instance? = inst
    local chain: { Instance } = {}
    local visible = true
    while cur do
        local c = visCache[cur]
        if c ~= nil then
            visible = c
            break
        end
        table.insert(chain, cur)
        if cur:IsA("GuiObject") and not (cur :: GuiObject).Visible then
            visible = false
            break
        end
        cur = cur.Parent
    end
    for _, node in ipairs(chain) do
        visCache[node] = visible
    end
    return visible
end

function themeBinder:apply(palette: { [string]: any }, animated: boolean?)
    self._currentPalette = palette
    local bindings = self._bindings
    local n = #bindings
    local i = 1
    local tweenInfo = runtime.Presets.Spring
    local visCache: { [Instance]: boolean }? = if animated then {} else nil

    while i <= n do
        local b = bindings[i]
        if b.instance and b.instance.Parent ~= nil then
            local color = palette[b.token]
            if color and ((b.instance :: any)[b.property] ~= color or runtime.hasActiveTweens(b.instance)) then
                if animated and visCache and isEffectivelyVisible(b.instance, visCache) then
                    runtime.tween(b.instance, tweenInfo, { [b.property] = color }, true)
                else
                    if runtime.hasActiveTweens(b.instance) then
                        runtime.cancelTweens(b.instance, { [b.property] = true })
                    end
                    (b.instance :: any)[b.property] = color
                end
            end
            i += 1
        else
            -- O(1) swap-remove dead binding
            if b.cleanup then b.cleanup:Disconnect(); b.cleanup = nil end
            b._idx = nil
            if i ~= n then
                local last = bindings[n]
                bindings[i] = last
                last._idx = i
            end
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
    table.clear(self._byInstance)
    table.clear(self._bindings)
    table.clear(self._callbacks)
    self._currentPalette = nil
end

return themeBinder
