-- Pure allocation checks for the existing Luau module environment.
local layout = require("../src/utility/layoutEngine")
local function item(weight, width, minimum, maximum)
    return {weight = weight, width = width, min = minimum or 100, max = maximum or math.huge}
end
local function check(children, width, expected)
    local actual = layout.allocateLine(children, width, 6)
    assert(#actual == #expected)
    for i, value in ipairs(expected) do
        assert(math.abs(actual[i] - value) < 0.001, "unexpected allocation at " .. i)
    end
end
check({}, 0, {})
check({item(1)}, 500, {500})
check({item(1), item(1)}, 606, {300, 300})
check({item(1), item(1), item(1)}, 612, {200, 200, 200})
check({item(3), item(2)}, 506, {300, 200})
check({item(1, 160), item(1), item(2)}, 622, {160, 150, 300})
check({item(1, nil, 250), item(2)}, 506, {250, 250})
check({item(1, nil, 100, 150), item(1)}, 506, {150, 350})
check({item(1), item(1)}, 106, {50, 50})
