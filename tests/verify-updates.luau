-- tests/verify-updates.luau
-- Regression tests for SubUI V19 Live GitHub Update System:
-- fetch, Markdown parsing + RichText escaping, version comparison, offline caching,
-- malformed payloads, timeout/duplicate prevention, and Updates modal across 6 themes.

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
    return sig
end

-- Pure Lua JSON codec for cache persistence tests
local JSON = {}
local function escapeStr(s)
    return '"' .. tostring(s):gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '\\r'):gsub('\t', '\\t') .. '"'
end
local function isArray(t)
    local c = 0
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then return false end
        c += 1
    end
    return c == #t
end
function JSON.encode(v)
    local t = type(v)
    if v == nil then return "null"
    elseif t == "boolean" or t == "number" then return tostring(v)
    elseif t == "string" then return escapeStr(v)
    elseif t == "table" then
        if isArray(v) then
            local p = {}
            for i = 1, #v do p[i] = JSON.encode(v[i]) end
            return "[" .. table.concat(p, ",") .. "]"
        else
            local keys = {}
            for k in pairs(v) do table.insert(keys, tostring(k)) end
            table.sort(keys)
            local p = {}
            for _, k in ipairs(keys) do table.insert(p, escapeStr(k) .. ":" .. JSON.encode(v[k])) end
            return "{" .. table.concat(p, ",") .. "}"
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
    local parseVal
    local function parseStr()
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
        error("unterminated")
    end
    local function parseArr()
        pos += 1; local arr = {}; skipWs()
        if str:sub(pos, pos) == "]" then pos += 1; return arr end
        while true do
            table.insert(arr, parseVal()); skipWs()
            local c = str:sub(pos, pos)
            if c == "]" then pos += 1; return arr end
            pos += 1
        end
    end
    local function parseObj()
        pos += 1; local obj = {}; skipWs()
        if str:sub(pos, pos) == "}" then pos += 1; return obj end
        while true do
            skipWs(); local k = parseStr(); skipWs(); pos += 1
            obj[k] = parseVal(); skipWs()
            local c = str:sub(pos, pos)
            if c == "}" then pos += 1; return obj end
            pos += 1
        end
    end
    parseVal = function()
        skipWs(); local c = str:sub(pos, pos)
        if c == '"' then return parseStr()
        elseif c == '{' then return parseObj()
        elseif c == '[' then return parseArr()
        elseif str:sub(pos, pos + 3) == "true" then pos += 4; return true
        elseif str:sub(pos, pos + 4) == "false" then pos += 5; return false
        elseif str:sub(pos, pos + 3) == "null" then pos += 4; return nil
        else
            local numStr = str:match("^%-?%d+%.?%d*", pos)
            pos += #numStr
            return tonumber(numStr)
        end
    end
    return parseVal()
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
function Color3.fromHSV(h, s, v) return Color3.new(v, v, v) end
function Color3:ToHSV() return 0, 0, self.R end
function Color3:Lerp(other, alpha) return Color3.new(self.R + (other.R - self.R) * alpha, self.G + (other.G - self.G) * alpha, self.B + (other.B - self.B) * alpha) end

TweenInfo = { new = function(t) return { Time = t or 0.15 } end }
NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
NumberSequence = { new = function(k) return { Keypoints = k } end }
ColorSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
ColorSequence = { new = function(k) return { Keypoints = k } end }
Enum = setmetatable({}, {
    __index = function(self, cat)
        local tbl = setmetatable({}, {
            __index = function(t, name)
                local item = { Name = name, EnumType = cat }
                t[name] = item
                return item
            end,
        })
        self[cat] = tbl
        return tbl
    end,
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

local now = 0
local delayedQueue = {}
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
        local item = { at = now + (sec or 0), fn = fn, args = { ... }, cancelled = false }
        table.insert(delayedQueue, item)
        return item
    end,
    cancel = function(handle)
        if type(handle) == "table" then handle.cancelled = true end
    end,
    wait = function(sec) now += (sec or 0); return sec or 0 end,
}

local function flushDelayed(advanceSec)
    now += (advanceSec or 0)
    for _, item in ipairs(table.clone(delayedQueue)) do
        if not item.cancelled and item.at <= now then
            item.cancelled = true
            item.fn(table.unpack(item.args))
        end
    end
end

local function makeInstance(className)
    local props = {
        Name = className, ClassName = className, Parent = nil, Visible = true, Active = true,
        Interactable = true, ClipsDescendants = false, BackgroundTransparency = 0,
        BackgroundColor3 = Color3.fromRGB(0, 0, 0), TextColor3 = Color3.fromRGB(255, 255, 255),
        ImageColor3 = Color3.fromRGB(255, 255, 255), Text = "", RichText = false,
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(200, 30),
        AnchorPoint = Vector2.zero, ZIndex = 1, LayoutOrder = 0, Scale = 1, TextSize = 12,
        AbsolutePosition = Vector2.new(20, 20), AbsoluteSize = Vector2.new(300, 30),
        TextBounds = Vector2.new(0, 0),
        BorderSizePixel = 0,
    }
    local children, attrs, propSignals, destroyed, obj = {}, {}, {}, false, nil
    local events = {
        Destroying = makeSignal(), AncestryChanged = makeSignal(), DescendantAdded = makeSignal(),
        MouseEnter = makeSignal(), MouseLeave = makeSignal(), MouseButton1Click = makeSignal(),
        InputBegan = makeSignal(), InputEnded = makeSignal(), InputChanged = makeSignal(),
        Focused = makeSignal(), FocusLost = makeSignal(),
        SelectionGained = makeSignal(), SelectionLost = makeSignal(),
        ChildAdded = makeSignal(),
    }
    local methods = {}
    function methods:IsA(cls)
        if cls == props.ClassName or cls == "Instance" then return true end
        if cls == "GuiObject" then
            return props.ClassName == "Frame" or props.ClassName == "TextButton" or props.ClassName == "TextLabel"
                or props.ClassName == "TextBox" or props.ClassName == "ScrollingFrame"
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
    function methods:GetPropertyChangedSignal(p)
        if not propSignals[p] then propSignals[p] = makeSignal() end
        return propSignals[p]
    end
    function methods:SetAttribute(k, v) attrs[k] = v end
    function methods:GetAttribute(k) return attrs[k] end
    function methods:GetAttributes() return table.clone(attrs) end
    function methods:GetAttributeChangedSignal() return makeSignal() end
    function methods:IsFocused() return self._focused == true end
    function methods:CaptureFocus() self._focused=true; events.Focused:Fire() end
    function methods:ReleaseFocus() self._focused=false; events.FocusLost:Fire(true) end
    function methods:Destroy()
        if destroyed then return end
        destroyed = true
        events.Destroying:Fire()
        for _, c in ipairs(table.clone(children)) do c:Destroy() end
        if props.Parent and props.Parent.__removeChild then props.Parent:__removeChild(self) end
        props.Parent = nil
    end
    function methods:__addChild(ch) table.insert(children, ch); events.ChildAdded:Fire(ch) end
    function methods:__removeChild(ch)
        for i = #children, 1, -1 do if children[i] == ch then table.remove(children, i); break end end
    end
    obj = setmetatable({ __isInstance = true, __events = events }, {
        __index = function(_, k) return methods[k] or events[k] or props[k] end,
        __newindex = function(self, k, v)
            if k == "Parent" then
                local old = props.Parent
                if old == v then return end
                if old and old.__removeChild then old:__removeChild(self) end
                props.Parent = v
                if v and v.__addChild then v:__addChild(self) end
                events.AncestryChanged:Fire(self, v)
                return
            end
            props[k] = v
            if propSignals[k] then propSignals[k]:Fire() end
        end,
    })
    return obj
end

Instance = { new = function(cls) return makeInstance(cls) end }

local vfsFiles, vfsFolders = {}, {}
function isfolder(p) return vfsFolders[p] == true end
function makefolder(p) vfsFolders[p] = true end
function isfile(p) return vfsFiles[p] ~= nil end
function readfile(p) return vfsFiles[p] end
function writefile(p, c) vfsFiles[p] = tostring(c) end
function delfile(p) vfsFiles[p] = nil end

local hiddenUi = makeInstance("Folder")
local localPlayer = makeInstance("Player")
localPlayer.CharacterAdded = makeSignal()
local ws = makeInstance("Workspace")
ws.CurrentCamera = { ViewportSize = Vector2.new(1920, 1080), GetPropertyChangedSignal = function() return makeSignal() end }

local services = {
    Players = { LocalPlayer = localPlayer, PlayerRemoving = makeSignal() },
    CoreGui = makeInstance("CoreGui"),
    Workspace = ws,
    RunService = { IsStudio = function() return false end, RenderStepped = makeSignal(), Heartbeat = makeSignal() },
    UserInputService = { InputBegan = makeSignal(), InputChanged = makeSignal(), InputEnded = makeSignal(), IsKeyDown = function() return false end, GetFocusedTextBox = function() return nil end, GetMouseLocation = function() return Vector2.new(0, 0) end },
    TweenService = { Create = function(_, inst, _, tp) local s = makeSignal(); return { Completed = s, Play = function() for k, v in pairs(tp) do pcall(function() inst[k] = v end) end; s:Fire() end, Cancel = function() end } end },
    HttpService = { GenerateGUID = function() return "11223344-5566-7788-99aa-bbccddeeff00" end, JSONEncode = function(_, v) return JSON.encode(v) end, JSONDecode = function(_, s) return JSON.decode(s) end },
    TextService = { GetTextSize = function(_, t, sz) return Vector2.new(#tostring(t) * 6, sz + 4) end },
    GuiService = { GetGuiInset = function() return Vector2.zero, Vector2.zero end },
}
game = { GetService = function(_, name) return services[name] end }
getgenv = function() return {} end
gethui = function() return hiddenUi end
cloneref = function(x) return x end
protect_gui = function() end

local SubUI = require("./dist/SubUI")
local um = SubUI.UpdateManager

-- [1/6] Version comparison edge cases
print("[1/6] Testing semantic version comparison...")
assertEq(um.compareVersions("19.0", "19.0.0"), 0, "19.0 == 19.0.0")
assertEq(um.compareVersions("19.10", "19.2"), 1, "19.10 > 19.2")
assertEq(um.compareVersions("v20.0", "19.9"), 1, "v20.0 > 19.9")
assertEq(um.compareVersions("18.9", "19.0"), -1, "18.9 < 19.0")
assertEq(um.compareVersions("invalid", "19.0"), nil, "invalid returns nil")
assertEq(um.compareVersions("19.1.", "19.0"), nil, "trailing dot version rejected")
assertEq(um.compareVersions("19..2", "19.0"), nil, "double dot version rejected")
assertEq(um.compareVersions("19.1-evil", "19.0"), nil, "trailing suffix version rejected")
assertEq(um.compareVersions("19.1.2.3.4", "19.0"), nil, "5-segment version rejected")

-- [2/6] Successful fetch, Markdown parsing, RichText XSS escaping & Up to date
print("[2/6] Testing live fetch, Markdown parsing & XSS escaping...")
um._resetForTest("19.0")
um.setFetcher(function()
    return "Version: 19.0\nDate: 2026-12-08\nTitle: SubUI V19\n\n## Announcements\n- **Live**: Safe <font color='red'>escaped</font> text\n\nParagraph line."
end)
um.checkUpdates({ force = true })
local st1 = um.getState()
assertEq(st1.status, "Up to date", "Status is Up to date")
assertEq(st1.remoteVersion, "19.0", "Remote version parsed")
assertTrue(st1.lastRefreshedAt ~= nil and st1.lastRefreshedAt ~= "", "lastRefreshedAt populated")
assertEq(#st1.blocks, 3, "Parsed heading, bullet, paragraph")
assertEq(st1.blocks[1].kind, "heading", "Block 1 is heading")
assertEq(st1.blocks[2].kind, "bullet", "Block 2 is bullet")
assertTrue(st1.blocks[2].richText:find("<b>Live</b>", 1, true) ~= nil, "Bold converted to <b>")
assertTrue(st1.blocks[2].richText:find("&lt;font", 1, true) ~= nil, "Raw HTML escaped")
assertEq(st1.blocks[3].kind, "paragraph", "Block 3 is paragraph")

-- [3/6] New update available
print("[3/6] Testing New update available detection...")
um.setFetcher(function()
    return "Version: 19.1\nDate: 2026-12-09\nTitle: Hotfix\n\n- Fixed bug"
end)
um.checkUpdates({ force = true })
assertEq(um.getState().status, "New update available", "19.1 > 19.0 triggers New update available")

-- [4/6] Malformed responses & offline cache fallback
print("[4/6] Testing malformed responses & offline cache fallback...")
um.setFetcher(function() return "<!DOCTYPE html><html>404</html>" end)
um.checkUpdates({ force = true })
assertEq(um.getState().status, "Showing cached updates", "HTML 404 falls back to cached updates")
assertEq(um.getState().fromCache, true, "fromCache == true")

-- Tampered cache metadata (oversized title) rejected on init
vfsFiles["SubUI/liveupdate_cache.json"] = JSON.encode({
    version = "19.9",
    title = string.rep("X", 200),
    rawMarkdown = "- Tampered",
})
um._resetForTest("19.0")
um.setFetcher(function() error("network down") end)
um.init("19.0")
assertEq(um.getState().status, "Unable to connect", "Tampered cache metadata rejected")
table.clear(vfsFiles)

-- Fresh instance with no cache -> Unable to connect
table.clear(vfsFiles)
um._resetForTest("19.0")
um.setFetcher(function() error("network down") end)
um.checkUpdates({ force = true })
assertEq(um.getState().status, "Unable to connect", "No cache + network error -> Unable to connect")

-- [5/6] Timeout & duplicate request prevention
print("[5/6] Testing timeout & duplicate request prevention...")
um._resetForTest("19.0")
local fetchCount = 0
local origSpawn = task.spawn
local heldCoro = nil
task.spawn = function(fn, ...)
    heldCoro = fn
end
um.setFetcher(function()
    fetchCount += 1
    return "Version: 19.0\n\n- OK"
end)
assertEq(um.checkUpdates({ force = true, timeoutSec = 2 }), true, "First request accepted")
assertEq(um.checkUpdates({ force = true, timeoutSec = 2 }), false, "Duplicate concurrent request blocked")
flushDelayed(3)
assertEq(um.getState().status, "Unable to connect", "Timeout transitions to Unable to connect")
task.spawn = origSpawn
if heldCoro then heldCoro() end
assertEq(um.getState().status, "Unable to connect", "Late completion after timeout is ignored")

-- Structured JSON feed, immutable read state, and category-ready release data.
local structured = {
    Latest = "20.1",
    Releases = {
        { Version = "20.1", Date = "2026-12-13", Summary = "Overview", Changes = {
            { Type = "Added", Scope = "Library", Title = "Priority Dropdown", Description = "Ordered selection" },
            { Type = "Breaking", Scope = "API", Title = "Legacy ordering API", Description = "Removed" },
        } },
    },
}
assertEq(um.setStructuredUpdates(structured), true, "Structured feed accepted")
local feed = um.getStructuredUpdates()
assertEq(feed.Latest, "20.1", "Structured latest version")
assertEq(feed.Releases[1].Changes[2].Scope, "API", "Structured scope preserved")
local readCopy = um.getReadState()
readCopy["20.1"] = true
assertEq(um.isRead("20.1"), false, "Read state is immutable")
assertEq(um.markRead("20.1"), true, "Mark read succeeds")
assertEq(um.markRead("20.1"), false, "Duplicate mark read is ignored")

-- [6/6] Updates modal across all 6 themes
print("[6/6] Testing Updates modal across all 6 themes...")
um._resetForTest("19.0")
um.setFetcher(function()
    return "Version: 19.0\nDate: 2026-12-08\nTitle: SubUI V19\n\n## Notes\n- **Ready** across themes"
end)
um.checkUpdates({ force = true })

for _, themeName in ipairs({ "Original", "Obsidian", "Graphite", "Midnight", "Titanium", "Porcelain" }) do
    local w = SubUI:CreateWindow({ Name = "Upd_" .. themeName, Theme = themeName })
    w._popover:OpenUpdates(w._mainFrame, "19.0")
    local body = w._popover._popBody
    local header = childRole(body, "UpdatesHeader")
    local scroll = childRole(body, "ReleaseNotesScroll")
    local footer = childRole(body, "Footer")
    assertTrue(header ~= nil and footer ~= nil, themeName .. ": fixed header and footer exist")
    assertTrue(scroll ~= nil, themeName .. ": ReleaseNotesScroll exists")
    assertTrue(scroll.Position.Y.Offset == 136 and scroll.Size.Y.Offset == -172, themeName .. ": changelog occupies the content region")
    local row = childRole(scroll, "Change_1")
    assertTrue(row ~= nil, themeName .. ": populated release row")
    local filters = childRole(body, "CategoryFilters")
    assertEq(filters.AutomaticCanvasSize, Enum.AutomaticSize.X, themeName .. ": CategoryFilters uses AutomaticCanvasSize.X")
    local fLayout = filters:FindFirstChildOfClass("UIListLayout")
    assertTrue(fLayout ~= nil and fLayout.FillDirection == Enum.FillDirection.Horizontal and fLayout.VerticalAlignment == Enum.VerticalAlignment.Center, themeName .. ": CategoryFilters uses centered horizontal UIListLayout")
    childRole(filters, "Filter_All").MouseButton1Click:Fire()
    assertTrue(childRole(scroll, "Change_1") == row and row.Visible, themeName .. ": reused release row")
    assertTrue(footer.Position.Y.Offset == -28, themeName .. ": footer is anchored")
    local blocker = w._popover._pop and childRole(w._popover._pop, "ClickBlocker")
    assertTrue(blocker ~= nil and blocker.ZIndex > w._popover._backdrop.ZIndex, themeName .. ": ClickBlocker shields modal above OutsideCatcher")
    if blocker and blocker.MouseButton1Click then
        blocker.MouseButton1Click:Fire()
    end
    assertTrue(w._popover:IsOpen("update", w._mainFrame), themeName .. ": Clicking inside Updates modal keeps it open")
    w._popover._backdrop.MouseButton1Click:Fire()
    assertEq(w._popover:IsOpen("update", w._mainFrame), false, themeName .. ": Clicking outside Updates modal closes it")
    w:Destroy()
end

print("ALL 6 LIVE UPDATE REGRESSION GROUPS PASSED!")
