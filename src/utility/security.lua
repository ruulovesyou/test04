--!strict
-- src/utility/security.lua
-- SecureMode V2: behavioral capability negotiation, compatibility profiles (Strict/Balanced/Standard),
-- zero-probe mount validation, fail-closed gating, 3-layer ZeroAsset enforcement, coroutine-local
-- context inheritance, transactional window replacement, lifecycle-only respawn persistence, and
-- bounded diagnostic telemetry.

local trustEngine = if script and script.Parent then require(script.Parent.trustEngine) else require("./trustEngine")
local integrityEngine = if script and script.Parent then require(script.Parent.integrityEngine) else require("./integrityEngine")
local networkGuardian = if script and script.Parent then require(script.Parent.networkGuardian) else require("./networkGuardian")
local storageGuardian = if script and script.Parent then require(script.Parent.storageGuardian) else require("./storageGuardian")

local security = {}

security.VERSION = "3.0"

local MAX_ATTEMPTS = 16
local MAX_FALLBACKS = 16
local MAX_FAILURES = 16
local MAX_CONFLICTS = 16
local MAX_VIOLATIONS = 32
local MAX_RESPAWN_EVENTS = 16

export type ProfileName = "Strict" | "Balanced" | "Standard"

export type CapabilityEntry = {
    available: boolean,
    validated: boolean,
    error: string?,
}

export type CapabilityReport = {
    cloneref: CapabilityEntry,
    gethui: CapabilityEntry,
    protectGui: CapabilityEntry,
    getcustomasset: CapabilityEntry,
    coreGui: CapabilityEntry,
    robloxGui: CapabilityEntry,
    playerGui: CapabilityEntry,
    getgenv: CapabilityEntry,
    httpGuid: CapabilityEntry,
    taskCancel: CapabilityEntry,
    isStudio: boolean,
}

export type SecurityContext = {
    enabled: boolean,
    profile: ProfileName,
    zeroAsset: boolean,
    failClosed: boolean,
    allowPlayerGui: boolean,
    randomizeNames: boolean,
    isolateAttributes: boolean,
    reexecutionPolicy: "replace" | "allow",
    respawnPersist: boolean,
    slotKey: string,
    mountTier: string,
    mountContainer: Instance?,
    mountProtected: boolean,
    preflightError: string?,
    _diag: any,
    _guardCleanup: (() -> ())?,
}

export type SlotTransaction = {
    slotKey: string,
    token: number,
    policy: "replace" | "allow",
    committed: boolean,
    aborted: boolean,
    ctx: SecurityContext,
}

-- Ring-buffer helper (bounded O(1) memory with monotonic total tracking)
local function pushBounded(list: { any }, maxLen: number, entry: any)
    local n = #list
    if n >= maxLen then
        table.remove(list, 1)
    end
    table.insert(list, entry)
end

local function pushUniqueBounded(list: { string }, maxLen: number, value: string): boolean
    if table.find(list, value) ~= nil then
        return false
    end
    pushBounded(list, maxLen, value)
    return true
end

local function deepClone(v: any, depth: number?): any
    local d = depth or 0
    if d > 8 or typeof(v) ~= "table" then
        return v
    end
    local out: { [any]: any } = {}
    for k, val in pairs(v) do
        out[k] = deepClone(val, d + 1)
    end
    return out
end

-- Safe host environment access (never hardcodes executor names)
local function getHostTables(): (any, any)
    local fenv: any = nil
    local genv: any = nil
    pcall(function()
        fenv = getfenv()
        if typeof(fenv) == "table" and typeof(fenv["getgenv"]) == "function" then
            local ok, res = pcall(fenv["getgenv"])
            if ok and typeof(res) == "table" then
                genv = res
            end
        end
    end)
    return genv, fenv
end

local function resolveHostFn(name: string): any
    local genv, fenv = getHostTables()
    if typeof(genv) == "table" and typeof(genv[name]) == "function" then
        return genv[name]
    end
    if typeof(fenv) == "table" and typeof(fenv[name]) == "function" then
        return fenv[name]
    end
    if typeof(_G) == "table" and typeof((_G :: any)[name]) == "function" then
        return (_G :: any)[name]
    end
    return nil
end

local function readHostRaw(name: string): (any, string?)
    local genv, fenv = getHostTables()
    if typeof(genv) == "table" and genv[name] ~= nil then
        return genv[name], "getgenv"
    end
    if typeof(fenv) == "table" and fenv[name] ~= nil then
        return fenv[name], "fenv"
    end
    if typeof(_G) == "table" and (_G :: any)[name] ~= nil then
        return (_G :: any)[name], "_G"
    end
    return nil, nil
end

local function resolveProtectGuiFn(): any
    local direct = resolveHostFn("protect_gui") or resolveHostFn("protectgui")
    if direct then
        return direct
    end
    -- Dynamic namespace probe without executor-name branching
    local genv, fenv = getHostTables()
    for _, tbl in ipairs({ genv, fenv }) do
        if typeof(tbl) == "table" then
            local ok, found = pcall(function()
                local synNs = tbl["syn"]
                if typeof(synNs) == "table" and typeof(synNs["protect_gui"]) == "function" then
                    return synNs["protect_gui"]
                end
                return nil
            end)
            if ok and typeof(found) == "function" then
                return found
            end
        end
    end
    return nil
end

-- Instance-like validation supporting both live Roblox Instances and test-harness mocks
local function isInstanceLike(obj: any): boolean
    if obj == nil then
        return false
    end
    local t = typeof(obj)
    if t == "Instance" then
        return true
    end
    if t == "table" and obj.__isInstance == true then
        return true
    end
    return false
end

local function isValidContainer(obj: any): (boolean, string?)
    if not isInstanceLike(obj) then
        return false, "not_instance"
    end
    -- Reject obviously wrong services/roots returned by broken hooks
    local okCls, cls = pcall(function() return (obj :: any).ClassName end)
    if okCls and (cls == "Workspace" or cls == "Players" or cls == "DataModel" or cls == "Lighting") then
        return false, "invalid_container_class:" .. tostring(cls)
    end
    -- Verify container supports child queries without throwing (detects destroyed/broken proxies)
    local okQuery = pcall(function()
        return (obj :: any):GetChildren()
    end)
    if not okQuery then
        return false, "container_unqueryable"
    end
    return true, nil
end

-- Cached capability state + validated host callables
local cachedCaps: CapabilityReport? = nil
local validatedCloneRef: ((any) -> any)? = nil
local validatedGethui: (() -> any)? = nil
local validatedProtectGui: ((Instance) -> ())? = nil
local validatedCustomAsset: ((string) -> string)? = nil
local rawCoreGui: any = nil
local rawPlayers: any = nil
local rawRunService: any = nil
local rawHttpService: any = nil

local function safeRawService(name: string): any
    local ok, svc = pcall(function()
        return game:GetService(name)
    end)
    return if ok then svc else nil
end

function security.probeCapabilities(forceRefresh: boolean?): CapabilityReport
    if cachedCaps and not forceRefresh then
        return deepClone(cachedCaps)
    end

    validatedCloneRef = nil
    validatedGethui = nil
    validatedProtectGui = nil
    validatedCustomAsset = nil

    -- 1. getgenv
    local genv, _ = getHostTables()
    local capGetgenv: CapabilityEntry = {
        available = genv ~= nil,
        validated = typeof(genv) == "table",
        error = if genv == nil then "unavailable" else nil,
    }

    -- 2. cloneref (behavioral validation on game / DataModel)
    local rawCloneRef = resolveHostFn("cloneref")
    local capCloneRef: CapabilityEntry = { available = rawCloneRef ~= nil, validated = false, error = nil }
    if rawCloneRef then
        local ok, cloned = pcall(rawCloneRef, game)
        if not ok then
            capCloneRef.error = "throw:" .. tostring(cloned)
        elseif cloned == nil then
            capCloneRef.error = "returned_nil"
        else
            local okMethod, hasMethod = pcall(function()
                return typeof((cloned :: any).GetService) == "function"
            end)
            if okMethod and hasMethod then
                capCloneRef.validated = true
                validatedCloneRef = rawCloneRef
            else
                capCloneRef.error = "invalid_proxy"
            end
        end
    else
        capCloneRef.error = "unavailable"
    end

    -- Helper using validated cloneref
    local function wrapService(svc: any): any
        if svc ~= nil and validatedCloneRef then
            local ok, cloned = pcall(validatedCloneRef, svc)
            if ok and cloned ~= nil then
                return cloned
            end
        end
        return svc
    end

    rawCoreGui = wrapService(safeRawService("CoreGui"))
    rawPlayers = wrapService(safeRawService("Players"))
    rawRunService = wrapService(safeRawService("RunService"))
    rawHttpService = wrapService(safeRawService("HttpService"))

    -- 3. gethui (behavioral validation — rejects nil, primitives, Workspace, unqueryable objects)
    local rawGethui = resolveHostFn("gethui")
    local capGethui: CapabilityEntry = { available = rawGethui ~= nil, validated = false, error = nil }
    if rawGethui then
        local ok, container = pcall(rawGethui)
        if not ok then
            capGethui.error = "throw:" .. tostring(container)
        else
            local valid, reason = isValidContainer(container)
            if valid then
                capGethui.validated = true
                validatedGethui = rawGethui
            else
                capGethui.error = reason or "invalid_container"
            end
        end
    else
        capGethui.error = "unavailable"
    end

    -- 4. protectGui (callable availability — invoked safely on real ScreenGui during mount)
    local rawProtect = resolveProtectGuiFn()
    local capProtect: CapabilityEntry = {
        available = rawProtect ~= nil,
        validated = typeof(rawProtect) == "function",
        error = if rawProtect == nil then "unavailable" else nil,
    }
    if capProtect.validated then
        validatedProtectGui = rawProtect
    end

    -- 4b. getcustomasset / getsynasset (callable availability — zero-probe, never writes temp files)
    local rawCustomAsset = resolveHostFn("getcustomasset") or resolveHostFn("getsynasset")
    local capCustomAsset: CapabilityEntry = {
        available = rawCustomAsset ~= nil,
        validated = typeof(rawCustomAsset) == "function",
        error = if rawCustomAsset == nil then "unavailable" else nil,
    }
    if capCustomAsset.validated then
        validatedCustomAsset = rawCustomAsset
    end

    -- 5. CoreGui & RobloxGui (zero-probe inspection — never spawns dummy Folder)
    local capCoreGui: CapabilityEntry = { available = rawCoreGui ~= nil, validated = false, error = nil }
    local capRobloxGui: CapabilityEntry = { available = false, validated = false, error = "unavailable" }
    if rawCoreGui then
        local okCg, cgReason = isValidContainer(rawCoreGui)
        capCoreGui.validated = okCg
        capCoreGui.error = cgReason
        if okCg then
            local okRg, rg = pcall(function()
                return (rawCoreGui :: any):FindFirstChild("RobloxGui")
            end)
            if okRg and rg ~= nil then
                capRobloxGui.available = true
                local okRgValid, rgReason = isValidContainer(rg)
                capRobloxGui.validated = okRgValid
                capRobloxGui.error = rgReason
            end
        end
    else
        capCoreGui.error = "unavailable"
    end

    -- 6. PlayerGui
    local capPlayerGui: CapabilityEntry = { available = false, validated = false, error = "unavailable" }
    if rawPlayers then
        local okPlr, lp = pcall(function() return (rawPlayers :: any).LocalPlayer end)
        if okPlr and lp then
            local okPg, pg = pcall(function()
                return (lp :: any):FindFirstChildOfClass("PlayerGui") or (lp :: any):FindFirstChild("PlayerGui")
            end)
            if okPg and pg ~= nil then
                capPlayerGui.available = true
                local valid, reason = isValidContainer(pg)
                capPlayerGui.validated = valid
                capPlayerGui.error = reason
            else
                capPlayerGui.error = "playergui_not_ready"
            end
        else
            capPlayerGui.error = "no_local_player"
        end
    end

    -- 7. HttpService:GenerateGUID
    local capHttpGuid: CapabilityEntry = { available = false, validated = false, error = "unavailable" }
    if rawHttpService then
        local okFn, hasFn = pcall(function()
            return typeof((rawHttpService :: any).GenerateGUID) == "function"
        end)
        if okFn and hasFn then
            capHttpGuid.available = true
            local okRun, guid = pcall(function()
                return (rawHttpService :: any):GenerateGUID(false)
            end)
            if okRun and typeof(guid) == "string" and #guid >= 8 then
                capHttpGuid.validated = true
                capHttpGuid.error = nil
            else
                capHttpGuid.error = "invalid_guid_return"
            end
        end
    end

    -- 8. task.cancel
    local capTaskCancel: CapabilityEntry = { available = false, validated = false, error = "unavailable" }
    if task ~= nil then
        local okTc, hasTc = pcall(function() return typeof((task :: any).cancel) == "function" end)
        if okTc and hasTc then
            capTaskCancel.available = true
            capTaskCancel.validated = true
            capTaskCancel.error = nil
        end
    end

    -- 9. Studio detection
    local isStudio = false
    if rawRunService then
        local okSt, st = pcall(function() return (rawRunService :: any):IsStudio() == true end)
        if okSt then
            isStudio = st
        end
    end

    cachedCaps = {
        cloneref = capCloneRef,
        gethui = capGethui,
        protectGui = capProtect,
        getcustomasset = capCustomAsset,
        coreGui = capCoreGui,
        robloxGui = capRobloxGui,
        playerGui = capPlayerGui,
        getgenv = capGetgenv,
        httpGuid = capHttpGuid,
        taskCancel = capTaskCancel,
        isStudio = isStudio,
    }

    return deepClone(cachedCaps)
end

-- Initial probe once at module load (zero background polling)
security.probeCapabilities(false)

function security.cloneRef<T>(inst: T): T
    if inst ~= nil and validatedCloneRef then
        local ok, cloned = pcall(validatedCloneRef, inst)
        if ok and cloned ~= nil then
            return cloned
        end
    end
    return inst
end

function security.getService(serviceName: string): any
    local svc = safeRawService(serviceName)
    if svc ~= nil then
        return security.cloneRef(svc)
    end
    return nil
end

function security.protectGui(gui: Instance): (boolean, string?)
    if not validatedProtectGui or not gui then
        return false, if validatedProtectGui == nil then "unavailable" else "invalid_gui"
    end
    local ok, err = pcall(validatedProtectGui, gui)
    if not ok then
        if cachedCaps then
            cachedCaps.protectGui.validated = false
            cachedCaps.protectGui.error = "throw:" .. tostring(err)
        end
        return false, "throw:" .. tostring(err)
    end
    return true, nil
end

-- Unpredictable alphanumeric identifier generator (uses HttpService:GenerateGUID when validated, LCG fallback)
local RAND_CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local randCounter = 0

function security.randomName(length: number?): string
    local len = math.clamp(length or 16, 8, 32)
    randCounter += 1
    if cachedCaps and cachedCaps.httpGuid.validated and rawHttpService then
        local ok, guid = pcall(function()
            return (rawHttpService :: any):GenerateGUID(false)
        end)
        if ok and typeof(guid) == "string" then
            local clean = guid:gsub("-", "")
            if #clean >= len then
                -- Mix prefix with counter-derived letter so names never start predictably with hex digits
                local prefixIdx = ((randCounter * 17 + math.floor(os.clock() * 1000)) % 52) + 1
                local prefix = RAND_CHARS:sub(prefixIdx, prefixIdx)
                return prefix .. clean:sub(1, len - 1)
            end
        end
    end
    local seed = math.floor((os.clock() * 1000000) + randCounter * 7919)
    local out = table.create(len)
    for i = 1, len do
        seed = (seed * 1103515245 + 12345) % 2147483648
        local idx = (seed % #RAND_CHARS) + 1
        out[i] = RAND_CHARS:sub(idx, idx)
    end
    return table.concat(out)
end

-- Deterministic lightweight hash for opaque slot keys (never exposes "SubUI" or window title)
local function hashKey(raw: string): string
    local h1 = 5381
    local h2 = 2166136261
    for i = 1, #raw do
        local b = string.byte(raw, i)
        h1 = ((h1 * 33) + b) % 4294967296
        h2 = ((h2 * 16777619) + b) % 4294967296
    end
    return string.format("k_%08x%08x", h1, h2)
end

-- Global configuration state (library-level setters)
local libSecureMode: (boolean | string)? = nil
local libProfile: string? = nil
local libZeroAsset: boolean? = nil

-- Global bounded failure telemetry
local globalFailures: { { timestamp: number, stage: string, profile: string, reason: string } } = {}
local globalFailureTotal = 0

function security.recordFailure(stage: string, profile: string, reason: string, ctx: SecurityContext?)
    globalFailureTotal += 1
    local entry = {
        timestamp = os.clock(),
        stage = stage,
        profile = profile,
        reason = reason,
    }
    pushBounded(globalFailures, MAX_FAILURES, entry)
    if ctx and ctx._diag then
        ctx._diag.totalFailures += 1
        pushBounded(ctx._diag.failures, MAX_FAILURES, stage .. ":" .. reason)
        ctx._diag.status = "failed"
    end
end

local function normalizeProfile(raw: any): ProfileName?
    if typeof(raw) ~= "string" then
        return nil
    end
    local low = string.lower((raw:gsub("^%s+", ""):gsub("%s+$", "")))
    if low == "strict" then
        return "Strict"
    elseif low == "balanced" then
        return "Balanced"
    elseif low == "standard" then
        return "Standard"
    end
    return nil
end

function security.setSecureMode(val: (boolean | string)?)
    if val == nil then
        libSecureMode = nil
        return
    end
    if typeof(val) == "boolean" then
        libSecureMode = val
    elseif typeof(val) == "string" then
        libSecureMode = val
    else
        libSecureMode = nil
    end
end

function security.setProfile(profile: string?)
    if profile == nil then
        libProfile = nil
        return
    end
    libProfile = tostring(profile)
end

function security.getProfile(): ProfileName
    local ctx = security.resolveContext(nil, nil)
    return ctx.profile
end

function security.setZeroAsset(enabled: boolean?)
    libZeroAsset = if enabled == nil then nil else (enabled == true)
end

-- Coroutine-local + ancestor weak-map context inheritance (zero cross-coroutine race)
local rootContexts: { [Instance]: SecurityContext } = setmetatable({}, { __mode = "k" }) :: any
local coroutineContexts: { [thread]: SecurityContext } = setmetatable({}, { __mode = "k" }) :: any

function security.registerContext(root: Instance, ctx: SecurityContext)
    if not root or not ctx then return end
    rootContexts[root] = ctx
end

function security.unregisterContext(root: Instance?)
    if not root then return end
    rootContexts[root] = nil
end

function security.withContext<T>(ctx: SecurityContext, fn: () -> T): T
    local co = coroutine.running()
    local prev = if co then coroutineContexts[co] else nil
    if co then
        coroutineContexts[co] = ctx
    end
    local ok, res = pcall(fn)
    if co then
        coroutineContexts[co] = prev
    end
    if not ok then
        error(res, 0)
    end
    return res
end

function security.bindCallback(fn: (...any) -> (), explicitCtx: SecurityContext?): (...any) -> ()
    local captured = explicitCtx
    if not captured then
        local co = coroutine.running()
        captured = if co then coroutineContexts[co] else nil
    end
    if not captured then
        return fn
    end
    return function(...: any)
        local co = coroutine.running()
        local prev = if co then coroutineContexts[co] else nil
        if co then
            coroutineContexts[co] = captured
        end
        local ok, err = pcall(fn, ...)
        if co then
            coroutineContexts[co] = prev
        end
        if not ok then
            error(err, 0)
        end
    end
end

function security.getCurrentContext(): SecurityContext?
    local co = coroutine.running()
    return if co then coroutineContexts[co] else nil
end

function security.getContextFor(inst: Instance?, explicitCtx: SecurityContext?): SecurityContext?
    if explicitCtx then
        return explicitCtx
    end
    -- Ancestor walk ALWAYS takes precedence over coroutine context so mutating Window B
    -- inside a callback owned by Window A inherits Window B's context.
    if inst then
        local cur: Instance? = inst
        local hops = 0
        while cur and hops < 32 do
            local found = rootContexts[cur]
            if found then
                return found
            end
            cur = cur.Parent
            hops += 1
        end
    end
    local co = coroutine.running()
    if co and coroutineContexts[co] then
        return coroutineContexts[co]
    end
    return nil
end

local function makeFreshDiagnostics(profile: ProfileName, enabled: boolean, zeroAsset: boolean, failClosed: boolean, caps: CapabilityReport, policy: "replace" | "allow", respawnPersist: boolean): any
    return {
        version = security.VERSION,
        enabled = enabled,
        profile = profile,
        zeroAsset = zeroAsset,
        failClosed = failClosed,
        status = "ok",
        compatibility = {
            tier = "none",
            universalFallbackReady = caps.playerGui.validated or caps.coreGui.validated or caps.gethui.validated,
        },
        capabilities = deepClone(caps),
        mount = {
            tier = "none",
            protected = false,
            validated = false,
            totalAttempts = 0,
            attempts = {} :: { { tier: string, ok: boolean, reason: string? } },
        },
        totalFallbacks = 0,
        fallbacks = {} :: { string },
        totalFailures = 0,
        failures = {} :: { string },
        totalConfigConflicts = 0,
        configConflicts = {} :: { string },
        assetAudit = {
            zeroAssetActive = zeroAsset,
            clean = true,
            totalViolations = 0,
            neutralizedCount = 0,
            violations = {} :: { { path: string, property: string, asset: string, stage: string } },
        },
        reexecution = {
            policy = policy,
            replacedPrevious = false,
        },
        respawn = {
            enabled = respawnPersist,
            remountCount = 0,
            events = {} :: { { timestamp: number, trigger: string, tier: string } },
        },
    }
end

-- Precedence chain (1 = Highest, 6 = Lowest):
-- 1. Per-window explicit capability overrides (FailClosed, ZeroAsset, AllowPlayerGui, ReexecutionPolicy, RespawnPersist)
-- 2. Per-window SecurityProfile / SecureMode
-- 3. Library-level setters (SubUI:SetSecurityProfile / SetSecureMode / SetZeroAsset)
-- 4. Host getgenv() globals (SecurityProfile, SecureMode, ZeroAsset / ZeroAssetFootprint, SubUIFailClosed)
-- 5. _G fallback globals
-- 6. Built-in default (Standard)
function security.resolveContext(props: { [string]: any }?, framework: any?): SecurityContext
    local p = props or {}
    local caps = security.probeCapabilities(false)
    local conflicts: { string } = {}
    local fallbacks: { string } = {}
    local preflightError: string? = nil

    local function logConflict(code: string)
        pushUniqueBounded(conflicts, MAX_CONFLICTS, code)
    end

    local function logFallback(code: string)
        pushUniqueBounded(fallbacks, MAX_FALLBACKS, code)
    end

    -- Gather inputs across precedence tiers
    local propProfileRaw = if p.SecurityProfile ~= nil then p.SecurityProfile else p.securityProfile
    local propSecureRaw = if p.SecureMode ~= nil then p.SecureMode else p.secureMode
    local propZeroRaw = if p.ZeroAsset ~= nil then p.ZeroAsset else p.zeroAsset
    local propFailClosedRaw = if p.FailClosed ~= nil then p.FailClosed else p.failClosed
    local propAllowPgRaw = if p.AllowPlayerGui ~= nil then p.AllowPlayerGui else p.allowPlayerGui
    local propReexecRaw = if p.ReexecutionPolicy ~= nil then p.ReexecutionPolicy else p.reexecutionPolicy
    local propSingleInst = if p.SingleInstance ~= nil then p.SingleInstance else p.singleInstance
    local propRespawnRaw = if p.RespawnPersist ~= nil then p.RespawnPersist else p.respawnPersist

    local fwProfileRaw = if framework and framework._securityProfile ~= nil then framework._securityProfile else libProfile
    local fwSecureRaw = if framework and framework.SecureMode ~= nil then framework.SecureMode else libSecureMode
    local fwZeroRaw = if framework and framework.ZeroAsset ~= nil then framework.ZeroAsset else libZeroAsset

    local hostProfileRaw = readHostRaw("SecurityProfile")
    local hostSecureRaw = readHostRaw("SecureMode")
    local hostZeroRaw = readHostRaw("ZeroAsset")
    if hostZeroRaw == nil then
        hostZeroRaw = readHostRaw("ZeroAssetFootprint")
    end
    local hostFailClosedRaw = readHostRaw("SubUIFailClosed")

    -- Validate raw SecureMode type if provided at any tier
    local function inspectSecureRaw(val: any, sourceTag: string): (boolean?, ProfileName?, boolean)
        if val == nil then return nil, nil, false end
        if typeof(val) == "boolean" then
            return val, nil, false
        elseif typeof(val) == "string" then
            local prof = normalizeProfile(val)
            if prof then
                return (prof ~= "Standard"), prof, false
            end
            logConflict("invalid_profile:" .. tostring(val))
            return nil, nil, true
        else
            logConflict("invalid_securemode_type:" .. sourceTag .. ":" .. typeof(val))
            return nil, nil, true
        end
    end

    local function inspectProfileRaw(val: any): (ProfileName?, boolean)
        if val == nil then return nil, false end
        local prof = normalizeProfile(val)
        if prof then
            return prof, false
        end
        logConflict("invalid_profile:" .. tostring(val))
        return nil, true
    end

    local resolvedProfile: ProfileName = "Standard"
    local invalidProfileSeen = false
    local strictRequested = false

    -- Resolve from lowest to highest precedence (so higher tiers cleanly override)
    -- Tier 4/5: Host globals
    local hBool, hSecProf, hBadSec = inspectSecureRaw(hostSecureRaw, "host")
    local hProf, hBadProf = inspectProfileRaw(hostProfileRaw)
    if hBadSec or hBadProf then invalidProfileSeen = true end
    if hSecProf then
        resolvedProfile = hSecProf
    elseif hBool == true then
        resolvedProfile = "Balanced"
    elseif hBool == false then
        resolvedProfile = "Standard"
    end
    if hProf then
        if hBool == false then
            logConflict("conflict:SecureMode=false_overrides_SecurityProfile")
            resolvedProfile = "Standard"
        else
            if hSecProf and hSecProf ~= hProf then
                logConflict("conflict:SecurityProfile_overrides_SecureMode_string")
            end
            resolvedProfile = hProf
        end
    end

    -- Tier 3: Library setters
    local fBool, fSecProf, fBadSec = inspectSecureRaw(fwSecureRaw, "library")
    local fProf, fBadProf = inspectProfileRaw(fwProfileRaw)
    if fBadSec or fBadProf then invalidProfileSeen = true end
    if fSecProf then
        resolvedProfile = fSecProf
    elseif fBool == true then
        resolvedProfile = "Balanced"
    elseif fBool == false then
        resolvedProfile = "Standard"
    end
    if fProf then
        if fBool == false then
            logConflict("conflict:SecureMode=false_overrides_SecurityProfile")
            resolvedProfile = "Standard"
        else
            if fSecProf and fSecProf ~= fProf then
                logConflict("conflict:SecurityProfile_overrides_SecureMode_string")
            end
            resolvedProfile = fProf
        end
    end

    -- Tier 2: Per-window props
    local pBool, pSecProf, pBadSec = inspectSecureRaw(propSecureRaw, "props")
    local pProf, pBadProf = inspectProfileRaw(propProfileRaw)
    if pBadSec or pBadProf then invalidProfileSeen = true end
    if pSecProf == "Strict" or pProf == "Strict" then
        strictRequested = true
    end
    if pSecProf then
        resolvedProfile = pSecProf
    elseif pBool == true then
        resolvedProfile = "Balanced"
    elseif pBool == false then
        resolvedProfile = "Standard"
    end
    if pProf then
        if pBool == false then
            logConflict("conflict:SecureMode=false_overrides_SecurityProfile")
            resolvedProfile = "Standard"
        else
            if pSecProf and pSecProf ~= pProf then
                logConflict("conflict:SecurityProfile_overrides_SecureMode_string")
            end
            resolvedProfile = pProf
        end
    end

    -- Profile base defaults
    local enabled = (resolvedProfile ~= "Standard")
    local zeroAsset = enabled
    local randomizeNames = enabled
    local isolateAttributes = enabled
    local failClosed = (resolvedProfile == "Strict")
    local allowPlayerGui = (resolvedProfile ~= "Strict")
    local reexecPolicy: "replace" | "allow" = "replace"
    local respawnPersist = true

    -- Tier 1 & inherited explicit overrides
    if typeof(hostFailClosedRaw) == "boolean" then
        failClosed = hostFailClosedRaw
    end
    if typeof(propFailClosedRaw) == "boolean" then
        failClosed = propFailClosedRaw
    end

    -- Check invalid profile under FailClosed or Strict context
    if invalidProfileSeen and (failClosed or strictRequested or resolvedProfile == "Strict") then
        preflightError = "Invalid security profile specified under FailClosed/Strict mode"
    end

    -- ZeroAsset resolution (tier 4/5 -> tier 3 -> tier 1)
    local explicitZero: boolean? = nil
    if typeof(hostZeroRaw) == "boolean" then explicitZero = hostZeroRaw end
    if typeof(fwZeroRaw) == "boolean" then explicitZero = fwZeroRaw end
    if typeof(propZeroRaw) == "boolean" then explicitZero = propZeroRaw end

    if explicitZero ~= nil then
        if resolvedProfile == "Strict" and explicitZero == false then
            if failClosed then
                logConflict("conflict:Strict_requires_ZeroAsset")
                preflightError = preflightError or "Configuration conflict: Strict profile requires ZeroAsset = true"
            else
                logConflict("conflict:Strict_enforces_ZeroAsset")
                zeroAsset = true
            end
        else
            zeroAsset = explicitZero
        end
    end

    if typeof(propAllowPgRaw) == "boolean" then
        if resolvedProfile == "Strict" and propAllowPgRaw == true then
            logFallback("override:Strict_AllowPlayerGui")
        end
        allowPlayerGui = propAllowPgRaw
    end

    if typeof(propSingleInst) == "boolean" then
        reexecPolicy = if propSingleInst then "replace" else "allow"
    end
    if typeof(propReexecRaw) == "string" then
        local lowPol = string.lower(propReexecRaw)
        if lowPol == "replace" then
            reexecPolicy = "replace"
        elseif lowPol == "allow" then
            reexecPolicy = "allow"
        else
            logConflict("invalid_reexecution_policy:" .. propReexecRaw)
        end
    end
    if p.AllowMultiple == true or p.allowMultiple == true then
        reexecPolicy = "allow"
    end

    if typeof(propRespawnRaw) == "boolean" then
        respawnPersist = propRespawnRaw
    end

    local rawSlotId = tostring(p.InstanceId or p.instanceId or p.SingletonKey or p.singletonKey or "subui_primary")
    local slotKey = hashKey(rawSlotId)

    local diag = makeFreshDiagnostics(resolvedProfile, enabled, zeroAsset, failClosed, caps, reexecPolicy, respawnPersist)
    for _, c in ipairs(conflicts) do
        diag.totalConfigConflicts += 1
        pushBounded(diag.configConflicts, MAX_CONFLICTS, c)
    end
    for _, fb in ipairs(fallbacks) do
        diag.totalFallbacks += 1
        pushBounded(diag.fallbacks, MAX_FALLBACKS, fb)
    end

    return {
        enabled = enabled,
        profile = resolvedProfile,
        zeroAsset = zeroAsset,
        failClosed = failClosed,
        allowPlayerGui = allowPlayerGui,
        randomizeNames = randomizeNames,
        isolateAttributes = isolateAttributes,
        reexecutionPolicy = reexecPolicy,
        respawnPersist = respawnPersist,
        slotKey = slotKey,
        mountTier = "none",
        mountContainer = nil,
        mountProtected = false,
        preflightError = preflightError,
        _diag = diag,
        _guardCleanup = nil,
    }
end

-- Simple boolean queries preserving existing runtime.lua API
function security.isSecureMode(explicitFlag: (boolean | string)?, contextInst: Instance?): boolean
    if typeof(explicitFlag) == "boolean" then
        return explicitFlag
    elseif typeof(explicitFlag) == "string" then
        local p = normalizeProfile(explicitFlag)
        return p ~= nil and p ~= "Standard"
    end
    local ctx = security.getContextFor(contextInst, nil)
    if ctx then
        return ctx.enabled
    end
    if libSecureMode ~= nil then
        if typeof(libSecureMode) == "boolean" then return libSecureMode end
        local p = normalizeProfile(libSecureMode)
        if p then return p ~= "Standard" end
    end
    if libProfile ~= nil then
        local p = normalizeProfile(libProfile)
        if p then return p ~= "Standard" end
    end
    local hSec = readHostRaw("SecureMode")
    if typeof(hSec) == "boolean" then return hSec end
    if typeof(hSec) == "string" then
        local p = normalizeProfile(hSec)
        if p then return p ~= "Standard" end
    end
    local hProf = readHostRaw("SecurityProfile")
    if typeof(hProf) == "string" then
        local p = normalizeProfile(hProf)
        if p then return p ~= "Standard" end
    end
    return false
end

function security.isZeroAsset(explicitFlag: boolean?, contextInst: Instance?): boolean
    if typeof(explicitFlag) == "boolean" then
        return explicitFlag
    end
    local ctx = security.getContextFor(contextInst, nil)
    if ctx then
        return ctx.zeroAsset
    end
    if libZeroAsset ~= nil then
        return libZeroAsset
    end
    local hZero = readHostRaw("ZeroAsset")
    if typeof(hZero) == "boolean" then return hZero end
    local hFoot = readHostRaw("ZeroAssetFootprint")
    if typeof(hFoot) == "boolean" then return hFoot end
    return security.isSecureMode(nil, contextInst)
end

function security.shouldIsolateAttributes(contextInst: Instance?): boolean
    local ctx = security.getContextFor(contextInst, nil)
    if ctx then
        return ctx.isolateAttributes
    end
    return security.isSecureMode(nil, contextInst)
end

function security.isStrict(contextInst: Instance?): boolean
    local ctx = security.getContextFor(contextInst, nil)
    if ctx then
        return ctx.profile == "Strict"
    end
    return false
end

-- Helper to resolve fresh PlayerGui safely
local function getPlayerGui(): Instance?
    local players = security.getService("Players")
    if not players then return nil end
    local okLp, lp = pcall(function() return (players :: any).LocalPlayer end)
    if not okLp or not lp then return nil end
    local okPg, pg = pcall(function()
        return (lp :: any):FindFirstChildOfClass("PlayerGui") or (lp :: any):FindFirstChild("PlayerGui")
    end)
    if okPg and pg ~= nil then
        return pg
    end
    local okWait, waited = pcall(function()
        if typeof((lp :: any).WaitForChild) == "function" then
            return (lp :: any):WaitForChild("PlayerGui", 2)
        end
        return nil
    end)
    if okWait and waited ~= nil then
        return waited
    end
    return nil
end

-- Preflight validation BEFORE replacing any prior window (so Strict fail-closed never kills a healthy UI)
function security.preflight(ctx: SecurityContext, preferredParent: Instance?): (boolean, string?)
    if ctx.preflightError then
        security.recordFailure("preflight", ctx.profile, ctx.preflightError, ctx)
        return false, ctx.preflightError
    end

    if preferredParent ~= nil then
        local okPref, reason = isValidContainer(preferredParent)
        if not okPref then
            local msg = "Invalid preferred GUI parent (" .. tostring(reason) .. ")"
            security.recordFailure("preflight", ctx.profile, msg, ctx)
            return false, msg
        end
        return true, nil
    end

    local caps = security.probeCapabilities(false)
    ctx._diag.capabilities = deepClone(caps)

    if ctx.failClosed and not ctx.allowPlayerGui then
        -- Strict/fail-closed requires at least one isolated container (gethui or CoreGui)
        local hasIsolated = caps.gethui.validated or caps.robloxGui.validated or caps.coreGui.validated
        if not hasIsolated then
            -- Last-chance re-probe in case containers became ready after initial module load
            caps = security.probeCapabilities(true)
            ctx._diag.capabilities = deepClone(caps)
            hasIsolated = caps.gethui.validated or caps.robloxGui.validated or caps.coreGui.validated
        end
        if not hasIsolated then
            local msg = "Fail-closed abort: no isolated GUI container (gethui/CoreGui) available under " .. ctx.profile .. " profile"
            security.recordFailure("preflight", ctx.profile, msg, ctx)
            return false, msg
        end
    end

    return true, nil
end

-- Zero-probe validated GUI mount (supports explicit, gethui, protected CoreGui/RobloxGui, and PlayerGui)
function security.mountGui(gui: Instance, ctx: SecurityContext?, preferredParent: Instance?): (Instance, string)
    if not isInstanceLike(gui) then
        error("[SubUI Security] Cannot mount invalid GUI instance.", 2)
    end

    local activeCtx = ctx or security.resolveContext(nil, nil)
    local diag = activeCtx._diag
    local caps = security.probeCapabilities(false)

    local function recordAttempt(tier: string, ok: boolean, reason: string?)
        diag.mount.totalAttempts += 1
        pushBounded(diag.mount.attempts, MAX_ATTEMPTS, {
            tier = tier,
            ok = ok,
            reason = reason,
        })
    end

    local function recordFallback(code: string)
        if pushUniqueBounded(diag.fallbacks, MAX_FALLBACKS, code) then
            diag.totalFallbacks += 1
        end
    end

    local function tryMount(tier: string, container: any, useProtect: boolean): boolean
        local valid, vReason = isValidContainer(container)
        if not valid then
            recordAttempt(tier, false, vReason or "invalid_container")
            return false
        end
        local protected = false
        if useProtect then
            local pOk, pErr = security.protectGui(gui)
            protected = pOk
            if not pOk and pErr and pErr ~= "unavailable" then
                recordFallback("protect_gui_failed:" .. pErr)
            end
        end
        local okParent, parentErr = pcall(function()
            (gui :: any).Parent = container
        end)
        if not okParent then
            recordAttempt(tier, false, "parent_throw:" .. tostring(parentErr))
            return false
        end
        -- Post-mount verification: ensure host hook did not silently reject or strip Parent
        local okVerify, actualParent = pcall(function()
            return (gui :: any).Parent
        end)
        if not okVerify or actualParent ~= container then
            recordAttempt(tier, false, "post_mount_mismatch")
            return false
        end

        recordAttempt(tier, true, nil)
        activeCtx.mountTier = tier
        activeCtx.mountContainer = container
        activeCtx.mountProtected = protected
        diag.mount.tier = tier
        diag.mount.protected = protected
        diag.mount.validated = true
        if tier == "gethui" then
            diag.compatibility.tier = "isolated"
        elseif tier == "coregui_robloxgui" or tier == "coregui" then
            diag.compatibility.tier = if protected then "protected_coregui" else "coregui"
            if activeCtx.enabled and not protected then
                recordFallback("unprotected_coregui")
            end
        elseif tier == "explicit" then
            diag.compatibility.tier = "explicit"
        else
            diag.compatibility.tier = "playergui"
            if activeCtx.enabled then
                recordFallback("degraded_to_playergui")
                if diag.status == "ok" then
                    diag.status = "degraded"
                end
            end
        end
        return true
    end

    -- 1. Explicit parent always wins if provided
    if preferredParent ~= nil then
        if tryMount("explicit", preferredParent, false) then
            return preferredParent, "explicit"
        end
        local msg = "Explicit GUI parent rejected mount"
        security.recordFailure("mount", activeCtx.profile, msg, activeCtx)
        pcall(function() (gui :: any).Parent = nil end)
        error("[SubUI Security] " .. msg, 2)
    end

    -- Build ordered candidate sequence by profile
    local tryStudioFirst = (activeCtx.profile == "Standard") and caps.isStudio

    if tryStudioFirst then
        local pg = getPlayerGui()
        if pg and tryMount("playergui", pg, false) then
            return pg, "playergui"
        end
    end

    -- gethui() (isolated hidden UI)
    if validatedGethui then
        local okHui, hui = pcall(validatedGethui)
        if okHui and hui ~= nil then
            if tryMount("gethui", hui, false) then
                return hui, "gethui"
            end
            if cachedCaps then
                cachedCaps.gethui.validated = false
                cachedCaps.gethui.error = "mount_failed"
            end
            validatedGethui = nil
        else
            if cachedCaps then
                cachedCaps.gethui.validated = false
                cachedCaps.gethui.error = if not okHui then ("throw:" .. tostring(hui)) else "returned_nil"
            end
            validatedGethui = nil
            recordAttempt("gethui", false, "gethui_throw:" .. tostring(hui))
            recordFallback("gethui_failed")
        end
    elseif caps.gethui.available and not caps.gethui.validated then
        recordAttempt("gethui", false, caps.gethui.error or "invalid_gethui")
        recordFallback("gethui_invalid")
    end

    -- CoreGui.RobloxGui (preferred CoreGui sub-container under Balanced/Strict)
    local cg = security.getService("CoreGui")
    if cg then
        if activeCtx.enabled then
            local okRg, rg = pcall(function() return (cg :: any):FindFirstChild("RobloxGui") end)
            if okRg and rg ~= nil then
                if tryMount("coregui_robloxgui", rg, true) then
                    return rg, "coregui_robloxgui"
                end
            end
        end
        if tryMount("coregui", cg, activeCtx.enabled) then
            return cg, "coregui"
        end
    else
        recordAttempt("coregui", false, "unavailable")
    end

    -- PlayerGui fallback (disallowed under Strict unless AllowPlayerGui = true)
    if activeCtx.allowPlayerGui and not tryStudioFirst then
        local pg = getPlayerGui()
        if pg and tryMount("playergui", pg, false) then
            return pg, "playergui"
        elseif not pg then
            recordAttempt("playergui", false, "unavailable")
        end
    elseif not activeCtx.allowPlayerGui then
        recordAttempt("playergui", false, "blocked_by_" .. activeCtx.profile)
    end

    -- Mount failed: ensure GUI is unparented and fail cleanly
    pcall(function() (gui :: any).Parent = nil end)
    local failReason = if activeCtx.failClosed
        then ("Fail-closed mount abort: no permitted GUI container accepted mount under " .. activeCtx.profile)
        else "No supported GUI container (gethui, CoreGui, or PlayerGui) accepted mount"
    security.recordFailure("mount", activeCtx.profile, failReason, activeCtx)
    error("[SubUI Security] " .. failReason, 2)
end

-- Legacy helper preserved for runtime.getGuiParent compatibility (never spawns probe Folders)
function security.getGuiParent(preferredParent: Instance?, secure: (boolean | string)?): Instance
    if preferredParent ~= nil and isInstanceLike(preferredParent) then
        return preferredParent
    end
    local ctx = security.resolveContext(if secure ~= nil then { SecureMode = secure } else nil, nil)
    local caps = security.probeCapabilities(false)
    if ctx.profile == "Standard" and caps.isStudio then
        local pg = getPlayerGui()
        if pg then return pg end
    end
    if validatedGethui then
        local ok, hui = pcall(validatedGethui)
        if ok and isValidContainer(hui) then
            return hui
        end
    end
    local cg = security.getService("CoreGui")
    if cg and isValidContainer(cg) then
        if ctx.enabled then
            local okRg, rg = pcall(function() return (cg :: any):FindFirstChild("RobloxGui") end)
            if okRg and isValidContainer(rg) then
                return rg
            end
        end
        return cg
    end
    if ctx.allowPlayerGui then
        local pg = getPlayerGui()
        if pg then return pg end
    end
    error("[SubUI] No supported GUI container (PlayerGui, CoreGui, or gethui) is available in this runtime environment.", 2)
end

-- 3-Layer ZeroAsset Dependency Audit & Dynamic Mutation Guard
local ASSET_CLASS_PROPS: { [string]: { string } } = {
    ImageLabel = { "Image" },
    ImageButton = { "Image", "HoverImage", "PressedImage" },
    Sound = { "SoundId" },
    Decal = { "Texture" },
    Texture = { "Texture" },
    MeshPart = { "MeshId", "TextureID" },
    SpecialMesh = { "MeshId", "TextureId" },
    ScrollingFrame = { "TopImage", "MidImage", "BottomImage" },
    VideoFrame = { "Video" },
}

local FONT_CLASSES: { [string]: boolean } = {
    TextLabel = true,
    TextButton = true,
    TextBox = true,
}

local MUTATION_WATCH_CLASSES: { [string]: { string } } = {
    ImageLabel = { "Image" },
    ImageButton = { "Image", "HoverImage", "PressedImage" },
    Sound = { "SoundId" },
    Decal = { "Texture" },
    Texture = { "Texture" },
    MeshPart = { "MeshId", "TextureID" },
    SpecialMesh = { "MeshId", "TextureId" },
    ScrollingFrame = { "TopImage", "MidImage", "BottomImage" },
    VideoFrame = { "Video" },
}

function security.isExternalAsset(val: any): boolean
    if typeof(val) ~= "string" or val == "" then
        return false
    end
    local low = string.lower(val)
    if low:find("rbxassetid://", 1, true)
        or low:find("rbxthumb://", 1, true)
        or low:find("http://", 1, true)
        or low:find("https://", 1, true)
    then
        return true
    end
    return false
end

function security.isLocalAsset(val: any): boolean
    if typeof(val) ~= "string" or val == "" then
        return false
    end
    if val:find("..", 1, true) or val:find("[%c]") then
        return false
    end
    local low = string.lower(val)
    return low:match("^rbxasset://") ~= nil or low:match("^rbxtemp://") ~= nil
end

function security.isCustomAssetPath(val: any): boolean
    if typeof(val) ~= "string" or val == "" then
        return false
    end
    local low = string.lower(val)
    local isImgExt = low:match("%.png$") ~= nil
        or low:match("%.jpe?g$") ~= nil
        or low:match("%.webp$") ~= nil
        or low:match("%.bmp$") ~= nil
        or low:match("%.tga$") ~= nil
    if not isImgExt then
        return false
    end
    local okPath = storageGuardian.validateRelativePath(val)
    return okPath
end

function security.resolveCustomAsset(input: any, requireFileExists: boolean?): string?
    if security.isLocalAsset(input) then
        return input :: string
    end
    if not security.isCustomAssetPath(input) then
        return nil
    end
    local customAssetFn = validatedCustomAsset or resolveHostFn("getcustomasset") or resolveHostFn("getsynasset")
    if typeof(customAssetFn) ~= "function" then
        return nil
    end
    local isfileFn = resolveHostFn("isfile")
    if typeof(isfileFn) == "function" then
        local okExists, exists = pcall(isfileFn, input)
        if not okExists or exists ~= true then
            return nil
        end
    elseif requireFileExists == true then
        return nil
    end
    local okUri, uri = pcall(customAssetFn, input)
    if okUri and typeof(uri) == "string" and uri ~= "" and not uri:find("[%c]") and not security.isExternalAsset(uri) then
        return uri
    end
    return nil
end

local function recordAssetViolation(ctx: SecurityContext?, instName: string, prop: string, asset: string, stage: string, neutralized: boolean)
    if not ctx or not ctx._diag then return end
    local aa = ctx._diag.assetAudit
    aa.totalViolations += 1
    if neutralized then
        aa.neutralizedCount += 1
    else
        aa.clean = false
    end
    pushBounded(aa.violations, MAX_VIOLATIONS, {
        path = instName,
        property = prop,
        asset = asset,
        stage = stage,
    })
end

-- Layer 1: Pre-assignment interception inside instance.create (zero transient ContentProvider fetch)
-- Also strips any "SubUI*" Instance.Name fingerprints when randomizeNames is active.
function security.sanitizeCreateProps(className: string, props: { [string]: any }?, parentInst: Instance?): { [string]: any }?
    if not props then
        return props
    end
    local ctx = security.getContextFor(parentInst, nil)
    if not ctx then
        return props
    end

    local sanitized: { [string]: any }? = nil

    if ctx.randomizeNames and typeof(props.Name) == "string" then
        if string.lower(props.Name):find("subui", 1, true) then
            sanitized = table.clone(props);
            (sanitized :: any).Name = security.randomName(10)
        end
    end

    if not ctx.zeroAsset then
        return sanitized or props
    end

    local propList = ASSET_CLASS_PROPS[className]
    if propList then
        for _, propName in ipairs(propList) do
            local rawVal = props[propName]
            if security.isExternalAsset(rawVal) then
                if not sanitized then
                    sanitized = table.clone(props)
                end;
                (sanitized :: any)[propName] = ""
                recordAssetViolation(ctx, tostring(props.Name or className), propName, tostring(rawVal), "create", true)
            elseif security.isCustomAssetPath(rawVal) then
                local resolved = security.resolveCustomAsset(rawVal)
                if not sanitized then
                    sanitized = table.clone(props)
                end;
                (sanitized :: any)[propName] = resolved or ""
                if not resolved then
                    recordAssetViolation(ctx, tostring(props.Name or className), propName, tostring(rawVal), "create", true)
                end
            end
        end
    end

    if FONT_CLASSES[className] and props.FontFace ~= nil then
        local okFam, fam = pcall(function() return (props.FontFace :: any).Family end)
        if okFam and security.isExternalAsset(fam) then
            if not sanitized then
                sanitized = table.clone(props)
            end;
            (sanitized :: any).FontFace = nil
            if (sanitized :: any).Font == nil and typeof(Enum) ~= "nil" then
                (sanitized :: any).Font = Enum.Font.Gotham
            end
            recordAssetViolation(ctx, tostring(props.Name or className), "FontFace", tostring(fam), "create", true)
        end
    end

    return sanitized or props
end

-- Audit + optionally neutralize a single instance
local function inspectInstanceAssets(inst: Instance, ctx: SecurityContext?, neutralize: boolean, stage: string, outList: { any }?)
    local okCls, cls = pcall(function() return (inst :: any).ClassName end)
    if not okCls or typeof(cls) ~= "string" then return end

    local propList = ASSET_CLASS_PROPS[cls]
    if propList then
        for _, propName in ipairs(propList) do
            local okVal, val = pcall(function() return (inst :: any)[propName] end)
            if okVal and security.isExternalAsset(val) then
                local cleared = false
                if neutralize then
                    local okSet = pcall(function() (inst :: any)[propName] = "" end)
                    cleared = okSet
                end
                local okName, nm = pcall(function() return (inst :: any).Name end)
                local label = if okName then tostring(nm) else cls
                recordAssetViolation(ctx, label, propName, tostring(val), stage, cleared)
                if outList then
                    table.insert(outList, { path = label, property = propName, asset = tostring(val), neutralized = cleared })
                end
            end
        end
    end

    if FONT_CLASSES[cls] then
        local okFace, face = pcall(function() return (inst :: any).FontFace end)
        if okFace and face ~= nil then
            local okFam, fam = pcall(function() return (face :: any).Family end)
            if okFam and security.isExternalAsset(fam) then
                local cleared = false
                if neutralize and typeof(Enum) ~= "nil" then
                    cleared = pcall(function() (inst :: any).Font = Enum.Font.Gotham end)
                end
                local okName, nm = pcall(function() return (inst :: any).Name end)
                local label = if okName then tostring(nm) else cls
                recordAssetViolation(ctx, label, "FontFace", tostring(fam), stage, cleared)
                if outList then
                    table.insert(outList, { path = label, property = "FontFace", asset = tostring(fam), neutralized = cleared })
                end
            end
        end
    end
end

function security.auditAssets(root: Instance, ctx: SecurityContext?, neutralize: boolean?): { clean: boolean, count: number, violations: { any } }
    local violations: { any } = {}
    local doNeutralize = neutralize == true
    if isInstanceLike(root) then
        inspectInstanceAssets(root, ctx, doNeutralize, "audit", violations)
        local okDesc, descs = pcall(function() return (root :: any):GetDescendants() end)
        if okDesc and typeof(descs) == "table" then
            for _, d in ipairs(descs) do
                inspectInstanceAssets(d, ctx, doNeutralize, "audit", violations)
            end
        end
    end
    local remaining = 0
    for _, v in ipairs(violations) do
        if not v.neutralized then
            remaining += 1
        end
    end
    if ctx and ctx._diag then
        ctx._diag.assetAudit.clean = (remaining == 0)
    end
    return {
        clean = (remaining == 0),
        count = #violations,
        violations = violations,
    }
end

-- Layers 2 & 3: Dynamic DescendantAdded + targeted GetPropertyChangedSignal ONLY on asset-capable classes
function security.attachAssetGuard(root: Instance, ctx: SecurityContext, scope: any)
    if not ctx.zeroAsset or not isInstanceLike(root) then
        return
    end

    local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

    local function watchInstance(inst: Instance)
        if watched[inst] then return end
        local okCls, cls = pcall(function() return (inst :: any).ClassName end)
        if not okCls or typeof(cls) ~= "string" then return end

        -- Layer 2: audit immediately on arrival
        inspectInstanceAssets(inst, ctx, true, "descendant_added", nil)

        -- Layer 3: attach mutation watchers ONLY on asset-capable classes (0 watchers on Frame/TextLabel/etc.)
        local watchProps = MUTATION_WATCH_CLASSES[cls]
        if not watchProps then return end
        watched[inst] = true

        local clearing = false
        local conns: { any } = {}

        for _, propName in ipairs(watchProps) do
            local okSig, sig = pcall(function()
                return (inst :: any):GetPropertyChangedSignal(propName)
            end)
            if okSig and sig and typeof((sig :: any).Connect) == "function" then
                local c = (sig :: any):Connect(function()
                    if clearing then return end
                    local okVal, val = pcall(function() return (inst :: any)[propName] end)
                    if okVal and security.isExternalAsset(val) then
                        clearing = true
                        local okClear = pcall(function() (inst :: any)[propName] = "" end)
                        clearing = false
                        local okName, nm = pcall(function() return (inst :: any).Name end)
                        recordAssetViolation(ctx, if okName then tostring(nm) else cls, propName, tostring(val), "mutation", okClear)
                    end
                end)
                table.insert(conns, c)
                if scope and typeof(scope.add) == "function" then
                    scope:add(c)
                end
            end
        end

        -- Clean per-instance watchers automatically when the child is destroyed
        local okDest, destSig = pcall(function() return (inst :: any).Destroying end)
        if okDest and destSig and typeof((destSig :: any).Connect) == "function" then
            local dc
            dc = (destSig :: any):Connect(function()
                watched[inst] = nil
                if dc then pcall(function() dc:Disconnect() end) end
                for _, c in ipairs(conns) do
                    pcall(function() c:Disconnect() end)
                end
                table.clear(conns)
            end)
            if scope and typeof(scope.add) == "function" then
                scope:add(dc)
            end
        end
    end

    -- Scan any already-attached descendants
    local okDesc, descs = pcall(function() return (root :: any):GetDescendants() end)
    if okDesc and typeof(descs) == "table" then
        for _, d in ipairs(descs) do
            watchInstance(d)
        end
    end

    local okAdd, addSig = pcall(function() return (root :: any).DescendantAdded end)
    if okAdd and addSig and typeof((addSig :: any).Connect) == "function" then
        local conn = (addSig :: any):Connect(watchInstance)
        if scope and typeof(scope.add) == "function" then
            scope:add(conn)
        end
    end
end

-- Transactional Two-Phase Re-execution Registry (opaque non-fingerprinted host key)
local REGISTRY_KEY = "__s_reg_v2_9f4c"
local localSlotRegistry: { [string]: { token: number, destroy: (() -> ())?, gui: Instance? } } = {}
local txCounter = 0

local function getSlotRegistry(): { [string]: any }
    local genv, _ = getHostTables()
    if typeof(genv) == "table" then
        local ok, reg = pcall(function()
            if typeof(genv[REGISTRY_KEY]) ~= "table" then
                genv[REGISTRY_KEY] = {}
            end
            return genv[REGISTRY_KEY]
        end)
        if ok and typeof(reg) == "table" then
            return reg
        end
    end
    if typeof(_G) == "table" then
        local ok, reg = pcall(function()
            if typeof((_G :: any)[REGISTRY_KEY]) ~= "table" then
                (_G :: any)[REGISTRY_KEY] = {}
            end
            return (_G :: any)[REGISTRY_KEY]
        end)
        if ok and typeof(reg) == "table" then
            return reg
        end
    end
    return localSlotRegistry
end

function security.prepareSlot(ctx: SecurityContext): SlotTransaction
    txCounter += 1
    return {
        slotKey = ctx.slotKey,
        token = txCounter,
        policy = ctx.reexecutionPolicy,
        committed = false,
        aborted = false,
        ctx = ctx,
    }
end

-- Commits the new window into the slot FIRST, then cleanly disposes any prior window
function security.commitSlot(tx: SlotTransaction, handle: { destroy: () -> (), gui: Instance? })
    if tx.committed or tx.aborted then
        return
    end
    tx.committed = true
    if tx.policy ~= "replace" then
        return
    end

    local reg = getSlotRegistry()
    local previous = reg[tx.slotKey]
    reg[tx.slotKey] = {
        token = tx.token,
        destroy = handle.destroy,
        gui = handle.gui,
    }

    if previous and previous.token ~= tx.token then
        tx.ctx._diag.reexecution.replacedPrevious = true
        if typeof(previous.destroy) == "function" then
            pcall(previous.destroy)
        end
        if previous.gui and isInstanceLike(previous.gui) then
            pcall(function()
                if (previous.gui :: any).Parent ~= nil then
                    (previous.gui :: any):Destroy()
                end
            end)
        end
    end
end

function security.abortSlot(tx: SlotTransaction)
    if tx.aborted or tx.committed then
        return
    end
    tx.aborted = true
    -- Intentionally leaves any previous window in the slot untouched.
end

function security.releaseSlot(tx: SlotTransaction?)
    if not tx or tx.policy ~= "replace" then
        return
    end
    local reg = getSlotRegistry()
    local current = reg[tx.slotKey]
    if current and current.token == tx.token then
        reg[tx.slotKey] = nil
    end
end

-- Lifecycle-Only Respawn Persistence (NEVER remounts on arbitrary AncestryChanged)
function security.attachRespawnPersistence(
    screenGui: Instance,
    ctx: SecurityContext,
    scope: any,
    hooks: {
        isDestroyed: () -> boolean,
        isDetached: () -> boolean,
        onRecovered: (() -> ())?,
        onDestroyedExternally: (() -> ())?,
    }
)
    pcall(function() (screenGui :: any).ResetOnSpawn = false end)
    if not ctx.respawnPersist then
        return
    end

    local players = security.getService("Players")
    if not players then return end
    local okLp, localPlayer = pcall(function() return (players :: any).LocalPlayer end)
    if not okLp or not localPlayer then return end

    local remountInProgress = false

    local function attemptLifecycleRecovery(trigger: string, targetOverride: Instance?)
        if remountInProgress or hooks.isDestroyed() or hooks.isDetached() then
            return
        end
        -- Check whether screenGui is genuinely unparented or stranded in a replaced PlayerGui
        local okParent, curParent = pcall(function() return (screenGui :: any).Parent end)
        if not okParent then return end

        local needsRemount = (curParent == nil)
        if not needsRemount and targetOverride ~= nil and ctx.mountTier == "playergui" and curParent ~= targetOverride then
            needsRemount = true
        end
        if not needsRemount then
            return
        end

        -- Verify GUI is not permanently destroyed/Parent-locked before attempting remount
        remountInProgress = true
        local remountOk, remountResult = pcall(function()
            if targetOverride ~= nil and ctx.mountTier == "playergui" then
                (screenGui :: any).Parent = targetOverride
                return (screenGui :: any).Parent == targetOverride
            end
            local _, tier = security.mountGui(screenGui, ctx, nil)
            return tier ~= nil
        end)
        remountInProgress = false

        if remountOk and remountResult then
            ctx._diag.respawn.remountCount += 1
            pushBounded(ctx._diag.respawn.events, MAX_RESPAWN_EVENTS, {
                timestamp = os.clock(),
                trigger = trigger,
                tier = ctx.mountTier,
            })
            if hooks.onRecovered then
                pcall(hooks.onRecovered)
            end
        elseif not remountOk and tostring(remountResult):lower():find("locked", 1, true) then
            -- ScreenGui was permanently destroyed externally; transition cleanly to Destroy
            if hooks.onDestroyedExternally then
                pcall(hooks.onDestroyedExternally)
            end
        end
    end

    -- 1. CharacterAdded (primary Roblox respawn lifecycle event)
    local okCharSig, charAdded = pcall(function() return (localPlayer :: any).CharacterAdded end)
    if okCharSig and charAdded and typeof((charAdded :: any).Connect) == "function" then
        local conn = (charAdded :: any):Connect(function()
            attemptLifecycleRecovery("CharacterAdded", nil)
        end)
        if scope and typeof(scope.add) == "function" then
            scope:add(conn)
        end
    end

    -- 2. PlayerGui replacement on LocalPlayer.ChildAdded (only relevant if mounted on playergui tier)
    local okChildSig, childAdded = pcall(function() return (localPlayer :: any).ChildAdded end)
    if okChildSig and childAdded and typeof((childAdded :: any).Connect) == "function" then
        local conn = (childAdded :: any):Connect(function(child: Instance)
            if ctx.mountTier ~= "playergui" then return end
            local okIsPg, isPg = pcall(function()
                return (child :: any):IsA("PlayerGui") or (child :: any).Name == "PlayerGui"
            end)
            if okIsPg and isPg then
                attemptLifecycleRecovery("PlayerGuiReplaced", child)
            end
        end)
        if scope and typeof(scope.add) == "function" then
            scope:add(conn)
        end
    end
end

-- Environment & Hook Integrity Check (delegated to IntegrityEngine)
function security.checkEnvironmentIntegrity(): { ok: boolean, issues: { string }, limitations: { string }? }
    return integrityEngine.checkRuntime(security.getService)
end

local function attachV3Diagnostics(snap: { [string]: any }, caps: CapabilityReport)
    local unsupported: { string } = {}
    for k, entry in pairs(caps :: any) do
        if typeof(entry) == "table" and entry.validated == false then
            table.insert(unsupported, tostring(k))
        end
    end
    table.sort(unsupported)
    snap.securityVersion = security.VERSION
    snap.subuiVersion = "20.3"
    snap.networkPolicy = networkGuardian.getPolicyStatus()
    snap.storagePolicy = storageGuardian.getStatus()
    snap.policyViolations = trustEngine.getViolations()
    snap.unsupportedCapabilities = unsupported
    snap.limitations = integrityEngine.CLIENT_LIMITATIONS
end

-- Deep-cloned read-only diagnostics snapshots
function security.getDiagnostics(ctx: SecurityContext?): { [string]: any }
    if ctx and ctx._diag then
        local snap = deepClone(ctx._diag)
        snap.integrity = security.checkEnvironmentIntegrity()
        attachV3Diagnostics(snap, snap.capabilities or security.probeCapabilities(false))
        return snap
    end
    local caps = security.probeCapabilities(false)
    local resolved = security.resolveContext(nil, nil)
    local snap = deepClone(resolved._diag)
    snap.capabilities = deepClone(caps)
    snap.integrity = security.checkEnvironmentIntegrity()
    snap.recentFailures = deepClone(globalFailures)
    snap.totalGlobalFailures = globalFailureTotal
    attachV3Diagnostics(snap, caps)
    return snap
end

function security.getGlobalFailures(): { total: number, recent: { any } }
    return {
        total = globalFailureTotal,
        recent = deepClone(globalFailures),
    }
end

return security
