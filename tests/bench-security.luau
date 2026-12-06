-- tests/bench-security.luau
-- Deterministic performance benchmark comparing Standard, Balanced, and Strict modes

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
    function sig:Fire(...)
        for _, fn in ipairs(table.clone(listeners)) do fn(...) end
    end
    return sig
end

Vector2 = {}
Vector2.__index = Vector2
function Vector2.new(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, Vector2) end
Vector2.zero = Vector2.new(0, 0)
Vector2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
Vector2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end

UDim = { new = function(s, o) return { Scale = s or 0, Offset = o or 0 } end }
UDim2 = {}
UDim2.__index = UDim2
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
    local mx, mn = math.max(r, g, b), math.min(r, g, b)
    local d = mx - mn
    local h = 0
    if d > 1e-6 then
        if mx == r then h = ((g - b) / d) % 6
        elseif mx == g then h = (b - r) / d + 2
        else h = (r - g) / d + 4 end
        h = h / 6
    end
    return h, if mx == 0 then 0 else d / mx, mx
end
function Color3:Lerp(other, alpha)
    return Color3.new(self.R + (other.R - self.R) * alpha, self.G + (other.G - self.G) * alpha, self.B + (other.B - self.B) * alpha)
end
Color3.__eq = function(a, b) return math.abs(a.R - b.R) < 1e-3 and math.abs(a.G - b.G) < 1e-3 and math.abs(a.B - b.B) < 1e-3 end

TweenInfo = { new = function(t, st, dir) return { Time = t or 0.15, EasingStyle = st, EasingDirection = dir } end }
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
        if mt == UDim2 then return "UDim2" end
        if v.__isInstance then return "Instance" end
        if v.EnumType then return "EnumItem" end
    end
    return realTypeof(v)
end

local delayedQueue = {}
task = {
    spawn = function(fn, ...) fn(...) end,
    defer = function(fn, ...) fn(...) end,
    delay = function(_sec, fn, ...)
        local item = { fn = fn, args = { ... }, cancelled = false }
        table.insert(delayedQueue, item)
        return item
    end,
    cancel = function(handle) if type(handle) == "table" then handle.cancelled = true end end,
    wait = function() end,
}

local propSignalCount = 0
local function makeInstance(className)
    local props = {
        Name = className, ClassName = className, Parent = nil, Visible = true, Active = true,
        Interactable = true, Selectable = true, TextEditable = true, ScrollingEnabled = true,
        ClipsDescendants = false, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        TextColor3 = Color3.fromRGB(255, 255, 255), ImageColor3 = Color3.fromRGB(255, 255, 255),
        Image = "", Text = "", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(200, 30),
        AnchorPoint = Vector2.zero, ZIndex = 1, LayoutOrder = 0, Scale = 1, TextSize = 12,
        AbsolutePosition = Vector2.new(20, 20), AbsoluteSize = Vector2.new(300, 30),
        CanvasPosition = Vector2.zero, IgnoreGuiInset = false, DisplayOrder = 0, ResetOnSpawn = false,
        AutomaticSize = Enum.AutomaticSize.None, TextFits = true, ScrollBarThickness = 2,
    }
    local children, attrs, propSignals, attrSignals, destroyed, obj = {}, {}, {}, {}, false, nil
    local events = {
        Destroying = makeSignal(), AncestryChanged = makeSignal(), DescendantAdded = makeSignal(),
        MouseEnter = makeSignal(), MouseLeave = makeSignal(), MouseButton1Click = makeSignal(),
        InputBegan = makeSignal(), InputEnded = makeSignal(), InputChanged = makeSignal(),
        Focused = makeSignal(), FocusLost = makeSignal(), ChildAdded = makeSignal(),
        SelectionGained = makeSignal(), SelectionLost = makeSignal(),
    }
    local function bubbleDescendantAdded(ancestor, added)
        local cur = ancestor
        while cur do
            if cur.__events and cur.__events.DescendantAdded then
                cur.__events.DescendantAdded:Fire(added)
            end
            cur = cur.Parent
        end
    end
    local methods = {}
    function methods:IsA(cls)
        if cls == props.ClassName or cls == "Instance" then return true end
        if cls == "GuiObject" then
            return props.ClassName == "Frame" or props.ClassName == "TextButton" or props.ClassName == "TextLabel"
                or props.ClassName == "TextBox" or props.ClassName == "ScrollingFrame" or props.ClassName == "ImageLabel"
                or props.ClassName == "ImageButton"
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
    function methods:GetPropertyChangedSignal(propName)
        propSignalCount += 1
        if not propSignals[propName] then propSignals[propName] = makeSignal() end
        return propSignals[propName]
    end
    function methods:SetAttribute(k, v)
        attrs[k] = v
        if attrSignals[k] then attrSignals[k]:Fire() end
    end
    function methods:GetAttribute(k) return attrs[k] end
    function methods:GetAttributes() return table.clone(attrs) end
    function methods:GetAttributeChangedSignal(k)
        if not attrSignals[k] then attrSignals[k] = makeSignal() end
        return attrSignals[k]
    end
    function methods:CaptureFocus() events.Focused:Fire() end
    function methods:ReleaseFocus() events.FocusLost:Fire(true) end
    function methods:Destroy()
        if destroyed then return end
        destroyed = true
        events.Destroying:Fire()
        for _, c in ipairs(table.clone(children)) do c:Destroy() end
        if props.Parent and props.Parent.__removeChild then props.Parent:__removeChild(self) end
        props.Parent = nil
    end
    function methods:__addChild(ch)
        table.insert(children, ch)
        events.ChildAdded:Fire(ch)
        bubbleDescendantAdded(self, ch)
    end
    function methods:__removeChild(ch)
        for i = #children, 1, -1 do if children[i] == ch then table.remove(children, i); break end end
    end

    obj = setmetatable({ __isInstance = true, __events = events, __props = props }, {
        __index = function(_, k)
            if methods[k] ~= nil then return methods[k] end
            if events[k] ~= nil then return events[k] end
            return props[k]
        end,
        __newindex = function(self, k, v)
            if k == "Parent" then
                if destroyed then error("The Parent property is locked") end
                if props.Parent and props.Parent.__removeChild then props.Parent:__removeChild(self) end
                props.Parent = v
                if v and v.__addChild then v:__addChild(self) end
                events.AncestryChanged:Fire(self, v)
            else
                props[k] = v
                if propSignals[k] then propSignals[k]:Fire() end
            end
        end,
    })
    return obj
end

Instance = { new = makeInstance }

local playerGui = makeInstance("PlayerGui")
playerGui.Name = "PlayerGui"
local localPlayer = makeInstance("Player")
localPlayer.Name = "BenchUser"
localPlayer.UserId = 10001
localPlayer.CharacterAdded = makeSignal()
playerGui.Parent = localPlayer

local hiddenUi = makeInstance("Folder")
hiddenUi.Name = "HiddenUI"
local coreGui = makeInstance("CoreGui")
local robloxGui = makeInstance("ScreenGui")
robloxGui.Name = "RobloxGui"
robloxGui.Parent = coreGui

local cam = makeInstance("Camera")
cam.ViewportSize = Vector2.new(1280, 720)
local ws = makeInstance("Workspace")
ws.CurrentCamera = cam

local services = {
    Players = { LocalPlayer = localPlayer, PlayerRemoving = makeSignal() },
    CoreGui = coreGui,
    Workspace = ws,
    RunService = { IsStudio = function() return false end, RenderStepped = makeSignal(), Heartbeat = makeSignal() },
    UserInputService = {
        InputBegan = makeSignal(), InputChanged = makeSignal(), InputEnded = makeSignal(),
        IsKeyDown = function() return false end,
        GetFocusedTextBox = function() return nil end,
        GetMouseLocation = function() return Vector2.new(100, 100) end,
    },
    TweenService = {
        Create = function(_, inst, _info, targetProps)
            local sig = makeSignal()
            return {
                Completed = sig,
                Play = function()
                    for k, v in pairs(targetProps) do pcall(function() inst[k] = v end) end
                    sig:Fire()
                end,
                Cancel = function() end,
            }
        end,
    },
    HttpService = {
        GenerateGUID = function() return "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee" end,
        JSONEncode = function(_, _v) return "{}" end,
        JSONDecode = function(_, _s) return {} end,
    },
    TextService = { GetTextSize = function(_, text, sz) return Vector2.new(#tostring(text) * math.floor(sz * 0.55), sz + 4) end },
    GuiService = { GetGuiInset = function() return Vector2.zero, Vector2.zero end },
}

game = {
    GetService = function(_, name) return services[name] end,
}

local hostGenv = {}
getgenv = function() return hostGenv end
gethui = function() return hiddenUi end
cloneref = function(x) return x end
protect_gui = function(_g) end

local SubUI = require("./dist/SubUI")

local function stats(samples)
    table.sort(samples)
    local sum = 0
    for _, v in ipairs(samples) do sum += v end
    local mean = sum / math.max(1, #samples)
    local p95Idx = math.min(#samples, math.max(1, math.ceil(#samples * 0.95)))
    return mean, samples[p95Idx]
end

local function build100Controls(win)
    local t = win:CreateTab("Bench", "zap")
    local g1 = t:CreateGroup("Group A", "sliders")
    local g2 = t:CreateGroup("Group B", "settings")
    for i = 1, 20 do g1:CreateToggle({ Flag = "tog_" .. i, Title = "Toggle " .. i, Default = (i % 2 == 0) }) end
    for i = 1, 20 do g1:CreateSlider({ Flag = "sld_" .. i, Title = "Slider " .. i, Min = 0, Max = 100, Default = i }) end
    for i = 1, 15 do g1:CreateDropdown({ Flag = "drp_" .. i, Title = "Drop " .. i, Options = { "A", "B", "C" }, Default = "A" }) end
    for i = 1, 15 do g2:CreateButton({ Flag = "btn_" .. i, Title = "Btn " .. i, ButtonText = "Run" }) end
    for i = 1, 15 do g2:CreateInput({ Flag = "inp_" .. i, Title = "Input " .. i, Default = "val" }) end
    for i = 1, 10 do g2:CreateKeybind({ Flag = "key_" .. i, Title = "Key " .. i, Default = "F" }) end
    for i = 1, 5 do g2:CreateColorPicker({ Flag = "clr_" .. i, Title = "Color " .. i, Default = Color3.fromRGB(100, 150, 200) }) end
    return t, g1
end

local function runProfile(label, winProps)
    local ITERS = 20
    local initSamples, buildSamples, themeSamples, burstSamples, destroySamples = {}, {}, {}, {}, {}

    -- Warmup
    local w0 = SubUI:CreateWindow(winProps)
    build100Controls(w0)
    w0:Destroy()
    table.clear(delayedQueue)

    for iter = 1, ITERS do
        local t0 = os.clock()
        local win = SubUI:CreateWindow(winProps)
        local t1 = os.clock()
        local _tab, grp = build100Controls(win)
        local t2 = os.clock()

        for _, th in ipairs({ "Original", "Obsidian", "Graphite", "Midnight", "Titanium", "Porcelain" }) do
            win:SetTheme(th)
        end
        local t3 = os.clock()

        for j = 1, 100 do
            local f = Instance.new("Frame")
            f.Name = "Dyn_" .. j
            local lbl = Instance.new("TextLabel")
            lbl.Text = "Item " .. j
            lbl.Parent = f
            f.Parent = grp._container
        end
        local t4 = os.clock()

        win:Destroy()
        local t5 = os.clock()
        table.clear(delayedQueue)

        initSamples[iter] = (t1 - t0) * 1000
        buildSamples[iter] = (t2 - t1) * 1000
        themeSamples[iter] = (t3 - t2) * 1000
        burstSamples[iter] = (t4 - t3) * 1000
        destroySamples[iter] = (t5 - t4) * 1000
    end

    -- 50-cycle memory retention check
    collectgarbage("collect")
    local memBefore = collectgarbage("count")
    for c = 1, 50 do
        local w = SubUI:CreateWindow(winProps)
        local t = w:CreateTab("Stress")
        local g = t:CreateGroup("G")
        g:CreateToggle({ Flag = "st_t", Title = "T", Default = true })
        g:CreateSlider({ Flag = "st_s", Title = "S", Min = 0, Max = 10, Default = 5 })
        w:Notify({ Title = "Hi", Content = "Toast", Duration = 5 })
        w:Destroy()
        table.clear(delayedQueue)
    end
    collectgarbage("collect")
    local memAfter = collectgarbage("count")

    local im, ip = stats(initSamples)
    local bm, bp = stats(buildSamples)
    local tm, _ = stats(themeSamples)
    local dm, _ = stats(burstSamples)
    local xm, xp = stats(destroySamples)

    print(string.format(
        "[%s] init=%.3fms(p95=%.3fms) | 100ctrl=%.3fms(p95=%.3fms) | 6themes=%.3fms | 100dyn=%.3fms | destroy=%.3fms(p95=%.3fms) | 50cycMemDelta=%.1fKB",
        label, im, ip, bm, bp, tm, dm, xm, xp, memAfter - memBefore
    ))
end

print("=== SubUI Performance Benchmark (20 iters + 50-cycle heap check) ===")
runProfile("Standard", { Name = "BenchStd", SecureMode = false })
runProfile("Balanced", { Name = "BenchBal", SecureMode = true })
if SubUI.Security ~= nil then
    runProfile("Strict", { Name = "BenchStr", SecureMode = "Strict" })
end
