--!strict
-- src/utility/trustEngine.lua
-- Zero-Trust policy enforcement, untrusted-input validation, and diagnostic redaction.

local trustEngine = {}

trustEngine.VERSION = "3.0"

local MAX_VIOLATIONS = 32
local _policyViolations: { { timestamp: number, domain: string, code: string, detail: string } } = {}
local _totalViolations = 0

function trustEngine.redact(text: any): string
    local s = tostring(text or "")
    -- Redact URL credentials, auth/GitHub tokens, local absolute paths, and query strings
    s = s:gsub("://[^/%s@]+@", "://<REDACTED>@")
    s = s:gsub("[Bb]earer%s+[%w%._%-]+", "Bearer <REDACTED>")
    s = s:gsub("gh[pousr]_[A-Za-z0-9_]+", "<REDACTED_TOKEN>")
    s = s:gsub("github_pat_[A-Za-z0-9_]+", "<REDACTED_TOKEN>")
    s = s:gsub("[A-Za-z]:\\Users\\[^\\/:*?\"<>|\r\n]+", "<USER_PATH>")
    s = s:gsub("[A-Za-z]:\\[^%s\"'\r\n]+", "<LOCAL_PATH>")
    s = s:gsub("/Users/[^/%s]+", "<USER_PATH>")
    s = s:gsub("/home/[^/%s]+", "<USER_PATH>")
    s = s:gsub("(%?[^%s]+)", "?<REDACTED>")
    return s
end

function trustEngine.bounded(text: any, limit: number): string
    local raw = tostring(text or "")
    if #raw > 4096 then return "[oversized diagnostic]" end
    local safe = trustEngine.redact(raw)
    if #safe <= limit then return safe end
    local cut = utf8.offset(safe, 0, limit + 1) or limit + 1
    return safe:sub(1, cut - 1)
end

function trustEngine.recordViolation(domain: string, code: string, detail: string?)
    _totalViolations += 1
    if #_policyViolations >= MAX_VIOLATIONS then
        table.remove(_policyViolations, 1)
    end
    table.insert(_policyViolations, {
        timestamp = os.clock(),
        domain = trustEngine.bounded(domain, 64),
        code = trustEngine.bounded(code, 96),
        detail = trustEngine.bounded(detail, 512),
    })
end

function trustEngine.getViolations(): { total: number, recent: { any } }
    local copy = {}
    for i, v in ipairs(_policyViolations) do
        copy[i] = {
            timestamp = v.timestamp,
            domain = v.domain,
            code = v.code,
            detail = v.detail,
        }
    end
    return {
        total = _totalViolations,
        recent = copy,
    }
end

function trustEngine.resetForTest()
    table.clear(_policyViolations)
    _totalViolations = 0
end

return trustEngine
