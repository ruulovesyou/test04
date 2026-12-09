# SubUI V19 Automated QA Report

- **Generated At (UTC):** 2026-12-09T08:49:37.594Z
- **Runtime:** Node v22.23.5 (win32) + Headless Luau
- **Checks:** 15 passed | 1 failed | 3 unverified (total 19)
- **Findings:** 1 confirmed defect(s) | 0 suspected issue(s) | 8 informational observation(s)

## Check Matrix

| Check | Category | Status | Details |
| :--- | :--- | :--- | :--- |
| Static Analysis (55 Luau modules) | `static_analysis` | **PASSED** | Scanned 55 files, confirmed defects=0 |
| Core Unit Suite (verify.luau) | `unit_testing` | **PASSED** | All assertions passed |
| Overlay & Theme Contract (verify-overlay-contract.ps1) | `layout_validation` | **PASSED** | All assertions passed |
| SecureMode V2 Suite (run-security.mjs) | `security_runtime` | **PASSED** | All assertions passed |
| Component & Gen2 Suite (run-components.mjs) | `interaction_testing` | **PASSED** | All assertions passed |
| Persistence & Regression Suite (run-persistence.mjs) | `persistence_validation` | **FAILED** | Exit 1 |
| Live Update Suite (verify-updates.luau) | `api_compatibility` | **PASSED** | All 6 live update groups passed |
| SecureMode V3 Zero-Trust Suite (verify-v3-zerotrust.luau) | `security_runtime` | **PASSED** | All 5 Zero-Trust groups passed |
| Performance Benchmark (run-bench.mjs) | `performance_benchmarking` | **PASSED** | All assertions passed |
| Theme Token & Contrast Regression (6 themes) | `visual_regression` | **PASSED** | Checked 6 themes x 21 tokens + WCAG contrast |
| Public Legacy & Gen2 API Compatibility | `api_compatibility` | **PASSED** | Checked root, window, and Gen2 tab APIs |
| Component Interaction Matrix (13 component groups x 3 profiles x 6 themes) | `interaction_testing` | **PASSED** | Issues=0 |
| Input Fuzzing (NaN, underflow/overflow, inverted range, XSS/long strings) | `input_fuzzing` | **PASSED** | Issues=0 |
| Layout & Multi-Viewport Positioning (320x568, 1920x1080, 3840x2160) | `layout_validation` | **PASSED** | Issues=0 |
| Stress Testing (60 cycles + 3x200 controls) | `stress_testing` | **PASSED** | Completed in 1299.39ms |
| Memory & Connection Leak Detection | `memory_leak_detection` | **PASSED** | Heap delta=18.0KB, plateau=0.0KB, leaks=0 |
| Live Roblox Client GPU Pixel-Diff Visual Regression | `visual_regression` | **UNVERIFIED** | Headless Luau runtime cannot rasterize pixels or capture GPU framebuffers; only palette tokens, contrast ratios, and layout invariants were verified. |
| Third-Party Executor Hook Parity (Live Runtime) | `security_runtime` | **UNVERIFIED** | Headless tests validate capability negotiation with mocks; live executor-specific gethui/protect_gui/cloneref behavior requires in-client execution. |
| Hardware DPI & Native TopBar GuiInset Scaling | `layout_validation` | **UNVERIFIED** | Multi-viewport bounds were verified with mocked Camera.ViewportSize and GuiService:GetGuiInset(); physical high-DPI displays require live client testing. |

## Performance Benchmarks

| Profile | Init (ms) | Init p95 (ms) | 100 Controls (ms) | 6 Themes (ms) | Destroy (ms) | 50-Cycle Heap Delta (KB) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Standard | 7.888 | 11.881 | 105.164 | 37.916 | 15.612 | -3 |
| Balanced | 7.279 | 11.616 | 87.405 | 30.558 | 13.953 | -3 |
| Strict | 6.563 | 10.87 | 104.883 | 31.148 | 13.566 | -3 |

- **60-Cycle + 200-Control Stress:** 1299.39 ms | **Heap Delta:** 18 KB

## Confirmed Defects

### QA-001 [CRITICAL] Suite failed: Persistence & Regression Suite (run-persistence.mjs)
- **Classification:** Confirmed Defect
- **Component / Location:** `Persistence & Regression Suite (run-persistence.mjs)` — `tests/verify-persistence.luau:1`
- **Confidence:** high
- **Reproduction Steps:** Run: C:\Users\ttagu\AppData\Local\Programs\nodejs\node.exe C:\dev\Dev\Projec\GUI\SUb UI\tests\run-persistence.mjs
- **Expected:** Exit code 0 with all assertions passing
- **Actual:** Exit code 1: [7/7] Testing storage failure preserves dirty state without silent loss...
- **Evidence:** ` Interactable, lifecycle)...
[9/9] Testing R6-R7 regressions (Settings switch sync, Delete error, edge cases, extraProps, Status Set)...
[10/10] Testing redesigned Configs UI, CreateModal, Autoload, Export, Refresh, Empty State...

C:/Users/ttagu/AppData/Local/Temp/subui-persist-9072-1796806163684.luau:27109: ASSERT FAILED [RenameConfig Beta -> Gamma succeeds]: got false, expected true
stacktrace:
[C] function error
C:/Users/ttagu/AppData/Local/Temp/subui-persist-9072-1796806163684.luau:26626 function assertEq
C:/Users/ttagu/AppData/Local/Temp/subui-persist-9072-1796806163684.luau:27109`
- **Recommended Fix:** Investigate failing assertion in tests/verify-persistence.luau

## Suspected Issues

_None detected._

## Informational Maintainability Observations

### QA-002 [INFO] Large module (903 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `colorpicker` — `src/components/colorpicker.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/colorpicker.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 903 lines
- **Evidence:** `src/components/colorpicker.lua has 903 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-003 [INFO] Large module (925 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `dropdown` — `src/components/dropdown.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/dropdown.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 925 lines
- **Evidence:** `src/components/dropdown.lua has 925 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-004 [INFO] Large module (1978 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `popover` — `src/components/popover.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/popover.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1978 lines
- **Evidence:** `src/components/popover.lua has 1978 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-005 [INFO] Large module (1487 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `settingsModal` — `src/components/settingsModal.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/settingsModal.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1487 lines
- **Evidence:** `src/components/settingsModal.lua has 1487 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-006 [INFO] Large module (2170 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `window` — `src/components/window.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/window.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 2170 lines
- **Evidence:** `src/components/window.lua has 2170 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-007 [INFO] Large module (981 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `componentStyle` — `src/utility/componentStyle.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/componentStyle.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 981 lines
- **Evidence:** `src/utility/componentStyle.lua has 981 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-008 [INFO] Large module (1211 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `configManager` — `src/utility/configManager.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/configManager.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1211 lines
- **Evidence:** `src/utility/configManager.lua has 1211 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-009 [INFO] Large module (1793 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `security` — `src/utility/security.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/security.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1793 lines
- **Evidence:** `src/utility/security.lua has 1793 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring
