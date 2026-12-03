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
    _storageAdapter = nil :: any,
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

function SubUI:SetStorageAdapter(adapter: any)
    self._storageAdapter = adapter
end

function SubUI:SaveConfig(filename: string?): boolean
    if not self._activeWindow then
        return false
    end
    local cm = self._activeWindow._configManager
    if cm then
        local ok, err
        if filename and filename ~= "" then
            ok, err = cm:ExportToFile(filename)
        else
            ok, err = cm:SaveNow(true)
        end
        if ok then
            self:Notify("Configuration saved" .. (if filename then (": " .. tostring(filename)) else ""))
        elseif not cm:IsPersistent() then
            self:Notify("Filesystem unavailable; config kept in memory.")
        else
            self:Notify("Save failed: " .. tostring(err or "unknown error"))
        end
        return ok
    end
    return false
end

function SubUI:LoadConfig(filename: string?): boolean
    if not self._activeWindow then
        return false
    end
    local cm = self._activeWindow._configManager
    if cm then
        local ok, err
        if filename and filename ~= "" then
            ok, err = cm:ImportFromFile(filename)
        else
            ok, err = cm:ReloadProfile()
        end
        if ok then
            self:Notify("Configuration loaded" .. (if filename then (": " .. tostring(filename)) else ""))
        else
            self:Notify("Load failed: " .. tostring(err or "not found"))
        end
        return ok
    end
    return false
end

return SubUI
