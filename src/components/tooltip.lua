--!strict
-- src/components/tooltip.lua
-- Shared floating hover tooltip (450ms delay, soft elevation shadow, viewport-clamped)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local style = require(utility.style)
local positionEngine = require(utility.positionEngine)

local tooltip = {}
tooltip.__index = tooltip

function tooltip.new(window: any)
    local tb = window._themeBinder
    local root = window._overlayRoot or window._mainFrame

    local frame = instance.create("Frame", {
        Name = "SharedTooltip",
        Size = UDim2.fromOffset(0, 26),
        AutomaticSize = Enum.AutomaticSize.None,
        ClipsDescendants = true,
        BackgroundColor3 = tb:get("pop"),
        BackgroundTransparency = style.Alpha.Overlay,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 95,
        Parent = root,
    }) :: Frame
    instance.corner(frame, style.Radii.Control)
    instance.padding(frame, 6, 10, 6, 10)
    local stroke = instance.stroke(frame, tb:get("border"), 1, style.Alpha.OverlayBorder)
    instance.shadow(frame, 20, style.Alpha.TooltipShadow, root)
    tb:bind(frame, "BackgroundColor3", "pop")
    tb:bind(stroke, "Color", "border")

    local label = instance.create("TextLabel", {
        Name = "TipText",
        Text = "",
        Font = Enum.Font.Gotham,
        TextSize = window:_fontSize(-2),
        TextColor3 = tb:get("text"),
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.None,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 61,
        Parent = frame,
    }) :: TextLabel
    tb:bind(label, "TextColor3", "text")

    instance.create("UISizeConstraint", {
        MaxSize = Vector2.new(260, 120),
        Parent = label,
    })

    local self = setmetatable({
        _window = window,
        _frame = frame,
        _label = label,
        _token = 0,
    }, tooltip)

    return self
end

function tooltip:Show(target: GuiObject, text: string)
    self:Hide()
    if not text or text == "" or not target or not target.Parent or not self._window._mainFrame.Visible
        or not instance.isInteractive(target) or not self._window._popover:CanInteract(target) then
        self:Hide()
        return
    end
    local root = self._window._overlayRoot or self._window._mainFrame
    self._label.Text = text
    local bounds = game:GetService("TextService"):GetTextSize(text, self._label.TextSize, self._label.Font, Vector2.new(260, 10000))
    local function place()
        local s = math.max(0.5, self._window._scale or 1)
        local x, y, w, h = positionEngine.compute(root, target, math.max(80, bounds.X + 20), math.min(132, bounds.Y + 12), s, 6, "adaptive_below")
        self._frame.Position = UDim2.fromOffset(x, y)
        self._frame.Size = UDim2.fromOffset(w, h)
    end
    place()
    self._frame.Visible = true
    self._cleanupAnchor = positionEngine.bindAnchorLifecycle(target, place, function() self:Hide() end, root, self._window._uiScale, self._window._mainFrame)
end

function tooltip:Hide()
    self._token += 1
    if self._cleanupAnchor then self._cleanupAnchor(); self._cleanupAnchor = nil end
    self._frame.Visible = false
end

function tooltip:Attach(target: GuiObject, text: string?)
    if not text or text == "" then return end
    target.MouseEnter:Connect(function()
        self._token += 1
        local myToken = self._token
        task.delay(0.45, function()
            if self._token == myToken and target.Parent then
                self:Show(target, text)
            end
        end)
    end)
    target.MouseLeave:Connect(function()
        self:Hide()
    end)
    target.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
            self:Hide()
        end
    end)
end

function tooltip:Destroy()
    self:Hide()
    if self._frame and self._frame.Parent then
        self._frame:Destroy()
    end
end

return tooltip
