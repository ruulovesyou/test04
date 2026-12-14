# SubUI Component API V2

This reference describes the local SubUI V20.3 build with the V2 component layer. Use the library and example from the same checkout. The public main URL changes only after publication.

## Getting started

In an authorized Luau environment with file access and compilation, load the single-file build. It has no external module dependencies.

```luau
local SubUI = assert(loadstring(readfile("dist/SubUI.lua")))()
local Window = SubUI:CreateWindow({
    Name = "SubUI", Theme = "Original", ComponentAPI = 2,
    ToggleKey = Enum.KeyCode.RightShift,
})
local Tab = Window:CreateTab({Title = "General", Icon = "settings"})
local Direct = Tab:CreateToggle({Flag = "direct", Title = "Direct toggle", Default = false})
local Section = Tab:CreateSection({Title = "Settings", Column = "Right"})
local Toggle = Section:CreateToggle({
    Flag = "feature_enabled", Title = "Enable feature", Default = false,
    Callback = function(Value, OldValue) print(OldValue, Value) end,
})
```

Run the full gallery with `assert(loadstring(readfile("dist/Showcase.lua")))()`. Alternatively pass the library to `assert(loadstring(readfile("example.lua")))(SubUI)`. For a reviewed, published build in a permitted HTTP-capable environment, substitute `game:HttpGet("https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua")` for the library read. Pin a trusted revision in place of main for reproducibility.

## Ownership and navigation

- Window accepts Name or Title (string), Logo (Lucide name or asset), Theme (Original by default), Size (UDim2), Scale (number), ToggleKey (KeyCode) and Animations (boolean, true). Theme names are Original, Obsidian, Graphite, Midnight, Titanium and Porcelain. Use `Window:SetTheme(nameOrPalette)` for live switching.
- `Window:CreateCategory(name, icon?)` groups navigation tabs. The legacy window-level `CreateSection` is a category alias. Call `CreateTab({Title, Icon, Id, Layout})` on a category or window. Legacy is the default layout, Nested stacks top-level panels. Use `Window:Navigate(tabOrName)`, `Tab:Select()`, `Tab:Detach()` or `Tab:Remove()`.
- `Tab:CreateSection({Title, Icon, Column, Folded, PanelId})` creates a group. Omitted Column uses legacy placement. Left, Right, Auto and Full select placement. A tab forwards component calls to its active section, its first section, or an automatically created section named for the tab. A direct call after section creation goes into the active section.
- Sections, container handles and pages returned by `Nested:GetTab(name)` expose the same component factories. Pages are mounted with the nested renderer. A page proxy is a factory host. Use the nested handle for page selection and destruction.
- Use `Window:GetFlag(flag)`, `SetFlag(flag, value, silent?)`, `Reset(flag)`, `Snapshot()`, `Restore(values)`, `LoadConfiguration()` and `GetConfigManager()` for state. Transactions, computed values and subscriptions retain their existing window contracts. See [the framework guide](Documentation.md) for profiles, themes, detached panels, modals and custom components.

## Property contract

Pass one table. Use PascalCase. A canonical key wins over its lower-initial alias even for false. Style tables, custom data and existing callback payloads retain native formats. Fields below apply only where the renderer supports them.

| Property | Type and default | Meaning |
|---|---|---|
| Flag | nonempty string, manual | Stable identity within one window. The wildcard * is reserved. |
| Title | string, renderer name or Name | Row or section label |
| Description | string, absent | Supporting text in the renderer's description slot or tooltip |
| Icon | Lucide string, asset string or number, absent | Artwork where there is an icon slot. Asset restrictions still apply. |
| Mode | string, first mode below | Chooses a renderer once |
| Default | per factory | Value for initialization and Reset. A restored value can take precedence. |
| Callback | function, absent | Main interaction or change callback |
| Visible / Disabled | boolean, true / false | Local visibility and interaction state |
| Tooltip | string, absent | Explicit hint, preferred over fallback descriptions |
| Persist | boolean | True for ordinary value inputs. Plain text defaults off, autocomplete on. Sensitive and password inputs stay transient. Display state defaults off. |
| LayoutOrder | integer, creation order | Order in a native layout |
| Style / StyleOverrides | table or named style / table, absent | Existing renderer tokens and overrides |
| Settings / Depends | native settings or dependency table, absent | Existing accessory and conditional visibility behavior |

Always give stateful V2 controls a manual Flag. `ComponentAPI = 2` enforces this for Toggle, Checkbox, Slider, Dropdown, Selection, Input, Keybind, ColorPicker and TagInput. Other windows retain implicit names for older signatures. CreateSelection and explicit Mode on stateful canonical factories also require flags, except legacy lowercase input modes. Explicit duplicates fail before mounting, including collisions with a settings field. Two windows may use the same identifier. Layout and decorative rows need no flag. Display and action rows may have internal names without creating persistent data. Favorites use the original registry and detached panels retain their controls. Destroy the original to release its identifier.

## Factories and values

The first mode in each row is the default unless an older variant option selects another mode. A list means a dense, ordered Luau array. Use unique option names. Radio and grouped checkboxes also accept records such as `{Id="safe", Title="Safe"}` and return IDs.

| Factory | Modes | Properties, initial values and value format |
|---|---|---|
| CreateButton | Standard, Split | ButtonText string "Run", Callback(), optional Confirm table, Destructive boolean, InlineConfirm boolean. Split requires a nonempty SecondaryActions list of {Title, Icon?, Callback, Disabled?, Danger?, Confirm?}. |
| CreateToggle | Standard | Boolean Default false |
| CreateCheckbox | Single, Group | Single boolean false. Group Options list, Default list of IDs {}, Chips boolean false. |
| CreateSlider | Single, Range | Min 0, Max 100, Step 1, numbers. Zero step allows continuous input. Default Min or {Min, Max}. Range returns an ordered numeric pair. Unit string and Precision apply where supported. |
| CreateDropdown | Single, Multi, Priority | Options string list {}, Search boolean or renderer search setting, Placeholder "Select option". Single returns a string, initially the first option or "". Multi and Priority return string lists, initially {}. Priority preserves selection order. |
| CreateSelection | Radio, Segmented, PriorityList | Radio uses first ID unless AllowNone=true permits "". Segmented takes string options, default Option A and Option B, first selected. PriorityList takes strings and an ordered Default list, initially {}. It uses the priority menu's rows inline. |
| CreateInput | Text, Number, Stepper, Autocomplete | Text Default "", Placeholder string, Multiline, Sensitive and Password booleans false. Number and Stepper default 0 clamped to Min/Max (−1e9 to 1e9), Step 1. Validate(value) can return false, message. Units, DefaultUnit and Scrubbable use native numeric formats. Autocomplete accepts Suggestions string list or function(query) returning a list, MaxResults 8, Default "". |
| CreateKeybind | Standard | Default key name, KeyCode or {key="K", mode="Press"}. Get returns {key, mode}. Modes within the value are Press, Hold or Toggle. Empty key is unbound. OnActivated handles activation separately from binding edits. |
| CreateColorPicker | Color | Default Color3 or "#RRGGBB", fallback RGB(187,187,187). Alpha number 0–1 defaults to 1. When Transparency is supplied at creation, Alpha is 1 − Transparency. OnAlphaChanged(alpha) handles opacity separately. Get returns Color3. |
| CreateParagraph | Paragraph, Text | Title "Information", Text string (falls back to Description or ""), Badge string or true. Text shares the paragraph renderer. |
| CreateProgress | Determinate, Indeterminate | Numeric Min 0, Max 100 or Steps, optional Range pair, Value or Default (Min). ShowReadout true, Text override, Format(value,min,max). Set switches to determinate display. |
| CreateStatus | Standard | Default or Text "Idle", optional Active boolean. Set(text, active?) |
| CreateStat | Standard | Value or Default 0, Unit string "", Delta string and Format(value) optional. Set(value, delta?) |
| CreateConsole | Standard | Text or Code string "", Height 120, MaxLines 200, Follow and Timestamps false. Get returns the log text. |
| CreateImageViewer | Standard | Asset positive numeric ID or rbxassetid:// string, Height 160, MinZoom 1, MaxZoom 4. Callback(zoom). Restricted assets use the existing placeholder. |
| CreateDivider | Standard | Decorative rule, no value |
| CreateContainer | Vertical, Horizontal, Grid | Gap 6, Overflow "Clip". Stacks accept Align "Start", Wrap false, MinSize, MaxSize, AspectRatio. Grid defaults to MinCellWidth 160, MaxColumns 3, CellHeight 36. |
| CreateNested | Tabs | Tabs list of unique names, default {"General","Advanced"}. First page active. |
| CreateSection | Standard | Title "Group", Folded false, Icon optional, Column and PanelId for top-level groups. |
| CreateTagInput | Standard | Additional existing control. Default string list {}, MaxTags 24, Placeholder string. |

## Handles

Call methods with a colon. Controls keep their native methods. Inspect `GetType()` and `GetMode()` before calling a variant-specific operation. Unsupported methods are absent. Use `assert(control.Reorder, "Priority mode required")` when dispatching dynamically.

- Visual handles expose GetProperties(), GetFlag(), GetType(), GetMode(), Update(patch), Show(), Hide(), IsVisible(), Enable(), Disable(), IsDisabled(), Destroy() and Remove(). Visibility is local to the row. An inactive tab can still contain locally visible controls. Destruction is idempotent.
- Value handles expose Get(), Set(value) and Reset(). Arrays and ordinary property tables are copied. Buttons, paragraphs, dividers, image views and layout objects use their specialized methods instead. Legacy silent arguments on value setters remain supported. ColorPicker's second argument is alpha.
- Existing row operations include MoveTo(index), MoveUp(), MoveDown(), MoveToTop(), MoveToBottom(), Lock(reason?) and Unlock() where registered by the group.

| Family | Additional methods |
|---|---|
| Button | Click(), SetText(text), SetLoading(boolean), SetDisabled(boolean). Click follows confirmation and loading behavior. |
| Dropdown | SetOptions(list), GetOptions(), Refresh(list), Clear(), Open(), Close(). SelectAll() for Multi and Priority. Reorder(order) for Priority. |
| Checkbox Group and Selection | SetOptions(list), GetOptions(), Clear(). Radio requires AllowNone to clear. PriorityList supports Reorder(order). |
| Slider | SetRange(min,max), SetStep(step) |
| Input | Focus(), Blur(), Clear(), SetError(messageOrNil). Numeric Clear writes zero within bounds. Autocomplete adds GetSuggestions(query) and SetSuggestions(listOrProvider). |
| ColorPicker | SetAlpha(number), GetAlpha(), GetHex(includeAlpha?) |
| Progress | SetRange(min,max), SetText(text?), SetIndeterminate(boolean) |
| Paragraph | SetTitle(text), SetText(text), SetBadge(textOrNil), SetExpanded(boolean) |
| Console | Append(text, level?), Log, Info, Warn, Error, Success, Clear(), Copy(), SetMaxLines(limit), SetHeight(px) |
| ImageViewer | SetImage(asset), SetZoom(number), GetZoom(), IsPlaceholder() |
| Section and Container | GetChildren() returns a shallow list of child handles, Clear() destroys children, SetFolded(boolean). Section also supports ResetControls(options?), GetColumn(), SetColumn(name), Detach(options?) on top-level panels. |
| Nested | GetTab(name), SelectTab(name). SelectTab rejects unknown names. Legacy GetTab falls back to the first. |
| TagInput | RemoveTag(string) |

Option changes retain valid selections in the current order. Invalid single dropdown selections become empty. A radio group that requires a choice falls back to the first available ID. Reorder expects a permutation of the current selection. SelectAll in Priority appends missing options.

## Updates and events

```luau
local Connection = Toggle:OnChanged(function(Value, OldValue, Context)
    print(Context.Source, Context.Flag, Context.Type, Context.Mode, OldValue, Value)
end)
local Updated = Toggle:On("Updated", function(Patch, Context)
    print(Context.Type, Patch.Title)
end)
Toggle:Set(true)
Toggle:Update({Title = "Focus", Default = false, Tooltip = SubUI.ClearProperty})
Toggle:Reset()
Connection:Disconnect()
Updated:Disconnect()
```

Update validates the patch first. Omitted fields stay unchanged. Flag, Type, Family and Mode are immutable. Changing Default affects the next Reset. Only range or option changes that invalidate a value can cause a value adjustment. Use `SubUI.ClearProperty` for optional Description, Tooltip, Callback, Badge or an existing Icon. A nil field is absent from a Lua table.

Patchable fields are Visible, Disabled, LayoutOrder, Tooltip, applicable Title, Description, existing Icon, Callback, Default and Persist. Additional fields are ButtonText for buttons, Options for choices, Min/Max and Step for sliders, Min/Max for progress, Text for progress, paragraphs and console, Badge for paragraphs, Height and MaxLines for console, Asset for images and Suggestions for autocomplete. Other renderer properties are creation options. Unsupported patch fields raise an error.

Subscribe using `Control:On("Changed", fn)` or the corresponding shortcut such as `Control:OnChanged(fn)`. Each returns a connection with Disconnect(). The final argument is a context table with Source, Flag (when assigned), Type and Mode.

| Event | Arguments before context | Applies to |
|---|---|---|
| Changed | value, oldValue | Value handles |
| Clicked | none | Button actions |
| Submitted | accepted value | Input commits |
| Opened / Closed | none | Dropdown, keybind mode menu, color popup, split menu and autocomplete suggestions |
| Reordered | newOrder, oldOrder | Priority or PriorityList permutation |
| VisibilityChanged / DisabledChanged | boolean | Handle visibility or interaction changes |
| Updated | patch | One notification for each successful Update |
| Destroyed | none | Once on disposal |

The registry synchronizes views before calling the primary Callback(value, oldValue) and Changed listeners. Button callbacks take no arguments. Setting an equivalent value does not repeat the callback. User interaction, handle writes, resets and non-silent configuration loads use User, Programmatic, Reset and Config. Silent restores retain their original suppression. Same-flag writes during notification are coalesced to the last pending change and drained after dispatch, with a 64-step recursion bound. Callback and listener failures are isolated.

## Notifications

```luau
local Notice = Window:Notify({
    Type = "Info", Title = "Preferences", Content = "Show settings?",
    Actions = {{Title = "Open", Primary = true, Callback = function() Window:OpenSettings() end}},
    OnDismiss = function(Reason) print(Reason) end,
})
```

Type accepts Info, Success, Warning, Error and Loading. Icon, Duration in seconds, Persistent, Closable, Animation and Actions are optional. Ordinary notifications default to 3.5 seconds. Loading and action notices persist unless a duration or persistence policy is supplied. Action DismissOnClick defaults to true. Notice handles support Update(properties), IsActive(), Dismiss() and Complete().

## Migration

| Existing form | Canonical call or option |
|---|---|
| CreateMulti, CreateMultiSelectDropdown | CreateDropdown, Multi |
| CreateDropdown with Priority=true | CreateDropdown, Priority |
| CreateSearchableDropdown | CreateDropdown with Search=true |
| CreateDual | CreateSlider, Range |
| CreateSegmented, CreateRadioGroup, CreatePriorityList | CreateSelection, Segmented / Radio / PriorityList |
| CreateCheckboxGroup, CreateFilterChips | CreateCheckbox, Group with optional Chips=true |
| CreateTextbox, CreateAutocomplete | CreateInput, Text / Autocomplete |
| CreateGrid | CreateContainer, Grid |
| Tab:CreateGroup | Tab:CreateSection |
| CreateText, CreateLabel | CreateParagraph, Text |
| CreateProgressBar | CreateProgress |
| CreateInlineConfirm | CreateButton with InlineConfirm=true |
| Dropdown:Refresh(options) | Dropdown:SetOptions(options) |

```luau
-- Replace each old call in place. Do not register both versions of the same flag.
-- Section:AddToggle("hints", "Hints", true, print)
Section:CreateToggle({Flag = "hints", Title = "Hints", Default = true, Callback = print})
-- Section:AddSlider("size", "Size", 12, 8, 32, 1, print, "px")
Section:CreateSlider({Flag = "size", Title = "Size", Default = 12, Min = 8, Max = 32,
    Step = 1, Unit = "px", Callback = print})
-- Section:CreateMulti({flag = "colors", options = {"Blue","Green"}})
Section:CreateDropdown({Flag = "colors", Mode = "Multi", Options = {"Blue","Green"}})
```

Legacy positional methods retain these argument orders. Optional trailing icon and extra properties remain available except for AddRadio and AddCheckboxGroup, which end with extra properties only.

- AddToggle, AddCheckbox, AddInput, AddColor, AddKeybind take flag, label, default, callback.
- AddDropdown, AddMulti, AddSegment, AddRadio, AddCheckboxGroup take flag, label, default, options, callback.
- AddNumber, AddStepper, AddSlider and AddDual take flag, label, default, min, max, step, callback. AddSlider and AddDual take unit before icon.
- AddButton takes flag, label, buttonText, callback. AddParagraph takes flag, title, text. AddProgress takes flag, label, default, min, max. AddStatus takes flag, label, defaultText.

CreateNote, CreateCustom and the additional CreateHotbar, CreateBreadcrumbs, CreateBadge, CreateLivePreview, CreateDiffViewer, CreateHistoryPanel and CreateSnapshotCompare tools retain their native contracts. See [Documentation.md](Documentation.md) for their renderer-specific options. These extensions are separate from the canonical handle inventory.

## Source layout

The four modules under src/api provide dispatch, schemas, handle behavior and compatibility translation. Renderers live under src/components in actions, inputs, selection, numeric, display, layout, feedback, navigation and settings. The existing Node bundler discovers these directories recursively. Generated dist/SubUI.lua returns the library, dist/Showcase.lua embeds the gallery and dist/manifest.json records module paths, dependencies and hashes.
