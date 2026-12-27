--!strict
-- src/utility/configManager.lua
-- SubUI V19 Persistent Configuration & Automatic Workspace Saving coordinator

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")
local storage = if script and script.Parent then require(script.Parent.storage) else require("./storage")
local storageGuardian = if script and script.Parent then require(script.Parent.storageGuardian) else require("./storageGuardian")
local themes = if script and script.Parent and script.Parent.Parent then require(script.Parent.Parent.themes) else require("../themes")

local configManager = {}
configManager.__index = configManager

local SCHEMA_VERSION = 2
local MAX_CONFIG_NAME_LEN = 48

local function encodeJson(tbl: any): (boolean, string?)
    local okSchema, schemaErr = storageGuardian.validateConfigSchema(tbl)
    if not okSchema then
        return false, schemaErr or "invalid_config_schema"
    end
    local http = runtime.HttpService
    if http and typeof((http :: any).JSONEncode) == "function" then
        local ok, res = pcall(function()
            return http:JSONEncode(tbl)
        end)
        if ok and typeof(res) == "string" then
            return true, res
        end
    end
    return false, "json_unavailable"
end

local function decodeJson(raw: string): (boolean, any)
    if typeof(raw) ~= "string" or raw == "" then
        return false, nil
    end
    local http = runtime.HttpService
    if http and typeof((http :: any).JSONDecode) == "function" then
        local ok, res = pcall(function()
            return http:JSONDecode(raw)
        end)
        if ok and typeof(res) == "table" then
            local okSchema = storageGuardian.validateConfigSchema(res)
            if okSchema then
                return true, res
            end
        end
    end
    return false, nil
end

local function serializeValue(v: any): any
    if typeof(v) == "Color3" then
        local r = math.clamp(math.round(v.R * 255), 0, 255)
        local g = math.clamp(math.round(v.G * 255), 0, 255)
        local b = math.clamp(math.round(v.B * 255), 0, 255)
        return {
            __type = "Color3",
            r = r,
            g = g,
            b = b,
            hex = string.format("#%02x%02x%02x", r, g, b),
        }
    elseif typeof(v) == "EnumItem" then
        return tostring(v)
    elseif typeof(v) == "table" then
        local out = {}
        for k, item in pairs(v) do
            out[k] = serializeValue(item)
        end
        return out
    end
    return v
end

local function deserializeValue(v: any): any
    if typeof(v) == "table" then
        if v.__type == "Color3" then
            if typeof(v.r) == "number" and typeof(v.g) == "number" and typeof(v.b) == "number" then
                local r = math.clamp(math.round(v.r), 0, 255)
                local g = math.clamp(math.round(v.g), 0, 255)
                local b = math.clamp(math.round(v.b), 0, 255)
                if typeof(Color3) == "table" and (Color3 :: any).fromRGB then
                    return (Color3 :: any).fromRGB(r, g, b)
                end
                return { R = r / 255, G = g / 255, B = b / 255 }
            elseif typeof(v.hex) == "string" then
                local clean = v.hex:gsub("#", "")
                if #clean == 6 and clean:match("^%x%x%x%x%x%x$") then
                    local r = tonumber(clean:sub(1, 2), 16) or 255
                    local g = tonumber(clean:sub(3, 4), 16) or 255
                    local b = tonumber(clean:sub(5, 6), 16) or 255
                    if typeof(Color3) == "table" and (Color3 :: any).fromRGB then
                        return (Color3 :: any).fromRGB(r, g, b)
                    end
                    return { R = r / 255, G = g / 255, B = b / 255 }
                end
            end
        elseif typeof(v.R) == "number" and typeof(v.G) == "number" and typeof(v.B) == "number" then
            if typeof(Color3) == "table" and (Color3 :: any).new then
                return (Color3 :: any).new(math.clamp(v.R, 0, 1), math.clamp(v.G, 0, 1), math.clamp(v.B, 0, 1))
            end
            return { R = math.clamp(v.R, 0, 1), G = math.clamp(v.G, 0, 1), B = math.clamp(v.B, 0, 1) }
        end
        local out = {}
        for k, item in pairs(v) do
            out[k] = deserializeValue(item)
        end
        return out
    end
    return v
end

local function cloneTable(t: any): any
    if typeof(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = cloneTable(v)
    end
    return copy
end

local function validateTheme(value: any)
    if typeof(value) ~= "table" or typeof(value.tokens) ~= "table" then return nil end
    local base = if typeof(value.base) == "string" then themes.get(value.base) else themes.get("Original")
    local tokens = {}
    for key, hex in pairs(value.tokens) do
        if base[key] and key ~= "name" and key ~= "isLight" and typeof(hex) == "string" and hex:match("^#%x%x%x%x%x%x$") then
            tokens[key] = hex
        end
    end
    if not next(tokens) then return nil end
    return {base = base.name, tokens = tokens}
end

function configManager:SetCustomTheme(value: any): boolean
    local saved = validateTheme(value)
    if not saved then return false end
    self._window._savedTheme = saved
    self:MarkDirty()
    return true
end

local function validateWorkspace(raw: any): { [string]: any }
    if typeof(raw) ~= "table" then
        return {}
    end
    local ws: { [string]: any } = {}
    if typeof(raw.theme) == "string" and raw.theme ~= "" then
        -- Accept valid theme names
        if themes.get(raw.theme).name == raw.theme or raw.theme == "Original" then
            ws.theme = raw.theme
        end
    end
    if typeof(raw.autoScale) == "boolean" then
        ws.autoScale = raw.autoScale
    end
    if typeof(raw.scale) == "number" and raw.scale == raw.scale then
        ws.scale = math.clamp(raw.scale, runtime.MIN_SCALE, runtime.MAX_SCALE)
    end
    if raw.density == "Standard" or raw.density == "Compact" then
        ws.density = raw.density
    end
    if typeof(raw.animations) == "boolean" then
        ws.animations = raw.animations
    end
    if typeof(raw.unclamped) == "boolean" then
        ws.unclamped = raw.unclamped
    end
    if typeof(raw.touch) == "boolean" then
        ws.touch = raw.touch
    end
    if typeof(raw.touchExplicit) == "boolean" then
        ws.touchExplicit = raw.touchExplicit
    end
    if typeof(raw.collapsed) == "boolean" then
        ws.collapsed = raw.collapsed
    end
    local function isFiniteNum(v: any): boolean
        return typeof(v) == "number" and v == v and math.abs(v) < math.huge
    end
    if typeof(raw.restorePosition) == "table" then
        local rp = raw.restorePosition
        if rp.centered == true then
            ws.restorePosition = { centered = true }
        elseif isFiniteNum(rp.rx) and isFiniteNum(rp.ry) then
            local entry: { [string]: any } = {
                rx = math.clamp(rp.rx, 0, 1),
                ry = math.clamp(rp.ry, 0, 1),
            }
            if isFiniteNum(rp.x) and isFiniteNum(rp.y) then
                entry.x = math.round(rp.x)
                entry.y = math.round(rp.y)
            end
            if isFiniteNum(rp.vw) and isFiniteNum(rp.vh) and rp.vw > 0 and rp.vh > 0 then
                entry.vw = math.round(rp.vw)
                entry.vh = math.round(rp.vh)
            end
            ws.restorePosition = entry
        elseif isFiniteNum(rp[1]) and isFiniteNum(rp[2]) then
            ws.restorePosition = { math.round(rp[1]), math.round(rp[2]) }
        end
    end
    if typeof(raw.position) == "table" and isFiniteNum(raw.position[1]) and isFiniteNum(raw.position[2]) then
        ws.position = { math.round(raw.position[1]), math.round(raw.position[2]) }
    end
    if typeof(raw.size) == "table" and isFiniteNum(raw.size[1]) and isFiniteNum(raw.size[2]) then
        ws.size = { math.max(380, math.round(raw.size[1])), math.max(280, math.round(raw.size[2])) }
    end
    if typeof(raw.selectedTab) == "string" and raw.selectedTab ~= "" then
        ws.selectedTab = raw.selectedTab
    end
    if typeof(raw.categories) == "table" then
        local cats: { [string]: boolean } = {}
        for k, v in pairs(raw.categories) do
            if typeof(k) == "string" and typeof(v) == "boolean" then
                cats[k] = v
            end
        end
        ws.categories = cats
    end
    if typeof(raw.favorites) == "table" then
        local favs: { string } = {}
        for _, flag in ipairs(raw.favorites) do
            if typeof(flag) == "string" and flag ~= "" and not table.find(favs, flag) then
                table.insert(favs, flag)
            end
        end
        ws.favorites = favs
    end
    if typeof(raw.updatesRead) == "table" then
        local read: { [string]: boolean } = {}
        for version, value in pairs(raw.updatesRead) do
            if typeof(version) == "string" and value == true then read[version] = true end
        end
        ws.updatesRead = read
    end
    ws.customTheme = validateTheme(raw.customTheme)
    if typeof(raw.docks) == "table" then
        local docks: { [string]: { edge: string, size: number } } = {}
        for id, pref in pairs(raw.docks) do
            if typeof(id) == "string" and typeof(pref) == "table"
                and (pref.edge == "Left" or pref.edge == "Right" or pref.edge == "Top" or pref.edge == "Bottom" or pref.edge == "Float")
                and typeof(pref.size) == "number" and pref.size == pref.size then
                docks[id] = { edge = pref.edge, size = math.clamp(math.round(pref.size), 160, 640) }
            end
        end
        ws.docks = docks
    end
    return ws
end

local function chooseProfile(doc: any): string?
    local profiles = doc.profiles
    if doc.activeProfile and profiles[doc.activeProfile] then return doc.activeProfile end
    if profiles.Default then return "Default" end
    local first
    for name in pairs(profiles) do
        if not first or name < first then first = name end
    end
    return first
end

local function migrateDocument(rawDoc: any, workspaceId: string): { [string]: any }?
    if typeof(rawDoc) ~= "table" then
        return nil
    end

    -- Schema v2
    if rawDoc.schemaVersion == SCHEMA_VERSION then
        if typeof(rawDoc.profiles) ~= "table" then
            return nil
        end
        local profiles: { [string]: any } = {}
        for name, entry in pairs(rawDoc.profiles) do
            if typeof(name) == "string" and name ~= "" and typeof(entry) == "table" then
                if entry.controls ~= nil and typeof(entry.controls) ~= "table" then return nil end
                local rawControls = if typeof(entry.controls) == "table" then entry.controls else {}
                local controls = {}
                for flag, val in pairs(rawControls) do
                    if typeof(flag) == "string" and flag ~= "" then
                        controls[flag] = deserializeValue(val)
                    end
                end
                profiles[name] = {
                    updatedAt = tonumber(entry.updatedAt) or 0,
                    controls = controls,
                    workspace = validateWorkspace(entry.workspace),
                }
            end
        end
        local active = if typeof(rawDoc.activeProfile) == "string" and rawDoc.activeProfile ~= ""
            then rawDoc.activeProfile
            else nil
        local rawAutoload = if typeof(rawDoc.autoload) == "table" then rawDoc.autoload else nil
        local autoloadCfg = if rawAutoload and typeof(rawAutoload.config) == "string" and rawAutoload.config ~= ""
            then rawAutoload.config
            else nil
        local autoloadEnabled = if rawAutoload then (rawAutoload.enabled == true and autoloadCfg ~= nil and profiles[autoloadCfg] ~= nil) else false
        return {
            schemaVersion = SCHEMA_VERSION,
            workspaceId = tostring(rawDoc.workspaceId or workspaceId),
            storageKey = rawDoc.storageKey,
            activeProfile = active,
            autoload = {
                enabled = autoloadEnabled,
                config = autoloadCfg,
            },
            workspace = validateWorkspace(rawDoc.workspace),
            profiles = profiles,
        }
    end

    -- Schema v1 (profiles without explicit workspace block or older shape)
    if rawDoc.schemaVersion == 1 then
        if typeof(rawDoc.profiles) ~= "table" then
            return nil
        end
        local migrated = table.clone(rawDoc)
        migrated.schemaVersion = SCHEMA_VERSION
        return migrateDocument(migrated, workspaceId)
    end

    -- Reject unknown/future schema versions and JSON arrays instead of treating them as legacy v0
    if rawDoc.schemaVersion ~= nil or rawDoc[1] ~= nil then
        return nil
    end

    -- Legacy v0 flat snapshot ({ [flag] = value })
    local controls = {}
    for k, v in pairs(rawDoc) do
        if typeof(k) == "string" and k ~= "" then
            controls[k] = deserializeValue(v)
        end
    end
    return {
        schemaVersion = SCHEMA_VERSION,
        workspaceId = workspaceId,
        activeProfile = "Default",
        profiles = {
            Default = {
                updatedAt = os.time(),
                controls = controls,
                workspace = {},
            },
        },
    }
end

function configManager.new(window: any, props: { [string]: any }?)
    props = props or {}
    local cfgSpec = if typeof(props.ConfigurationSaving) == "table"
        then props.ConfigurationSaving
        elseif typeof(props.configurationSaving) == "table" then props.configurationSaving
        else {}

    local enabled = true
    if props.Persist == false or props.persist == false or cfgSpec.Enabled == false or cfgSpec.enabled == false then
        enabled = false
    end

    local winTitle = tostring(props.Title or props.title or props.Name or props.name or "SubUI")
    local placeId = 0
    pcall(function()
        if game and (game :: any).PlaceId then
            placeId = tonumber((game :: any).PlaceId) or 0
        end
    end)

    local rawFolder = tostring(cfgSpec.FolderName or cfgSpec.folderName or props.ConfigFolder or "SubUI")
    local folderName = storage.fileKey(rawFolder)
    local rawId = cfgSpec.FileName or cfgSpec.fileName or props.ConfigName or props.AppId or (winTitle .. "_" .. tostring(placeId))
    local workspaceId = storage.fileKey(tostring(rawId))
    local legacyBase = storage.sanitizeKey(rawFolder) .. "/" .. storage.sanitizeKey(rawId)
    local primaryPath = folderName .. "/" .. workspaceId .. ".json"
    local backupPath = folderName .. "/" .. workspaceId .. ".bak.json"
    local debounceSec = math.max(0.05, tonumber(cfgSpec.Debounce or cfgSpec.debounce) or 0.40)

    local fw = window._framework
    local adapter = storage.resolve(props.Storage or props.storage or (if fw then fw._storageAdapter else nil))

    local self = setmetatable({
        _window = window,
        _adapter = adapter,
        _enabled = enabled,
        _folderName = folderName,
        _rawFolder = rawFolder,
        _legacyBase = if legacyBase ~= folderName .. "/" .. workspaceId then legacyBase else nil,
        _workspaceId = workspaceId,
        _primaryPath = primaryPath,
        _backupPath = backupPath,
        _debounceSec = debounceSec,
        _debounceHandle = nil :: any,
        _initializing = true,
        _dirty = false,
        _writeSeq = 0,
        _revision = 0,
        _isWriting = false,
        _queuedSave = false,
        _lastSavedJson = nil :: string?,
        _lastError = nil :: string?,
        _onSaved = {} :: { () -> () },
        _doc = {
            schemaVersion = SCHEMA_VERSION,
            workspaceId = workspaceId,
            activeProfile = nil :: string?,
            autoload = {
                enabled = false,
                config = nil :: string?,
            },
            workspace = {} :: { [string]: any },
            profiles = {} :: { [string]: any },
        },
    }, configManager)

    return self
end

function configManager:IsEnabled(): boolean
    return self._enabled
end

function configManager:IsPersistent(): boolean
    return self._adapter:isPersistent()
end

function configManager:GetLastError(): string?
    return self._lastError
end

function configManager:OnSaved(fn: () -> ()): () -> ()
    table.insert(self._onSaved, fn)
    return function()
        local idx = table.find(self._onSaved, fn)
        if idx then
            table.remove(self._onSaved, idx)
        end
    end
end

function configManager:GetActiveProfile(): string
    return self._doc.activeProfile or "Default"
end

function configManager:ValidateConfigName(name: any): (boolean, string)
    if typeof(name) ~= "string" then
        return false, "Invalid configuration name"
    end
    local trimmed = name:match("^%s*(.-)%s*$") or ""
    if trimmed == "" then
        return false, "Configuration name cannot be empty"
    end
    if #trimmed > MAX_CONFIG_NAME_LEN then
        return false, "Name must be 48 characters or fewer"
    end
    if trimmed == "." or trimmed == ".." or trimmed:find("[\\/:*?\"<>|%c]") then
        return false, "Name contains invalid filename characters"
    end
    return true, trimmed
end

function configManager:ListConfigs(): { string }
    local list: { string } = {}
    if typeof(self._doc.profiles) == "table" then
        for name in pairs(self._doc.profiles) do
            if typeof(name) == "string" and name ~= "" then
                table.insert(list, name)
            end
        end
    end
    table.sort(list, function(a, b)
        local la = string.lower(a)
        local lb = string.lower(b)
        if la == lb then
            return a < b
        end
        return la < lb
    end)
    return list
end

function configManager:ListProfiles(): { string }
    return self:ListConfigs()
end

function configManager:HasConfig(name: string): boolean
    return typeof(name) == "string" and self._doc.profiles[name] ~= nil
end

function configManager:HasSavedProfile(name: string?): boolean
    local target = name or self:GetActiveProfile()
    return self._doc.profiles[target] ~= nil
end

function configManager:GetAutoload(): { enabled: boolean, config: string? }
    local al = self._doc.autoload
    if typeof(al) ~= "table" then
        return { enabled = false, config = nil }
    end
    local cfg = if typeof(al.config) == "string" and al.config ~= "" then al.config else nil
    local enabled = (al.enabled == true) and (cfg ~= nil) and self:HasConfig(cfg :: string)
    return {
        enabled = enabled,
        config = cfg,
    }
end

function configManager:SetDockPreference(id: string, edge: string, size: number?): boolean
    if typeof(id) ~= "string" or id == "" then return false end
    if edge ~= "Left" and edge ~= "Right" and edge ~= "Top" and edge ~= "Bottom" and edge ~= "Float" then
        return false
    end
    local win = self._window
    win._docks = win._docks or {}
    win._docks[id] = {
        edge = edge,
        size = math.clamp(math.round(tonumber(size) or 280), 160, 640),
    }
    self:MarkDirty()
    return true
end

function configManager:GetDockPreference(id: string): { edge: string, size: number }?
    local pref = self._window._docks and self._window._docks[id]
    if typeof(pref) ~= "table" then return nil end
    return { edge = pref.edge, size = pref.size }
end

function configManager:_readDocumentFromPath(path: string): (boolean, { [string]: any }?)
    local ok, raw = self._adapter:read(path)
    if not ok or typeof(raw) ~= "string" or raw == "" then
        return false, nil
    end
    local decOk, parsed = decodeJson(raw)
    if not decOk then
        return false, nil
    end
    local migrated = migrateDocument(parsed, self._workspaceId)
    if not migrated then
        return false, nil
    end
    return true, migrated
end

local function encodeDedupJson(doc: { [string]: any }): (boolean, string?)
    local canonicalProfiles = {}
    if typeof(doc.profiles) == "table" then
        for name, entry in pairs(doc.profiles) do
            if typeof(entry) == "table" then
                canonicalProfiles[name] = {
                    controls = serializeValue(entry.controls),
                    workspace = entry.workspace,
                }
            end
        end
    end
    return encodeJson({
        schemaVersion = doc.schemaVersion, -- timestamps intentionally omitted
        workspaceId = doc.workspaceId,
        activeProfile = doc.activeProfile,
        autoload = doc.autoload,
        workspace = doc.workspace,
        profiles = canonicalProfiles,
    })
end

function configManager:LoadInitial(): { [string]: any }?
    if not self._enabled then
        return nil
    end
    local ok, doc = self:_readDocumentFromPath(self._primaryPath)
    if not ok then
        local bakOk, bakDoc = self:_readDocumentFromPath(self._backupPath)
        if bakOk and bakDoc then
            doc = bakDoc
            self._lastError = "recovered_from_backup"
        elseif self._adapter:exists(self._primaryPath) then
            self._lastError = "corrupted_config"
            return nil
        elseif self._legacyBase then
            local found, legacy = self:_readDocumentFromPath(self._legacyBase .. ".json")
            if not found then found, legacy = self:_readDocumentFromPath(self._legacyBase .. ".bak.json") end
            if not found or not legacy or legacy.storageKey ~= nil then return nil end
            doc = legacy
            doc.workspaceId = self._workspaceId
            self._lastError = "legacy_path_loaded"
        else
            return nil
        end
    end

    self._doc = doc :: any
    local al = self:GetAutoload()
    if al.enabled and al.config and self._doc.profiles[al.config] then
        local dedupOk, dedupEncoded = encodeDedupJson(self._doc)
        if dedupOk and dedupEncoded then
            self._lastSavedJson = dedupEncoded
        end
        if typeof(self._doc.workspace) == "table" and next(self._doc.workspace) ~= nil then
            return { workspace = self._doc.workspace }
        end
        return nil
    end

    local active = chooseProfile(self._doc)
    local profileData = if active then self._doc.profiles[active] else nil
    if active then
        self._doc.activeProfile = active
    elseif typeof(self._doc.workspace) == "table" and next(self._doc.workspace) ~= nil then
        profileData = { workspace = self._doc.workspace }
    end
    if not profileData then
        return nil
    end
    local dedupOk, dedupEncoded = encodeDedupJson(self._doc)
    if dedupOk and dedupEncoded then
        self._lastSavedJson = dedupEncoded
    end
    return profileData
end

function configManager:ApplyAutoloadIfEnabled(): boolean
    if self._autoloadApplied then
        return false
    end
    local al = self:GetAutoload()
    if not al.enabled or not al.config then
        return false
    end
    if not self:HasConfig(al.config) then
        if self._doc.autoload then
            self._doc.autoload.enabled = false
        end
        return false
    end
    self._autoloadApplied = true
    local ok = self:LoadConfigByName(al.config, { silentCallback = false })
    return ok
end

function configManager:FinishInit()
    self._initializing = false
    self:ApplyAutoloadIfEnabled()
end

function configManager:_captureWorkspaceState(): { [string]: any }
    local win = self._window
    local favs: { string } = {}
    for flag, pinned in pairs(win._pins or {}) do
        if pinned == true and typeof(flag) == "string" then
            table.insert(favs, flag)
        end
    end
    table.sort(favs)

    local cats: { [string]: boolean } = {}
    for _, c in ipairs(win._categories or {}) do
        if typeof(c._name) == "string" then
            cats[c._name] = (c._open == true)
        end
    end

    local selectedTab: string? = nil
    if win._favActive then
        selectedTab = "__favorites"
    else
        for _, t in ipairs(win._tabs or {}) do
            if t._selected then
                selectedTab = t._id or t._name
                break
            end
        end
    end
    if not selectedTab and typeof(win._pendingSelectedTab) == "string" then
        selectedTab = win._pendingSelectedTab
    end

    local restorePayload: { [string]: any }? = nil
    if win._reopenBtn then
        local rp = win._reopenBtn.Position
        local isCentered = win._reopenCentered == true
            and math.abs(rp.X.Scale - 0.5) < 1e-4 and rp.X.Offset == 0
            and rp.Y.Scale == 0 and rp.Y.Offset == 18
        if isCentered then
            restorePayload = { centered = true }
        else
            local vp = runtime.getViewportSize()
            local absX = math.round(vp.X * rp.X.Scale + rp.X.Offset)
            local absY = math.round(vp.Y * rp.Y.Scale + rp.Y.Offset)
            local rel = win._reopenRelPos
            restorePayload = {
                x = absX,
                y = absY,
                rx = if rel then rel.rx else math.clamp(absX / math.max(1, vp.X), 0, 1),
                ry = if rel then rel.ry else math.clamp(absY / math.max(1, vp.Y), 0, 1),
                vw = math.round(vp.X),
                vh = math.round(vp.Y),
            }
        end
    end
    local mainPos = win._restingPosition or win._mainFrame.Position
    local mainSize = win._mainFrame.Size
    return {
        theme = if win._savedTheme then win._savedTheme.base else win._themeName or "Original",
        customTheme = win._savedTheme,
        scale = math.round((win._scale or 1) * 100) / 100,
        autoScale = win._autoScale == true,
        density = win._density or "Standard",
        animations = win._animations ~= false,
        unclamped = win._unclamped == true,
        touch = win._touch == true,
        touchExplicit = win._touchExplicit == true,
        collapsed = win._collapsed == true,
        restorePosition = restorePayload,
        position = { math.round(mainPos.X.Offset), math.round(mainPos.Y.Offset) },
        size = { math.max(380, math.round(win._baseW or mainSize.X.Offset)), math.max(280, math.round(win._baseH or mainSize.Y.Offset)) },
        selectedTab = selectedTab,
        categories = cats,
        favorites = favs,
        updatesRead = if win._framework and win._framework.UpdateManager then win._framework.UpdateManager.getReadState() else {},
        docks = table.clone(win._docks or {}),
    }
end

function configManager:_buildActiveProfilePayload(): { [string]: any }
    local win = self._window
    local reg = win._registry
    -- Merge pending (late/unregistered) values with live persisted registry values
    local mergedControls = {}
    for flag, val in pairs(reg:getPendingValues()) do
        mergedControls[flag] = serializeValue(val)
    end
    for flag, val in pairs(reg:snapshot(true)) do
        mergedControls[flag] = serializeValue(val)
    end

    return {
        updatedAt = os.time(),
        controls = mergedControls,
        workspace = self:_captureWorkspaceState(),
    }
end

function configManager:_syncWindowProfileCache()
    local win = self._window
    win._profile = self:GetActiveProfile()
    win._profiles = {}
    for name, entry in pairs(self._doc.profiles) do
        win._profiles[name] = entry
    end
end

function configManager:_writeSnapshot(encoded: string): (boolean, string?)
    local ready, folderErr = self._adapter:ensureFolder(self._folderName)
    if not ready then return false, folderErr or "folder_creation_failed" end
    local prevOk, prevRaw, readErr = self._adapter:read(self._primaryPath)
    if prevOk and prevRaw and prevRaw ~= "" then
        local decoded, parsed = decodeJson(prevRaw)
        if decoded and migrateDocument(parsed, self._workspaceId) then
            local backed, err = self._adapter:write(self._backupPath, prevRaw)
            if not backed then return false, err or "backup_failed" end
        elseif decoded and parsed.schemaVersion ~= nil then
            return false, "unsupported_schema"
        end
    elseif not prevOk and readErr ~= "not_found" and readErr ~= nil then
        return false, readErr
    end
    return self._adapter:write(self._primaryPath, encoded)
end

function configManager:_writeDocument(force: boolean?): (boolean, string?)
    if not self._enabled then return false, "disabled" end
    if self._isWriting then
        self._queuedSave = true
        return true, "queued"
    end
    for pass = 1, 2 do
        local revision = self._revision
        local doc = serializeValue(self._doc)
        doc.storageKey = self._primaryPath
        for _, profile in pairs(doc.profiles) do
            for flag in pairs(profile.controls) do
                local spec = self._window._registry:getSpec(flag)
                if spec and spec.sensitive then profile.controls[flag] = nil end
            end
        end
        local okDedup, dedupJson = encodeDedupJson(doc)
        self._queuedSave = false
        if (pass == 1 and force) or not (okDedup and dedupJson and dedupJson == self._lastSavedJson) then
            local okEnc, encoded = encodeJson(doc)
            if not okEnc or not encoded then
                self._lastError = encoded or "json_encode_failed"
                self._dirty = true
                return false, self._lastError
            end
            local dedupKey = if okDedup and dedupJson then dedupJson else encoded
            self._isWriting = true
            self._writeSeq += 1
            local ran, written, err = pcall(self._writeSnapshot, self, encoded)
            self._isWriting = false
            if not ran or not written then
                self._dirty = true
                self._lastError = err or "write_failed"
                return false, self._lastError
            end
            self._lastSavedJson = dedupKey
            self._lastError = nil
            self._dirty = revision ~= self._revision
            for _, cb in ipairs(table.clone(self._onSaved)) do pcall(cb) end
        end
        if revision ~= self._revision then
            self._dirty = true
            if pass == 1 then self:_captureActive() end
        elseif not self._queuedSave then
            self._dirty = false
            return true, nil
        end
    end
    -- A second yielding adapter may have accepted another mutation.
    self:MarkDirty()
    return true, "queued"
end

function configManager:MarkDirty()
    if not self._enabled or self._initializing or self._window._destroyed then
        return
    end
    self._revision += 1
    self._dirty = true
    if self._debounceHandle and task and typeof((task :: any).cancel) == "function" then
        pcall((task :: any).cancel, self._debounceHandle)
        self._debounceHandle = nil
    end
    local myToken = self._revision
    self._debounceHandle = task.delay(self._debounceSec, function()
        self._debounceHandle = nil
        if self._dirty and not self._window._destroyed then
            self:SaveNow(false, myToken)
        end
    end)
end

function configManager:SaveNow(force: boolean?, expectedSeq: number?): (boolean, string?)
    if not self._enabled then
        return false, "disabled"
    end
    if expectedSeq ~= nil and expectedSeq ~= self._revision then
        return true, nil
    end
    if self._debounceHandle and task and typeof((task :: any).cancel) == "function" then
        pcall((task :: any).cancel, self._debounceHandle)
        self._debounceHandle = nil
    end
    self:_captureActive()
    return self:_writeDocument(force)
end

function configManager:_captureActive()
    self._doc.workspace = self:_captureWorkspaceState()
    local active = self:GetActiveProfile()
    self._doc.activeProfile = active
    self._doc.profiles[active] = self:_buildActiveProfilePayload()
    self:_syncWindowProfileCache()
end

function configManager:SetAutoloadEnabled(enabled: boolean): (boolean, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    if typeof(self._doc.autoload) ~= "table" then
        self._doc.autoload = { enabled = false, config = nil }
    end
    if enabled then
        local configs = self:ListConfigs()
        if #configs == 0 then
            self._doc.autoload.enabled = false
            return false, "no_configs"
        end
        local target = self._doc.autoload.config
        if not target or not self:HasConfig(target) then
            target = configs[1]
            self._doc.autoload.config = target
        end
        self._doc.autoload.enabled = true
    else
        self._doc.autoload.enabled = false
    end
    if self._enabled then
        return self:_writeDocument(true)
    end
    return true, nil
end

function configManager:SetAutoloadConfig(name: string?): (boolean, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    if typeof(self._doc.autoload) ~= "table" then
        self._doc.autoload = { enabled = false, config = nil }
    end
    if name == nil or name == "" then
        self._doc.autoload.config = nil
        self._doc.autoload.enabled = false
    else
        if not self:HasConfig(name) then
            return false, "config_not_found"
        end
        self._doc.autoload.config = name
    end
    if self._enabled then
        return self:_writeDocument(true)
    end
    return true, nil
end

function configManager:CreateConfig(name: string, allowOverwrite: boolean?): (boolean, string?)
    local okName, normalizedOrErr = self:ValidateConfigName(name)
    if not okName then
        return false, normalizedOrErr
    end
    local target = normalizedOrErr
    if self:HasConfig(target) and allowOverwrite ~= true then
        return false, "already_exists"
    end
    -- A first named save consumes the unsaved workspace. Only flush an
    -- existing profile, otherwise SaveNow would invent a second "Default".
    if self._enabled and self._dirty and self:HasConfig(self:GetActiveProfile()) then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    local prevEntry = self._doc.profiles[target]
    local prevActive = self._doc.activeProfile
    self._doc.profiles[target] = self:_buildActiveProfilePayload()
    self._doc.activeProfile = target
    self._doc.workspace = self:_captureWorkspaceState()
    self:_syncWindowProfileCache()
    if self._enabled then
        local okWrite, err = self:_writeDocument(true)
        if not okWrite then
            self._doc.profiles[target] = prevEntry
            self._doc.activeProfile = prevActive
            self:_syncWindowProfileCache()
            return false, err
        end
    end
    return true, target
end

function configManager:OverwriteConfig(name: string): (boolean, string?)
    local okName, normalizedOrErr = self:ValidateConfigName(name)
    if not okName then
        return false, normalizedOrErr
    end
    local target = normalizedOrErr
    if not self:HasConfig(target) then
        return false, "config_not_found"
    end
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    local prevEntry = self._doc.profiles[target]
    self._doc.profiles[target] = self:_buildActiveProfilePayload()
    self._doc.workspace = self:_captureWorkspaceState()
    self:_syncWindowProfileCache()
    if self._enabled then
        local okWrite, err = self:_writeDocument(true)
        if not okWrite then
            self._doc.profiles[target] = prevEntry
            self:_syncWindowProfileCache()
            return false, err
        end
    end
    return true, target
end

function configManager:RenameConfig(oldName: string, newName: string, allowOverwrite: boolean?): (boolean, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    if not self:HasConfig(oldName) then
        return false, "config_not_found"
    end
    local okName, normalizedOrErr = self:ValidateConfigName(newName)
    if not okName then
        return false, normalizedOrErr
    end
    local target = normalizedOrErr
    if target == oldName then
        return true, target
    end
    if self:HasConfig(target) and allowOverwrite ~= true then
        return false, "already_exists"
    end

    local prevOld = self._doc.profiles[oldName]
    local prevNew = self._doc.profiles[target]
    local prevActive = self._doc.activeProfile
    local prevAutoloadCfg = if self._doc.autoload then self._doc.autoload.config else nil

    self._doc.profiles[target] = cloneTable(prevOld)
    self._doc.profiles[oldName] = nil
    if self._doc.activeProfile == oldName then
        self._doc.activeProfile = target
    end
    if typeof(self._doc.autoload) == "table" and self._doc.autoload.config == oldName then
        self._doc.autoload.config = target
    end
    self:_syncWindowProfileCache()

    if self._enabled then
        local okWrite, err = self:_writeDocument(true)
        if not okWrite then
            self._doc.profiles[oldName] = prevOld
            self._doc.profiles[target] = prevNew
            self._doc.activeProfile = prevActive
            if typeof(self._doc.autoload) == "table" then
                self._doc.autoload.config = prevAutoloadCfg
            end
            self:_syncWindowProfileCache()
            return false, err
        end
    end
    return true, target
end

function configManager:DeleteConfig(name: string): (boolean, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    if not self:HasConfig(name) then
        return false, "config_not_found"
    end
    local prevEntry = self._doc.profiles[name]
    local prevActive = self._doc.activeProfile
    local prevAutoload = if typeof(self._doc.autoload) == "table" then cloneTable(self._doc.autoload) else nil

    self._doc.profiles[name] = nil
    if self._doc.activeProfile == name then
        self._doc.activeProfile = nil
    end
    if typeof(self._doc.autoload) == "table" and self._doc.autoload.config == name then
        self._doc.autoload.enabled = false
        self._doc.autoload.config = nil
    end
    self:_syncWindowProfileCache()

    if self._enabled then
        local okWrite, err = self:_writeDocument(true)
        if not okWrite then
            self._doc.profiles[name] = prevEntry
            self._doc.activeProfile = prevActive
            self._doc.autoload = prevAutoload
            self:_syncWindowProfileCache()
            return false, err
        end
    end
    return true, nil
end

function configManager:LoadConfigByName(name: string, opts: { silentCallback: boolean? }?): (boolean, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    local profileData = self._doc.profiles[name]
    if not profileData then
        return false, "config_not_found"
    end
    self._doc.activeProfile = name
    self:_syncWindowProfileCache()
    local silent = if opts and opts.silentCallback ~= nil then opts.silentCallback else false
    self._window:_applyLoadedProfile(profileData, { silentCallback = silent })
    self._dirty = false
    return true, nil
end

function configManager:ExportConfigJson(name: string, options: { Clipboard: boolean?, File: boolean? }?): (boolean, string?, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, nil, err end
    end
    local profileData = self._doc.profiles[name]
    if not profileData then
        return false, nil, "config_not_found"
    end
    local doc = {
        schemaVersion = SCHEMA_VERSION,
        workspaceId = self._workspaceId,
        activeProfile = name,
        profiles = {
            [name] = serializeValue(profileData),
        },
    }
    for flag in pairs(doc.profiles[name].controls) do
        local spec = self._window._registry:getSpec(flag)
        if spec and spec.sensitive then doc.profiles[name].controls[flag] = nil end
    end
    local okEnc, encoded = encodeJson(doc)
    if not okEnc or not encoded then
        return false, nil, "json_encode_failed"
    end

    local copied = false
    local setClipFn = runtime.getHostCapability("setclipboard") or runtime.getHostCapability("toclipboard")
    if (not options or options.Clipboard ~= false) and typeof(setClipFn) == "function" then
        copied = pcall(setClipFn, encoded)
    end

    local cleanPath, cleanFolder = storage.sanitizePath(self._rawFolder, name .. "_export")
    local wroteFile = false
    if (not options or options.File ~= false) and cleanPath and self:IsPersistent() then
        if not cleanFolder or self._adapter:ensureFolder(cleanFolder) then
            local okWrite = self._adapter:write(cleanPath, encoded)
            wroteFile = okWrite == true
        end
    end

    local targetInfo = if copied and wroteFile
        then "clipboard_and_file:" .. tostring(cleanPath)
        elseif copied then "clipboard"
        elseif wroteFile then "file:" .. tostring(cleanPath)
        else "json"
    return true, encoded, targetInfo
end

function configManager:ValidateConfigJson(rawJson: any): (boolean, any?, string?)
    if typeof(rawJson) ~= "string" then
        return false, nil, "JSON must be a string"
    end
    local trimmed = rawJson:gsub("^%s+", ""):gsub("%s+$", "")
    if trimmed == "" then
        return false, nil, "Paste config JSON"
    end
    if #trimmed > 262144 then
        return false, nil, "JSON exceeds 256 KB limit"
    end
    local okDec, decoded = decodeJson(trimmed)
    if not okDec or typeof(decoded) ~= "table" then
        return false, nil, "Invalid JSON syntax"
    end
    if decoded.schemaVersion ~= nil or typeof(decoded.profiles) == "table" then
        if decoded.schemaVersion == nil then decoded.schemaVersion = 1 end
        local doc = migrateDocument(decoded, self._workspaceId)
        if not doc then return false, nil, "Invalid configuration schema" end
        local active = chooseProfile(doc)
        if not active then return false, nil, "JSON contains no valid config profile" end
        return true, doc.profiles[active], nil
    end
    local controls = decoded.controls or decoded.flags
    if controls == nil and typeof(decoded.ui) == "table" then controls = {} end
    if typeof(controls) ~= "table" then return false, nil, "Invalid config controls" end
    for key in pairs(controls) do
        if typeof(key) ~= "string" or key == "" then return false, nil, "Invalid flag name" end
    end
    return true, {
        controls = deserializeValue(controls),
        workspace = validateWorkspace(decoded.workspace or decoded.ui),
        updatedAt = tonumber(decoded.updatedAt) or 0,
    }, nil
end

function configManager:ImportConfigJson(targetName: string, rawJson: string): (boolean, string?)
    local okName, cleanName = self:ValidateConfigName(targetName)
    if not okName or not cleanName then
        return false, cleanName or "invalid_name"
    end
    local okVal, profileData, valErr = self:ValidateConfigJson(rawJson)
    if not okVal or not profileData then
        return false, valErr or "invalid_json"
    end
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    local old, workspace = self._doc.profiles[cleanName], self._doc.workspace
    local active = self._doc.activeProfile == cleanName
    self._doc.profiles[cleanName] = cloneTable(profileData)
    if active then self._doc.workspace = cloneTable(profileData.workspace) end
    if self._enabled then
        -- SaveNow would capture live values over the newly imported profile.
        local ok, err = self:_writeDocument(true)
        if not ok then
            self._doc.profiles[cleanName], self._doc.workspace = old, workspace
            return false, err
        end
    end
    self:_syncWindowProfileCache()
    if active then self._window:_applyLoadedProfile(profileData, { silentCallback = false }) end
    return true, nil
end

function configManager:RefreshConfigs(): (boolean, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    if not self._enabled then
        return false, "disabled"
    end
    local ok, doc = self:_readDocumentFromPath(self._primaryPath)
    if not ok then
        if self._adapter:exists(self._primaryPath) then
            local bakOk, bakDoc = self:_readDocumentFromPath(self._backupPath)
            if bakOk and bakDoc then
                doc = bakDoc
                self._lastError = "recovered_from_backup"
            else
                self._lastError = "corrupted_config"
                return false, "corrupted_config"
            end
        else
            -- Nothing saved on disk yet; keep clean empty state
            self._doc.profiles = {}
            if typeof(self._doc.autoload) == "table" then
                self._doc.autoload.enabled = false
                self._doc.autoload.config = nil
            end
            self:_syncWindowProfileCache()
            return true, nil
        end
    end
    self._doc = doc :: any
    if typeof(self._doc.autoload) == "table" then
        local cfg = self._doc.autoload.config
        if not cfg or not self:HasConfig(cfg) then
            self._doc.autoload.enabled = false
            self._doc.autoload.config = nil
        end
    end
    self:_syncWindowProfileCache()
    local dedupOk, dedupEncoded = encodeDedupJson(self._doc)
    if dedupOk and dedupEncoded then
        self._lastSavedJson = dedupEncoded
    end
    return true, nil
end

function configManager:Flush(): (boolean, string?)
    if not self._enabled then
        return false, "disabled"
    end
    if self._debounceHandle and task and typeof((task :: any).cancel) == "function" then
        pcall((task :: any).cancel, self._debounceHandle)
        self._debounceHandle = nil
    end
    if not self._dirty then
        return true, nil
    end
    return self:SaveNow(false)
end

function configManager:ApplyProfile(profileName: string, persistSelection: boolean?): (boolean, string?)
    if self._enabled and self._dirty then
        local saved, err = self:Flush()
        if not saved then return false, err end
    end
    local target = profileName
    self._doc.activeProfile = target
    local profileData = self._doc.profiles[target]
    self:_syncWindowProfileCache()

    if profileData then
        self._window:_applyLoadedProfile(profileData, { silentCallback = false })
    else
        -- Switching to an unsaved profile keeps current controls unless loaded/saved explicitly
        self._window._registry:clearPendingValues()
    end

    if persistSelection and self._enabled and profileData ~= nil then
        return self:_writeDocument(true)
    end
    return true, nil
end

function configManager:ReloadProfile(profileName: string?): (boolean, string?)
    local target = profileName or self:GetActiveProfile()
    local ok, doc = self:_readDocumentFromPath(self._primaryPath)
    if not ok or not doc then self._lastError = "reload_failed"; return false, self._lastError end
    self._lastError = nil
    local profileData = doc.profiles[target]
    if not profileData then
        return false, "profile_not_found"
    end
    self._doc = doc
    self._doc.activeProfile = target
    self:_syncWindowProfileCache()
    self._window:_applyLoadedProfile(profileData, { silentCallback = false })
    self._lastSavedJson = nil
    self._dirty = false
    return true, nil
end

function configManager:DeleteProfile(profileName: string?): (boolean, string?)
    local target = profileName or self:GetActiveProfile()
    return self:DeleteConfig(target)
end

function configManager:ResetDefaults(): (boolean, string?)
    local wasInit = self._initializing
    self._initializing = true
    local ok, err = pcall(self._resetWorkspace, self)
    self._initializing = wasInit
    if not ok then return false, "reset_failed" end
    self:MarkDirty()
    return self:SaveNow(true)
end

function configManager:_resetWorkspace()
    local win = self._window
    win._registry:resetAll({ silentCallback = true, source = "reset" })
    win._pins = {}
    for _, entry in ipairs(win._controlEntries or {}) do
        if entry._syncStar then entry._syncStar() end
    end
    if win._favActive then
        win:_renderFavorites()
    end
    win:SetTheme("Original")
    win:SetDensity("Standard")
    win:SetCollapsed(false)
    win:SetTouch(false)
    if win.SetAnimations then win:SetAnimations(true) elseif win._setMotion then win:_setMotion(true) else win._animations = true end
    if win.SetUnclamped then win:SetUnclamped(false) else win._unclamped = false end
    local defW = win._defaultW or 980
    local defH = win._defaultH or 640
    win._baseW = defW
    win._baseH = defH
    win:_applyScale(nil, nil, true)
    local vp = runtime.getViewportSize()
    local s = math.max(0.5, win._scale or 1)
    win._mainFrame.Position = UDim2.fromOffset(
        math.max(0, math.round(((vp.X / s) - defW) * 0.5)),
        math.max(0, math.round(((vp.Y / s) - defH) * 0.5))
    )
    win._pendingSelectedTab = nil
    win._pendingCategories = {}
    if win._tabs and win._tabs[1] then
        win._tabs[1]:Select()
    end
end

function configManager:ExportToFile(filename: string): (boolean, string?)
    local cleanPath, cleanFolder = storage.sanitizePath(self._rawFolder, filename)
    if not cleanPath then
        return false, "invalid_filename"
    end
    if cleanFolder then
        local ready, err = self._adapter:ensureFolder(cleanFolder)
        if not ready then return false, err end
    end
    local payload = self:_buildActiveProfilePayload()
    local doc = {
        schemaVersion = SCHEMA_VERSION,
        workspaceId = self._workspaceId,
        activeProfile = self:GetActiveProfile(),
        profiles = {
            [self:GetActiveProfile()] = payload,
        },
    }
    local okEnc, encoded = encodeJson(doc)
    if not okEnc or not encoded then
        return false, "json_encode_failed"
    end
    local okWrite, err = self._adapter:write(cleanPath, encoded)
    if not okWrite then
        self._lastError = err
    end
    return okWrite, err
end

function configManager:ImportFromFile(filename: string): (boolean, string?)
    local cleanPath = storage.sanitizePath(self._rawFolder, filename)
    local legacyPath = storage.sanitizeKey(filename)
    local ok, doc = self:_readDocumentFromPath(cleanPath :: string)
    if not ok then
        ok, doc = self:_readDocumentFromPath(legacyPath)
    end
    if not ok or not doc then
        return false, "load_failed"
    end
    local active = chooseProfile(doc) or "Default"
    local profileData = doc.profiles and (doc.profiles[active] or doc.profiles.Default)
    if not profileData then
        return false, "empty_profile"
    end
    self._doc.profiles[self:GetActiveProfile()] = cloneTable(profileData)
    self:_syncWindowProfileCache()
    self._window:_applyLoadedProfile(profileData, { silentCallback = false })
    self:MarkDirty()
    return true, nil
end

function configManager:Destroy()
    self:Flush()
    if self._debounceHandle and task and typeof((task :: any).cancel) == "function" then
        pcall((task :: any).cancel, self._debounceHandle)
        self._debounceHandle = nil
    end
end

return configManager
