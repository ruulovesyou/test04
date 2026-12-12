--!strict
-- src/utility/units.lua
-- Canonical unit conversion and formatting shared by Input and Slider

local units = {}

export type UnitDef = {
    Suffix: string,
    Factor: number,
    Label: string?,
}

function units.findCanonical(defs: { UnitDef }?): UnitDef?
    if typeof(defs) ~= "table" then return nil end
    for _, u in ipairs(defs) do
        if typeof(u) == "table" and u.Factor == 1 then
            return u
        end
    end
    return defs[1]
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
        local factor = if canon and typeof(canon.Factor) == "number" and canon.Factor > 0 then canon.Factor else 1
        return true, n * factor, nil
    end
    for _, u in ipairs(defs) do
        if typeof(u) == "table" and u.Suffix == suffix then
            if typeof(u.Factor) ~= "number" or u.Factor <= 0 or u.Factor ~= u.Factor then
                return false, nil, "invalid_unit_factor"
            end
            return true, n * u.Factor, nil
        end
    end
    return false, nil, "unknown_unit_suffix"
end

function units.format(canonicalVal: number, defs: { UnitDef }, targetSuffix: string?, precision: number?): string
    local chosen: UnitDef? = nil
    if targetSuffix then
        for _, u in ipairs(defs) do
            if u.Suffix == targetSuffix then
                chosen = u
                break
            end
        end
    end
    chosen = chosen or units.findCanonical(defs)
    local factor = if chosen and typeof(chosen.Factor) == "number" and chosen.Factor > 0 then chosen.Factor else 1
    local suf = if chosen and chosen.Suffix then chosen.Suffix else ""
    local display = canonicalVal / factor
    if typeof(precision) == "number" and precision > 0 then
        display = math.round(display / precision) * precision
    end
    return tostring(display) .. suf
end

return units
