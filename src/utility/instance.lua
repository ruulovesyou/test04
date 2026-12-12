--!strict
-- src/utility/instance.lua
-- Helper functions for Roblox UI instances, styling, and sizing

local security = if script and script.Parent then require(script.Parent.security) else require("./security")

local instance = {}

-- Weak-keyed state avoids attaching fingerprinted "SubUI*" attributes to Roblox Instances under SecureMode
local blockedStates: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local disabledStates: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local blockedWatchers: { [Instance]: { () -> () } } = setmetatable({}, { __mode = "k" }) :: any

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
    if not security.shouldIsolateAttributes(target) then
        pcall(function()
            target:SetAttribute("SubUIDisabled", if state then true else nil)
        end)
    end
end

function instance.setBlocked(target: Instance?, blocked: boolean?)
    if not target then return end
    local state = (blocked == true)
    blockedStates[target] = if state then true else nil
    if not security.shouldIsolateAttributes(target) then
        pcall(function()
            target:SetAttribute("SubUIBlocked", if state then true else nil)
        end)
    end
    local list = blockedWatchers[target]
    if list then
        for _, fn in ipairs(table.clone(list)) do
            pcall(fn)
        end
    end
end

-- Own external subscriptions with the UI that consumes them.
function instance.own(owner: Instance, resource: any): any
    local connection
    local function cleanup()
        if connection then connection:Disconnect(); connection = nil end
        if typeof(resource) == "function" then resource() else resource:Disconnect() end
    end
    connection = owner.Destroying:Connect(cleanup)
    return resource
end

function instance.watch(owner: Instance, signal: any, callback: (...any) -> ()): any
    return instance.own(owner, signal:Connect(callback))
end

function instance.isInteractive(target: GuiObject): boolean
    if blockedStates[target] or target:GetAttribute("SubUIBlocked") then return false end
    local current: Instance? = target
    while current do
        if current:IsA("GuiObject") and (not current.Visible or disabledStates[current] or current:GetAttribute("SubUIDisabled")) then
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

function instance.create(className: string, props: { [string]: any }?, children: { Instance }?): Instance
    local inst = Instance.new(className)
    if inst:IsA("GuiObject") then inst.BorderSizePixel = 0 end
    if className == "TextBox" then
        inst.Active = true
        inst.ClearTextOnFocus = false
        inst.TextEditable = true
        pcall(function() inst.Interactable = true end)
    end
    local deferredParent: Instance? = nil
    local effectiveProps = if props then security.sanitizeCreateProps(className, props, props.Parent) else nil

    if effectiveProps then
        for k, v in pairs(effectiveProps) do
            if k == "Parent" then
                deferredParent = v
            else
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
    local p = {
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
        Padding = UDim.new(0, 4),
        Parent = parent,
    }
    if props then
        for k, v in pairs(props) do
            p[k] = v
        end
    end
    return instance.create("UIListLayout", p) :: UIListLayout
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

    if not security.shouldIsolateAttributes(btn) then
        btn:GetAttributeChangedSignal("SubUIBlocked"):Connect(function()
            hovered = false
            paint(false)
        end)
    end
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

        if runtimeMod then
            runtimeMod.tween(row, getRowHoverTween(), {
                BackgroundColor3 = targetColor,
                BackgroundTransparency = targetTrans,
            }, animated and (not animatedFn or animatedFn()))
        else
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

    if not security.shouldIsolateAttributes(row) then
        row:GetAttributeChangedSignal("SubUIBlocked"):Connect(function()
            hovered = false
            paint(false)
        end)
    end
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

function instance.shadow(parent: GuiObject, _sizeOffset: number?, _transparency: number?, hostOverride: Instance?): Frame
    local targetHost = hostOverride or parent
    local shadow = instance.create("Frame", {
        Name = parent.Name .. "_Shadow",
        Size = UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = math.max(1, (parent.ZIndex or 2) - 1),
        Parent = targetHost,
    }) :: Frame
    if targetHost ~= parent then
        parent.Destroying:Connect(function()
            if shadow and shadow.Parent then
                shadow:Destroy()
            end
        end)
    end
    return shadow
end

function instance.pressFeedback(btn: GuiObject, runtimeMod: any?, animatedFn: (() -> boolean)?)
    if not runtimeMod then return end
    local baseColor: Color3? = nil
    btn.InputBegan:Connect(function(input)
        if not instance.isInteractive(btn) then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            baseColor = btn.BackgroundColor3
            if animatedFn and not animatedFn() then return end
            local darkened = baseColor:Lerp(Color3.new(0, 0, 0), 0.12)
            runtimeMod.tween(btn, getPressDownTween(), {
                BackgroundColor3 = darkened,
            }, true)
        end
    end)
    btn.InputEnded:Connect(function(input)
        if baseColor and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            local restore = baseColor
            baseColor = nil
            if animatedFn and not animatedFn() then
                btn.BackgroundColor3 = restore
                return
            end
            runtimeMod.tween(btn, getPressUpTween(), {
                BackgroundColor3 = restore,
            }, true)
        end
    end)
end

return instance
