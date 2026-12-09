# SubUI V19 Comprehensive Audit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stabilize SubUI V19 overlays, positioning, animation, input isolation, cleanup, and responsive behavior while preserving the existing Obsidian Glass identity and public APIs.

**Architecture:** Keep the current component APIs, but move shared behavior into the existing `runtime`, `motionEngine`, `positionEngine`, and `popover` boundaries. Runtime owns interruption-safe tween replacement; OverlayManager owns every modal/popover lifecycle including the confirmation dialog; PositionEngine owns viewport-aware placement and lifecycle rebinding. Component-specific cleanup remains callbacks supplied to the manager.

**Tech Stack:** Roblox Luau, Rojo-style source tree, PowerShell contract tests, generated `dist/SubUI.lua` bundle.

**Spec:** Current user request: “SubUI V19 — Comprehensive Bug Fixing and UI Refinement”.

## Global Constraints

- Preserve existing public APIs and backward compatibility wherever possible.
- Preserve the existing Obsidian Glass design identity; do not add decorative UI.
- No new dependencies or packages.
- Hidden components must be both visually and interactively inactive.
- Popups must remain inside accessible viewport bounds after movement, resize, scale changes, and edge anchoring.
- Every production change must have a failing regression check before implementation and a fresh passing verification afterward.

## Review Focus

- Rapid open/close: a stale tween or delayed callback must not restore an obsolete visual state; test through the runtime tween contract.
- Confirmation dialogs: escape, cancel, confirm, and outside-click dismissal must clear dimming and input capture; test through the OverlayManager contract.
- Window movement/resizing/scale while a popup is open: the popup must reflow and remain clamped; test through PositionEngine lifecycle wiring.
- Nested overlays and background controls: only the top layer may receive input; test deterministic ZIndex/backdrop markers and cleanup ownership.
- Repeated instance destruction: global input, viewport, anchor, and theme connections must be disconnected; test destroy/cleanup markers and bundle integrity.

---

### Task 1: Interruption-safe animation runtime

**Files:**
- Modify: `src/utility/runtime.lua` — add per-instance/property tween cancellation and cleanup.
- Modify: `src/utility/motionEngine.lua` — cancel stale panel tweens before opening or closing and keep token guards.
- Test: `tests/verify-overlay-contract.ps1` — assert the tween arbiter contract.

**Interfaces:**
- Consumes: existing `runtime.tween(inst, info, props, animated)` callers and `motionEngine.open/close` signatures.
- Produces: the same `runtime.tween` API plus an internal cancellation path used by motion and theme transitions.

- [ ] **Step 1: Write the failing contract assertions** for active tween storage, cancellation before replacement, and completion cleanup.
- [ ] **Step 2: Run** `& .\tests\verify-overlay-contract.ps1`; expected: FAIL because the runtime cancellation markers are absent.
- [ ] **Step 3: Implement** property-aware cancellation in `runtime.tween`; cancel only conflicting properties, clear completed/cancelled handles, and apply immediate writes through the same cleanup path.
- [ ] **Step 4: Update** `motionEngine.open/close` to cancel conflicting panel/scale properties before starting a new phase and preserve token-guarded final state.
- [ ] **Step 5: Run** the contract test and `node --check bundle.mjs`; expected: PASS.
- [ ] **Step 6: Commit** with `fix: make runtime animations interruption safe`.

### Task 2: Complete OverlayManager lifecycle and input isolation

**Files:**
- Modify: `src/components/popover.lua` — unify dialog, backdrop, dimmer, stack, and cleanup lifecycle; make confirmation overlays window-scoped and dismissible.
- Modify: `src/components/window.lua` — expose the main frame as a watched overlay boundary and ensure hide/destroy clears active overlay state.
- Test: `tests/verify-overlay-contract.ps1` — assert dialog lifecycle, window-scoped bounds, deterministic layer allocation, and cleanup markers.

**Interfaces:**
- Consumes: existing `popover:Open`, `CloseTop`, `Close`, `Confirm`, `SetExternalDimming`, and component cleanup callbacks.
- Produces: the same public methods with centralized private helpers for dialog visibility, bounds synchronization, and layer allocation.

- [ ] **Step 1: Write failing contract assertions** for dialog refresh, dialog outside-click handling, window-scoped dialog bounds, and monotonic overlay layer allocation.
- [ ] **Step 2: Run** `& .\tests\verify-overlay-contract.ps1`; expected: FAIL on the missing lifecycle markers.
- [ ] **Step 3: Implement** a single dialog close path that clears callback state, hides the mask, refreshes dimmer/backdrop state, and restores input focus; bind mask and catcher behavior to the active top layer.
- [ ] **Step 4: Implement** deterministic layer allocation for stacked and closing entries so a newly opened overlay cannot reuse a closing overlay’s ZIndex.
- [ ] **Step 5: Ensure** dialog and outside-catcher bounds are synchronized to the window while preserving popup reachability and nested cleanup callbacks.
- [ ] **Step 6: Run** the contract test and bundle check; expected: PASS.
- [ ] **Step 7: Commit** with `fix: centralize overlay lifecycle and input isolation`.

### Task 3: Responsive popup positioning and reflow

**Files:**
- Modify: `src/utility/positionEngine.lua` — improve clamping, available-space height, and optional watched-root lifecycle.
- Modify: `src/components/popover.lua` — reflow active entries on window movement, resize, scale, and viewport changes; pass the main window as a watched root.
- Modify: `src/components/window.lua` — trigger overlay reflow after scale, collapse, resize, visibility, and viewport changes.
- Modify: `src/components/tooltip.lua` — use shared positioning/clamping and hide when its target becomes invalid.
- Test: `tests/verify-overlay-contract.ps1` — assert adaptive placement, lifecycle watchers, height clamping, and tooltip invalidation markers.

**Interfaces:**
- Consumes: existing `positionEngine.compute` and `bindAnchorLifecycle` call shapes.
- Produces: backward-compatible optional lifecycle arguments and clamped dimensions returned from `compute`.

- [ ] **Step 1: Write failing contract assertions** for watched-root signals, height clamping, edge padding, and tooltip invalidation.
- [ ] **Step 2: Run** the contract test; expected: FAIL on the new positioning markers.
- [ ] **Step 3: Implement** a single clamping path that always respects top inset, edge padding, available width/height, and directional fallback.
- [ ] **Step 4: Add** optional watched-root lifecycle connections and use them for active popovers/tooltips.
- [ ] **Step 5: Reflow** the top overlay after movement/resize/scale without opening duplicate panels; close entries whose anchors are invalid.
- [ ] **Step 6: Run** contract, bundle, and whitespace checks; expected: PASS.
- [ ] **Step 7: Commit** with `fix: keep overlays within responsive bounds`.

### Task 4: Regression suite, bundle, and whole-branch review

**Files:**
- Modify: `tests/verify.luau` — add pure registry/signal/runtime-facing regression coverage where the Luau runtime permits.
- Modify: `tests/verify-overlay-contract.ps1` — cover the full audit contract and generated bundle.
- Modify: `dist/SubUI.lua` — regenerate from source.
- Modify: `README.md` or `example.lua` only if loader or API documentation is stale after the changes.

**Interfaces:**
- Consumes: completed runtime, OverlayManager, and PositionEngine contracts from Tasks 1–3.
- Produces: reproducible verification for rapid interaction, cleanup, reflow, and bundle parity.

- [ ] **Step 1: Add failing assertions** for the final cross-component requirements before changing the bundle.
- [ ] **Step 2: Run the final checks** and record any missing behavior as a targeted fix, not a broad rewrite.
- [ ] **Step 3: Regenerate** with `node bundle.mjs` and verify `dist/SubUI.lua` contains the new source markers and no stale implementation markers.
- [ ] **Step 4: Run** `tests\verify-overlay-contract.ps1`, `node --check bundle.mjs`, `git diff --check`, and `tests\verify.luau` if a Luau executable is available.
- [ ] **Step 5: Perform** a final self-review of the branch against this plan, document unresolved runtime-only limitations, and commit with `test: cover SubUI V19 audit regressions`.

## Self-Review Notes

- Overlay, animation, positioning, cleanup, and regression requirements each have an owning task.
- The plan does not add a new dependency or replace the public component API.
- Runtime-only visual behavior will be called out separately if the local environment cannot execute Roblox Luau.
