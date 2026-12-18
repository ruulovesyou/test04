Version: 20.3
Date: 2026-12-16
Title: SubUI V20.3 — Pure Component API V2, Unified UI Security & Smart Updates UI

## Announcements
- **SubUI V20.3:** Pure Component API V2, unified always-on UI security (`Protected` mode), `getcustomasset()` local icon/image support, and smart Updates UI.
- **Updates Feed Live:** `updates.json` and `liveupdate.md` are now synchronized on every update.

## Release Notes
- **Fixed — Priority and release labels:** Ranked choices show their current order and filtered release rows retain their labels.
- **Fixed — Scaled stack and grid measurements:** Native content measurements are normalized before container heights are applied across window scales.
- **Fixed — Bundle verification:** The full build now checks an isolated candidate before promoting its three distribution files.
- **Fixed — Lower refresh and layout overhead:** Repeated selections and hidden controls avoid redundant animation work. Console output has per-line and total byte limits.
- **Fixed — Keyboard and gamepad focus:** Directional navigation follows control positions and restores focus after nested overlays close.
- **Fixed — Update feed ordering and recovery:** Newer data survives delayed responses. Duplicate refreshes share one request and timeouts retain the last successful feed.
- **Fixed — Theme preview ownership:** Choosing a new theme protects it from stale previews. Detached controls retain their current colors.
- **Fixed — Scaled layouts, panels and notifications:** Panels retain their preferred size, rows honor width and density, and popups and notification actions fit smaller viewports.
- **Fixed — Widget feedback and editor state:** Progress survives notification updates and queuing. Color editing preserves hue, invalid entries stay recoverable, and image and confirmation controls reflect their current state.
- **Fixed — Component ownership and validated properties:** Custom rows follow group lifecycle and activation. Failed construction releases its claims. Review panels compare values by type, and property snapshots reflect applied limits.
- **Fixed — Text editing, gestures and search:** Masked input supports UTF-8 edits and selection. Controls respect focus loss and final gesture samples, provider requests coalesce and search exposes more results.
- **Fixed — Modal cleanup and repeat submissions:** Replacing or closing a dialog reliably releases its mask. Validation ignores duplicate submissions and anchored overlays track parent changes.
- **Fixed — Independent window motion:** Animation settings stay with their window. Interrupted fades restore the intended opacity and adaptive timing preserves repeat and delay settings.
- **Fixed — Profile saving and recovery:** A write in progress preserves newer edits. Backups must succeed before replacing a valid profile. Reload reports read failures, and saved status and restore-button positions survive reopening.
- **Fixed — Sensitive input privacy:** Default snapshots and review views exclude private inputs. Issue reports redact fields before encoding, and local error histories have bounded sizes.
- **Fixed — Transactional state and unit conversion:** Failed transactions leave registered values unchanged. Listeners receive separate snapshots and group resets report failures. Numeric inputs reject overflowing unit conversions.
- **Fixed — Resource cleanup and notification limits:** Completed tasks, disconnected observers, toast handlers and image watchers release their references. A failed cleanup step no longer stops other windows from closing.
- **Fixed — Module and issue report checks:** The loader detects recursive initialization. Diagnostic exports now list the fields actually included and flag partial results.
- **Improved — Lower navigation and console overhead:** Tab changes animate only affected navigation items. Hidden consoles buffer output until shown, multiline shortcuts listen only during focus, and disconnected component listeners release their callbacks.
- **Fixed — Search focus and alignment:** The editor follows window and sidebar geometry. Focus, results and dismissal share a single controller.
- **Improved — Scaling, corner grip and layout performance:** Scale gestures retain their center and final input. The Short Curve uses a native arc where supported. Mobile Mode ends desktop gestures. Group drag listeners run only during gestures and hidden tabs skip resize reflows.
- **Fixed — Visible Short Curve and Low-Jitter Scaling:** Corrected grip glyph clipping and stacking order; scale dragging now defers popover reflow and config persistence until release.
- **Improved — Resize Curve Fallback:** The resize grip uses a larger, bolder curve glyph when a client exposes Path2D without rendering its native stroke.
- **Fixed — Stable Window Scaling and Resize Controls:** UI scale dragging uses captured rail bounds; scale changes preserve the window's screen center and correctly track Auto Scale mode transitions. Mobile Mode disables all eight desktop resize hitboxes and restores them with adaptive scaling on exit. Added axis-specific edge resizing and a viewport-aligned external corner grip with 50% default opacity and full opacity on hover.
- **Added — `getcustomasset()` & Local `SubUI/icons/<name>.png`:** ZeroAsset renders local workspace PNGs via `getcustomasset()` and falls back to glyphs when absent.
- **Added — Smart Updates UI:** Live keyword search, category counts, scope badges, installed-vs-latest status, and force-refresh.
- **Improved — Unified Always-On UI Security:** 100% DOM name randomization, weak-table role registry, zero `SubUI*` attributes, `cloneref` services, and Studio-only `PlayerGui` fallback.
- **Fixed — Smooth Window Bottom Corners:** Clipped `Sidebar` and `ContentArea` bottom-right corners to the 16px `MainWindow` radius.
- **Added — `UserRoles` & `Window:SetRole()` API:** Added `dev`/`vip`/`qa` aliases, custom role tables, and `Window:SetRole()` / `SetUserRoles()` / `GetRole()`.
- **Fixed — Settings & Updates Surface Color:** Both modals now share the `pop` surface token across all 6 themes.
- **Fixed — Resize Grip, Two-Column Reflow & Progress Motion:** Anchored SE resize grip inside `WindowFrame`, restored responsive 2-column sections (`>=620px`), fixed Updates toggle-close listener leak and `versionMenu` theme tokens, synced `Window:SetAnimations()`, animated `Indeterminate` progress bars, and completed `Display`/`Paragraph` role tags.
- **Improved — Core Runtime & Performance:** Gated `RenderStepped` FPS sampling to visible windows, eliminated idle `UserInputService` listeners on Sliders/Inputs/Autocomplete, pooled `Dropdown` search rows, ring-buffered `Console`, persisted `ColorPicker` `Alpha`, unified `getgenv`/`getfenv` capability probing, and restored `SingletonKey` slot coexistence.
- **Improved — Mobile & Motion:** Expanded touch hit targets (`44px` rows/grips/color bars) via `inputModality`, replaced accidental touch hold-detach with explicit Dock headers, fixed `FocusNavigator` scaling and CAS unbind, isolated multi-touch drags, wrapped `Chips`, added `OnScreenKeyboardSize` scroll avoidance, refreshed `motionEngine` resting opacity, and added `Window:SetToggleKey()`.
- **Improved — API & Developer Experience:** Exported all 32 modules on `SubUI.Components`, sealed internal `group` variant renderers behind `factory.install`, unified `ReviewTools` handles, extended `Refresh()` across all option/autocomplete controls, and added `xpcall` callback diagnostics via `Window:GetDiagnostics()`.
- **Breaking — Pure Component API V2:** Retired legacy `Add*` positional methods and `ComponentAPI = 2` opt-in; manual `Flag` is required on stateful controls.
