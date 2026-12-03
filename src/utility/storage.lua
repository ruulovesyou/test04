--!strict
-- src/utility/storage.lua
-- Explicit capability-aware StorageAdapter (Injected -> Sandboxed Host Filesystem -> Session Memory)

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

function storage.sanitizePath(folder: string?, filename: string?): (string?, string?)
    local cleanName = storage.sanitizeKey(filename or "config")
    if not cleanName:match("%.json$") then
        cleanName = cleanName .. ".json"
    end
    if folder and folder ~= "" then
        local cleanFolder = storage.sanitizeKey(folder)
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

do
    pcall(function()
        local env = getfenv() :: any
        if typeof(env) == "table" then
            if typeof(env["readfile"]) == "function" then fsCaps.readfile = env["readfile"] end
            if typeof(env["writefile"]) == "function" then fsCaps.writefile = env["writefile"] end
            if typeof(env["isfile"]) == "function" then fsCaps.isfile = env["isfile"] end
            if typeof(env["delfile"]) == "function" then fsCaps.delfile = env["delfile"] end
            if typeof(env["isfolder"]) == "function" then fsCaps.isfolder = env["isfolder"] end
            if typeof(env["makefolder"]) == "function" then fsCaps.makefolder = env["makefolder"] end
        end
    end)
end

-- Shared in-memory session store preserves state across same-session window re-creation when disk I/O is absent.
local sessionStore: { [string]: string } = {}

function storage.createSessionAdapter(): StorageAdapter
    local adapter: any = { name = "session" }
    function adapter:isPersistent(): boolean
        return false
    end
    function adapter:sanitizeKey(k: string): string
        return storage.sanitizeKey(k)
    end
    function adapter:ensureFolder(_folder: string): (boolean, string?)
        return true, nil
    end
    function adapter:exists(path: string): boolean
        return sessionStore[path] ~= nil
    end
    function adapter:read(path: string): (boolean, string?, string?)
        local data = sessionStore[path]
        if data == nil then
            return false, nil, "not_found"
        end
        return true, data, nil
    end
    function adapter:write(path: string, content: string): (boolean, string?)
        if typeof(content) ~= "string" then
            return false, "invalid_payload"
        end
        sessionStore[path] = content
        return true, nil
    end
    function adapter:remove(path: string): (boolean, string?)
        sessionStore[path] = nil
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
        if fsCaps.isfolder then
            local okCheck, exists = pcall(fsCaps.isfolder, folder)
            if okCheck and exists then return true, nil end
        end
        if fsCaps.makefolder then
            local okMake, err = pcall(fsCaps.makefolder, folder)
            if not okMake then return false, tostring(err) end
        end
        return true, nil
    end
    function adapter:exists(path: string): boolean
        if fsCaps.isfile then
            local ok, res = pcall(fsCaps.isfile, path)
            return ok and res == true
        end
        local ok, raw = pcall(fsCaps.readfile :: any, path)
        return ok and typeof(raw) == "string"
    end
    function adapter:read(path: string): (boolean, string?, string?)
        if fsCaps.isfile then
            local okIs, exists = pcall(fsCaps.isfile, path)
            if not okIs or not exists then
                return false, nil, "not_found"
            end
        end
        local ok, raw = pcall(fsCaps.readfile :: any, path)
        if not ok or typeof(raw) ~= "string" then
            return false, nil, tostring(raw or "read_failed")
        end
        return true, raw, nil
    end
    function adapter:write(path: string, content: string): (boolean, string?)
        local folder = path:match("^([^/]+)/[^/]+$")
        if folder then
            self:ensureFolder(folder)
        end
        local ok, err = pcall(fsCaps.writefile :: any, path, content)
        if not ok then
            return false, tostring(err or "write_failed")
        end
        return true, nil
    end
    function adapter:remove(path: string): (boolean, string?)
        if fsCaps.delfile then
            local ok, err = pcall(fsCaps.delfile, path)
            if not ok then
                return false, tostring(err)
            end
            return true, nil
        end
        return self:write(path, "")
    end
    return adapter :: StorageAdapter
end

function storage.wrapCustomAdapter(custom: any): StorageAdapter?
    if typeof(custom) ~= "table" or typeof(custom.read) ~= "function" or typeof(custom.write) ~= "function" then
        return nil
    end
    local adapter: any = { name = tostring(custom.name or "custom") }
    function adapter:isPersistent(): boolean
        if typeof(custom.isPersistent) == "function" then
            local ok, res = pcall(custom.isPersistent, custom)
            return ok and res == true
        end
        return true
    end
    function adapter:sanitizeKey(k: string): string
        if typeof(custom.sanitizeKey) == "function" then
            local ok, res = pcall(custom.sanitizeKey, custom, k)
            if ok and typeof(res) == "string" then return res end
        end
        return storage.sanitizeKey(k)
    end
    function adapter:ensureFolder(folder: string): (boolean, string?)
        if typeof(custom.ensureFolder) == "function" then
            local ok, res, err = pcall(custom.ensureFolder, custom, folder)
            if not ok then return false, tostring(res) end
            return res ~= false, err
        end
        return true, nil
    end
    function adapter:exists(path: string): boolean
        if typeof(custom.exists) == "function" then
            local ok, res = pcall(custom.exists, custom, path)
            return ok and res == true
        end
        local ok, raw = self:read(path)
        return ok and typeof(raw) == "string"
    end
    function adapter:read(path: string): (boolean, string?, string?)
        local ok, a, b, c = pcall(custom.read, custom, path)
        if not ok then return false, nil, tostring(a) end
        if typeof(a) == "boolean" then
            return a, b, c
        elseif typeof(a) == "string" then
            return true, a, nil
        end
        return false, nil, "not_found"
    end
    function adapter:write(path: string, content: string): (boolean, string?)
        local ok, a, b = pcall(custom.write, custom, path, content)
        if not ok then return false, tostring(a) end
        if typeof(a) == "boolean" then
            return a, b
        end
        return true, nil
    end
    function adapter:remove(path: string): (boolean, string?)
        if typeof(custom.remove) == "function" then
            local ok, a, b = pcall(custom.remove, custom, path)
            if not ok then return false, tostring(a) end
            if typeof(a) == "boolean" then return a, b end
            return true, nil
        end
        return true, nil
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
