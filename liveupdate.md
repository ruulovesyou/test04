Version: 20.4
Date: 2026-12-18
Title: SubUI V20.4 — Stable UI scaling, refined resize controls, and synchronized release metadata

## Announcements
- **SubUI V20.4:** Stable UI scaling, refined resize controls, and synchronized release metadata.
- **Updates Feed Live:** `updates.json` and `liveupdate.md` are synchronized by the release workflow.

## Release Notes
- **Improved — Stable UI scale gestures (UI):** Scale changes preserve the window's screen center, synchronize the overlay before frame geometry, capture rail bounds at gesture start, and defer dependent reflow and persistence until the gesture ends.
- **Fixed — Settings viewport fit (UI):** The Settings content area is constrained to the available popover height and scrolls within the viewport at reduced window scales.
- **Improved — Themed Short Curve resize grip (UI):** The external corner curve uses the muted theme token, a 3px stroke gap, 50% idle opacity, a larger transparent hit area, and full opacity during hover or drag; Mobile Mode hides and disables desktop resize controls.
- **Fixed — Updates modal spacing (UI):** Removed the status badge and manual refresh control, and reduced the footer to the installed version while preserving automatic feed refresh, version history, search, and filters.
- **Added — Idempotent release synchronization (Build):** A manifest-driven release command synchronizes version constants, categorized feed history, changelog, and generated bundles; retries reuse the same version and ordinary builds do not increment it.
