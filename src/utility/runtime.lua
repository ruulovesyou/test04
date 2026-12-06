--!strict
-- src/utility/runtime.lua
-- Safe service wrappers, animation presets, 60fps frame throttling, RichText escaping, and GUI parent resolution

local runtime = {}

local function resolveHostFn(name: string): any
    local ok, fn = pcall(function()
        local env = getfenv() :: any
        if typeof(env) == "table" then
            if typeof(env[name]) == "function" then
                return env[name]
            end
            if typeof(env["getgenv"]) == "function" then
                local gOk, genv = pcall(env["getgenv"])
                if gOk and typeof(genv) == "table" and typeof(genv[name]) == "function" then
                    return genv[name]
                end
            end
        end
        return nil
    end)
    return if ok and typeof(fn) == "function" then fn else nil
end

local function readHostFlag(name: string): boolean?
    local ok, val = pcall(function()
        local env = getfenv() :: any
        if typeof(env) == "table" then
            if typeof(env["getgenv"]) == "function" then
                local gOk, genv = pcall(env["getgenv"])
                if gOk and typeof(genv) == "table" and typeof(genv[name]) == "boolean" then
                    return genv[name]
                end
            end
            if typeof(env[name]) == "boolean" then
                return env[name]
            end
        end
        if typeof(_G) == "table" and typeof((_G :: any)[name]) == "boolean" then
            return (_G :: any)[name]
        end
        return nil
    end)
    return if ok and typeof(val) == "boolean" then val else nil
end

local cachedCloneRef: ((any) -> any)? = resolveHostFn("cloneref")
local cachedGethui: (() -> any)? = resolveHostFn("gethui")
local cachedProtectGui: ((Instance) -> ())? = (function(): ((Instance) -> ())?
    local fn = resolveHostFn("protect_gui") or resolveHostFn("protectgui")
    if fn then return fn end
    local ok, synFn = pcall(function()
        local env = getfenv() :: any
        local synTbl = if typeof(env) == "table" then env["syn"] else nil
        if typeof(synTbl) == "table" and typeof(synTbl["protect_gui"]) == "function" then
            return synTbl["protect_gui"]
        end
        return nil
    end)
    return if ok and typeof(synFn) == "function" then synFn else nil
end)()

function runtime.cloneRef<T>(inst: T): T
    if inst ~= nil and cachedCloneRef then
        local ok, cloned = pcall(cachedCloneRef, inst)
        if ok and cloned ~= nil then
            return cloned
        end
    end
    return inst
end

local function safeGetService(serviceName: string): any
    local ok, service = pcall(function()
        return game:GetService(serviceName)
    end)
    if ok and service ~= nil then
        return runtime.cloneRef(service)
    end
    return nil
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

runtime._secureMode = nil :: boolean?
runtime._zeroAsset = nil :: boolean?
local scopedSecure: boolean? = nil
local scopedZeroAsset: boolean? = nil
local secureRoots: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local zeroAssetRoots: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

function runtime.setSecureMode(enabled: boolean?)
    runtime._secureMode = if enabled == nil then nil else (enabled == true)
end

function runtime.setZeroAsset(enabled: boolean?)
    runtime._zeroAsset = if enabled == nil then nil else (enabled == true)
end

function runtime.registerRootMode(root: Instance, secure: boolean, zeroAsset: boolean)
    if not root then return end
    if secure then secureRoots[root] = true end
    if zeroAsset or secure then zeroAssetRoots[root] = true end
end

local function hasRootFlag(inst: Instance?, map: { [Instance]: boolean }): boolean
    local cur = inst
    local hops = 0
    while cur and hops < 24 do
        if map[cur] then return true end
        cur = cur.Parent
        hops += 1
    end
    return false
end

function runtime.isSecureMode(explicitFlag: boolean?, contextInst: Instance?): boolean
    if typeof(explicitFlag) == "boolean" then
        return explicitFlag
    end
    if scopedSecure ~= nil then
        return scopedSecure
    end
    if contextInst and hasRootFlag(contextInst, secureRoots) then
        return true
    end
    if runtime._secureMode ~= nil then
        return runtime._secureMode
    end
    return readHostFlag("SecureMode") == true
end

function runtime.isZeroAsset(explicitFlag: boolean?, contextInst: Instance?): boolean
    if typeof(explicitFlag) == "boolean" then
        return explicitFlag
    end
    if scopedZeroAsset ~= nil then
        return scopedZeroAsset
    end
    if contextInst and hasRootFlag(contextInst, zeroAssetRoots) then
        return true
    end
    if runtime._zeroAsset ~= nil then
        return runtime._zeroAsset
    end
    if readHostFlag("ZeroAsset") == true or readHostFlag("ZeroAssetFootprint") == true then
        return true
    end
    return runtime.isSecureMode(nil, contextInst)
end

function runtime.withMode<T>(secure: boolean, zeroAsset: boolean, fn: () -> T): T
    local prevSec, prevZero = scopedSecure, scopedZeroAsset
    scopedSecure = secure
    scopedZeroAsset = zeroAsset or secure
    local ok, res = pcall(fn)
    scopedSecure = prevSec
    scopedZeroAsset = prevZero
    if not ok then
        error(res, 0)
    end
    return res
end

local RAND_CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local randCounter = 0

function runtime.randomName(length: number?): string
    local len = math.clamp(length or 16, 8, 32)
    randCounter += 1
    local hs = runtime.HttpService
    if hs and typeof((hs :: any).GenerateGUID) == "function" then
        local ok, guid = pcall(function()
            return hs:GenerateGUID(false)
        end)
        if ok and typeof(guid) == "string" and #guid >= len then
            local clean = guid:gsub("-", "")
            return clean:sub(1, len)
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

function runtime.protectGui(gui: Instance)
    if cachedProtectGui and gui then
        pcall(cachedProtectGui, gui)
    end
end

-- Weak keys prevent destroyed Instances from leaking if a tween is aborted without Completed firing.
local activeTweens: { [Instance]: { [string]: Tween } } = setmetatable({}, { __mode = "k" }) :: any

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
        for property, active in pairs(byProperty) do
            if active == tween then
                byProperty[property] = nil
            end
        end
        pcall(function() tween:Cancel() end)
    end

    if next(byProperty) == nil then
        activeTweens[inst] = nil
    end
end

local function makeTweenInfo(duration: number, styleName: string, dirName: string): TweenInfo
    if typeof(TweenInfo) == "table" and (TweenInfo :: any).new and typeof(Enum) ~= "nil" then
        local resolvedStyle = (Enum.EasingStyle :: any)[styleName]
            or (if styleName == "Expo" then (Enum.EasingStyle :: any).Exponential else nil)
            or Enum.EasingStyle.Quad
        local resolvedDir = (Enum.EasingDirection :: any)[dirName] or Enum.EasingDirection.Out
        return TweenInfo.new(duration, resolvedStyle, resolvedDir)
    end
    return ({ Time = duration, EasingStyle = styleName, EasingDirection = dirName } :: any) :: TweenInfo
end

runtime.makeTweenInfo = makeTweenInfo

runtime.Presets = {
    Glide = makeTweenInfo(0.12, "Quad", "Out"),
    Fast = makeTweenInfo(0.12, "Quad", "Out"),
    Toggle = makeTweenInfo(0.14, "Quad", "Out"),
    Spring = makeTweenInfo(0.16, "Quint", "Out"),
    Smooth = makeTweenInfo(0.18, "Quad", "Out"),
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

function runtime.getViewportSize(): Vector2
    local ok, viewport = pcall(function()
        local ws = runtime.Workspace or safeGetService("Workspace")
        local cam = ws and ws.CurrentCamera
        return if cam then cam.ViewportSize else nil
    end)
    if ok and viewport then
        return viewport
    end
    return Vector2.new(1920, 1080)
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

local function getPlayerGui(): Instance?
    local player = runtime.getLocalPlayer()
    if not player then return nil end
    local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:FindFirstChild("PlayerGui")
    if not playerGui and typeof((player :: any).WaitForChild) == "function" then
        local okWait, waited = pcall(function()
            return player:WaitForChild("PlayerGui", 2)
        end)
        if okWait and waited then
            playerGui = waited
        end
    end
    return playerGui
end

local function resolveCoreGuiTarget(secure: boolean): Instance?
    local cg = runtime.CoreGui
    if not cg then return nil end
    if secure then
        local okRg, rg = pcall(function()
            return cg:FindFirstChild("RobloxGui")
        end)
        if okRg and rg and typeof(rg) == "Instance" then
            return rg
        end
    end
    return cg
end

function runtime.getGuiParent(preferredParent: Instance?, secure: boolean?): Instance
    if preferredParent and typeof(preferredParent) == "Instance" then
        return preferredParent
    end

    local isSecure = runtime.isSecureMode(secure)

    if runtime.RunService and runtime.RunService:IsStudio() then
        local playerGui = getPlayerGui()
        if playerGui then
            return playerGui
        end
        if runtime.CoreGui then
            return runtime.CoreGui
        end
    end

    if cachedGethui then
        local ok, container = pcall(cachedGethui)
        if ok and container and typeof(container) == "Instance" then
            return container
        end
    end

    local cgTarget = resolveCoreGuiTarget(isSecure)
    if cgTarget then
        return cgTarget
    end

    local playerGui = getPlayerGui()
    if playerGui then
        return playerGui
    end

    error("[SubUI] No supported GUI container (PlayerGui, CoreGui, or gethui) is available in this runtime environment.")
end

-- Zero-probe secure GUI mounting: never spawns dummy CoreGui probe folders
function runtime.mountGui(gui: Instance, preferredParent: Instance?, secure: boolean?): Instance
    local isSecure = runtime.isSecureMode(secure)
    if preferredParent and typeof(preferredParent) == "Instance" then
        gui.Parent = preferredParent
        return preferredParent
    end

    if runtime.RunService and runtime.RunService:IsStudio() then
        local playerGui = getPlayerGui()
        if playerGui then
            gui.Parent = playerGui
            return playerGui
        end
    end

    if cachedGethui then
        local ok, container = pcall(cachedGethui)
        if ok and container and typeof(container) == "Instance" then
            local parentOk = pcall(function()
                gui.Parent = container
            end)
            if parentOk and gui.Parent == container then
                return container
            end
        end
    end

    local cgTarget = resolveCoreGuiTarget(isSecure)
    if cgTarget then
        runtime.protectGui(gui)
        local parentOk = pcall(function()
            gui.Parent = cgTarget
        end)
        if parentOk and gui.Parent == cgTarget then
            return cgTarget
        end
        if cgTarget ~= runtime.CoreGui and runtime.CoreGui then
            local fallbackOk = pcall(function()
                gui.Parent = runtime.CoreGui
            end)
            if fallbackOk and gui.Parent == runtime.CoreGui then
                return runtime.CoreGui
            end
        end
    end

    local playerGui = getPlayerGui()
    if playerGui then
        gui.Parent = playerGui
        return playerGui
    end

    error("[SubUI] No supported GUI container (PlayerGui, CoreGui, or gethui) is available in this runtime environment.")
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

function runtime.tween(
    inst: Instance,
    info: TweenInfo,
    props: { [string]: any },
    animated: boolean?
): Tween?
    if not inst then return nil end
    local targetProps = normalizeTweenProps(inst, props)
    runtime.cancelTweens(inst, targetProps)
    if animated == false or not runtime.TweenService then
        for k, v in pairs(targetProps) do
            pcall(function() (inst :: any)[k] = v end)
        end
        return nil
    end

    local okCreate, tw = pcall(function()
        return runtime.TweenService:Create(inst, info, targetProps)
    end)
    if not okCreate or not tw then
        for k, v in pairs(targetProps) do
            pcall(function() (inst :: any)[k] = v end)
        end
        return nil
    end

    local byProperty = activeTweens[inst] or {}
    activeTweens[inst] = byProperty
    for property in pairs(targetProps) do
        byProperty[property] = tw
    end
    tw.Completed:Connect(function()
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
    pcall(function() tw:Play() end)
    return tw
end

-- Coalesces high-frequency pointer updates (e.g. 1000Hz mice) to at most once per render frame
function runtime.frameThrottle(fn: (...any) -> ()): (...any) -> ()
    local rs = runtime.RunService
    local stepSignal = if rs then (rs :: any).RenderStepped or (rs :: any).Heartbeat else nil
    if not stepSignal then
        return fn
    end

    local scheduled = false
    local latestArgs: { any } = {}
    local argCount = 0

    return function(...: any)
        argCount = select("#", ...)
        for i = 1, argCount do
            latestArgs[i] = select(i, ...)
        end
        if scheduled then
            return
        end
        scheduled = true
        local conn: RBXScriptConnection
        conn = stepSignal:Connect(function()
            conn:Disconnect()
            scheduled = false
            fn(table.unpack(latestArgs, 1, argCount))
        end)
    end
end

return runtime
