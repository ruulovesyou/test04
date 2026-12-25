Version: 20.5
Date: 2026-12-18
Title: SubUI V20.5 — Cleaner window reloads and less work for inactive tabs

## Announcements
- **SubUI V20.5:** Cleaner window reloads and less work for inactive tabs.
- **Updates Feed Live:** `updates.json` and `liveupdate.md` are synchronized by the release workflow.

## Release Notes
- **Fixed — Updates modal live theme binding (UI):** Bound filter button `TextColor3` (`text`/`muted`) and `versionMenu` row `TextColor3` (`statusActive`/`statusError`) via `tb:bind` in `src/components/settings/updatesModal.lua` so live theme switches update open controls without stale colors.
- **Improved — Round 2 fast paths (Performance):** Added `skipName`, `hasAssetProp`, and `hasFontFace` fast paths in `security.lua` while preserving ZeroAsset enforcement; optimized `instance.lua`, `runtime.lua`, and `themeBinder.lua` (P1).
- **Fixed — Spinner ownership, focus ring & fade transparency (UI):** Moved notification spinner ownership to `contentRoot`, preserved resting transparency in `motionEngine` `fadeRendering`, and cleaned up `focusNavigator` ring on hide/destroy (P2).
- **Improved — Input guards, semantic tokens & hoisted tweens (UI):** Refined `autocomplete`, `input`, `button`, `group`, `tab`, `updatesModal`, and `componentSettings` with `statusError` tokens, hoisted tweens, animation-gated chevron rotation, and `tb:onChange` repainting (P3, P4).
- **Fixed — Component role lookups, dropdown rerender sync & row cleanup (UI):** Registered console nodes via `instance.setRole` and removed literal `FindFirstChild` lookups in `handle.lua`; refreshed reused dropdown `rowPool` items via `syncRows()` at the end of `rerender()`; fixed `componentRow`, `tagInput`, `imageViewer`, `favoritesView`, and `window` issues (W1, W4).
- **Improved — Faster 100-control build & theme switching (Performance):** Optimized `security.lua` and `instance.lua` (W2): 100-control build `464.773ms -> 385.225ms` (`-17.1%`), p95 `563.199ms -> 441.351ms`, 6-theme switch `97.710ms -> 83.772ms`, init `21.781ms -> 19.041ms`, destroy `47.242ms -> 43.065ms`, 50-cycle mem delta `-33.0KB`.
- **Improved — Overlay, modal, drag & positioning hygiene (UI):** Refined `settingsModal`, `tooltip`, `notification`, `updatesModal`, `searchPortal`, `themeStudio`, `drag`, `positionEngine`, and `panelManager` (W3).
- **Improved — Settings lazy tabs, semantic tokens & role lookups (UI):** Deferred Settings modal tab construction until first visit and synced `Page_Configs` height dynamically; added `statusWarning`, `statusError`, `roleDeveloper`, and `rolePremium` tokens across all six themes (used by notifications, Updates modal, and window role badges); removed six literal `FindFirstChild` fallbacks in favor of `instance.getRole`.
- **Improved — GUI mount security hardening (Security):** Added `gethui` alias fallbacks (`gethui`, `get_hidden_gui`, `get_hidden_ui`, `hiddenUI`), `syn.protectgui` support, `cloneref` wrapping for `gethui()` and `CoreGui.RobloxGui` containers, and `AutoLocalize = false` on mount.
- **Fixed — Horizontal stack Wraps guard (Layout):** Checked `listLayout` before reading `listLayout.Wraps` inside `container.newStack` `distribute()`.
- **Improved — Hidden-UI alias fallback & container isolation (Security):** Added `get_hidden_gui`, `get_hidden_ui`, and `hiddenUI` fallbacks for `gethui`, added `syn.protectgui` resolution, wrapped hidden-UI and `CoreGui.RobloxGui` handles with `cloneref`, and disabled `AutoLocalize` on mounted `ScreenGui` instances with zero per-frame overhead.
- **Fixed — UI diagnostics missing require (Diagnostics):** Added the missing `instance` require in `src/utility/uiDiagnostics.lua` so `CollectUIDiagnostics` and `ExportIssueBundle` run cleanly, and regenerated `docs/API-Index.md`.
- **Fixed — High-refresh motion & progress restarts (Performance):** 180–479 FPS no longer falsely triggers degraded mode; indeterminate progress coalesces geometry updates without resetting its running tween; loading dots run one cancellable chain; notification spinners follow live adaptive state.
- **Improved — Component layout, scaling & cleanup (UI):** Coalesced `instance.own` cleanup, immediate Favorites unpin disposal, snapshot keybind dispatch, delayed button loading dots, corrected ColorPicker (`327`/`367` px) and ComponentSettings scaling, fixed RowIcon/StatusDot overlap, Dropdown bulk height, Console ring theme refresh, and TagInput/Autocomplete/Selection typography.
- **Improved — Inactive decorative work (Performance):** Loading dots, notification spinners, keybind pulses, and popup fades stop unnecessary work when hidden or over the adaptive motion budget. Keybind dispatch also avoids a temporary listener-list allocation.
- **Fixed — Component listener cleanup (UI):** Console and tab layout listeners now follow their owning UI instances, and keybind pulse callbacks are cancelled during capture cleanup.
- **Fixed — Hidden input gestures (Input):** Hidden sliders, numeric scrubbers, and keybind rows now release active global input listeners immediately.
- **Improved — Progress performance (Performance):** Indeterminate progress uses one managed loop, pauses outside clipped view, and participates in adaptive decorative-motion throttling.
- **Improved — Updates version selector (UI):** The release dropdown is more compact and no longer shows a checkmark beside the active version.
- **Fixed — Release selector (UI):** Selecting a release no longer calls an undefined status-pill updater.
- **Fixed — Window startup and reloads (UI):** Reloading the bundle releases the previous window and its listeners. Windows can open without debug.traceback.
- **Improved — Component and tab performance (UI):** Inactive pages keep their state outside the live UI tree. Search rows and loading indicators load on demand. The UI skips repeated icon checks and redundant layout work during camera changes.
- **Fixed — Release rollback test (Build):** The rollback test checks the active release manifest so it can verify that a failed build leaves the candidate files unchanged.
