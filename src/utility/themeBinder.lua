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
        lastApplyMs = 0,
    }, themeBinder)
    return (self :: any) :: ThemeBinder
end

local function removeInstanceBindings(self: any, inst: Instance)
    local bindings = self._bindings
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
    local conn = self._instCleanups[inst]
    self._instCleanups[inst] = nil
    if conn then conn:Disconnect() end
end

function themeBinder:bind(inst: Instance, property: string, token: string)
    local resolvedProp = property
    if (resolvedProp == "ImageColor3" or resolvedProp == "ImageTransparency") and inst:IsA("TextLabel") then
        if resolvedProp == "ImageColor3" then
            resolvedProp = "TextColor3"
        else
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
        local conn = inst.Destroying:Connect(function()
            removeInstanceBindings(self, inst)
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
    local chain: { Instance }? = nil
    local visible = true
    while cur do
        local c = visCache[cur]
        if c ~= nil then
            visible = c
            break
        end
        if chain then
            table.insert(chain, cur)
        else
            chain = { cur }
        end
        if cur:IsA("GuiObject") and not (cur :: GuiObject).Visible then
            visible = false
            break
        end
        cur = cur.Parent
    end
    if chain then
        for i = 1, #chain do
            visCache[chain[i]] = visible
        end
    end
    return visible
end

function themeBinder:apply(palette: { [string]: any }, animated: boolean?)
    local t0 = os.clock()
    self._currentPalette = palette
    local bindings = self._bindings
    local tweenInfo = runtime.Presets.Spring
    local visCache: { [Instance]: boolean }? = if animated then {} else nil

    local anyActive = runtime.hasAnyActiveTweens()
    -- Destroying owns removal. Detached controls still receive the latest palette.
    for i = 1, #bindings do
        local b = bindings[i]
        local color = palette[b.token]
        if color then
            local inst: any = b.instance
            local prop = b.property
            local active = anyActive and runtime.hasActiveTweens(inst, prop)
            if inst[prop] ~= color or active then
                if animated and visCache and inst.Parent and isEffectivelyVisible(inst, visCache) then
                    runtime.tween(inst, tweenInfo, { [prop] = color }, true)
                else
                    if active then runtime.cancelTweens(inst, { [prop] = true }) end
                    inst[prop] = color
                end
            end
        end
    end

    for _, fn in ipairs(table.clone(self._callbacks)) do
        pcall(fn, palette)
    end
    self.lastApplyMs = (os.clock() - t0) * 1000
end

function themeBinder:destroy()
    for _, binding in ipairs(self._bindings) do
        if binding.cleanup then binding.cleanup:Disconnect() end
    end
    table.clear(self._instCleanups)
    table.clear(self._byInstance)
    table.clear(self._bindings)
    table.clear(self._callbacks)
    self._currentPalette = nil
end

return themeBinder
