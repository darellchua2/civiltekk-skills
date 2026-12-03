# PLAN Done claims outrun the committed tree

- **Category**: anti-patterns
- **Confidence**: 0.95
- **Scope**: project
- **Date**: 2026-12-03
- **Summary**: PLAN "Done: files:" lists can outrun the committed tree — PLAN-582 3.3 claimed README.md / opencode_app/README.md / deploy/setup.sh count-sync edits that the branch diff (13 files) did not contain: the edits existed only as worktree-local changes and the phase commit's explicit `git add` list omitted them. The work-tree census then passed while the merge audit failed. **Rule:** before ticking a step whose Done lists files, run `git status --short` and reconcile EVERY listed file into the phase commit; cross-check the plan's Done-files list against `git diff base...HEAD --stat` at gate time. (Near-neighbor of plan-map-claims-verified-without-command — merge/bump acceptable.)
  Recurrence 2026-12-03 (PLAN-740): a review-driven fix edited `deploy/setup.sh` AFTER the phase-3 commit; phases 4-5 committed only their own files, so the pushed branch kept the stale code while the exit-gate full suite ran against the dirty working tree — the gate memo cited a SHA that did not contain the tested behavior. Caught only because the reviewer diffed `origin/dev...feat/740` and re-grepped HEAD (`git show HEAD:... | grep -c owner_real` → 0). **Extended rule:** a gate memo is only valid for a tree that is fully COMMITTED at memo time — after any post-phase fix, `git status --porcelain` must be empty before the memo, and the re-gate memo must cite the fix commit's SHA.
