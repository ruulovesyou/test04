--!strict
-- src/utility/signal.lua
-- Pure Lua signal implementation

local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local signal = {}
signal.__index = signal

export type Connection = {
    Disconnect: (self: Connection) -> (),
    Connected: boolean,
}

export type Signal = {
    Connect: (self: Signal, fn: (...any) -> ()) -> Connection,
    Once: (self: Signal, fn: (...any) -> ()) -> Connection,
    HasListeners: (self: Signal) -> boolean,
    Fire: (self: Signal, ...any) -> (),
    Wait: (self: Signal) -> ...any,
    Destroy: (self: Signal) -> (),
}

function signal.new(): Signal
    local self = setmetatable({
        _listeners = {},
        _active = true,
    }, signal)
    return (self :: any) :: Signal
end

local function disconnect(conn: any)
    if not conn.Connected then return end
    local list = conn.list
    conn.Connected, conn.callback, conn.list, conn.waiter = false, nil, nil, nil
    local index = table.find(list, conn)
    if index then table.remove(list, index) end
end

function signal:Connect(fn: (...any) -> ()): Connection
    if not self._active then return { Connected = false, Disconnect = disconnect } end
    local conn = { Connected = true, Disconnect = disconnect, callback = fn, list = self._listeners }
    table.insert(self._listeners, conn)
    return conn
end

function signal:Once(fn: (...any) -> ()): Connection
    local conn: Connection
    conn = self:Connect(function(...)
        conn:Disconnect()
        fn(...)
    end)
    return conn
end

function signal:HasListeners(): boolean
    return self._active and #self._listeners > 0
end

function signal:Fire(...: any)
    if not self:HasListeners() then return end
    local copy = table.clone(self._listeners)
    for _, conn in ipairs(copy) do
        if not conn.Connected then continue end
        local ok, err = pcall(conn.callback, ...)
        if not ok then
            if not security.isSecureMode(nil, nil) then
                warn("[Signal Error]: " .. tostring(err))
            end
        end
    end
end

function signal:Wait(): ...any
    if not self._active then return nil, "destroyed" end
    local thread = coroutine.running()
    local conn: any = self:Once(function(...)
        task.spawn(thread, ...)
    end)
    conn.waiter = thread
    return coroutine.yield()
end

function signal:Destroy()
    self._active = false
    while #self._listeners > 0 do
        local conn = table.remove(self._listeners)
        local thread = conn.waiter
        conn.Connected, conn.callback, conn.list, conn.waiter = false, nil, nil, nil
        if thread and coroutine.status(thread) == "suspended" then task.spawn(thread, nil, "destroyed") end
    end
end

return signal
