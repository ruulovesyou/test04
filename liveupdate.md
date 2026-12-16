Version: 20.3
Date: 2026-12-16
Title: SubUI V20.3 — Pure Component API V2, Unified UI Security & Smart Updates UI

## Announcements
- **SubUI V20.3:** Pure Component API V2, unified always-on UI security (`Protected` mode), `getcustomasset()` local icon/image support, and smart Updates UI.
- **Updates Feed Live:** `updates.json` and `liveupdate.md` are now synchronized on every update.

## Release Notes
- **Added — `getcustomasset()` & Local `SubUI/icons/<name>.png`:** ZeroAsset renders local workspace PNGs via `getcustomasset()` and falls back to glyphs when absent.
- **Added — Smart Updates UI:** Live keyword search, category counts, scope badges, installed-vs-latest status, and force-refresh.
- **Improved — Unified Always-On UI Security:** 100% DOM name randomization, weak-table role registry, zero `SubUI*` attributes, `cloneref` services, and Studio-only `PlayerGui` fallback.
- **Fixed — Smooth Window Bottom Corners:** Clipped `Sidebar` and `ContentArea` bottom-right corners to the 16px `MainWindow` radius.
- **Added — `UserRoles` & `Window:SetRole()` API:** Added `dev`/`vip`/`qa` aliases, custom role tables, and `Window:SetRole()` / `SetUserRoles()` / `GetRole()`.
- **Fixed — Settings & Updates Surface Color:** Both modals now share the `pop` surface token across all 6 themes.
- **Breaking — Pure Component API V2:** Retired legacy `Add*` positional methods and `ComponentAPI = 2` opt-in; manual `Flag` is required on stateful controls.
