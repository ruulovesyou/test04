Version: 20.0
Date: 2026-12-10
Title: SubUI V20.0 — Lifecycle, Reactive State, Layout, New Widgets & Theme Studio

## Announcements
- **SubUI V20.0 Released:** 41 upgrades across lifecycle ownership, error boundaries, reactive transactions, native layout/docking, 5 new components, Theme Studio, Component SDK, and full keyboard/gamepad navigation.
- **SecureMode V3.0 Preserved:** Zero-Trust policies, all 6 built-in themes, and legacy/Gen2 APIs remain 100% compatible.

## Release Notes
- **Lifecycle & Input:** Hierarchical `lifecycle` scopes with `GetResourceCounts()`, `componentDescriptor` error boundaries + 1x auto-recovery + lazy mounting, active-only `motionBudget`, `inputModality`, and virtual `focusNavigator` with full gamepad & keyboard support.
- **State & Layout:** Atomic `Window:Transaction()`, `Subscribe()`, `Computed()`, `Group:ResetControls()`, `CreateContainer` (HStack/VStack), `CreateGrid`, `Group:Detach()` / `Window:DockPanel()` with `ws.docks` persistence.
- **New Components & Extensions:** `RadioGroup`, `CheckboxGroup`, `PriorityList`, `Autocomplete`, `ImageViewer` (+ Gen2 `Add*` shorthands), Split Action Button (`SecondaryActions`), `units` conversion, `StartTour`, `OpenThemeStudio()`, `CollectUIDiagnostics()`, `ExportIssueBundle()`, and `SubUI:RegisterComponent()`.
