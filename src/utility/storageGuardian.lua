--!strict
-- src/utility/storageGuardian.lua
-- Zero-Trust storage validation: safe relative paths, path traversal blocking,
-- file size limits, and configuration schema validation.

local trustEngine = if script and script.Parent then require(script.Parent.trustEngine) else require("./trustEngine")

local storageGuardian = {}

storageGuardian.MAX_FILE_BYTES = 262144 -- 256 KB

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

function storageGuardian.validateConfigSchema(tbl: any): (boolean, string?)
    if typeof(tbl) ~= "table" then
        _rejectedCount += 1
        trustEngine.recordViolation("storage", "invalid_config_schema", typeof(tbl))
        return false, "invalid_config_schema"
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
