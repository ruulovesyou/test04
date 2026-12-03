--!strict
-- src/init.lua
-- Main entry point for SubUI / FrameworkV19 (Rayfield Gen2 modular architecture)

local utility = require(script.utility)
local themes = require(script.themes)
local window = require(script.components.window)

local SubUI: any
SubUI = {
    Version = "19.0",
    Utility = utility,
    Style = utility.Style,
    Themes = themes,
    Icons = utility.Icons,
    Scale = {
        Window = nil, -- nil = automatic PC/Mobile responsive scale
        Auto = nil,
        Compact = 0.85,
        Standard = 1.0,
        Large = 1.15,
    },
    Notifier = {
        new = function(props: any)
            SubUI:Notify(props)
        end,
    },
    Components = {
        Window = window,
        Tab = require(script.components.tab),
        Group = require(script.components.group),
        Toggle = require(script.components.toggle),
        Checkbox = require(script.components.checkbox),
        Segmented = require(script.components.segmented),
        Input = require(script.components.input),
        Display = require(script.components.display),
        Slider = require(script.components.slider),
        DualSlider = require(script.components.dualSlider),
        Dropdown = require(script.components.dropdown),
        ColorPicker = require(script.components.colorpicker),
        Keybind = require(script.components.keybind),
        Button = require(script.components.button),
        Paragraph = require(script.components.paragraph),
        Popover = require(script.components.popover),
        Tooltip = require(script.components.tooltip),
        Notification = require(script.components.notification),
    },
    _activeWindow = nil :: any,
    _windows = {} :: { any },
}

local function serializeSnapshot(snap: { [string]: any }): { [string]: any }
    local out = {}
    for k, v in pairs(snap) do
        if typeof(v) == "Color3" then
            local r = math.clamp(math.round(v.R * 255), 0, 255)
            local g = math.clamp(math.round(v.G * 255), 0, 255)
            local b = math.clamp(math.round(v.B * 255), 0, 255)
            out[k] = { __type = "Color3", hex = string.format("#%02x%02x%02x", r, g, b) }
        else
            out[k] = v
        end
    end
    return out
end

local function deserializeSnapshot(data: { [string]: any }): { [string]: any }
    local out = {}
    for k, v in pairs(data) do
        if typeof(v) == "table" and v.__type == "Color3" and typeof(v.hex) == "string" then
            out[k] = utility.hex(v.hex)
        else
            out[k] = v
        end
    end
    return out
end

function SubUI:CreateWindow(props: { [string]: any }?)
    local win = window.new(self, props or {})
    table.insert(self._windows, win)
    self._activeWindow = win
    return win
end

function SubUI:_unregisterWindow(win: any)
    for i = #self._windows, 1, -1 do
        if self._windows[i] == win then
            table.remove(self._windows, i)
        end
    end
    if self._activeWindow == win then
        self._activeWindow = self._windows[#self._windows]
    end
end

function SubUI:Notify(props: any)
    if self._activeWindow then
        self._activeWindow:Notify(props)
    end
end

function SubUI:SetFlag(flag: string, value: any): any
    if self._activeWindow then
        return self._activeWindow:Set(flag, value)
    end
    return nil
end

function SubUI:GetFlag(flag: string): any
    if self._activeWindow then
        return self._activeWindow:Get(flag)
    end
    return nil
end

function SubUI:SaveConfig(filename: string): boolean
    if not self._activeWindow then
        return false
    end
    local writeFileFn = (getfenv() :: any)["writefile"]
    local http = utility.Runtime.HttpService
    if typeof(writeFileFn) ~= "function" or not http then
        self:Notify("Filesystem unavailable; config kept in memory.")
        return false
    end
    local encoded = http:JSONEncode(serializeSnapshot(self._activeWindow:Snapshot()))
    local ok = pcall(writeFileFn, filename, encoded)
    if ok then
        self:Notify("Configuration saved: " .. filename)
    end
    return ok
end

function SubUI:LoadConfig(filename: string): boolean
    if not self._activeWindow then
        return false
    end
    local readFileFn = (getfenv() :: any)["readfile"]
    local isFileFn = (getfenv() :: any)["isfile"]
    local http = utility.Runtime.HttpService
    if typeof(readFileFn) ~= "function" or not http then
        self:Notify("Filesystem unavailable.")
        return false
    end
    if typeof(isFileFn) == "function" and not isFileFn(filename) then
        self:Notify("Config file not found: " .. filename)
        return false
    end
    local ok, raw = pcall(readFileFn, filename)
    if not ok or typeof(raw) ~= "string" then
        return false
    end
    local decodedOk, data = pcall(function()
        return http:JSONDecode(raw)
    end)
    if decodedOk and typeof(data) == "table" then
        self._activeWindow:Restore(deserializeSnapshot(data))
        self:Notify("Configuration loaded: " .. filename)
        return true
    end
    return false
end

return SubUI
