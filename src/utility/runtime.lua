--!strict
-- src/utility/runtime.lua
-- Safe service wrappers, animation presets, 60fps frame throttling, RichText escaping, and GUI parent resolution

local runtime = {}

local function safeGetService(serviceName: string): any
    local ok, service = pcall(function()
        return game:GetService(serviceName)
    end)
    return if ok then service else nil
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

-- Resolve optional host global once outside hot paths so Luau VM optimizations stay intact elsewhere.
local cachedGethui: (() -> any)? = nil
do
    local ok, fn = pcall(function()
        local env = getfenv() :: any
        if typeof(env) == "table" and typeof(env["gethui"]) == "function" then
            return env["gethui"]
        end
        return nil
    end)
    if ok and typeof(fn) == "function" then
        cachedGethui = fn
    end
end

local coreGuiWritable: boolean? = nil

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

local function canWriteCoreGui(): boolean
    if coreGuiWritable ~= nil then
        return coreGuiWritable
    end
    if not runtime.CoreGui then
        coreGuiWritable = false
        return false
    end
    local testOk = pcall(function()
        local folder = Instance.new("Folder")
        folder.Parent = runtime.CoreGui
        folder:Destroy()
    end)
    coreGuiWritable = testOk
    return testOk
end

function runtime.getGuiParent(preferredParent: Instance?): Instance
    if preferredParent and typeof(preferredParent) == "Instance" then
        return preferredParent
    end

    if runtime.RunService and runtime.RunService:IsStudio() then
        local player = runtime.getLocalPlayer()
        if player then
            local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:FindFirstChild("PlayerGui")
            if playerGui then
                return playerGui
            end
        end
        if canWriteCoreGui() then
            return runtime.CoreGui
        end
    end

    if cachedGethui then
        local ok, container = pcall(cachedGethui)
        if ok and container and typeof(container) == "Instance" then
            return container
        end
    end

    if canWriteCoreGui() then
        return runtime.CoreGui
    end

    local player = runtime.getLocalPlayer()
    if player then
        local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:FindFirstChild("PlayerGui")
        if not playerGui and typeof((player :: any).WaitForChild) == "function" then
            local okWait, waited = pcall(function()
                return player:WaitForChild("PlayerGui", 2)
            end)
            if okWait and waited then
                playerGui = waited
            end
        end
        if playerGui then
            return playerGui
        end
    end

    error("[SubUI] No supported GUI container (PlayerGui, CoreGui, or gethui) is available in this runtime environment.")
end

function runtime.tween(
    inst: Instance,
    info: TweenInfo,
    props: { [string]: any },
    animated: boolean?
): Tween?
    if not inst then return nil end
    runtime.cancelTweens(inst, props)
    if animated == false or not runtime.TweenService then
        for k, v in pairs(props) do
            pcall(function() (inst :: any)[k] = v end)
        end
        return nil
    end

    local okCreate, tw = pcall(function()
        return runtime.TweenService:Create(inst, info, props)
    end)
    if not okCreate or not tw then
        for k, v in pairs(props) do
            pcall(function() (inst :: any)[k] = v end)
        end
        return nil
    end

    local byProperty = activeTweens[inst] or {}
    activeTweens[inst] = byProperty
    for property in pairs(props) do
        byProperty[property] = tw
    end
    tw.Completed:Connect(function()
        local current = activeTweens[inst]
        if not current then return end
        for property in pairs(props) do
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
