--!strict
-- src/utility/instance.lua
-- Helper functions for Roblox UI instances, styling, and sizing

local instance = {}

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
        local targetColor = if hovered
            then themeBinder:get(hovTok)
            elseif isSel then themeBinder:get("selected")
            else themeBinder:get(normTok)
        local targetTrans = if not hovered and not isSel and normalToken == "transparent" then 1 else 0

        if runtimeMod and animated and (not animatedFn or animatedFn()) then
            runtimeMod.tween(btn, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = targetColor,
                BackgroundTransparency = targetTrans,
            }, true)
        else
            btn.BackgroundColor3 = targetColor
            btn.BackgroundTransparency = targetTrans
        end
    end

    btn.MouseEnter:Connect(function()
        hovered = true
        paint(true)
    end)

    btn.MouseLeave:Connect(function()
        hovered = false
        paint(true)
    end)

    themeBinder:onChange(function()
        paint(false)
    end)

    paint(false)
    return paint
end

return instance
