local demo = launch(SubUI)
assert(#demo._tabs >= 5 and #demo._controlEntries >= 38)
demo:Set("pages", 35)
assert(demo:Get("pages") == 35)
demo:SetVisible(false)
demo:SetVisible(true)
for _, tab in ipairs(demo._tabs) do tab:Select(true) end
demo:Unload()
assert(demo:GetResourceCounts().connections == 0)
