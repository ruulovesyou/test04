local life = fixtureRequire("src/utility/lifecycle")
local signal = fixtureRequire("src/utility/signal")
local runtime = fixtureRequire("src/utility/runtime")
local security = fixtureRequire("src/utility/security")
local advance, pending = controlledTime()
local scope = life.new()
local stop = {}
for i=1,2000 do stop[i] = scope:delay(10, error) end
local started = os.clock()
for i=1,2000 do stop[i]() end
print("cancel 2000 ms, tracked timers", (os.clock()-started)*1000, scope:counts().timers)
assert(scope:counts().timers == 0 and #scope._items == 0 and pending() == 0)
local order = ""
scope:add(function() order ..= "A" end)
local abort = scope:delay(1,error)
scope:add(function() order ..= "B" end)
abort()
scope:delay(0.1,function() task.wait(1); order ..= "late" end)
scope:spawn(function() task.wait(0.1) end)
advance(0.2)
assert(scope:counts().timers == 1, "yielded work must still be owned")
local inst, disposed = Instance.new("Frame"), 0
inst.Destroying:Connect(function() disposed += 1 end)
scope:add(inst)
scope:add(inst)
scope:add(makeSignal():Connect(function() end))
assert(scope:counts().instances == 1 and scope:counts().connections == 1)
scope:clean()
advance(2)
assert(disposed == 1 and order == "BA" and pending() == 0)
local sig, called = signal.new(), 0
local second
local first = sig:Connect(function() second:Disconnect(); called += 1 end)
second = sig:Connect(function() called += 10 end)
local reason
task.spawn(function() local _, why = sig:Wait(); reason = why end)
sig:Fire()
assert(called==1 and not second.Connected)
task.spawn(function() local _, why = sig:Wait(); reason = why end)
sig:Destroy()
assert(reason=="destroyed" and not first.Connected and not sig:Connect(error).Connected)
local root, guard = Instance.new("Frame"), life.new()
local image = Instance.new("ImageLabel")
image.Parent = root
security.attachAssetGuard(root,{zeroAsset=true},guard)
assert(guard:counts().connections > 0)
image:Destroy()
assert(guard:counts().connections == 0 and #guard._items == 0)
guard:clean()
local payload = setmetatable({}, {__mode="v"})
local push, ctrl = runtime.frameThrottle(function() end)
local function pass()
    local item = {}
    payload[1] = item
    push(1, item)
    push(2)
    ctrl.flush()
    local more = {}
    payload[2] = more
    push(more)
    ctrl.cancel()
end
pass()
collectgarbage("collect")
assert(next(payload)==nil)
local win = SubUI:CreateWindow({Name="cleanup"})
local stack = win._notification
local baseline = stack._scope:counts()
for i=1,100 do
    win:Notify({Title="Drop", Animation=false}):Dismiss()
end
assert(stack._scope:counts().children == baseline.children and stack._scope:counts().timers == baseline.timers)
local notes = {}
for i=1,68 do notes[i] = win:Notify({Title=tostring(i), Persistent=true}) end
local reasonFull
local rejected = win:Notify({Title="extra", OnDismiss=function(r) reasonFull=r end})
assert(not rejected:IsActive() and reasonFull=="queue_full")
notes[1]:Dismiss()
notes[68]:Dismiss()
win:Notify({Title="new"})
advance(0.25)
assert(#stack._records == 4 and stack._records[4].props.Title == "5" and #stack._queue == 63)
win:RegisterCommand({Title="release",Callback=function() end})
local group = win:CreateTab("Home"):CreateSection("Group")
group.Destroy = function() error("test group") end
local ok, issues = win:Destroy()
assert(ok == false and #issues > 0 and win._state == "disposed" and #win._commands == 0)
assert(win._gui.Parent == nil and win:GetResourceCounts().connections == 0)
local bad = {Destroy=function() error("test window") end}
table.insert(SubUI._windows,bad)
local clean, failures = SubUI:Destroy()
assert(not clean and #failures==1 and table.find(SubUI._windows,bad))
bad.Destroy = function() end
assert(SubUI:Destroy() and #SubUI._windows == 0)
print("PASS resource lifetime, dispatch, teardown and retry")
