--!strict
-- src/utility/init.lua
-- Barrel export for FrameworkV18 utility helpers

local instance = require(script.instance)
local signal = require(script.signal)
local runtime = require(script.runtime)
local themeBinder = require(script.themeBinder)
local registry = require(script.registry)
local drag = require(script.drag)
local icons = require(script.icons)

return {
    Instance = instance,
    Signal = signal,
    Runtime = runtime,
    ThemeBinder = themeBinder,
    Registry = registry,
    Drag = drag,
    Icons = icons,

    -- Convenience shortcuts
    create = instance.create,
    corner = instance.corner,
    padding = instance.padding,
    stroke = instance.stroke,
    list = instance.list,
    hex = instance.hex,

    getGuiParent = runtime.getGuiParent,
    tween = runtime.tween,
    newSignal = signal.new,
    newThemeBinder = themeBinder.new,
    newRegistry = registry.new,
    getIcon = icons.get,
    createIcon = icons.create,
}
