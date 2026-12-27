--!strict
-- src/utility/instance.lua
-- Helper functions for Roblox UI instances, styling, and sizing

local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local instance = {}

-- Weak-keyed state avoids attaching fingerprinted "SubUI*" attributes to Roblox Instances
local blockedStates: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local disabledStates: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local blockedWatchers: { [Instance]: { () -> () } } = setmetatable({}, { __mode = "k" }) :: any
local roleRegistry: { [Instance]: { [string]: Instance } } = setmetatable({}, { __mode = "k" }) :: any

function instance.setRole(owner: Instance?, role: string, target: Instance?)
    if not owner or not target then return end
    local map = roleRegistry[owner]
    if not map then
        map = setmetatable({}, { __mode = "v" }) :: any
        roleRegistry[owner] = map
    end
    map[role] = target
end

function instance.getRole(owner: Instance?, role: string): Instance?
    if not owner then return nil end
    local map = roleRegistry[owner]
    return if map then map[role] else nil
end

local function onBlockedChanged(target: Instance, fn: () -> ()): () -> ()
    local list = blockedWatchers[target]
    if not list then
        list = {}
        blockedWatchers[target] = list
    end
    table.insert(list, fn)
    return function()
        local cur = blockedWatchers[target]
        if not cur then return end
        local idx = table.find(cur, fn)
        if idx then table.remove(cur, idx) end
        if #cur == 0 then blockedWatchers[target] = nil end
    end
end

function instance.setDisabled(target: Instance?, disabled: boolean?)
    if not target then return end
    local state = (disabled == true)
    if target:IsA("GuiObject") then pcall(function() target.Interactable = not state end) end
    disabledStates[target] = if state then true else nil
end

function instance.setBlocked(target: Instance?, blocked: boolean?)
    if not target then return end
    local state = (blocked == true)
    blockedStates[target] = if state then true else nil
    local list = blockedWatchers[target]
    if list then
        for _, fn in ipairs(table.clone(list)) do
            pcall(fn)
        end
    end
end

-- Own external subscriptions with the UI that consumes them.
-- Coalesces to a single Destroying connection per owner while preserving FIFO order and error isolation.
local ownedBuckets: { [Instance]: { any } } = setmetatable({}, { __mode = "k" }) :: any

local function runOwnedCleanup(resource: any)
    if typeof(resource) == "function" then
        pcall(resource)
    else
        pcall(function() resource:Disconnect() end)
    end
end

function instance.own(owner: Instance, resource: any): any
    if not owner or resource == nil then return resource end
    local bucket = ownedBuckets[owner]
    if not bucket then
        bucket = {}
        ownedBuckets[owner] = bucket
        owner.Destroying:Connect(function()
            local list = ownedBuckets[owner]
            ownedBuckets[owner] = nil
            if not list then return end
            for i = 1, #list do
                runOwnedCleanup(list[i])
            end
        end)
    end
    table.insert(bucket, resource)
    return resource
end

function instance.isActuallyVisible(target: Instance): boolean
    local current: Instance? = target
    while current do
        if current:IsA("GuiObject") then
            if not current.Visible then return false end
        elseif current:IsA("LayerCollector") then
            if not current.Enabled then return false end
        end
        current = current.Parent
    end
    return target.Parent ~= nil
end

-- Attach temporary ancestor visibility/ancestry watchers strictly for the duration of an active gesture.
function instance.watchGestureVisibility(target: GuiObject, onHide: () -> ()): () -> ()
    local conns: { RBXScriptConnection } = {}
    local active = true
    local function disconnectAll()
        if not active then return end
        active = false
        for _, c in ipairs(conns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(conns)
    end
    local function check()
        if not active then return end
        if not instance.isActuallyVisible(target) then
            disconnectAll()
            pcall(onHide)
        end
    end
    local current: Instance? = target
    while current do
        if current:IsA("GuiObject") then
            table.insert(conns, current:GetPropertyChangedSignal("Visible"):Connect(check))
        elseif current:IsA("LayerCollector") then
            table.insert(conns, current:GetPropertyChangedSignal("Enabled"):Connect(check))
        end
        current = current.Parent
    end
    table.insert(conns, target.AncestryChanged:Connect(check))
    return disconnectAll
end

function instance.watch(owner: Instance, signal: any, callback: (...any) -> ()): any
    return instance.own(owner, signal:Connect(callback))
end

local function readInteractable(obj) return obj.Interactable end

function instance.isInteractive(target: GuiObject): boolean
    local current: Instance? = target
    while current do
        if blockedStates[current] or disabledStates[current] then return false end
        if current:IsA("GuiObject") then
            if not current.Visible then return false end
            local supported, enabled = pcall(readInteractable, current)
            if supported and enabled == false then return false end
        elseif current:IsA("ScreenGui") and current.Enabled == false then
            return false
        end
        current = current.Parent
    end
    return target.Parent ~= nil
end

function instance.hex(hexStr: string): Color3
    local clean = hexStr:gsub("#", "")
    if #clean == 3 then
        local r = clean:sub(1, 1)
        local g = clean:sub(2, 2)
        local b = clean:sub(3, 3)
        clean = r .. r .. g .. g .. b .. b
    end
    if #clean ~= 6 then
        return Color3.fromRGB(255, 255, 255)
    end
    local r = tonumber(clean:sub(1, 2), 16) or 255
    local g = tonumber(clean:sub(3, 4), 16) or 255
    local b = tonumber(clean:sub(5, 6), 16) or 255
    return Color3.fromRGB(r, g, b)
end

-- Record only roots created by this renderer on this thread. An error
-- must never remove siblings added by another component or a yielding task.
local builds = setmetatable({}, {__mode = "k"})
function instance.beginConstruction(parent)
    local thread = coroutine.running()
    local previous = builds[thread]
    local roots = {}
    builds[thread] = {parent = parent, roots = roots}
    return function(success)
        builds[thread] = previous
        if not success then
            for i = #roots, 1, -1 do pcall(function() roots[i]:Destroy() end) end
        end
    end
end

local NON_GUI_CLASSES: { [string]: boolean } = {
    UICorner = true, UIPadding = true, UIStroke = true, UIListLayout = true,
    UIGridLayout = true, UIScale = true, UIGradient = true, UISizeConstraint = true,
    UIAspectRatioConstraint = true, Folder = true, ScreenGui = true,
}

local KNOWN_GUI_CLASSES: { [string]: boolean } = {
    Frame = true, TextLabel = true, TextButton = true, TextBox = true,
    ImageLabel = true, ImageButton = true, ScrollingFrame = true, CanvasGroup = true,
}

function instance.create(className: string, props: { [string]: any }?, children: { Instance }?): Instance
    local inst = Instance.new(className)
    if KNOWN_GUI_CLASSES[className] or (not NON_GUI_CLASSES[className] and inst:IsA("GuiObject")) then
        inst.BorderSizePixel = 0
    end
    if className == "TextBox" then
        inst.Active = true
        inst.ClearTextOnFocus = false
        inst.TextEditable = true
        pcall(function() inst.Interactable = true end)
    end
    local deferredParent: Instance? = nil
    local effectiveProps = if props then security.sanitizeCreateProps(className, props, props.Parent, true) else nil
    inst.Name = security.randomName(12)

    if effectiveProps then
        for k, v in pairs(effectiveProps) do
            if k == "Parent" then
                deferredParent = v
            elseif k ~= "Name" then
                (inst :: any)[k] = v
            end
        end
    end

    if children then
        for _, child in ipairs(children) do
            child.Parent = inst
        end
    end

    if deferredParent then
        local build = builds[coroutine.running()]
        if build and build.parent == deferredParent then table.insert(build.roots, inst) end
        inst.Parent = deferredParent
    end

    return inst
end

function instance.corner(parent: Instance, radius: (UDim | number)?): UICorner
    local r = if typeof(radius) == "number" then UDim.new(0, radius) else (radius or UDim.new(0, 4))
    return instance.create("UICorner", {
        CornerRadius = r,
        Parent = parent,
    }) :: UICorner
end

function instance.padding(parent: Instance, top: number?, right: number?, bottom: number?, left: number?): UIPadding
    local pTop = top or 0
    local pRight = right or pTop
    local pBottom = bottom or pTop
    local pLeft = left or pRight

    return instance.create("UIPadding", {
        PaddingTop = UDim.new(0, pTop),
        PaddingRight = UDim.new(0, pRight),
        PaddingBottom = UDim.new(0, pBottom),
        PaddingLeft = UDim.new(0, pLeft),
        Parent = parent,
    }) :: UIPadding
end

function instance.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
    return instance.create("UIStroke", {
        Color = color or Color3.fromRGB(50, 50, 50),
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    }) :: UIStroke
end

function instance.list(parent: Instance, props: { [string]: any }?): UIListLayout
    local wrapsVal: boolean? = nil
    local p = {
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
        Padding = UDim.new(0, 4),
        Parent = parent,
    }
    if props then
        for k, v in pairs(props) do
            if k == "Wraps" then
                wrapsVal = v == true
            else
                p[k] = v
            end
        end
    end
    local layout = instance.create("UIListLayout", p) :: UIListLayout
    if wrapsVal ~= nil then
        pcall(function() (layout :: any).Wraps = wrapsVal end)
    end
    return layout
end

local HOVER_TWEEN: TweenInfo? = nil
local ROW_HOVER_TWEEN: TweenInfo? = nil
local PRESS_DOWN_TWEEN: TweenInfo? = nil
local PRESS_UP_TWEEN: TweenInfo? = nil

local function getHoverTween(): TweenInfo
    if not HOVER_TWEEN then
        HOVER_TWEEN = TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end
    return HOVER_TWEEN :: TweenInfo
end

local function getRowHoverTween(): TweenInfo
    if not ROW_HOVER_TWEEN then
        ROW_HOVER_TWEEN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end
    return ROW_HOVER_TWEEN :: TweenInfo
end

local function getPressDownTween(): TweenInfo
    if not PRESS_DOWN_TWEEN then
        PRESS_DOWN_TWEEN = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end
    return PRESS_DOWN_TWEEN :: TweenInfo
end

local function getPressUpTween(): TweenInfo
    if not PRESS_UP_TWEEN then
        PRESS_UP_TWEEN = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end
    return PRESS_UP_TWEEN :: TweenInfo
end

function instance.attachHover(
    btn: GuiObject,
    themeBinder: any,
    normalToken: string?,
    hoverToken: string?,
    isSelectedFn: (() -> boolean)?,
    runtimeMod: any?,
    animatedFn: (() -> boolean)?
)
    local normTok = normalToken or "input"
    local hovTok = hoverToken or "hover"
    local hovered = false

    local function paint(animated: boolean)
        local isSel = if isSelectedFn then isSelectedFn() else false
        local isTransparentRest = (not hovered and not isSel and normalToken == "transparent")
        local targetColor = if hovered
            then themeBinder:get(hovTok)
            elseif isSel then themeBinder:get("selected")
            elseif isTransparentRest then themeBinder:get(hovTok)
            else themeBinder:get(normTok)
        local targetTrans = if isTransparentRest then 1 else 0

        if runtimeMod then
            runtimeMod.tween(btn, getHoverTween(), {
                BackgroundColor3 = targetColor,
                BackgroundTransparency = targetTrans,
            }, animated and (not animatedFn or animatedFn()))
        else
            btn.BackgroundColor3 = targetColor
            btn.BackgroundTransparency = targetTrans
        end
    end

    btn.MouseEnter:Connect(function()
        if not instance.isInteractive(btn) then return end
        hovered = true
        paint(true)
    end)

    btn.MouseLeave:Connect(function()
        hovered = false
        paint(true)
    end)

    instance.own(btn, onBlockedChanged(btn, function()
        hovered = false
        paint(false)
    end))

    local hadPalette = themeBinder:palette() ~= nil
    instance.own(btn, themeBinder:onChange(function()
        paint(false)
    end))

    if not hadPalette then
        paint(false)
    end
    return paint
end

function instance.attachRowHover(
    row: GuiObject,
    themeBinder: any,
    runtimeMod: any?,
    animatedFn: (() -> boolean)?,
    isActiveFn: (() -> boolean)?
)
    local hovered = false
    row.BackgroundTransparency = 1

    local function paint(animated: boolean)
        local active = if isActiveFn then isActiveFn() else false
        local targetColor = if active then themeBinder:get("selected") else themeBinder:get("hover")
        local targetTrans = if active then 0.15 elseif hovered then 0.3 else 1

        local shouldAnimate = animated and (not animatedFn or animatedFn())
        if runtimeMod and shouldAnimate then
            runtimeMod.tween(row, getRowHoverTween(), {
                BackgroundColor3 = targetColor,
                BackgroundTransparency = targetTrans,
            }, true)
        else
            if runtimeMod then runtimeMod.cancelTweens(row, { BackgroundColor3 = true, BackgroundTransparency = true }) end
            row.BackgroundColor3 = targetColor
            row.BackgroundTransparency = targetTrans
        end
    end

    row.MouseEnter:Connect(function()
        if not instance.isInteractive(row) then return end
        hovered = true
        paint(true)
    end)

    row.MouseLeave:Connect(function()
        hovered = false
        paint(true)
    end)

    instance.own(row, onBlockedChanged(row, function()
        hovered = false
        paint(false)
    end))

    local hadPalette = themeBinder:palette() ~= nil
    instance.own(row, themeBinder:onChange(function()
        paint(false)
    end))

    if not hadPalette then
        paint(false)
    end
    return paint
end

function instance.shadow(_parent: GuiObject, _sizeOffset: number?, _transparency: number?, _hostOverride: Instance?): Frame?
    return nil
end

local pressRestingColors: { [GuiObject]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
local pressActive: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any

function instance.pressFeedback(btn: GuiObject, runtimeMod: any?, animatedFn: (() -> boolean)?)
    if not runtimeMod then return end
    btn.InputBegan:Connect(function(input)
        if not instance.isInteractive(btn) then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if not pressActive[btn] then
                pressRestingColors[btn] = btn.BackgroundColor3
            end
            pressActive[btn] = true
            local baseColor = pressRestingColors[btn]
            if animatedFn and not animatedFn() then return end
            local darkened = baseColor:Lerp(Color3.new(0, 0, 0), 0.12)
            runtimeMod.tween(btn, getPressDownTween(), {
                BackgroundColor3 = darkened,
            }, true)
        end
    end)
    local function releasePress()
        if not pressActive[btn] then return end
        local restore = pressRestingColors[btn]
        pressActive[btn] = nil
        pressRestingColors[btn] = nil
        if not restore then return end
        if animatedFn and not animatedFn() then
            btn.BackgroundColor3 = restore
            return
        end
        runtimeMod.tween(btn, getPressUpTween(), {
            BackgroundColor3 = restore,
        }, true)
    end
    btn.InputEnded:Connect(function(input)
        if pressActive[btn] and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            releasePress()
        end
    end)
    btn.MouseLeave:Connect(releasePress)
end

local activations = setmetatable({}, {__mode="k"})

function instance.connectClick(button, callback)
    activations[button] = callback
    instance.own(button, function() activations[button] = nil end)
    return button.MouseButton1Click:Connect(callback)
end

function instance.hasActivation(button)
    return activations[button] ~= nil
end

function instance.activate(button)
    local callback = activations[button]
    if not callback then return false end
    callback()
    return true
end

return instance
