# SubUI V19.1 — SecureMode V3.0 (Zero Trust) Report

- **SubUI Version:** `19.1`
- **SecureMode Version:** `3.0`
- **Baseline Commit:** `881c04a` (V19.0 / SecureMode V2.0)

## 1. Architectural Changes
- **`TrustEngine` (`src/utility/trustEngine.lua`):** Centralizes policy violation tracking (bounded ring buffer) and redaction of local user paths and query strings in diagnostics.
- **`IntegrityEngine` (`src/utility/integrityEngine.lua`):** Verifies runtime environment integrity (`game`, `GetService`, `Instance.new`, core services) and release metadata schemas, with explicit client-side verification limits.
- **`NetworkGuardian` (`src/utility/networkGuardian.lua`):** Centralizes HTTP requests (`UpdateManager` delegates all fetches here), enforces an explicit HTTPS allowlist (`https://raw.githubusercontent.com/ruulovesyou/test04/`), `64 KB` payload cap, HTML error-page rejection, and controlled retries.
- **`StorageGuardian` (`src/utility/storageGuardian.lua`):** Validates relative paths (blocks `..` traversal, absolute/UNC paths, and control characters), `256 KB` max file size, and table config schemas.
- **`SecurityDiagnostics` (`src/utility/security.lua`):** Extended `GetSecurityDiagnostics()` with `securityVersion`, `subuiVersion`, `networkPolicy`, `storagePolicy`, `policyViolations`, `unsupportedCapabilities`, and `limitations`.

## 2. Security Improvements
- **Zero-Trust Boundaries:** External runtime functions, global state, network responses, and config files are treated as untrusted and validated before use.
- **Display-Only Updates:** `liveupdate.md` is parsed strictly as escaped RichText Markdown (`runtime.escapeRichText`); downloaded content is never executed.
- **No Anti-Cheat Bypasses:** Zero hidden-property manipulation (`gethiddenproperty`/`sethiddenproperty`), zero hook interception, and zero detection-evasion mechanisms.

## 3. Compatibility Matrix
| Profile | ZeroAsset | Name Randomization | Attribute Isolation | Fail-Closed | PlayerGui Fallback | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| `Standard` | Off | Off | Off | Off | Allowed | Verified |
| `Balanced` | On | On | On | Off | Allowed | Verified |
| `Strict` | On | On | On | On | Blocked (unless explicit) | Verified |

## 4. Before / After Performance Benchmarks (`tests/run-bench.mjs`)
| Profile | V19.0 Init (ms) | V19.1 Init (ms) | V19.0 100-Ctrl (ms) | V19.1 100-Ctrl (ms) | V19.0 50-Cyc Delta | V19.1 50-Cyc Delta |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `Standard` | 11.046 | 8.613 | 154.131 | 115.367 | -2.0 KB | -2.0 KB |
| `Balanced` | 12.873 | 14.375 | 173.499 | 144.884 | -3.0 KB | -3.0 KB |
| `Strict` | 12.150 | 11.933 | 157.972 | 146.723 | -2.0 KB | -4.0 KB |

## 5. Test Results (`node bundle.mjs` -> `tests/run-qa.mjs`)
- **Summary:** `16` passed, `0` failed, `3` unverified (`0` confirmed defects, `0` suspected issues, `8` informational maintainability observations).
- **Suites Passed:** Static Analysis (`51` modules), Core Unit (`verify.luau` 5/5), Overlay Contract (`verify-overlay-contract.ps1`), SecureMode V2 (`run-security.mjs` 11/11), SecureMode V3 Zero-Trust (`verify-v3-zerotrust.luau` 5/5), Live Updates (`verify-updates.luau` 6/6), Components & Gen2 (`run-components.mjs` 14/14), Persistence (`run-persistence.mjs` 10/10), Performance (`run-bench.mjs`), Theme Token & Contrast (6 themes x 21 tokens), API Compatibility, Interaction Matrix, Input Fuzzing, Layout & Multi-Viewport, Stress (`60` cycles + `3x200` controls), Memory & Leak Detection (`0` leaks, `18.0 KB` delta, `0.0 KB` plateau).

## 6. Known Limitations & Unverified Functionality
- **Known Limitations:** Client-side Luau cannot cryptographically attest its own host executor or memory; `Standard`/`PlayerGui` fallback remains visible to game `LocalScript`s; engine-local `rbxasset://` textures are permitted by `ZeroAsset`.
- **Unverified (Marked `UNVERIFIED` in `QA_REPORT.md`):**
  1. Live Roblox Client GPU Pixel-Diff Visual Regression.
  2. Third-Party Executor Hook Parity (Live Runtime).
  3. Hardware DPI & Native TopBar `GuiInset` Scaling.

## 7. Rollback Instructions
```powershell
git reset --hard 881c04a
```
