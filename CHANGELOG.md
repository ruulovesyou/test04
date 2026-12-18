# SubUI V20.5

Cleaner window reloads and less work for inactive tabs

## Improved

- **Component and tab performance (UI):** Inactive pages keep their state outside the live UI tree. Search rows and loading indicators load on demand. The UI skips repeated icon checks and redundant layout work during camera changes.

## Fixed

- **Window startup and reloads (UI):** Reloading the bundle releases the previous window and its listeners. Windows can open without debug.traceback.
- **Release rollback test (Build):** The rollback test checks the active release manifest so it can verify that a failed build leaves the candidate files unchanged.

# SubUI V20.4

Stable UI scaling, refined resize controls, and synchronized release metadata

## Added

- **Idempotent release synchronization (Build):** A manifest-driven release command synchronizes version constants, categorized feed history, changelog, and generated bundles; retries reuse the same version and ordinary builds do not increment it.

## Improved

- **Stable UI scale gestures (UI):** Scale changes preserve the window's screen center, synchronize the overlay before frame geometry, capture rail bounds at gesture start, and defer dependent reflow and persistence until the gesture ends.
- **Themed Short Curve resize grip (UI):** The external corner curve uses the muted theme token, a 3px stroke gap, 50% idle opacity, a larger transparent hit area, and full opacity during hover or drag; Mobile Mode hides and disables desktop resize controls.

## Fixed

- **Settings viewport fit (UI):** The Settings content area is constrained to the available popover height and scrolls within the viewport at reduced window scales.
- **Updates modal spacing (UI):** Removed the status badge and manual refresh control, and reduced the footer to the installed version while preserving automatic feed refresh, version history, search, and filters.

# Unreleased

## Component API V2

- Consolidate component variants behind Mode and share factories across tabs, sections, nested pages and containers.
- Add per-window flag ownership, patch updates, subscriptions, lifecycle cleanup and an inline priority list.
- Categorize the renderer sources, retain legacy calls and add API.md and an eager component gallery.
- Integrate the pending icon renderer fix and restore motion and navigation helpers used by the controls.

# SubUI V20.3

## Global motion, compact typography and composable layout upgrades

### Added
- Added a shared motion policy with interrupt-safe presets and a saved animation toggle across windows, panels, tabs, groups, overlays and notifications.
- Applied compact semantic typography and role-based icon slots while preserving custom assets and the six built-in themes.
- Added dynamic group columns, nested tabs and recursive groups with responsive, weighted, constrained and full-width layout options.
- Added the Dynamic Group Columns and nested layout showcase documentation.

### Changed
- Rebuilt the standalone distribution and manifest from the reconciled V20.2 baseline.

# SubUI V20.2

## Updates dropdown and release notes

### Fixed
- Removed stray Markdown emphasis markers from legacy release note text.
- Kept release history inside the Updates panel with a scrollable menu and edge-aware placement.
- Added a versioned quick-start loader URL to avoid stale HTTP cache responses.

# SubUI V20.1

## Window geometry rebuild

### Changed
- Set the main window radius to 16px and the default titlebar and sidebar to `#121212`.
- Added a `#191919` workspace surface with a 28px curve only at the titlebar/sidebar junction.
- Matched the search bar to the workspace color in each built-in theme.
- Moved the 22×22px, 2px resize indicator 5px outside the bottom-right window corner with a 14px curve. The grip remains attached during window movement and resizing.

# SubUI V20.0 recovery

Recovered from V19.1 with subsystem commits. Repaired focus routing, panel ownership, restore positioning, config flushes, silent refreshes and resource disposal. Added the [41 requested upgrades](Features.md), a self-contained reading desk and reproducible source and distribution hashes. Four live checks remain unverified.

# Changelog

## SubUI V19.1 — SecureMode V3.0 (Zero Trust) & Review Remediation

### Added
- **Zero-Trust Security Modules:** `TrustEngine` (`src/utility/trustEngine.lua`), `IntegrityEngine` (`src/utility/integrityEngine.lua`), `NetworkGuardian` (`src/utility/networkGuardian.lua`), and `StorageGuardian` (`src/utility/storageGuardian.lua`).
- **Recursive Config Schema & Adapter Enforcement:** `StorageGuardian.validateConfigSchema` validates table depth (`<= 16`), entry count (`<= 4096`), key types (`string | number`), and value types (`string | number | boolean | table`); `storage.lua` enforces `StorageGuardian` across session, host filesystem, and custom adapters.
- **Portable QA Toolchain Resolution:** `tests/run-*.mjs` resolve `LUAU_BIN`, local `.tools/luau`, or `luau` on `PATH`.

### Fixed
- **`IntegrityEngine.checkRuntime`:** Validates the `typeof(game.GetService) == "function"` return value from `pcall`, not just `pcall` success.
- **`UpdateManager` Structured HTTP:** Prefers `HttpService:RequestAsync` when available so `NetworkGuardian` can verify redirect chains.
- **`Window` Async Profile Thumbnail:** Respects live `privacyOn` toggle state when `GetUserThumbnailAsync` completes asynchronously.

## SubUI V19 — SecureMode V2

### Added
- **Centralized Security Engine (`src/utility/security.lua`):**
  - Behavioral **Capability Negotiation & Runtime API Validation** (`probeCapabilities`, `cloneRef`, `protectGui`) with zero hardcoded executor names.
  - **Compatibility Profiles (`Strict`, `Balanced`, `Standard`):** `getgenv().SecureMode = true` and `CreateWindow({ SecureMode = true })` default to `Balanced`; `SecureMode = "Strict"` / `SecurityProfile = "Strict"` enables fail-closed isolation; `Standard` preserves multi-window behavior.
  - **Explicit 6-Tier Configuration Precedence & Conflict Resolution:** Deterministic override ordering across per-window capability overrides, per-window profile/mode, library setters, `getgenv()`, `_G`, and built-in defaults, with conflict logging.
  - **Zero-Probe Mount Validation & Fail-Closed Gate:** Validates container health and post-mount `Parent` integrity without spawning dummy `CoreGui` probe `Folder`s.
  - **3-Layer ZeroAsset Enforcement:** Pre-assignment prop interception in `instance.create`, dynamic `DescendantAdded` auditing, and targeted `GetPropertyChangedSignal` watchers on asset-capable classes only (0 watchers on non-asset `GuiObject`s).
  - **Transactional Two-Phase Window Replacement:** Preserves any existing window until the replacement passes preflight, mount validation, config init, and final ZeroAsset audit.
  - **Coroutine-Local + Ancestor-First Context Inheritance:** Thread-keyed weak maps prevent cross-window context bleed across concurrent builds and async tasks.
  - **Lifecycle-Only Respawn Persistence:** Recovers on `CharacterAdded` and `PlayerGui` replacement while respecting intentional `Parent = nil`, `window:Detach()`, and `window:Destroy()`.
  - **Bounded Ring-Buffer Diagnostics:** `SubUI:GetSecurityDiagnostics()` and `window:GetSecurityDiagnostics()` return deep-cloned snapshots with bounded history (`<= 16` / `<= 32`) and monotonic counters.
- **Public API Additions (`src/init.lua`, `src/components/window.lua`):**
  - `SubUI:SetSecurityProfile(profile)`, `SubUI:GetSecurityProfile()`, `SubUI:ProbeSecurityCapabilities(forceRefresh?)`, `SubUI:GetSecurityDiagnostics(win?)`.
  - `window:GetSecurityDiagnostics()`, `window:AuditAssets()`, `window:Detach()`.
- **Verification & Benchmarks:** `tests/verify-security.luau`, `tests/run-security.mjs` (10-group matrix), `tests/bench-security.luau`, `tests/run-bench.mjs`.

### Fixed
- **Idempotent Disposal & Timer Cleanup:** Added explicit window lifecycle states, `runtime.cancelTweensRecursive`, `motionEngine.cancel`, `lifecycle:spawn`, and scoped timers in `settingsModal.lua`, `notification.lua`, `tooltip.lua`, `popover.lua`, and `window.lua` (0 leaked timers/connections/tweens across 50 create/destroy cycles).
- **Sandboxed `_G` Compatibility:** Guarded host slot registry writes in `security.lua` for read-only `_G` environments.

### Verified Compatibility
- **Offline Luau CLI (`tests/run-security.mjs` 10/10, `tests/run-components.mjs` 13/13, `tests/run-persistence.mjs` 10/10, `tests/verify.luau` 5/5, `verify-overlay-contract.ps1`):** Studio (`PlayerGui`-only), isolated hidden-UI (`gethui` + `cloneref`), protected `CoreGui.RobloxGui`, unprotected `CoreGui`, silent `Parent`-rejection hooks, and broken/throwing API hosts.
- **Live Authorized Roblox Client (`Madium 2.0.0`, `pid = 9820`):** `verify-loadstring.luau`, `verify-overlays.luau` (`11/11`), and live `Balanced` / `Strict` isolation, transactional replacement, and Layers 2 & 3 asset neutralization.

### Remaining Limitations
- **No claim of universal undetectability:** `PlayerGui` fallback under `Balanced`/`Standard` remains visible to game `LocalScript`s, and external host hooks outside SubUI cannot be prevented.
- **Engine-local `rbxasset://` textures:** Default Roblox `ScrollingFrame` scrollbar textures (`rbxasset://`) are local client engine assets and intentionally permitted by the external-asset audit.
- **Untested third-party executors & live Studio playtest:** Only the offline Luau CLI matrix and the connected `Madium 2.0.0` client were tested directly; live character-death respawn was verified in the offline Luau harness (`tests/run-security.mjs` Group 7) rather than forced in-game.
