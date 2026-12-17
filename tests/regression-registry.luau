local win = SubUI:CreateWindow({Name="Registry"})
local group = win:CreateTab("T"):CreateSection("Test")
group:CreateToggle({Flag="a", Default=false})
group:CreateSlider({Flag="b", Min=0, Max=50, Default=0})
local reg = win._registry
local ok = win:Transaction(function(tx) tx:Set("b",2); win:Set("a",true); error("abort") end)
assert(not ok and win:Get("a")==false and win:Get("b")==0, "leaked direct write")
local events = {}
win:On("a", function() win:Set("b",4) end)
win:On("b", function(v) table.insert(events, tostring(v).."/"..tostring(win:Get("b"))) end)
win:Subscribe({"a","b"},function(v) table.insert(events,"s"..v.b) end)
assert(win:Transaction(function(tx) tx:Set("a",true); tx:Set("b",3) end))
assert(table.concat(events,",")=="3/3,s3,4/4,s4", table.concat(events,","))
reg:register({flag="list",type="multi",options={"a","b"},default={}})
local observed, global
win:On("list",function(v,_,meta) v[1]="bad"; meta.source="bad" end)
win:On("list",function(v,_,meta) observed = v[1]..meta.source end)
win:On("*",function(k,v) if k=="list" then global=v[1] end end)
win:Set("list",{"a"})
assert(observed=="aProgrammatic" and global=="a" and win:Get("list")[1]=="a")
reg:register({flag="range",type="dual",min=0,max=5,default={0,4}})
reg:register({flag="key",type="key",default="F2"})
reg:register({flag="color",type="color",default="#fff"})
reg:register({flag="custom",type="table",default={}})
local cycle = {}; cycle[1]=cycle
for _, pair in ipairs({{"list",{"a","bad"}},{"list",{"a","a"}},{"range",{1,8}},{"range",{4,2}},{"range",{1,0/0}},{"key",{key="A",mode="bad"}},{"color","oops"},{"custom",cycle}}) do
    assert(not win:Transaction(function(tx) tx:Set(pair[1],pair[2]) end),pair[1])
end
assert(not pcall(function() reg:set("custom",cycle) end))
local before = {v={nested=1}}
local d = group:CreateDiffViewer({Before=before,After={v={nested=2}}})
before.v.nested=5
d:Get()[1].Before.nested=3
assert(d:Get()[1].Before.nested==1)
local old = win.Transaction
win.Transaction = function() return false, "test_failure" end
local count, err = group:ResetControls()
assert(count == 0 and err=="test_failure")
win.Transaction = old
local units = fixtureRequire("src/utility/units")
assert(not units.parse("2x",{{Suffix="x",Factor=math.huge}}))
assert(not units.parse("1e308x",{{Suffix="x",Factor=100}}))
assert(units.format(2,{{Suffix="x",Factor=math.huge}})=="2")
local defs={{Suffix="min",Factor=60}}
local good, n=units.parse("2",defs)
assert(good and n==120 and units.format(120,defs)=="2min")
win:Destroy()
print("PASS transactional state, strict inputs, observer isolation, unit bounds")
