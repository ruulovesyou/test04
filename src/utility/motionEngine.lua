--!strict
-- src/utility/motionEngine.lua
-- Centralized overlay slide+fade and scale+fade tween controller with cancellation tokens

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local motionEngine = {}
motionEngine.MODAL_DURATION = 0.44

-- Internal interaction policy. These values are intentionally not public API;
-- every caller still gates motion through the window's existing Animations setting.
local PRESET_DURATIONS = {
    WindowOpen = 0.44,
    WindowClose = 0.44,
    MinimizeRestore = 0.32,
    TabSwitch = 0.24,
    DropdownReveal = 0.22,
    GroupReflow = 0.28,
    ToggleSpring = 0.22,
    ButtonPress = 0.16,
    Modal = 0.44,
    ContextMenu = 0.18,
    Tooltip = 0.16,
    Sidebar = 0.30,
    Hover = 0.12,
    DockSnap = 0.32,
    NotificationEnter = 0.44,
    NotificationExit = 0.24,
    SliderFill = 0.10,
    PriorityReorder = 0.24,
}

function motionEngine.duration(name: string): number
    return PRESET_DURATIONS[name] or motionEngine.MODAL_DURATION
end

-- Weak-key cache of resting transparencies captured per transition so state changes aren't frozen
local restingCache: { [Instance]: { bg: number?, txt: number?, img: number? } } = setmetatable({}, { __mode = "k" }) :: any
local activeFades: { [Instance]: boolean | Tween } = setmetatable({}, { __mode = "k" }) :: any

local function snapshotResting(obj: Instance)
    local fade = activeFades[obj]
    if fade and (fade == true or runtime.isTweenActive(obj, fade :: Tween)) and restingCache[obj] then
        return restingCache[obj]
    end
    activeFades[obj] = nil
    local entry: { bg: number?, txt: number?, img: number? } = {}
    if obj:IsA("GuiObject") then
        local bg = (obj :: any).BackgroundTransparency
        if typeof(bg) == "number" then entry.bg = bg end
    end
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        local txt = (obj :: any).TextTransparency
        if typeof(txt) == "number" then entry.txt = txt end
    end
    if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
        local img = (obj :: any).ImageTransparency
        if typeof(img) == "number" then entry.img = img end
    end
    restingCache[obj] = entry
    return entry
end

local function walkVisibleDescendants(root: Instance, fn: (GuiObject) -> ())
    if typeof((root :: any).GetChildren) ~= "function" then return end
    for _, child in ipairs(root:GetChildren()) do
        if child:IsA("GuiObject") then
            if child.Visible then
                fn(child)
                walkVisibleDescendants(child, fn)
            end
        end
    end
end

local function tweenSubtreeOpacity(panel: GuiObject, fadeIn: boolean, info: TweenInfo, animated: boolean)
    walkVisibleDescendants(panel, function(desc: GuiObject)
        local rest = snapshotResting(desc)
        local startHidden = fadeIn and animated and not activeFades[desc]
        local props: { [string]: any } = {}
        if rest.bg ~= nil and rest.bg < 1 then
            if startHidden then (desc :: any).BackgroundTransparency = 1 end
            props.BackgroundTransparency = if fadeIn then rest.bg else 1
        end
        if rest.txt ~= nil and rest.txt < 1 then
            if startHidden then (desc :: any).TextTransparency = 1 end
            props.TextTransparency = if fadeIn then rest.txt else 1
        end
        if rest.img ~= nil and rest.img < 1 then
            if startHidden then (desc :: any).ImageTransparency = 1 end
            props.ImageTransparency = if fadeIn then rest.img else 1
        end
        if next(props) ~= nil then
            -- Mark active before runtime.tween so any synchronous Completed from
            -- a cancelled prior tween cannot clear restingCache.
            activeFades[desc] = true
            local tween = runtime.tween(desc, info, props, animated)
            if tween then
                activeFades[desc] = tween
                tween.Completed:Connect(function()
                    if activeFades[desc] == tween then
                        if fadeIn then
                            activeFades[desc] = nil
                            restingCache[desc] = nil
                        else
                            activeFades[desc] = true
                        end
                    end
                end)
            else
                activeFades[desc] = nil
                if fadeIn then
                    restingCache[desc] = nil
                end
            end
        end
    end)
end

function motionEngine.cancelFadeTree(panel: GuiObject)
    if next(activeFades) == nil then return end
    if typeof((panel :: any).GetDescendants) ~= "function" then return end
    for _, desc in ipairs(panel:GetDescendants()) do
        if activeFades[desc] then
            local fade = activeFades[desc]
            activeFades[desc] = nil
            if fade ~= true then
                pcall(function() (fade :: Tween):Cancel() end)
            end
            runtime.cancelTweens(desc)
            local rest = restingCache[desc]
            restingCache[desc] = nil
            if rest and desc:IsA("GuiObject") then
                if rest.bg ~= nil then (desc :: any).BackgroundTransparency = rest.bg end
                if rest.txt ~= nil then (desc :: any).TextTransparency = rest.txt end
                if rest.img ~= nil then (desc :: any).ImageTransparency = rest.img end
            end
        end
    end
end

local tweenInfoCache: { [string]: TweenInfo } = {}

local function makeInfo(durationSec: number, isClosing: boolean?, easingStyle: any?, easingDirection: any?): TweenInfo
    local dirEnum = easingDirection or (if typeof(Enum) ~= "nil" then (if isClosing then Enum.EasingDirection.In else Enum.EasingDirection.Out) else (if isClosing then "In" else "Out"))
    local styleEnum = easingStyle or (if typeof(Enum) ~= "nil" then Enum.EasingStyle.Quad else "Quad")
    local cacheKey = string.format("%.4f|%s|%s", durationSec, tostring(styleEnum), tostring(dirEnum))
    local cached = tweenInfoCache[cacheKey]
    if cached then return cached end
    local info: TweenInfo
    if typeof(TweenInfo) == "table" and (TweenInfo :: any).new and typeof(Enum) ~= "nil" then
        info = TweenInfo.new(durationSec, styleEnum, dirEnum)
    else
        info = ({ Time = durationSec } :: any) :: TweenInfo
    end
    tweenInfoCache[cacheKey] = info
    return info
end

local function makeSineInfo(durationSec: number): TweenInfo
    local cacheKey = string.format("%.4f|Sine|InOut", durationSec)
    local cached = tweenInfoCache[cacheKey]
    if cached then return cached end
    local info: TweenInfo
    if typeof(TweenInfo) == "table" and (TweenInfo :: any).new and typeof(Enum) ~= "nil" then
        info = TweenInfo.new(durationSec, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    else
        info = ({ Time = durationSec, EasingStyle = "Sine", EasingDirection = "InOut" } :: any) :: TweenInfo
    end
    tweenInfoCache[cacheKey] = info
    return info
end

local activeDelays: { [Instance]: { handle: any, destConn: RBXScriptConnection? } } = setmetatable({}, { __mode = "k" }) :: any

function motionEngine.cancel(panel: Instance?)
    if not panel then return end
    local entry = activeDelays[panel]
    if not entry then return end
    activeDelays[panel] = nil
    if entry.destConn then
        pcall(function() entry.destConn:Disconnect() end)
    end
    if entry.handle ~= nil and task and typeof((task :: any).cancel) == "function" then
        pcall((task :: any).cancel, entry.handle)
    end
end

local function schedulePanelDelay(panel: Instance, delaySec: number, fn: () -> ())
    motionEngine.cancel(panel)
    local entry: { handle: any, destConn: RBXScriptConnection? } = { handle = nil, destConn = nil }
    activeDelays[panel] = entry
    if typeof((panel :: any).Destroying) ~= "nil" then
        entry.destConn = (panel :: any).Destroying:Connect(function()
            if activeDelays[panel] == entry then
                motionEngine.cancel(panel)
            end
        end)
    end
    entry.handle = task.delay(delaySec, function()
        if activeDelays[panel] ~= entry then return end
        activeDelays[panel] = nil
        if entry.destConn then
            pcall(function() entry.destConn:Disconnect() end)
        end
        fn()
    end)
end

function motionEngine.open(
    panel: GuiObject,
    scaleObj: UIScale?,
    animType: "slide" | "scale",
    durationSec: number,
    targetPos: UDim2,
    targetBgTrans: number,
    animated: boolean,
    expectedToken: number,
    getToken: () -> number,
    easingStyle: any?,
    easingDirection: any?
)
    motionEngine.cancel(panel)
    runtime.cancelTweens(panel, { Position = true, BackgroundTransparency = true })
    if scaleObj then runtime.cancelTweens(scaleObj, { Scale = true }) end
    if not animated then
        panel.Position = targetPos
        panel.BackgroundTransparency = targetBgTrans
        if scaleObj then scaleObj.Scale = 1 end
        panel.Visible = true
        return
    end

    local info = makeInfo(durationSec, false, easingStyle, easingDirection)
    if animType == "scale" and scaleObj then
        scaleObj.Scale = 0.98
        panel.Position = targetPos
        panel.BackgroundTransparency = 1
        panel.Visible = true
        runtime.tween(scaleObj, info, { Scale = 1 }, true)
        runtime.tween(panel, info, { BackgroundTransparency = targetBgTrans }, true)
    else
        if scaleObj then scaleObj.Scale = 1 end
        panel.Position = UDim2.fromOffset(targetPos.X.Offset, targetPos.Y.Offset - 6)
        panel.BackgroundTransparency = 1
        panel.Visible = true
        runtime.tween(panel, info, {
            Position = targetPos,
            BackgroundTransparency = targetBgTrans,
        }, true)
    end

    -- Guarded post-tween state lock
    schedulePanelDelay(panel, runtime.adaptDuration(durationSec) + 0.02, function()
        if getToken() == expectedToken and panel.Parent then
            panel.Position = targetPos
            panel.BackgroundTransparency = targetBgTrans
            if scaleObj then scaleObj.Scale = 1 end
        end
    end)
end

function motionEngine.close(
    panel: GuiObject,
    scaleObj: UIScale?,
    animType: "slide" | "scale",
    durationSec: number,
    animated: boolean,
    onDone: () -> (),
    expectedToken: number,
    getToken: () -> number,
    easingStyle: any?,
    easingDirection: any?
)
    motionEngine.cancel(panel)
    runtime.cancelTweens(panel, { Position = true, BackgroundTransparency = true })
    if scaleObj then runtime.cancelTweens(scaleObj, { Scale = true }) end
    if not animated or not panel.Visible then
        panel.Visible = false
        onDone()
        return
    end

    local info = makeInfo(durationSec, true, easingStyle, easingDirection)
    if animType == "scale" and scaleObj then
        runtime.tween(scaleObj, info, { Scale = 0.98 }, true)
        runtime.tween(panel, info, { BackgroundTransparency = 1 }, true)
    else
        runtime.tween(panel, info, {
            Position = UDim2.fromOffset(panel.Position.X.Offset, panel.Position.Y.Offset - 6),
            BackgroundTransparency = 1,
        }, true)
    end

    schedulePanelDelay(panel, runtime.adaptDuration(durationSec) + 0.01, function()
        if getToken() == expectedToken then
            panel.Visible = false
            onDone()
        end
    end)
end

function motionEngine.openScaleFade(
    panel: GuiObject,
    scaleObj: UIScale?,
    targetBgTrans: number,
    animated: boolean,
    expectedToken: number,
    getToken: () -> number,
    durationSec: number?,
    easingStyle: any?,
    easingDirection: any?
)
    local dur = durationSec or motionEngine.duration("Modal")
    motionEngine.cancel(panel)
    runtime.cancelTweens(panel, { BackgroundTransparency = true })
    if scaleObj then runtime.cancelTweens(scaleObj, { Scale = true }) end

    if not animated then
        panel.BackgroundTransparency = targetBgTrans
        if scaleObj then scaleObj.Scale = 1 end
        tweenSubtreeOpacity(panel, true, makeSineInfo(dur), false)
        panel.Visible = true
        return
    end

    local info = if easingStyle or easingDirection
        then makeInfo(dur, false, easingStyle, easingDirection)
        else makeSineInfo(dur)

    if scaleObj then scaleObj.Scale = 0.96 end
    panel.BackgroundTransparency = 1
    tweenSubtreeOpacity(panel, true, info, true)
    panel.Visible = true

    if scaleObj then
        runtime.tween(scaleObj, info, { Scale = 1 }, true)
    end
    runtime.tween(panel, info, { BackgroundTransparency = targetBgTrans }, true)

    schedulePanelDelay(panel, runtime.adaptDuration(dur) + 0.02, function()
        if getToken() == expectedToken and panel.Parent then
            panel.BackgroundTransparency = targetBgTrans
            if scaleObj then scaleObj.Scale = 1 end
        end
    end)
end

function motionEngine.closeScaleFade(
    panel: GuiObject,
    scaleObj: UIScale?,
    animated: boolean,
    onDone: () -> (),
    expectedToken: number,
    getToken: () -> number,
    durationSec: number?,
    easingStyle: any?,
    easingDirection: any?
)
    local dur = durationSec or motionEngine.duration("Modal")
    motionEngine.cancel(panel)
    runtime.cancelTweens(panel, { BackgroundTransparency = true })
    if scaleObj then runtime.cancelTweens(scaleObj, { Scale = true }) end

    if not animated or not panel.Visible then
        panel.Visible = false
        if scaleObj then scaleObj.Scale = 1 end
        tweenSubtreeOpacity(panel, true, makeSineInfo(dur), false)
        onDone()
        return
    end

    local info = if easingStyle or easingDirection
        then makeInfo(dur, true, easingStyle, easingDirection)
        else makeSineInfo(dur)

    if scaleObj then
        runtime.tween(scaleObj, info, { Scale = 0.96 }, true)
    end
    runtime.tween(panel, info, { BackgroundTransparency = 1 }, true)
    tweenSubtreeOpacity(panel, false, info, true)

    schedulePanelDelay(panel, runtime.adaptDuration(dur) + 0.02, function()
        if getToken() == expectedToken then
            panel.Visible = false
            motionEngine.cancelFadeTree(panel)
            onDone()
        end
    end)
end

return motionEngine
