local storage=fixtureRequire("src/utility/storage")
local guard=fixtureRequire("src/utility/storageGuardian")
local w=buildSampleWindow()
local cm=w._configManager
assert(cm:SaveNow(true))
local advance=controlledTime()
local write=disk.write
local path=cm._primaryPath
local once=true
function disk:write(key,data)
    if key==path and once then once=false; task.wait(1) end
    return write(self,key,data)
end
w:Set("speed",35)
task.spawn(function() assert(cm:SaveNow(true)) end)
advance(0.9)
w:Set("speed",48)
advance(0.2)
advance(1)
local function savedSpeed() return JSON.decode(disk.files[path]).profiles.Default.controls.speed end
assert(savedSpeed()==48 and not cm._dirty,"new edit lost by yielding save")
function disk:write(key,data)
    if key==cm._backupPath then return false,"backup_denied" end
    return write(self,key,data)
end
w:Set("speed",53)
local ok, err=cm:SaveNow(true)
assert(not ok and err=="backup_denied" and savedSpeed()==48 and cm._dirty)
disk.write=write
assert(cm:Flush())
local raw=disk.files[path]
disk.files[path]=nil
assert(not cm:ReloadProfile() and w:Get("speed")==53)
disk.files[path]=raw
assert(cm:ReloadProfile())
local writes=disk:getWrites()
local success, exported, where=cm:ExportConfigJson("Default",{Clipboard=false,File=false})
assert(success and where=="json" and disk:getWrites()==writes)
assert(JSON.decode(exported).profiles.Default.controls.col.__type=="Color3")
assert(not cm:ValidateConfigJson('{"schemaVersion":99,"profiles":{"Default":{"controls":{}}}}'))
local valid, profile=cm:ValidateConfigJson('{"schemaVersion":2,"profiles":{"Z":{"controls":{"x":1}},"A":{"controls":{"x":2}}}}')
assert(valid and profile.controls.x==2)
local theme=w.SetTheme
w.SetTheme=function() error("synthetic apply failure") end
assert(not pcall(function() w:_applyLoadedProfile({workspace={theme="Original"}}) end))
w.SetTheme=theme
cm:MarkDirty()
assert(cm._dirty and not cm._initializing)
assert(cm:Flush())
w._registry:setPendingValues({lateStatus="Ready"})
local status=w._tabs[1]:CreateStatus({Flag="lateStatus",Persist=true,Default="Idle"})
assert(status:Get()=="Ready" and status._val=="Ready")
w._reopenBtn.Position=UDim2.fromOffset(240,100)
assert(cm:SaveNow(true))
w:Destroy()
local reopened=buildSampleWindow()
assert(reopened._reopenBtn.Position.X.Offset==240 and reopened._reopenBtn.Position.Y.Offset==100)
reopened:Destroy()
local oldPath="SubUI/Legacy_Profile.json"
disk.files[oldPath]='{"speed":19}'
local legacy=SubUI:CreateWindow({Name="Legacy",ConfigName="Legacy Profile"})
local value=legacy:CreateTab("one"):CreateSlider({Flag="speed",Default=1,Min=0,Max=50})
legacy:LoadConfiguration()
assert(value:Get()==19)
value:Set(22)
assert(legacy._configManager:SaveNow(true))
assert(legacy._configManager._primaryPath~=oldPath and disk.files[oldPath]=='{"speed":19}')
legacy:Destroy()
local distinct=SubUI:CreateWindow({Name="Distinct",ConfigName="New_Name"})
distinct:CreateTab("one"):CreateSlider({Flag="speed",Default=9,Min=0,Max=50})
distinct:LoadConfiguration()
assert(distinct._configManager:SaveNow(true))
distinct:Destroy()
local other=SubUI:CreateWindow({Name="Other",ConfigName="New Name"})
local different=other:CreateTab("one"):CreateSlider({Flag="speed",Default=2,Min=0,Max=50})
other:LoadConfiguration()
assert(different:Get()==2, "new file misidentified as legacy")
other:Destroy()
local plain=setmetatable({_useSelf=false, read=function(...) assert(select(1,...)=="a");return true,{} end, write=function(...) return select(1,...)=="a" end},{})
local a=storage.resolve(plain)
assert(not a:remove("a") and not a:read("a") and a:write("a","hello"))
assert(not guard.validateConfigSchema({bad=math.huge}) and not guard.validateConfigSchema({bad=0/0}))
assert(not guard.validateConfigSchema({bad={[1]=true,flag=false}}))
local session=storage.createSessionAdapter()
local chunk=string.rep("x",guard.MAX_FILE_BYTES)
for i=1,16 do assert(session:write("budget"..i,chunk)) end
assert(not session:write("over","a"))
for i=1,16 do assert(session:remove("budget"..i)) end
assert(session:write("over","a"))
local paths={}
for _,name in ipairs({"Profile A","Profile_A","Profile/A",string.rep("p",70).."a",string.rep("p",70).."b"}) do
    local key=storage.sanitizePath("SubUI",name)
    assert(not paths[key] and not key:find("%.%."))
    paths[key]=true
end
local rt=fixtureRequire("src/utility/runtime")
local oldProbe=rt.getHostCapability
local writes=0
local fake={readfile=function() return "data" end,writefile=function() writes+=1 end}
rt.getHostCapability=function(name) return fake[name] end
storage.refreshCapabilities()
local host=storage.createHostAdapter()
assert(not host:write("folder/file","data") and writes==0)
fake.makefolder=function() error("denied") end
storage.refreshCapabilities()
assert(not host:write("folder/file","data") and writes==0)
fake.makefolder=function() end
storage.refreshCapabilities()
assert(host:write("folder/file","data") and writes==1)
rt.getHostCapability=oldProbe
storage.refreshCapabilities()
print("PASS yielding mutation, backups, import, hydration and adapter contracts")
