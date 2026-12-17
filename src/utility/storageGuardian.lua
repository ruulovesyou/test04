--!strict
-- src/utility/storageGuardian.lua
-- Zero-Trust storage validation: safe relative paths, path traversal blocking,
-- file size limits, and configuration schema validation.

local trustEngine = if script and script.Parent then require(script.Parent.trustEngine) else require("./trustEngine")

local storageGuardian = {}

storageGuardian.MAX_FILE_BYTES = 262144 -- 256 KB
storageGuardian.MAX_SCHEMA_DEPTH = 16
storageGuardian.MAX_SCHEMA_ENTRIES = 4096

local _validatedCount = 0
local _rejectedCount = 0

function storageGuardian.validateRelativePath(pathStr: any): (boolean, string?)
    if typeof(pathStr) ~= "string" or pathStr == "" then
        _rejectedCount += 1
        trustEngine.recordViolation("storage", "empty_path", "")
        return false, "empty_path"
    end
    if pathStr:find("..", 1, true) or string.lower(pathStr):find("%2e%2e", 1, true) then
        _rejectedCount += 1
        trustEngine.recordViolation("storage", "path_traversal", pathStr)
        return false, "path_traversal"
    end
    if pathStr:match("^[/\\]") or pathStr:find(":", 1, true) or pathStr:find("[%c]") then
        _rejectedCount += 1
        trustEngine.recordViolation("storage", "unsafe_absolute_or_control_path", pathStr)
        return false, "unsafe_path"
    end
    _validatedCount += 1
    return true, nil
end

function storageGuardian.validatePayloadSize(content: any): (boolean, string?)
    if typeof(content) ~= "string" then
        _rejectedCount += 1
        return false, "non_string_content"
    end
    if #content > storageGuardian.MAX_FILE_BYTES then
        _rejectedCount += 1
        trustEngine.recordViolation("storage", "file_too_large", tostring(#content))
        return false, "file_too_large"
    end
    return true, nil
end

local function validateSchemaNode(node: any, depth: number, state: { count: number }, path: string): (boolean, string?)
    if depth > storageGuardian.MAX_SCHEMA_DEPTH then
        return false, "schema_max_depth_exceeded@" .. path
    end
    local count, highest, hasStrings = 0, 0, false
    for k, v in pairs(node) do
        state.count += 1
        if state.count > storageGuardian.MAX_SCHEMA_ENTRIES then
            return false, "schema_max_entries_exceeded@" .. path
        end
        local kt = typeof(k)
        if kt ~= "string" and kt ~= "number" then
            return false, "invalid_schema_key_type:" .. kt .. "@" .. path
        end
        if kt == "number" then
            if k < 1 or k % 1 ~= 0 then return false, "invalid_array_key" end
            count += 1
            highest = math.max(highest, k)
        else
            hasStrings = true
        end
        local childPath = path .. "." .. tostring(k)
        local vt = typeof(v)
        if vt == "table" then
            local okSub, errSub = validateSchemaNode(v, depth + 1, state, childPath)
            if not okSub then
                return false, errSub
            end
        elseif vt == "number" and not (v > -math.huge and v < math.huge) then
            return false, "non_finite_number"
        elseif vt ~= "string" and vt ~= "number" and vt ~= "boolean" then
            return false, "invalid_schema_value_type:" .. vt .. "@" .. childPath
        end
    end
    if count > 0 and (hasStrings or highest ~= count) then return false, "invalid_array_shape" end
    return true, nil
end

function storageGuardian.validateConfigSchema(tbl: any): (boolean, string?)
    if typeof(tbl) ~= "table" then
        _rejectedCount += 1
        trustEngine.recordViolation("storage", "invalid_config_schema", typeof(tbl))
        return false, "invalid_config_schema"
    end
    local okNode, errNode = validateSchemaNode(tbl, 1, { count = 0 }, "root")
    if not okNode then
        _rejectedCount += 1
        trustEngine.recordViolation("storage", tostring(errNode or "invalid_config_schema"), "")
        return false, errNode
    end
    _validatedCount += 1
    return true, nil
end

function storageGuardian.getStatus(): { maxFileBytes: number, validatedCount: number, rejectedCount: number }
    return {
        maxFileBytes = storageGuardian.MAX_FILE_BYTES,
        validatedCount = _validatedCount,
        rejectedCount = _rejectedCount,
    }
end

return storageGuardian
