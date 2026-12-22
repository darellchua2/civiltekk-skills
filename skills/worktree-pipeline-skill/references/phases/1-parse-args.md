# Phase 1 — Parse arguments

**Load when:** Step 1 is the current step (before any mutation) — also on a
hold resume that re-enters mid-run. `--dry-run` stops at the end of this
phase. **WHAT:** argument parsing — flag strip, first-token taxonomy,
cross-repo (`repo/KEY`) and tracker-repo (`tracker#N`) ref resolution,
base-branch selection + validation, `--dry-run` predictions.

## Flags and the first token

- Leading `--`-flags are stripped before the first-token test (`--dry-run`
  is the only flag).
- The first token is a **base-branch** iff it fails the ticket regex
  `^(tracker#\d+|[\w.-]+/tracker#\d+|#\d+|[\w.-]+/[\w.-]+#\d+|[A-Z][A-Z0-9]+-\d+|[\w.-]+/[A-Z][A-Z0-9]+-\d+)$`
  **and is not purely numeric**.
- Full first-token taxonomy, in test order: `--`flags → ticket forms
  (`#N` GitHub · `owner/repo#N` cross-repo GitHub · bare numeric `N`
  (auto-`#N`) · `KEY` tracker · `repo/KEY` cross-repo tracker ·
  `tracker#N` tracker-repo GitHub · `repo/tracker#N` cross-repo work +
  tracker-repo ticket) → base-branch fallthrough. Every accepted token
  shape is listed here — a variant that matches none of them is the
  base-branch, never silently dropped.
- The `tracker#…` alternatives sit **before** the generic `owner/repo#N`
  in the regex — `tracker` is a reserved repo-segment word in this
  position; a GitHub repo actually named `tracker` must be referenced by
  an explicit full-`owner/repo#N` form that does not collide.
- Bare numerics (`351`) auto-normalize to GitHub issue refs (`#351`).
- Zero ticket refs → print usage and stop.

## `repo/KEY` cross-repo refs

`repo/KEY` (e.g. `acme-workflow-engine/ABC-123`) names a foreign repo:
resolve it to the sibling checkout `../<repo>` relative to the main
checkout; it must exist and be a git repo — missing → one batched user ask
for the local path, still unresolved → abort with a clear error. Bare
`KEY`/`#N`/`owner/repo#N` behave as before (session repo or named GitHub
repo). Everything repo-scoped downstream — base branch, its validation,
the worktree root, and the gh context — resolves **per ticket's repo**
(Steps 2–4 run `git -C <repo>` and `gh ... -R <owner/name>` for foreign
repos; the session repo is unchanged).

## `tracker#N` / `repo/tracker#N` tracker-repo refs

The ticket lives in the org's issue-tracker GitHub repo — `$TRACKER_REPO`,
resolved from the `WORKTREE_PIPELINE_TRACKER_REPO` env override
(`owner/name`), default `betekk/canvastekk-tracker` (the catalog author's
org tracker — set the override to your org's tracker repo).

- `tracker#N` works the **session repo** (branch `feat/N`, KEY `N`);
  `repo/tracker#N` works the sibling `../<repo>` checkout (same resolution
  and abort rules as `repo/KEY`).
- Ticket fetch/transition/close run against `$TRACKER_REPO`
  (`gh issue view -R <TRACKER_REPO> N --json title,body`); everything
  work-scoped — base branch, validation, worktree root, PR gh context,
  merged-ticket check — resolves per the **work repo**, exactly as
  `#N`/`repo/KEY` do.
- The normalized `$TICKET_ID` is the fully-qualified `<owner/name>#N`
  (e.g. `<owner>/<tracker-repo>#3982`) so the PR body's
  `Closes <TICKET_ID>` resolves cross-repo in the work repo.

## Base branch

- The base-branch sets **both** where feat branches are cut from AND the
  PR target. Default (omitted): repo default branch via
  `git symbolic-ref --short refs/remotes/origin/HEAD` (yields
  `origin/<base>`; strip the prefix; fallback `main`).
- **Validate the base** after resolving it (per repo for `repo/KEY`
  tickets): `git ls-remote --exit-code --heads origin <base>`; non-zero
  exit → abort with a clear error naming the attempted base (fail-fast —
  never reach Step 2 with a typo'd base).

## `--dry-run`

Print the resolved base (per repo), ticket execution order, per-ticket
predictions — merged / held-on-`blocked-by:` / held-on-open-PR-overlap —
which PRs will get background merge watchers, and the would-be
`feat/<KEY>` branch + worktree names (per repo), then stop before Step 2.
Read-only: no writes, no branch/worktree/remote mutations.

## `blocked-by:` hold — parse-time pointer

The `blocked-by:` check is a **hold, not skip**, evaluated at parse time:
if a ticket's body names a blocker that is not yet merged (an open PR
counts as unmerged), the ticket is held — reported held, kept in run
order. Evaluation point: the Step 3 body fetch (dry-run predicts it
earlier); a hold parks with whatever state exists — typically none, before
branch/worktree/PLAN. The hold/resume mechanics — the
notification-triggered re-entry at the first unexecuted step, the resume
rebase (`--force-with-lease`, branch-exists condition), the 6f/10a
overlap-hold contrast, and the deferred-at-run-end rule — single-home in
the router execution model: a resume re-entering here must not treat the
held ticket as skipped just because parsing completed. Resume rebases
resolve conflicts per the rebase-conflict rule
(`../rebase-conflict-rule.md`). (No tracker link traversal — body text
only.)
