--!strict
-- src/utility/uiDiagnostics.lua
-- Shared on-demand diagnostics for Contrast (#36), Layout Inspector (#39), and Issue Bundle (#40)

local trustEngine = if script and script.Parent then require(script.Parent.trustEngine) else require("./trustEngine")
local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")
local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")
local themeTools = if script and script.Parent then require(script.Parent.themeTools) else require("./themeTools")
local storage = if script and script.Parent then require(script.Parent.storage) else require("./storage")
local storageGuardian = if script and script.Parent then require(script.Parent.storageGuardian) else require("./storageGuardian")

local uiDiagnostics = {}

local MAX_RECORDS = 64

function uiDiagnostics.collect(window: any, opts: { Layout: boolean?, Contrast: boolean?, Resources: boolean?, Performance: boolean? }?): { [string]: any }
    local o = opts or { Layout = true, Contrast = true, Resources = true, Performance = true }
    local report: { [string]: any } = {
        layoutIssues = {},
        layoutCoverage = "main_frame_visible_zero_size",
        contrastIssues = {},
        contrastUncertain = {},
        resources = if o.Resources ~= false and window.GetResourceCounts then window:GetResourceCounts() else nil,
    }
    if o.Performance ~= false then
        local ps = runtime.perfStats()
        report.performance = {
            fps = ps.fps,
            frameStats = ps.frameStats,
            tweensCreated = ps.tweensCreated,
            lastThemeApplyMs = if window._themeBinder then (window._themeBinder.lastApplyMs or 0) else 0,
        }
    end

    if o.Contrast ~= false and window._themeBinder and window._themeBinder.palette then
        local pal = window._themeBinder:palette()
        if pal then
            local cRes = themeTools.auditContrast(pal)
            report.contrastIssues = cRes.issues
            report.contrastUncertain = cRes.uncertain
        end
    end

    if o.Layout ~= false and window._mainFrame then
        local root = window._mainFrame
        local okDesc, descs = pcall(function() return root:GetDescendants() end)
        if okDesc and typeof(descs) == "table" then
            for _, inst in ipairs(descs) do
                if #report.layoutIssues >= MAX_RECORDS then break end
                if inst:IsA("GuiObject") and instance.isActuallyVisible(inst) then
                    local isIntentional = inst:GetAttribute("SubUIIntentionalOverlay") == true
                        or inst:IsA("ScrollingFrame")
                    if not isIntentional then
                        local sz = inst.AbsoluteSize
                        if sz.X <= 0 or sz.Y <= 0 then
                            table.insert(report.layoutIssues, {
                                code = "zero_size_visible",
                                name = trustEngine.redact(inst.Name),
                            })
                        end
                    end
                end
            end
        end
    end

    return report
end

local function scrub(value: any): any
    if typeof(value) == "string" then return trustEngine.bounded(value, 512) end
    if typeof(value) ~= "table" then return value end
    local safe = {}
    for key, field in pairs(value) do safe[key] = scrub(field) end
    return safe
end

function uiDiagnostics.exportIssueBundle(window: any, opts: { PreviewOnly: boolean?, Filename: string? }?): (boolean, any)
    local o = opts or {}
    local diag = uiDiagnostics.collect(window, { Layout = true, Contrast = true, Resources = true, Performance = true })
    local secDiag = if window.GetSecurityDiagnostics then window:GetSecurityDiagnostics() else {}
    local payload = {
        version = window._framework.Version,
        securityProfile = secDiag.profile or "Balanced",
        resources = diag.resources,
        performance = diag.performance,
        layoutIssueCount = #diag.layoutIssues,
        contrastIssueCount = #diag.contrastIssues,
        layoutIssues = diag.layoutIssues,
        contrastIssues = diag.contrastIssues,
    }

    local okEnc, jsonStr = pcall(function()
        local http = runtime.HttpService
        return if http then http:JSONEncode(scrub(payload)) else nil
    end)
    local fields = {}
    local partial = not okEnc or typeof(jsonStr) ~= "string"
    if partial then
        fields = { "version", "layoutIssueCount", "contrastIssueCount" }
        jsonStr = string.format('{"version":"%s","layoutIssueCount":%d,"contrastIssueCount":%d}',
            payload.version, #diag.layoutIssues, #diag.contrastIssues)
    else
        for key in pairs(payload) do table.insert(fields, key) end
        table.sort(fields)
    end

    if o.PreviewOnly == true then
        return true, { json = jsonStr, fields = fields, partial = partial }
    end

    local filename = o.Filename or "subui_issue_bundle.json"
    local okPath, relErr = storageGuardian.validateRelativePath(filename)
    if not okPath then
        return false, relErr or "invalid_path"
    end
    local adapter = storage.resolve(nil)
    local okW, wErr = adapter:write(filename, jsonStr)
    if not okW then
        return false, wErr or "write_failed"
    end
    return true, { json = jsonStr, path = filename, fields = fields, partial = partial }
end

return uiDiagnostics
