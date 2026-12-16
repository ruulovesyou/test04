# SubUI V20.0 feature index

The following 41 entries follow the recovery brief. Headless coverage is grouped by subsystem. See [example.lua](example.lua) for working combinations and [BUG_AUDIT.md](BUG_AUDIT.md) for the historical exclusions and scope differences.

## Original 20

1. Favorites empty state explains starring controls.
2. Updates presents structured version history, category filters, release notes, mark-as-read state, and cached remote-feed fallback.
3. Notifications support Actions with callbacks.
4. CreateRadioGroup accepts a single selection.
5. CreateCheckboxGroup returns a list.
6. CreateDropdown with Priority enabled preserves selection order.
7. CreateAutocomplete filters Suggestions with keyboard selection.
8. CreateImageViewer provides guarded previews and zoom.
9. CreateContainer uses Horizontal or Vertical direction.
10. CreateGrid adapts to MinCellWidth and MaxColumns.
11. Detach moves a complete section into a floating panel.
12. Dock and Undock place or restore a window.
13. GetBreakpoint reports responsive tab layout.
14. Subscribe and Computed expose reactive state.
15. Named Create methods and positional Add methods coexist.
16. RegisterComponent and CreateCustom mount custom controls.
17. Transaction groups flag edits.
18. OpenThemeStudio edits palette tokens with Apply and Cancel.
19. Config migration reads older data and recovers from backups.
20. CollectUIDiagnostics checks contrast, layout and owned resources.

## Additional 21

1. SecondaryActions splits button actions.
2. Units converts input suffixes to canonical values.
3. Scrubbable enables pointer edits.
4. RegisterCommand and OpenCommandPalette share search.
5. CreateBreadcrumbs links tabs and actions.
6. SetFolded collapses a section.
7. CreateTagInput adds and removes unique tags.
8. Tab Detach returns a reattachable page.
9. Sidebar tabs scroll within their navigation container.
10. CreateSearchableDropdown forces filtering on short lists.
11. CreateFilterChips toggles multiple choices.
12. CreateHotbar places actions in a row.
13. CreateBadge shows dynamic text.
14. Toast queues after four visible notices.
15. CreateProgressBar tracks progress.
16. CreateInlineConfirm requires a second click.
17. CreateLivePreview formats subscribed flags.
18. CreateNote adds a section note.
19. CreateHistoryPanel lists recent edits.
20. CreateDiffViewer compares Before and After tables.
21. CreateSnapshotCompare captures changes from a baseline.

## Test map

V20 suites 1–3 cover state, registration and layouts. Suites 4–6 cover controls and notifications. Suites 7–8 cover themes, diagnostics and active lifecycle workloads. The recovery tests add event routing, ownership, persistence, widgets, tools and full showcase execution. These checks do not establish visual parity.
