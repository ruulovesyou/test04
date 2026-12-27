# SubUI V20.5 Automated QA Report

- **Generated At (UTC):** 2026-12-27T07:14:05.082Z
- **Runtime:** Node v26.15.1 (win32) + Headless Luau
- **Checks:** 23 passed | 0 failed | 0 blocked | 4 unverified (total 27)
- **Findings:** 0 confirmed defect(s) | 0 suspected issue(s) | 8 informational observation(s)

## Check Matrix

| Check | Category | Status | Details |
| :--- | :--- | :--- | :--- |
| Static Analysis (74 Luau modules) | `static_analysis` | **PASSED** | Scanned 74 files, confirmed defects=0 |
| Core Unit Suite (verify.luau) | `unit_testing` | **PASSED** | node.exe tests\run-fixture.mjs core (exit 0) |
| Overlay & Theme Contract (verify-overlay-contract.ps1) | `layout_validation` | **PASSED** | powershell -ExecutionPolicy Bypass -File tests\verify-overlay-contract.ps1 (exit 0) |
| SecureMode V2 Suite (run-security.mjs) | `security_runtime` | **PASSED** | node.exe tests\run-security.mjs (exit 0) |
| Component & Gen2 Suite (run-components.mjs) | `interaction_testing` | **PASSED** | node.exe tests\run-components.mjs (exit 0) |
| Persistence & Regression Suite (run-persistence.mjs) | `persistence_validation` | **PASSED** | node.exe tests\run-persistence.mjs (exit 0) |
| Live Update Suite (verify-updates.luau) | `api_compatibility` | **PASSED** | All 6 live update groups passed |
| SecureMode V3 Zero-Trust Suite (verify-v3-zerotrust.luau) | `security_runtime` | **PASSED** | All 5 Zero-Trust groups passed |
| Performance Benchmark (run-bench.mjs) | `performance_benchmarking` | **PASSED** | node.exe tests\run-bench.mjs (exit 0) |
| Theme Token & Contrast Regression (6 themes) | `visual_regression` | **PASSED** | Checked 6 themes x 21 tokens + WCAG contrast |
| Public Legacy & Gen2 API Compatibility | `api_compatibility` | **PASSED** | Checked root, window, and Gen2 tab APIs |
| Component Interaction Matrix (13 component groups x 3 profiles x 6 themes) | `interaction_testing` | **PASSED** | Issues=0 |
| Input Fuzzing (NaN, underflow/overflow, inverted range, XSS/long strings) | `input_fuzzing` | **PASSED** | Issues=0 |
| Layout & Multi-Viewport Positioning (320x568, 1920x1080, 3840x2160) | `layout_validation` | **PASSED** | Issues=0 |
| Stress Testing (60 cycles + 3x200 controls) | `stress_testing` | **PASSED** | Completed in 11321.87ms |
| Memory & Connection Leak Detection | `memory_leak_detection` | **PASSED** | Heap delta=67.0KB, plateau=0.0KB, leaks=0 |
| Dependency graph | `integration` | **PASSED** | node.exe tests/verify-bundle.mjs (exit 0) |
| Hash and version parity | `integration` | **PASSED** | node.exe bundle.mjs --check (exit 0) |
| V20 headless features (8 suites) | `integration` | **PASSED** | node.exe tests/run-v20.mjs 1 2 3 4 5 6 7 8 (exit 0) |
| Recovery and example | `integration` | **PASSED** | node.exe tests/run-recovery.mjs (exit 0) |
| Guide examples and source index | `integration` | **PASSED** | node.exe tests/check-docs.mjs (exit 0) |
| Standalone showcase execution | `integration` | **PASSED** | node.exe tests/run-standalone.mjs (exit 0) |
| Luau syntax | `integration` | **PASSED** | node.exe tests/check-syntax.mjs (exit 0) |
| Live graphical rendering and native input | `visual_regression` | **UNVERIFIED** | Requires a graphical Roblox client. Mock input is scoped to the headless harness. |
| Live Roblox Client GPU Pixel-Diff Visual Regression | `visual_regression` | **UNVERIFIED** | Headless Luau runtime cannot rasterize pixels or capture GPU framebuffers; only palette tokens, contrast ratios, and layout invariants were verified. |
| Third-Party Executor Hook Parity (Live Runtime) | `security_runtime` | **UNVERIFIED** | Headless tests validate capability negotiation with mocks; live executor-specific gethui/protect_gui/cloneref behavior requires in-client execution. |
| Hardware DPI & Native TopBar GuiInset Scaling | `layout_validation` | **UNVERIFIED** | Multi-viewport bounds were verified with mocked Camera.ViewportSize and GuiService:GetGuiInset(); physical high-DPI displays require live client testing. |

## Performance Benchmarks

| Profile | Init (ms) | Init p95 (ms) | 100 Controls (ms) | 6 Themes (ms) | Destroy (ms) | 50-Cycle Heap Delta (KB) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Protected | 51.133 | 104.653 | 838.967 | 225.464 | 105.832 | -21 |

- **60-Cycle + 200-Control Stress:** 11321.87 ms | **Heap Delta:** 67 KB

## Confirmed Defects

_None detected._

## Suspected Issues

_None detected._

## Informational Maintainability Observations

### QA-001 [INFO] Large module (1998 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `popover` — `src/components/feedback/popover.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/feedback/popover.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1998 lines
- **Evidence:** `src/components/feedback/popover.lua has 1998 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-002 [INFO] Large module (1043 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `colorpicker` — `src/components/inputs/colorpicker.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/inputs/colorpicker.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1043 lines
- **Evidence:** `src/components/inputs/colorpicker.lua has 1043 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-003 [INFO] Large module (3263 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `window` — `src/components/navigation/window.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/navigation/window.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 3263 lines
- **Evidence:** `src/components/navigation/window.lua has 3263 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-004 [INFO] Large module (1254 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `dropdown` — `src/components/selection/dropdown.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/selection/dropdown.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1254 lines
- **Evidence:** `src/components/selection/dropdown.lua has 1254 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-005 [INFO] Large module (1565 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `settingsModal` — `src/components/settings/settingsModal.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/components/settings/settingsModal.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1565 lines
- **Evidence:** `src/components/settings/settingsModal.lua has 1565 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-006 [INFO] Large module (1071 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `componentStyle` — `src/utility/componentStyle.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/componentStyle.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1071 lines
- **Evidence:** `src/utility/componentStyle.lua has 1071 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-007 [INFO] Large module (1402 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `configManager` — `src/utility/configManager.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/configManager.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1402 lines
- **Evidence:** `src/utility/configManager.lua has 1402 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring

### QA-008 [INFO] Large module (1632 lines exceeds 800-line maintainability guideline)
- **Classification:** Informational Maintainability Observation
- **Component / Location:** `security` — `src/utility/security.lua:1`
- **Confidence:** low
- **Reproduction Steps:** Count lines in src/utility/security.lua
- **Expected:** <= 800 lines per focused module (advisory)
- **Actual:** 1632 lines
- **Evidence:** `src/utility/security.lua has 1632 lines`
- **Recommended Fix:** Consider splitting cohesive helpers into dedicated utility submodules when refactoring
