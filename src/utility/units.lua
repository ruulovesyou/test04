--!strict
-- src/utility/units.lua
-- Canonical unit conversion and formatting shared by Input and Slider

local units = {}

export type UnitDef = {
    Suffix: string,
    Factor: number,
    Label: string?,
}

local function finite(n: any): boolean
    return typeof(n) == "number" and n > -math.huge and n < math.huge
end

local function valid(def: any): boolean
    return typeof(def) == "table" and typeof(def.Suffix) == "string" and finite(def.Factor) and def.Factor > 0
end

local function convert(n: number, factor: number): (boolean, number?, string?)
    local value = n * factor
    if not finite(value) then return false, nil, "non_finite_conversion" end
    return true, value, nil
end

function units.findCanonical(defs: { UnitDef }?): UnitDef?
    if typeof(defs) ~= "table" then return nil end
    local first = nil
    for _, u in ipairs(defs) do
        if valid(u) then
            if u.Factor == 1 then return u end
            first = first or u
        end
    end
    return first
end

function units.parse(raw: string, defs: { UnitDef }): (boolean, number?, string?)
    if typeof(raw) ~= "string" then
        return false, nil, "expected_string"
    end
    local trimmed = string.match(raw, "^%s*(.-)%s*$") or ""
    if trimmed == "" then
        return false, nil, "empty_input"
    end
    local numStr, suffix = string.match(trimmed, "^([%+%-]?%d*%.?%d+[eE]?[%+%-]?%d*)%s*(.*)$")
    if not numStr then
        return false, nil, "invalid_number"
    end
    local n = tonumber(numStr)
    if n == nil or n ~= n or n == math.huge or n == -math.huge then
        return false, nil, "non_finite_number"
    end
    if suffix == nil or suffix == "" then
        local canon = units.findCanonical(defs)
        if not canon and #defs > 0 then return false, nil, "invalid_unit_factor" end
        return convert(n, if canon then canon.Factor else 1)
    end
    for _, u in ipairs(defs) do
        if typeof(u) == "table" and u.Suffix == suffix then
            if not valid(u) then
                return false, nil, "invalid_unit_factor"
            end
            return convert(n, u.Factor)
        end
    end
    return false, nil, "unknown_unit_suffix"
end

function units.format(canonicalVal: number, defs: { UnitDef }, targetSuffix: string?, precision: number?): string
    local chosen: UnitDef? = nil
    if targetSuffix then
        for _, u in ipairs(defs) do
            if valid(u) and u.Suffix == targetSuffix then
                chosen = u
                break
            end
        end
    end
    chosen = chosen or units.findCanonical(defs)
    local factor = if chosen then chosen.Factor else 1
    local suf = if chosen and chosen.Suffix then chosen.Suffix else ""
    local display = canonicalVal / factor
    if not finite(display) then return tostring(canonicalVal) end
    if finite(precision) and precision > 0 and finite(display / precision) then
        local rounded = math.round(display / precision) * precision
        if finite(rounded) then display = rounded end
    end
    return tostring(display) .. suf
end

return units
