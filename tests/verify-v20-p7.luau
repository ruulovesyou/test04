-- tests/verify-v20-p7.luau
-- SubUI V20 Phase 7 verification: Theme Studio, Color Harmony Generator, Theme Contrast Auditor

local SubUI = require("./dist/SubUI")

local function assertEq(a, b, msg)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", tostring(msg), tostring(b), tostring(a)))
    end
end

local win = SubUI:CreateWindow({ Name = "V20 P7 Test", Theme = "Obsidian" })
local studio = win:OpenThemeStudio()
assert(studio ~= nil, "OpenThemeStudio returns session")

local harm = studio:GenerateHarmony("#4A90E2", "complementary")
assert(typeof(harm.accent) == "string" and string.sub(harm.accent, 1, 1) == "#", "harmony returns hex")

local audit = studio:AuditContrast()
assert(typeof(audit.issues) == "table", "contrast audit returns issues table")

studio:Apply()
assert(win._customTheme ~= nil, "Apply persists customTheme to window")
studio:Cancel()
win:Destroy()
print("ALL P7 VERIFICATION CHECKS PASSED!")
