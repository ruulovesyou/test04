--!strict
-- src/utility/init.lua
-- Barrel export for FrameworkV19 utility helpers

local instance = require(script.instance)
local signal = require(script.signal)
local security = require(script.security)
local runtime = require(script.runtime)
local themeBinder = require(script.themeBinder)
local registry = require(script.registry)
local drag = require(script.drag)
local icons = require(script.icons)
local style = require(script.style)
local positionEngine = require(script.positionEngine)
local motionEngine = require(script.motionEngine)
local lifecycle = require(script.lifecycle)
local storage = require(script.storage)
local configManager = require(script.configManager)
local componentStyle = require(script.componentStyle)
local componentRow = require(script.componentRow)
local updateManager = require(script.updateManager)
local trustEngine = require(script.trustEngine)
local integrityEngine = require(script.integrityEngine)
local networkGuardian = require(script.networkGuardian)
local storageGuardian = require(script.storageGuardian)

return {
    Instance = instance,
    Signal = signal,
    Security = security,
    Runtime = runtime,
    ThemeBinder = themeBinder,
    Registry = registry,
    Drag = drag,
    Icons = icons,
    Style = style,
    ComponentStyle = componentStyle,
    ComponentRow = componentRow,
    PositionEngine = positionEngine,
    MotionEngine = motionEngine,
    Lifecycle = lifecycle,
    Storage = storage,
    ConfigManager = configManager,
    UpdateManager = updateManager,
    TrustEngine = trustEngine,
    IntegrityEngine = integrityEngine,
    NetworkGuardian = networkGuardian,
    StorageGuardian = storageGuardian,

    -- Convenience shortcuts
    create = instance.create,
    corner = instance.corner,
    padding = instance.padding,
    stroke = instance.stroke,
    list = instance.list,
    hex = instance.hex,

    getGuiParent = runtime.getGuiParent,
    getViewportSize = runtime.getViewportSize,
    escapeRichText = runtime.escapeRichText,
    tween = runtime.tween,
    newSignal = signal.new,
    newThemeBinder = themeBinder.new,
    newRegistry = registry.new,
    newLifecycle = lifecycle.new,
    getIcon = icons.get,
    createIcon = icons.create,
}
