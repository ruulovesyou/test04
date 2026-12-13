# SubUI V20.0 release audit

[Guide](../Documentation.md) · [Module and method index](API-Index.md) · [QA results](../QA_REPORT.md) · [Recovery history](../BUG_AUDIT.md)

The release restores the V20.0 source line over the V19 rollback while retaining the history of main. The source inventory covers the entry point, 33 component modules, 30 utility modules and eight theme modules. The [generated manifest](../dist/manifest.json) identifies each source hash and the two bundles. Keep explicit, unique flags when saved settings must survive reordering.

## Findings and fixes

| Location in this revision | Change |
|---|---|
| [icons.lua:2067](../src/utility/icons.lua#L2067), [icons.lua:2118](../src/utility/icons.lua#L2118), [icons.lua:2136](../src/utility/icons.lua#L2136) | Role and asset options leaked into GUI properties. Size is now resolved first, then both the image and fallback paths filter library metadata. The strict mock rejects Role writes. |
| [window.lua:858](../src/components/window.lua#L858), [window.lua:1731](../src/components/window.lua#L1731) | Window animation preferences and category tables were ignored. Title, Name and Icon now work for category tables and the section alias. |
| [window.lua:1712](../src/components/window.lua#L1712), [init.lua:201](../src/init.lua#L201), [init.lua:75](../src/init.lua#L75) | Added GetConfigManager, OpenSettings and OpenUpdates. Notify and Notifier.new now return the active toast. |
| [notification.lua:55](../src/components/notification.lua#L55), [notification.lua:169](../src/components/notification.lua#L169) | Progress setters now accept colon and dot calls, including queued notifications. |
| [group.lua:329](../src/components/group.lua#L329), [group.lua:399](../src/components/group.lua#L399), [window.lua:1319](../src/components/window.lua#L1319) | Inferred flags collided and stale entries survived row removal. Unnamed controls now receive distinct fallback IDs. Removed rows release registry, recent-search and pin references. |
| [button.lua:313](../src/components/button.lua#L313), [window.lua:1515](../src/components/window.lua#L1515) | SetDisabled, Lock and Unlock could disagree with the click blocker. They now update the same row state. |
| [group.lua:574](../src/components/group.lua#L574), [segmented.lua:279](../src/components/segmented.lua#L279), [container.lua:11](../src/components/container.lua#L11) | Nested resets could affect unrelated controls. Page and container proxies own their own children. IncludeNested opts in to recursion and transient rows are excluded. |
| [container.lua:75](../src/components/container.lua#L75), [layoutEngine.lua:52](../src/utility/layoutEngine.lua#L52) | Horizontal stacks respond to visibility changes. Hidden heights are no longer subtracted twice from native measurements. |
| [group.lua:677](../src/components/group.lua#L677), [priorityList.lua:52](../src/components/priorityList.lua#L52) | AddPriorityList now forwards the reorder callback. Both Callback and OnReorder are recognized. |
| [display.lua:208](../src/components/display.lua#L208), [display.lua:250](../src/components/display.lua#L250) | Progress range updates now change registry limits. Status accepts initial Text and Active. |
| [dropdown.lua:915](../src/components/dropdown.lua#L915), [registry.lua:304](../src/utility/registry.lua#L304), [registry.lua:487](../src/utility/registry.lua#L487) | Refresh closes stale choices. Value snapshots and dispatch protect list state from external mutation. Transaction validation checks the registered control types. |
| [window.lua:2239](../src/components/window.lua#L2239), [toggle.lua:287](../src/components/toggle.lua#L287), [checkbox.lua:127](../src/components/checkbox.lua#L127), [slider.lua:624](../src/components/slider.lua#L624), [dualSlider.lua:366](../src/components/dualSlider.lua#L366), [input.lua:647](../src/components/input.lua#L647), [dropdown.lua:947](../src/components/dropdown.lua#L947), [segmented.lua:159](../src/components/segmented.lua#L159), [keybind.lua:642](../src/components/keybind.lua#L642) | Window SetFlag and value setters consistently forward silent updates. ColorPicker:Set retains its alpha argument. |
| [input.lua:455](../src/components/input.lua#L455), [input.lua:477](../src/components/input.lua#L477), [popover.lua:1606](../src/components/popover.lua#L1606) | A throwing text, number or modal validator now leaves the editor open with a validation error. |
| [keybind.lua:393](../src/components/keybind.lua#L393), [keybind.lua:585](../src/components/keybind.lua#L585), [window.lua:1158](../src/components/window.lua#L1158) | Key capture and text editing take priority over window shortcuts. Rebinding or destroying a held key releases the hold. |
| [window.lua:2283](../src/components/window.lua#L2283), [focusNavigator.lua:172](../src/utility/focusNavigator.lua#L172), [tab.lua:466](../src/components/tab.lua#L466) | Late tabs register with keyboard navigation. Removing a group clears focus and ring listeners. Closing the studio tab directly cancels its draft. |
| [themeBinder.lua:49](../src/utility/themeBinder.lua#L49), [window.lua:2187](../src/components/window.lua#L2187) | Repeated theme binding now updates an existing property binding. Tours finish once even if Next or Cancel is called again. |
| [componentDescriptor.lua:163](../src/utility/componentDescriptor.lua#L163), [componentDescriptor.lua:179](../src/utility/componentDescriptor.lua#L179), [componentDescriptor.lua:250](../src/utility/componentDescriptor.lua#L250), [componentDescriptor.lua:348](../src/utility/componentDescriptor.lua#L348) | Custom views receive initial and changed state, use the actual RegisterGroup method and unregister when destroyed. |
| [configManager.lua:851](../src/utility/configManager.lua#L851), [configManager.lua:884](../src/utility/configManager.lua#L884), [configManager.lua:1015](../src/utility/configManager.lua#L1015) | Pending profile edits are saved before switching or exporting. The first named save no longer creates an extra Default entry. |
| [configManager.lua:1064](../src/utility/configManager.lua#L1064), [configManager.lua:1108](../src/utility/configManager.lua#L1108) | Import validates the controls map and saves before applying. Importing over the active name no longer captures stale live values over the import. |
| [example.lua:24](../example.lua#L24), [example.lua:31](../example.lua#L31), [example.lua:112](../example.lua#L112), [example.lua:122](../example.lua#L122) | The reading desk uses Settings.Controls and OnActivated, includes profile, updates and bookmark actions, and finishes configuration loading. |
| [testingfeatures.lua:16](../testingfeatures.lua#L16), [testingfeatures.lua:30](../testingfeatures.lua#L30) | The dropdown lab uses the supported Search field and a separate priority list for reorder events. |

## Verification

| Command | Observed result |
|---|---|
| `node bundle.mjs --no-qa` | Exit 0, 72 modules bundled |
| `node tests/check-syntax.mjs` | Exit 0, 106 Luau files compiled |
| `node tests/check-docs.mjs` | Exit 0, 47 examples covering 45 factories, plus README quick start and dropdown lab |
| `node tests/run-qa.mjs` | Exit 0, 23 passed, 0 failed, 4 unverified. Includes 12 regression suites, positional helper probes, persistence tests and standalone demo execution. |
| `node bundle.mjs --check` | Exit 0, generated files, source hashes and version markers agree |

Tests use a local bundle with simulated services and storage. They cover specific inputs, lifecycle paths and callback contracts. A passing run cannot establish that every input or interaction is defect-free. The four outstanding checks require a real client for native input and rendering, GPU pixel comparisons, host compatibility, and physical DPI and top-bar inset behavior. No anti-detection guarantee is made.
