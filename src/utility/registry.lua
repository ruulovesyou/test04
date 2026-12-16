--!strict
-- src/utility/registry.lua
-- Central state flag store, validation, deep comparison, pending hydration, snapshots, and observation

local signal = if script and script.Parent then require(script.Parent.signal) else require("./signal")
local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local registry = {}
registry.__index = registry

export type ControlSpec = {
    flag: string,
    type: string,
    default: any,
    min: number?,
    max: number?,
    step: number?,
    options: { string }?,
    unit: string?,
    persist: boolean?,
    normalize: ((any) -> any)?,
}

export type SetMeta = {
    silentCallback: boolean?,
    source: string?,
    force: boolean?,
}

export type RestoreOptions = {
    silentCallback: boolean?,
    source: string?,
    stageUnregistered: boolean?,
}

export type Registry = {
    register: (self: Registry, spec: ControlSpec) -> (),
    unregister: (self: Registry, flag: string) -> (),
    getSpec: (self: Registry, flag: string) -> ControlSpec?,
    isPersistent: (self: Registry, flag: string) -> boolean,
    get: (self: Registry, flag: string) -> any,
    set: (self: Registry, flag: string, value: any, silentOrMeta: (boolean | SetMeta)?) -> any,
    reset: (self: Registry, flag: string, silentOrMeta: (boolean | SetMeta)?) -> any,
    resetAll: (self: Registry, opts: (boolean | SetMeta)?) -> (),
    on: (self: Registry, flag: string, callback: (value: any, oldValue: any, meta: SetMeta?) -> ()) -> any,
    setPendingValues: (self: Registry, data: { [string]: any }?) -> (),
    getPendingValues: (self: Registry) -> { [string]: any },
    clearPendingValues: (self: Registry) -> (),
    snapshot: (self: Registry, persistedOnly: boolean?) -> { [string]: any },
    restore: (self: Registry, data: { [string]: any }, opts: RestoreOptions?) -> (),
    destroy: (self: Registry) -> (),
}

function registry.new(): Registry
    local self = setmetatable({
        _controls = {} :: { [string]: ControlSpec },
        _values = {} :: { [string]: any },
        _pendingValues = {} :: { [string]: any },
        _signals = {} :: { [string]: any },
        _globalSignal = signal.new(),
        _subscribers = {} :: { any },
        _computeds = {} :: { any },
        _inTx = false,
        _dispatching = false,
        _reentrantQueue = {} :: { any },
        _activeFlags = {} :: { [string]: boolean },
    }, registry)
    return (self :: any) :: Registry
end

local function clamp(v: number, min: number, max: number): number
    if min > max then
        min, max = max, min
    end
    return math.max(min, math.min(max, v))
end

local function cloneValue(v: any): any
    if typeof(v) == "table" then
        local copy = {}
        for k, item in pairs(v) do
            copy[k] = cloneValue(item)
        end
        return copy
    end
    return v
end

local function valuesEqual(a: any, b: any): boolean
    if a == b then
        return true
    end
    local ta = typeof(a)
    local tb = typeof(b)
    if ta ~= tb then
        return false
    end
    if ta == "Color3" then
        return math.abs(a.R - b.R) < 1e-4 and math.abs(a.G - b.G) < 1e-4 and math.abs(a.B - b.B) < 1e-4
    end
    if ta == "table" then
        local countA = 0
        for k, va in pairs(a) do
            countA += 1
            if not valuesEqual(va, b[k]) then
                return false
            end
        end
        local countB = 0
        for _ in pairs(b) do
            countB += 1
        end
        return countA == countB
    end
    return false
end

local function toColor3Safe(val: any): any
    if typeof(val) == "Color3" then
        return val
    end
    if typeof(val) == "table" then
        if typeof(val.r) == "number" and typeof(val.g) == "number" and typeof(val.b) == "number" then
            local r = math.clamp(math.round(val.r), 0, 255)
            local g = math.clamp(math.round(val.g), 0, 255)
            local b = math.clamp(math.round(val.b), 0, 255)
            if typeof(Color3) == "table" and (Color3 :: any).fromRGB then
                return (Color3 :: any).fromRGB(r, g, b)
            end
            return { R = r / 255, G = g / 255, B = b / 255 }
        elseif val.__type == "Color3" and typeof(val.hex) == "string" then
            val = val.hex
        elseif typeof(val.R) == "number" and typeof(val.G) == "number" and typeof(val.B) == "number" then
            if typeof(Color3) == "table" and (Color3 :: any).new then
                return (Color3 :: any).new(
                    math.clamp(val.R, 0, 1),
                    math.clamp(val.G, 0, 1),
                    math.clamp(val.B, 0, 1)
                )
            end
            return { R = math.clamp(val.R, 0, 1), G = math.clamp(val.G, 0, 1), B = math.clamp(val.B, 0, 1) }
        end
    end
    if typeof(val) == "string" then
        local clean = val:gsub("#", "")
        if #clean == 3 then
            clean = clean:sub(1, 1):rep(2) .. clean:sub(2, 2):rep(2) .. clean:sub(3, 3):rep(2)
        end
        if #clean == 6 and clean:match("^%x%x%x%x%x%x$") then
            local r = tonumber(clean:sub(1, 2), 16) or 255
            local g = tonumber(clean:sub(3, 4), 16) or 255
            local b = tonumber(clean:sub(5, 6), 16) or 255
            if typeof(Color3) == "table" and (Color3 :: any).fromRGB then
                return (Color3 :: any).fromRGB(r, g, b)
            end
            return { R = r / 255, G = g / 255, B = b / 255 }
        end
    end
    return nil
end

function registry:validate(spec: ControlSpec, val: any): any
    if spec.normalize then return spec.normalize(val) end
    local t = spec.type
    if t == "toggle" or t == "check" then
        return if typeof(val) == "boolean" then val else (spec.default == true)
    elseif t == "range" or t == "number" or t == "stepper" or t == "progress" then
        local num = tonumber(val)
        local min = tonumber(spec.min) or 0
        local max = tonumber(spec.max) or 100000
        if min > max then min, max = max, min end
        if not num or num ~= num or num == math.huge or num == -math.huge then
            local defNum = tonumber(spec.default) or min
            return clamp(defNum, min, max)
        end
        local step = tonumber(spec.step)
        if step and step > 0 then
            num = min + math.round((num - min) / step) * step
        end
        return clamp(num, min, max)
    elseif t == "dual" then
        local min = tonumber(spec.min) or 0
        local max = tonumber(spec.max) or 100
        if min > max then min, max = max, min end
        local step = tonumber(spec.step)
        if typeof(val) ~= "table" or #val < 2 then
            local def = if typeof(spec.default) == "table" and #spec.default >= 2 then spec.default else { min, max }
            local da = clamp(tonumber(def[1]) or min, min, max)
            local db = clamp(tonumber(def[2]) or max, min, max)
            if da > db then da, db = db, da end
            return { da, db }
        end
        local a = tonumber(val[1]) or min
        local b = tonumber(val[2]) or max
        if a ~= a then a = min end
        if b ~= b then b = max end
        if step and step > 0 then
            a = min + math.round((a - min) / step) * step
            b = min + math.round((b - min) / step) * step
        end
        a = clamp(a, min, max)
        b = clamp(b, min, max)
        if a > b then a, b = b, a end
        return { a, b }
    elseif t == "select" or t == "segment" then
        local opts = if typeof(spec.options) == "table" then spec.options else {}
        if val == "" and t == "select" then return "" end
        if table.find(opts, val) then return val end
        if spec.default == "" and t == "select" then return "" end
        if opts[1] ~= nil then return opts[1] end
        return spec.default
    elseif t == "multi" then
        local opts = if typeof(spec.options) == "table" then spec.options else {}
        if typeof(val) ~= "table" then
            return {}
        end
        local res = {}
        for _, opt in ipairs(val) do
            if typeof(opt) == "string" and table.find(opts, opt) and not table.find(res, opt) then
                table.insert(res, opt)
            end
        end
        return res
    elseif t == "color" then
        local parsed = toColor3Safe(val)
        if parsed ~= nil then return parsed end
        return toColor3Safe(spec.default) or spec.default
    elseif t == "key" then
        local defaultMode = if typeof(spec.default) == "table" and typeof(spec.default.mode) == "string"
            then tostring(spec.default.mode)
            else "Toggle"
        if typeof(val) == "string" then
            return { key = val, mode = defaultMode }
        end
        if typeof(val) == "table" and typeof(val.key) == "string" then
            local mode = tostring(val.mode or defaultMode)
            if mode ~= "Toggle" and mode ~= "Hold" and mode ~= "Press" then
                mode = defaultMode
            end
            return { key = val.key, mode = mode }
        end
        if typeof(spec.default) == "table" and typeof(spec.default.key) == "string" then
            return { key = tostring(spec.default.key), mode = defaultMode }
        end
        return { key = "Insert", mode = defaultMode }
    elseif t == "text" or t == "status" then
        if val == nil then
            return tostring(spec.default or "")
        end
        return tostring(val)
    end
    return val
end

function registry:register(spec: ControlSpec)
    local flag = spec.flag
    if typeof(flag) ~= "string" or flag == "" then
        return
    end
    -- A secondary view subscribes to the owner's spec without replacing it.
    if self._controls[flag] and self._controls[flag].apiOwner then return end
    local normalized: ControlSpec = table.clone(spec)
    if normalized.persist == nil then
        normalized.persist = (normalized.type ~= "progress" and normalized.type ~= "status")
    end
    self._controls[flag] = normalized
    if normalized.persist == false then self._pendingValues[flag] = nil end

    if normalized.persist ~= false and self._pendingValues[flag] ~= nil then
        local rawPending = self._pendingValues[flag]
        self._pendingValues[flag] = nil
        self._values[flag] = self:validate(normalized, rawPending)
    elseif self._values[flag] == nil then
        self._values[flag] = self:validate(normalized, normalized.default)
    else
        -- Re-validate existing value against updated spec (e.g., dropdown:Refresh)
        self._values[flag] = self:validate(normalized, self._values[flag])
    end

    if not self._signals[flag] then
        self._signals[flag] = signal.new()
    end
end

function registry:unregister(flag: string)
    self._controls[flag] = nil
    self._values[flag] = nil
    self._pendingValues[flag] = nil
    if self._signals[flag] then
        self._signals[flag]:Destroy()
        self._signals[flag] = nil
    end
end

function registry:getSpec(flag: string): ControlSpec?
    return self._controls[flag]
end

function registry:isPersistent(flag: string): boolean
    local spec = self._controls[flag]
    if not spec then
        return false
    end
    return spec.persist ~= false
end

function registry:get(flag: string): any
    return cloneValue(self._values[flag])
end

function registry:set(flag: string, value: any, silentOrMeta: (boolean | SetMeta)?): any
    local spec = self._controls[flag]
    if not spec then return nil end

    local silent = (silentOrMeta == true)
    local meta: SetMeta? = if typeof(silentOrMeta) == "table" then silentOrMeta else nil
    local force = if meta and meta.force == true then true else false

    local validated = self:validate(spec, value)
    local old = self._values[flag]
    local api=spec.apiOwner
    if api and api.source then
        meta=table.clone(meta or {})
        meta.source=api.source
    end
    if self._activeFlags[flag] then
        if api and not valuesEqual(old,validated) then
            api.pending={value=cloneValue(validated),meta=if silent then true else meta}
        end
        return cloneValue(old)
    end
    self._values[flag] = cloneValue(validated)

    if not silent and (force or not valuesEqual(old, validated)) then
        self._activeFlags[flag] = true
        if self._signals[flag] then
            self._signals[flag]:Fire(validated, old, meta)
        end
        if api and not valuesEqual(old,validated) then api.changed(validated,old,meta) end
        self._globalSignal:Fire(flag, validated, old, meta)
        self:_notify({[flag] = true})
        self._activeFlags[flag] = nil
        if api and api.pending and not api.draining then
            api.draining=true
            for _=1,64 do
                local queued=api.pending
                if not queued or api.dead then break end
                api.pending=nil
                self:set(flag,queued.value,queued.meta)
            end
            api.draining=false
            if api.pending then api.pending=nil runtime.warn("Recursive change limit: "..flag) end
        end
    end
    return validated
end

function registry:reset(flag: string, silentOrMeta: (boolean | SetMeta)?): any
    local spec = self._controls[flag]
    if spec then
        return self:set(flag, spec.default, if silentOrMeta==nil then {source="Reset"} else silentOrMeta)
    end
    return nil
end

function registry:resetAll(opts: (boolean | SetMeta)?)
    self:clearPendingValues()
    for flag, spec in pairs(self._controls) do
        if spec.persist ~= false then
            self:set(flag, spec.default, opts)
        end
    end
end

function registry:on(flag: string, callback: (value: any, oldValue: any, meta: SetMeta?) -> ()): any
    if flag == "*" then
        return self._globalSignal:Connect(callback)
    end
    if not self._signals[flag] then
        self._signals[flag] = signal.new()
    end
    return self._signals[flag]:Connect(callback)
end

function registry:setPendingValues(data: { [string]: any }?)
    table.clear(self._pendingValues)
    if typeof(data) ~= "table" then
        return
    end
    for k, v in pairs(data) do
        if typeof(k) == "string" and k ~= "" then
            self._pendingValues[k] = cloneValue(v)
        end
    end
end

function registry:getPendingValues(): { [string]: any }
    local out = {}
    for k, v in pairs(self._pendingValues) do
        out[k] = cloneValue(v)
    end
    return out
end

function registry:clearPendingValues()
    table.clear(self._pendingValues)
end

function registry:snapshot(persistedOnly: boolean?): { [string]: any }
    local snap = {}
    for k, v in pairs(self._values) do
        local spec = self._controls[k]
        if not persistedOnly or (spec and spec.persist ~= false) then
            snap[k] = cloneValue(v)
        end
    end
    return snap
end

function registry:restore(data: { [string]: any }, opts: RestoreOptions?)
    if typeof(data) ~= "table" then
        return
    end
    local restoreOpts = opts or {}
    local meta: SetMeta = {
        silentCallback = if restoreOpts.silentCallback ~= nil then restoreOpts.silentCallback else true,
        source = restoreOpts.source or "restore",
    }
    local stageUnregistered = restoreOpts.stageUnregistered == true

    for k, v in pairs(data) do
        if typeof(k) == "string" and k ~= "" then
            local spec = self._controls[k]
            if spec then
                if spec.persist ~= false then
                    self._pendingValues[k] = nil
                    self:set(k, v, meta)
                end
            elseif stageUnregistered then
                self._pendingValues[k] = cloneValue(v)
            end
        end
    end
end

function registry:_notify(changedSet: { [string]: boolean })
    -- Notify computed values
    for _, comp in ipairs(table.clone(self._computeds)) do
        if not comp._destroyed then
            local hit = false
            for _, dep in ipairs(comp._deps) do
                if changedSet[dep] then hit = true break end
            end
            if hit then
                comp:_recompute()
            end
        end
    end

    -- Notify Subscribe callbacks once per transaction
    for _, sub in ipairs(table.clone(self._subscribers)) do
        if not sub._destroyed then
            local hitFlags: { string } = {}
            local vals: { [string]: any } = {}
            for _, f in ipairs(sub.flags) do
                vals[f] = cloneValue(self._values[f])
                if changedSet[f] then
                    table.insert(hitFlags, f)
                end
            end
            if #hitFlags > 0 then
                pcall(sub.fn, vals, hitFlags)
            end
        end
    end
end

function registry:validateStrict(spec: ControlSpec, val: any): (boolean, any, string?)
    if not spec then
        return false, nil, "unknown_flag"
    end
    local t = spec.type
    if t == "boolean" or t == "toggle" or t == "checkbox" or t == "check" then
        if typeof(val) ~= "boolean" then
            return false, nil, "expected_boolean"
        end
        return true, val, nil
    elseif t == "number" or t == "slider" or t == "range" or t == "progress" or t == "stepper" then
        if typeof(val) ~= "number" or val ~= val or val == math.huge or val == -math.huge then
            return false, nil, "invalid_number"
        end
        if spec.min and val < spec.min then return false, nil, "below_min" end
        if spec.max and val > spec.max then return false, nil, "above_max" end
        return true, self:validate(spec, val), nil
    elseif t == "string" or t == "input" or t == "dropdown" or t == "segmented" or t == "select" or t == "segment" or t == "text" or t == "radio" then
        if typeof(val) ~= "string" then
            return false, nil, "expected_string"
        end
        if spec.options and #spec.options > 0 and not table.find(spec.options, val) and not (val == "" and (t == "select" or t == "radio")) then
            return false, nil, "invalid_option"
        end
        return true, val, nil
    elseif t == "multi" or t == "table" or t == "checks" or t == "priority" or t == "tags" or t == "dual" then
        if typeof(val) ~= "table" then
            return false, nil, "expected_table"
        end
        return true, cloneValue(self:validate(spec, val)), nil
    end
    return true, self:validate(spec, val), nil
end

function registry:transaction(fn: (tx: any) -> ()): (boolean, string?)
    if typeof(fn) ~= "function" then
        return false, "invalid_transaction_fn"
    end
    if self._dispatching then
        if #self._reentrantQueue >= 64 then
            return false, "transaction_reentrant_limit"
        end
        table.insert(self._reentrantQueue, fn)
        return true, nil
    end

    local staged: { { flag: string, value: any } } = {}
    local stagedMap: { [string]: any } = {}
    local txObj = {
        Set = function(_, flag: string, val: any)
            local spec = self._controls[flag]
            if not spec then
                error("unknown_flag:" .. tostring(flag))
            end
            local ok, norm, err = self:validateStrict(spec, val)
            if not ok then
                error("validation_failed:" .. tostring(err))
            end
            if stagedMap[flag] == nil then
                table.insert(staged, { flag = flag, value = norm })
            else
                for _, item in ipairs(staged) do
                    if item.flag == flag then
                        item.value = norm
                        break
                    end
                end
            end
            stagedMap[flag] = norm
        end,
        Reset = function(selfTx, flag: string)
            local spec = self._controls[flag]
            if not spec then
                error("unknown_flag:" .. tostring(flag))
            end
            selfTx:Set(flag, spec.default)
        end,
    }

    local co = coroutine.create(function()
        fn(txObj)
    end)
    local okRun, errRun = coroutine.resume(co)
    if not okRun then
        return false, tostring(errRun)
    end
    if coroutine.status(co) == "suspended" then
        return false, "transaction_yield"
    end

    -- Commit all values first so every observer sees the full state
    local changedList: { { flag: string, old: any, new: any } } = {}
    local changedSet: { [string]: boolean } = {}
    for _, item in ipairs(staged) do
        local old = self._values[item.flag]
        if not valuesEqual(old, item.value) then
            self._values[item.flag] = cloneValue(item.value)
            table.insert(changedList, { flag = item.flag, old = old, new = item.value })
            changedSet[item.flag] = true
        end
    end

    self._dispatching = true
    local meta: SetMeta = { source = "transaction" }
    for _, ch in ipairs(changedList) do
        if self._signals[ch.flag] then
            self._signals[ch.flag]:Fire(ch.new, ch.old, meta)
        end
        local spec=self._controls[ch.flag]
        if spec and spec.apiOwner then spec.apiOwner.changed(ch.new,ch.old,meta) end
        self._globalSignal:Fire(ch.flag, ch.new, ch.old, meta)
    end

    self:_notify(changedSet)
    self._dispatching = false

    if not self._draining then
        self._draining = true
        for _ = 1, 64 do
            local nextFn = table.remove(self._reentrantQueue, 1)
            if not nextFn then break end
            self:transaction(nextFn)
        end
        self._draining = false
        if #self._reentrantQueue > 0 then
            table.clear(self._reentrantQueue)
            return false, "transaction_reentrant_limit"
        end
    end
    return true, nil
end

function registry:subscribe(flags: { string }, fn: (values: { [string]: any }, changed: { string }) -> ()): () -> ()
    if typeof(flags) ~= "table" or #flags == 0 or typeof(fn) ~= "function" then
        error("invalid_subscription")
    end
    for _, f in ipairs(flags) do
        if self._activeFlags[f] then
            error("subscription_cycle:" .. tostring(f))
        end
    end
    local sub = { flags = table.clone(flags), fn = fn, _destroyed = false }
    table.insert(self._subscribers, sub)
    return function()
        sub._destroyed = true
        local idx = table.find(self._subscribers, sub)
        if idx then table.remove(self._subscribers, idx) end
    end
end

function registry:computed(deps: { string }, computeFn: (values: { [string]: any }) -> any)
    if typeof(deps) ~= "table" or typeof(computeFn) ~= "function" then
        error("invalid_computed")
    end
    for _, d in ipairs(deps) do
        if self._activeFlags[d] then
            error("computed_cycle:" .. tostring(d))
        end
    end
    local sig = signal.new()
    local comp = {
        _deps = table.clone(deps),
        _fn = computeFn,
        _sig = sig,
        _destroyed = false,
        _value = nil :: any,
    }
    -- Bind to registry instance
    comp._recompute = function(selfComp: any)
        if selfComp._destroyed then return end
        local vals: { [string]: any } = {}
        for _, d in ipairs(selfComp._deps) do
            vals[d] = self:get(d)
        end
        local ok, res = pcall(selfComp._fn, vals)
        if ok and not valuesEqual(selfComp._value, res) then
            local old = selfComp._value
            selfComp._value = res
            selfComp._sig:Fire(res, old)
        end
    end
    comp:_recompute()
    table.insert(self._computeds, comp)
    return {
        Get = function() return comp._value end,
        OnChanged = function(_, cb) return comp._sig:Connect(cb) end,
        Destroy = function()
            comp._destroyed = true
            comp._sig:Destroy()
            local idx = table.find(self._computeds, comp)
            if idx then table.remove(self._computeds, idx) end
        end,
    }
end

function registry:destroy()
    for _, comp in ipairs(self._computeds) do comp._sig:Destroy() end
    table.clear(self._computeds)
    table.clear(self._subscribers)
    table.clear(self._reentrantQueue)
    for _, sig in pairs(self._signals) do
        sig:Destroy()
    end
    self._globalSignal:Destroy()
    table.clear(self._controls)
    table.clear(self._values)
    table.clear(self._pendingValues)
    table.clear(self._signals)
end

return registry
