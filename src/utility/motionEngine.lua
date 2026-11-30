--!strict
-- src/utility/motionEngine.lua
-- Centralized overlay slide+fade and scale+fade tween controller with cancellation tokens

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local motionEngine = {}

local function makeInfo(durationSec: number, isClosing: boolean?): TweenInfo
    if typeof(TweenInfo) == "table" and (TweenInfo :: any).new and typeof(Enum) ~= "nil" then
        return TweenInfo.new(
            durationSec,
            Enum.EasingStyle.Quad,
            if isClosing then Enum.EasingDirection.In else Enum.EasingDirection.Out
        )
    end
    return ({ Time = durationSec } :: any) :: TweenInfo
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
    getToken: () -> number
)
    runtime.cancelTweens(panel, { Position = true, BackgroundTransparency = true })
    if scaleObj then runtime.cancelTweens(scaleObj, { Scale = true }) end
    if not animated then
        panel.Position = targetPos
        panel.BackgroundTransparency = targetBgTrans
        if scaleObj then scaleObj.Scale = 1 end
        panel.Visible = true
        return
    end

    local info = makeInfo(durationSec, false)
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
    task.delay(durationSec + 0.02, function()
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
    getToken: () -> number
)
    runtime.cancelTweens(panel, { Position = true, BackgroundTransparency = true })
    if scaleObj then runtime.cancelTweens(scaleObj, { Scale = true }) end
    if not animated or not panel.Visible then
        panel.Visible = false
        onDone()
        return
    end

    local info = makeInfo(durationSec, true)
    if animType == "scale" and scaleObj then
        runtime.tween(scaleObj, info, { Scale = 0.98 }, true)
        runtime.tween(panel, info, { BackgroundTransparency = 1 }, true)
    else
        runtime.tween(panel, info, {
            Position = UDim2.fromOffset(panel.Position.X.Offset, panel.Position.Y.Offset - 6),
            BackgroundTransparency = 1,
        }, true)
    end

    task.delay(durationSec + 0.01, function()
        if getToken() == expectedToken then
            panel.Visible = false
            onDone()
        end
    end)
end

return motionEngine
