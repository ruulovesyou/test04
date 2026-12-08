-- tests/verify-v3-zerotrust.luau
-- SecureMode V3.0 (Zero Trust) regression tests:
-- TrustEngine redaction, StorageGuardian path traversal & schema checks,
-- NetworkGuardian URL allowlist & payload validation, IntegrityEngine metadata,
-- and extended V3 SecurityDiagnostics fields.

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
        return { Connected = true, Disconnect = function(c) c.Connected = false end }
    end
    function sig:Fire(...)
        for _, fn in ipairs(table.clone(listeners)) do fn(...) end
    end
    return sig
end

Vector2 = { zero = { X = 0, Y = 0 }, new = function(x, y) return { X = x or 0, Y = y or 0 } end }
UDim = { new = function(s, o) return { Scale = s or 0, Offset = o or 0 } end }
UDim2 = {
    new = function(xs, xo, ys, yo) return { X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } } end,
    fromOffset = function(x, y) return { X = { Scale = 0, Offset = x or 0 }, Y = { Scale = 0, Offset = y or 0 } } end,
    fromScale = function(x, y) return { X = { Scale = x or 0, Offset = 0 }, Y = { Scale = y or 0, Offset = 0 } } end,
}
Color3 = {
    new = function(r, g, b) return { R = r or 0, G = g or 0, B = b or 0 } end,
    fromRGB = function(r, g, b) return { R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255 } end,
}
TweenInfo = { new = function(t) return { Time = t or 0.15 } end }
Enum = setmetatable({}, { __index = function(s, k) local t = setmetatable({}, { __index = function(t2, n) t2[n] = { Name = n, EnumType = k }; return t2[n] end }); s[k] = t; return t end })
task = { spawn = function(fn, ...) fn(...) end, defer = function() end, delay = function() return {} end, cancel = function() end, wait = function() end }
Instance = { new = function() return { __isInstance = true, ClassName = "Frame", Name = "F", GetChildren = function() return {} end, GetDescendants = function() return {} end, Destroy = function() end } end }
game = {
    GetService = function(_, name)
        if name == "Players" then return { LocalPlayer = { CharacterAdded = makeSignal() }, PlayerRemoving = makeSignal() }
        elseif name == "RunService" then return { IsStudio = function() return false end }
        elseif name == "TweenService" then return {}
        elseif name == "UserInputService" then return { InputBegan = makeSignal(), InputEnded = makeSignal(), InputChanged = makeSignal() }
        elseif name == "HttpService" then return { GenerateGUID = function() return "11223344-5566-7788-99aa-bbccddeeff00" end }
        end
        return nil
    end,
}
getgenv = function() return {} end

local SubUI = require("./dist/SubUI")

print("[1/5] Testing version constants...")
assertEq(SubUI.Version, "19.1", "SubUI.Version == 19.1")
assertEq(SubUI.Security.VERSION, "3.0", "SubUI.Security.VERSION == 3.0")

print("[2/5] Testing StorageGuardian path traversal & schema validation...")
local sg = SubUI.Utility.StorageGuardian
local ok1, r1 = sg.validateRelativePath("../etc/passwd")
assertEq(ok1, false, "Blocks .. traversal")
assertEq(r1, "path_traversal", "Reason is path_traversal")
local ok2 = sg.validateRelativePath("C:\\Windows\\System32\\cmd.exe")
assertEq(ok2, false, "Blocks absolute path")
local ok3 = sg.validateRelativePath("SubUI/main.json")
assertEq(ok3, true, "Allows safe relative path")
local ok4 = sg.validateConfigSchema("not_a_table")
assertEq(ok4, false, "Rejects non-table config schema")
local ok5 = sg.validatePayloadSize(string.rep("A", sg.MAX_FILE_BYTES + 1))
assertEq(ok5, false, "Rejects oversized config payload")

print("[3/5] Testing NetworkGuardian allowlist & response validation...")
local ng = SubUI.Utility.NetworkGuardian
local okN1, rN1 = ng.fetch("https://evil.example.com/payload.lua", function() return true, "print(1)" end, 0)
assertEq(okN1, false, "Blocks non-allowlisted URL")
assertEq(rN1, "url_not_allowlisted", "Reason is url_not_allowlisted")
local okN2, rN2 = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function() return true, "<!DOCTYPE html><html>404</html>" end, 0)
assertEq(okN2, false, "Rejects HTML error page")
assertEq(rN2, "html_error_page", "Reason is html_error_page")
local okN3, body3 = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function() return true, "Version: 19.1\n\n- OK" end, 0)
assertEq(okN3, true, "Allows valid allowlisted response")
assertTrue(body3 ~= nil, "Returns valid body")

print("[4/5] Testing TrustEngine redaction & IntegrityEngine metadata...")
local te = SubUI.Utility.TrustEngine
local red = te.redact("Error at C:\\Users\\Alice\\secret\\file.lua?token=abc")
assertEq(red:find("Alice", 1, true), nil, "Redacts user path")
assertEq(red:find("token=abc", 1, true), nil, "Redacts query string")
local ie = SubUI.Utility.IntegrityEngine
local okM1 = ie.verifyReleaseMetadata({ version = "19.1" })
assertEq(okM1, true, "Valid metadata passes")
local okM2 = ie.verifyReleaseMetadata({ version = "bad" })
assertEq(okM2, false, "Invalid metadata rejected")

print("[5/5] Testing extended V3 SecurityDiagnostics...")
local diag = SubUI:GetSecurityDiagnostics()
assertEq(diag.securityVersion, "3.0", "diag.securityVersion == 3.0")
assertEq(diag.subuiVersion, "19.1", "diag.subuiVersion == 19.1")
assertTrue(type(diag.networkPolicy) == "table", "diag.networkPolicy present")
assertTrue(type(diag.storagePolicy) == "table", "diag.storagePolicy present")
assertTrue(type(diag.policyViolations) == "table" and diag.policyViolations.total >= 4, "diag.policyViolations tracked")
assertTrue(type(diag.unsupportedCapabilities) == "table", "diag.unsupportedCapabilities present")
assertTrue(type(diag.limitations) == "table" and #diag.limitations >= 1, "diag.limitations present")

print("ALL 5 SECUREMODE V3 ZERO-TRUST GROUPS PASSED!")
