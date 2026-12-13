# SubUI workflow

Start every task by reading the root `REV.md` in full, then the root `queue.md`. Follow `REV.md` throughout the task. Treat it as read-only unless the owner explicitly requests a rule change. Keep all pending work in the local queue. Never stage it. When initializing a missing queue for implementation or publication, ensure `/queue.md` is in the effective Git info/exclude file.

Preview-only requests make no file or queue changes and run no builds or Git writes.

For implementation, inspect Git state, relevant sources and the build pipeline first. Record an IN_PROGRESS entry before editing. Limit changes to the request, rebuild affected outputs as required, and finalize the entry with actual paths, results and limitations. Preserve prior entries across sessions. Report the entry ID, status and total pending count. Never commit or push automatically.

On explicit "commit and push" or "push and commit", follow section 4 of `REV.md`. Reconcile the entire queue with Git and publish only intended changes and required outputs to `ruulovesyou/test04` on `origin/main`. Record and reuse commit hashes. Never force-push. Preserve the queue and hashes on failure or uncertainty. Reset the queue only after confirming the entire batch reached the destination.
