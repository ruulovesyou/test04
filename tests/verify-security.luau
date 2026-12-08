-- tests/verify-security.luau
-- Expanded 10-group SecureMode V2 verification matrix:
-- capability negotiation, config precedence/conflicts, profiles & fail-closed,
-- transactional replacement, race conditions & concurrent windows, 3-layer ZeroAsset,
-- lifecycle-only respawn, idempotent disposal & 50-cycle leak stress, bounded diagnostics,
-- and attribute isolation / dynamic inheritance.

local function assertEq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("Assertion failed: %s (got %s, expected %s)", msg or "", tostring(actual), tostring(expected)), 2)
    end
end

local function assertTrue(cond, msg)
    if not cond then
        error("Assertion failed: " .. tostring(msg or "expected true"), 2)
    end
end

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
    function sig:__count()
        return #listeners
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

-- Controllable task scheduler with active timer/thread tracking
local now = 0
local delayedQueue = {}
local activeTaskCancelEnabled = true
task = {
    spawn = function(fn, ...)
        local co = coroutine.create(fn)
        local ok, err = coroutine.resume(co, ...)
        if not ok then error(err, 0) end
        return co
    end,
    defer = function(fn, ...)
        local item = { at = now, fn = fn, args = { ... }, cancelled = false }
        table.insert(delayedQueue, item)
        return item
    end,
    delay = function(sec, fn, ...)
        local item = { at = now + (sec or 0), fn = fn, args = { ... }, cancelled = false, tb = debug.traceback("delay", 2) }
        table.insert(delayedQueue, item)
        return item
    end,
    cancel = function(handle)
        if type(handle) == "table" then handle.cancelled = true end
    end,
    wait = function(sec)
        now += (sec or 0.016)
    end,
}

local function pendingDelayedCount()
    local n = 0
    for _, item in ipairs(delayedQueue) do
        if not item.cancelled then n += 1 end
    end
    return n
end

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

-- Track raw asset property writes & property-signal subscriptions for Layer 1 & Layer 3 verification
local rawAssetWriteLog = {}
local nonAssetPropSignalCount = 0
local assetClassSet = {
    ImageLabel = true, ImageButton = true, Sound = true,
    Decal = true, Texture = true, MeshPart = true, SpecialMesh = true, ScrollingFrame = true,
}

local function makeInstance(className)
    local props = {
        Name = className, ClassName = className, Parent = nil, Visible = true, Active = true,
        Interactable = true, Selectable = true, TextEditable = true, ScrollingEnabled = true,
        ClipsDescendants = false, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        TextColor3 = Color3.fromRGB(255, 255, 255), ImageColor3 = Color3.fromRGB(255, 255, 255),
        Image = "", HoverImage = "", PressedImage = "", SoundId = "", Texture = "", MeshId = "",
        Text = "", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(200, 30),
        AnchorPoint = Vector2.zero, ZIndex = 1, LayoutOrder = 0, Scale = 1, TextSize = 12,
        AbsolutePosition = Vector2.new(20, 20), AbsoluteSize = Vector2.new(300, 30),
        CanvasPosition = Vector2.zero, IgnoreGuiInset = false, DisplayOrder = 0, ResetOnSpawn = false,
        AutomaticSize = Enum.AutomaticSize.None, TextFits = true, ScrollBarThickness = 2,
    }
    local children, attrs, propSignals, attrSignals, destroyed, obj = {}, {}, {}, {}, false, nil
    local rejectParenting = false
    local throwOnParenting = false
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
        if not assetClassSet[props.ClassName] and (propName == "Image" or propName == "SoundId" or propName == "Texture" or propName == "MeshId") then
            nonAssetPropSignalCount += 1
        end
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
    function methods:__setRejectParenting(v) rejectParenting = v end
    function methods:__setThrowOnParenting(v) throwOnParenting = v end
    function methods:__isRejecting() return rejectParenting end
    function methods:__isThrowing() return throwOnParenting end
    function methods:__isDestroyed() return destroyed end

    obj = setmetatable({ __isInstance = true, __events = events, __props = props }, {
        __index = function(_, k)
            if methods[k] ~= nil then return methods[k] end
            if events[k] ~= nil then return events[k] end
            return props[k]
        end,
        __newindex = function(self, k, v)
            if k == "Parent" then
                if destroyed then error("The Parent property of " .. props.ClassName .. " is locked") end
                if v and v.__isThrowing and v:__isThrowing() then
                    error("CoreGui access denied by host")
                end
                if v and v.__isRejecting and v:__isRejecting() then
                    -- Simulate silent hook stripping Parent back to nil
                    if props.Parent and props.Parent.__removeChild then props.Parent:__removeChild(self) end
                    props.Parent = nil
                    events.AncestryChanged:Fire(self, nil)
                    return
                end
                if props.Parent and props.Parent.__removeChild then props.Parent:__removeChild(self) end
                props.Parent = v
                if v and v.__addChild then v:__addChild(self) end
                events.AncestryChanged:Fire(self, v)
            else
                if (k == "Image" or k == "HoverImage" or k == "PressedImage" or k == "SoundId" or k == "Texture" or k == "MeshId")
                    and type(v) == "string" and v ~= ""
                then
                    table.insert(rawAssetWriteLog, { name = props.Name, prop = k, val = v })
                end
                props[k] = v
                if propSignals[k] then propSignals[k]:Fire() end
            end
        end,
    })
    return obj
end

Instance = { new = makeInstance }

-- Controllable host environment (lets tests switch between Studio, Isolated, Protected CoreGui, Restricted, Broken-API hosts)
local playerGui = makeInstance("PlayerGui")
playerGui.Name = "PlayerGui"
local localPlayer = makeInstance("Player")
localPlayer.Name = "SecTester"
localPlayer.UserId = 99999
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

local activeTweenCount = 0
local hostState = {
    isStudio = false,
    coreGuiEnabled = true,
    httpGuidEnabled = true,
    protectCalled = 0,
}

local services = {
    Players = { LocalPlayer = localPlayer, PlayerRemoving = makeSignal() },
    CoreGui = coreGui,
    Workspace = ws,
    RunService = {
        IsStudio = function() return hostState.isStudio end,
        RenderStepped = makeSignal(),
        Heartbeat = makeSignal(),
    },
    UserInputService = {
        InputBegan = makeSignal(),
        InputChanged = makeSignal(),
        InputEnded = makeSignal(),
        IsKeyDown = function() return false end,
        GetFocusedTextBox = function() return nil end,
        GetMouseLocation = function() return Vector2.new(100, 100) end,
    },
    TweenService = {
        Create = function(_, inst, _info, targetProps)
            local sig = makeSignal()
            local cancelled = false
            local tw = { Completed = sig }
            function tw:Play()
                activeTweenCount += 1
                for k, v in pairs(targetProps) do pcall(function() inst[k] = v end) end
                if not cancelled then
                    activeTweenCount = math.max(0, activeTweenCount - 1)
                    sig:Fire()
                end
            end
            function tw:Cancel()
                if not cancelled then
                    cancelled = true
                    activeTweenCount = math.max(0, activeTweenCount - 1)
                end
            end
            return tw
        end,
    },
    HttpService = {
        GenerateGUID = function()
            if not hostState.httpGuidEnabled then error("HttpService disabled") end
            return "11223344-5566-7788-99aa-bbccddeeff00"
        end,
        JSONEncode = function(_, _v) return "{}" end,
        JSONDecode = function(_, _s) return {} end,
    },
    TextService = { GetTextSize = function(_, text, sz) return Vector2.new(#tostring(text) * math.floor(sz * 0.55), sz + 4) end },
    GuiService = { GetGuiInset = function() return Vector2.zero, Vector2.zero end },
}

game = {
    GetService = function(_, name)
        if name == "CoreGui" and not hostState.coreGuiEnabled then return nil end
        return services[name]
    end,
}

local hostGenv = {}
getgenv = function() return hostGenv end
gethui = function() return hiddenUi end
cloneref = function(x) return x end
protect_gui = function(_g) hostState.protectCalled += 1 end

local SubUI = require("./dist/SubUI")
local Security = SubUI.Security

local function resetHost()
    table.clear(hostGenv)
    SubUI:SetSecureMode(nil)
    SubUI:SetSecurityProfile(nil)
    SubUI:SetZeroAsset(nil)
    hostState.isStudio = false
    hostState.coreGuiEnabled = true
    hostState.httpGuidEnabled = true
    hostState.protectCalled = 0
    coreGui:__setRejectParenting(false)
    coreGui:__setThrowOnParenting(false)
    robloxGui:__setRejectParenting(false)
    robloxGui:__setThrowOnParenting(false)
    hiddenUi:__setRejectParenting(false)
    hiddenUi:__setThrowOnParenting(false)
    gethui = function() return hiddenUi end
    cloneref = function(x) return x end
    protect_gui = function(_g) hostState.protectCalled += 1 end
    task.cancel = function(handle) if type(handle) == "table" then handle.cancelled = true end end
    Security.probeCapabilities(true)
end

-- ============================================================================
-- GROUP 1: Capability Negotiation & Runtime API Validation
-- ============================================================================
print("[1/10] Testing Capability Negotiation & Runtime API Validation...")
resetHost()
local capsOk = Security.probeCapabilities(true)
assertEq(capsOk.cloneref.validated, true, "Healthy cloneref validated")
assertEq(capsOk.gethui.validated, true, "Healthy gethui validated")
assertEq(capsOk.protectGui.validated, true, "Healthy protectGui validated")
assertEq(capsOk.coreGui.validated, true, "Healthy CoreGui validated")
assertEq(capsOk.robloxGui.validated, true, "Healthy RobloxGui validated")
assertEq(capsOk.httpGuid.validated, true, "Healthy HttpService:GenerateGUID validated")
assertEq(capsOk.taskCancel.validated, true, "Healthy task.cancel validated")

-- Throwing gethui
gethui = function() error("gethui exploded") end
local c1 = Security.probeCapabilities(true)
assertEq(c1.gethui.available, true, "Throwing gethui detected as available")
assertEq(c1.gethui.validated, false, "Throwing gethui rejected")
assertTrue(tostring(c1.gethui.error):find("throw:", 1, true) ~= nil, "Throwing gethui records error")

-- nil-returning gethui
gethui = function() return nil end
local c2 = Security.probeCapabilities(true)
assertEq(c2.gethui.validated, false, "nil-returning gethui rejected")

-- Workspace-returning gethui (invalid container class)
gethui = function() return ws end
local c3 = Security.probeCapabilities(true)
assertEq(c3.gethui.validated, false, "Workspace-returning gethui rejected")
assertTrue(tostring(c3.gethui.error):find("invalid_container_class:Workspace", 1, true) ~= nil, "Invalid class recorded")

-- Throwing cloneref & broken proxy cloneref
cloneref = function() error("cloneref broken") end
local c4 = Security.probeCapabilities(true)
assertEq(c4.cloneref.validated, false, "Throwing cloneref rejected")
assertEq(Security.cloneRef(coreGui), coreGui, "Fallback cloneRef returns original safely")

cloneref = function() return {} end
local c5 = Security.probeCapabilities(true)
assertEq(c5.cloneref.validated, false, "Broken proxy cloneref rejected")

-- Missing HttpService:GenerateGUID & missing task.cancel fallback
hostState.httpGuidEnabled = false
local savedCancel = task.cancel
task.cancel = nil
local c6 = Security.probeCapabilities(true)
assertEq(c6.httpGuid.validated, false, "Broken GenerateGUID detected")
assertEq(c6.taskCancel.validated, false, "Missing task.cancel detected")
local fallbackRand = Security.randomName(16)
assertEq(#fallbackRand, 16, "LCG randomName fallback produces valid 16-char name")
task.cancel = savedCancel

-- Throwing protect_gui safely degrades without crashing mount
resetHost()
gethui = nil
protect_gui = function() error("protect boom") end
Security.probeCapabilities(true)
local wProt = SubUI:CreateWindow({ Name = "ProtFallback", SecureMode = true })
local dProt = wProt:GetSecurityDiagnostics()
assertEq(dProt.mount.tier, "coregui_robloxgui", "Mounted on RobloxGui despite throwing protect_gui")
assertEq(dProt.mount.protected, false, "Marked protected=false when protect_gui threw")
assertTrue(#dProt.fallbacks >= 1, "Fallback recorded for protect_gui failure")
wProt:Destroy()

-- ============================================================================
-- GROUP 2: Explicit Configuration Precedence & Conflict Resolution
-- ============================================================================
print("[2/10] Testing Configuration Precedence & Conflict Resolution...")
resetHost()

-- Precedence: host < library < props
hostGenv.SecureMode = "Strict"
assertEq(Security.resolveContext(nil, SubUI).profile, "Strict", "Tier 4 getgenv Strict resolved")
SubUI:SetSecurityProfile("Balanced")
assertEq(Security.resolveContext(nil, SubUI).profile, "Balanced", "Tier 3 library overrides Tier 4 host")
local ctxProp = Security.resolveContext({ SecurityProfile = "Standard" }, SubUI)
assertEq(ctxProp.profile, "Standard", "Tier 2 props overrides Tier 3 library")

-- Conflict 1: SecureMode = false overrides SecurityProfile = "Strict"
resetHost()
local ctxC1 = Security.resolveContext({ SecureMode = false, SecurityProfile = "Strict" }, SubUI)
assertEq(ctxC1.profile, "Standard", "SecureMode=false overrides SecurityProfile")
assertEq(ctxC1.enabled, false, "SecureMode disabled")
assertTrue(table.find(ctxC1._diag.configConflicts, "conflict:SecureMode=false_overrides_SecurityProfile") ~= nil, "Conflict logged")

-- Conflict 2: SecurityProfile overrides SecureMode string
local ctxC2 = Security.resolveContext({ SecureMode = "Strict", SecurityProfile = "Balanced" }, SubUI)
assertEq(ctxC2.profile, "Balanced", "SecurityProfile wins over SecureMode string")
assertTrue(table.find(ctxC2._diag.configConflicts, "conflict:SecurityProfile_overrides_SecureMode_string") ~= nil, "String conflict logged")

-- Conflict 3: Strict + ZeroAsset = false -> fail-closed abort when FailClosed=true, enforces ZeroAsset=true when FailClosed=false
local okStrictZero, errStrictZero = pcall(function()
    return SubUI:CreateWindow({ Name = "BadStrict", SecureMode = "Strict", ZeroAsset = false })
end)
assertEq(okStrictZero, false, "Strict + ZeroAsset=false fails closed")
assertTrue(tostring(errStrictZero):find("ZeroAsset", 1, true) ~= nil, "Clear conflict message reported")

local wStrictNoFail = SubUI:CreateWindow({ Name = "StrictSoft", SecureMode = "Strict", ZeroAsset = false, FailClosed = false })
assertEq(wStrictNoFail._zeroAsset, true, "Strict enforces ZeroAsset=true even with FailClosed=false")
assertTrue(table.find(wStrictNoFail:GetSecurityDiagnostics().configConflicts, "conflict:Strict_enforces_ZeroAsset") ~= nil, "Conflict logged")
wStrictNoFail:Destroy()

-- Conflict 4: Strict + AllowPlayerGui = true allowed with fallback override logged
local ctxAllowPg = Security.resolveContext({ SecureMode = "Strict", AllowPlayerGui = true }, SubUI)
assertEq(ctxAllowPg.allowPlayerGui, true, "Explicit AllowPlayerGui respected")
assertTrue(table.find(ctxAllowPg._diag.fallbacks, "override:Strict_AllowPlayerGui") ~= nil, "Override logged")

-- Conflict 5: Invalid profile string fails closed under FailClosed, falls back under Balanced/Standard
local okBadProf = pcall(function()
    return SubUI:CreateWindow({ Name = "BadProf", SecurityProfile = "Paranoid", FailClosed = true })
end)
assertEq(okBadProf, false, "Invalid profile aborts under FailClosed")

local ctxBadProfSoft = Security.resolveContext({ SecureMode = true, SecurityProfile = "Paranoid" }, SubUI)
assertEq(ctxBadProfSoft.profile, "Balanced", "Invalid profile with SecureMode=true falls back to Balanced")
assertTrue(table.find(ctxBadProfSoft._diag.configConflicts, "invalid_profile:Paranoid") ~= nil, "Invalid profile logged")

-- Conflict 6: Non-boolean/non-string SecureMode logged instead of silently coerced
local ctxBadType = Security.resolveContext({ SecureMode = 12345 }, SubUI)
assertEq(ctxBadType.profile, "Standard", "Numeric SecureMode does not coerce to true")
assertTrue(#ctxBadType._diag.configConflicts >= 1, "Invalid SecureMode type logged")

-- ============================================================================
-- GROUP 3: Compatibility Profiles & Fail-Closed Across Runtime Environments
-- ============================================================================
print("[3/10] Testing Compatibility Profiles & Runtime Matrix...")
resetHost()

-- Env A: Isolated hidden UI (gethui)
local wIso = SubUI:CreateWindow({ Name = "IsoWin", SecureMode = "Strict" })
local dIso = wIso:GetSecurityDiagnostics()
assertEq(dIso.mount.tier, "gethui", "Isolated host mounts on gethui")
assertEq(dIso.compatibility.tier, "isolated", "Compatibility tier is isolated")
assertEq(dIso.status, "ok", "Status ok")
wIso:Destroy()

-- Env B: Protected CoreGui (no gethui)
resetHost()
gethui = nil
Security.probeCapabilities(true)
local wCg = SubUI:CreateWindow({ Name = "CgWin", SecureMode = "Strict" })
local dCg = wCg:GetSecurityDiagnostics()
assertEq(dCg.mount.tier, "coregui_robloxgui", "Protected CoreGui mounts on RobloxGui")
assertEq(dCg.mount.protected, true, "protect_gui called")
assertEq(dCg.compatibility.tier, "protected_coregui", "Compatibility tier is protected_coregui")
assertEq(hostState.protectCalled >= 1, true, "protect_gui invocation observed")
wCg:Destroy()

-- Env C: Silent Parent rejection hook on RobloxGui falls through to CoreGui
resetHost()
gethui = nil
robloxGui:__setRejectParenting(true)
Security.probeCapabilities(true)
local wFall = SubUI:CreateWindow({ Name = "FallWin", SecureMode = "Strict" })
local dFall = wFall:GetSecurityDiagnostics()
assertEq(dFall.mount.tier, "coregui", "Silent Parent mismatch falls through to CoreGui")
assertTrue(dFall.mount.totalAttempts >= 2, "Failed RobloxGui attempt recorded")
wFall:Destroy()

-- Env D: Studio / PlayerGui-only (no gethui, no CoreGui)
resetHost()
hostState.isStudio = true
gethui = nil
hostState.coreGuiEnabled = false
Security.probeCapabilities(true)

local wStdStudio = SubUI:CreateWindow({ Name = "StudioStd" })
assertEq(wStdStudio:GetSecurityDiagnostics().mount.tier, "playergui", "Standard Studio mounts in PlayerGui")
wStdStudio:Destroy()

local wBalStudio = SubUI:CreateWindow({ Name = "StudioBal", SecureMode = true })
local dBalStudio = wBalStudio:GetSecurityDiagnostics()
assertEq(dBalStudio.profile, "Balanced", "SecureMode=true defaults to Balanced")
assertEq(dBalStudio.mount.tier, "playergui", "Balanced degrades cleanly to PlayerGui")
assertEq(dBalStudio.status, "degraded", "Balanced PlayerGui fallback marks status degraded")
wBalStudio:Destroy()

local okStrictStudio = pcall(function()
    return SubUI:CreateWindow({ Name = "StudioStrict", SecureMode = "Strict" })
end)
assertEq(okStrictStudio, false, "Strict fails closed in PlayerGui-only Studio")

-- Default re-execution replaces previous window even in Standard mode; AllowMultiple=true permits simultaneous windows
resetHost()
local wStdFirst = SubUI:CreateWindow({ Name = "FirstHub" })
local wStdSecond = SubUI:CreateWindow({ Name = "SecondHub" })
assertEq(wStdFirst._destroyed, true, "Re-executing UI deletes previous loaded UI by default")
assertEq(wStdSecond._destroyed, false, "Newly executed UI stays active")
wStdSecond:Destroy()

local wMulti1 = SubUI:CreateWindow({ Name = "SharedTitle", AllowMultiple = true })
local wMulti2 = SubUI:CreateWindow({ Name = "SharedTitle", AllowMultiple = true })
assertEq(wMulti1._destroyed, false, "AllowMultiple=true allows simultaneous windows (1 alive)")
assertEq(wMulti2._destroyed, false, "AllowMultiple=true allows simultaneous windows (2 alive)")
wMulti1:Destroy()
wMulti2:Destroy()

-- ============================================================================
-- GROUP 4: Transactional Window Replacement & Failed Replacement Preservation
-- ============================================================================
print("[4/10] Testing Transactional Window Replacement...")
resetHost()

local winA = SubUI:CreateWindow({ Name = "TxSlot", InstanceId = "hub_main", SecureMode = true })
local guiA = winA._gui
assertEq(winA._destroyed, false, "Window A active")
assertEq(guiA.Parent, hiddenUi, "Window A mounted")

-- Replacement B fails in preflight (Strict + ZeroAsset=false)
local okB1 = pcall(function()
    return SubUI:CreateWindow({ Name = "TxSlot", InstanceId = "hub_main", SecureMode = "Strict", ZeroAsset = false })
end)
assertEq(okB1, false, "Replacement B1 failed as expected")
assertEq(winA._destroyed, false, "Window A preserved untouched after preflight failure")
assertEq(guiA.Parent, hiddenUi, "Window A still mounted after preflight failure")

-- Replacement B2 fails mid-init (mount rejected on explicit invalid/rejecting parent)
local rejectingParent = makeInstance("Folder")
rejectingParent:__setRejectParenting(true)
local okB2 = pcall(function()
    return SubUI:CreateWindow({ Name = "TxSlot", InstanceId = "hub_main", SecureMode = true, Parent = rejectingParent })
end)
assertEq(okB2, false, "Replacement B2 failed at mount stage")
assertEq(winA._destroyed, false, "Window A preserved untouched after mid-init mount failure")
assertEq(guiA.Parent, hiddenUi, "Window A still mounted after mid-init mount failure")

-- Replacement C succeeds -> commits C, disposes A
local winC = SubUI:CreateWindow({ Name = "TxSlot", InstanceId = "hub_main", SecureMode = true })
assertEq(winA._destroyed, true, "Window A cleanly disposed after Window C succeeded")
assertEq(guiA.Parent, nil, "Window A GUI removed from host")
assertEq(winC._destroyed, false, "Window C active")
assertEq(winC:GetSecurityDiagnostics().reexecution.replacedPrevious, true, "replacedPrevious flag recorded")
winC:Destroy()

-- ============================================================================
-- GROUP 5: Race Conditions & Concurrent Windows (Coroutine-Local Context)
-- ============================================================================
print("[5/10] Testing Race Conditions & Concurrent Windows...")
resetHost()

-- Interleaved coroutine test: Strict coroutine yields while Standard coroutine runs
local strictCtx = Security.resolveContext({ SecureMode = "Strict" }, SubUI)
local stdCtx = Security.resolveContext({ SecureMode = false }, SubUI)

local observedInStrict, observedInStd = nil, nil
local coStrict = coroutine.create(function()
    Security.withContext(strictCtx, function()
        coroutine.yield("mid_strict")
        local cur = Security.getCurrentContext()
        observedInStrict = if cur then cur.profile else "nil"
    end)
end)
local coStd = coroutine.create(function()
    Security.withContext(stdCtx, function()
        local cur = Security.getCurrentContext()
        observedInStd = if cur then cur.profile else "nil"
    end)
end)

local ok1 = coroutine.resume(coStrict)
assertTrue(ok1, "coStrict started and yielded")
local ok2 = coroutine.resume(coStd)
assertTrue(ok2, "coStd ran while coStrict was suspended")
local ok3 = coroutine.resume(coStrict)
assertTrue(ok3, "coStrict resumed cleanly")
assertEq(observedInStrict, "Strict", "Suspended Strict coroutine retained its own context")
assertEq(observedInStd, "Standard", "Concurrent Standard coroutine retained its own context")

-- Cross-window callback mutation: Window A (Strict) callback adds control to Window B (Standard)
local winStrict = SubUI:CreateWindow({ Name = "WinStrict", SecureMode = "Strict", AllowMultiple = true })
local winStd = SubUI:CreateWindow({ Name = "WinStd", SecureMode = false, AllowMultiple = true })
local tabStd = winStd:CreateTab("StdTab")
local grpStd = tabStd:CreateGroup("StdGrp")

local crossIconClass = nil
Security.withContext(winStrict._security, function()
    -- Ancestor walk on grpStd._container MUST win over coroutine Strict context
    local ic = SubUI.Icons.create("star", { Parent = grpStd._container })
    crossIconClass = if ic then ic.ClassName else "nil"
end)
assertEq(crossIconClass, "ImageLabel", "Parent ancestor context (Standard) wins over caller coroutine context (Strict)")

-- Concurrent replacement race: two windows racing on the same slot yield 1 survivor
local raceWin1, raceWin2 = nil, nil
local coR1 = coroutine.create(function()
    raceWin1 = SubUI:CreateWindow({ Name = "RaceSlot", InstanceId = "race_1", SecureMode = true })
end)
local coR2 = coroutine.create(function()
    raceWin2 = SubUI:CreateWindow({ Name = "RaceSlot", InstanceId = "race_1", SecureMode = true })
end)
coroutine.resume(coR1)
coroutine.resume(coR2)
assertEq(raceWin1._destroyed, true, "Earlier racing window disposed")
assertEq(raceWin1._gui.Parent, nil, "Earlier racing window GUI unmounted")
assertEq(raceWin2._destroyed, false, "Final racing winner survives")
assertEq(#hiddenUi:GetChildren(), 3, "Only winStrict, winStd, and raceWin2 remain mounted in hiddenUi")
winStrict:Destroy()
winStd:Destroy()
raceWin2:Destroy()

-- ============================================================================
-- GROUP 6: Complete 3-Layer ZeroAsset Enforcement
-- ============================================================================
print("[6/10] Testing 3-Layer ZeroAsset Enforcement...")
resetHost()
table.clear(rawAssetWriteLog)
nonAssetPropSignalCount = 0

local zWin = SubUI:CreateWindow({ Name = "ZeroAudit", SecureMode = "Strict" })
local zTab = zWin:CreateTab("Assets", "zap")
local zGrp = zTab:CreateGroup("Controls", "settings")
zGrp:CreateToggle({ Flag = "z_t", Title = "Toggle", Default = true })
zGrp:CreateSlider({ Flag = "z_s", Title = "Slider", Min = 0, Max = 10, Default = 5 })
zGrp:CreateDropdown({ Flag = "z_d", Title = "Drop", Options = { "X", "Y" }, Default = "X" })
zGrp:CreateInput({ Flag = "z_i", Title = "Secret", Sensitive = true })
zWin:Notify({ Title = "Alert", Content = "Pure code", Duration = 2 })

-- Layer 1: instance.create with external rbxassetid MUST be intercepted BEFORE property setter
local preCount = #rawAssetWriteLog
local l1Img = SubUI.Utility.Instance.create("ImageLabel", {
    Name = "SubUI_SecretName",
    Image = "rbxassetid://999888777",
    Parent = zGrp._container,
})
assertEq(#rawAssetWriteLog, preCount, "Layer 1 blocked rbxassetid BEFORE touching Roblox Image property")
assertEq(l1Img.Image, "", "Layer 1 cleared Image property")
assertEq(l1Img.Name:find("SubUI", 1, true), nil, "Layer 1 stripped SubUI name fingerprint")

-- Layer 1 also blocks external FontFace (custom font rbxassetid)
local l1Font = SubUI.Utility.Instance.create("TextLabel", {
    Name = "CustomFontLabel",
    FontFace = { Family = "rbxassetid://12187365364" },
    Parent = zGrp._container,
})
assertEq(l1Font.FontFace, nil, "Layer 1 blocked external rbxassetid FontFace")
assertTrue(zWin:GetSecurityDiagnostics().integrity.ok, "Environment integrity check reports ok")

-- Strict blocks ForceAsset = true
local forcedIc = SubUI.Icons.create("star", { Parent = zGrp._container, ForceAsset = true })
assertEq(forcedIc.ClassName, "TextLabel", "Strict blocks ForceAsset=true and emits pure-code TextLabel")

-- Layer 2: raw Instance.new bypass inserted dynamically caught by DescendantAdded
local rawImg = Instance.new("ImageLabel")
rawImg.Name = "DynamicBypassImg"
rawImg.Image = "rbxthumb://type=Asset&id=12345"
rawImg.Parent = zGrp._container
assertEq(rawImg.Image, "", "Layer 2 neutralized dynamic raw ImageLabel on DescendantAdded")

-- Layer 3: post-mount property mutation on ImageLabel and Sound neutralized immediately
rawImg.Image = "rbxassetid://555444333"
assertEq(rawImg.Image, "", "Layer 3 neutralized post-mount Image mutation")

local rawSound = Instance.new("Sound")
rawSound.Name = "DynamicSound"
rawSound.Parent = zGrp._container
rawSound.SoundId = "https://example.com/sound.ogg"
assertEq(rawSound.SoundId, "", "Layer 3 neutralized post-mount SoundId mutation")

-- Verify 0 asset-mutation property signals attached to non-asset Frame/TextLabel/TextButton
assertEq(nonAssetPropSignalCount, 0, "Zero asset-mutation GetPropertyChangedSignal listeners on non-asset GuiObjects")

local finalAudit = zWin:AuditAssets()
assertEq(finalAudit.clean, true, "Final asset audit is 100% clean")
assertTrue(zWin:GetSecurityDiagnostics().assetAudit.neutralizedCount >= 4, "All violations logged and neutralized")
zWin:Destroy()

-- ============================================================================
-- GROUP 7: Lifecycle-Only Respawn Persistence (Respecting Intentional Removal)
-- ============================================================================
print("[7/10] Testing Lifecycle-Only Respawn Persistence...")
resetHost()
gethui = nil
hostState.coreGuiEnabled = false
Security.probeCapabilities(true)

local rWin = SubUI:CreateWindow({ Name = "RespawnTest", SecureMode = true })
assertEq(rWin:GetSecurityDiagnostics().mount.tier, "playergui", "Mounted on PlayerGui")

-- (a) Intentional external Parent = nil OUTSIDE respawn must NOT auto-remount
rWin._gui.Parent = nil
assertEq(rWin._gui.Parent, nil, "External Parent=nil outside respawn is NOT fought by AncestryChanged")

-- (b) Legitimate CharacterAdded recovers unparented live GUI
localPlayer.CharacterAdded:Fire(makeInstance("Model"))
assertEq(rWin._gui.Parent, playerGui, "CharacterAdded recovered live GUI into PlayerGui")
assertEq(rWin:GetSecurityDiagnostics().respawn.remountCount, 1, "remountCount incremented")

-- (c) Replacement PlayerGui on LocalPlayer.ChildAdded migrates GUI
local newPlayerGui = makeInstance("PlayerGui")
newPlayerGui.Name = "PlayerGui"
playerGui.Parent = nil
newPlayerGui.Parent = localPlayer
assertEq(rWin._gui.Parent, newPlayerGui, "GUI migrated to replacement PlayerGui on ChildAdded")
assertEq(rWin:GetSecurityDiagnostics().respawn.remountCount, 2, "Migration counted")

-- Restore canonical playerGui for remaining tests
playerGui = newPlayerGui

-- (d) Intentional Detach() is respected across CharacterAdded
rWin:Detach()
assertEq(rWin._gui.Parent, nil, "Detach unparented GUI")
localPlayer.CharacterAdded:Fire(makeInstance("Model"))
assertEq(rWin._gui.Parent, nil, "CharacterAdded does NOT revive intentionally Detached GUI")

-- (e) Intentional Destroy() is respected across CharacterAdded
rWin:Destroy()
localPlayer.CharacterAdded:Fire(makeInstance("Model"))
assertEq(rWin._gui.Parent, nil, "CharacterAdded does NOT revive Destroyed GUI")

-- ============================================================================
-- GROUP 8: Idempotent Disposal & 50-Cycle Leak Stress Test
-- ============================================================================
print("[8/10] Testing Idempotent Disposal & 50-Cycle Leak Stress...")
resetHost()

local baseUisBegan = services.UserInputService.InputBegan:__count()
local baseUisEnded = services.UserInputService.InputEnded:__count()
local basePlrRem = services.Players.PlayerRemoving:__count()
local baseCharAdd = localPlayer.CharacterAdded:__count()
local baseHiddenChildren = #hiddenUi:GetChildren()

for cycle = 1, 50 do
    local w = SubUI:CreateWindow({ Name = "Stress_" .. cycle, SecureMode = (cycle % 2 == 0) })
    local t = w:CreateTab("Tab", "zap")
    local g = t:CreateGroup("Grp", "settings")
    g:CreateToggle({ Flag = "st_t", Title = "T", Default = true })
    g:CreateSlider({ Flag = "st_s", Title = "S", Min = 0, Max = 100, Default = 50 })
    g:CreateButton({ Flag = "st_b", Title = "B", ButtonText = "Go" })
    w:Notify({ Title = "Toast", Content = "Cycle " .. cycle, Duration = 10 })
    w._tooltip:Show(w._mainFrame, "Tip " .. cycle)
    w._popover:OpenSettings(w._mainFrame)

    -- Idempotent triple Destroy + double scope clean
    w:Destroy()
    w:Destroy()
    w:Destroy()
    w._scope:clean()
    assertEq(w._state, "disposed", "Window state is disposed")
    assertEq(#w._themeBinder._bindings, 0, "Theme bindings = 0 on cycle " .. cycle)
    assertEq(#w._themeBinder._callbacks, 0, "Theme callbacks = 0 on cycle " .. cycle)
end

assertEq(services.UserInputService.InputBegan:__count(), baseUisBegan, "Zero leaked UIS.InputBegan connections after 50 cycles")
assertEq(services.UserInputService.InputEnded:__count(), baseUisEnded, "Zero leaked UIS.InputEnded connections after 50 cycles")
assertEq(services.Players.PlayerRemoving:__count(), basePlrRem, "Zero leaked PlayerRemoving connections after 50 cycles")
assertEq(localPlayer.CharacterAdded:__count(), baseCharAdd, "Zero leaked CharacterAdded connections after 50 cycles")
assertEq(#hiddenUi:GetChildren(), baseHiddenChildren, "Zero leaked ScreenGuis in hiddenUi after 50 cycles")
if pendingDelayedCount() ~= 0 then
    for _, it in ipairs(delayedQueue) do
        if not it.cancelled then
            print("FIRST UNCANCELLED DELAY:", it.tb)
            break
        end
    end
end
assertEq(pendingDelayedCount(), 0, "Zero uncancelled delayed timers/toasts after 50 cycles")
assertEq(activeTweenCount, 0, "Zero active tweens remaining after 50 cycles")

-- ============================================================================
-- GROUP 9: Bounded Diagnostic History & Snapshot Immutability
-- ============================================================================
print("[9/10] Testing Bounded Diagnostic History & Snapshot Immutability...")
resetHost()

local bWin = SubUI:CreateWindow({ Name = "BoundedDiag", SecureMode = true })
local bImg = Instance.new("ImageLabel")
bImg.Parent = bWin._mainFrame

-- Trigger 60 asset mutation violations
for i = 1, 60 do
    bImg.Image = "rbxassetid://" .. tostring(10000 + i)
end

-- Trigger 25 failed Strict inits
for i = 1, 25 do
    pcall(function()
        SubUI:CreateWindow({ Name = "Fail_" .. i, SecureMode = "Strict", ZeroAsset = false })
    end)
end

-- Trigger 20 respawn remounts
for i = 1, 20 do
    bWin._gui.Parent = nil
    localPlayer.CharacterAdded:Fire(makeInstance("Model"))
end

local snap1 = bWin:GetSecurityDiagnostics()
assertEq(snap1.assetAudit.totalViolations >= 60, true, "Monotonic violation counter tracks all 60+ events")
assertEq(#snap1.assetAudit.violations <= 32, true, "Retained violation list capped at <= 32")
assertEq(snap1.respawn.remountCount, 20, "Monotonic remountCount tracks all 20 recoveries")
assertEq(#snap1.respawn.events <= 16, true, "Retained respawn events capped at <= 16")

local gFails = Security.getGlobalFailures()
assertEq(gFails.total >= 25, true, "Global failure monotonic counter tracks all 25+ failures")
assertEq(#gFails.recent <= 16, true, "Global recent failures capped at <= 16")

-- Snapshot immutability check
snap1.profile = "MUTATED"
snap1.assetAudit.totalViolations = 0
table.insert(snap1.fallbacks, "FAKE")
local snap2 = bWin:GetSecurityDiagnostics()
assertEq(snap2.profile, "Balanced", "Mutating returned snapshot does not alter internal profile")
assertTrue(snap2.assetAudit.totalViolations >= 60, "Mutating returned snapshot does not alter internal totals")
assertEq(table.find(snap2.fallbacks, "FAKE"), nil, "Mutating returned snapshot arrays does not alter internal arrays")
bWin:Destroy()

-- ============================================================================
-- GROUP 10: Attribute Isolation & Dynamic Component Inheritance
-- ============================================================================
print("[10/10] Testing Attribute Isolation & Dynamic Inheritance...")
resetHost()

local aWin = SubUI:CreateWindow({ Name = "AttrIso", SecureMode = true })
local aTab = aWin:CreateTab("IsoTab", "shield")
local aGrp = aTab:CreateGroup("IsoGrp", "sliders")
local aTog = aGrp:CreateToggle({ Flag = "iso_t", Title = "Tog", Default = false })
local aBtn = aGrp:CreateButton({ Flag = "iso_b", Title = "Btn", ButtonText = "Run", Disabled = true })
aWin:SetControlDisabled("iso_t", true)
aWin._pins["iso_t"] = true
aWin:_renderFavorites()
aWin._popover:OpenSettings(aWin._mainFrame)
aWin:Notify({ Title = "Dyn", Content = "Inherited", Duration = 2 })

-- Verify 0 "SubUI*" attributes anywhere in tree
local leakedAttrs = {}
local function scanAttrs(inst)
    for k in pairs(inst:GetAttributes()) do
        if tostring(k):find("SubUI", 1, true) then
            table.insert(leakedAttrs, inst.Name .. "." .. tostring(k))
        end
    end
    for _, c in ipairs(inst:GetChildren()) do
        scanAttrs(c)
    end
end
scanAttrs(aWin._gui)
assertEq(#leakedAttrs, 0, "Zero SubUI* attributes on any Instance under SecureMode")
assertEq(SubUI.Utility.Instance.isInteractive(aBtn._row), false, "Weak-table disabled state still blocks interaction")
assertEq(SubUI.Utility.Instance.isInteractive(aTog._row), false, "SetControlDisabled weak-table state still blocks interaction")
assertEq(aWin:AuditAssets().clean, true, "All dynamically added tabs/favorites/settings/toasts inherited ZeroAsset")
aWin:Destroy()

-- ============================================================================
-- GROUP 11: Mid-Session Capability Failure, Service Isolation & External Destroy
-- ============================================================================
print("[11/11] Testing Mid-Session Capability Failure, Service Isolation & External Destroy...")
resetHost()

-- 1. Mid-session gethui() throw invalidates cachedCaps.gethui and falls back cleanly
local throwGethui = false
gethui = function()
    if throwGethui then
        error("mid-session gethui failure")
    end
    return hiddenUi
end
SubUI:ProbeSecurityCapabilities(true)
throwGethui = true
local midWin = SubUI:CreateWindow({ Name = "MidSessionFallback", SecureMode = "Strict" })
local midDiag = midWin:GetSecurityDiagnostics()
assertEq(midDiag.mount.tier, "coregui_robloxgui", "Mid-session gethui throw falls back to coregui_robloxgui")
local postCaps = SubUI:ProbeSecurityCapabilities(false)
assertEq(postCaps.gethui.validated, false, "cachedCaps.gethui.validated invalidated after runtime throw")
midWin:Destroy()
throwGethui = false
gethui = function() return hiddenUi end

-- 2. preflight() last-chance re-probe recovers when container becomes ready after load
gethui = nil
hostState.coreGuiEnabled = false
SubUI:ProbeSecurityCapabilities(true)
hostState.coreGuiEnabled = true
local recWin = SubUI:CreateWindow({ Name = "PreflightReprobe", SecureMode = "Strict" })
assertEq(recWin:GetSecurityDiagnostics().mount.tier, "coregui_robloxgui", "preflight() re-probes before fail-closed abort")
recWin:Destroy()
gethui = function() return hiddenUi end
SubUI:ProbeSecurityCapabilities(true)

-- 3. positionEngine routes Workspace & GuiService through cloneref / security.getService
local clonedServices = {}
local origCloneRef = cloneref
cloneref = function(obj)
    if obj == services.Workspace then clonedServices.Workspace = true
    elseif obj == services.GuiService then clonedServices.GuiService = true end
    return origCloneRef(obj)
end
SubUI:ProbeSecurityCapabilities(true)
local isoWin = SubUI:CreateWindow({ Name = "SvcIso", SecureMode = true })
isoWin._popover:OpenSettings(isoWin._mainFrame)
assertTrue(clonedServices.Workspace == true, "positionEngine queries Workspace via cloneref")
assertTrue(clonedServices.GuiService == true, "positionEngine queries GuiService via cloneref")
cloneref = origCloneRef
SubUI:ProbeSecurityCapabilities(true)

-- 4. External ScreenGui:Destroy() triggers window:Destroy() and releases slot
local extGui = isoWin._gui
extGui:Destroy()
assertEq(isoWin._state, "disposed", "External ScreenGui:Destroy() disposes window")
assertEq(isoWin.Unloaded, true, "External ScreenGui:Destroy() marks Unloaded = true")

print("ALL 11 SECUREMODE V2 VERIFICATION GROUPS PASSED!")
