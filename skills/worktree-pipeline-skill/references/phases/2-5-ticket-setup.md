# Phases 2-5 — ticket setup (sync, fetch, worktree, re-validate)

**Load when:** Steps 2-5 are the current steps for a ticket — after Step 1
parsing, before PLAN authoring. **WHAT:** per-ticket setup mechanics —
sync + branch cut with the merged-ticket check, ticket fetch/create with
the duplicate-target search, worktree creation with the conditional
CodeGraph index and the start transition, and re-validation with the
target-state re-check against the fresh base.

All git/gh run in the ticket's repo — `git -C <repo>` and
`gh ... -R <owner/name>` for foreign repos; session repo unchanged.

Before Step 2, check neighbours per `../session-awareness.md`.

## Step 2 — Sync + branch

`git fetch origin <base>`. Apply SKILL.md §Release impact **before**
the merged-ticket check. For opt-in, bring forward Step 3's ticket read
and blocker check. Verify linked PRs (including differently named heads),
ticket identity, merge SHA and delivered content on the base. A branch
name alone cannot establish delivery. Ambiguous delivery → hold.

Use the first matching row. Satisfied includes verified out-of-scope.

| Policy evidence | Integration delivered | Close | Action |
|---|---|---|---|
| no policy | any | default | default merged-ticket check |
| satisfied | no | allow | normal implementation |
| pending | no | defer | normal implementation with reference only |
| unverified | no | defer | normal implementation with reference only |
| satisfied | yes | allow | reconcile close once, skip implementation |
| pending | yes | defer | release follow-up only |
| unverified | yes | defer | hold for evidence, skip implementation |

For reconciliation use the post-merge ticket check in Step 10b without
starting a watcher or cleaning up the original branch.

**Release follow-up only**: record the existing merge and follow the
policy's resume rules. Missing evidence or no authorized next step →
hold with the blocker and owner. Hand off project-owned release work.
For authorized repo changes, cut a fresh short-lived branch and worktree
from the verified policy base (use a unique `<KEY>-followup-<n>` in
branch/path slots throughout, retaining the original ticket ID). Scope
Steps 4–10 to outstanding work. Never reuse, rebase or push to a merged
PR head, or re-implement a merged fix. Check existing follow-ups first
to avoid duplicates.

**Default merged-ticket check** (no policy):
`gh pr list --state merged --head feat/<KEY>` non-empty → the ticket is
already merged; report the skip with a note and advance to the next
ticket.

**Normal implementation** (either route): cut `git branch feat/<KEY> origin/<base>` (`<base>` = the
ticket repo's default branch unless an explicit base was resolved in
Step 1). If the
branch or worktree already exists (mid-pipeline failure leftovers OR a
held ticket resuming), report state and ask: prune / resume / refuse —
never clobber silently; **resume** is the held path (Step 1): rebase
`feat/<KEY>` onto the updated `origin/<base>` (push `--force-with-lease`
after the rebase; conflicts resolve per the rebase-conflict rule,
`../rebase-conflict-rule.md`) and
re-enter at the first unexecuted step.

Per `../session-awareness.md`, mark after the branch cut or approved resume.

## Step 3 — Ticket fetch/create

Existing ref → fetch its description
(`gh issue view N --json title,body`, with `-R <owner/name>` for
cross-repo refs; `tracker#N`/`repo/tracker#N` →
`gh issue view -R <TRACKER_REPO> N --json title,body`; tracker tickets
per `ticketing-skill` §MCP Availability Guard — degrade with a clear
report when the tracker is unavailable). Always fetch with `--json`:
the plain form dies on the sunset `projectCards` GraphQL field
(Projects classic), the `--json` form never queries it.

**Duplicate-target search (same repo, open AND closed)**: with the
description in hand, search this repo's tickets for a near-duplicate —
`gh search issues --repo <owner/name> "<key phrases>" --state open`
then `--state closed` (the search tool has no all-state; add
`--include-prs` so a delivered duplicate PR surfaces), or one
`gh issue list --repo <owner/name> --state all --search "<key
phrases>"` (`-R` on the issue-list form for tracker tickets). A duplicate
already delivered means this ticket's work may already be done —
verify on the base (Step 5) before any implementation. Why: two
18-minutes-apart duplicates (workflow-nodes #816/#817) got a full
agent run started on finished work because preflight only checked for
an existing branch. New work →
create the ticket first via `ticketing-skill` (`/create-ticket`), then
continue.

## Step 4 — Worktree

Locate the **main** checkout via
`git worktree list --porcelain | sed -n 's/^worktree //p' | head -1`
(NOT `$(git rev-parse --show-toplevel)` — that nests when invoked from a
worktree). Create `git worktree add <root>/<KEY> feat/<KEY>` — **always,
even when the ticket is in this repo**; `feat/<KEY>` was cut (Step 2) from
the **ticket repo's default branch** (Step 1's symbolic-ref rule) unless an
explicit `[base-branch]` was passed — per ticket repo in cross-repo runs.
`<root>` is
`$WORKTREE_PIPELINE_ROOT` when set (applies to ALL tickets — foreign
repos included, a documented asymmetry), else
`<ticket-repo>/../worktrees/` — derived from the ticket's repo, so
`repo/KEY` tickets get a worktree root beside their own checkout.
Pre-flight `git worktree list` for stale `<KEY>` entries.

**CodeGraph index (conditional)**: iff the ticket repo's checkout has
`.codegraph`, run `git -C <root>/<KEY> check-ignore -q .codegraph/` first — exit 0
(ignored on the ticket branch) → run `npx @colbymchenry/codegraph init -i`
**inside the new worktree** (before Step 5; 5–60s, index gitignored);
exit 1 → skip init entirely with a one-line note (".codegraph/ not
ignored in target repo — skipping init to keep commits clean") and
continue on the rg/grep fallback (any other `check-ignore` exit →
treat as the same soft-skip path); CLI absent or init failure → one-line
soft-skip note and continue on rg/grep. No `.codegraph/` in the ticket
repo's checkout → skip silently. Never write ignore entries (tracked
`.gitignore` edits stage into per-phase commits; per-worktree
`info/exclude` is not honored by linked worktrees). Never symlink the
main checkout's `.codegraph/` into the worktree — the index reflects the
main checkout's branch state and paths (sharing undocumented).

**Ticket start transition (worktree exists = work began)**: once the
worktree is created, tracker tickets get the `ticketing-skill` §Start
transition (check-first idempotent; GitHub issues = no-op with a note —
no status field, `Closes #N` covers close-on-merge). The Atlassian §MCP
Availability Guard applies — JIRA unavailable → report the transition
skipped, never block the run. A ticket that later fails or stays held
legitimately remains In Progress (`ticketing-skill` §Start honest-state
rule). `--dry-run` and `/worktree-pipeline-preview` stay read-only: they
stop before any mutation and never transition.

## Step 5 — Re-validate

Cross-check the ticket description once more against the
latest `origin/<base>` content **in the worktree**; if stale, update the
ticket and note deltas before proceeding. The re-validation includes the
**target-state re-check** on the fresh base, read against the ticket's
**requested end state**: a **removal target** (delete a file, rule,
symbol) is delivered when the probe no longer finds it — a file target:
`git cat-file -e "origin/<base>:<path>"`; a content target (a rule,
symbol, block): `git grep <pattern> origin/<base> -- <paths>`. An
**addition target** (create a missing file or symbol) is expected to be
ABSENT on the base — absence there is the precondition, not delivery;
it is delivered only when the probe already finds the end-state shape.
A **change target** probes the content and compares it to the end
state. Delivered → for opt-in return to Step 2's delivered rows for
any newly discovered integration; otherwise stop and report. Never
author a PLAN for finished
work. Why: a duplicate ticket had already delivered the target on the
base, and only a branch-existence check ran first (workflow-nodes
#816/#817).
