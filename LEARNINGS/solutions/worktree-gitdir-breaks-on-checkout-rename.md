# Worktree gitdir breaks when the checkout directory is renamed mid-run

A linked worktree's `.git` file holds an absolute `gitdir: <main>/.git/worktrees/<name>`
pointer. If the main checkout directory is renamed/moved while a pipeline runs,
every git command inside the worktree dies with
`fatal: not a git repository: <old>/.git/worktrees/<name>` — even though
`git -C <new-path> worktree list` still resolves fine from the main side.

Fix (2026-12-02, ticket #727): the pointer is one line — re-point it.

```bash
echo "gitdir: /new/path/to/repo/.git/worktrees/727" > /path/to/worktrees/727/.git
```

The main side's `.git/worktrees/<name>/gitdir` points back at the worktree,
which usually did not move — verify both ends before assuming corruption.

## Prevention

Push each phase promptly (the pipeline already mandates this) and snapshot
uncommitted worktree edits to `/tmp` the moment the checkout churns — the
branch and PLAN survive on the remote, but uncommitted phase work exists only
in the worktree. A `git clone` + re-point recovers everything that was pushed.

Evidence: `deploy/setup.sh` + `README.md` edits survived a mid-run
`civiltekk-skills` → `opencode-config-template` → back rename via a
`/tmp/opencode/ticket727-snapshot/` copy and the re-pointed gitdir.

Date: 2026-12-02
Confidence: high
Scope: worktree-pipeline runs, any multi-checkout workspace
