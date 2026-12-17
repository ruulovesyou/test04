local w=SubUI:CreateWindow({Name="Privacy"})
local t=w:CreateTab("T")
local marker="SYNTHETIC_PRIVATE_VALUE"
local input=t:CreateInput({Flag="private",Password=true,Persist=true,Callback=function(value) error(value) end})
local live=t:CreateLivePreview({Flags={"private"},Format=function(v) return tostring(v.private) end})
local history=t:CreateHistoryPanel({Flags={"private"}})
local comparison=t:CreateSnapshotCompare({Before={private=marker}})
input:Set(marker)
assert(w:Get("private")==marker and w:Snapshot({IncludeSensitive=true}).private==marker)
assert(w:Snapshot().private==nil and w._registry:snapshot(true).private==nil, "snapshot leak")
comparison:Capture()
assert(#comparison:Get()==0 and not live:Get():find(marker,1,true))
assert(not table.concat(history:Get()):find(marker,1,true))
local diagnostics=w:GetDiagnostics()
assert(#diagnostics>0 and not diagnostics[1].error:find(marker,1,true))
diagnostics[1].error="mutated"
assert(w:GetDiagnostics()[1].error~="mutated")
local trust=fixtureRequire("src/utility/trustEngine")
local runtime=fixtureRequire("src/utility/runtime")
local sig=fixtureRequire("src/utility/signal").new()
local start=trust.getViolations().total
sig:Connect(function() error(marker) end)
sig:Fire()
runtime.warn("[SubUI Confirm Error]: "..marker)
assert(not trust.getViolations().recent[#trust.getViolations().recent].detail:find(marker,1,true))
assert(trust.getViolations().total>=start+2)
for _=1,40 do trust.recordViolation("test", "large", string.rep("α",2000)) end
local recent=trust.getViolations().recent
assert(#recent==32 and #recent[32].detail<=512 and utf8.len(recent[32].detail))
local diag=w:GetSecurityDiagnostics()
diag.limitations[1]="mutated"
assert(w:GetSecurityDiagnostics().limitations[1]~="mutated")
w.GetSecurityDiagnostics=function() return {profile="test?synthetic=hidden"} end
local ok, export=w:ExportIssueBundle({PreviewOnly=true})
assert(ok and not export.partial and not export.json:find("hidden") and not export.json:find(marker))
assert(services.HttpService:JSONDecode(export.json).version==SubUI.Version)
w:Destroy()
print("PASS sensitive snapshots, reviews, callback history and structured redaction")
