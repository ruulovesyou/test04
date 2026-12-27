-- tests/verify-components.luau
-- Comprehensive headless verification for all 10 SubUI V19 upgraded component groups,
-- style precedence, 6-theme switching, Favorites sync, and zero lifecycle leaks.

local function makeSignal()
    local listeners = {}
    local sig = {}
    function sig:Connect(fn)
        table.insert(listeners, fn)
        local conn = { Connected = true }
        function conn:Disconnect()
            if not self.Connected then return end
            self.Connected = false
            for i = #listeners, 1, -1 do
                if listeners[i] == fn then table.remove(listeners, i); break end
            end
        end
        return conn
    end
    function sig:Count() return #listeners end
    function sig:Fire(...)
        for _, fn in ipairs(table.clone(listeners)) do fn(...) end
    end
    return sig
end

Vector2 = {}
Vector2.__index = function(self,k)
    if k == "Magnitude" then return math.sqrt(self.X*self.X+self.Y*self.Y) end
    return Vector2[k]
end
function Vector2.new(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, Vector2) end
Vector2.zero = Vector2.new(0, 0)
Vector2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
Vector2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end

UDim = { new = function(s, o) return { Scale = s or 0, Offset = o or 0 } end }
UDim2 = {}
UDim2.__index = UDim2
UDim2.__add = function(a,b) return UDim2.new(a.X.Scale+b.X.Scale,a.X.Offset+b.X.Offset,a.Y.Scale+b.Y.Scale,a.Y.Offset+b.Y.Offset) end
function UDim2.new(xs, xo, ys, yo) return setmetatable({ X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } }, UDim2) end
function UDim2.fromOffset(x, y) return UDim2.new(0, x or 0, 0, y or 0) end
function UDim2.fromScale(x, y) return UDim2.new(x or 0, 0, y or 0, 0) end

Color3 = {}
Color3.__index = Color3
function Color3.new(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3) end
function Color3.fromRGB(r, g, b) return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end
function Color3.fromHSV(h, s, v)
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    local m = i % 6
    if m == 0 then return Color3.new(v, t, p)
    elseif m == 1 then return Color3.new(q, v, p)
    elseif m == 2 then return Color3.new(p, v, t)
    elseif m == 3 then return Color3.new(p, q, v)
    elseif m == 4 then return Color3.new(t, p, v)
    else return Color3.new(v, p, q) end
end
function Color3:ToHSV()
    local r, g, b = self.R, self.G, self.B
    local mx = math.max(r, g, b)
    local mn = math.min(r, g, b)
    local d = mx - mn
    local h = 0
    if d > 1e-6 then
        if mx == r then h = ((g - b) / d) % 6
        elseif mx == g then h = (b - r) / d + 2
        else h = (r - g) / d + 4 end
        h = h / 6
    end
    local s = if mx == 0 then 0 else d / mx
    return h, s, mx
end
function Color3:Lerp(other, alpha)
    return Color3.new(self.R + (other.R - self.R) * alpha, self.G + (other.G - self.G) * alpha, self.B + (other.B - self.B) * alpha)
end
Color3.__eq = function(a, b) return math.abs(a.R - b.R) < 1e-3 and math.abs(a.G - b.G) < 1e-3 and math.abs(a.B - b.B) < 1e-3 end

TweenInfo = { new = function(t, st, dir, count, reverses, delay) return { Time = t or 0.15, EasingStyle = st, EasingDirection = dir, RepeatCount = count or 0, Reverses = reverses or false, DelayTime = delay or 0 } end }
NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
NumberSequence = { new = function(k) return { Keypoints = k } end }
ColorSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
ColorSequence = { new = function(k) return { Keypoints = k } end }
Font = { new = function(f, w, st) return { Family = f, Weight = w, Style = st } end }
Enum = setmetatable({}, {
    __index = function(self, cat)
        local tbl = setmetatable({}, {
            __index = function(t, name)
                local item = { Name = name, EnumType = cat }
                t[name] = item
                return item
            end
        })
        self[cat] = tbl
        return tbl
    end
})

local realTypeof = typeof
typeof = function(v)
    if type(v) == "table" then
        local mt = getmetatable(v)
        if mt == Color3 then return "Color3" end
        if v.__isInstance then return "Instance" end
        if v.EnumType then return "EnumItem" end
    end
    return realTypeof(v)
end

local now = 0
local delayedQueue = {}
task = {
    spawn = function(fn, ...) fn(...) end,
    defer = function(fn, ...) table.insert(delayedQueue, { at = now, fn = fn, args = { ... }, cancelled = false }) end,
    delay = function(sec, fn, ...)
        local item = { at = now + (sec or 0), fn = fn, args = { ... }, cancelled = false }
        table.insert(delayedQueue, item)
        return item
    end,
    cancel = function(handle)
        local index = table.find(delayedQueue, handle)
        if index then table.remove(delayedQueue, index) end
    end,
    wait = function(sec) now += (sec or 0.016) end,
}
local function pumpTasks(dt)
    now += (dt or 0)
    local ran = true
    while ran do
        ran = false
        for i = 1, #delayedQueue do
            local item = delayedQueue[i]
            if item and not item.cancelled and item.at <= now then
                table.remove(delayedQueue, i)
                item.fn(table.unpack(item.args))
                ran = true
                break
            end
        end
    end
end

local focusedBox
local function acceptsFocus(obj)
    if obj.ClassName ~= "TextBox" or obj.Active == false or not obj.TextEditable or not obj.Parent then return false end
    while obj do
        if obj.Visible == false or obj.Interactable == false or obj.Enabled == false then return false end
        obj = obj.Parent
    end
    return true
end
local function makeInstance(className)
    local props = {
        Name = className, ClassName = className, Parent = nil, Visible = true, Active = true,
        Interactable = true, Selectable = true, TextEditable = true, ScrollingEnabled = true,
        ClipsDescendants = false, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        TextColor3 = Color3.fromRGB(255, 255, 255), ImageColor3 = Color3.fromRGB(255, 255, 255),
        Text = "", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(200, 30),
        AnchorPoint = Vector2.zero, ZIndex = 1, LayoutOrder = 0, Scale = 1, TextSize = 12,
        AbsolutePosition = Vector2.new(20, 20), AbsoluteSize = Vector2.new(300, 30),
        CanvasPosition = Vector2.zero, IgnoreGuiInset = false, DisplayOrder = 0,
        AutomaticSize = Enum.AutomaticSize.None, TextFits = true, TextBounds = Vector2.zero, ScrollBarThickness = 2,
    }
    local children, attrs, propSignals, attrSignals, destroyed, obj = {}, {}, {}, {}, false, nil
    local events = {
        Activated = makeSignal(), MouseButton1Down = makeSignal(), MouseButton1Up = makeSignal(), Destroying = makeSignal(), AncestryChanged = makeSignal(), MouseEnter = makeSignal(),
        MouseLeave = makeSignal(), MouseButton1Click = makeSignal(), InputBegan = makeSignal(),
        InputEnded = makeSignal(), InputChanged = makeSignal(), Focused = makeSignal(),
        FocusLost = makeSignal(), ChildAdded = makeSignal(), ChildRemoved = makeSignal(), SelectionGained = makeSignal(), SelectionLost = makeSignal(),
    }
    local methods = {}
    function methods:IsA(cls)
        if cls == props.ClassName or cls == "Instance" then return true end
        if cls == "GuiObject" then
            return props.ClassName == "Frame" or props.ClassName == "TextButton" or props.ClassName == "TextLabel"
                or props.ClassName == "TextBox" or props.ClassName == "ScrollingFrame" or props.ClassName == "ImageLabel"
        end
        return false
    end
    function methods:GetChildren() return table.clone(children) end
    function methods:GetDescendants()
        local out = {}
        local function walk(n) for _, c in ipairs(n:GetChildren()) do table.insert(out, c); walk(c) end end
        walk(self)
        return out
    end
    function methods:FindFirstChild(name)
        for _, c in ipairs(children) do if c.Name == name then return c end end
        return nil
    end
    function methods:FindFirstChildOfClass(cls)
        for _, c in ipairs(children) do if c.ClassName == cls then return c end end
        return nil
    end
    function methods:FindFirstAncestorOfClass(cls)
        local p = props.Parent
        while p do if p.ClassName == cls then return p end; p = p.Parent end
        return nil
    end
    function methods:IsDescendantOf(anc)
        local p = props.Parent
        while p do if p == anc then return true end; p = p.Parent end
        return false
    end
    function methods:GetPropertyChangedSignal(pName)
        if not propSignals[pName] then propSignals[pName] = makeSignal() end
        return propSignals[pName]
    end
    function methods:GetAttribute(k) return attrs[k] end
    function methods:SetAttribute(k, v) attrs[k] = v; if attrSignals[k] then attrSignals[k]:Fire() end end
    function methods:GetAttributeChangedSignal(k)
        if not attrSignals[k] then attrSignals[k] = makeSignal() end
        return attrSignals[k]
    end
    function methods:CaptureFocus()
        if focusedBox == self or destroyed or not acceptsFocus(self) then return end
        if focusedBox then focusedBox:ReleaseFocus(false) end
        focusedBox = self
        if props.ClearTextOnFocus then self.Text = "" end
        events.Focused:Fire()
    end
    function methods:ReleaseFocus(enter)
        if focusedBox ~= self then return end
        focusedBox = nil
        events.FocusLost:Fire(enter == true)
    end
    function methods:IsFocused() return focusedBox == self end
    function methods:Destroy()
        if focusedBox == self then self:ReleaseFocus(false) end
        if destroyed then return end
        destroyed = true
        events.Destroying:Fire()
        for _, c in ipairs(table.clone(children)) do c:Destroy() end
        self.Parent = nil
    end
    obj = setmetatable({ __isInstance = true, __events = events, __children = children }, {
        __index = function(_, k) return methods[k] or events[k] or props[k] end,
        __newindex = function(self, k, v)
            if type(k) == "string" and k:sub(1, 1) == "_" then error("Unknown Instance field " .. k) end
            if k == "Role" and (className == "ImageLabel" or className == "TextLabel") then error("Role is not a Roblox property") end
            if k == "Wraps" then error("Wraps unavailable") end
            if k == "Parent" then
                local oldP = props.Parent
                if oldP == v then return end
                if oldP and oldP.__children then
                    for i = #oldP.__children, 1, -1 do
                        if oldP.__children[i] == self then table.remove(oldP.__children, i) break end
                    end
                end
                props.Parent = v
                if oldP and oldP.__events then oldP.__events.ChildRemoved:Fire(self) end
                if v and v.__children then table.insert(v.__children, self); v.__events.ChildAdded:Fire(self) end
                events.AncestryChanged:Fire(self, v)
                return
            end
            if props[k] == v then return end
            props[k] = v
            if k == "Size" and typeof(v) == "table" and v.X and v.Y then
                props.AbsoluteSize = Vector2.new(if v.X.Offset > 0 then v.X.Offset else 360, if v.Y.Offset > 0 then v.Y.Offset else 30)
            elseif k == "Position" and typeof(v) == "table" and v.X and v.Y then
                props.AbsolutePosition = Vector2.new(v.X.Offset or 0, v.Y.Offset or 0)
            end
            if focusedBox and (k == "Visible" or k == "Interactable" or k == "TextEditable") and not acceptsFocus(focusedBox) then focusedBox:ReleaseFocus(false) end
            if propSignals[k] then propSignals[k]:Fire() end
        end,
    })
    return obj
end
Instance = { new = makeInstance }

local playerGui = makeInstance("PlayerGui")
local localPlayer = makeInstance("Player")
localPlayer.Name = "CompTester"; localPlayer.DisplayName = "CompTester"; localPlayer.UserId = 42
playerGui.Parent = localPlayer
local coreGui = makeInstance("CoreGui")
local camera = makeInstance("Camera"); camera.ViewportSize = Vector2.new(1920, 1080)
local workspaceSvc = makeInstance("Workspace"); workspaceSvc.CurrentCamera = camera
local uisBegan, uisChanged, uisEnded = makeSignal(), makeSignal(), makeSignal()
local renderStepped = makeSignal()
local services = {
    Players = { LocalPlayer = localPlayer, PlayerRemoving = makeSignal() },
    CoreGui = coreGui,
    Workspace = workspaceSvc,
    UserInputService = {
        WindowFocusReleased = makeSignal(), InputBegan = uisBegan, InputChanged = uisChanged, InputEnded = uisEnded,
        IsKeyDown = function() return false end, GetFocusedTextBox = function() return focusedBox end,
    },
    TweenService = {
        Create = function(_, inst, _info, targetProps)
            local comp = makeSignal()
            return {
                Completed = comp,
                Play = function() for k, v in pairs(targetProps) do inst[k] = v end; comp:Fire() end,
                Cancel = function() end,
            }
        end,
    },
    RunService = { IsStudio = function() return true end, RenderStepped = renderStepped, Heartbeat = renderStepped },
    TextService = {
        GetTextSize = function(_, t, sz, _f, box)
            local charW = math.max(5, math.floor((sz or 11) * 0.55))
            local maxW = if box and box.X > 0 then box.X else 256
            local totalW = #tostring(t) * charW
            local lines = math.max(1, math.ceil(totalW / maxW))
            return Vector2.new(math.min(maxW, totalW), lines * ((sz or 11) + 2))
        end,
    },
    GuiService = { GetGuiInset = function() return Vector2.new(0, 36), Vector2.new(0, 0) end },
    HttpService = { JSONEncode = function() return "{}" end, JSONDecode = function() return {} end },
}
game = { PlaceId = 888, GetService = function(_, n) return services[n] end }
workspace = workspaceSvc
warn = function(...) end

local copiedText = nil
setclipboard = function(str) copiedText = str end

local function assertEq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("FAIL: %s (got %s, expected %s)", msg or "", tostring(actual), tostring(expected)), 2)
    end
end

local SubUI = require("./dist/SubUI")

-- 1. Style Precedence & Customization Engine
print("[1/12] Testing ComponentStyle precedence cascade...")
SubUI:SetGlobalStyle({ duration = 0.30 })
SubUI:SetComponentStyle("toggle", { spacing = "tight", contrast = "high" })
SubUI:RegisterStyle("myPill", { contrast = "subtle", customTag = "named" })
local r1 = SubUI.ComponentStyle.resolve(nil, "toggle", { Style = "myPill", StyleOverrides = { spacing = "compact" } })
assertEq(r1.duration, 0.30, "Global style overrides default duration")
assertEq(r1.contrast, "subtle", "Named style overrides component style")
assertEq(r1.spacing, "compact", "Per-element override wins over component & named style")
assertEq(r1.customTag, "named", "Named style custom property preserved")
SubUI.ComponentStyle.resetCustomizations()
local rDef = SubUI.ComponentStyle.resolve(nil, "toggle", nil)
assertEq(rDef.duration, 0.24, "Default duration restored to 240ms")
assertEq(rDef.easing, "expo", "Default easing is Expo Out")

local win = SubUI:CreateWindow({ Name = "Component Upgrade Audit", Scale = 1, Theme = "Original", Animations = false })
local tab = win:CreateTab("Components")
local grp = tab:CreateGroup("All Ten")

-- 2. Toggle
print("[2/12] Testing Toggle component...")
local togCount = 0
local togPlain = grp:CreateToggle({Flag="t_plain",Title="Plain Toggle",Default=false, Callback=function() togCount += 1 end})
assertEq(togPlain._switchTrack.Size.X.Offset, 42, "Toggle switch width = 42px")
assertEq(togPlain._switchTrack.Size.Y.Offset, 24, "Toggle switch height = 24px")
assertEq(togPlain._knob.Size.X.Offset, 18, "Toggle thumb diameter = 18px")
assertEq(togPlain._knob.Position.X.Offset, 3, "Toggle thumb inner padding = 3px")
assertEq(childRole(togPlain._row, "RowIcon"), nil, "No leading icon by default")
assertEq(childRole(togPlain._row, "DescriptionClip"), nil, "No description layout space when absent")
togPlain:Set(true)
assertEq(togPlain:Get(), true, "Toggle programmatic Set/Get")
assertEq(togCount, 1, "Toggle callback fired once")

local togDesc = grp:CreateToggle({Flag="t_desc",Title="Expandable Toggle",Default=false, Description = "Extra details beneath toggle." })
assertEq(togDesc._expandBtn ~= nil, true, "Expandable description button created")
local dClip = childRole(togDesc._row, "DescriptionClip")
assertEq(dClip ~= nil and dClip.Visible == false, true, "Description collapsed initially")
togDesc._expandBtn.__events.MouseButton1Click:Fire()
assertEq(dClip.Visible, true, "Description expands on click")

-- 3. Slider
print("[3/12] Testing Slider component...")
local slCount = 0
local sl = grp:CreateSlider({Flag="s_val",Title="Volume",Default=50,Min=0,Max=100,Step=5,Callback=function() slCount += 1 end,Unit="%",Description="Adjust audio gain."})
assertEq(sl._rail.Size.Y.Offset, 5, "Slider rail height = 5px")
assertEq(sl._handle.Size.X.Offset, 16, "Slider thumb diameter = 16px")
assertEq(sl._valueInput ~= nil and sl._valueInput.Text == "50", true, "Slider numeric input synced")
assertEq(childRole(sl._row, "Unit") == nil and childRole(sl._valueInput.Parent, "Unit") == nil, true, "Suffix hidden by default")
assertEq(sl._limitsRow ~= nil and sl._limitsRow.Visible == false, true, "Limits hidden before hover")
sl._row.__events.MouseEnter:Fire()
assertEq(sl._limitsRow.Visible, true, "Limits revealed on hover")
assertEq(sl._resetBtn.Visible, true, "Reset control revealed on hover")
sl:Set(73)
assertEq(sl:Get(), 75, "Slider snapped to step=5 and clamped")
assertEq(sl._valueInput.Text, "75", "Input synchronized after Set")
assertEq(slCount, 1, "No duplicate slider callbacks")

-- 4. Dropdown (Single & Multi)
print("[4/12] Testing Dropdown component...")
local ddSingle = grp:CreateDropdown({Flag="dd_one",Title="Target",Default="",Options={ "Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta", "Eta" }})
assertEq(ddSingle._valueLabel.Text, "Select option", "Empty single dropdown displays 'Select option'")
ddSingle._trigger.__events.MouseButton1Click:Fire()
assertEq(win._popover._pop ~= nil, true, "Single dropdown opens floating overlay")
assertEq(childRole(win._popover._popBody, "SearchWrap") ~= nil, true, "Search auto-enabled for 4+ options")
assertEq(win._popover._popBody.ScrollBarThickness, 0, "Dropdown scrollbar thickness = 0")
assertEq(win._popover._popBody.ScrollBarImageTransparency, 1, "Dropdown scrollbar image totally invisible")
win._popover:Close()
ddSingle:Set("Gamma")
ddSingle:Refresh({ "Gamma", "Omega" })
assertEq(ddSingle:Get(), "Gamma", "Dropdown Refresh preserves still-valid selection")

local ddFour = grp:CreateDropdown({Flag="dd_four",Title="FourOpts",Default="A",Options={ "A", "B", "C", "D" }})
ddFour._trigger.__events.MouseButton1Click:Fire()
assertEq(childRole(win._popover._popBody, "SearchWrap") ~= nil, true, "Search auto-enabled at exactly 4 options")
win._popover:Close()

local ddMulti = grp:CreateDropdown({Flag="dd_many",Title="Filters",Default={ "One", "Two" },Options={ "One", "Two", "Three" },Mode="Multi"})
assertEq(ddMulti._valueLabel.Text, "One, Two", "Multi-select closed display shows comma-separated names")
ddMulti._trigger.__events.MouseButton1Click:Fire()
assertEq(childRole(win._popover._popBody, "BulkActions") ~= nil, true, "Multi-select shows Select All / Clear All")
assertEq(childRole(win._popover._popBody, "Footer"), nil, "Multi-select has no menu footer")
assertEq(childRole(win._popover._popBody, "SearchWrap"), nil, "Search hidden for < 4 options")
win._popover:Close()

local priorityCallbacks = 0
local priority = grp:CreateDropdown({
    Flag = "dd_priority",
    Title = "Priority",
    Priority = true,
    Options = { "Ice", "Water", "Earth", "Wind", "Fire" },
    Default = { "Ice", "Water", "Earth", "dup", "Ice" },
    Persist = true,
    Callback = function() priorityCallbacks += 1 end,
})
assertEq(priority:Get()[1], "Ice", "Priority default preserves valid order")
assertEq(#priority:Get(), 3, "Priority default removes duplicates and invalid options")
local transientPriority = grp:CreateDropdown({ Flag = "dd_priority_transient", Title = "Transient priority", Priority = true, Options = { "A", "B" }, Default = { "A" }, Persist = false })
assertEq(win._registry:isPersistent("dd_priority_transient"), false, "Priority Persist=false uses the normal registry persistence flag")
assertEq(priority._valueLabel.Text, "3 selected", "Priority trigger uses compact selection summary")
local priorityCopy = priority:Get(); table.remove(priorityCopy, 1)
assertEq(#priority:Get(), 3, "Priority Get returns a defensive copy")
priority._trigger.__events.MouseButton1Click:Fire()
local priorityBody = win._popover._popBody
local priorityOptions = childRole(priorityBody, "OptionsList")
assertEq(childRole(childRole(priorityOptions, "Opt_1"), "OptLabel").Text, "1. Ice", "Priority selected rows show inline rank")
assertEq(childRole(childRole(priorityOptions, "Opt_4"), "OptLabel").Text, "Wind", "Priority unselected rows remain unnumbered")
childRole(priorityOptions, "Opt_4").__events.MouseButton1Click:Fire()
assertEq(priority:Get()[4], "Wind", "Priority click appends unselected option")
childRole(priorityOptions, "Opt_2").__events.MouseButton1Click:Fire()
assertEq(priority:Get()[2], "Earth", "Priority click removes selected option")
assertEq(priorityCallbacks, 2, "Priority selection callbacks fire once per committed change")
win._registry:set("dd_priority", { "Earth", "Ice" }, { silentCallback = true })
assertEq(priorityCallbacks, 2, "Priority silent registry update suppresses callbacks")
win._popover:Close()
priority:Refresh({ "Fire", "Ice", "Wind" })
assertEq(priority:Get()[1], "Ice", "Priority Refresh preserves remaining relative order")
priority:Set({ "Wind", "Fire", "Wind", "missing" })
assertEq(#priority:Get(), 2, "Priority Set normalizes duplicates and invalid options")
assertEq(priority:Get()[1], "Wind", "Priority Set preserves ordered input")
priority:Set({ "Ice", "Fire", "Wind" })
priority._trigger.__events.MouseButton1Click:Fire()
local dragBody = win._popover._popBody
local dragList = childRole(dragBody, "OptionsList")
dragList.AbsoluteSize = Vector2.new(300, 100)
local dragIce = childRole(dragList, "Opt_1")
local dragFire = childRole(dragList, "Opt_2")
local dragWind = childRole(dragList, "Opt_3")
dragIce.AbsolutePosition = Vector2.new(0, 20)
dragFire.AbsolutePosition = Vector2.new(0, 50)
dragWind.AbsolutePosition = Vector2.new(0, 80)
local dragInput = { UserInputType = Enum.UserInputType.MouseButton1, Position = Vector2.new(0, 20) }
dragIce.__events.InputBegan:Fire(dragInput)
uisChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = Vector2.new(0, 80) })
uisEnded:Fire(dragInput)
assertEq(priority:Get()[1], "Fire", "Priority drag commits reordered selection")
assertEq(priority:Get()[2], "Ice", "Priority drag moves the entire selected row")
win._popover:Close()

-- 5. Button
print("[5/12] Testing Button component...")
local btnRuns = 0
local btn = grp:CreateButton({Flag="b_run",Title="Execute Task",ButtonText="Execute",Callback=function() btnRuns += 1 end})
assertEq(btn._btn.Size.Y.Offset, 30, "Button height = 30px")
assertEq(btn._btn:FindFirstChildOfClass("UICorner").CornerRadius.Offset, 6, "Compact button corners")
btn._btn.__events.MouseButton1Click:Fire()
assertEq(btnRuns, 1, "Button executes callback")

local destRuns = 0
local destBtn = grp:CreateButton({Flag="b_del",Title="Purge Data",ButtonText="Purge",Callback=function() destRuns += 1 end, Destructive = true})
destBtn._btn.__events.MouseButton1Click:Fire()
assertEq(destRuns, 0, "Destructive button requires confirmation first")
assertEq(win._popover._activeModal ~= nil, true, "Confirmation modal opened")
win._popover._activeModal:Close(true)

-- 6. Textbox
print("[6/12] Testing Textbox component...")
local tbHits = 0
local tbCtrl = grp:CreateInput({Flag="tb_name",Title="Username",Default="",Callback=function() tbHits += 1 end,
    Validate = function(v)
        if #v < 3 then return false, "Too short" end
        return true
    end,
})
assertEq(tbCtrl._placeholder ~= nil and tbCtrl._placeholder.Text == "Username", true, "Default placeholder equals element name")
assertEq(tbCtrl._boxFrame.Size.Y.Offset, 30, "Single-line textbox height = 30px")
tbCtrl._textBox.Text = "ab"
tbCtrl._textBox.__events.FocusLost:Fire(true)
assertEq(tbCtrl._errorRow.Visible, true, "Inline validation error shown on invalid submit")
assertEq(tbHits, 0, "Invalid submission blocked callback")
tbCtrl._textBox.Text = "alice"
tbCtrl._textBox.__events.FocusLost:Fire(true)
assertEq(tbCtrl._errorRow.Visible, false, "Inline validation clears on valid submit")
assertEq(tbCtrl:Get(), "alice", "Valid value committed and kept")
assertEq(tbHits, 1, "Callback fired once")

local pwCtrl = grp:CreateInput({Flag="tb_pw",Title="Secret Key",Default="",Callback=nil, Password = true, Persist = true })
assertEq(win._registry:isPersistent("tb_pw"), false, "Password excluded from persistence by default")
assertEq(pwCtrl._pwToggleBtn ~= nil, true, "Password visibility toggle created")

local mlCtrl = grp:CreateInput({Flag="tb_ml",Title="Notes",Default="",Callback=nil, Multiline = true })
assertEq(mlCtrl._boxFrame.Size.Y.Offset, 64, "Compact multiline height = 64px")

-- 7. Keybind
print("[7/12] Testing Keybind component...")
local kb = grp:CreateKeybind({Flag="kb_act",Title="Trigger"})
assertEq(kb._keyDisplay.Text, "-", "Unbound keybind displays dash '-'")
assertEq(kb:Get().mode, "Press", "New keybind defaults to Press mode")
assertEq(kb._pill.Size.Y.Offset, 30, "Keybind pill height = 30px")
assertEq(kb._clearBtn, nil, "No separate clear button rendered")
assertEq(kb._modeBtn ~= nil, true, "Activation mode dropdown button present")
kb:Set({ key = "LeftControl + K", mode = "Press" })
assertEq(kb._keyDisplay.Text, "Ctrl + K", "Short modifier combo formatting")
kb:Set({ key = "MouseButton1", mode = "Press" })
assertEq(kb._keyDisplay.Text, "M1", "Short mouse button formatting")
kb._keyDisplay.__events.MouseButton1Click:Fire()
assertEq(kb._recordLabel.Visible and kb._recordLabel.Text == "Press a key", true, "Recording shows centered 'Press a key'")
assertEq(kb._keyDisplay.Visible, false, "Recording hides key label")
kb._modeBtn.__events.MouseButton1Click:Fire()
assertEq(kb._recordLabel.Visible, false, "Opening mode menu cancels recording")
local modeMenu = win._popover._popBody
local clearOpt = nil
for _, ch in ipairs(modeMenu:GetDescendants()) do
    if ch:IsA("TextButton") and ch.Text == "Clear Binding" then clearOpt = ch; break end
    if ch:IsA("TextLabel") and ch.Text == "Clear Binding" and ch.Parent and ch.Parent:IsA("TextButton") then clearOpt = ch.Parent; break end
end
assertEq(clearOpt ~= nil, true, "Clear Binding option inside mode dropdown")
if clearOpt then clearOpt.__events.MouseButton1Click:Fire() end
assertEq(kb._keyDisplay.Text, "-", "Clear Binding in mode dropdown unbinds to dash")

-- 8. Color Picker
print("[8/12] Testing Color Picker component...")
local cp = grp:CreateColorPicker({Flag="cp_col",Title="Tint",Default="#336699"})
assertEq(cp._swatchHost.Size.X.Offset, 34, "Color swatch width = 34px")
assertEq(cp._swatchHost.Size.Y.Offset, 20, "Color swatch height = 20px")
assertEq(cp._hexReadout ~= nil and cp._hexReadout.Text == "#336699", true, "Closed HEX readout synced")
assertEq(typeof(cp:Get()), "Color3", "ColorPicker:Get() returns pure Color3")
cp:SetAlpha(0.5)
assertEq(cp:GetAlpha(), 0.5, "Alpha getter/setter works")
assertEq(math.abs(cp._swatch.BackgroundTransparency - 0.5) < 1e-3, true, "Swatch transparency tracks alpha")
cp._swatch.__events.MouseButton1Click:Fire()
assertEq(win._popover._pop ~= nil and win._popover._pop.Size.X.Offset == 240, true, "Floating picker width = 240px")
assertEq(descRole(win._popover._popBody, "OpacityBar") ~= nil, true, "Opacity slider present below hue")
assertEq(childRole(win._popover._popBody, "RecentColors") ~= nil, true, "Recent colors section present")
win._popover:Close()

-- 9. Labels & Paragraphs
print("[9/12] Testing Labels & Paragraphs...")
local longCopy = string.rep("SubUI paragraph line content with plenty of wrapping words. ", 8)
local para = grp:CreateParagraph({Flag="p_info",Title="Section Notice",Text=longCopy,Icon="info", Badge = "New" })
assertEq(para._titleLabel.TextSize, 11, "Paragraph title follows component typography")
assertEq(para._bodyLabel.TextSize, 11, "Paragraph body = 11px")
assertEq(para._badgeLabel ~= nil and para._badgeLabel.Text == "New", true, "Inline badge rendered")
assertEq(para._expandBtn.Visible, true, "Show more button shown for > 2 lines")
assertEq(para._expandBtn.Text, "Show more", "Initial expand label is 'Show more'")
para._expandBtn.__events.MouseButton1Click:Fire()
assertEq(para._expandBtn.Text, "Show less", "Expanded label switches to 'Show less'")

-- 10. Shared Accessories, Component Settings Popup & Icon-Free Reset Dialog
print("[10/12] Testing Shared Accessories, Component Settings & Reset Dialog...")
local slEntry = win._entriesByFlag["s_val"]
assertEq(slEntry._contextMenuBtn, nil, "Default ellipsis context menu button removed")
assertEq(togPlain._rowMeta.favBtn ~= nil and togPlain._rowMeta.favBtn.Visible == false, true, "Favorite star hidden until hover or favorited")
togPlain._rowMeta.row.__events.MouseEnter:Fire()
assertEq(togPlain._rowMeta.favBtn.Visible, true, "Favorite star appears on row hover")
togPlain._rowMeta.row.__events.MouseLeave:Fire()
assertEq(togPlain._rowMeta.favBtn.Visible, false, "Favorite star hides on mouse leave when not favorited")
assertEq(togPlain._rowMeta.gearBtn, nil, "Gear icon removed when no custom settings exist")
assertEq(childRole(para._row, "FavoriteBtn"), nil, "Paragraph does not get Favorite/Settings accessories")

local togWithSet = grp:CreateToggle({Flag="t_set",Title="With Settings",Default=false, Settings = true })
assertEq(togWithSet._rowMeta.gearBtn ~= nil and togWithSet._rowMeta.gearBtn.Visible == true, true, "Gear icon visible when settings exist")
togWithSet._rowMeta.favBtn.__events.MouseButton1Click:Fire()
assertEq(win._pins["t_set"], true, "Clicking Favorite star pins component directly")
assertEq(childRole(togWithSet._rowMeta.favBtn, "StarFilled").Visible, true, "Favorited star uses filled appearance")

togWithSet._rowMeta.gearBtn.__events.MouseButton1Click:Fire()
assertEq(win._popover._pop ~= nil, true, "Gear opens component Settings popup")
assertEq(win._popover._pop.Size.X.Offset, 280, "Settings popup width = 280px")
assertEq(childRole(win._popover._popBody, "SettingsTitle") ~= nil, true, "Plain Settings title present")
assertEq(childRole(win._popover._pop, "PopHead").Visible == false, true, "No close header on component Settings popup")

win:Set("t_set_adj", 90)
local resetBtn = childRole(childRole(win._popover._popBody, "SettingsFooter"), "ResetDefaultsBtn")
resetBtn.__events.MouseButton1Click:Fire()
assertEq(win._popover._activeModal ~= nil, true, "Icon-free Reset Defaults dialog opened")
assertEq(win._popover._activeModal._card.Size.X.Offset, 240, "Reset dialog width = 240px")
local dlgResetBtn = childRole(childRole(win._popover._activeModal._card, "Foot"), "ResetBtn")
dlgResetBtn.__events.MouseButton1Click:Fire()
assertEq(win:Get("t_set_adj"), 50, "Reset restored component sub-setting default")
assertEq(togWithSet:Get(), false, "Reset preserved parent primary value")
win._popover:Close()

-- 11. Tooltip
print("[11/12] Testing centralized Tooltip...")
local tip = win._tooltip
assertEq(tip._frame.Active, false, "Tooltip is non-interactive")
assertEq(tip._frame.BackgroundTransparency, 0.15, "Tooltip surface ~85% opacity")
assertEq(tip._arrowWrap ~= nil, true, "Triangular pointer present")
tip:Show(togPlain._row, "Click tip", { shortcut = "Ctrl+T" })
assertEq(tip._frame.Visible, true, "Tooltip shown")
assertEq(tip._label.Text:find("Ctrl%+T") ~= nil, true, "Plain-text shortcut hint included")
tip:Hide(false)
assertEq(tip._frame.Visible, false, "Tooltip hidden immediately")

-- 12. All 6 Themes + Favorites Sync + Clean Destruction
print("[12/12] Testing all 6 themes, Favorites sync, and zero leaks...")
for _, themeName in ipairs({ "Original", "Obsidian", "Graphite", "Midnight", "Titanium", "Porcelain" }) do
    win:SetTheme(themeName)
    assertEq(win._themeName, themeName, "Theme switched to " .. themeName)
end
win._pins["t_plain"] = true
win:_renderFavorites()
win:Set("t_plain", false)
assertEq(togPlain:Get(), false, "Favorites clone shares original registry value")
win:Destroy()
assertEq(#win._themeBinder._bindings, 0, "All theme bindings cleaned on destroy")
assertEq(#win._themeBinder._callbacks, 0, "All theme callbacks cleaned on destroy")

-- 13. Secure Mode, Zero-Asset Footprint & UI Layout Regressions
print("[13/13] Testing Secure Mode, Zero-Asset Footprint, and layout regressions...")
assertEq(SubUI.ZeroAssetFootprint, true, "ZeroAssetFootprint flag exported")
assertEq(typeof(SubUI.SetSecureMode), "nil", "Protected policy has no mode setter")
assertEq(typeof(SubUI.SetZeroAsset), "function", "SetZeroAsset exported")

local secWin = SubUI:CreateWindow({
    Name = "Stealth Window",
    Size = UDim2.fromOffset(720, 480),
    SecureMode = true,
})
assertEq(secWin._secureMode, true, "SecureMode active on window")
assertEq(secWin._zeroAsset, true, "ZeroAsset auto-enabled under SecureMode")
assertEq(secWin._gui.Name:find("SubUI", 1, true), nil, "SecureMode ScreenGui Name avoids SubUI fingerprint")
assertEq(secWin._mainFrame.Name:find("WindowFrame", 1, true), nil, "SecureMode WindowFrame Name randomized")
assertEq(secWin._mainFrame.Size.X.Offset, 720, "Custom window width applied")
assertEq(secWin._mainFrame.Size.Y.Offset, 480, "Custom window height applied")

local secTab = secWin:CreateTab("Stealth", "shield")
local secGrp = secTab:CreateGroup("Controls", "settings")
local secTog = secGrp:CreateToggle({ Flag = "sec_tog", Title = "Stealth Toggle", Default = true, Description = "Desc", Style = { description = "expandable" }, Settings = { { type = "slider", flag = "sec_s", title = "Rate", min = 1, max = 10, default = 5 } } })
local secChk = secGrp:CreateCheckbox({ Flag = "sec_chk", Title = "Stealth Check", Default = true })
local secBtn = secGrp:CreateButton({ Flag = "sec_btn", Title = "Stealth Action", ButtonText = "Go" })
local secInp = secGrp:CreateInput({ Flag = "sec_inp", Title = "Secret", Sensitive = true, Style = { width = "wide" } })
local secDrp = secGrp:CreateDropdown({ Flag = "sec_drp", Title = "Mode", Options = { "A", "B" }, Default = "A" })
local secKey = secGrp:CreateKeybind({ Flag = "sec_key", Title = "Hotkey", Default = "F" })
local secClr = secGrp:CreateColorPicker({ Flag = "sec_clr", Title = "Tint", Default = Color3.fromRGB(120, 180, 240) })

-- Verify ZERO rbxassetid / rbxthumb asset references exist anywhere in the SecureMode UI tree
local function collectExternalAssets(inst, out)
    if inst.ClassName == "ImageLabel" or inst.ClassName == "ImageButton" then
        local img = tostring(inst.Image or "")
        if img:find("rbxassetid://", 1, true) or img:find("rbxthumb://", 1, true) then
            table.insert(out, inst.Name .. ":" .. img)
        end
    end
    for _, ch in ipairs(inst:GetChildren()) do
        collectExternalAssets(ch, out)
    end
end
local leakedAssets = {}
collectExternalAssets(secWin._gui, leakedAssets)
assertEq(#leakedAssets, 0, "Zero-Asset SecureMode must emit 0 external rbxassetid/rbxthumb images")

-- Verify sidebar collapse, password toggle, expandable desc, and all 6 themes run cleanly on pure-code glyph icons
secWin:SetCollapsed(true)
secWin:SetCollapsed(false)
for _, themeName in ipairs({ "Original", "Obsidian", "Graphite", "Midnight", "Titanium", "Porcelain" }) do
    secWin:SetTheme(themeName)
end

-- Verify unstacking restores fixed-width controlSlot size (Toggle/Checkbox/ColorPicker regression)
local origSlotW = secTog._rowMeta.controlSlot.Size.X.Offset
local origSlotH = secTog._rowMeta.controlSlot.Size.Y.Offset
secTog._rowMeta.topRow.AbsoluteSize = Vector2.new(220, 24)
secTog._rowMeta.recalcLayout()
assertEq(secTog._rowMeta.isStacked(), true, "Narrow row stacks controlSlot")
secTog._rowMeta.topRow.AbsoluteSize = Vector2.new(360, 24)
secTog._rowMeta.recalcLayout()
assertEq(secTog._rowMeta.isStacked(), false, "Wide row unstacks controlSlot")
assertEq(secTog._rowMeta.controlSlot.Size.X.Offset, origSlotW, "Unstacking restores Toggle controlSlot width")
assertEq(secTog._rowMeta.controlSlot.Size.Y.Offset, origSlotH, "Unstacking restores Toggle controlSlot height")

-- Verify taller inline controls expand topRow instead of overflowing 24px
assertEq(secBtn._rowMeta.topRow.Size.Y.Offset >= 30, true, "Button topRow accommodates 30px action button")
assertEq(secInp._rowMeta.topRow.Size.Y.Offset >= 30, true, "Input topRow accommodates 30px input box")
assertEq(secKey._rowMeta.topRow.Size.Y.Offset >= 28, true, "Keybind topRow accommodates 28px cluster")
assertEq(secDrp._rowMeta.topRow.Size.Y.Offset >= 26, true, "Dropdown topRow accommodates 26px trigger")
assertEq(secChk:Get(), true, "Secure checkbox value valid")
assertEq(secClr:Get() ~= nil, true, "Secure colorpicker value valid")

secWin:Destroy()

-- Adaptive 30-60 FPS animation scaling check
local rt = SubUI.Utility.Runtime
rt.setFPS(60)
assertEq(rt.getAnimationTimeScale(), 1, "60 FPS uses 1.0x animation scale")
assertEq(rt.adaptDuration(0.24), 0.24, "60 FPS keeps 0.24s duration")
rt.setFPS(45)
assertEq(math.abs(rt.getAnimationTimeScale() - 0.825) < 1e-4, true, "45 FPS interpolates to 0.825x")
rt.setFPS(30)
assertEq(math.abs(rt.getAnimationTimeScale() - 0.65) < 1e-4, true, "30 FPS scales to 0.65x")
assertEq(math.abs(rt.adaptDuration(0.24) - 0.156) < 1e-4, true, "30 FPS scales 0.24s -> 0.156s")
rt.setFPS(60)

-- 14. Gen2 Ergonomics: direct tab:Create*, Console, Stat, Divider, Progress steps/indeterminate, Lock/Unlock, MoveTo, Flags & Unload
print("[14/14] Testing Gen2 Ergonomics & New Elements...")
local genWin = SubUI:CreateWindow({ name = "Gen2 Window", SecureMode = true })
local genTab1 = genWin:CreateTab({ name = "Home", icon = "house" })
local genTab2 = genWin:CreateTab({ name = "Logs", icon = "terminal" })

-- Lazy automatic section grouping via direct tab:Create*
local gBtn = genTab1:CreateButton({ name = "SayHello", callback = function() end })
local gTog = genTab1:CreateToggle({ name = "AutoSprint", flag = "auto_sprint", default = false })
local gStat = genTab1:CreateStat({ name = "FPS", value = 60, unit = " FPS" })
local gDiv = genTab1:CreateDivider({ rule = true })
local gText = genTab1:CreateParagraph({ name = "Note", text = "Gen2 text block" })
local gProg = genTab1:CreateProgress({ name = "Setup", steps = 5, value = 2 })
assertEq(gProg._pctLabel.Text, "2/5", "Stepped progress reads 2/5")
gProg:SetIndeterminate(true)
assertEq(gProg._indeterminate, true, "Progress indeterminate mode enabled")
gProg:Set(4)
assertEq(gProg._indeterminate, false, "First Set ends indeterminate sweep")
assertEq(gProg._pctLabel.Text, "4/5", "Progress updated to 4/5")

-- Stat update
gStat:Set(58, "-2")
assertEq(gStat:Get(), 58, "Stat value updated")

-- Console with timestamps, log levels, and maxLines ring buffer
local gCon = genTab2:CreateConsole({ name = "LiveLog", height = 100, follow = true, timestamps = true, maxLines = 12 })
for i = 1, 15 do
    gCon:Info("Line " .. i)
end
gCon:Warn("Low memory")
gCon:Error("Timeout")
gCon:Success("Recovered")
local conLines = 0
for _ in (gCon:Get() .. "\n"):gmatch("([^\n]*)\n") do conLines += 1 end
assertEq(conLines, 12, "Console enforces configurable maxLines=12 ring limit")
assertEq(gCon:Get():find("Recovered") ~= nil, true, "Console retains newest entries")
assertEq(gCon:Get():find("Line 1\n"), nil, "Console evicts oldest entries past maxLines")
gCon:Clear()
assertEq(gCon:Get(), "", "Console Clear empties buffer")

-- Element reordering preserves layout order, Flags, and identity
gText:MoveToTop()
assertEq(gText._row.LayoutOrder, 1, "MoveToTop places element at LayoutOrder 1")
gText:MoveDown()
assertEq(gText._row.LayoutOrder, 2, "MoveDown advances element to LayoutOrder 2")

-- Lock / Unlock + programmatic Set still works
gTog:Lock("Requires key")
assertEq(gTog.Locked, true, "Toggle Locked = true")
assertEq(SubUI.Utility.Instance.isInteractive(gTog._row), false, "Locked toggle blocks user input")
gTog:Set(true)
assertEq(genWin.Flags["auto_sprint"], true, "window.Flags reads updated flag while locked")
genWin.Flags["auto_sprint"] = false
assertEq(gTog:Get(), false, "window.Flags writes back to element")
gTog:Unlock()
assertEq(gTog.Locked, false, "Toggle unlocked")

-- Window Gen2 navigation, theme, hide toggle, and Unload
assertEq(genWin:Navigate("Logs"), true, "Navigate selects tab by name")
assertEq(genTab2._selected, true, "Target tab selected")
genWin:ChangeTheme("Obsidian")
assertEq(genWin._themeName, "Obsidian", "ChangeTheme switches theme")
genWin:ToggleHide()
assertEq(genWin._mainFrame.Visible, false, "ToggleHide hides window")
genWin:ToggleHide()
assertEq(genWin._mainFrame.Visible, true, "ToggleHide reveals window")

-- Silent SecureMode logging check (routine internal warn suppressed under SecureMode)
local warnCount = 0
local origWarn = warn
warn = function(...) warnCount += 1 end
SubUI.Utility.Runtime.warn("[SubUI Test]: should be suppressed", genWin._gui)
warn = origWarn
assertEq(warnCount, 0, "Routine internal warnings suppressed under SecureMode")

genWin:Unload()
assertEq(genWin.Unloaded, true, "Unload marks window.Unloaded = true")
assertEq(genWin._state, "disposed", "Unload disposes window cleanly")

print("ALL 14 COMPONENT, ZERO-ASSET, SECURE MODE & GEN2 ERGONOMICS SUITES PASSED!")
