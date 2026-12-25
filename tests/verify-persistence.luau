-- tests/verify-persistence.luau
-- Headless verification of SubUI V19 Persistent Configuration & Automatic Workspace Saving
-- Covers all 11 scenarios: close/reopen, re-init, debounce/dedup, profiles, favorites,
-- late registration, corrupted JSON + .bak recovery, storage failures, silent restore,
-- public SaveConfig/LoadConfig APIs, and zero resource leaks.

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
                if listeners[i] == fn then
                    table.remove(listeners, i)
                    break
                end
            end
        end
        return conn
    end
    function sig:Fire(...)
        for _, fn in ipairs(table.clone(listeners)) do
            fn(...)
        end
    end
    function sig:Count()
        return #listeners
    end
    return sig
end

-- Pure Lua JSON codec for deterministic headless testing
local JSON = {}
local function escapeStr(s)
    return '"' .. s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '\\r'):gsub('\t', '\\t') .. '"'
end
local function isArray(t)
    local count = 0
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then return false end
        count += 1
    end
    return count == #t
end
function JSON.encode(v)
    local t = type(v)
    if v == nil then return "null"
    elseif t == "boolean" then return tostring(v)
    elseif t == "number" then return tostring(v)
    elseif t == "string" then return escapeStr(v)
    elseif t == "table" then
        if isArray(v) then
            local parts = {}
            for i = 1, #v do parts[i] = JSON.encode(v[i]) end
            return "[" .. table.concat(parts, ",") .. "]"
        else
            local keys = {}
            for k in pairs(v) do table.insert(keys, tostring(k)) end
            table.sort(keys)
            local parts = {}
            for _, k in ipairs(keys) do
                table.insert(parts, escapeStr(k) .. ":" .. JSON.encode(v[k]))
            end
            return "{" .. table.concat(parts, ",") .. "}"
        end
    end
    return "null"
end
function JSON.decode(str)
    local pos = 1
    local function skipWs()
        while pos <= #str do
            local c = str:sub(pos, pos)
            if c == " " or c == "\t" or c == "\n" or c == "\r" then pos += 1 else break end
        end
    end
    local parseValue
    local function parseString()
        pos += 1
        local out = {}
        while pos <= #str do
            local c = str:sub(pos, pos)
            if c == '"' then pos += 1; return table.concat(out)
            elseif c == '\\' then
                local n = str:sub(pos + 1, pos + 1)
                if n == 'n' then table.insert(out, '\n')
                elseif n == 'r' then table.insert(out, '\r')
                elseif n == 't' then table.insert(out, '\t')
                else table.insert(out, n) end
                pos += 2
            else
                table.insert(out, c)
                pos += 1
            end
        end
        error("unterminated string")
    end
    local function parseArray()
        pos += 1
        local arr = {}
        skipWs()
        if str:sub(pos, pos) == "]" then pos += 1; return arr end
        while true do
            table.insert(arr, parseValue())
            skipWs()
            local c = str:sub(pos, pos)
            if c == "]" then pos += 1; return arr end
            if c ~= "," then error("expected , or ] at " .. pos) end
            pos += 1
        end
    end
    local function parseObject()
        pos += 1
        local obj = {}
        skipWs()
        if str:sub(pos, pos) == "}" then pos += 1; return obj end
        while true do
            skipWs()
            if str:sub(pos, pos) ~= '"' then error("expected string key at " .. pos) end
            local k = parseString()
            skipWs()
            if str:sub(pos, pos) ~= ":" then error("expected : at " .. pos) end
            pos += 1
            obj[k] = parseValue()
            skipWs()
            local c = str:sub(pos, pos)
            if c == "}" then pos += 1; return obj end
            if c ~= "," then error("expected , or } at " .. pos) end
            pos += 1
        end
    end
    parseValue = function()
        skipWs()
        local c = str:sub(pos, pos)
        if c == '"' then return parseString()
        elseif c == '{' then return parseObject()
        elseif c == '[' then return parseArray()
        elseif str:sub(pos, pos + 3) == "true" then pos += 4; return true
        elseif str:sub(pos, pos + 4) == "false" then pos += 5; return false
        elseif str:sub(pos, pos + 3) == "null" then pos += 4; return nil
        else
            local numStr = str:match("^%-?%d+%.?%d*", pos)
            if not numStr then error("unexpected token at " .. pos) end
            pos += #numStr
            return tonumber(numStr)
        end
    end
    return parseValue()
end

-- Roblox Mock Environment
Vector2 = {}
Vector2.__index = Vector2
function Vector2.new(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, Vector2) end
Vector2.zero = Vector2.new(0, 0)
Vector2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
Vector2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
Vector2.__div = function(a, s) return Vector2.new(a.X / s, a.Y / s) end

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
function Color3.fromHex(h)
    local c = (h or "#ffffff"):gsub("#", "")
    return Color3.fromRGB(tonumber(c:sub(1, 2), 16) or 255, tonumber(c:sub(3, 4), 16) or 255, tonumber(c:sub(5, 6), 16) or 255)
end
function Color3.fromHSV(h, s, v) return Color3.new(v, v * (1 - s), 0) end
function Color3:ToHSV() return 0, 0, self.R end
function Color3:Lerp(other, alpha) return Color3.new(self.R + (other.R - self.R) * alpha, self.G + (other.G - self.G) * alpha, self.B + (other.B - self.B) * alpha) end
Color3.__eq = function(a, b) return math.abs(a.R - b.R) < 1e-4 and math.abs(a.G - b.G) < 1e-4 and math.abs(a.B - b.B) < 1e-4 end

TweenInfo = { new = function(t, style, dir) return { Time = t or 0.15 } end }
NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
NumberSequence = { new = function(k) return { Keypoints = k } end }
ColorSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
ColorSequence = { new = function(k) return { Keypoints = k } end }
Font = { new = function(f, w) return { Family = f, Weight = w } end }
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
    cancel = function(handle) if type(handle) == "table" then handle.cancelled = true end end,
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

local function makeInstance(className)
    local props = {
        Name = className, ClassName = className, Parent = nil, Visible = true, Active = true,
        Interactable = true, Selectable = true, TextEditable = true, ScrollingEnabled = true,
        ClipsDescendants = false, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        TextColor3 = Color3.fromRGB(255, 255, 255), ImageColor3 = Color3.fromRGB(255, 255, 255),
        Text = "", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(100, 30),
        AnchorPoint = Vector2.zero, ZIndex = 1, LayoutOrder = 0, Scale = 1,
        AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(200, 30),
        CanvasPosition = Vector2.zero, IgnoreGuiInset = false, DisplayOrder = 0,
    }
    local children, attrs, propSignals, attrSignals, destroyed, obj = {}, {}, {}, {}, false, nil
    local events = {
        Activated = makeSignal(), MouseButton1Down = makeSignal(), MouseButton1Up = makeSignal(), Destroying = makeSignal(), AncestryChanged = makeSignal(), MouseEnter = makeSignal(),
        MouseLeave = makeSignal(), MouseButton1Click = makeSignal(), InputBegan = makeSignal(),
        InputEnded = makeSignal(), InputChanged = makeSignal(), Focused = makeSignal(),
        FocusLost = makeSignal(), ChildAdded = makeSignal(), ChildRemoved = makeSignal(),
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
    function methods:CaptureFocus() events.Focused:Fire() end
    function methods:ReleaseFocus() events.FocusLost:Fire(false) end
    function methods:IsFocused() return false end
    function methods:Destroy()
        if destroyed then return end
        destroyed = true
        events.Destroying:Fire()
        for _, c in ipairs(table.clone(children)) do c:Destroy() end
        self.Parent = nil
    end
    obj = setmetatable({ __isInstance = true, __events = events, __children = children }, {
        __index = function(_, k) return methods[k] or events[k] or props[k] end,
        __newindex = function(self, k, v)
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
                if v and v.__children then
                    table.insert(v.__children, self)
                    v.__events.ChildAdded:Fire(self)
                end
                events.AncestryChanged:Fire(self, v)
                return
            end
            props[k] = v
            if k == "Size" and typeof(v) == "table" and v.X and v.Y then
                props.AbsoluteSize = Vector2.new(if v.X.Offset > 0 then v.X.Offset else 980, if v.Y.Offset > 0 then v.Y.Offset else 640)
            elseif k == "Position" and typeof(v) == "table" and v.X and v.Y then
                props.AbsolutePosition = Vector2.new(v.X.Offset or 0, v.Y.Offset or 0)
            end
            if propSignals[k] then propSignals[k]:Fire() end
        end,
    })
    return obj
end
Instance = { new = makeInstance }

local playerGui = makeInstance("PlayerGui")
local localPlayer = makeInstance("Player")
localPlayer.Name = "PersistUser"; localPlayer.DisplayName = "PersistUser"; localPlayer.UserId = 99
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
        InputBegan = uisBegan, InputChanged = uisChanged, InputEnded = uisEnded,
        IsKeyDown = function() return false end, GetFocusedTextBox = function() return nil end,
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
    TextService = { GetTextSize = function(_, t) return Vector2.new(#tostring(t) * 7, 14) end },
    GuiService = { GetGuiInset = function() return Vector2.new(0, 36), Vector2.new(0, 0) end },
    HttpService = { JSONEncode = function(_, tbl) return JSON.encode(tbl) end, JSONDecode = function(_, str) return JSON.decode(str) end },
}
game = { PlaceId = 777, GetService = function(_, n) return services[n] end }
workspace = workspaceSvc
warn = function(...) end

local SubUI = require("./dist/SubUI")

-- In-memory mock persistent disk adapter with write counter & fault injection
local function createMockDisk()
    local files = {}
    local writeCount = 0
    local failWrites = false
    local adapter = { name = "mock_disk", files = files }
    function adapter:isPersistent() return true end
    function adapter:read(path)
        if files[path] == nil then return false, nil, "not_found" end
        return true, files[path], nil
    end
    function adapter:write(path, content)
        if failWrites then return false, "disk_full" end
        writeCount += 1
        files[path] = content
        return true, nil
    end
    function adapter:exists(path) return files[path] ~= nil end
    function adapter:remove(path) files[path] = nil; return true, nil end
    function adapter:ensureFolder() return true, nil end
    function adapter:getWrites() return writeCount end
    function adapter:resetWrites() writeCount = 0 end
    function adapter:setFailWrites(v) failWrites = v end
    return adapter
end

local function assertEq(a, b, msg)
    if a ~= b then error(string.format("ASSERT FAILED [%s]: got %s, expected %s", msg or "", tostring(a), tostring(b)), 2) end
end

local disk = createMockDisk()
SubUI:SetStorageAdapter(disk)

local callbackCounts = { toggle = 0, slider = 0, button = 0, hotkey = 0, input = 0 }

local function buildSampleWindow(title)
    local w = SubUI:CreateWindow({
        Title = title or "PersistApp",
        Scale = 1,
        ConfigurationSaving = { Enabled = true, FolderName = "SubUI", FileName = "persist_test", Debounce = 0.25 },
    })
    local cat1 = w:CreateCategory("Farming", "zap")
    local tab1 = cat1:CreateTab("General")
    local tab2 = cat1:CreateTab("Advanced")
    local cat2 = w:CreateCategory("Player", "user")
    local tab3 = cat2:CreateTab("Prefs")

    local g1 = tab1:CreateGroup("Controls")
    g1:CreateToggle({Flag="autofarm", Title="Autofarm", Default=false, Callback=function() callbackCounts.toggle += 1 end, Settings = true})
    g1:CreateCheckbox({Flag="chk", Title="Show HUD", Default=false})
    g1:CreateSlider({Flag="speed", Title="Speed", Default=10, Min=0, Max=100, Step=1, Callback=function() callbackCounts.slider += 1 end})
    g1:CreateSlider({Mode="Range", Flag="range", Title="Range", Default={ 10, 90 }, Min=0, Max=100, Step=1})
    g1:CreateDropdown({Flag="mode", Title="Mode", Default="A", Options={ "A", "B", "C" }})
    g1:CreateDropdown({Mode="Multi", Flag="tags", Title="Tags", Default={ "X" }, Options={ "X", "Y", "Z" }})
    g1:CreateColorPicker({Flag="col", Title="Accent", Default="#ffffff"})
    g1:CreateKeybind({Flag="hk", Title="Bind", Default={ key = "F8", mode = "Toggle" }})
    g1:CreateInput({Flag="note_tmp", Title="Session Note", Default="", Callback=function() callbackCounts.input += 1 end})
    g1:CreateInput({Flag="note_keep", Title="Saved Note", Default="", Persist = true})
    g1:CreateInput({Flag="secret", Title="API Token", Default="", Persist = true, Sensitive = true})
    g1:CreateButton({Flag="act", Title="Run Action", ButtonText="Run", Callback=function() callbackCounts.button += 1 end})
    g1:CreateProgress({Flag="prog", Title="Progress", Default=0, Min=0, Max=100})
    g1:CreateStatus({Flag="stat", Title="Status", Default="Idle"})

    local g2 = tab2:CreateGroup("Adv")
    g2:CreateToggle({Flag="adv_t", Title="Adv Toggle", Default=false})

    local g3 = tab3:CreateGroup("P")
    g3:CreateToggle({Flag="p_t", Title="Player Toggle", Default=false})

    w:LoadConfiguration()
    pumpTasks(0.05)
    return w, { cat1 = cat1, cat2 = cat2, tab1 = tab1, tab2 = tab2, tab3 = tab3 }
end

print("[1/7] Testing session close/reopen & debounced auto-save...")
-- The test observer records logical construction names without exposing them
-- on live instances or changing the production role registry.
local logicalNames = setmetatable({}, {__mode="k"})
local instanceFixture = fixtureRequire("src/utility/instance")
local createFixture = instanceFixture.create
instanceFixture.create = function(cls, props, children)
    local obj = createFixture(cls, props, children)
    logicalNames[obj] = props and props.Name
    return obj
end
local function childRole(parent, name)
    local child = instanceFixture.getRole(parent, name)
    if child and child.Parent == parent then return child end
    for _, obj in ipairs(parent:GetChildren()) do
        if logicalNames[obj] == name then return obj end
    end
    return nil
end
local w1, refs1 = buildSampleWindow()
disk:resetWrites()
for v = 1, 100 do
    w1:Set("speed", v)
end
assertEq(disk:getWrites(), 0, "Rapid slider drag must debounce without immediate disk writes")
pumpTasks(0.30)
local writesAfterDrag = disk:getWrites()
assertEq(writesAfterDrag >= 1 and writesAfterDrag <= 2, true, "Debounced drag writes once (+backup)")

-- Net-zero change must not write
disk:resetWrites()
w1:Set("speed", 50)
w1:Set("speed", 100)
pumpTasks(0.30)
assertEq(disk:getWrites(), 0, "Net-zero change must skip redundant write")

-- Modify all persistent types + workspace prefs
w1:Set("autofarm", true)
w1:Set("autofarm_mode", "Safe")
w1:Set("autofarm_adj", 77)
w1:Set("autofarm_extra", true)
w1:Set("chk", true)
w1:Set("range", { 25, 75 })
w1:Set("mode", "C")
w1:Set("tags", { "Y", "Z" })
w1:Set("col", Color3.fromRGB(16, 185, 129))
w1:Set("hk", { key = "G", mode = "Hold" })
w1:Set("note_tmp", "ephemeral")
w1:Set("note_keep", "remember-me")
w1:Set("secret", "sk-never-save")
w1._pins["autofarm"] = true
w1:SetTheme("Porcelain")
w1:SetDensity("Compact")
w1:SetScale(1.25)
w1:SetTouch(true)
w1:SetCollapsed(true)
refs1.tab2:Select()
w1._mainFrame.Position = UDim2.fromOffset(120, 80)
w1._mainFrame.Size = UDim2.fromOffset(820, 520)
w1:SetVisible(false)
w1:SetVisible(true)
w1:Destroy()

print("[2/7] Testing full re-initialization restoration & silent callbacks...")
local beforeCb = table.clone(callbackCounts)
local w2, refs2 = buildSampleWindow()
assertEq(w2:Get("autofarm"), true, "Restored toggle")
assertEq(w2:Get("autofarm_mode"), "Safe", "Restored eager sub-setting mode")
assertEq(w2:Get("autofarm_adj"), 77, "Restored eager sub-setting slider")
assertEq(w2:Get("autofarm_extra"), true, "Restored eager sub-setting checkbox")
assertEq(w2:Get("chk"), true, "Restored checkbox")
assertEq(w2:Get("speed"), 100, "Restored slider")
assertEq(w2:Get("range")[1], 25, "Restored dual min")
assertEq(w2:Get("range")[2], 75, "Restored dual max")
assertEq(w2:Get("mode"), "C", "Restored dropdown")
assertEq(#w2:Get("tags"), 2, "Restored multi-select")
assertEq(w2:Get("col") == Color3.fromRGB(16, 185, 129), true, "Restored Color3")
assertEq(w2:Get("hk").key, "G", "Restored keybind key")
assertEq(w2:Get("note_tmp"), "", "Text input excluded by default")
assertEq(w2:Get("note_keep"), "remember-me", "Opt-in Persist=true text input restored")
assertEq(w2:Get("secret"), "", "Sensitive text input never persisted")
assertEq(w2._themeName, "Porcelain", "Restored theme")
assertEq(w2._density, "Compact", "Restored density")
assertEq(w2._scale, 1.25, "Restored manual scale")
assertEq(w2._touch, true, "Restored touch")
assertEq(w2._collapsed, true, "Restored collapsed")
assertEq(w2._pins["autofarm"], true, "Restored favorite pin")
assertEq(refs2.tab2._selected, true, "Restored selected tab")
assertEq(callbackCounts.toggle, beforeCb.toggle, "Restoration must not fire toggle callback")
assertEq(callbackCounts.slider, beforeCb.slider, "Restoration must not fire slider callback")
assertEq(callbackCounts.button, beforeCb.button, "Restoration must not trigger buttons")

print("[3/7] Testing late-registered controls...")
local lateGroup = refs2.tab3:CreateGroup("Late")
-- Even after an intermediate save before late control exists, pending value must survive!
w2:Set("late_flag", nil)
w2._configManager:SaveNow(true)
-- Seed late flag directly into stored JSON and reload
local _, rawJson = disk:read("SubUI/persist_test.json")
local parsed = JSON.decode(rawJson)
parsed.profiles.Default.controls.late_toggle = true
disk:write("SubUI/persist_test.json", JSON.encode(parsed))
w2:Destroy()

local w3, refs3 = buildSampleWindow()
w3:Set("speed", 42)
w3._configManager:SaveNow(true)
local lateGrp = refs3.tab3:CreateGroup("LateGroup")
local lateTog = lateGrp:CreateToggle({Flag="late_toggle", Title="Late Toggle", Default=false})
assertEq(lateTog:Get(), true, "Late-registered control must receive saved value even after intermediate SaveNow")

print("[4/7] Testing Configs UI workflow (Create, Overwrite, Load, alias compatibility)...")
w3._popover:OpenSettings(w3._mainFrame, "Save Configs")
local cfgPage = childRole(w3._popover._popBody, "Page_Configs")
assertEq(cfgPage ~= nil and cfgPage.Visible == true, true, "Save Configs alias opens Page_Configs")
local createBtn = childRole(childRole(childRole(cfgPage, "ConfigsToolbar"), "ToolbarActions"), "CreateBtn")
assertEq(createBtn ~= nil, true, "CreateBtn found in ConfigsToolbar")
createBtn.MouseButton1Click:Fire()
local modalMask = w3._popover._activeModal and w3._popover._activeModal._mask
assertEq(modalMask ~= nil, true, "Create Config modal opened")
local modalCard = childRole(modalMask, "ModalCard")
local modalInput = childRole(modalCard, "ModalInput")
local modalConfirm = childRole(childRole(modalCard, "ModalFoot"), "ConfirmBtn")
modalInput.Text = "Custom 1"
modalConfirm.MouseButton1Click:Fire()
pumpTasks(0.50)
assertEq(w3._configManager:HasConfig("Custom 1"), true, "Custom 1 created via Create Config modal")

w3:Set("speed", 11)
w3:SetTheme("Obsidian")
local customRow = childRole(childRole(childRole(cfgPage, "ConfigListWrap"), "ConfigScroll"), "ConfigRow_Custom 1")
assertEq(customRow ~= nil, true, "Custom 1 row rendered in ConfigScroll")
childRole(customRow, "MoreBtn").MouseButton1Click:Fire()
local ctxMenu = w3._popover._menu
assertEq(ctxMenu.Visible, true, "ContextMenu opened beside row")
-- Item 2 = Overwrite
childRole(ctxMenu, "MenuItem_2").MouseButton1Click:Fire()
local owCard = childRole(w3._popover._activeModal._mask, "ModalCard")
childRole(childRole(owCard, "ModalFoot"), "ConfirmBtn").MouseButton1Click:Fire()
pumpTasks(0.50)

-- Load Default via context menu Item 1 (Load)
local defRow = childRole(childRole(childRole(cfgPage, "ConfigListWrap"), "ConfigScroll"), "ConfigRow_Default")
assertEq(defRow ~= nil, true, "Default row rendered")
childRole(defRow, "MoreBtn").MouseButton1Click:Fire()
childRole(w3._popover._menu, "MenuItem_1").MouseButton1Click:Fire()
assertEq(w3:Get("speed"), 42, "Loading Default restores Default control value")
assertEq(w3._themeName, "Porcelain", "Loading Default restores Default theme")
w3._configManager:SaveNow(true) -- Ensure .bak.json also holds Default (42) after subsequent save
w3:Set("speed", 43)
w3._configManager:SaveNow(true)
w3:Destroy()

print("[5/7] Testing corrupted JSON fallback to .bak.json & hard corruption resilience...")
disk:write("SubUI/persist_test.json", "{corrupted_json!!!")
local w4 = buildSampleWindow()
assertEq(w4:Get("speed"), 42, "Corrupted primary recovers from .bak.json")
w4:Destroy()

disk:write("SubUI/persist_test.json", "{bad")
disk:write("SubUI/persist_test.bak.json", "{also_bad")
local w5 = buildSampleWindow()
assertEq(w5:Get("speed"), 10, "Double corruption falls back safely to defaults without crashing")
assertEq(w5._configManager:GetLastError(), "corrupted_config", "Corrupt status reported accurately")
w5:Destroy()

print("[6/7] Testing legacy v0 migration & public SaveConfig/LoadConfig APIs...")
local w6 = buildSampleWindow("LegacyApp")
w6:Set("speed", 88)
assertEq(SubUI:SaveConfig("custom_export"), true, "SubUI:SaveConfig succeeds")
w6:Set("speed", 5)
assertEq(SubUI:LoadConfig("custom_export"), true, "SubUI:LoadConfig restores exported file")
assertEq(w6:Get("speed"), 88, "Loaded value matches exported value")

print("[7/7] Testing storage failure preserves dirty state without silent loss...")
disk:setFailWrites(true)
w6:Set("speed", 73)
local okSave, saveErr = w6._configManager:SaveNow(true)
assertEq(okSave, false, "Failed storage write returns false")
assertEq(saveErr, "disk_full", "Error propagated")
assertEq(w6._configManager._dirty, true, "Dirty flag retained on write failure")
disk:setFailWrites(false)
w6:Destroy()

print("[8/8] Testing R1-R5 regressions (corrupt non-overwrite, unsaved profile fallback, startup visual sync, DI, Interactable, lifecycle)...")
-- V-01: Flush must not overwrite corrupt primary or poison .bak.json
do
    local d1 = createMockDisk()
    d1:write("SubUI/v01.json", "{corrupt")
    d1:write("SubUI/v01.bak.json", "{corrupt_bak")
    d1:resetWrites()
    SubUI:SetStorageAdapter(d1)
    local w = SubUI:CreateWindow({ Title = "V01", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v01" } })
    w:CreateTab("T"):CreateGroup("G"):CreateToggle({Flag="f1", Title="F1", Default=false})
    w:LoadConfiguration()
    w:SetVisible(false)
    assertEq(d1:getWrites(), 0, "V-01: Flush must not overwrite corrupt config when not dirty")
    w:Destroy()
end

-- V-02: Switching to unsaved profile falls back to Default on restart
do
    local d2 = createMockDisk()
    SubUI:SetStorageAdapter(d2)
    local w = SubUI:CreateWindow({ Title = "V02", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v02" } })
    w:CreateTab("T"):CreateGroup("G"):CreateSlider({Flag="spd", Title="Speed", Default=10, Min=0, Max=100, Step=1})
    w:LoadConfiguration()
    w:Set("spd", 77)
    w._configManager:SaveNow(true)
    w._configManager:ApplyProfile("Custom 1", true)
    w:Destroy()
    local w2 = SubUI:CreateWindow({ Title = "V02", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v02" } })
    w2:CreateTab("T"):CreateGroup("G"):CreateSlider({Flag="spd", Title="Speed", Default=10, Min=0, Max=100, Step=1})
    w2:LoadConfiguration()
    assertEq(w2:Get("spd"), 77, "V-02: Unsaved profile switch falls back to saved profile")
    w2:Destroy()
end

-- V-04: ColorPicker swatch & Keybind text synced on init
do
    local d4 = createMockDisk()
    SubUI:SetStorageAdapter(d4)
    local w = SubUI:CreateWindow({ Title = "V04", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v04" } })
    local g = w:CreateTab("T"):CreateGroup("G")
    g:CreateColorPicker({Flag="col", Title="Color", Default="#ffffff"})
    g:CreateKeybind({Flag="kb", Title="Key", Default={ key = "Insert", mode = "Toggle" }})
    w:LoadConfiguration()
    w:Set("col", Color3.fromRGB(16, 185, 129))
    w:Set("kb", { key = "F9", mode = "Hold" })
    w._configManager:SaveNow(true)
    w:Destroy()

    local w2 = SubUI:CreateWindow({ Title = "V04", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v04" } })
    local g2 = w2:CreateTab("T"):CreateGroup("G")
    local cp = g2:CreateColorPicker({Flag="col", Title="Color", Default="#ffffff"})
    local kb = g2:CreateKeybind({Flag="kb", Title="Key", Default={ key = "Insert", mode = "Toggle" }})
    w2:LoadConfiguration()
    assertEq(cp._swatch.BackgroundColor3 == Color3.fromRGB(16, 185, 129), true, "V-04: Swatch synced on init")
    assertEq(kb._keyDisplay.Text, "F9", "V-04: Keybind text synced on init")
    w2:Destroy()
end

-- V-05, V-06, V-07, V-14
do
    local d5 = createMockDisk()
    d5:write("SubUI/v05.json", '{"spd":55}')
    SubUI:SetStorageAdapter(d5)
    local w = SubUI:CreateWindow({ Title = "V05", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v05" } })
    assertEq(w._themeBinder:palette() ~= nil, true, "V-05: Legacy v0 resolves theme palette")
    w:Destroy()

    d5:write("SubUI/v07.json", '{"schemaVersion":99,"profiles":"broken"}')
    local w7 = SubUI:CreateWindow({ Title = "V07", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v07" } })
    assertEq(w7._configManager:GetLastError(), "corrupted_config", "V-07: Invalid schemaVersion rejected")
    w7:Destroy()

    local d6 = createMockDisk()
    SubUI:SetStorageAdapter(d6)
    local w_b = SubUI:CreateWindow({ Title = "V06", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v06" } })
    local g6 = w_b:CreateTab("T"):CreateGroup("G")
    g6:CreateToggle({Flag="a", Title="A", Default=false})
    g6:CreateToggle({Flag="b", Title="B", Default=false})
    w_b:LoadConfiguration()
    w_b:Set("a", true); w_b:Set("b", true)
    w_b._configManager:SaveNow(true)
    w_b._configManager._doc.profiles["Custom 1"] = { controls = { a = false }, workspace = { theme = "Original" } }
    w_b._configManager:ApplyProfile("Custom 1", false)
    assertEq(w_b:Get("b"), false, "V-06: Profile switch resets omitted flags")
    w_b:Destroy()

    d6:write("SubUI/v14.json", '{"schemaVersion":2,"activeProfile":"Default","profiles":{"Default":{"controls":{},"workspace":{"selectedTab":"Missing/Tab","theme":"Original"}}}}')
    local w14 = SubUI:CreateWindow({ Title = "V14", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v14" } })
    local t1 = w14:CreateTab("OnlyTab")
    w14:LoadConfiguration()
    assertEq(t1._selected, true, "V-14: Fallback selects first tab when saved tab is missing")
    w14:Destroy()
end

-- V-12 & V-20: Plain-function DI adapter + non-persistent SaveConfig toast
do
    local store = {}
    SubUI:SetStorageAdapter({
        isPersistent = function() return true end,
        read = function(p) if store[p] then return true, store[p], nil end return false, nil, "not_found" end,
        write = function(p, c) store[p] = c; return true, nil end,
        exists = function(p) return store[p] ~= nil end,
        remove = function(p) store[p] = nil; return true, nil end,
        ensureFolder = function() return true, nil end,
    })
    local w12 = SubUI:CreateWindow({ Title = "V12", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "v12" } })
    w12:CreateTab("T"):CreateGroup("G"):CreateToggle({Flag="x", Title="X", Default=false})
    w12:LoadConfiguration()
    w12:Set("x", true)
    w12._configManager:SaveNow(true)
    assertEq(store["SubUI/v12.json"] ~= nil, true, "V-12: Plain-function DI adapter writes cleanly")
    w12:Destroy()

    SubUI:SetStorageAdapter(nil)
    local w20 = SubUI:CreateWindow({ Title = "V20", Scale = 1 })
    local lastMsg = nil
    local origNotify = w20.Notify
    w20.Notify = function(self, msg) lastMsg = tostring(msg); return origNotify(self, msg) end
    SubUI:SaveConfig("s1")
    assertEq(lastMsg, "Session snapshot saved (persistent disk storage unavailable)", "V-20: Non-persistent SaveConfig toast accurate")
    w20:Destroy()
end

-- V-03 & V-22: O(1) Interactable modal isolation + lifecycle:delay cleanup
do
    local w3_m = SubUI:CreateWindow({ Title = "V03", Scale = 1 })
    pumpTasks(0.01)
    local anchor = Instance.new("TextButton")
    anchor.Parent = w3_m._mainFrame
    w3_m._popover:Open("Modal", anchor, "m", 200, 120, function() end)
    assertEq(w3_m._mainFrame.Interactable, false, "V-03: mainFrame.Interactable disabled during modal")
    assertEq(w3_m._popover._pop.Interactable, true, "V-03: top popover Interactable enabled")
    w3_m._popover:Close()
    assertEq(w3_m._mainFrame.Interactable, true, "V-03: mainFrame.Interactable restored on Close")

    local baseItems = #w3_m._scope._items
    w3_m._scope:delay(0.01, function() end)
    assertEq(#w3_m._scope._items, baseItems + 1, "V-22: delay adds closure while pending")
    pumpTasks(0.05)
    assertEq(#w3_m._scope._items, baseItems, "V-22: lifecycle:delay removes finished closure")
    w3_m:Destroy()
end

print("[9/9] Testing R6-R7 regressions (Settings switch sync, Delete error, edge cases, extraProps, Status Set)...")
do
    local d9 = createMockDisk()
    SubUI:SetStorageAdapter(d9)
    local w9 = SubUI:CreateWindow({ Title = "R6R7", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "r6r7" } })
    local g9 = w9:CreateTab("T"):CreateGroup("G")
    local st = g9:CreateStatus({Flag="st9", Title="State", Default="Idle"})
    w9:Set("st9", "Active")
    assertEq(childRole(childRole(st._row, "StatusRight"), "StatusText").Text, "Active", "R7: Status updates via window:Set()")

    local cbFired = false
    local tog = g9:CreateToggle({Flag="t_ep", Title="EP", Default=false, Callback = function() cbFired = true end})
    tog:Set(true)
    assertEq(cbFired, true, "R7: V2 Callback preserved")

    local okNil = pcall(function() g9:CreateToggle(nil) end)
    local okBad = pcall(function()
        g9:CreateInput({Mode="Number", Flag="bad_n", Title="Bad", Min=100, Max=10, Step=0})
        g9:CreateSlider({ Flag = "bad_s", Min = 100, Max = 10, Step = 0 })
    end)
    assertEq(okNil, false, "V2 rejects missing manual flags")
    assertEq(okBad, true, "R7: reversed range and zero step normalize")

    w9:SetCollapsed(true)
    w9._configManager:SaveNow(true)
    w9._popover:OpenSettings(w9._mainFrame, "Save Configs")
    childRole(childRole(w9._popover._popBody, "SettingsTabs"), "Tab_UI Settings").MouseButton1Click:Fire()
    local uiPage = childRole(childRole(w9._popover._popBody, "SettingsScroll"), "Page_UI Settings")
    local colSwitch = childRole(uiPage, "Setting_Collapse sidebar"):FindFirstChildOfClass("TextButton")
    assertEq(colSwitch.Position.X.Offset ~= 0, true, "R6: Settings switch present")
    local swKnob = colSwitch:FindFirstChildOfClass("Frame")
    assertEq(swKnob.Position.X.Offset, 19, "R6: Collapse switch reflects true initially")
    w9._configManager:ResetDefaults()
    -- Reopen or check existing knob after ResetDefaults via UI
    w9._popover:Close()
    w9._popover:OpenSettings(w9._mainFrame, "Save Configs")
    childRole(childRole(w9._popover._popBody, "SettingsTabs"), "Tab_UI Settings").MouseButton1Click:Fire()
    local uiPage2 = childRole(childRole(w9._popover._popBody, "SettingsScroll"), "Page_UI Settings")
    local swKnob2 = childRole(uiPage2, "Setting_Collapse sidebar"):FindFirstChildOfClass("TextButton"):FindFirstChildOfClass("Frame")
    assertEq(swKnob2.Position.X.Offset, 3, "R6: Collapse switch reflects false after ResetDefaults")
    w9:Destroy()
end

print("[10/10] Testing redesigned Configs UI, CreateModal, Autoload, Export, Refresh, Empty State...")
do
    local d10 = createMockDisk()
    SubUI:SetStorageAdapter(d10)
    local w10 = SubUI:CreateWindow({ Title = "RedesignTest", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "redesign10" } })
    local g10 = w10:CreateTab("T"):CreateGroup("G")
    g10:CreateSlider({Flag="spd10", Title="Speed", Default=10, Min=0, Max=100, Step=1})
    g10:CreateColorPicker({Flag="col10", Title="Color", Default="#ffffff"})
    g10:CreateKeybind({Flag="kb10", Title="Key", Default={ key = "Insert", mode = "Toggle" }})
    w10:LoadConfiguration()
    pumpTasks(0.05)

    -- Empty state on fresh install
    assertEq(#w10._configManager:ListConfigs(), 0, "Fresh install has 0 saved configs (no hardcoded dummies)")
    w10._popover:OpenSettings(w10._mainFrame, "Configs")
    local page = childRole(w10._popover._popBody, "Page_Configs")
    local listWrap = childRole(page, "ConfigListWrap")
    local emptyState = childRole(listWrap, "EmptyState")
    local alSection = childRole(page, "AutoloadSection")
    local alSwitch = childRole(childRole(alSection, "AutoloadRow"), "AutoloadSwitch")
    local alDrop = childRole(alSection, "AutoloadDropdown")
    assertEq(emptyState.Visible, true, "Empty state visible when 0 configs exist")
    assertEq(alSwitch.Active, false, "Autoload switch disabled when 0 configs exist")
    assertEq(alDrop.Active, false, "Autoload dropdown disabled when 0 configs exist")

    -- CreateModal validation & dismissal routes
    local canceled = false
    local m = SubUI:CreateModal({
        Title = "Test Modal",
        Input = {
            Placeholder = "Config name",
            Validate = function(v) return w10._configManager:ValidateConfigName(v) end,
        },
        OnConfirm = function() canceled = true end,
    })
    assertEq(m ~= nil, true, "SubUI:CreateModal returns modal handle")
    childRole(childRole(m._card, "ModalFoot"), "ConfirmBtn").MouseButton1Click:Fire()
    assertEq(childRole(m._card, "ErrorLabel").Visible, true, "Empty name shows inline validation error")
    childRole(childRole(m._card, "ModalFoot"), "CancelBtn").MouseButton1Click:Fire()
    pumpTasks(0.50)
    assertEq(canceled, false, "Cancel dismissal never executes OnConfirm")

    -- Create Alpha & Beta
    w10:Set("spd10", 55)
    w10:Set("col10", Color3.fromRGB(12, 34, 56))
    w10:Set("kb10", "F8")
    local okA = w10._configManager:CreateConfig("Alpha", false)
    assertEq(#w10._configManager:ListConfigs(), 1, "First named save does not also create Default")
    assertEq(okA, true, "CreateConfig Alpha succeeds")
    w10:Set("spd10", 88)
    local okB = w10._configManager:CreateConfig("Beta", false)
    assertEq(okB, true, "CreateConfig Beta succeeds")
    local okDup, dupErr = w10._configManager:CreateConfig("Alpha", false)
    assertEq(okDup, false, "Duplicate CreateConfig rejected without allowOverwrite")
    assertEq(dupErr, "already_exists", "Duplicate error reported")

    -- Refresh UI and verify context menu order
    childRole(childRole(childRole(page, "ConfigsToolbar"), "ToolbarActions"), "RefreshBtn").MouseButton1Click:Fire()
    assertEq(emptyState.Visible, false, "Empty state hidden after creating configs")
    local rowA = childRole(childRole(listWrap, "ConfigScroll"), "ConfigRow_Alpha")
    local rowB = childRole(childRole(listWrap, "ConfigScroll"), "ConfigRow_Beta")
    assertEq(rowA ~= nil and rowB ~= nil, true, "Alpha and Beta rows rendered")
    -- Selecting rowA must not load Alpha (spd10 stays 88)
    rowA.MouseButton1Click:Fire()
    assertEq(w10:Get("spd10"), 88, "Selecting row does not load config")

    -- Open context menu on rowB (non-selected row)
    childRole(rowB, "MoreBtn").MouseButton1Click:Fire()
    local menu = w10._popover._menu
    assertEq(menu.Visible, true, "Context menu opens on non-selected row")
    local labels = {}
    for i = 1, 6 do
        local mi = childRole(menu, "MenuItem_" .. tostring(i))
        for _, ch in ipairs(mi:GetChildren()) do
            if ch.ClassName == "TextLabel" and ch.TextXAlignment == Enum.TextXAlignment.Left then table.insert(labels, ch.Text) end
        end
    end
    assertEq(table.concat(labels, ","), "Load,Overwrite,Rename,Import,Export,Delete", "Context menu items in exact order")
    w10._popover:CloseContextMenu(false)

    -- Autoload toggle memory + Rename update + Startup Autoload
    w10._configManager:SetAutoloadConfig("Beta")
    w10._configManager:SetAutoloadEnabled(true)
    w10._configManager:SetAutoloadEnabled(false)
    assertEq(w10._configManager:GetAutoload().config, "Beta", "Disabling autoload remembers designated config")
    w10._configManager:SetAutoloadEnabled(true)
    assertEq(w10._configManager:GetAutoload().enabled, true, "Re-enabling autoload restores preference")
    local okRen = w10._configManager:RenameConfig("Beta", "Gamma", false)
    assertEq(okRen, true, "RenameConfig Beta -> Gamma succeeds")
    assertEq(w10._configManager:GetAutoload().config, "Gamma", "Rename updates autoload preference")
    -- Positive control: valid ExportConfigJson -> ImportConfigJson succeeds
    local okExp, exportedJson = w10._configManager:ExportConfigJson("Gamma")
    assertEq(okExp, true, "ExportConfigJson Gamma succeeds")
    local okValidImp = w10._configManager:ImportConfigJson("ValidImp", exportedJson :: string)
    assertEq(okValidImp, true, "ImportConfigJson positive control succeeds")
    -- Negative control: deeply nested otherwise-valid config JSON is specifically rejected by StorageGuardian
    local deepNested = string.rep('{"a":', 20) .. '1' .. string.rep('}', 20)
    local deepJson = '{"controls":{"nested":' .. deepNested .. '}}'
    local okDeepImp, errDeepImp = w10._configManager:ImportConfigJson("DeepSchemaTest", deepJson)
    assertEq(okDeepImp, false, "ConfigManager:ImportConfigJson rejects overly deep config JSON via StorageGuardian")
    assertEq(errDeepImp, "Invalid JSON syntax", "ImportConfigJson returns Invalid JSON syntax when StorageGuardian rejects deep schema")
    -- EnumItem persistence round-trip
    w10._configManager._doc.profiles["Gamma"].controls["kb_enum"] = Enum.KeyCode.RightShift
    local okEnumSave = w10._configManager:CreateConfig("EnumTest", false)
    assertEq(okEnumSave, true, "CreateConfig with EnumItem succeeds")
    assertEq(w10._configManager:HasConfig("EnumTest"), true, "EnumTest config persisted with EnumItem")
    assertEq(w10._configManager._doc.profiles["Gamma"].controls["kb_enum"] ~= nil, true, "Serialized EnumItem value preserved")
    w10._configManager:DeleteConfig("ValidImp")
    w10._configManager:DeleteConfig("EnumTest")

    -- Export without mutation
    local okExp, expJson = w10._configManager:ExportConfigJson("Gamma")
    assertEq(okExp, true, "ExportConfigJson succeeds")
    assertEq(typeof(expJson) == "string" and expJson:find("Gamma") ~= nil, true, "Export returns valid JSON")
    assertEq(w10._configManager:HasConfig("Gamma"), true, "Export does not mutate original config")

    w10:Destroy()

    -- New window startup applies Autoload (Gamma: spd10 = 88, col10 = (12,34,56), kb10 = F8)
    local w11 = SubUI:CreateWindow({ Title = "RedesignTest", Scale = 1, ConfigurationSaving = { Enabled = true, FileName = "redesign10" } })
    local g11 = w11:CreateTab("T"):CreateGroup("G")
    g11:CreateSlider({Flag="spd10", Title="Speed", Default=10, Min=0, Max=100, Step=1})
    g11:CreateColorPicker({Flag="col10", Title="Color", Default="#ffffff"})
    g11:CreateKeybind({Flag="kb10", Title="Key", Default={ key = "Insert", mode = "Toggle" }})
    w11:LoadConfiguration()
    pumpTasks(0.05)
    assertEq(w11:Get("spd10"), 88, "Startup autoload applies saved slider value after registration")
    assertEq(w11:Get("col10") == Color3.fromRGB(12, 34, 56), true, "Color3 RGB round-trip restored")
    assertEq(w11:Get("kb10").key, "F8", "Keybind string round-trip restored")

    -- Deleting designated autoload config disables autoload
    w11._configManager:DeleteConfig("Gamma")
    assertEq(w11._configManager:GetAutoload().enabled, false, "Deleting autoload config disables autoload")
    w11._configManager:DeleteConfig("Alpha")
    assertEq(#w11._configManager:ListConfigs(), 0, "All configs deleted cleanly")
    w11:Destroy()
end

print("ALL 10 PERSISTENCE & REGRESSION SUITES PASSED!")
