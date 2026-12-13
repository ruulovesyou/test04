# SubUI — Permanent Agent Rules

> READ FIRST. This is a rules-only, read-only instruction file during normal tasks. Do not append revision history, task notes, design specifications, or release logs here. Edit this file only when the owner explicitly requests a rule change.

## 1. Start every task

- Read this file and `queue.md` before doing any SubUI work. If `queue.md` is missing, initialize it as described below when beginning an implementation or release task; do not create files during a preview-only request.
- Follow applicable repository instructions and the owner's current explicit request. If instructions materially conflict, report the conflict rather than silently overriding them.
- Inspect the actual relevant source, existing build pipeline, Git status and pending changes before editing. Historical reports and previews are not proof of current implementation.
- Work only on the requested component, redesign, re-edit, API change or bug fix. Do not implement unrelated proposals or refactor unrelated code.
- Preview/design-only tasks must not edit repository files, build, commit, push or add queue entries. Produce implementation prompts only when requested.

## 2. Implementation rules

- Target the existing standalone Lua/Luau bundle architecture. Preserve the existing build-time modules and bundler; do not introduce runtime `require()`, ModuleScript dependencies, Rojo or a Studio conversion.
- Edit owning source files under `src/`, not generated bundles as the primary implementation.
- Preserve existing public APIs, callbacks, flags, unrelated behavior, architecture and native theme/animation utilities unless the owner explicitly requests a change.
- Preserve all six themes (Original, Obsidian, Graphite, Midnight, Titanium and Porcelain) and custom Theme Studio configurations. Do not hardcode Original-theme colors globally.
- Use the latest explicitly approved component specification. Do not silently apply older conflicting designs, illustrative controls, or unapproved features.
- Update relevant examples and release documentation where applicable. Rebuild affected distribution outputs with the existing bundler; resolve build errors within the task scope.
- Do not run unit tests, regression suites, manual runtime checks or a separate testing phase under the standing instructions. Required build execution and Git bookkeeping are not testing. Report runtime testing as not performed; never claim unperformed checks passed.

## 3. Pending updates: `queue.md`

- `queue.md` is the mutable local queue of implementation changes not yet successfully published. Keep it at the repository root. Prefer an untracked, locally excluded file (`.git/info/exclude` in the appropriate Git directory) so resetting it after a push does not require another commit. Never stage it or include it in distribution builds. If it is already tracked, do not silently untrack it; report the conflict and preserve its contents until the owner authorizes a migration.
- Create it if absent using the empty format below. Preserve all existing entries across tasks and sessions. Do not replace the queue with only the latest update.
- Before an implementation edit, create an entry with status `IN_PROGRESS`; after work, update it with the actual change summary, exact affected paths, build outcome and limitations. Include partial/failed changes as `BLOCKED` if edits remain. Remove a canceled entry only if its changes are fully undone without touching unrelated work, and report that removal.
- Use a unique ID and keep entries in chronological order. Later edits to the same paths must reference earlier entries; do not duplicate claims or erase prior pending work.
- Use `READY` only for completed changes with the required successful build (or `not required` for documentation-only changes). Use `COMMITTED` for changes committed but not confirmed pushed; include the commit hash. Keep `BLOCKED` and `IN_PROGRESS` entries until resolved.
- Do not queue ideas, previews, proposed features, or unmodified files as completed updates. Do not store secrets or credentials.
- Do not discard or overwrite another session's queue. Re-read before writing if concurrent changes are possible. Reconcile actual Git state with entries; do not assume an entry proves a file is still present or a change is still unpublished.

Empty format:

```markdown
# SubUI — Pending Update Queue

No pending updates.
```

Entry format:

```markdown
## Q-<unique-id> — <short title>
- Date:
- Status: IN_PROGRESS | READY | BLOCKED | COMMITTED
- Requested task:
- Actual changes:
- Files / intended changesets:
- Build command and result:
- Limitations / blockers:
- Related queue IDs:
- Commit hash: (if applicable)
```

## 4. Git authorization and batch publishing

- Repository: `https://github.com/ruulovesyou/test04`; production target: `origin/main`. Confirm the actual remote, branch and current worktree before publishing. Do not publish to a different repository or branch without authorization.
- Ordinary implementation requests never authorize a commit or push. Finish the work locally, update `queue.md`, and report pending entries.
- Explicit **commit and push** (including **push and commit**) authorizes publishing the entire pending queue together. Do not ask for redundant confirmation when the scope is clear.
- On this command, read every queue entry. Inspect Git status, diffs, existing local commits and the destination. Reconcile the full queue against actual changes; include every intended queued update and its required generated output, and exclude unrelated changes and `queue.md`. Do not stage all files blindly. If unrelated changes overlap queued edits and cannot be safely isolated, stop and report the blocker.
- If any queued entry is blocked, incomplete, missing, or has an unresolved build failure, do not silently publish a subset or implement unrequested fixes. Preserve the queue and report what prevents the complete release. Rebuild the combined intended changes with the existing pipeline when required before committing. Apply existing release metadata conventions where applicable; do not invent version numbers or claim a release prematurely.
- Commit the intended batch with a meaningful message. If entries were already committed, reuse those commits; do not duplicate them. Record actual commit hashes in the local queue before attempting the push. Never include unrelated local commits in the production push. Never force-push, rewrite unrelated history or discard user work.
- Push the intended batch to `origin/main` using normal Git operations. Confirm successful push and that the destination contains the intended commits. If the push fails, is rejected, or its outcome is uncertain, retain the full queue and any commit hashes; report the failure. On retry, reconcile already-created commits and remote state rather than blindly creating another commit.
- Only after successful publication of **every** queued entry, reset `queue.md` to the empty format. If clearing the local file fails, report it; do not claim the queue was cleared. Do not create a second commit merely to publish the queue reset.
- A **commit-only** request authorizes committing the intended queued changes but not pushing or clearing the queue. A **push-only** request authorizes pushing existing intended commits only, not creating new commits; if the full queue is not already committed and safely publishable, report the blocker and preserve it.
- If the queue is empty, do not create an empty commit or push unrelated work. Report that there are no queued updates.

## 5. End-of-task report

- Summarize actual changes, modified paths, build result, and any limitations.
- For implementation: report the queue entry ID/status and total pending entries.
- For release: report the actual commit hash(es), push destination and result, and whether the queue was reset or retained.
- Never claim source changes, successful builds, runtime verification, commits, pushes or queue resets that did not occur.

## 6. File responsibilities

- `REV.md`: stable rules; read-only during ordinary work.
- `queue.md`: local pending-change ledger; mutable; empty after successful full publication.
- `src/`: source of truth for implementation.
- `dist/`: generated distribution; use the existing build pipeline.
- `AGENTS.md` (if present): repository agent entry point; instruct agents to read `REV.md` and `queue.md` first. Preserve other applicable instructions.
