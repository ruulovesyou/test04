--!strict
-- src/utility/runtime.lua
-- Safe service wrappers, environment detection, and GUI parent fallbacks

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
    if animated == false or not runtime.TweenService then
        for k, v in pairs(props) do
            (inst :: any)[k] = v
        end
        return nil
    end

    local tw = runtime.TweenService:Create(inst, info, props)
    tw:Play()
    return tw
end

return runtime
