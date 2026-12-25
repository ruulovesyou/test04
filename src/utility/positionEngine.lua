--!strict
-- src/utility/positionEngine.lua
-- Shared non-overlapping overlay positioning engine (UIScale, GuiInset, viewport bounds, anchor lifecycle)

local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local positionEngine = {}

export type PlacementMode = "adaptive_below" | "adaptive_right" | "right_aligned" | "below_left"

local function getViewportSize(): Vector2
    local ok, viewport = pcall(function()
        local ws = security.getService("Workspace")
        local cam = ws and ws.CurrentCamera
        return if cam then cam.ViewportSize else nil
    end)
    if ok and viewport and viewport.X > 1 and viewport.Y > 1 then
        return viewport
    end
    return Vector2.new(1920, 1080)
end

local function getGuiInsetTop(): number
    local ok, gs = pcall(function()
        return security.getService("GuiService")
    end)
    if ok and gs and typeof((gs :: any).GetGuiInset) == "function" then
        local okInset, tl = pcall(function()
            return (gs :: any):GetGuiInset()
        end)
        if okInset and tl then
            return tl.Y or 0
        end
    end
    return 0
end

local function fitVertical(top, bottom, floor, limit, gap, height, preferAbove): (number, number, "above" | "below")
    local above = math.max(0, top - gap - floor)
    local below = math.max(0, limit - bottom - gap)
    local useAbove = if preferAbove then above >= height or (below < height and above >= below)
        else below < height and (above >= height or above > below)
    local h = math.max(1, math.min(height, if useAbove then above else below))
    local y = if useAbove then top - gap - h else bottom + gap
    return math.clamp(y, floor, math.max(floor, limit - h)), h, if useAbove then "above" else "below"
end

function positionEngine.compute(
    overlayRoot: GuiObject,
    anchor: GuiObject,
    width: number,
    height: number,
    scale: number,
    gap: number,
    mode: PlacementMode?
): (number, number, number, number)
    local s = math.max(0.5, scale or 1)
    local rootPos = overlayRoot.AbsolutePosition
    local rootAbs = overlayRoot.AbsoluteSize
    local vp = getViewportSize()

    -- Fall back to viewport size if mock/headless root AbsoluteSize is zero
    local screenGui = overlayRoot:FindFirstAncestorOfClass("ScreenGui")
    local inset = if screenGui and not screenGui.IgnoreGuiInset then getGuiInsetTop() else 0
    local availableW = math.max(1, vp.X - math.max(0, rootPos.X))
    local availableH = math.max(1, vp.Y - inset - math.max(0, rootPos.Y))
    local rootW = math.min(if rootAbs.X > 0 then rootAbs.X else availableW, availableW) / s
    local rootH = math.min(if rootAbs.Y > 0 then rootAbs.Y else availableH, availableH) / s

    local aPos = anchor.AbsolutePosition
    local aSize = anchor.AbsoluteSize

    local relLeft = (aPos.X - rootPos.X) / s
    local relRight = (aPos.X + aSize.X - rootPos.X) / s
    local relTop = (aPos.Y - rootPos.Y) / s
    local relBottom = (aPos.Y + aSize.Y - rootPos.Y) / s

    local pad = math.min(10, math.max(0, (math.min(rootW, rootH) - 1) / 2))
    local topFloor = math.clamp((getGuiInsetTop() - inset - rootPos.Y) / s, pad, math.max(pad, rootH - pad - 1))
    local maxW = math.max(1, rootW - pad * 2)
    local w = math.max(1, math.min(width, maxW))
    local availableHeight = math.max(1, rootH - topFloor - pad)
    local maxH = availableHeight
    local h = math.max(1, math.min(height, maxH))
    local g = gap or 0

    local placement = mode or "adaptive_below"
    local x: number
    local y: number

    if placement == "right_aligned" then
        x = math.clamp(relRight - w, pad, math.max(pad, rootW - w - pad))
        y, h = fitVertical(relTop, relBottom, topFloor, rootH - pad, g, h, false)
    elseif placement == "below_left" then
        x = math.clamp(relLeft, pad, math.max(pad, rootW - w - pad))
        y, h = fitVertical(relTop, relBottom, topFloor, rootH - pad, g, h, false)
    elseif placement == "adaptive_right" then
        y = math.clamp(relTop, topFloor, math.max(topFloor, rootH - h - pad))
        if relRight + g + w <= rootW - pad then
            x = relRight + g
        elseif relLeft - g - w >= pad then
            x = relLeft - g - w
        else
            x = math.clamp(relLeft, pad, math.max(pad, rootW - w - pad))
            y, h = fitVertical(relTop, relBottom, topFloor, rootH - pad, g, h, false)
        end
    else
        -- adaptive_below (prefer below -> above -> right -> left)
        x = math.clamp(relLeft, pad, math.max(pad, rootW - w - pad))
        if relBottom + g + h <= rootH - pad then
            y = relBottom + g
        elseif relTop - g - h >= topFloor then
            y = relTop - g - h
        elseif relRight + math.max(8, g) + w <= rootW - pad then
            x = relRight + math.max(8, g)
            y = math.clamp(relTop, topFloor, math.max(topFloor, rootH - h - pad))
        elseif relLeft - math.max(8, g) - w >= pad then
            x = relLeft - math.max(8, g) - w
            y = math.clamp(relTop, topFloor, math.max(topFloor, rootH - h - pad))
        else
            y, h = fitVertical(relTop, relBottom, topFloor, rootH - pad, g, h, false)
        end
    end

    x = math.clamp(x, pad, math.max(pad, rootW - w - pad))
    y = math.clamp(y, topFloor, math.max(topFloor, rootH - h - pad))
    return math.round(x), math.round(y), math.round(w), math.round(h)
end

function positionEngine.computeSide(
    overlayRoot: GuiObject,
    anchor: GuiObject,
    width: number,
    height: number,
    scale: number,
    gap: number
): (number, number, number, number, "right" | "left" | "below" | "above")
    local s = math.max(0.5, scale or 1)
    local rootPos = overlayRoot.AbsolutePosition
    local rootAbs = overlayRoot.AbsoluteSize
    local vp = getViewportSize()

    local screenGui = overlayRoot:FindFirstAncestorOfClass("ScreenGui")
    local inset = if screenGui and not screenGui.IgnoreGuiInset then getGuiInsetTop() else 0
    local availableW = math.max(1, vp.X - math.max(0, rootPos.X))
    local availableH = math.max(1, vp.Y - inset - math.max(0, rootPos.Y))
    local rootW = math.min(if rootAbs.X > 0 then rootAbs.X else availableW, availableW) / s
    local rootH = math.min(if rootAbs.Y > 0 then rootAbs.Y else availableH, availableH) / s

    local aPos = anchor.AbsolutePosition
    local aSize = anchor.AbsoluteSize

    local relLeft = (aPos.X - rootPos.X) / s
    local relRight = (aPos.X + aSize.X - rootPos.X) / s
    local relTop = (aPos.Y - rootPos.Y) / s
    local relBottom = (aPos.Y + aSize.Y - rootPos.Y) / s

    local pad = math.min(10, math.max(0, (math.min(rootW, rootH) - 1) / 2))
    local topFloor = math.clamp((getGuiInsetTop() - inset - rootPos.Y) / s, pad, math.max(pad, rootH - pad - 1))
    local w = math.max(1, math.min(width, math.max(1, rootW - pad * 2)))
    local h = math.max(1, math.min(height, math.max(1, rootH - topFloor - pad)))
    local g = gap or 6

    local x: number
    local y = math.clamp(relTop - 4, topFloor, math.max(topFloor, rootH - h - pad))
    local side: "right" | "left" | "below" | "above" = "right"

    if relRight + g + w <= rootW - pad then
        x = relRight + g
        side = "right"
    elseif relLeft - g - w >= pad then
        x = relLeft - g - w
        side = "left"
    else
        x = math.clamp(relRight - w, pad, math.max(pad, rootW - w - pad))
        y, h, side = fitVertical(relTop, relBottom, topFloor, rootH - pad, g, h, false)
    end

    x = math.clamp(x, pad, math.max(pad, rootW - w - pad))
    y = math.clamp(y, topFloor, math.max(topFloor, rootH - h - pad))
    return math.round(x), math.round(y), math.round(w), math.round(h), side
end

function positionEngine.computeAnchored(
    overlayRoot: GuiObject,
    anchor: GuiObject,
    width: number,
    height: number,
    scale: number,
    gap: number,
    preferred: ("below" | "above")?
): (number, number, number, number, "below" | "above", number)
    local s = math.max(0.5, scale or 1)
    local rootPos = overlayRoot.AbsolutePosition
    local rootAbs = overlayRoot.AbsoluteSize
    local vp = getViewportSize()

    local screenGui = overlayRoot:FindFirstAncestorOfClass("ScreenGui")
    local inset = if screenGui and not screenGui.IgnoreGuiInset then getGuiInsetTop() else 0
    local availableW = math.max(1, vp.X - math.max(0, rootPos.X))
    local availableH = math.max(1, vp.Y - inset - math.max(0, rootPos.Y))
    local rootW = math.min(if rootAbs.X > 0 then rootAbs.X else availableW, availableW) / s
    local rootH = math.min(if rootAbs.Y > 0 then rootAbs.Y else availableH, availableH) / s

    local aPos = anchor.AbsolutePosition
    local aSize = anchor.AbsoluteSize
    local relLeft = (aPos.X - rootPos.X) / s
    local relTop = (aPos.Y - rootPos.Y) / s
    local relBottom = (aPos.Y + aSize.Y - rootPos.Y) / s
    local anchorCenterX = (aPos.X + aSize.X * 0.5 - rootPos.X) / s

    local pad = math.min(10, math.max(0, (math.min(rootW, rootH) - 1) / 2))
    local topFloor = math.clamp((getGuiInsetTop() - inset - rootPos.Y) / s, pad, math.max(pad, rootH - pad - 1))
    local w = math.max(1, math.min(width, math.max(1, rootW - pad * 2)))
    local h = math.max(1, math.min(height, math.max(1, rootH - topFloor - pad)))
    local g = gap or 6

    local x = math.clamp(anchorCenterX - w * 0.5, pad, math.max(pad, rootW - w - pad))
    local side: "below" | "above" = preferred or "below"
    local y: number

    y, h, side = fitVertical(relTop, relBottom, topFloor, rootH - pad, g, h, side == "above")

    local arrowRelX = math.clamp(anchorCenterX - x, 10, math.max(10, w - 10))
    return math.round(x), math.round(y), math.round(w), math.round(h), side, math.round(arrowRelX)
end

function positionEngine.bindAnchorLifecycle(
    anchor: GuiObject,
    onReposition: () -> (),
    onInvalid: () -> (),
    root: GuiObject?,
    scaleObj: UIScale?,
    watchRoot: GuiObject?
): () -> ()
    local conns: { RBXScriptConnection } = {}
    local active = true

    local visibility = {}
    local function disconnect(list)
        for _, c in ipairs(list) do c:Disconnect() end
        table.clear(list)
    end
    local function cleanup()
        active = false
        disconnect(visibility)
        disconnect(conns)
    end
    local function safeReposition()
        if not active then return end
        if not anchor or not anchor.Parent then
            cleanup()
            onInvalid()
            return
        end
        local ancestor: Instance? = anchor
        while ancestor do
            if (ancestor:IsA("GuiObject") and not ancestor.Visible)
                or (ancestor:IsA("ScreenGui") and ancestor.Enabled == false) then
                cleanup()
                onInvalid()
                return
            end
            ancestor = ancestor.Parent
        end
        onReposition()
    end

    local scheduled = false
    local function requestReposition()
        if scheduled or not active then return end
        scheduled = true
        task.defer(function()
            scheduled = false
            safeReposition()
        end)
    end
    table.insert(conns, anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(requestReposition))
    table.insert(conns, anchor:GetPropertyChangedSignal("AbsoluteSize"):Connect(requestReposition))
    local function bindVisibility()
        disconnect(visibility)
        local ancestor: Instance? = anchor
        while ancestor do
            local key = if ancestor:IsA("GuiObject") then "Visible" elseif ancestor:IsA("ScreenGui") then "Enabled" else nil
            if key then
                table.insert(visibility, ancestor:GetPropertyChangedSignal(key):Connect(safeReposition))
            end
            ancestor = ancestor.Parent
        end
    end
    bindVisibility()
    if root then
        table.insert(conns, root:GetPropertyChangedSignal("AbsolutePosition"):Connect(requestReposition))
        table.insert(conns, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(requestReposition))
    end
    if watchRoot then
        table.insert(conns, watchRoot:GetPropertyChangedSignal("AbsolutePosition"):Connect(requestReposition))
        table.insert(conns, watchRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(requestReposition))
    end
    if scaleObj then
        table.insert(conns, scaleObj:GetPropertyChangedSignal("Scale"):Connect(requestReposition))
    end
    if typeof((anchor :: any).AncestryChanged) ~= "nil" then
        table.insert(conns, (anchor :: any).AncestryChanged:Connect(function()
            if not active then return end
            bindVisibility()
            safeReposition()
        end))
    end

    return cleanup
end

return positionEngine
