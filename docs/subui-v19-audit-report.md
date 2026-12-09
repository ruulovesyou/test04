# SubUI V19 Audit & Redesign Report

- **Commit:** `36ff5f3` (`main`)
- **Bundle:** `dist/SubUI.lua` (`48` modules via `node bundle.mjs`)

## Summary of Changes

### 1. Shared Component Row Layout (`src/utility/componentRow.lua`, `src/utility/style.lua`)
- Updated shared row anatomy to **Favorite Star -> Element Name -> Settings Gear -> Primary Control**.
- Positioned the Favorite star in a fixed left-aligned column (`24x24px` hitbox, `12px` muted outline `star` icon / `13px` bright filled `★` when pinned) with a `6px` gap (`style.Layout.FavoriteToNameGap`) before the Element Name.
- Kept Settings gear and Primary Control right-aligned (`NameToControlGap` minimum gap) across all compatible components.

### 2. Borderless UI (`src/components/window.lua`, `group.lua`, `favoritesView.lua`, `tab.lua`, `notification.lua`)
- Removed structural `UIStroke` borders and hairline divider frames (`TopDivider`, `BrandDivider`, `SidebarDivider`, `ProfileDivider`, `HierarchyGuide`, `HeaderDivider`, and panel/card/toast/reopen strokes).
- Preserved functional `UIStroke` elements on color picker cursors (`colorpicker.lua`), dropdown radio indicators (`dropdown.lua`), keyboard focus outlines (`paragraph.lua`), and search hover/focus highlights (`searchPortal.lua`).

### 3. Overlay Lifecycle & Isolation (Prior Audit Fixes)
- Verified shared shadow ownership, theme callback/binding cleanup, independent overlay closing tokens, scaled viewport clamping, context-menu scrolling and anchor tracking, tooltip lifecycle, nested backdrop ordering, favorites observer cleanup, and dependency animation tokens.

## Verification Results

### Offline Suites (Node / Luau CLI / PowerShell)
- `node bundle.mjs`: Bundled `48` modules -> `dist/SubUI.lua` (exit 0).
- `powershell -NoProfile -File tests/verify-overlay-contract.ps1`: `Overlay contract passed.` (exit 0).
- `luau.exe tests/verify.luau`: `5/5` unit suites passed (`Signal`, `Themes` 6/6, `Registry`, `Icons` 1835 icons, `dist/SubUI.lua`).
- `node tests/run-persistence.mjs`: `10/10` persistence & regression suites passed.
- `node tests/run-components.mjs`: `12/12` component upgrade suites passed.

### Live Roblox Client (`Madium`, `pid = 6556`, commit `36ff5f3`)
- `tests/verify-loadstring.luau`: Passed (`Bundle compilation, window creation, toggle, and theme cancellation passed.`).
- `tests/verify-overlays.luau`: `11/11` overlay & lifecycle suites passed (`failed = 0`).
- Live shadow/callback reproduction (`Overlay audit reproduction`): `before` (`shadows=2, visible=0, closing=0, callbacks=9`) matched `rapid` after `task.wait(0.3)` (`shadows=2, visible=0, closing=0, callbacks=9`).
- `example.lua`: Executed against `36ff5f3/dist/SubUI.lua` with `ok = true` and no runtime errors.
