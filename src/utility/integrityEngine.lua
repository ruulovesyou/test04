--!strict
-- src/utility/integrityEngine.lua
-- Runtime environment integrity, release metadata verification, and documented client limits.
-- Zero embedded secrets, private keys, or anti-cheat bypasses.

local trustEngine = if script and script.Parent then require(script.Parent.trustEngine) else require("./trustEngine")

local integrityEngine = {}

integrityEngine.CLIENT_LIMITATIONS = {
    "Client-side Luau cannot cryptographically attest its own host executor or memory.",
    "Standard/PlayerGui fallback remains visible to game LocalScripts when isolated containers are unavailable.",
    "Engine-local rbxasset:// textures (e.g. default ScrollBar) are permitted by ZeroAsset.",
    "Opaque string-only HTTP APIs (game:HttpGet / HttpService:GetAsync) do not expose redirect chains; redirect validation applies only to structured HTTP responses.",
    "The 65536-byte parser limit applies after string transports allocate the response.",
    "Release metadata checks validate structure only. They cannot authenticate the publisher.",
}

function integrityEngine.isValidVersion(ver: any): boolean
    if typeof(ver) ~= "string" or #ver == 0 or #ver > 32 then
        return false
    end
    local stripped = ver:gsub("^[vV]", "")
    return stripped:match("^%d+%.%d+$") ~= nil
        or stripped:match("^%d+%.%d+%.%d+$") ~= nil
        or stripped:match("^%d+%.%d+%.%d+%.%d+$") ~= nil
end

function integrityEngine.verifyReleaseMetadata(meta: any): (boolean, string?)
    if typeof(meta) ~= "table" then
        trustEngine.recordViolation("integrity", "invalid_metadata_type", typeof(meta))
        return false, "invalid_metadata_type"
    end
    if not integrityEngine.isValidVersion(meta.version) then
        trustEngine.recordViolation("integrity", "invalid_release_version", tostring(meta.version))
        return false, "invalid_release_version"
    end
    if meta.title ~= nil and (typeof(meta.title) ~= "string" or #meta.title > 160) then
        trustEngine.recordViolation("integrity", "invalid_release_title", typeof(meta.title))
        return false, "invalid_release_title"
    end
    if meta.releaseDate ~= nil and (typeof(meta.releaseDate) ~= "string" or #meta.releaseDate > 64) then
        trustEngine.recordViolation("integrity", "invalid_release_date", typeof(meta.releaseDate))
        return false, "invalid_release_date"
    end
    return true, nil
end

function integrityEngine.checkRuntime(getServiceFn: (string) -> any): { ok: boolean, issues: { string }, limitations: { string } }
    local issues: { string } = {}
    if game == nil then
        table.insert(issues, "missing_game")
    else
        local okGs, isGsFn = pcall(function() return typeof((game :: any).GetService) == "function" end)
        if not okGs or not isGsFn then
            table.insert(issues, "invalid_GetService")
        end
    end
    if Instance == nil or typeof((Instance :: any).new) ~= "function" then
        table.insert(issues, "invalid_Instance_new")
    end
    for _, svcName in ipairs({ "Players", "TweenService", "UserInputService" }) do
        if getServiceFn(svcName) == nil then
            table.insert(issues, "missing_service:" .. svcName)
        end
    end
    return {
        ok = (#issues == 0),
        issues = issues,
        limitations = table.clone(integrityEngine.CLIENT_LIMITATIONS),
    }
end

return integrityEngine
