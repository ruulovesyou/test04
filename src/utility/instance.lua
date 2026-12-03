--!strict
-- src/utility/instance.lua
-- Helper functions for Roblox UI instances, styling, and sizing

local instance = {}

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
    if target:GetAttribute("SubUIBlocked") then return false end
    local current: Instance? = target
    while current do
        if current:IsA("GuiObject") and (not current.Visible or current:GetAttribute("SubUIDisabled")) then return false end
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
    local deferredParent: Instance? = nil

    if props then
        for k, v in pairs(props) do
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
            runtimeMod.tween(btn, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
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

    btn:GetAttributeChangedSignal("SubUIBlocked"):Connect(function()
        hovered = false
        paint(false)
    end)

    instance.own(btn, themeBinder:onChange(function()
        paint(false)
    end))

    paint(false)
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
            runtimeMod.tween(row, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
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

    row:GetAttributeChangedSignal("SubUIBlocked"):Connect(function()
        hovered = false
        paint(false)
    end)

    instance.own(row, themeBinder:onChange(function()
        paint(false)
    end))

    paint(false)
    return paint
end

function instance.shadow(parent: GuiObject, sizeOffset: number?, transparency: number?, hostOverride: Instance?): Frame
    local spread = math.max(4, sizeOffset or 28)
    local extent = math.clamp(math.round(spread * 0.22), 4, 10)
    -- Keep the elevation cue, but never allow a shadow to become a filled black panel.
    local trans = math.clamp(transparency or 0.52, 0.76, 0.92)
    local targetHost = hostOverride or parent
    local isSibling = targetHost ~= parent

    local ap = parent.AnchorPoint or Vector2.zero
    local shadow = instance.create("Frame", {
        Name = parent.Name .. "_Shadow",
        AnchorPoint = if isSibling then ap else Vector2.new(0.5, 0.5),
        Position = if isSibling then parent.Position else UDim2.new(0.5, 0, 0.5, 3),
        Size = if isSibling
            then UDim2.new(parent.Size.X.Scale, parent.Size.X.Offset + extent * 2, parent.Size.Y.Scale, parent.Size.Y.Offset + extent * 2)
            else UDim2.new(1, extent * 2, 1, extent * 2),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = if isSibling then parent.Visible else true,
        ZIndex = math.max(1, (parent.ZIndex or 2) - 1),
        Parent = targetHost,
    }) :: Frame
    instance.corner(shadow, math.clamp(extent + 4, 6, 18))
    instance.stroke(shadow, Color3.new(0, 0, 0), math.clamp(extent * 0.24, 1, 2), trans)

    if isSibling then
        local conns = {}
        local cachedScaleObj: UIScale? = nil
        local function resolveScaleObj(): UIScale?
            local ancestor: Instance? = targetHost
            while ancestor do
                local scale = ancestor:FindFirstChildOfClass("UIScale")
                if scale then return scale end
                ancestor = ancestor.Parent
            end
            return nil
        end
        cachedScaleObj = resolveScaleObj()
        local function sync()
            local hostScale = if cachedScaleObj and cachedScaleObj.Parent then cachedScaleObj.Scale else 1
            local origin = if targetHost:IsA("GuiObject") then targetHost.AbsolutePosition else Vector2.zero
            shadow.AnchorPoint = Vector2.zero
            shadow.Visible = parent.Visible
            shadow.Position = UDim2.fromOffset((parent.AbsolutePosition.X-origin.X)/hostScale-extent, (parent.AbsolutePosition.Y-origin.Y)/hostScale-extent+2)
            shadow.Size = UDim2.fromOffset(parent.AbsoluteSize.X/hostScale+extent*2, parent.AbsoluteSize.Y/hostScale+extent*2)
            shadow.ZIndex = math.max(1, parent.ZIndex - 1)
            local stroke = shadow:FindFirstChildOfClass("UIStroke")
            if stroke then stroke.Transparency = trans + (1-trans)*parent.BackgroundTransparency end
        end
        for _, prop in ipairs({"Visible", "AbsolutePosition", "AbsoluteSize", "ZIndex", "BackgroundTransparency"}) do
            table.insert(conns, parent:GetPropertyChangedSignal(prop):Connect(sync))
        end
        if cachedScaleObj then
            table.insert(conns, cachedScaleObj:GetPropertyChangedSignal("Scale"):Connect(sync))
        end
        parent.Destroying:Connect(function()
            for _, conn in ipairs(conns) do conn:Disconnect() end
            table.clear(conns)
            shadow:Destroy()
        end)
        sync()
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
            runtimeMod.tween(btn, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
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
            runtimeMod.tween(btn, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = restore,
            }, true)
        end
    end)
end

return instance
