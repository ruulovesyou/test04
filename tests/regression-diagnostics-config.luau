local win = SubUI:CreateWindow({ Name = "Diagnostic fields" })
assert(win:CollectUIDiagnostics().layoutCoverage == "main_frame_visible_zero_size")
local function verify(partial)
    local ok, result = win:ExportIssueBundle({ PreviewOnly = true })
    assert(ok and result.partial == partial)
    local data = services.HttpService:JSONDecode(result.json)
    assert(data.version == SubUI.Version)
    local count = 0
    for name in pairs(data) do assert(table.find(result.fields, name)); count += 1 end
    assert(count == #result.fields)
    assert(if partial then count == 3 else count > 3)
end
verify(false)
services.HttpService.JSONEncode = function() error("unavailable") end
verify(true)
win:Destroy()
print("PASS full and partial issue metadata")
