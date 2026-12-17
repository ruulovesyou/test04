--!strict
-- src/utility/lifecycle.lua
-- Unified deterministic resource lifecycle scope (connections, callbacks, timers, instances)

local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local lifecycle = {}
lifecycle.__index = lifecycle

export type Scope = {
    add: (self: Scope, resource: any) -> any,
    forget: (self: Scope, resource: any) -> (),
    connect: (self: Scope, signal: any, fn: (...any) -> ()) -> any,
    delay: (self: Scope, seconds: number, fn: () -> ()) -> () -> (),
    spawn: (self: Scope, fn: () -> ()) -> () -> (),
    setSecurityContext: (self: Scope, ctx: any) -> (),
    bindToInstance: (self: Scope, inst: Instance) -> (),
    isDestroyed: (self: Scope) -> boolean,
    clean: (self: Scope) -> (),
}

local function disposeResource(resource: any)
    if resource == nil then
        return
    end
    local t = typeof(resource)
    if t == "function" then
        pcall(resource)
    elseif t == "thread" then
        if task and typeof((task :: any).cancel) == "function" then
            pcall((task :: any).cancel, resource)
        end
    elseif t == "RBXScriptConnection" then
        pcall(function()
            if resource.Connected then
                resource:Disconnect()
            end
        end)
    elseif t == "Instance" then
        pcall(function()
            resource:Destroy()
        end)
    elseif t == "table" then
        if typeof(resource.Disconnect) == "function" then
            pcall(function() resource:Disconnect() end)
        elseif typeof(resource.Destroy) == "function" then
            pcall(function() resource:Destroy() end)
        elseif typeof(resource.destroy) == "function" then
            pcall(function() resource:destroy() end)
        elseif typeof(resource.clean) == "function" then
            pcall(function() resource:clean() end)
        end
    end
end

function lifecycle.new(securityCtx: any?, name: string?): Scope
    local self = setmetatable({
        _items = {} :: { any },
        _children = nil :: { any }?,
        _parent = nil :: any,
        _name = name,
        _tracked = {} :: { [any]: { kind: string, index: number } },
        _holes = 0,
        _destroyed = false,
        _boundConn = nil :: any,
        _securityCtx = securityCtx,
    }, lifecycle)
    return (self :: any) :: Scope
end

function lifecycle:child(name: string?): Scope
    local childScope = lifecycle.new(self._securityCtx, name)
    if self._destroyed then
        childScope:clean()
        return childScope
    end
    local cs: any = childScope
    cs._parent = self
    if not self._children then
        self._children = {}
    end
    table.insert(self._children :: { any }, childScope)
    return childScope
end

function lifecycle:track(kind: string, resource: any): any
    if resource == nil then
        return nil
    end
    if self._destroyed then
        disposeResource(resource)
        return resource
    end
    if not self._tracked[resource] then
        table.insert(self._items, resource)
        self._tracked[resource] = { kind = kind, index = #self._items }
    end
    return resource
end

-- Preserve reverse disposal order. Compact only when empty slots dominate.
function lifecycle:forget(resource: any)
    local entry = self._tracked[resource]
    if not entry or self._destroyed then return end
    self._tracked[resource] = nil
    local items = self._items
    items[entry.index] = false
    self._holes += 1
    while #items > 0 and items[#items] == false do
        items[#items] = nil
        self._holes -= 1
    end
    if self._holes > 16 and self._holes * 2 >= #items then
        local n = 0
        for _, item in ipairs(items) do
            if item ~= false then
                n += 1
                items[n] = item
                self._tracked[item].index = n
            end
        end
        for i = #items, n+1, -1 do items[i] = nil end
        self._holes = 0
    end
end

function lifecycle:counts(): { connections: number, instances: number, timers: number, tweens: number, children: number }
    local c = { connections = 0, instances = 0, timers = 0, tweens = 0, children = 0 }
    if self._destroyed then
        return c
    end
    if self._tracked then
        for resource, entry in pairs(self._tracked) do
            local kind = entry.kind
            if kind == "connection" then
                if resource.Connected ~= false then c.connections += 1 end
            elseif kind == "instance" then c.instances += 1
            elseif kind == "timer" then c.timers += 1
            elseif kind == "tween" then c.tweens += 1
            end
        end
    end
    if self._boundConn and self._boundConn.Connected ~= false then c.connections += 1 end
    if self._children then
        for _, childScope in ipairs(self._children :: { any }) do
            if not childScope._destroyed then
                c.children += 1
                local cc = childScope:counts()
                c.connections += cc.connections
                c.instances += cc.instances
                c.timers += cc.timers
                c.tweens += cc.tweens
                c.children += cc.children
            end
        end
    end
    return c
end

function lifecycle:setSecurityContext(ctx: any)
    self._securityCtx = ctx
end

function lifecycle:isDestroyed(): boolean
    return self._destroyed == true
end

function lifecycle:add(resource: any): any
    local t = typeof(resource)
    local kind = if t == "Instance" then "instance"
        elseif t == "thread" then "timer"
        elseif t == "RBXScriptConnection" or (t == "table" and typeof(resource.Disconnect) == "function") then "connection"
        else "cleanup"
    return self:track(kind, resource)
end

function lifecycle:connect(signal: any, fn: (...any) -> ()): any
    if not signal or typeof(signal.Connect) ~= "function" then
        return nil
    end
    local conn = signal:Connect(fn)
    return self:track("connection", conn)
end

local function schedule(scope: any, seconds: number?, fn: () -> ()): () -> ()
    if scope._destroyed then return function() end end
    local bound = security.bindCallback(fn, scope._securityCtx)
    local handle: any
    local cancel
    local function release()
        scope:forget(cancel)
        bound, handle, scope = nil, nil, nil
    end
    cancel = function()
        if not scope then return end
        local thread = handle
        release()
        if thread and thread ~= coroutine.running() and task.cancel then pcall(task.cancel, thread) end
    end
    scope:track("timer", cancel)
    local function run()
        if not scope or scope._destroyed then return end
        local ok, err = pcall(bound)
        if scope then release() end
        if not ok then error(err, 0) end
    end
    local ok, result
    if seconds == nil then ok, result = pcall(task.spawn, run)
    else ok, result = pcall(task.delay, seconds, run) end
    if not ok then cancel(); error(result, 0) end
    if scope then handle = result end
    return cancel
end

function lifecycle:delay(seconds: number, fn: () -> ()): () -> ()
    return schedule(self, seconds, fn)
end

function lifecycle:spawn(fn: () -> ()): () -> ()
    return schedule(self, nil, fn)
end

function lifecycle:bindToInstance(inst: Instance)
    if self._destroyed or not inst then
        return
    end
    if self._boundConn then
        disposeResource(self._boundConn)
        self._boundConn = nil
    end
    if typeof((inst :: any).Destroying) ~= "nil" then
        self._boundConn = inst.Destroying:Connect(function()
            self:clean()
        end)
    end
end

function lifecycle:clean()
    if self._destroyed then
        return
    end
    self._destroyed = true
    if self._parent and not self._parent._destroyed then
        local siblings = self._parent._children
        local idx = if siblings then table.find(siblings, self) else nil
        if idx then
            table.remove(siblings, idx)
        end
    end
    self._parent = nil
    if self._boundConn then
        local bc = self._boundConn
        self._boundConn = nil
        disposeResource(bc)
    end
    self._securityCtx = nil
    local chList = self._children
    if chList then
        for i = #chList, 1, -1 do
            local ch = chList[i]
            chList[i] = nil
            if ch and typeof(ch.clean) == "function" then
                ch:clean()
            end
        end
    end
    for i = #self._items, 1, -1 do
        local item = self._items[i]
        self._items[i] = nil
        disposeResource(item)
    end
    if self._tracked then
        table.clear(self._tracked)
    end
end

lifecycle.destroy = lifecycle.clean

return lifecycle
