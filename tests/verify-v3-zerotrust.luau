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
assertEq(SubUI.Version, "20.0", "SubUI.Version == 20.0")
assertEq(SubUI.Security.VERSION, "3.0", "SubUI.Security.VERSION == 3.0")

print("[2/5] Testing StorageGuardian path traversal & schema validation...")
local sg = SubUI.Utility.StorageGuardian
local ok1, r1 = sg.validateRelativePath("../etc/passwd")
assertEq(ok1, false, "Blocks .. traversal")
assertEq(r1, "path_traversal", "Reason is path_traversal")
local ok2 = sg.validateRelativePath("C:\\Windows\\System32\\cmd.exe")
assertEq(ok2, false, "Blocks absolute path")
local okAds = sg.validateRelativePath("SubUI/main.json:hidden")
assertEq(okAds, false, "Blocks Windows ADS colon path")
local okEnc = sg.validateRelativePath("SubUI/%2e%2e/escape.json")
assertEq(okEnc, false, "Blocks percent-encoded traversal")
local sessAdapter = SubUI.Utility.Storage.createSessionAdapter()
local okSessWrite, sessErr = sessAdapter:write("../escape.json", "{}")
assertEq(okSessWrite, false, "Storage adapter enforces StorageGuardian path check on write")
assertEq(sessErr, "path_traversal", "Storage adapter returns path_traversal")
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
local okTrav, rTrav = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/../../evil/repo/main/liveupdate.md", function() return true, "Version: 19.1\n\n- Evil" end, 0)
assertEq(okTrav, false, "Blocks allowlist dot-segment traversal")
assertEq(rTrav, "url_path_traversal", "Reason is url_path_traversal")
local okPct, rPct = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/%2e%2e/evil", function() return true, "Version: 19.1\n\n- Evil" end, 0)
assertEq(okPct, false, "Blocks percent-encoded URL bypass")
assertEq(rPct, "unsafe_url_syntax", "Reason is unsafe_url_syntax")
local okAt = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/@evil.com/liveupdate.md", function() return true, "Version: 19.1\n\n- Evil" end, 0)
assertEq(okAt, false, "Blocks URL userinfo @")
local okQ = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md?leak=1", function() return true, "Version: 19.1\n\n- Evil" end, 0)
assertEq(okQ, false, "Blocks URL query string exfiltration")
local okN2, rN2 = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function() return true, "<!DOCTYPE html><html>404</html>" end, 0)
assertEq(okN2, false, "Rejects HTML error page")
assertEq(rN2, "html_error_page", "Reason is html_error_page")
local okN3, body3 = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function() return true, "Version: 19.1\n\n- OK" end, 0)
assertEq(okN3, true, "Allows valid allowlisted response")
assertTrue(body3 ~= nil, "Returns valid body")

-- HTTP redirect & trailing-dot URL negative tests
local okTrailDot, rTrailDot = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/.", function() return true, "Version: 19.1\n\n- Evil" end, 0)
assertEq(okTrailDot, false, "Blocks trailing /. URL")
assertEq(rTrailDot, "url_path_traversal", "Trailing /. reason is url_path_traversal")

local okRedirOff, rRedirOff = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    return true, { StatusCode = 302, Headers = { Location = "https://evil.example.com/payload" } }
end, 0)
assertEq(okRedirOff, false, "Blocks 302 redirect to off-allowlist host")
assertEq(rRedirOff, "redirect_url_not_allowlisted", "Reason is redirect_url_not_allowlisted")

local okRedirHttp, rRedirHttp = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    return true, { StatusCode = 301, Headers = { Location = "http://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md" } }
end, 0)
assertEq(okRedirHttp, false, "Blocks HTTPS->HTTP downgrade redirect")
assertEq(rRedirHttp, "redirect_url_not_allowlisted", "Downgrade reason is redirect_url_not_allowlisted")

local okRedirRel = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    return true, { StatusCode = 307, Headers = { location = "//evil.example.com/x" } }
end, 0)
assertEq(okRedirRel, false, "Blocks scheme-relative redirect")

local okRedirMissing, rRedirMissing = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    return true, { StatusCode = 302, Headers = {} }
end, 0)
assertEq(okRedirMissing, false, "Blocks 302 with missing Location")
assertEq(rRedirMissing, "missing_redirect_location", "Reason is missing_redirect_location")

local hops = 0
local okRedirLoop, rRedirLoop = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    hops += 1
    return true, { StatusCode = 302, Headers = { Location = "https://raw.githubusercontent.com/ruulovesyou/test04/main/hop" .. tostring(hops) } }
end, 0)
assertEq(okRedirLoop, false, "Blocks redirect chain exceeding MAX_REDIRECTS")
assertEq(rRedirLoop, "too_many_redirects", "Reason is too_many_redirects")

local okFinalUrl, rFinalUrl = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    return true, { StatusCode = 200, Url = "https://evil.example.com/final", Body = "Version: 19.1\n\n- Evil" }
end, 0)
assertEq(okFinalUrl, false, "Blocks 200 response with off-allowlist finalUrl")
assertEq(rFinalUrl, "redirect_url_not_allowlisted", "FinalUrl reason is redirect_url_not_allowlisted")

local okHttp403, rHttp403 = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    return true, { StatusCode = 403, Body = "Forbidden" }
end, 0)
assertEq(okHttp403, false, "Blocks non-2xx HTTP status")
assertEq(rHttp403, "http_status_403", "Reason is http_status_403")

local okUnverified, rUnverified = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function()
    return true, "Version: 19.1\n\n- Opaque"
end, 0, { requireRedirectVerification = true })
assertEq(okUnverified, false, "Rejects opaque string transport when redirect verification required")
assertEq(rUnverified, "unverified_redirect_transport", "Reason is unverified_redirect_transport")

local redirStep = 0
local okRedirPass, redirBody = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function(u)
    redirStep += 1
    if redirStep == 1 then
        return true, { StatusCode = 302, Headers = { Location = "https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate_v2.md" } }
    end
    assertEq(u, "https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate_v2.md", "Followed allowlisted Location")
    return true, { StatusCode = 200, Url = u, Body = "Version: 19.1\n\n- Validated" }
end, 0, { requireRedirectVerification = true })
assertEq(okRedirPass, true, "Allows valid 1-hop allowlisted redirect")
assertTrue(redirBody ~= nil and redirBody:find("Validated", 1, true) ~= nil, "Returns redirected valid body")

print("[4/5] Testing TrustEngine redaction & IntegrityEngine metadata...")
local te = SubUI.Utility.TrustEngine
local red = te.redact("Error at C:\\Users\\Alice\\secret\\file.lua?token=abc Bearer eyJ123.abc ghp_secret12345 https://u:p@host/x D:\\priv\\a.lua")
assertEq(red:find("Alice", 1, true), nil, "Redacts user path")
assertEq(red:find("token=abc", 1, true), nil, "Redacts query string")
assertEq(red:find("eyJ123", 1, true), nil, "Redacts Bearer token")
assertEq(red:find("ghp_secret12345", 1, true), nil, "Redacts GitHub token")
assertEq(red:find("u:p@", 1, true), nil, "Redacts URL credentials")
assertEq(red:find("priv", 1, true), nil, "Redacts local drive path")
local ie = SubUI.Utility.IntegrityEngine
local okM1 = ie.verifyReleaseMetadata({ version = "19.1", title = "Valid" })
assertEq(okM1, true, "Valid metadata passes")
local okM2 = ie.verifyReleaseMetadata({ version = "19.1; rm -rf /" })
assertEq(okM2, false, "Trailing injection in version rejected")
for _, badVer in ipairs({ "19.1.", "19.1..2", "19.1...", "19.1.2.3.4", "19", "19.1-evil", string.rep("1.", 20) .. "1" }) do
    assertEq(ie.verifyReleaseMetadata({ version = badVer }), false, "Malformed version rejected: " .. badVer)
end
local okM3 = ie.verifyReleaseMetadata({ version = "19.1", title = string.rep("A", 200) })
assertEq(okM3, false, "Oversized title rejected")

print("[5/5] Testing extended V3 SecurityDiagnostics...")
local diag = SubUI:GetSecurityDiagnostics()
assertEq(diag.securityVersion, "3.0", "diag.securityVersion == 3.0")
assertEq(diag.subuiVersion, "20.0", "diag.subuiVersion == 20.0")
assertTrue(type(diag.networkPolicy) == "table", "diag.networkPolicy present")
assertTrue(type(diag.storagePolicy) == "table", "diag.storagePolicy present")
assertTrue(type(diag.policyViolations) == "table" and diag.policyViolations.total >= 4, "diag.policyViolations tracked")
assertTrue(type(diag.unsupportedCapabilities) == "table", "diag.unsupportedCapabilities present")
assertTrue(type(diag.limitations) == "table" and #diag.limitations >= 1, "diag.limitations present")

print("[6/6] Testing StorageGuardian schema and IntegrityEngine.checkRuntime...")
local okSchemaBadFn = sg.validateConfigSchema({ bad = function() end })
assertEq(okSchemaBadFn, false, "Schema rejects function values")
local okSchemaBadKey = sg.validateConfigSchema({ [{}] = "x" })
assertEq(okSchemaBadKey, false, "Schema rejects non-string/number keys")
local deepTbl: any = {}
local cur = deepTbl
for _ = 1, 20 do
    cur.next = {}
    cur = cur.next
end
local okSchemaDeep = sg.validateConfigSchema(deepTbl)
assertEq(okSchemaDeep, false, "Schema rejects excessive nesting depth")
local okSchemaGood = sg.validateConfigSchema({ theme = "Dark", volume = 0.5, flags = { a = true } })
assertEq(okSchemaGood, true, "Schema accepts valid config table")

local origGame = (getfenv() :: any).game;
(getfenv() :: any).game = { GetService = "not_a_function" }
local rtCheck = ie.checkRuntime(function(_s: string) return {} end);
(getfenv() :: any).game = origGame
assertEq(rtCheck.ok, false, "checkRuntime detects non-function game.GetService")

-- E2E: UpdateManager default transport fails safely with unverified_redirect_transport when redirect metadata is missing
local um = SubUI.UpdateManager
assertTrue(um ~= nil, "SubUI.UpdateManager is available")
um.setFetcher(nil)
local origHttpGet = (getfenv() :: any).game.HttpGet;
(getfenv() :: any).game.HttpGet = function(_self: any, _url: string)
    return "# SubUI 19.1\n- ok"
end
local prevNgRej = SubUI:GetSecurityDiagnostics().policyViolations.total
um.checkUpdates({ force = true })
local umState = um.getState();
(getfenv() :: any).game.HttpGet = origHttpGet
assertEq(umState.status, "Unable to connect", "UpdateManager rejects opaque 200 response without redirect metadata")
assertEq(umState.error, "unverified_redirect_transport", "UpdateManager reports exact unverified_redirect_transport error")
assertTrue(SubUI:GetSecurityDiagnostics().policyViolations.total > prevNgRej, "NetworkGuardian specifically rejected unverified_redirect_transport")

-- Positive control: NetworkGuardian.fetch succeeds with verified redirect URL
local okNgPos, bodyNgPos = ng.fetch("https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md", function(_u: string)
    return true, {
        statusCode = 200,
        body = "# SubUI 19.1\n- ok",
        url = "https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md",
    }
end, 1, { requireRedirectVerification = true })
assertEq(okNgPos, true, "NetworkGuardian positive control succeeds with verified URL")
assertEq(bodyNgPos, "# SubUI 19.1\n- ok", "NetworkGuardian positive control returns body")

print("ALL 6 SECUREMODE V3 ZERO-TRUST GROUPS PASSED!")
