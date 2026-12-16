# SubUI recovery audit

## Baseline evidence

The recovery branch starts at `db416d11735d9ee07ec5c1d558aeff04983a5bbb`. All five references were inspected with `git log --no-walk`, `git ls-tree`, `git show` and scoped diffs. Module bodies were compared with bundled loaders after removing compiler directives and normalizing line endings.

| Commit | Exported version | Source / bundle | Evidence |
| --- | --- | --- | --- |
| 881c04a | 19.0 | 50 / 50 | Original baseline. |
| db416d1 | 19.1 | 55 / 55 | Base for recovery. Both version tests expect 19.1. |
| 55eb769 | 20.0 | 70 / 70 | First expansion. Its controls, state, lifecycle and runtime changes need independent evaluation. |
| 0bd0e94 | 20.0 | 70 / 70 | Later search and docking work. The runtime at this commit lacks the capability helper called by the navigator. |
| ff87d92 | 19.0 | 70 / 50 | The 50 common modules and distribution match 881c04a. The rollback left 20 additional source files. Tests, examples and docs match 0bd0e94. |

### Isolated archive measurements

The commands below ran inside ignored copies made with `git archive`. The host used Node v22.23.5 and the existing project Luau CLI. No package installation or external runtime was required. Temporary runner scripts stayed inside the extracted tree. These measurements predate recovery edits.

| Tree | Command | Exit | Observed result |
| --- | --- | --- | --- |
| ff87d92 | `node tests/run-qa.mjs` | 1 | 11 passed, 5 failed, 3 unverified. Favorite glyph, Default profile restore, absent update manager, V3 version and core version. |
| db416d1 | `node tests/run-qa.mjs` | 0 | 16 passed, 0 failed, 3 unverified. The focus mock reports no owner even after capture. |
| db416d1 | `luau-compile.exe --null` over src, tests, distribution and example | 0 | 57 KLOC compiled. |
| db416d1 | `node bundle.mjs --no-qa` | 0 | 55 modules. Raw byte comparison failed (1). LF-normalized comparison passed (0), SHA-256 `18cd5a0d762721e18f426d403fdf2f09a31a9d318f902347ded0bc3125ec3f35`. |
| db416d1 | `node probe.mjs` | 1 | Seven failing behavior checks with stateful focus ownership. |
| db416d1 | `node config-probe.mjs` | 1 | Four failures with the persistence suite's mock disk and controlled clock. |
| 55eb769 and 0bd0e94 | `node historical.mjs 55eb769`, `node historical.mjs 0bd0e94` | 1 each | Three failures per commit. Panel ownership, duplicate panel IDs and saved theme tokens. |
| 55eb769 | `node tests/run-v20.mjs` | 0 | 8 passed, 0 failed, 2 live-only suites unverified. |
| 55eb769 | `node tests/run-qa.mjs` | 0 | 16 passed, 0 failed, 3 unverified. Neither stock suite checks the three failures observed in historical.mjs. |
| 0bd0e94 | `node tests/run-v20.mjs` | 1 | 7 passed, 1 failed, 2 unverified. P4 stops loading motionEngine before exercising its controls. |
| 0bd0e94 | `node tests/run-qa.mjs` | 1 | 14 passed, 2 failed, 3 unverified. Component and core unit failures are detailed below. |

Live graphical rendering, executor runtime compatibility, GPU visual regression and hardware DPI remain **UNVERIFIED**.

## Linked checkout verification

`git status --short --branch` returned only `## codex/subui-recovery` before QA. No dependency manifest or lockfile is present. Node v22.23.5 and the existing project Luau CLI (SHA-256 `FF0ACF7D2DF9D38E30C85EE9FE698EFD756A920496C84EA848B74D0E2082E958`) ran `node tests/run-qa.mjs` in the linked checkout. Exit 0, 16 passed, 0 failed, 3 unverified. The line-ending policy pins Luau sources and generated code to LF.

## Findings from baseline probes

Line numbers refer to the specified reproduction commit, defaulting to db416d1.

| ID | Severity | Status | File:Line | Hypothesis & Root Cause | Minimal Fix | Verification Test |
| --- | --- | --- | --- | --- | --- | --- |
| IN-01 | Critical | Fixed P2 | src/components/popover.lua:408 | Search enables dimming, which disables the main frame containing the focused editor. A descendant cannot override a disabled ancestor. | Host the search editor above the backdrop and outside the disabled subtree. | probe, interactive ancestor chain |
| IN-02 | High | Fixed P2 | src/components/window.lua:1034 | Ctrl+K is processed before consumption and focus guards. It steals focus from a form field. | Dispatch owner-specific navigation first, then guard global shortcuts. | probe, processed Ctrl+K |
| IN-03 | High | Fixed P2 | src/components/window.lua:1076 | The visibility shortcut accepts unprocessed keyboard events during editing. | Guard focused editors throughout the global input path. | probe, typing Q |
| UI-01 | High | Fixed P2 | src/components/window.lua:1962 | Visibility animation overwrites the drag position. | Retain the dragged anchor, clamp and animate scale. | probe, two visibility cycles |
| CFG-01 | High | Fixed P2 | src/components/toggle.lua:43 | Registration drops the opt-out. | Forward both persistence spellings to the registry. | probe, localonly |
| CFG-02 | High | Fixed P2 | src/components/dropdown.lua:912 | Re-registration loses the flag policy and pre-validates the old selection before change detection. | Preserve the policy and dispatch one observable selection transition. | probe, multi refresh and opt-out |
| CFG-03 | High | Fixed P2 | src/utility/configManager.lua:743,768 | Metadata writes advance the write sequence and clear dirty state without capturing pending values. | Flush before changing autoload and propagate failures. | config-probe, disk retained 10 instead of 42 and 55 |
| CFG-04 | High | Fixed P2 | src/utility/configManager.lua:916 | Switching replaces unsaved state and clears the dirty flag. | Flush the previous profile before switching. | config-probe, Beta retained 55 instead of 69 |
| CFG-05 | High | Fixed P2 | src/utility/configManager.lua:1105 | Reload inherits the silent startup default. | Explicitly notify changed controls on user reload. | config-probe, 0 callbacks instead of 1 |
| UI-02 | High | Fixed P2 | 0bd0e94 src/components/tab.lua:379,385,397 | Reflow reparents the original panel while a detached shell still owns it. The earlier 55eb769 probe found the panel never moved. | Consult one owner before assigning stacks and return the full panel on reattach. | historical, detached content through reflow |
| UI-03 | High | Fixed P2 | 0bd0e94 src/utility/panelManager.lua:177 | An explicit ID collision returns another group's shell. | Check group identity separately from persisted panel ID. | historical, two distinct groups sharing an ID |
| CFG-06 | High | Fixed P3e | 0bd0e94 src/components/themeStudio.lua:41 | Theme application sets window state but supplies an empty token table to a missing optional setter. | Serialize the validated draft through the workspace schema and restore it on load. | historical, custom text color in saved tokens |
| QA-01 | High | Fixed P4 | 0bd0e94 tests/run-v20.mjs:50 | The runner copies raw motionEngine into a temporary script. Its relative runtime dependency then resolves against the temporary directory. | Exercise the bundled module and its resolved dependencies in the same harness. | node tests/run-v20.mjs, P4 |
| QA-02 | High | Fixed P4 | 0bd0e94 src/utility/style.lua:43 | Eager material colors call Color3.fromRGB before the pure CLI bundle test has any Roblox globals. | Preserve headless loading with the existing theme color abstraction. | luau tests/verify.luau, bundle import |
| QA-03 | Low | Fixed P2 | 0bd0e94 src/components/keybind.lua:55 | Formatting changed the empty binding to an em dash while the public regression expects a hyphen. | Retain the original hyphen for empty values. | node tests/run-components.mjs, verify-components.luau line 432 |
| QA-04 | Medium | Fixed P1 | tests/run-components.mjs:44 and sibling runners | process.exit bypasses finally and leaves four temporary scripts on disk. | Assign exitCode and allow finally to run. | Full QA then zero subui-*.luau at root |
| BUILD-01 | High | Fixed P1 | tests/run-qa.mjs:92 | Timestamps miss stale files and accept inventory drift. Mixed checkout has 70 sources and 50 loaders. | Verify normalized source SHA-256, static edges, version and exact artifact bytes. | node tests/verify-bundle.mjs and node bundle.mjs --check |
| IN-04 | High | Fixed P2 | src/components/keybind.lua:418 | A primary press over the listening field can bind itself before the click starts a new capture. | Reserve field click for cancellation and ignore consumed keys. | capture then pointer-down and click |
| IN-05 | High | Fixed P2 | src/components/dropdown.lua:840 | Filter keyboard routing treats Space in a query as a selection and accepts unrelated processed input. | Restrict keys to the owner and separate typing from navigation. | multi filter typing and hotkeys |
| IN-06 | High | Fixed P2 | src/components/searchPortal.lua:452 | Escape requires a non-empty match list. | Close the owning editor even with zero results. | search for a missing label then Escape |
| UI-04 | Medium | Fixed P2 | src/utility/componentRow.lua:420 | Hidden stars relinquish their slot. The later test expects an always-visible target that can eat clicks. | Reserve width separately from visibility and interaction. | hover, leave, pin, unpin and bounds |
| LIFE-01 | High | Fixed P2 | src/utility/runtime.lua:143 | The module registers a permanent frame listener even without windows. | Tie sampling to first and last mounted window. | render listener count after unload |
| LIFE-02 | Medium | Fixed P2 | src/utility/componentRow.lua:498 | In-flight touch listeners outlive a destroyed row until a delayed timeout. | Cancel on row disposal. | destroy during touch |
| IN-07 | High | Fixed P2 | src/components/popover.lua:432 | Dimming releases the focused editor even when it belongs to another GUI. | Scope dismissal to this window and close owned editors. | two windows and outside focus |
| API-01 | High | Fixed P3e | 0bd0e94 src/utility/focusNavigator.lua:78 | Navigator calls a capability helper absent from the later runtime. | Recover the matching runtime contract before wiring navigation. | V20 modality and navigation tests |

### Module coverage

All 55 base modules have a path from the entry point in the checked dependency graph. No base module was removed. The 15 additional V20 sources remain candidates for individually tested wiring. The table records the paths investigated and the checks that exercise them. Live hit testing and pixel layout remain unverified.

| Area | Modules reviewed | Verification and risks |
| --- | --- | --- |
| Public surface | init, utility/init, components/group, tab, window | Exports, aliases, navigation, registration, visibility and unload. Core, Gen2 and stress suites. IN-02/03, UI-01/02. |
| Editors | input, dropdown, keybind, searchPortal, slider, dualSlider, colorpicker | Focus, selection, key capture, edits, transient drag connections and registry callbacks. IN-01 through IN-06, CFG-01/02. |
| Rows | button, checkbox, toggle, segmented, display, paragraph, console, favoritesView, componentSettings | Shared row geometry, clones, state subscriptions and accessory ownership. Component and profile suites. UI-04 and CFG-01. |
| Overlays | notification, popover, settingsModal, tooltip, updatesModal | Dimmers, ordering, keyboard routing, delayed close and viewport placement. Overlay contract, updates and component suites. IN-07. |
| Geometry and effects | componentRow, componentStyle, drag, icons, instance, lifecycle, motionEngine, positionEngine, runtime, style | Interactivity, clipping, hit areas, cancellation and sizing. Layout, lifecycle and leak probes. LIFE-01/02. |
| State | registry, signal, configManager, storage | Pending state, snapshot policy, restore notifications and write sequencing. Persistence and mock disk probes. CFG-01 through CFG-05. |
| Compatibility | integrityEngine, networkGuardian, security, storageGuardian, trustEngine, updateManager | Version parity, failure paths, fallback behavior and startup. Existing offline suites only. |
| Theme | themeBinder, themes/init, color, graphite, midnight, obsidian, original, porcelain, titanium | Token availability, subscriptions, switching and cleanup. Six palette tests and contrast checks. CFG-06 applies to the recovered studio. |

P1 verification completed with `node bundle.mjs --no-qa`, `node bundle.mjs --check`, `node tests/verify-bundle.mjs` and `node tests/run-qa.mjs` all exiting 0. The graph tests passed 7/7. QA passed 16 checks with 3 live-only checks unverified.

## P2 verification

The six suites first reproduced failures in the isolated baseline. With the fixes applied, `node bundle.mjs --no-qa`, `node bundle.mjs --check`, `node tests/verify-bundle.mjs`, `node tests/run-recovery.mjs` and `node tests/run-qa.mjs` exited 0. All 56 modules resolved. All six recovery suites passed, including 12 touch-during-teardown cycles. Standard QA passed 16, failed 0 and left 3 live checks unverified. The existing V19.1 keybind hyphen was retained. The later navigator, studio and test runner require their own integration checks when ported.

## Historical exclusions

The following text is preserved verbatim from `0bd0e94:SUBUI_V20_IMPLEMENTATION_REPORT.md`. The recovery brief separately calls for Tag Input, Filter Chips and restore-button regressions. Those named requirements must be tracked separately from the historical scope.

The following blueprint exclusions remain out of scope: Text readability; Hover and selected states; Popup hierarchy; Keybind feedback; Component spacing; Attached controls; Compound dependencies; Dropdown icons and descriptions; Notification center; Console search and filtering; Slider step markers; Keybind conflict detection; Data Table; Tree View; Chips and Tags; Live Charts; Gradient Editor; Code Block; Key-Value List; Adaptive layout as a separate feature; Virtualized lists; Mini window mode; Restore QA; Interactive documentation; Visual UI builder; Performance profiling as a standalone feature.

Boundary checks remain explicit: responsive reflow is not adaptive-page redesign; lazy mounting is not list virtualization; contrast auditing only warns; popup placement/focus work does not change popup hierarchy; actionable notifications keep no history; Theme Studio has no gradient editor; computed values are not compound dependencies; benchmarks are acceptance measurements rather than a profiler.

## P3 incremental verification

- P3a restored transaction rollback, ordinary setter subscriptions and the SDK. Bundled module fixtures run the resolved module graph.
- P3b reproduced the missing column API in verify-v20-p3. Restored stacks, grids, columns and dock preferences while retaining single ownership of the original frame. Window docking and detachable pages use the same viewport and panel lifecycle as the existing workspace. Categories keep nested, scrollable navigation. Sections support initial folding and notes.
- The mock assigns a nominal 360 × 30 size to scale-only frames. Tests supply a 1920 × 1080 overlay before asserting minimum floating sizes and exercise a smaller viewport separately. The V20 suites 1–3 and seven recovery suites exited 0. Client rendering remains unverified.

- P3c reproduced the missing units module and CreateRadioGroup. The historical autocomplete only queried suggestions on demand, leaving the mounted textbox without results or keyboard navigation. Connected selection, cancellation, blur and owned updates to the registry. Recovered split actions, numeric units, scrubbing, option groups, sorting and image zoom. Added explicit tags, chips, inline confirmation and a searchable dropdown alias. Row destruction now unregisters state and entries. The historical design-token assertions are reserved for the design gate.

- P3d reproduced the missing notification action and a processed Return that never reached palette selection. Search and commands now share focus ownership and row pooling. Added cancelable FIFO overflow, action callbacks, version-aware Updates, guidance for empty Favorites, navigation actions, badges, live preview, history and snapshot comparisons. Existing progress controls back the ProgressBar alias.

- P3e confirmed the missing editor and tested saved #BBDDEE through JSON, a theme switch and profile reload. Theme Studio now edits a draft in a dedicated tab. Validated palette tokens persist through the workspace schema. Existing migration and backup fallback remain in configManager. Restored contrast and layout diagnostics, guarded focus traversal and opt-in keyboard navigation. All version gates now target 20.0. Twenty active workload cycles returned zero tracked connections and instances after destroy.

## P4 verification

| ID | Severity | Status | File:Line | Hypothesis & Root Cause | Minimal Fix | Verification Test |
|---|---|---|---|---|---|---|
| UI-20 | High | Fixed P4 | src/components/console.lua:185 | The strict mock rejected a private _lines property on Frame. | Capture the buffer in the copy callback. | node tests/run-components.mjs |
| UI-21 | Medium | Fixed P4 | src/components/componentSettings.lua:191 | A 0.48 ratio was interpreted as a 48px field. | Use fixed logical width for settings only and a 36px row. | V20 P4 dimensions and component popup assertions |

Restored typography and motion tokens, added four corner handles and drag snapping, lifted palette surfaces, and exposed display-only RolesByUserId. Updated the old default pill assertion to the requested compact corner. Headless tests cover tokens and mock geometry. Pixel accuracy remains unverified.
