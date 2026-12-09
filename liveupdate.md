Version: 19.1
Date: 2026-12-09
Title: SubUI V19.1 — UI Polish & SecureMode V3.0

## Announcements
- **UI & UX Polish:** Redesigned bottom sidebar profile (circular avatar, privacy toggle, role badge), smoothed window dragging, hover/touch favorite reveal, and refined Settings / Configs / Component Settings layouts.
- **SecureMode V3.0 (Zero Trust):** Added `TrustEngine`, `IntegrityEngine`, `NetworkGuardian`, and `StorageGuardian` with extended diagnostics.

## Release Notes
- **Sidebar & Dragging:** Flat borderless profile footer with `eye`/`eye-off` privacy mask and role styles (`Developer`, `Premium`, `Tester`, `Free`); removed white vertical pill on Favorites; frame-locked `RenderStepped` + `GetMouseLocation()` butter-smooth dragging/resizing (full topbar draggable, search bar locked to Main UI with zero lag, idle-skip dimmer sync); automatic previous-session teardown on re-execution.
- **Overlays & Favorites:** Updates modal stays open on inside clicks; Favorite star reveals on row hover (desktop) or tap/long-press (mobile); Configs toolbar (`12px`/`13px` centerline-aligned Lucide icons), `128px` 6-item context menu with JSON `Import` validation, checkmark-free Themes list, compact inline Component Settings (nested dropdown `Mode` fixed, right-aligned checkbox/toggle, no row hover bg), and compact inline transparent Autoload (`label → dropdown → toggle`).
- **Zero-Trust Guardians:** Centralized URL allowlisting (with redirect/traversal/syntax rejection), strict version/cache metadata verification, path-traversal and ADS blocking wired into storage, and token/path diagnostic redaction.
