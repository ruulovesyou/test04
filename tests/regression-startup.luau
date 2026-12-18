-- Model separate loadstring runs with one shared host and fresh module state.
local sharedHost = {}
getgenv = function() return sharedHost end
local windows, firstInputs = {}, nil
local names, created, probes = 0, 0, 0
local new = Instance.new
Instance.new = function(class)
    created += 1
    return new(class)
end
for i = 1, 8 do
    local ui = loadFixtureBundle()
    local originalName = ui.Security.randomName
    ui.Security.randomName = function(length)
        names += 1
        return originalName(length)
    end
    ui.Security.resolveCustomAsset = function(path)
        probes += 1
        return nil
    end
    local w = ui:CreateWindow({Title="Reload", Animations=false})
    windows[i] = w
    local g = w:CreateTab("Home"):CreateGroup("Options")
    for j = 1, 24 do g:CreateToggle({Title="Item",Flag="opt"..j}) end
    pumpTasks(0.3)
    firstInputs = firstInputs or uisChanged:Count()
end
Instance.new = new
print("8 loads: roots, frame callbacks, input changes, names, instances, icon probes",
    #coreGui:GetChildren(), renderStepped:Count(), uisChanged:Count(), names, created, probes)
local w = windows[8]
local prior, stillActive = windows[7], 0
for _, win in ipairs(windows) do
    if not win._destroyed then stillActive += 1 end
end
local vectors, vec = 0, Vector2.new
local movement = {UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.zero}
Vector2.new = function(...)
    vectors += 1
    return vec(...)
end
for i=1,1000 do uisChanged:Fire(movement) end
Vector2.new = vec
print("active windows, temporary mouse vectors", stillActive, vectors)
assert(names <= created + 8*10, "redundant naming during construction")
assert(probes < 8*30, "repeated missing local icon probes")
local savedDebug = debug
debug = {}
local ok, clean = pcall(function()
    return w._framework:CreateWindow({Title="Restricted",SingletonKey="separate"})
end)
debug = savedDebug
print("startup without debug library",ok)
if ok then clean:Destroy() end
local reflows = 0
local reflow = w._panelManager.Reflow
w._panelManager.Reflow = function(...)
    reflows += 1
    return reflow(...)
end
for i = 1, 20 do
    local nextCamera = Instance.new("Camera")
    nextCamera.ViewportSize = Vector2.new(1,1)
    workspaceSvc.CurrentCamera = nextCamera
    nextCamera.ViewportSize = Vector2.new(1920,1080)
end
print("reflows for 20 camera swaps at unchanged resolution", reflows)
assert(reflows == 0, "transient cameras forced layout")
workspaceSvc.CurrentCamera.ViewportSize = Vector2.new(640,400)
assert(reflows==1 and w._mainFrame.Size.X.Offset*w._scale<=640)
assert(stillActive == 1 and prior._destroyed and not w._destroyed, "obsolete window survived a fresh bundle")
assert(renderStepped:Count()==1 and uisChanged:Count()==firstInputs, "duplicate subscriptions")
assert(ok, tostring(clean))
assert(vectors==0, "mouse movement allocated vectors")
prior:Destroy()
local function resultCount()
    local count = 0
    for _, child in ipairs(w._searchPop:GetChildren()) do
        if child:IsA("TextButton") and child.LayoutOrder > 0 then count += 1 end
    end
    return count
end
assert(resultCount()==0)
w._searchBox:CaptureFocus()
w._searchBox.Text="Item"
assert(resultCount()==12)
w._searchBox.Text="no matches"
assert(resultCount()==12)
w._searchBox.Text="Item"
assert(resultCount()==12)
w._searchPortal:Dismiss()
w:SetVisible(false)
assert(renderStepped:Count()==0)
w:SetVisible(true)
assert(renderStepped:Count()==1)
w:Destroy()
assert(renderStepped:Count()+uisBegan:Count()+uisChanged:Count()+uisEnded:Count()==0)
