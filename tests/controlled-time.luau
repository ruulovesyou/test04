-- Opt in after the fast mock is initialized. Models ordering, cancellation and
-- numeric interpolation only. Native geometry, timing and easing need a client.
local function controlledTime()
    local clock, pending, tweens = 0, {}, {}
    local function enqueue(seconds, fn, ...)
        local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
        table.insert(pending, {at = clock + seconds, thread = thread, args = table.pack(...)})
        return thread
    end
    local function resume(thread, ...)
        local ok, err = coroutine.resume(thread, ...)
        if not ok then error(err, 0) end
        return thread
    end
    function task.spawn(fn, ...)
        return resume(if type(fn) == "thread" then fn else coroutine.create(fn), ...)
    end
    function task.defer(fn, ...) return enqueue(0, fn, ...) end
    function task.delay(seconds, fn, ...) return enqueue(seconds, fn, ...) end
    function task.wait(seconds)
        local dt = seconds or 1/60
        enqueue(dt, coroutine.running(), dt)
        return coroutine.yield()
    end
    function task.cancel(thread)
        for i = #pending, 1, -1 do
            if pending[i].thread == thread then table.remove(pending, i) end
        end
        if type(thread) == "thread" and coroutine.status(thread) == "suspended" then coroutine.close(thread) end
    end
    local function sample()
        for tween, tick in pairs(table.clone(tweens)) do
            if tweens[tween] then tick() end
        end
    end
    function services.TweenService:Create(obj, info, goal)
        local tween = {Completed = makeSignal()}
        local function finish(state)
            if not tweens[tween] then return end
            tweens[tween] = nil
            tween.PlaybackState = state
            tween.Completed:Fire(state)
        end
        function tween:Play()
            local start, initial = clock + (info.DelayTime or 0), {}
            for key in pairs(goal) do initial[key] = obj[key] end
            self.PlaybackState = Enum.PlaybackState.Playing
            tweens[self] = function()
                if clock < start then return end
                local t = if info.Time <= 0 then 1 else math.min(1, (clock-start)/info.Time)
                for key, value in pairs(goal) do
                    if t >= 1 then obj[key] = value
                    elseif type(initial[key]) == "number" and type(value) == "number" then
                        obj[key] = initial[key] + (value-initial[key])*t
                    end
                end
                if t >= 1 then finish(Enum.PlaybackState.Completed) end
            end
        end
        function tween:Cancel() finish(Enum.PlaybackState.Cancelled) end
        return tween
    end
    local function advance(dt)
        local stop = clock + dt
        for _ = 1, 10000 do
            local idx, first
            for i, item in ipairs(pending) do
                if item.at <= stop and (not first or item.at < first.at) then idx, first = i, item end
            end
            if not first then
                clock = stop
                sample()
                return
            end
            table.remove(pending, idx)
            clock = first.at
            sample()
            if coroutine.status(first.thread) == "suspended" then
                resume(first.thread, table.unpack(first.args, 1, first.args.n))
            end
        end
        error("scheduler did not settle")
    end
    return advance, function() return #pending, next(tweens) ~= nil end
end
