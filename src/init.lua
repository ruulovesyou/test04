--!strict
-- src/init.lua
-- Main entry point for SubUI / FrameworkV19 (Rayfield Gen2 modular architecture)

local utility = require(script.utility)
local themes = require(script.themes)
local window = require(script.components.window)
local componentDescriptor = require(script.utility.componentDescriptor)

local SESSION_KEY = "__subui_session_guard"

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

-- Kill any previously executed SubUI instance before initializing a new one
pcall(killPreviousSession)

local SubUI: any
SubUI = {
    Version = "20.0",
    ZeroAssetFootprint = true,
    SecureMode = nil :: (boolean | string)?,
    ZeroAsset = nil :: boolean?,
    Security = utility.Security,
    Utility = utility,
    UpdateManager = utility.UpdateManager,
    UpdateUrl = utility.UpdateManager.DEFAULT_URL,
    Style = utility.Style,
    ComponentStyle = utility.ComponentStyle,
    Themes = themes,
    Icons = utility.Icons,
    _securityProfile = nil :: string?,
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
        Console = require(script.components.console),
        Popover = require(script.components.popover),
        Tooltip = require(script.components.tooltip),
        Notification = require(script.components.notification),
        RadioGroup = require(script.components.radioGroup),
        CheckboxGroup = require(script.components.checkboxGroup),
        PriorityList = require(script.components.priorityList),
        Autocomplete = require(script.components.autocomplete),
        ImageViewer = require(script.components.imageViewer),
    },
    _activeWindow = nil :: any,
    _windows = {} :: { any },
    _storageAdapter = nil :: any,
}

function SubUI:SetSecureMode(enabled: (boolean | string)?)
    self.SecureMode = enabled
    utility.Security.setSecureMode(enabled)
end

function SubUI:IsSecureMode(): boolean
    return utility.Security.isSecureMode(self.SecureMode)
end

function SubUI:SetSecurityProfile(profile: string?)
    self._securityProfile = profile
    utility.Security.setProfile(profile)
end

function SubUI:GetSecurityProfile(): string
    return utility.Security.getProfile()
end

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
    for _, win in ipairs(table.clone(self._windows)) do
        pcall(function()
            if typeof(win.Destroy) == "function" then
                win:Destroy()
            end
        end)
    end
    table.clear(self._windows)
    self._activeWindow = nil
    clearSessionHandle()
end

function SubUI:CreateWindow(props: { [string]: any }?)
    local opts = props or {}
    local win = window.new(self, opts)
    table.insert(self._windows, win)
    self._activeWindow = win
    registerSessionHandle()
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

function SubUI:_notifyVariant(variant: string, props: any)
    local p = if typeof(props) == "table" then table.clone(props) else { Content = props }
    p.Variant = variant
    return self:Notify(p)
end
function SubUI:NotifySuccess(props: any) return self:_notifyVariant("Success", props) end
function SubUI:NotifyWarning(props: any) return self:_notifyVariant("Warning", props) end
function SubUI:NotifyError(props: any) return self:_notifyVariant("Error", props) end
function SubUI:NotifyProgress(props: any) return self:_notifyVariant("Progress", props) end
function SubUI:NotifyAction(props: any) return self:_notifyVariant("Action", props) end
function SubUI:NotifyGrouped(props: any) return self:_notifyVariant("Grouped", props) end
function SubUI:NotifyParagraph(props: any) return self:_notifyVariant("Paragraph", props) end

function SubUI:RegisterComponent(desc: any): boolean
    local ok = pcall(function() componentDescriptor.register(desc) end)
    return ok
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
