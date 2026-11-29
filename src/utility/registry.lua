--!strict
-- src/utility/registry.lua
-- Central state flag store, validation, snapshots, and observation

local signal = if script and script.Parent then require(script.Parent.signal) else require("./signal")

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
}

export type Registry = {
    register: (self: Registry, spec: ControlSpec) -> (),
    unregister: (self: Registry, flag: string) -> (),
    get: (self: Registry, flag: string) -> any,
    set: (self: Registry, flag: string, value: any, silent: boolean?) -> any,
    reset: (self: Registry, flag: string) -> any,
    on: (self: Registry, flag: string, callback: (value: any, oldValue: any) -> ()) -> any,
    snapshot: (self: Registry) -> { [string]: any },
    restore: (self: Registry, data: { [string]: any }) -> (),
    destroy: (self: Registry) -> (),
}

function registry.new(): Registry
    local self = setmetatable({
        _controls = {} :: { [string]: ControlSpec },
        _values = {} :: { [string]: any },
        _signals = {} :: { [string]: any },
        _globalSignal = signal.new(),
    }, registry)
    return (self :: any) :: Registry
end

local function clamp(v: number, min: number, max: number): number
    return math.max(min, math.min(max, v))
end

function registry:validate(spec: ControlSpec, val: any): any
    local t = spec.type
    if t == "toggle" or t == "check" then
        return if typeof(val) == "boolean" then val else spec.default
    elseif t == "range" or t == "number" or t == "stepper" then
        local num = tonumber(val)
        if not num then return spec.default end
        local min = spec.min or 0
        local max = spec.max or 100000
        local step = spec.step or 1
        local stepped = min + math.round((num - min) / step) * step
        return clamp(stepped, min, max)
    elseif t == "dual" then
        if typeof(val) ~= "table" or #val ~= 2 then return spec.default end
        local min = spec.min or 0
        local max = spec.max or 100
        local a = clamp(tonumber(val[1]) or min, min, max)
        local b = clamp(tonumber(val[2]) or max, min, max)
        if a > b then a, b = b, a end
        return { a, b }
    elseif t == "select" or t == "segment" then
        local opts = spec.options or {}
        if table.find(opts, val) then return val end
        return opts[1] or spec.default
    elseif t == "multi" then
        if typeof(val) ~= "table" then return {} end
        local opts = spec.options or {}
        local res = {}
        for _, opt in ipairs(val) do
            if table.find(opts, opt) and not table.find(res, opt) then
                table.insert(res, opt)
            end
        end
        return res
    elseif t == "color" then
        if typeof(val) == "Color3" or (typeof(val) == "table" and val.R) then return val end
        return spec.default
    elseif t == "key" then
        if typeof(val) == "table" and val.key and val.mode then
            return { key = tostring(val.key), mode = tostring(val.mode) }
        end
        return spec.default
    elseif t == "text" then
        return tostring(val or "")
    end
    return val
end

function registry:register(spec: ControlSpec)
    local flag = spec.flag
    self._controls[flag] = spec
    if self._values[flag] == nil then
        self._values[flag] = self:validate(spec, spec.default)
    end
    if not self._signals[flag] then
        self._signals[flag] = signal.new()
    end
end

function registry:unregister(flag: string)
    self._controls[flag] = nil
    self._values[flag] = nil
    if self._signals[flag] then
        self._signals[flag]:Destroy()
        self._signals[flag] = nil
    end
end

function registry:get(flag: string): any
    return self._values[flag]
end

function registry:set(flag: string, value: any, silent: boolean?): any
    local spec = self._controls[flag]
    if not spec then return nil end

    local validated = self:validate(spec, value)
    local old = self._values[flag]
    self._values[flag] = validated

    if not silent and old ~= validated then
        if self._signals[flag] then
            self._signals[flag]:Fire(validated, old)
        end
        self._globalSignal:Fire(flag, validated, old)
    end
    return validated
end

function registry:reset(flag: string): any
    local spec = self._controls[flag]
    if spec then
        return self:set(flag, spec.default)
    end
    return nil
end

function registry:on(flag: string, callback: (value: any, oldValue: any) -> ()): any
    if flag == "*" then
        return self._globalSignal:Connect(callback)
    end
    if not self._signals[flag] then
        self._signals[flag] = signal.new()
    end
    return self._signals[flag]:Connect(callback)
end

function registry:snapshot(): { [string]: any }
    local snap = {}
    for k, v in pairs(self._values) do
        if typeof(v) == "table" then
            snap[k] = table.clone(v)
        else
            snap[k] = v
        end
    end
    return snap
end

function registry:restore(data: { [string]: any })
    for k, v in pairs(data) do
        if self._controls[k] then
            self:set(k, v)
        end
    end
end

function registry:destroy()
    for _, sig in pairs(self._signals) do
        sig:Destroy()
    end
    self._globalSignal:Destroy()
    table.clear(self._controls)
    table.clear(self._values)
    table.clear(self._signals)
end

return registry
