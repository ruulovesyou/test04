--!strict
-- src/utility/updateManager.lua
-- Asynchronous, executor-agnostic GitHub live update fetcher, Markdown display parser,
-- offline cache, version comparator, and reactive state notifier.
-- Strictly treats downloaded Markdown as display data (never executable code).

local security = if script and script.Parent then require(script.Parent.security) else require("./security")
local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")
local signal = if script and script.Parent then require(script.Parent.signal) else require("./signal")
local storage = if script and script.Parent then require(script.Parent.storage) else require("./storage")
local networkGuardian = if script and script.Parent then require(script.Parent.networkGuardian) else require("./networkGuardian")
local integrityEngine = if script and script.Parent then require(script.Parent.integrityEngine) else require("./integrityEngine")

local updateManager = {}

updateManager.DEFAULT_URL = "https://raw.githubusercontent.com/ruulovesyou/test04/main/liveupdate.md"
updateManager.CACHE_PATH = "SubUI/liveupdate_cache.json"
updateManager.MAX_PAYLOAD_BYTES = 65536
updateManager.DEFAULT_TIMEOUT_SEC = 8
updateManager.STRUCTURED_CACHE_PATH = "SubUI/updates_feed.json"
updateManager.DEFAULT_CACHE_LIFETIME = 900
updateManager.DEFAULT_STRUCTURED_URL = "https://raw.githubusercontent.com/ruulovesyou/test04/main/updates.json"

export type UpdateStatus =
    "Checking for updates..."
    | "Up to date"
    | "New update available"
    | "Unable to connect"
    | "Showing cached updates"

export type MarkdownBlock = {
    kind: "heading" | "bullet" | "paragraph",
    level: number?,
    richText: string,
    rawText: string,
}

export type UpdateState = {
    status: UpdateStatus,
    localVersion: string,
    remoteVersion: string?,
    title: string?,
    releaseDate: string?,
    rawMarkdown: string?,
    blocks: { MarkdownBlock },
    lastRefreshedAt: string?,
    lastRefreshedUnix: number?,
    fromCache: boolean,
    checking: boolean,
    error: string?,
}

local _stateChanged = signal.new()
local _inFlight = false
local _requestToken = 0
local _initialized = false
local _customFetcher: ((string) -> string)? = nil
local _customUrl: string? = nil
local _structuredUrl: string? = updateManager.DEFAULT_STRUCTURED_URL
local _structuredCacheUntil = 0
local _structuredToken = 0
local _activeUrl, _timeout, _feedError
local function supersede()
    _structuredToken += 1
    _activeUrl, _feedError = nil, nil
    if _timeout then
        pcall(task.cancel, _timeout)
        _timeout = nil
    end
end
local _structuredReleases: { any } = {}
local _structuredLatest: string? = nil
local _structuredChanged = signal.new()
local _seenVersions: { [string]: boolean } = {}

local _state: UpdateState = {
    status = "Checking for updates...",
    localVersion = "19.0",
    remoteVersion = nil,
    title = nil,
    releaseDate = nil,
    rawMarkdown = nil,
    blocks = {},
    lastRefreshedAt = nil,
    lastRefreshedUnix = nil,
    fromCache = false,
    checking = false,
    error = nil,
}

local function deepClone(v: any, depth: number?): any
    local d = depth or 0
    if d > 8 or typeof(v) ~= "table" then
        return v
    end
    local out: { [any]: any } = {}
    for k, val in pairs(v) do
        out[k] = deepClone(val, d + 1)
    end
    return out
end

local function trim(s: string): string
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function formatTimestamp(unixSec: number?): string
    local ts = unixSec or os.time()
    local ok, formatted = pcall(function()
        return os.date("%Y-%m-%d %H:%M", ts)
    end)
    if ok and typeof(formatted) == "string" then
        return formatted
    end
    return tostring(ts)
end

-- Parse strict numeric version tuple (optional leading 'v'/'V', 2..4 dot-separated segments, max 32 chars)
local function parseVersionTuple(ver: any): { string }?
    if typeof(ver) ~= "string" then
        return nil
    end
    local str = trim(ver)
    if not integrityEngine.isValidVersion(str) then
        return nil
    end
    local core = str:gsub("^[vV]", "")
    local parts: { string } = {}
    for seg in core:gmatch("%d+") do
        local digits = seg:gsub("^0+", "")
        table.insert(parts, if digits == "" then "0" else digits)
    end
    if #parts < 2 or #parts > 4 then
        return nil
    end
    return parts
end

-- Returns 1 if a > b, -1 if a < b, 0 if equal (nil if unparseable)
function updateManager.compareVersions(a: any, b: any): number?
    local pa = parseVersionTuple(a)
    local pb = parseVersionTuple(b)
    if not pa or not pb then
        return nil
    end
    local len = math.max(#pa, #pb)
    for i = 1, len do
        local va = pa[i] or "0"
        local vb = pb[i] or "0"
        if #va ~= #vb then return if #va > #vb then 1 else -1 end
        if va > vb then
            return 1
        elseif va < vb then
            return -1
        end
    end
    return 0
end

-- Escape raw text first, then convert non-overlapping **bold** and `code` spans to RichText
local function formatInlineMarkdown(raw: string): string
    local escaped = runtime.escapeRichText(raw)
    local out = {}
    local i = 1
    local len = #escaped
    while i <= len do
        local boldStart = escaped:find("**", i, true)
        local codeStart = escaped:find("`", i, true)
        if not boldStart and not codeStart then
            table.insert(out, escaped:sub(i))
            break
        end
        if codeStart and (not boldStart or codeStart < boldStart) then
            local codeEnd = escaped:find("`", codeStart + 1, true)
            if codeEnd then
                table.insert(out, escaped:sub(i, codeStart - 1))
                local inner = escaped:sub(codeStart + 1, codeEnd - 1)
                if inner == "" then
                    table.insert(out, "``")
                else
                    table.insert(out, '<font face="Code">' .. inner .. "</font>")
                end
                i = codeEnd + 1
            else
                table.insert(out, escaped:sub(i, codeStart))
                i = codeStart + 1
            end
        elseif boldStart then
            local boldEnd = escaped:find("**", boldStart + 2, true)
            if boldEnd then
                table.insert(out, escaped:sub(i, boldStart - 1))
                local inner = escaped:sub(boldStart + 2, boldEnd - 1)
                if inner == "" then
                    table.insert(out, "****")
                else
                    table.insert(out, "<b>" .. inner .. "</b>")
                end
                i = boldEnd + 2
            else
                table.insert(out, escaped:sub(i, boldStart + 1))
                i = boldStart + 2
            end
        end
    end
    return table.concat(out)
end

-- Parse Markdown into display-only blocks (headings, bullets, bold, paragraphs)
function updateManager.parseMarkdown(rawBody: string): { MarkdownBlock }
    local blocks: { MarkdownBlock } = {}
    local paraLines: { string } = {}

    local function flushPara()
        if #paraLines == 0 then
            return
        end
        local joined = trim(table.concat(paraLines, " "))
        table.clear(paraLines)
        if joined ~= "" then
            table.insert(blocks, {
                kind = "paragraph",
                richText = formatInlineMarkdown(joined),
                rawText = joined,
            })
        end
    end

    for line in (rawBody .. "\n"):gmatch("([^\r\n]*)\r?\n") do
        local t = trim(line)
        if t == "" then
            flushPara()
        else
            local hashes, hText = t:match("^(#+)%s+(.+)$")
            if hashes and hText then
                flushPara()
                table.insert(blocks, {
                    kind = "heading",
                    level = math.clamp(#hashes, 1, 3),
                    richText = "<b>" .. runtime.escapeRichText(trim(hText)) .. "</b>",
                    rawText = trim(hText),
                })
            else
                local bText = t:match("^[-*]%s+(.+)$") or t:match("^•%s+(.+)$")
                if bText then
                    flushPara()
                    local cleanBullet = trim(bText)
                    table.insert(blocks, {
                        kind = "bullet",
                        richText = "• " .. formatInlineMarkdown(cleanBullet),
                        rawText = cleanBullet,
                    })
                else
                    table.insert(paraLines, t)
                end
            end
        end
    end
    flushPara()
    return blocks
end

-- Validate and parse liveupdate.md payload
function updateManager.parsePayload(rawText: any): (boolean, {
    version: string,
    releaseDate: string?,
    title: string?,
    blocks: { MarkdownBlock },
    rawMarkdown: string,
}?, string?)
    if typeof(rawText) ~= "string" then
        return false, nil, "non_string_payload"
    end
    if #rawText == 0 then
        return false, nil, "empty_payload"
    end
    if #rawText > updateManager.MAX_PAYLOAD_BYTES then
        return false, nil, "payload_too_large"
    end
    local lowerHead = string.lower(rawText:sub(1, 128))
    if lowerHead:find("<!doctype html", 1, true) or lowerHead:find("<html", 1, true) then
        return false, nil, "html_error_page"
    end

    local versionStr: string? = nil
    local dateStr: string? = nil
    local titleStr: string? = nil
    local bodyLines: { string } = {}
    local inHeader = true

    for line in (rawText .. "\n"):gmatch("([^\r\n]*)\r?\n") do
        local t = trim(line)
        if inHeader then
            local k, v = t:match("^([%w_%-]+)%s*:%s*(.+)$")
            if k and v then
                local lk = string.lower(k)
                if lk == "version" then
                    versionStr = trim(v)
                elseif lk == "date" or lk == "releasedate" or lk == "release_date" then
                    dateStr = trim(v)
                elseif lk == "title" then
                    titleStr = trim(v)
                else
                    inHeader = false
                    table.insert(bodyLines, line)
                end
            elseif t ~= "" then
                inHeader = false
                table.insert(bodyLines, line)
            end
        else
            table.insert(bodyLines, line)
        end
    end

    if not versionStr or not parseVersionTuple(versionStr) then
        return false, nil, "missing_or_invalid_version"
    end

    local okMeta, metaErr = integrityEngine.verifyReleaseMetadata({
        version = versionStr,
        title = titleStr,
        releaseDate = dateStr,
    })
    if not okMeta then
        return false, nil, metaErr
    end

    local bodyText = trim(table.concat(bodyLines, "\n"))
    local blocks = updateManager.parseMarkdown(bodyText)
    if #blocks == 0 then
        return false, nil, "empty_release_notes"
    end

    return true, {
        version = versionStr,
        releaseDate = dateStr,
        title = titleStr,
        blocks = blocks,
        rawMarkdown = bodyText,
    }, nil
end

local function emitChanged()
    _stateChanged:Fire(updateManager.getState())
end

local function saveCache(parsed: any, refreshedUnix: number, refreshedAt: string)
    local http = security.getService("HttpService")
    if not http or typeof((http :: any).JSONEncode) ~= "function" then
        return
    end
    local okEnc, jsonStr = pcall(function()
        return (http :: any):JSONEncode({
            version = parsed.version,
            releaseDate = parsed.releaseDate,
            title = parsed.title,
            rawMarkdown = parsed.rawMarkdown,
            lastRefreshedUnix = refreshedUnix,
            lastRefreshedAt = refreshedAt,
        })
    end)
    if not okEnc or typeof(jsonStr) ~= "string" then
        return
    end
    local adapter = storage.resolve(nil)
    if adapter then
        pcall(function() adapter:ensureFolder("SubUI") end)
        pcall(function() adapter:write(updateManager.CACHE_PATH, jsonStr) end)
    end
end

local function loadCache(): boolean
    local http = security.getService("HttpService")
    if not http or typeof((http :: any).JSONDecode) ~= "function" then
        return false
    end
    local adapter = storage.resolve(nil)
    if not adapter or not adapter:exists(updateManager.CACHE_PATH) then
        return false
    end
    local okRead, content = adapter:read(updateManager.CACHE_PATH)
    if not okRead or typeof(content) ~= "string" or content == "" then
        return false
    end
    local okDec, decoded = pcall(function()
        return (http :: any):JSONDecode(content)
    end)
    if not okDec or typeof(decoded) ~= "table" then
        return false
    end
    if not integrityEngine.verifyReleaseMetadata({
        version = decoded.version,
        title = decoded.title,
        releaseDate = decoded.releaseDate,
    }) then
        return false
    end
    local rawMd = if typeof(decoded.rawMarkdown) == "string" then decoded.rawMarkdown else ""
    local blocks = updateManager.parseMarkdown(rawMd)
    if #blocks == 0 then
        return false
    end

    _state.remoteVersion = decoded.version
    _state.title = if typeof(decoded.title) == "string" then decoded.title else nil
    _state.releaseDate = if typeof(decoded.releaseDate) == "string" then decoded.releaseDate else nil
    _state.rawMarkdown = rawMd
    _state.blocks = blocks
    _state.lastRefreshedUnix = if typeof(decoded.lastRefreshedUnix) == "number" then decoded.lastRefreshedUnix else nil
    _state.lastRefreshedAt = if typeof(decoded.lastRefreshedAt) == "string" then decoded.lastRefreshedAt else nil
    _state.fromCache = true
    _state.status = "Showing cached updates"
    return true
end

local function defaultHttpFetch(url: string): (boolean, any)
    if _customFetcher then
        local ok, res = pcall(_customFetcher, url)
        return ok, if ok then res else tostring(res)
    end
    local http = security.getService("HttpService")
    if http then
        local okReq, resReq = pcall(function()
            return (http :: any):RequestAsync({ Url = url, Method = "GET" })
        end)
        if okReq and typeof(resReq) == "table" then
            return true, {
                statusCode = resReq.StatusCode or 200,
                body = resReq.Body or "",
                headers = resReq.Headers,
                url = resReq.Url,
            }
        end
    end
    if game then
        local okGet, resGet = pcall(function()
            return (game :: any):HttpGet(url)
        end)
        if okGet and typeof(resGet) == "string" then
            return true, resGet
        end
    end
    if http then
        local okAsync, resAsync = pcall(function()
            return (http :: any):GetAsync(url)
        end)
        if okAsync and typeof(resAsync) == "string" then
            return true, resAsync
        end
        return false, tostring(resAsync)
    end
    return false, "http_unavailable"
end

function updateManager.setFetcher(fn: ((string) -> string)?)
    _customFetcher = fn
end

function updateManager.setUrl(url: string?)
    _customUrl = url
end

local function sanitizeFeed(data: any): ({ any }?, string?, string?)
    if typeof(data) ~= "table" or typeof(data.Releases) ~= "table" then return nil, nil, "invalid_releases" end
    local releases, seen = {}, {}
    for _, raw in ipairs(data.Releases) do
        if typeof(raw) == "table" and integrityEngine.isValidVersion(raw.Version) and not seen[raw.Version] then
            seen[raw.Version] = true
            local changes = {}
            if typeof(raw.Changes) == "table" then
                local changeSeen = {}
                for _, change in ipairs(raw.Changes) do
                    if typeof(change) == "table" and typeof(change.Title) == "string" and change.Title ~= "" then
                        local kind = tostring(change.Type or "Added")
                        if kind ~= "Added" and kind ~= "Improved" and kind ~= "Fixed" and kind ~= "Breaking" then kind = "Added" end
                        local scope = tostring(change.Scope or "Library")
                        if scope ~= "Library" and scope ~= "Games" and scope ~= "API" then scope = "Library" end
                        local placeIds = {}
                        if typeof(change.PlaceIds) == "table" then
                            for _, id in ipairs(change.PlaceIds) do local n = tonumber(id); if n then table.insert(placeIds, n) end end
                        end
                        local key = kind .. "|" .. scope .. "|" .. change.Title
                        if not changeSeen[key] then
                            changeSeen[key] = true
                            table.insert(changes, { Type = kind, Scope = scope, Title = change.Title, Description = tostring(change.Description or ""), PlaceIds = placeIds })
                        end
                    end
                end
            end
            table.insert(releases, { Version = raw.Version, Date = tostring(raw.Date or ""), Summary = tostring(raw.Summary or ""), Changes = changes })
        end
    end
    table.sort(releases, function(a, b)
        local cmp = updateManager.compareVersions(a.Version, b.Version)
        return if cmp == 0 then a.Version > b.Version else (cmp or 0) > 0
    end)
    if #releases == 0 then return nil, nil, "empty_releases" end
    local latest = if typeof(data.Latest) == "string" and seen[data.Latest] then data.Latest else releases[1].Version
    return releases, latest, nil
end

function updateManager.getStructuredUpdates(): any
    local out = { Latest = _structuredLatest, Releases = {}, Error = _feedError, Loading = _activeUrl ~= nil }
    for _, rel in ipairs(_structuredReleases) do
        local copy = { Version = rel.Version, Date = rel.Date, Summary = rel.Summary, Changes = {} }
        for _, ch in ipairs(rel.Changes) do table.insert(copy.Changes, { Type = ch.Type, Scope = ch.Scope, Title = ch.Title, Description = ch.Description, PlaceIds = table.clone(ch.PlaceIds) }) end
        table.insert(out.Releases, copy)
    end
    return out
end

function updateManager.setStructuredUpdates(data: any)
    local releases, latest = sanitizeFeed(data)
    if not releases then return false end
    supersede()
    _structuredReleases, _structuredLatest = releases, latest
    _structuredCacheUntil = os.time() + updateManager.DEFAULT_CACHE_LIFETIME
    _structuredChanged:Fire(updateManager.getStructuredUpdates())
    return true
end

function updateManager.setStructuredUrl(url: string?, cacheLifetime: number?)
    supersede()
    _structuredCacheUntil = 0
    _structuredUrl = if typeof(url) == "string" and url ~= "" then url else updateManager.DEFAULT_STRUCTURED_URL
    updateManager.DEFAULT_CACHE_LIFETIME = math.max(0, tonumber(cacheLifetime) or updateManager.DEFAULT_CACHE_LIFETIME)
end

function updateManager.onStructuredChanged(fn: (any) -> ()): any return _structuredChanged:Connect(fn) end

local function loadStructuredCache(): boolean
    local http = security.getService("HttpService")
    local adapter = storage.resolve(nil)
    if not http or not adapter or not adapter:exists(updateManager.STRUCTURED_CACHE_PATH) then return false end
    local okRead, raw = adapter:read(updateManager.STRUCTURED_CACHE_PATH)
    if not okRead or typeof(raw) ~= "string" or #raw > networkGuardian.MAX_BYTES then return false end
    local okDecode, data = pcall(function() return (http :: any):JSONDecode(raw) end)
    if not okDecode then return false end
    local releases, latest = sanitizeFeed(data)
    if not releases then return false end
    _structuredReleases, _structuredLatest = releases, latest
    _structuredChanged:Fire(updateManager.getStructuredUpdates())
    return true
end

function updateManager.refreshStructured(opts: { force: boolean?, url: string?, timeoutSec: number? }?): boolean
    local o = opts or {}
    local url = o.url or _structuredUrl
    if not url or _activeUrl == url then return false end
    if not o.force and os.time() < _structuredCacheUntil then return false end
    supersede()
    _activeUrl = url
    local token = _structuredToken
    local function fail(reason)
        if token ~= _structuredToken then return end
        supersede()
        _feedError = reason
        _structuredChanged:Fire(updateManager.getStructuredUpdates())
    end
    _timeout = task.delay(o.timeoutSec or updateManager.DEFAULT_TIMEOUT_SEC, function()
        if token ~= _structuredToken then return end
        _timeout = nil
        fail("timeout")
    end)
    task.spawn(function()
        local okFetch, response = networkGuardian.fetch(url, defaultHttpFetch, 1, { requireRedirectVerification = false })
        if token ~= _structuredToken then return end
        if not okFetch then fail("fetch_failed"); return end
        local http = security.getService("HttpService")
        if not http then fail("decoder_unavailable"); return end
        local ok, data = pcall(function() return (http :: any):JSONDecode(response) end)
        if token ~= _structuredToken then return end
        if not ok or not updateManager.setStructuredUpdates(data) then fail("invalid_feed"); return end
        if token + 1 ~= _structuredToken then return end
        local adapter = storage.resolve(nil)
        if adapter then
            pcall(function()
                local payload = (http :: any):JSONEncode({ Latest = _structuredLatest, Releases = _structuredReleases })
                if token + 1 == _structuredToken and #payload <= networkGuardian.MAX_BYTES then
                    adapter:write(updateManager.STRUCTURED_CACHE_PATH, payload)
                end
            end)
        end
    end)
    return true
end

function updateManager.getReadState(): { [string]: boolean } return table.clone(_seenVersions) end
function updateManager.setReadState(state: any)
    _seenVersions = {}
    if typeof(state) == "table" then
        for version, value in pairs(state) do
            if typeof(version) == "string" and value == true then _seenVersions[version] = true end
        end
    end
end
function updateManager.isRead(version: string): boolean return _seenVersions[version] == true end
function updateManager.markRead(version: string): boolean
    if _seenVersions[version] then return false end
    _seenVersions[version] = true
    return true
end

function updateManager.getState(): UpdateState
    return deepClone(_state)
end

function updateManager.onChanged(fn: (state: UpdateState) -> ()): any
    return _stateChanged:Connect(fn)
end

function updateManager.checkUpdates(opts: { force: boolean?, timeoutSec: number?, url: string? }?): boolean
    if _inFlight then
        return false
    end
    local o = opts or {}
    local targetUrl = o.url or _customUrl or updateManager.DEFAULT_URL
    local timeoutSec = o.timeoutSec or updateManager.DEFAULT_TIMEOUT_SEC

    _inFlight = true
    _requestToken += 1
    local myToken = _requestToken

    _state.checking = true
    _state.status = "Checking for updates..."
    _state.error = nil
    emitChanged()

    local completed = false

    local function finishFailure(errReason: string)
        if completed or myToken ~= _requestToken then
            return
        end
        completed = true
        _inFlight = false
        _state.checking = false
        _state.error = errReason
        if _state.remoteVersion ~= nil and #_state.blocks > 0 then
            _state.fromCache = true
            _state.status = "Showing cached updates"
        else
            _state.fromCache = false
            _state.status = "Unable to connect"
        end
        emitChanged()
    end

    local timeoutHandle = task.delay(timeoutSec, function()
        finishFailure("timeout")
    end)

    task.spawn(function()
        local okFetch, bodyOrErr = networkGuardian.fetch(targetUrl, defaultHttpFetch, 1, {
            requireRedirectVerification = false,
        })
        if completed or myToken ~= _requestToken then
            return
        end
        pcall(function()
            if task and typeof((task :: any).cancel) == "function" then
                (task :: any).cancel(timeoutHandle)
            end
        end)

        if not okFetch then
            finishFailure(tostring(bodyOrErr or "fetch_failed"))
            return
        end

        local okParse, parsed, parseErr = updateManager.parsePayload(bodyOrErr)
        if not okParse or not parsed then
            finishFailure(tostring(parseErr or "invalid_payload"))
            return
        end

        completed = true
        _inFlight = false
        _state.checking = false
        _state.error = nil
        _state.fromCache = false
        _state.remoteVersion = parsed.version
        _state.title = parsed.title
        _state.releaseDate = parsed.releaseDate
        _state.rawMarkdown = parsed.rawMarkdown
        _state.blocks = parsed.blocks

        local nowUnix = os.time()
        local nowStr = formatTimestamp(nowUnix)
        _state.lastRefreshedUnix = nowUnix
        _state.lastRefreshedAt = nowStr

        local cmp = updateManager.compareVersions(parsed.version, _state.localVersion)
        if cmp == 1 then
            _state.status = "New update available"
        else
            _state.status = "Up to date"
        end

        saveCache(parsed, nowUnix, nowStr)
        emitChanged()
    end)

    return true
end

function updateManager.init(localVersion: string?)
    if localVersion and localVersion ~= "" then
        _state.localVersion = tostring(localVersion)
    end
    if _initialized then
        return
    end
    _initialized = true
    loadCache()
    loadStructuredCache()
    updateManager.checkUpdates({ force = false })
end

-- Reset internal state for deterministic unit tests
function updateManager._resetForTest(localVersion: string?)
    _inFlight = false
    _requestToken += 1
    _initialized = false
    supersede()
    _structuredCacheUntil = 0
    _structuredReleases = {}
    _structuredLatest = nil
    _seenVersions = {}
    _state = {
        status = "Checking for updates...",
        localVersion = localVersion or "19.0",
        remoteVersion = nil,
        title = nil,
        releaseDate = nil,
        rawMarkdown = nil,
        blocks = {},
        lastRefreshedAt = nil,
        lastRefreshedUnix = nil,
        fromCache = false,
        checking = false,
        error = nil,
    }
end

return updateManager
