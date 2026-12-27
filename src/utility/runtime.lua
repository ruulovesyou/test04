--!strict
-- src/utility/runtime.lua
-- Safe service wrappers, animation presets, 60fps frame throttling, RichText escaping, and GUI parent resolution

local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local trust = if script and script.Parent then require(script.Parent.trustEngine) else require("./trustEngine")
local runtime = {}
runtime.MIN_SCALE = 0.5
runtime.MAX_SCALE = 1.5
runtime.AUTO_SCALE_REF = if Vector2 ~= nil then Vector2.new(1920, 1044) else { X = 1920, Y = 1044 } :: any -- 1920x1080 minus standard 36px Roblox topbar inset
runtime.MIN_AUTO_SCALE = 0.85
runtime.MAX_AUTO_SCALE = 1.30
runtime.AUTO_SCALE_EXP = 0.45
runtime.AUTO_SCALE_ASPECT_CAP = 1920 / 1044
runtime.Security = security

function runtime.cloneRef<T>(inst: T): T
    return security.cloneRef(inst)
end

local function safeGetService(serviceName: string): any
    return security.getService(serviceName)
end

runtime.Players = safeGetService("Players") :: Players
runtime.TweenService = safeGetService("TweenService") :: TweenService
runtime.UserInputService = safeGetService("UserInputService") :: UserInputService
runtime.RunService = safeGetService("RunService") :: RunService
runtime.HttpService = safeGetService("HttpService") :: HttpService
runtime.TextService = safeGetService("TextService") :: TextService
runtime.GuiService = safeGetService("GuiService") :: GuiService
runtime.Workspace = safeGetService("Workspace") :: Workspace
runtime.CoreGui = safeGetService("CoreGui") :: CoreGui

function runtime.setZeroAsset(enabled: boolean?)
    security.setZeroAsset(enabled)
end

function runtime.isSecureMode(_explicitFlag: (boolean | string)?, _contextInst: Instance?): boolean
    return true
end

function runtime.isZeroAsset(explicitFlag: boolean?, contextInst: Instance?): boolean
    return security.isZeroAsset(explicitFlag, contextInst)
end

function runtime.withMode<T>(_secure: boolean, zeroAsset: boolean, fn: () -> T): T
    local ctx = security.resolveContext({
        AllowRobloxAssets = not zeroAsset,
    }, nil)
    return security.withContext(ctx, fn)
end

function runtime.randomName(length: number?): string
    return security.randomName(length)
end

function runtime.protectGui(gui: Instance)
    security.protectGui(gui)
end

function runtime.getSecurityDiagnostics(ctx: any?): { [string]: any }
    return security.getDiagnostics(ctx)
end

-- Routine internal warnings are suppressed under SecureMode (Balanced/Strict) to avoid LogService fingerprinting,
-- while critical initialization/fail-closed errors remain intact.
function runtime.warn(msg: string, contextInst: Instance?)
    if security.isSecureMode(nil, contextInst) then
        local category = msg:match("^%[SubUI ([%a ]+) Error%]") or msg:match("^([%a]+) callback failed$")
        trust.recordViolation("runtime", "warning", category or "internal")
        return
    end
    warn(msg)
end

function runtime.log(msg: string, contextInst: Instance?)
    if security.isSecureMode(nil, contextInst) then
        return
    end
    print(msg)
end

-- Weak keys prevent destroyed Instances from leaking if a tween is aborted without Completed firing.
local activeTweens: { [Instance]: { [string]: Tween } } = setmetatable({}, { __mode = "k" }) :: any

local tweenGoals = setmetatable({}, { __mode = "k" })

function runtime.isTweenActive(inst: Instance, tw: Tween): boolean
    local current = activeTweens[inst]
    if current then
        for _, active in pairs(current) do
            if active == tw then return true end
        end
    end
    return false
end

function runtime.hasActiveTweens(inst: Instance?, property: string?): boolean
    local active = if inst then activeTweens[inst] else nil
    return active ~= nil and (property == nil or active[property] ~= nil)
end

function runtime.hasAnyActiveTweens(): boolean
    return next(activeTweens) ~= nil
end

function runtime.cancelTweens(inst: Instance, props: { [string]: any }?)
    if not inst then return end
    local byProperty = activeTweens[inst]
    if not byProperty then return end

    local cancelSet: { [Tween]: boolean } = {}
    for property, tween in pairs(byProperty) do
        if props == nil or props[property] ~= nil then
            cancelSet[tween] = true
        end
    end

    for tween in pairs(cancelSet) do
        local goals = tweenGoals[tween]
        for property, active in pairs(byProperty) do
            if active == tween then
                byProperty[property] = nil
            end
        end
        tweenGoals[tween] = nil
        pcall(function() tween:Cancel() end)
        -- Cancelling one channel also stops its siblings in TweenService.
        if props and goals then
            for k, v in pairs(goals.props) do
                if props[k] == nil and not byProperty[k] then
                    pcall(function() (inst :: any)[k] = v end)
                end
            end
        end
    end

    if next(byProperty) == nil and activeTweens[inst] == byProperty then
        activeTweens[inst] = nil
    end
end

function runtime.cancelTweensRecursive(root: Instance?)
    if not root then return end
    runtime.cancelTweens(root)
    local ok, descs = pcall(function() return root:GetDescendants() end)
    if ok and typeof(descs) == "table" then
        for _, d in ipairs(descs) do
            if activeTweens[d] then
                runtime.cancelTweens(d)
            end
        end
    end
end

local adaptiveFpsEnabled = true
local smoothedFps = 60
local frameBudget
local frameTimes, frameCursor, stalls = {}, 0, 0
local performanceObservers = {}

function runtime._observePerformance(fn: (boolean) -> ())
    performanceObservers[fn] = true
    return function()
        performanceObservers[fn] = nil
    end
end

local function notifyPerformance(degraded: boolean)
    for fn in pairs(performanceObservers) do
        pcall(fn, degraded)
    end
end
function runtime.frameStats()
    local sorted = table.clone(frameTimes)
    table.sort(sorted)
    return { samples=#sorted, stalls=stalls, p95=sorted[math.ceil(#sorted*0.95)] or 0 }
end
function runtime.allowDecorative()
    return not adaptiveFpsEnabled or not frameBudget or frameBudget.allowDecorative()
end

local sampler: RBXScriptConnection? = nil
local owners = 0
local visibleOwners = 0

local function syncFpsSampler()
    if not adaptiveFpsEnabled or visibleOwners <= 0 then
        if sampler then
            pcall(function() sampler:Disconnect() end)
            sampler = nil
        end
        return
    end
    if sampler then return end
    local rs = runtime.RunService
    local sig = if rs then ((rs :: any).RenderStepped or (rs :: any).Heartbeat) else nil
    if sig and typeof((sig :: any).Connect) == "function" then
        pcall(function()
            sampler = (sig :: any):Connect(function(dt: number)
                if typeof(dt) == "number" and dt > 0 and dt < math.huge then
                    frameCursor = frameCursor % 120 + 1
                    frameTimes[frameCursor] = dt
                    if dt >= 0.25 then stalls += 1 end
                    if not frameBudget then frameBudget = runtime.motionBudget() end
                    frameBudget.sampleFrame(dt)
                end
            end)
        end)
    end
end

function runtime.trackWindow(scope: any, visibleHost: GuiObject?)
    owners += 1
    local isVis = if visibleHost ~= nil then (visibleHost.Visible == true) else true
    if isVis then
        visibleOwners += 1
    end
    syncFpsSampler()

    local visConn: RBXScriptConnection? = nil
    if visibleHost ~= nil then
        pcall(function()
            visConn = visibleHost:GetPropertyChangedSignal("Visible"):Connect(function()
                local nextVis = visibleHost.Visible == true
                if nextVis == isVis then return end
                isVis = nextVis
                visibleOwners += if nextVis then 1 else -1
                if visibleOwners < 0 then visibleOwners = 0 end
                syncFpsSampler()
            end)
        end)
    end

    scope:add(function()
        owners = math.max(0, owners - 1)
        if isVis then
            isVis = false
            visibleOwners = math.max(0, visibleOwners - 1)
        end
        if visConn then
            pcall(function() visConn:Disconnect() end)
            visConn = nil
        end
        if owners == 0 then visibleOwners = 0 end
        syncFpsSampler()
    end)
end

function runtime.focusedBox()
    local uis = runtime.UserInputService
    if uis and uis.GetFocusedTextBox then return uis:GetFocusedTextBox() end
    return nil
end

function runtime.setAdaptiveFPS(enabled: boolean)
    adaptiveFpsEnabled = (enabled == true)
    syncFpsSampler()
end

function runtime.getFPS(): number
    return smoothedFps
end

function runtime.setFPS(fps: number)
    smoothedFps = math.clamp(fps, 20, 1000)
end

function runtime.getAnimationTimeScale(): number
    if not adaptiveFpsEnabled or smoothedFps >= 58 then
        return 1
    end
    local t = math.clamp((smoothedFps - 30) / 30, 0, 1)
    return 0.65 + (0.35 * t)
end

function runtime.adaptDuration(duration: number): number
    if duration <= 0 then
        return 0
    end
    local scale = runtime.getAnimationTimeScale()
    if scale >= 0.999 then
        return duration
    end
    return math.max(0.05, duration * scale)
end

function runtime.adaptTweenInfo(info: TweenInfo): TweenInfo
    local scale = runtime.getAnimationTimeScale()
    if scale >= 0.999 or not info then
        return info
    end
    local baseTime = (info :: any).Time
    if typeof(baseTime) ~= "number" or baseTime <= 0 then
        return info
    end
    local adapted = math.max(0.05, baseTime * scale)
    if typeof(TweenInfo) == "table" and (TweenInfo :: any).new and typeof(Enum) ~= "nil" then
        return TweenInfo.new(adapted, info.EasingStyle, info.EasingDirection, info.RepeatCount, info.Reverses, info.DelayTime)
    end
    return ({ Time = adapted, EasingStyle = (info :: any).EasingStyle, EasingDirection = (info :: any).EasingDirection,
        RepeatCount = info.RepeatCount, Reverses = info.Reverses, DelayTime = info.DelayTime } :: any) :: TweenInfo
end

local function makeTweenInfo(duration: number, styleName: string, dirName: string, repeatCount: number?, reverses: boolean?): TweenInfo
    if typeof(TweenInfo) == "table" and (TweenInfo :: any).new and typeof(Enum) ~= "nil" then
        local resolvedStyle = (Enum.EasingStyle :: any)[styleName]
            or (if styleName == "Expo" then (Enum.EasingStyle :: any).Exponential else nil)
            or Enum.EasingStyle.Quad
        local resolvedDir = (Enum.EasingDirection :: any)[dirName] or Enum.EasingDirection.Out
        return TweenInfo.new(duration, resolvedStyle, resolvedDir, repeatCount or 0, reverses == true)
    end
    return ({ Time = duration, EasingStyle = styleName, EasingDirection = dirName, RepeatCount = repeatCount or 0, Reverses = reverses == true } :: any) :: TweenInfo
end

runtime.makeTweenInfo = makeTweenInfo

-- Motion hooks shared by the existing press, indicator and disclosure renderers.
local observers = {}
local motionByRoot = setmetatable({}, { __mode = "k" })
local defaultMotion = true
local function motionRoot(owner)
    while owner and motionByRoot[owner] == nil do owner = owner.Parent end
    return owner
end
function runtime._motionEnabled(owner)
    local root = motionRoot(owner)
    if root then return motionByRoot[root] end
    return defaultMotion
end
function runtime._observeMotion(fn, owner)
    observers[fn] = owner or false
    return function() observers[fn] = nil end
end
function runtime._setMotion(value, root)
    if root then
        if motionByRoot[root] == value then return end
        motionByRoot[root] = value
    else
        defaultMotion = value
    end
    for fn, owner in pairs(observers) do
        if motionRoot(owner or nil) == root then pcall(fn, value) end
    end
end
function runtime._afterMotion(owner,duration,finish)
    if not runtime._motionEnabled(owner) or duration<=0 then finish() return end
    task.delay(duration,function() if owner.Parent then finish() end end)
end

runtime.Presets = {
    Button = makeTweenInfo(0.16,"Quad","Out"),
    Slider = makeTweenInfo(0.10,"Quad","Out"),
    Glide = makeTweenInfo(0.24, "Quad", "Out"),
    Fast = makeTweenInfo(0.24, "Quad", "Out"),
    Toggle = makeTweenInfo(0.24, "Quad", "Out"),
    Spring = makeTweenInfo(0.24, "Quint", "Out"),
    Smooth = makeTweenInfo(0.24, "Quad", "Out"),
    Component = makeTweenInfo(0.24, "Exponential", "Out"),
    Dropdown = makeTweenInfo(0.24, "Sine", "InOut"),
    Tooltip = makeTweenInfo(0.44, "Exponential", "Out"),
    Modal = makeTweenInfo(0.44, "Sine", "InOut"),
    Hint = makeTweenInfo(0.44, "Sine", "InOut"),
}

function runtime.escapeRichText(text: string): string
    local str = tostring(text or "")
    local escaped = str
        :gsub("&", "&amp;")
        :gsub("<", "&lt;")
        :gsub(">", "&gt;")
        :gsub('"', "&quot;")
        :gsub("'", "&apos;")
    return escaped
end

function runtime.getLocalPlayer(): Player?
    if runtime.Players then
        return runtime.Players.LocalPlayer
    end
    return nil
end

function runtime.tryViewportSize(): Vector2?
    local ok, viewport = pcall(function()
        local ws = runtime.Workspace or safeGetService("Workspace")
        local cam = ws and ws.CurrentCamera
        return if cam then cam.ViewportSize else nil
    end)
    -- Cameras can report a placeholder viewport before the first rendered frame.
    if ok and viewport and viewport.X > 1 and viewport.Y > 1
        and viewport.X < math.huge and viewport.Y < math.huge then
        return viewport
    end
    return nil
end

function runtime.getViewportSize(): Vector2
    return runtime.tryViewportSize() or Vector2.new(1920, 1080)
end

function runtime.getGuiInset(): (Vector2, Vector2)
    local ok, tl, br = pcall(function()
        local gs = safeGetService("GuiService")
        if gs and typeof((gs :: any).GetGuiInset) == "function" then
            return (gs :: any):GetGuiInset()
        end
        return nil, nil
    end)
    if ok and tl then
        return tl, br or Vector2.zero
    end
    return Vector2.zero, Vector2.zero
end

function runtime.getTextSize(text: string, textSize: number, font: any, frameSize: Vector2): Vector2
    local ts = runtime.TextService or safeGetService("TextService")
    if ts and typeof((ts :: any).GetTextSize) == "function" then
        local ok, bounds = pcall(function()
            return ts:GetTextSize(text, textSize, font, frameSize)
        end)
        if ok and bounds then
            return bounds
        end
    end
    local approxW = math.min(frameSize.X, #text * math.max(6, math.round(textSize * 0.55)))
    local lines = math.max(1, math.ceil((#text * math.max(6, textSize * 0.55)) / math.max(1, frameSize.X)))
    return Vector2.new(approxW, lines * math.max(14, textSize + 4))
end

function runtime.getGuiParent(preferredParent: Instance?, secure: (boolean | string)?): Instance
    return security.getGuiParent(preferredParent, secure)
end

-- Zero-probe secure GUI mounting delegated to security.lua
function runtime.mountGui(gui: Instance, preferredParent: Instance?, secureOrCtx: any?): Instance
    local ctx: any = nil
    if typeof(secureOrCtx) == "table" and secureOrCtx._diag ~= nil then
        ctx = secureOrCtx
    elseif secureOrCtx ~= nil then
        ctx = security.resolveContext({ SecureMode = secureOrCtx }, nil)
    else
        ctx = security.getContextFor(gui, nil) or security.resolveContext(nil, nil)
    end
    local container = security.mountGui(gui, ctx, preferredParent)
    return container
end

local function normalizeTweenProps(inst: Instance, props: { [string]: any }): { [string]: any }
    if not inst:IsA("TextLabel") then
        return props
    end
    if props.ImageColor3 == nil and props.ImageTransparency == nil then
        return props
    end
    local mapped: { [string]: any } = {}
    for k, v in pairs(props) do
        if k == "ImageColor3" then
            mapped.TextColor3 = v
        elseif k == "ImageTransparency" then
            mapped.TextTransparency = v
        else
            mapped[k] = v
        end
    end
    return mapped
end

local function atGoal(inst, props)
    for key, value in pairs(props) do
        if inst[key] ~= value then return false end
    end
    return true
end

local _tweensCreated = 0

function runtime.perfStats(): { fps: number, frameStats: any, tweensCreated: number }
    return {
        fps = runtime.getFPS(),
        frameStats = runtime.frameStats(),
        tweensCreated = _tweensCreated,
    }
end

function runtime.tween(
    inst: Instance,
    info: TweenInfo,
    props: { [string]: any },
    animated: boolean?
): Tween?
    if not inst then return nil end
    local targetProps = normalizeTweenProps(inst, props)
    local current = activeTweens[inst]
    if animated ~= false and info and (info.RepeatCount or 0) == 0 and not info.Reverses and (info.DelayTime or 0) == 0 then
        if not current then
            local ok, same = pcall(atGoal, inst, targetProps)
            if ok and same then return nil end
        else
            local matching = nil
            for key, value in pairs(targetProps) do
                local active = current[key]
                local goals = tweenGoals[active]
                if not goals or goals.info ~= info or goals.props[key] ~= value or (matching and matching ~= active) then
                    matching = nil
                    break
                end
                matching = active
            end
            if matching then return matching end
        end
    end
    runtime.cancelTweens(inst, targetProps)
    if animated == false or not runtime.TweenService then
        for k, v in pairs(targetProps) do
            pcall(function() (inst :: any)[k] = v end)
        end
        return nil
    end

    local effectiveInfo = runtime.adaptTweenInfo(info)
    local okCreate, tw = pcall(function()
        return runtime.TweenService:Create(inst, effectiveInfo, targetProps)
    end)
    if not okCreate or not tw then
        for k, v in pairs(targetProps) do
            pcall(function() (inst :: any)[k] = v end)
        end
        return nil
    end

    _tweensCreated += 1
    local byProperty = activeTweens[inst] or {}
    activeTweens[inst] = byProperty
    for property in pairs(targetProps) do
        byProperty[property] = tw
    end
    tweenGoals[tw] = { props = targetProps, info = info }
    tw.Completed:Connect(function()
        tweenGoals[tw] = nil
        local current = activeTweens[inst]
        if not current then return end
        for property in pairs(targetProps) do
            if current[property] == tw then
                current[property] = nil
            end
        end
        if next(current) == nil then
            activeTweens[inst] = nil
        end
    end)
    if not pcall(function() tw:Play() end) then
        runtime.tween(inst, info, targetProps, false)
        return nil
    end
    return tw
end

function runtime.motionBudget(window: any?)
    local degraded = false
    local highCount = 0
    local lowCount = 0
    local avgDt = 1 / 60

    local function sampleFrame(dt: number)
        if typeof(dt) ~= "number" or dt <= 0 or dt ~= dt then
            return
        end
        avgDt = avgDt * 0.8 + math.min(dt, 1) * 0.2
        smoothedFps = math.min(1 / avgDt, 1000)
        if not degraded then
            if smoothedFps < 36 then
                highCount += 1
                if highCount >= 5 then
                    degraded = true
                    highCount = 0
                    lowCount = 0
                    notifyPerformance(true)
                end
            else
                highCount = 0
            end
        else
            if smoothedFps >= 56 then
                lowCount += 1
                if lowCount >= 10 then
                    degraded = false
                    lowCount = 0
                    highCount = 0
                    notifyPerformance(false)
                end
            else
                lowCount = 0
            end
        end
    end

    local function allowDecorative(): boolean
        if window and window._animations == false then
            return false
        end
        return not degraded
    end

    return {
        sampleFrame = sampleFrame,
        allowDecorative = allowDecorative,
        isDegraded = function(): boolean
            return degraded
        end,
    }
end

function runtime.getHostCapability(name: string): any
    local okGenv, genv = pcall(function()
        local g = (getgenv :: any)
        return if typeof(g) == "function" then g() else nil
    end)
    if okGenv and typeof(genv) == "table" and genv[name] ~= nil then
        return genv[name]
    end
    local okFenv, fenv = pcall(function()
        return getfenv()
    end)
    if okFenv and typeof(fenv) == "table" and fenv[name] ~= nil then
        return fenv[name]
    end
    if typeof(_G) == "table" and (_G :: any)[name] ~= nil then
        return (_G :: any)[name]
    end
    return nil
end

function runtime.checkPresentationCapability(kind: string): (boolean, string?)
    if kind == "image" then
        return true, nil
    elseif kind == "clipboard" then
        local fn = runtime.getHostCapability("setclipboard") or runtime.getHostCapability("toclipboard")
        if typeof(fn) == "function" then
            return true, nil
        end
        return false, "clipboard_unavailable"
    elseif kind == "gamepadSink" then
        local cas = safeGetService("ContextActionService")
        if cas and typeof((cas :: any).BindActionAtPriority) == "function" then
            return true, nil
        end
        return false, "context_action_service_unavailable"
    elseif kind == "textBounds" then
        local ts = runtime.TextService or safeGetService("TextService")
        if ts and typeof((ts :: any).GetTextSize) == "function" then
            return true, nil
        end
        return false, "text_service_unavailable"
    end
    return false, "unknown_capability"
end

-- Coalesces high-frequency pointer updates (e.g. 1000Hz mice) to at most once per render frame
function runtime.frameThrottle(
    fn: (...any) -> (),
    opts: { scope: any?, flushOnCancel: boolean? }?
): ((...any) -> (), { flush: () -> (), cancel: () -> () })
    local rs = runtime.RunService
    local stepSignal = if rs then (rs :: any).RenderStepped or (rs :: any).Heartbeat else nil
    if not stepSignal then
        local noopCtrl = { flush = function() end, cancel = function() end }
        return fn, noopCtrl
    end

    local scheduled = false
    local generation = 0
    local latestArgs: { any } = {}
    local argCount = 0
    local activeConn: RBXScriptConnection? = nil

    local function deliver(...: any)
        table.clear(latestArgs)
        argCount = 0
        fn(...)
    end

    local function flush()
        if not scheduled then
            return
        end
        scheduled = false
        if activeConn then
            pcall(function() activeConn:Disconnect() end)
            activeConn = nil
        end
        deliver(table.unpack(latestArgs, 1, argCount))
    end

    local function cancel()
        if not scheduled then
            return
        end
        if opts and opts.flushOnCancel then
            flush()
            return
        end
        scheduled = false
        table.clear(latestArgs)
        argCount = 0
        if activeConn then
            pcall(function() activeConn:Disconnect() end)
            activeConn = nil
        end
    end

    if opts and opts.scope and typeof(opts.scope.add) == "function" then
        opts.scope:add(cancel)
    end

    local throttled = function(...: any)
        if argCount > 0 then table.clear(latestArgs) end
        argCount = select("#", ...)
        for i = 1, argCount do
            latestArgs[i] = select(i, ...)
        end
        if scheduled then
            return
        end
        scheduled = true
        generation += 1
        local ticket = generation
        activeConn = stepSignal:Connect(function()
            if generation == ticket then flush() end
        end)
    end

    return throttled, { flush = flush, cancel = cancel }
end

return runtime
