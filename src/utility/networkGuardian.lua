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
networkGuardian.MAX_REDIRECTS = 3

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
    -- Block dot-segment traversal (.., /./, or trailing /.)
    if url:find("..", 1, true) or url:find("/./", 1, true) or url:sub(-2) == "/." then
        return false, "url_path_traversal"
    end
    for _, prefix in ipairs(networkGuardian.ALLOWED_PREFIXES) do
        if url:sub(1, #prefix) == prefix then
            local remainder = url:sub(#prefix + 1)
            if remainder == "" or remainder == "." or remainder:find("//", 1, true) or not remainder:match("^[A-Za-z0-9_./%-]+$") then
                return false, "invalid_url_path"
            end
            return true, nil
        end
    end
    return false, "url_not_allowlisted"
end

function networkGuardian.validateRedirect(targetUrl: any, hopCount: number?): (boolean, string?)
    if (hopCount or 0) >= networkGuardian.MAX_REDIRECTS then
        return false, "too_many_redirects"
    end
    if typeof(targetUrl) ~= "string" or targetUrl == "" then
        return false, "missing_redirect_location"
    end
    local okUrl, reason = networkGuardian.isAllowedUrl(targetUrl)
    if not okUrl then
        return false, "redirect_" .. tostring(reason)
    end
    return true, nil
end

local function getHeaderCaseInsensitive(headers: any, name: string): string?
    if typeof(headers) ~= "table" then
        return nil
    end
    local target = string.lower(name)
    for k, v in pairs(headers) do
        if typeof(k) == "string" and string.lower(k) == target and typeof(v) == "string" then
            return v
        end
    end
    return nil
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

function networkGuardian.fetch(
    url: string,
    rawFetcher: (string) -> (boolean, any),
    maxRetries: number?,
    opts: { requireRedirectVerification: boolean? }?
): (boolean, string?)
    local okUrl, urlReason = networkGuardian.isAllowedUrl(url)
    if not okUrl then
        _blockedCount += 1
        _lastStatus = "blocked:" .. tostring(urlReason)
        trustEngine.recordViolation("network", tostring(urlReason), url)
        return false, urlReason
    end

    local requireVerifiedRedirect = opts ~= nil and opts.requireRedirectVerification == true
    local retries = math.clamp(maxRetries or 0, 0, 2)
    local lastErr: string? = nil

    for attempt = 0, retries do
        local currentUrl = url
        local hops = 0
        local terminalBlock = false

        while true do
            _requestCount += 1
            local ok, res = rawFetcher(currentUrl)
            if not ok then
                lastErr = tostring(res or "fetch_failed")
                break
            end

            if typeof(res) == "table" then
                local statusCode = tonumber(res.StatusCode or res.statusCode or res.status)
                if statusCode and statusCode >= 300 and statusCode < 400 then
                    local loc = getHeaderCaseInsensitive(res.Headers or res.headers, "location")
                    local okRedir, redirErr = networkGuardian.validateRedirect(loc, hops)
                    if not okRedir then
                        _blockedCount += 1
                        _lastStatus = "blocked:" .. tostring(redirErr)
                        trustEngine.recordViolation("network", tostring(redirErr), tostring(loc or currentUrl))
                        return false, redirErr
                    end
                    currentUrl = tostring(loc)
                    hops += 1
                    continue
                end

                local finalUrl = res.finalUrl or res.Url or res.url
                if finalUrl ~= nil then
                    local okFinal, finalReason = networkGuardian.isAllowedUrl(finalUrl)
                    if not okFinal then
                        _blockedCount += 1
                        local errCode = "redirect_" .. tostring(finalReason)
                        _lastStatus = "blocked:" .. errCode
                        trustEngine.recordViolation("network", errCode, tostring(finalUrl))
                        return false, errCode
                    end
                elseif requireVerifiedRedirect then
                    _blockedCount += 1
                    _lastStatus = "blocked:unverified_redirect_transport"
                    trustEngine.recordViolation("network", "unverified_redirect_transport", currentUrl)
                    return false, "unverified_redirect_transport"
                end

                if statusCode and (statusCode < 200 or statusCode >= 300) then
                    lastErr = "http_status_" .. tostring(math.floor(statusCode))
                    trustEngine.recordViolation("network", lastErr, currentUrl)
                    terminalBlock = true
                    break
                end

                local body = res.Body or res.body
                local okVal, valReason = networkGuardian.validateResponse(body)
                if okVal then
                    _lastStatus = "ok"
                    return true, body
                end
                lastErr = valReason
                trustEngine.recordViolation("network", tostring(valReason), currentUrl)
                break
            else
                if requireVerifiedRedirect then
                    _blockedCount += 1
                    _lastStatus = "blocked:unverified_redirect_transport"
                    trustEngine.recordViolation("network", "unverified_redirect_transport", currentUrl)
                    return false, "unverified_redirect_transport"
                end
                local okVal, valReason = networkGuardian.validateResponse(res)
                if okVal then
                    _lastStatus = "ok"
                    return true, res
                end
                lastErr = valReason
                trustEngine.recordViolation("network", tostring(valReason), currentUrl)
                break
            end
        end

        if terminalBlock then
            break
        end
        if attempt < retries and task and typeof((task :: any).wait) == "function" then
            pcall((task :: any).wait, 0.15)
        end
    end

    _lastStatus = "failed:" .. tostring(lastErr)
    return false, lastErr
end

function networkGuardian.getPolicyStatus(): {
    allowlist: { string },
    maxBytes: number,
    maxRedirects: number,
    redirectVerification: string,
    lastStatus: string,
    requestCount: number,
    blockedCount: number,
}
    return {
        allowlist = table.clone(networkGuardian.ALLOWED_PREFIXES),
        maxBytes = networkGuardian.MAX_BYTES,
        maxRedirects = networkGuardian.MAX_REDIRECTS,
        redirectVerification = "structured_responses_only",
        lastStatus = _lastStatus,
        requestCount = _requestCount,
        blockedCount = _blockedCount,
    }
end

return networkGuardian
