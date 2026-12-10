--!strict
-- src/utility/layoutEngine.lua
-- Opt-in responsive breakpoints with +/-8px hysteresis and native Roblox constraint helpers

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")

local layoutEngine = {}

local HYSTERESIS_PX = 8

function layoutEngine.createBreakpointEvaluator(breakpoints: { [string]: number }?)
    local bp = breakpoints or { sm = 420, md = 680, lg = 960 }
    local ordered: { { name: string, minW: number } } = {}
    for k, v in pairs(bp) do
        if typeof(k) == "string" and typeof(v) == "number" then
            table.insert(ordered, { name = k, minW = v })
        end
    end
    table.sort(ordered, function(a, b) return a.minW < b.minW end)

    local current: string? = nil

    return function(effectiveWidth: number): string
        if #ordered == 0 then
            return "default"
        end
        if current == nil then
            local chosen = ordered[1].name
            for _, entry in ipairs(ordered) do
                if effectiveWidth >= entry.minW then
                    chosen = entry.name
                end
            end
            current = chosen
            return chosen
        end
        -- Apply hysteresis around thresholds
        local curIdx = 1
        for i, entry in ipairs(ordered) do
            if entry.name == current then
                curIdx = i
                break
            end
        end
        if curIdx < #ordered and effectiveWidth >= ordered[curIdx + 1].minW + HYSTERESIS_PX then
            current = ordered[curIdx + 1].name
        elseif curIdx > 1 and effectiveWidth < ordered[curIdx].minW - HYSTERESIS_PX then
            current = ordered[curIdx - 1].name
        end
        return current :: string
    end
end

function layoutEngine.applyConstraints(target: GuiObject, opts: { MinSize: Vector2?, MaxSize: Vector2?, AspectRatio: number? }?)
    if not target or not opts then return end
    if opts.MinSize or opts.MaxSize then
        instance.create("UISizeConstraint", {
            MinSize = opts.MinSize or Vector2.new(0, 0),
            MaxSize = opts.MaxSize or Vector2.new(math.huge, math.huge),
            Parent = target,
        })
    end
    if typeof(opts.AspectRatio) == "number" and opts.AspectRatio > 0 then
        instance.create("UIAspectRatioConstraint", {
            AspectRatio = opts.AspectRatio,
            Parent = target,
        })
    end
end

return layoutEngine
