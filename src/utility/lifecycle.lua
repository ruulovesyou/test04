--!strict
-- src/utility/lifecycle.lua
-- Unified deterministic resource lifecycle scope (connections, callbacks, timers, instances)

local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local lifecycle = {}
lifecycle.__index = lifecycle

export type Scope = {
    add: (self: Scope, resource: any) -> any,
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
            if resource.Parent ~= nil then
                resource:Destroy()
            end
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

function lifecycle.new(securityCtx: any?): Scope
    local self = setmetatable({
        _items = {} :: { any },
        _destroyed = false,
        _boundConn = nil :: any,
        _securityCtx = securityCtx,
    }, lifecycle)
    return (self :: any) :: Scope
end

function lifecycle:setSecurityContext(ctx: any)
    self._securityCtx = ctx
end

function lifecycle:isDestroyed(): boolean
    return self._destroyed == true
end

function lifecycle:add(resource: any): any
    if resource == nil then
        return nil
    end
    if self._destroyed then
        disposeResource(resource)
        return resource
    end
    table.insert(self._items, resource)
    return resource
end

function lifecycle:connect(signal: any, fn: (...any) -> ()): any
    if not signal or typeof(signal.Connect) ~= "function" then
        return nil
    end
    local conn = signal:Connect(fn)
    return self:add(conn)
end

function lifecycle:delay(seconds: number, fn: () -> ()): () -> ()
    if self._destroyed then
        return function() end
    end
    local cancelled = false
    local handle: any = nil
    local cancel: () -> ()
    local function removeItem()
        local idx = table.find(self._items, cancel)
        if idx then
            local n = #self._items
            if idx ~= n then
                self._items[idx] = self._items[n]
            end
            self._items[n] = nil
        end
    end
    cancel = function()
        if cancelled then return end
        cancelled = true
        removeItem()
        if handle ~= nil and task and typeof((task :: any).cancel) == "function" then
            pcall((task :: any).cancel, handle)
        end
    end
    self:add(cancel)
    local boundFn = security.bindCallback(fn, self._securityCtx)
    handle = task.delay(seconds, function()
        if cancelled or self._destroyed then
            return
        end
        cancelled = true
        removeItem()
        boundFn()
    end)
    return cancel
end

function lifecycle:spawn(fn: () -> ()): () -> ()
    if self._destroyed then
        return function() end
    end
    local cancelled = false
    local handle: any = nil
    local cancel: () -> ()
    local function removeItem()
        local idx = table.find(self._items, cancel)
        if idx then
            local n = #self._items
            if idx ~= n then
                self._items[idx] = self._items[n]
            end
            self._items[n] = nil
        end
    end
    cancel = function()
        if cancelled then return end
        cancelled = true
        removeItem()
        if handle ~= nil and task and typeof((task :: any).cancel) == "function" then
            pcall((task :: any).cancel, handle)
        end
    end
    self:add(cancel)
    local boundFn = security.bindCallback(fn, self._securityCtx)
    handle = task.spawn(function()
        if cancelled or self._destroyed then
            return
        end
        boundFn()
        if not cancelled then
            cancelled = true
            removeItem()
        end
    end)
    return cancel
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
    if self._boundConn then
        local bc = self._boundConn
        self._boundConn = nil
        disposeResource(bc)
    end
    for i = #self._items, 1, -1 do
        local item = self._items[i]
        self._items[i] = nil
        disposeResource(item)
    end
end

return lifecycle
