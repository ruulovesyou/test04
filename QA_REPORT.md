# SubUI V19 Automated QA Report

- **Generated At (UTC):** 2026-12-09T16:41:16.877Z
- **Runtime:** Node v22.23.5 (win32) + Headless Luau
- **Checks:** 2 passed | 8 failed | 3 unverified (total 13)
- **Findings:** 8 confirmed defect(s) | 0 suspected issue(s) | 8 informational observation(s)

## Check Matrix

| Check | Category | Status | Details |
| :--- | :--- | :--- | :--- |
| Static Analysis (55 Luau modules) | `static_analysis` | **PASSED** | Scanned 55 files, confirmed defects=0 |
| Core Unit Suite (verify.luau) | `unit_testing` | **FAILED** | Exit null |
| Overlay & Theme Contract (verify-overlay-contract.ps1) | `layout_validation` | **PASSED** | All assertions passed |
| SecureMode V2 Suite (run-security.mjs) | `security_runtime` | **FAILED** | Exit 1 |
| Component & Gen2 Suite (run-components.mjs) | `interaction_testing` | **FAILED** | Exit 1 |
| Persistence & Regression Suite (run-persistence.mjs) | `persistence_validation` | **FAILED** | Exit 1 |
| Live Update Suite (verify-updates.luau) | `api_compatibility` | **FAILED** | Exit null |
| SecureMode V3 Zero-Trust Suite (verify-v3-zerotrust.luau) | `security_runtime` | **FAILED** | Exit null |
| Performance Benchmark (run-bench.mjs) | `performance_benchmarking` | **FAILED** | Exit 1 |
| Deep QA Probe (verify-qa.luau) | `interaction_testing` | **FAILED** | Probe crashed |
| Live Roblox Client GPU Pixel-Diff Visual Regression | `visual_regression` | **UNVERIFIED** | Headless Luau runtime cannot rasterize pixels or capture GPU framebuffers; only palette tokens, contrast ratios, and layout invariants were verified. |
| Third-Party Executor Hook Parity (Live Runtime) | `security_runtime` | **UNVERIFIED** | Headless tests validate capability negotiation with mocks; live executor-specific gethui/protect_gui/cloneref behavior requires in-client execution. |
| Hardware DPI & Native TopBar GuiInset Scaling | `layout_validation` | **UNVERIFIED** | Multi-viewport bounds were verified with mocked Camera.ViewportSize and GuiService:GetGuiInset(); physical high-DPI displays require live client testing. |

## Confirmed Defects

### QA-001 [CRITICAL] Suite failed: Performance Benchmark (run-bench.mjs)
- **Classification:** Confirmed Defect
- **Component / Location:** `Performance Benchmark (run-bench.mjs)` — `tests/bench-security.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run: C:\Users\ttagu\AppData\Local\Programs\nodejs\node.exe C:\dev\Dev\Projec\GUI\SUb UI\tests\run-bench.mjs
- **Expected:** Exit code 0 with all assertions passing
- **Actual:** Exit code 1: spawnSync luau ENOENT
- **Evidence:** `spawnSync luau ENOENT`
- **Recommended Fix:** Investigate failing assertion in tests/bench-security.luau

### QA-002 [CRITICAL] Suite failed: Component & Gen2 Suite (run-components.mjs)
- **Classification:** Confirmed Defect
- **Component / Location:** `Component & Gen2 Suite (run-components.mjs)` — `tests/verify-components.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run: C:\Users\ttagu\AppData\Local\Programs\nodejs\node.exe C:\dev\Dev\Projec\GUI\SUb UI\tests\run-components.mjs
- **Expected:** Exit code 0 with all assertions passing
- **Actual:** Exit code 1: spawnSync luau ENOENT
- **Evidence:** `spawnSync luau ENOENT`
- **Recommended Fix:** Investigate failing assertion in tests/verify-components.luau

### QA-003 [CRITICAL] Suite failed: Persistence & Regression Suite (run-persistence.mjs)
- **Classification:** Confirmed Defect
- **Component / Location:** `Persistence & Regression Suite (run-persistence.mjs)` — `tests/verify-persistence.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run: C:\Users\ttagu\AppData\Local\Programs\nodejs\node.exe C:\dev\Dev\Projec\GUI\SUb UI\tests\run-persistence.mjs
- **Expected:** Exit code 0 with all assertions passing
- **Actual:** Exit code 1: spawnSync luau ENOENT
- **Evidence:** `spawnSync luau ENOENT`
- **Recommended Fix:** Investigate failing assertion in tests/verify-persistence.luau

### QA-004 [CRITICAL] Deep QA probe crashed before emitting structured results
- **Classification:** Confirmed Defect
- **Component / Location:** `QAProbe` — `tests/verify-qa.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run node tests/run-qa.mjs
- **Expected:** QA_PROBE_JSON output with exit code 0
- **Actual:** Exit error
- **Evidence:** ``
- **Recommended Fix:** Inspect Luau stacktrace in tests/verify-qa.luau output

### QA-005 [CRITICAL] Suite failed: SecureMode V2 Suite (run-security.mjs)
- **Classification:** Confirmed Defect
- **Component / Location:** `SecureMode V2 Suite (run-security.mjs)` — `tests/verify-security.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run: C:\Users\ttagu\AppData\Local\Programs\nodejs\node.exe C:\dev\Dev\Projec\GUI\SUb UI\tests\run-security.mjs
- **Expected:** Exit code 0 with all assertions passing
- **Actual:** Exit code 1: spawnSync luau ENOENT
- **Evidence:** `spawnSync luau ENOENT`
- **Recommended Fix:** Investigate failing assertion in tests/verify-security.luau

### QA-006 [CRITICAL] Live Update regression suite failed
- **Classification:** Confirmed Defect
- **Component / Location:** `UpdateManager` — `tests/verify-updates.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run node tests/run-qa.mjs
- **Expected:** Exit code 0
- **Actual:** Exit error
- **Evidence:** `
`
- **Recommended Fix:** Inspect failing assertion in tests/verify-updates.luau

### QA-007 [CRITICAL] SecureMode V3 Zero-Trust suite failed
- **Classification:** Confirmed Defect
- **Component / Location:** `SecureModeV3` — `tests/verify-v3-zerotrust.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run node tests/run-qa.mjs
- **Expected:** Exit code 0
- **Actual:** Exit error
- **Evidence:** `
`
- **Recommended Fix:** Inspect failing assertion in tests/verify-v3-zerotrust.luau

### QA-008 [CRITICAL] Suite failed: Core Unit Suite (verify.luau)
- **Classification:** Confirmed Defect
- **Component / Location:** `Core Unit Suite (verify.luau)` — `tests/verify.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run: luau C:\dev\Dev\Projec\GUI\SUb UI\tests\verify.luau
- **Expected:** Exit code 0 with all assertions passing
- **Actual:** Exit code error: 
- **Evidence:** ``
- **Recommended Fix:** Investigate failing assertion in tests/verify.luau

## Suspected Issues

_None detected._

## Informational Maintainability Observations

### QA-009 [INFO] Large module (903 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `colorpicker` — `src/components/colorpicker.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/colorpicker.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 903 lines
- **Evidence:** `src/components/colorpicker.lua has 903 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-010 [INFO] Large module (925 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `dropdown` — `src/components/dropdown.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/dropdown.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 925 lines
- **Evidence:** `src/components/dropdown.lua has 925 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-011 [INFO] Large module (1978 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `popover` — `src/components/popover.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/popover.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1978 lines
- **Evidence:** `src/components/popover.lua has 1978 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-012 [INFO] Large module (1487 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `settingsModal` — `src/components/settingsModal.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/settingsModal.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1487 lines
- **Evidence:** `src/components/settingsModal.lua has 1487 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-013 [INFO] Large module (2139 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `window` — `src/components/window.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/window.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 2139 lines
- **Evidence:** `src/components/window.lua has 2139 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-014 [INFO] Large module (981 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `componentStyle` — `src/utility/componentStyle.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/componentStyle.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 981 lines
- **Evidence:** `src/utility/componentStyle.lua has 981 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-015 [INFO] Large module (1225 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `configManager` — `src/utility/configManager.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/configManager.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1225 lines
- **Evidence:** `src/utility/configManager.lua has 1225 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-016 [INFO] Large module (1793 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `security` — `src/utility/security.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/security.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1793 lines
- **Evidence:** `src/utility/security.lua has 1793 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring
