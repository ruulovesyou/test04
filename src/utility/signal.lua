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

function signal:Connect(fn: (...any) -> ()): Connection
    local listeners = self._listeners
    local connection: Connection
    connection = {
        Connected = true,
        Disconnect = function(conn)
            if not conn.Connected then return end
            conn.Connected = false
            for i, registered in ipairs(listeners) do
                if registered == fn then
                    table.remove(listeners, i)
                    break
                end
            end
        end,
    }
    table.insert(listeners, fn)
    return connection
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
    for _, fn in ipairs(copy) do
        local ok, err = pcall(fn, ...)
        if not ok then
            if not security.isSecureMode(nil, nil) then
                warn("[Signal Error]: " .. tostring(err))
            end
        end
    end
end

function signal:Wait(): ...any
    local thread = coroutine.running()
    self:Once(function(...)
        task.spawn(thread, ...)
    end)
    return coroutine.yield()
end

function signal:Destroy()
    self._active = false
    table.clear(self._listeners)
end

return signal
