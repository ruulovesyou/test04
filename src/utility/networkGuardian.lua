--!strict
-- src/utility/networkGuardian.lua
-- Centralized Zero-Trust HTTP gateway: HTTPS allowlist, URL/payload validation,
-- timeout, controlled retry, and display-only enforcement (never executes responses).

local trustEngine = if script and script.Parent then require(script.Parent.trustEngine) else require("./trustEngine")

local networkGuardian = {}

networkGuardian.ALLOWED_PREFIXES = {
    "https://raw.githubusercontent.com/ruulovesyou/test04/",
}
networkGuardian.MAX_BYTES = 65536

local _lastStatus = "idle"
local _requestCount = 0
local _blockedCount = 0

function networkGuardian.isAllowedUrl(url: any): (boolean, string?)
    if typeof(url) ~= "string" or url == "" then
        return false, "empty_url"
    end
    if url:find("[%s%c]") then
        return false, "invalid_url_chars"
    end
    -- Block URL userinfo (@), query/fragment injection (?/#), backslashes, and percent-encoding tricks
    if url:find("@", 1, true) or url:find("?", 1, true) or url:find("#", 1, true) or url:find("\\", 1, true) or url:find("%", 1, true) then
        return false, "unsafe_url_syntax"
    end
    -- Block dot-segment traversal (.. or /./)
    if url:find("..", 1, true) or url:find("/./", 1, true) then
        return false, "url_path_traversal"
    end
    for _, prefix in ipairs(networkGuardian.ALLOWED_PREFIXES) do
        if url:sub(1, #prefix) == prefix then
            local remainder = url:sub(#prefix + 1)
            if remainder == "" or remainder:find("//", 1, true) or not remainder:match("^[A-Za-z0-9_./%-]+$") then
                return false, "invalid_url_path"
            end
            return true, nil
        end
    end
    return false, "url_not_allowlisted"
end

function networkGuardian.validateResponse(body: any): (boolean, string?)
    if typeof(body) ~= "string" then
        return false, "non_string_response"
    end
    if #body == 0 then
        return false, "empty_response"
    end
    if #body > networkGuardian.MAX_BYTES then
        return false, "response_too_large"
    end
    local head = string.lower(body:sub(1, 128))
    if head:find("<!doctype html", 1, true) or head:find("<html", 1, true) then
        return false, "html_error_page"
    end
    return true, nil
end

function networkGuardian.fetch(url: string, rawFetcher: (string) -> (boolean, string?), maxRetries: number?): (boolean, string?)
    local okUrl, urlReason = networkGuardian.isAllowedUrl(url)
    if not okUrl then
        _blockedCount += 1
        _lastStatus = "blocked:" .. tostring(urlReason)
        trustEngine.recordViolation("network", tostring(urlReason), url)
        return false, urlReason
    end

    local retries = math.clamp(maxRetries or 0, 0, 2)
    local lastErr: string? = nil
    for attempt = 0, retries do
        _requestCount += 1
        local ok, res = rawFetcher(url)
        if ok then
            local okVal, valReason = networkGuardian.validateResponse(res)
            if okVal then
                _lastStatus = "ok"
                return true, res
            end
            lastErr = valReason
            trustEngine.recordViolation("network", tostring(valReason), url)
        else
            lastErr = tostring(res or "fetch_failed")
        end
        if attempt < retries and task and typeof((task :: any).wait) == "function" then
            pcall((task :: any).wait, 0.15)
        end
    end

    _lastStatus = "failed:" .. tostring(lastErr)
    return false, lastErr
end

function networkGuardian.getPolicyStatus(): { allowlist: { string }, maxBytes: number, lastStatus: string, requestCount: number, blockedCount: number }
    return {
        allowlist = table.clone(networkGuardian.ALLOWED_PREFIXES),
        maxBytes = networkGuardian.MAX_BYTES,
        lastStatus = _lastStatus,
        requestCount = _requestCount,
        blockedCount = _blockedCount,
    }
end

return networkGuardian
