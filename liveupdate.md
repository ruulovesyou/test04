Version: 20.5
Date: 2026-12-18
Title: SubUI V20.5 — Cleaner window reloads and less work for inactive tabs

## Announcements
- **SubUI V20.5:** Cleaner window reloads and less work for inactive tabs.
- **Updates Feed Live:** `updates.json` and `liveupdate.md` are synchronized by the release workflow.

## Release Notes
- **Improved — Progress performance (Performance):** Indeterminate progress uses one managed loop, pauses outside clipped view, and participates in adaptive decorative-motion throttling.
- **Improved — Updates version selector (UI):** The release dropdown is more compact and no longer shows a checkmark beside the active version.
- **Fixed — Release selector (UI):** Selecting a release no longer calls an undefined status-pill updater.
- **Fixed — Window startup and reloads (UI):** Reloading the bundle releases the previous window and its listeners. Windows can open without debug.traceback.
- **Improved — Component and tab performance (UI):** Inactive pages keep their state outside the live UI tree. Search rows and loading indicators load on demand. The UI skips repeated icon checks and redundant layout work during camera changes.
- **Fixed — Release rollback test (Build):** The rollback test checks the active release manifest so it can verify that a failed build leaves the candidate files unchanged.
