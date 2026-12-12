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

## Historical exclusions

The following text is preserved verbatim from `0bd0e94:SUBUI_V20_IMPLEMENTATION_REPORT.md`. The recovery brief separately calls for Tag Input, Filter Chips and restore-button regressions. Those named requirements must be tracked separately from the historical scope.

The following blueprint exclusions remain out of scope: Text readability; Hover and selected states; Popup hierarchy; Keybind feedback; Component spacing; Attached controls; Compound dependencies; Dropdown icons and descriptions; Notification center; Console search and filtering; Slider step markers; Keybind conflict detection; Data Table; Tree View; Chips and Tags; Live Charts; Gradient Editor; Code Block; Key-Value List; Adaptive layout as a separate feature; Virtualized lists; Mini window mode; Restore QA; Interactive documentation; Visual UI builder; Performance profiling as a standalone feature.

Boundary checks remain explicit: responsive reflow is not adaptive-page redesign; lazy mounting is not list virtualization; contrast auditing only warns; popup placement/focus work does not change popup hierarchy; actionable notifications keep no history; Theme Studio has no gradient editor; computed values are not compound dependencies; benchmarks are acceptance measurements rather than a profiler.
