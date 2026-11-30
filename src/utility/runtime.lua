--!strict
-- src/utility/runtime.lua
-- Safe service wrappers, animation presets, 60fps frame throttling, and GUI parent fallbacks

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
runtime.CoreGui = safeGetService("CoreGui") :: CoreGui

-- One active tween per instance/property group. Roblox does not replace an
-- existing tween when a new one targets the same property, so keep ownership
-- here to prevent stale transitions from winning after rapid interaction.
local activeTweens: { [Instance]: { [string]: Tween } } = {}

function runtime.cancelTweens(inst: Instance, props: { [string]: any }?)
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
        return TweenInfo.new(duration, (Enum.EasingStyle :: any)[styleName], (Enum.EasingDirection :: any)[dirName])
    end
    return ({ Time = duration, EasingStyle = styleName, EasingDirection = dirName } :: any) :: TweenInfo
end

runtime.Presets = {
    Glide = makeTweenInfo(0.12, "Quad", "Out"),
    Fast = makeTweenInfo(0.12, "Quad", "Out"),
    Toggle = makeTweenInfo(0.14, "Quad", "Out"),
    Spring = makeTweenInfo(0.16, "Quint", "Out"),
    Smooth = makeTweenInfo(0.18, "Quad", "Out"),
}

function runtime.getLocalPlayer(): Player?
    if runtime.Players then
        return runtime.Players.LocalPlayer
    end
    return nil
end

function runtime.getGuiParent(): Instance
    if runtime.RunService and runtime.RunService:IsStudio() then
        local player = runtime.getLocalPlayer()
        if player then
            local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:FindFirstChild("PlayerGui")
            if playerGui then
                return playerGui
            end
        end
        if runtime.CoreGui then
            return runtime.CoreGui
        end
    end

    local gethuiGlobal = (getfenv() :: any)["gethui"]
    if typeof(gethuiGlobal) == "function" then
        local ok, container = pcall(gethuiGlobal)
        if ok and container and typeof(container) == "Instance" then
            return container
        end
    end

    if runtime.CoreGui then
        local testOk = pcall(function()
            local folder = Instance.new("Folder")
            folder.Parent = runtime.CoreGui
            folder:Destroy()
        end)
        if testOk then
            return runtime.CoreGui
        end
    end

    local player = runtime.getLocalPlayer()
    if player then
        local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:FindFirstChild("PlayerGui")
        if playerGui then
            return playerGui
        end
    end

    return game:GetService("Workspace")
end

function runtime.tween(
    inst: Instance,
    info: TweenInfo,
    props: { [string]: any },
    animated: boolean?
): Tween?
    runtime.cancelTweens(inst, props)
    if animated == false or not runtime.TweenService then
        for k, v in pairs(props) do
            (inst :: any)[k] = v
        end
        return nil
    end

    local tw = runtime.TweenService:Create(inst, info, props)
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
    tw:Play()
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
