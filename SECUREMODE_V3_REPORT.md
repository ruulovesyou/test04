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
| `Balanced` | 12.873 | 8.675 (3-run mean) | 173.499 | 119.856 (3-run mean) | -3.0 KB | -3.3 KB |
| `Strict` | 12.150 | 9.271 (3-run mean) | 157.972 | 113.479 (3-run mean) | -2.0 KB | -3.7 KB |

> Note: Single-run `14.375ms` Balanced spike was non-reproducible OS scheduler jitter; 3 consecutive trials measured `9.919ms`, `7.599ms`, and `8.506ms` (mean `8.675ms`, 32.6% faster than V19.0).

### Adversarial Audit Fixes Applied Post-`ce841a2`
- **`NetworkGuardian.isAllowedUrl`**: Blocked dot-segment traversal (`..`, `/./`), percent-encoding (`%`), userinfo (`@`), query/fragment injection (`?`/`#`), backslashes, and non-safe remainder characters.
- **`StorageGuardian` + `storage.lua`**: Blocked Windows ADS colons (`:`) and `%2e%2e`, and enforced `StorageGuardian` path + payload-size validation inside `storage.lua` session and host adapters.
- **`TrustEngine.redact`**: Added redaction for URL credentials, `Bearer` tokens, GitHub tokens (`ghp_`/`github_pat_`), and generic local drive paths.
- **`IntegrityEngine.verifyReleaseMetadata` + `updateManager.lua`**: Enforced strict semver regex + title/date length bounds and wired validation into `updateManager.parsePayload`.
- **`liveupdate.md`**: Removed inaccurate unimplemented `MinimalMode` claim for release-note consistency.

### Final Version Parsing & HTTP Redirect Verification Fixes (Post-`8696778`)
- **`IntegrityEngine.isValidVersion` + `updateManager.lua`**: Replaced loose character-class matching with strict 2–4 dot-separated digit segment validation (`<= 32` chars, optional leading `v`/`V`), rejecting trailing/double dots (`19.1.`, `19..2`) and trailing suffixes (`19.1-evil`); enforced `verifyReleaseMetadata` on cached payloads in `loadCache()`.
- **`NetworkGuardian.validateRedirect` + `fetch`**: Rejected trailing `/.` URLs, added `MAX_REDIRECTS = 3` and structured HTTP redirect validation (`3xx` `Location` allowlist/downgrade/missing-location checks, `finalUrl` allowlist verification, non-2xx rejection), and added `requireRedirectVerification` option to safely reject opaque string-only transports (`unverified_redirect_transport`) when strict redirect attestation is requested.

## 5. Test Results (`node bundle.mjs` -> `tests/run-qa.mjs`)
- **Summary:** `16` passed, `0` failed, `3` unverified (`0` confirmed defects, `0` suspected issues, `8` informational maintainability observations).
- **Suites Passed:** Static Analysis (`51` modules), Core Unit (`verify.luau` 5/5), Overlay Contract (`verify-overlay-contract.ps1`), SecureMode V2 (`run-security.mjs` 11/11), SecureMode V3 Zero-Trust (`verify-v3-zerotrust.luau` 5/5), Live Updates (`verify-updates.luau` 6/6), Components & Gen2 (`run-components.mjs` 14/14), Persistence (`run-persistence.mjs` 10/10), Performance (`run-bench.mjs`), Theme Token & Contrast (6 themes x 21 tokens), API Compatibility, Interaction Matrix, Input Fuzzing, Layout & Multi-Viewport, Stress (`60` cycles + `3x200` controls), Memory & Leak Detection (`0` leaks, `18.0 KB` delta, `0.0 KB` plateau).

## 6. Known Limitations & Unverified Functionality
- **Known Limitations:** Client-side Luau cannot cryptographically attest its own host executor or memory; `Standard`/`PlayerGui` fallback remains visible to game `LocalScript`s; engine-local `rbxasset://` textures are permitted by `ZeroAsset`; opaque string-only HTTP APIs (`game:HttpGet`, `HttpService:GetAsync`) do not expose intermediate redirect chains to Luau (redirect validation enforces on structured HTTP responses, or rejects opaque transports when `requireRedirectVerification = true`).
- **Unverified (Marked `UNVERIFIED` in `QA_REPORT.md`):**
  1. Live Roblox Client GPU Pixel-Diff Visual Regression.
  2. Third-Party Executor Hook Parity (Live Runtime).
  3. Hardware DPI & Native TopBar `GuiInset` Scaling.

## 7. Rollback Instructions
```powershell
git reset --hard 881c04a
```
