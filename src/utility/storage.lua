--!strict
-- src/utility/storage.lua
-- Explicit capability-aware StorageAdapter (Injected -> Sandboxed Host Filesystem -> Session Memory)

local storageGuardian = if script and script.Parent then require(script.Parent.storageGuardian) else require("./storageGuardian")

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")
local storage = {}

export type StorageAdapter = {
    name: string,
    isPersistent: (self: StorageAdapter) -> boolean,
    sanitizeKey: (self: StorageAdapter, key: string) -> string,
    read: (self: StorageAdapter, path: string) -> (boolean, string?, string?),
    write: (self: StorageAdapter, path: string, content: string) -> (boolean, string?),
    exists: (self: StorageAdapter, path: string) -> boolean,
    remove: (self: StorageAdapter, path: string) -> (boolean, string?),
    ensureFolder: (self: StorageAdapter, folder: string) -> (boolean, string?),
}

function storage.sanitizeKey(rawKey: any): string
    local str = tostring(rawKey or "")
    -- Strip directory traversal and unsafe path characters
    str = str:gsub("%.%.", "_")
    str = str:gsub("[/\\]+", "_")
    str = str:gsub("[^%w_%-%.]", "_")
    str = str:gsub("^[_%.]+", ""):gsub("[_%.]+$", "")
    if #str > 64 then
        str = str:sub(1, 64)
    end
    if str == "" then
        return "default"
    end
    return str
end

-- Preserve existing safe names. Distinguish lossy transformations and long
-- prefixes with two independent, exact-in-double rolling checksums.
function storage.fileKey(raw: string): string
    local key = storage.sanitizeKey(raw)
    if key == raw and not key:lower():match("%.bak$") then return key end
    local a, b = 0, 0
    for i = 1, #raw do
        local byte = string.byte(raw, i)
        a = (a * 257 + byte) % 4294967291
        b = (b * 65599 + byte) % 4294967279
    end
    return key:sub(1, 46) .. string.format("~%08x%08x", a, b)
end

function storage.sanitizePath(folder: string?, filename: string?): (string?, string?)
    local cleanName = storage.fileKey((filename or "config"):gsub("%.json$", ""))
    if not cleanName:match("%.json$") then
        cleanName = cleanName .. ".json"
    end
    if folder and folder ~= "" then
        local cleanFolder = storage.fileKey(folder)
        return cleanFolder .. "/" .. cleanName, cleanFolder
    end
    return cleanName, nil
end

-- Resolve optional host filesystem functions once outside hot paths
local fsCaps: {
    readfile: ((string) -> string)?,
    writefile: ((string, string) -> ())?,
    isfile: ((string) -> boolean)?,
    delfile: ((string) -> ())?,
    isfolder: ((string) -> boolean)?,
    makefolder: ((string) -> ())?,
} = {}

function storage.refreshCapabilities()
    local function probe(name: string): any
        local fn = runtime.getHostCapability(name)
        return if typeof(fn) == "function" then fn else nil
    end
    fsCaps.readfile = probe("readfile")
    fsCaps.writefile = probe("writefile")
    fsCaps.isfile = probe("isfile")
    fsCaps.delfile = probe("delfile")
    fsCaps.isfolder = probe("isfolder")
    fsCaps.makefolder = probe("makefolder")
end
storage.refreshCapabilities()

-- Shared in-memory session store preserves state across same-session window re-creation when disk I/O is absent.
local sessionStore: { [string]: string } = {}
local sessionBytes, sessionFiles = 0, 0
local MAX_BYTES, MAX_FILES = 4 * 1024 * 1024, 256

function storage.createSessionAdapter(): StorageAdapter
    local adapter: any = { name = "session" }
    function adapter:isPersistent(): boolean
        return false
    end
    function adapter:sanitizeKey(k: string): string
        return storage.sanitizeKey(k)
    end
    function adapter:ensureFolder(folder: string): (boolean, string?)
        if not folder or folder == "" then return true, nil end
        local okPath, pErr = storageGuardian.validateRelativePath(folder)
        if not okPath then return false, pErr end
        return true, nil
    end
    function adapter:exists(path: string): boolean
        local okPath = storageGuardian.validateRelativePath(path)
        if not okPath then return false end
        return sessionStore[path] ~= nil
    end
    function adapter:read(path: string): (boolean, string?, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then
            return false, nil, pErr
        end
        local data = sessionStore[path]
        if data == nil then
            return false, nil, "not_found"
        end
        return true, data, nil
    end
    function adapter:write(path: string, content: string): (boolean, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then
            return false, pErr
        end
        local okSize, sErr = storageGuardian.validatePayloadSize(content)
        if not okSize then
            return false, sErr
        end
        local previous = sessionStore[path]
        local bytes = sessionBytes - (if previous then #previous else 0) + #content
        if bytes > MAX_BYTES or (not previous and sessionFiles >= MAX_FILES) or #path > 1024 then
            return false, "session_capacity"
        end
        if not previous then sessionFiles += 1 end
        sessionBytes = bytes
        sessionStore[path] = content
        return true, nil
    end
    function adapter:remove(path: string): (boolean, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then
            return false, pErr
        end
        if sessionStore[path] then
            sessionBytes -= #sessionStore[path]
            sessionFiles -= 1
            sessionStore[path] = nil
        end
        return true, nil
    end
    return adapter :: StorageAdapter
end

function storage.createHostAdapter(): StorageAdapter?
    if not fsCaps.readfile or not fsCaps.writefile then
        return nil
    end
    local adapter: any = { name = "filesystem" }
    function adapter:isPersistent(): boolean
        return true
    end
    function adapter:sanitizeKey(k: string): string
        return storage.sanitizeKey(k)
    end
    function adapter:ensureFolder(folder: string): (boolean, string?)
        if not folder or folder == "" then return true, nil end
        local okPath, pErr = storageGuardian.validateRelativePath(folder)
        if not okPath then return false, pErr end
        if fsCaps.isfolder then
            local okCheck, exists = pcall(fsCaps.isfolder, folder)
            if okCheck and exists then return true, nil end
        end
        if fsCaps.makefolder then
            local okMake, err = pcall(fsCaps.makefolder, folder)
            if not okMake or err == false then return false, "folder_creation_failed" end
            if fsCaps.isfolder then
                local checked, exists = pcall(fsCaps.isfolder, folder)
                if not checked or not exists then return false, "folder_creation_failed" end
            end
            return true, nil
        end
        return false, "folder_unsupported"
    end
    function adapter:exists(path: string): boolean
        local okPath = storageGuardian.validateRelativePath(path)
        if not okPath then return false end
        if fsCaps.isfile then
            local ok, res = pcall(fsCaps.isfile, path)
            return ok and res == true
        end
        local ok, raw = pcall(fsCaps.readfile :: any, path)
        return ok and typeof(raw) == "string"
    end
    function adapter:read(path: string): (boolean, string?, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then
            return false, nil, pErr
        end
        if fsCaps.isfile then
            local okIs, exists = pcall(fsCaps.isfile, path)
            if not okIs then return false, nil, "read_failed" end
            if not exists then
                return false, nil, "not_found"
            end
        end
        local ok, raw = pcall(fsCaps.readfile :: any, path)
        if not ok or typeof(raw) ~= "string" then
            return false, nil, tostring(raw or "read_failed")
        end
        local okSize, sErr = storageGuardian.validatePayloadSize(raw)
        if not okSize then
            return false, nil, sErr
        end
        return true, raw, nil
    end
    function adapter:write(path: string, content: string): (boolean, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then
            return false, pErr
        end
        local okSize, sErr = storageGuardian.validatePayloadSize(content)
        if not okSize then
            return false, sErr
        end
        local folder = path:match("^([^/]+)/[^/]+$")
        if folder then
            local ready, err = self:ensureFolder(folder)
            if not ready then return false, err end
        end
        local ok, err = pcall(fsCaps.writefile :: any, path, content)
        if not ok or err == false then
            return false, tostring(err or "write_failed")
        end
        return true, nil
    end
    function adapter:remove(path: string): (boolean, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then
            return false, pErr
        end
        if fsCaps.delfile then
            local ok, err = pcall(fsCaps.delfile, path)
            if not ok then
                return false, tostring(err)
            end
            return true, nil
        end
        return false, "remove_unsupported"
    end
    return adapter :: StorageAdapter
end

local function invokeCustom(fn: (...any) -> ...any, custom: any, plainArgCount: number, ...: any): (boolean, ...any)
    if custom._useSelf == false then return pcall(fn, ...) end
    if custom._useSelf == true or getmetatable(custom) ~= nil then
        return pcall(fn, custom, ...)
    end
    if typeof(debug) == "table" and typeof((debug :: any).info) == "function" then
        local okInfo, numParams, isVararg = pcall((debug :: any).info, fn, "a")
        if okInfo and typeof(numParams) == "number" and not isVararg then
            if numParams > plainArgCount then
                return pcall(fn, custom, ...)
            end
            return pcall(fn, ...)
        end
    end
    return pcall(fn, custom, ...)
end

function storage.wrapCustomAdapter(custom: any): StorageAdapter?
    if typeof(custom) ~= "table" or typeof(custom.read) ~= "function" or typeof(custom.write) ~= "function" then
        return nil
    end
    local adapter: any = { name = tostring(custom.name or "custom") }
    function adapter:isPersistent(): boolean
        if typeof(custom.isPersistent) == "function" then
            local ok, res = invokeCustom(custom.isPersistent, custom, 0)
            return ok and res == true
        end
        return true
    end
    function adapter:sanitizeKey(k: string): string
        if typeof(custom.sanitizeKey) == "function" then
            local ok, res = invokeCustom(custom.sanitizeKey, custom, 1, k)
            if ok and typeof(res) == "string" then return res end
        end
        return storage.sanitizeKey(k)
    end
    function adapter:ensureFolder(folder: string): (boolean, string?)
        if not folder or folder == "" then return true, nil end
        local okPath, pErr = storageGuardian.validateRelativePath(folder)
        if not okPath then return false, pErr end
        if typeof(custom.ensureFolder) == "function" then
            local ok, res, err = invokeCustom(custom.ensureFolder, custom, 1, folder)
            if not ok then return false, tostring(res) end
            return res ~= false, err
        end
        return true, nil
    end
    function adapter:exists(path: string): boolean
        local okPath = storageGuardian.validateRelativePath(path)
        if not okPath then return false end
        if typeof(custom.exists) == "function" then
            local ok, res = invokeCustom(custom.exists, custom, 1, path)
            return ok and res == true
        end
        local ok, raw = self:read(path)
        return ok and typeof(raw) == "string"
    end
    function adapter:read(path: string): (boolean, string?, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then return false, nil, pErr end
        local ok, a, b, c = invokeCustom(custom.read, custom, 1, path)
        if not ok then return false, nil, tostring(a) end
        local okRead, content, readErr = false, nil, "not_found"
        if typeof(a) == "boolean" then
            okRead, content, readErr = a, b, c
        elseif typeof(a) == "string" then
            okRead, content, readErr = true, a, nil
        end
        if okRead then
            local okSize, sErr = storageGuardian.validatePayloadSize(content)
            if not okSize then return false, nil, sErr end
        end
        return okRead, content, readErr
    end
    function adapter:write(path: string, content: string): (boolean, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then return false, pErr end
        local okSize, sErr = storageGuardian.validatePayloadSize(content)
        if not okSize then return false, sErr end
        local ok, a, b = invokeCustom(custom.write, custom, 2, path, content)
        if not ok then return false, tostring(a) end
        if typeof(a) == "boolean" then
            return a, b
        end
        return true, nil
    end
    function adapter:remove(path: string): (boolean, string?)
        local okPath, pErr = storageGuardian.validateRelativePath(path)
        if not okPath then return false, pErr end
        if typeof(custom.remove) == "function" then
            local ok, a, b = invokeCustom(custom.remove, custom, 1, path)
            if not ok then return false, tostring(a) end
            if typeof(a) == "boolean" then return a, b end
            return true, nil
        end
        return false, "remove_unsupported"
    end
    return adapter :: StorageAdapter
end

function storage.resolve(customAdapter: any?): StorageAdapter
    local wrapped = if customAdapter then storage.wrapCustomAdapter(customAdapter) else nil
    if wrapped then
        return wrapped
    end
    local host = storage.createHostAdapter()
    if host then
        return host
    end
    return storage.createSessionAdapter()
end

return storage
