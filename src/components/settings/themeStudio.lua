--!strict
-- One draft per window. Only known palette colors cross the storage boundary.
local utility = script.Parent.Parent.Parent.utility
local themeTools = require(utility.themeTools)
local color = require(script.Parent.Parent.Parent.themes.color)
local themeStudio = {}

local function toHex(c: any): string?
    if typeof(c) == "string" and c:match("^#%x%x%x%x%x%x$") then return string.upper(c) end
    if typeof(c) ~= "Color3" and typeof(c) ~= "table" then return nil end
    for _, key in ipairs({"R", "G", "B"}) do
        local v = c[key]
        if typeof(v) ~= "number" or not (math.abs(v) < math.huge) then return nil end
    end
    local function channel(v) return math.round(math.clamp(v, 0, 1) * 255) end
    return string.format("#%02X%02X%02X", channel(c.R), channel(c.G), channel(c.B))
end

function themeStudio.open(window: any)
    if window._studio then
        if window._studio._revision == window._themeRevision then window._studio.Tab:Select(); return window._studio end
        window._studio:Cancel()
    end
    local tb = window._themeBinder
    local original = table.clone(tb:palette())
    local draft = table.clone(original)
    local previous
    for _, tab in ipairs(window._tabs) do if tab._selected then previous = tab end end
    local tab = window:CreateTab({Title = "Theme Studio", Id = "__studio", Icon = "palette"})
    local session: any = { Tab = tab, _revision = window._themeRevision }
    window._studio = session
    local keys = {}
    for key, value in pairs(draft) do if toHex(value) then table.insert(keys, key) end end
    table.sort(keys)
    local selected = if draft.text then "text" else keys[1]
    local editor
    local function close()
        window._studio = nil
        tab:Remove()
        if previous and table.find(window._tabs, previous) then previous:Select() end
    end
    function session:GetDraft() return table.clone(draft) end
    function session:SetToken(key, value)
        local hex = toHex(value)
        if window._studio ~= self or self._revision ~= window._themeRevision or not hex or not table.find(keys, key) then return false end
        if toHex(draft[key]) == hex then return true end
        draft[key] = color.fromHex(hex)
        if draft.main then
            local lum = 0.299 * draft.main.R + 0.587 * draft.main.G + 0.114 * draft.main.B
            draft.isLight = lum > 0.55
        end
        tb:apply(draft, false)
        if editor and key == selected and editor:Get() ~= hex then editor:Set(hex, true) end
        return true
    end
    function session:GenerateHarmony(baseHex, mode) return themeTools.generateHarmony(baseHex, mode) end
    function session:AuditContrast() return themeTools.auditContrast(draft) end
    function session:Apply()
        if window._studio ~= self or self._revision ~= window._themeRevision then return false end
        local tokens = {}
        for _, key in ipairs(keys) do tokens[key] = toHex(draft[key]) end
        if not window._configManager:SetCustomTheme({base = original.name or "Original", tokens = tokens}) then return false end
        window._themeRevision += 1
        window._customTheme = table.clone(draft)
        tb:apply(window._customTheme, window._animations)
        close()
        return true
    end
    function session:Cancel()
        if window._studio ~= self then return end
        if self._revision == window._themeRevision then tb:apply(original, window._animations) end
        close()
    end
    local group = tab:CreateSection({Title = "Live colors", Column = "Full"})
    group:CreateDropdown({Title = "Color", Flag = "__studio_key", Options = keys, Default = selected, Persist = false,
        Callback = function(k) selected = k; if editor then editor:Set(toHex(draft[k]), true) end end})
    editor = group:CreateInput({Title = "Hex color", Flag = "__studio_value", Default = toHex(draft[selected]), Persist = false,
        Callback = function(v) if not session:SetToken(selected, v) then editor:SetError("Enter #RRGGBB") end end})
    group:CreateButton({Title = "Save palette", ButtonText = "Apply", Callback = function() session:Apply() end})
    group:CreateButton({Title = "Discard edits", ButtonText = "Cancel", Callback = function() session:Cancel() end})
    tab:Select()
    return session
end
return themeStudio
