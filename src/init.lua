--!strict
-- src/init.lua
-- Main entry point for SubUI / FrameworkV19 (Rayfield Gen2 modular architecture)

local utility = require(script.utility)
local componentDescriptor = require(script.utility.componentDescriptor)
local themes = require(script.themes)
local window = require(script.components.navigation.window)

local SESSION_KEY = "__s_sg_v2_4a8e"

local function isWritableTable(tbl: any): boolean
    if typeof(tbl) ~= "table" then
        return false
    end
    local okFrozen, frozen = pcall(function()
        return typeof(table.isfrozen) == "function" and table.isfrozen(tbl)
    end)
    return not (okFrozen and frozen == true)
end

local function getSharedSessionEnv(): { [any]: any }?
    local okGenv, genv = pcall(function()
        local g = (getgenv :: any)
        return if typeof(g) == "function" then g() else nil
    end)
    if okGenv and isWritableTable(genv) then
        return genv
    end
    if isWritableTable(_G) then
        return _G
    end
    return nil
end

local function killPreviousSession()
    local env = getSharedSessionEnv()
    if not env then return end
    local prev = env[SESSION_KEY]
    if typeof(prev) == "table" and typeof(prev.destroy) == "function" then
        pcall(prev.destroy)
    elseif typeof(prev) == "function" then
        pcall(prev)
    end
    pcall(function() env[SESSION_KEY] = nil end)
end

-- Session ownership is managed per SingletonKey via security.prepareSlot / commitSlot in window.new.

local SubUI: any
SubUI = {
    ClearProperty = require(script.api.schemas).Clear,
    Version = "20.3",
    ZeroAssetFootprint = true,
    ZeroAsset = true :: boolean?,
    Security = utility.Security,
    Utility = utility,
    UpdateManager = utility.UpdateManager,
    UpdateUrl = utility.UpdateManager.DEFAULT_URL,
    Style = utility.Style,
    ComponentStyle = utility.ComponentStyle,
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
            return SubUI:Notify(props)
        end,
    },
    Components = {
        Window = window,
        Tab = require(script.components.navigation.tab),
        FavoritesView = require(script.components.navigation.favoritesView),
        SearchPortal = require(script.components.navigation.searchPortal),
        Group = require(script.components.layout.group),
        Container = require(script.components.layout.container),
        Toggle = require(script.components.selection.toggle),
        Checkbox = require(script.components.selection.checkbox),
        CheckboxGroup = require(script.components.selection.checkboxGroup),
        RadioGroup = require(script.components.selection.radioGroup),
        Segmented = require(script.components.selection.segmented),
        Input = require(script.components.inputs.input),
        Autocomplete = require(script.components.inputs.autocomplete),
        TagInput = require(script.components.inputs.tagInput),
        Display = require(script.components.display.display),
        ImageViewer = require(script.components.display.imageViewer),
        ReviewTools = require(script.components.display.reviewTools),
        Slider = require(script.components.numeric.slider),
        DualSlider = require(script.components.numeric.dualSlider),
        Dropdown = require(script.components.selection.dropdown),
        ColorPicker = require(script.components.inputs.colorpicker),
        Keybind = require(script.components.inputs.keybind),
        Button = require(script.components.actions.button),
        Paragraph = require(script.components.display.paragraph),
        Console = require(script.components.display.console),
        Popover = require(script.components.feedback.popover),
        Tooltip = require(script.components.feedback.tooltip),
        Notification = require(script.components.feedback.notification),
        ComponentSettings = require(script.components.settings.componentSettings),
        SettingsModal = require(script.components.settings.settingsModal),
        ThemeStudio = require(script.components.settings.themeStudio),
        UpdatesModal = require(script.components.settings.updatesModal),
    },
    _activeWindow = nil :: any,
    _windows = {} :: { any },
    _storageAdapter = nil :: any,
}

function SubUI:SetZeroAsset(enabled: boolean?)
    self.ZeroAsset = enabled
    utility.Security.setZeroAsset(enabled)
end

function SubUI:IsZeroAsset(): boolean
    return utility.Security.isZeroAsset(self.ZeroAsset)
end

function SubUI:ProbeSecurityCapabilities(forceRefresh: boolean?): { [string]: any }
    return utility.Security.probeCapabilities(forceRefresh)
end

function SubUI:GetSecurityDiagnostics(win: any?): { [string]: any }
    local targetWin = win or self._activeWindow
    if targetWin and typeof(targetWin.GetSecurityDiagnostics) == "function" then
        return targetWin:GetSecurityDiagnostics()
    end
    return utility.Security.getDiagnostics(nil)
end

local _sessionHandle: { destroy: () -> () }? = nil

local function registerSessionHandle()
    local env = getSharedSessionEnv()
    if not env then return end
    if not _sessionHandle then
        _sessionHandle = {
            destroy = function()
                SubUI:Destroy()
            end,
        }
    end
    env[SESSION_KEY] = _sessionHandle
end

local function clearSessionHandle()
    local env = getSharedSessionEnv()
    if env and _sessionHandle and env[SESSION_KEY] == _sessionHandle then
        env[SESSION_KEY] = nil
    end
end

function SubUI:Destroy()
    local failures = {}
    for i, win in ipairs(table.clone(self._windows)) do
        local ok, result, stages = pcall(function() return win:Destroy() end)
        if not ok or result == false then
            table.insert(failures, { index = i, stages = if ok then stages else { "window" } })
        else
            self:_unregisterWindow(win)
        end
    end
    if #self._windows == 0 then clearSessionHandle() end
    return #failures == 0, failures
end

function SubUI:CreateWindow(props: { [string]: any }?)
    local opts = props or {}
    local win = window.new(self, opts)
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
    if #self._windows == 0 then
        clearSessionHandle()
    end
end

function SubUI:Notify(props: any)
    if self._activeWindow then
        return self._activeWindow:Notify(props)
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

function SubUI:SetGlobalStyle(tokens: { [string]: any }?)
    utility.ComponentStyle.setGlobal(tokens)
end

function SubUI:GetGlobalStyle(): { [string]: any }
    return utility.ComponentStyle.getGlobal()
end

function SubUI:SetComponentStyle(componentName: string, overrides: { [string]: any }?)
    utility.ComponentStyle.setComponent(componentName, overrides)
end

function SubUI:GetComponentStyle(componentName: string): { [string]: any }
    return utility.ComponentStyle.getComponent(componentName)
end

function SubUI:RegisterStyle(name: string, styleDef: { [string]: any }?)
    utility.ComponentStyle.registerStyle(name, styleDef)
end

function SubUI:GetStyle(name: string): { [string]: any }?
    return utility.ComponentStyle.getStyle(name)
end

function SubUI:RegisterComponent(desc: any): (boolean, string?)
    return componentDescriptor.register(desc)
end

function SubUI:CreateModal(options: { [string]: any })
    if self._activeWindow then
        return self._activeWindow:CreateModal(options)
    end
    return nil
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
            if not cm:IsPersistent() then
                self:Notify("Session snapshot saved (persistent disk storage unavailable)")
            else
                self:Notify("Configuration saved" .. (if filename then (": " .. tostring(filename)) else ""))
            end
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

-- Trigger asynchronous non-blocking live update check on initialization
pcall(function()
    utility.UpdateManager.init(SubUI.Version)
end)

return SubUI
