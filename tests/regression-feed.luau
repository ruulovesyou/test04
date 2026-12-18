local m=SubUI.UpdateManager
local ng=fixtureRequire("src/utility/networkGuardian")
local function feed(v) return {Releases={{Version=v,Changes={}}}} end
assert(m.compareVersions("9007199254740993.0","9007199254740992.0")==1,"integer precision")
assert(m.compareVersions("v001.02.000","1.2")==0)
assert(m.setStructuredUpdates({Releases={{Version="9.0"},{Version="invalid"},{Version="10.0"}}}))
assert(m.getStructuredUpdates().Latest=="10.0" and #m.getStructuredUpdates().Releases==2)
local url=m.DEFAULT_STRUCTURED_URL
local function opaque() return true,"fixture" end
assert(ng.fetch(url,opaque,0,{requireRedirectVerification=false}))
assert(not ng.fetch(url,opaque,0,{requireRedirectVerification=true}))
assert(not ng.fetch(url,function() return true,{finalUrl="https://example.invalid/no",Body="fixture"} end,0))
assert(ng.validateResponse(string.rep("a",65536)))
assert(not ng.validateResponse(string.rep("a",65537)))
local integrity=fixtureRequire("src/utility/integrityEngine")
assert(integrity.verifyReleaseMetadata({version="20.3",title="Fixture"}))
assert(not integrity.verifyReleaseMetadata({version="invalid"}))
local advance=controlledTime()
local calls,events=0,0
m.onStructuredChanged(function(data) if data.Error then events+=1 end end)
ng.fetch=function(_,_,_,opts)
    assert(opts.requireRedirectVerification==false)
    calls+=1
    task.wait(2)
    return true,"fixture"
end
services.HttpService.JSONDecode=function() return feed("1.0") end
assert(m.refreshStructured({force=true}))
assert(not m.refreshStructured({force=true}) and calls==1)
assert(m.setStructuredUpdates(feed("20.3")))
advance(3)
assert(m.getStructuredUpdates().Latest=="20.3")
assert(m.refreshStructured({force=true,timeoutSec=0.5}))
advance(1)
assert(m.getStructuredUpdates().Error=="timeout" and events==1)
advance(2)
assert(m.getStructuredUpdates().Latest=="20.3" and events==1)
ng.fetch=function() return true,"fixture" end
assert(m.refreshStructured({force=true}))
assert(m.getStructuredUpdates().Latest=="1.0" and not m.getStructuredUpdates().Error)
print("PASS feed ordering, precision, races, timeout and recovery")
