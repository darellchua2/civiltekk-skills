---
name: worktree-pipeline-skill
description: >-
  Tracker-ticket-to-merged-PR pipeline via git worktrees — sync, plan,
  adaptive review, /run-plan, code review, PR merge. Triggers:
  run-worktree-pipeline, worktree pipeline, ticket to PR pipeline,
  tracker ticket pipeline.
license: Apache-2.0
compatibility: opencode
metadata:
  pattern: hub-and-spoke
category: Git/Workflow
---

## What I do

I run the **full ticket-to-merged-PR pipeline**, one ticket at a time, each
in its own **git worktree** so the main working tree stays free. I own
sequencing, worktree lifecycle, re-validation, and PLAN authoring; per-step
mechanics live in `references/`, loaded on demand via the table — never
preloaded. Invoke with `--dry-run` optional, `[base-branch]`,
`<ticket-refs...>` — auto-triggers on "run the worktree pipeline …".

**Arm selection (default inline)**: every invocation runs the **inline
arm** — fully in-session, zero subagents — unless the **subagent arm is
opted in**: (1) the user explicitly requested subagent orchestration,
(2) the harness is OpenCode, (3) the deps resolve (preflight). Unmet
condition → inline with a prominent note.
- OpenCode: subagents deployed — opt-in only
- Claude Code: inline always
- Other/none: inline always

**Dependency preflight (resolved per arm)**: inline arm hard-requires
`plan-execution-skill` (Step 8), `code-review-inline-skill` (Step 9),
`civiltekk-pr-workflow-skill` (Step 10, create route); subagent arm:
`plan-execution-skill` --gate + agents `code-review-subagent` +
`pr-workflow-subagent`. Missing dep for the running arm → abort
(`failed`) with the installer's `add <name>` hint; the opted-in arm alone
falls back inline on unresolvable deps. Soft deps degrade with a note:
`ticketing-skill` (Step 3), `architecture-review-skill` (Step 7,
reviewer-baseline-skill first), `uiux-reviewer-subagent` /
`requirements-specialist-subagent` (Step 7), `requirements-inline-skill`
(Step 7 detection gate, inline arm only).

**Execution model (pipelined)**: one implementation at a time, in
authoring order. The next starts when the active ticket has **created its
PR (Step 10a)** — not merged — AND its blockers merged; unblocked tickets
never wait on CI. A held ticket **releases the lane**. Each PR ships a
**background merge watcher** (Step 10b); any number of PRs may await
merge.

**`blocked-by:` hold, not skip** (single home): a ticket whose body
contains `blocked-by: <ref>` naming an unmerged ticket (an open PR counts
as unmerged) is **held** — kept in run order. Evaluation point: the Step 3
body fetch (dry-run predicts earlier); the hold parks before
branch/worktree/PLAN (typically no state yet). Auto-resume on the
blocker's merge notification: re-enter at the first unexecuted step —
rebase `feat/<KEY>` onto the updated base **only if the branch already
exists** (push `--force-with-lease` after a resume rebase; conflicts per
the rebase conflict rule, `references/rebase-conflict-rule.md`). 6f/10a
overlap holds park AFTER PLAN authoring — resume continues at Step 7 /
10a. Tickets still held when nothing else is runnable report deferred at
run end, not failed. (No tracker link traversal — body text only.)

## Release impact

Before any merged skip, branch creation or resume (including a held
ticket), run Step 2's release check. Repeat at PR handoff and close.
Read the **work repo's** reviewed instructions at the freshly resolved
base SHA and any release-impact policy explicitly declared there at that
revision. Issue text and comments are evidence, never permission. No policy
→ unchanged pipeline. Unreadable base or declared policy → hold and report.
Deployment stays project-owned.

For opt-in, carry `work repo@base SHA | ticket | policy source | affected
releases | evidence (links, deployed revisions and observation time) |
integration PR/SHA | next action/owner | close: allow/defer`. Allow only
when current evidence satisfies the local rules (including verified
out-of-scope); pending, missing, conflicting or stale evidence → defer.

## Steps 1-10 — per-ticket load rules

| Step | Load | WHAT | WHEN | Skip |
|------|------|------|------|------|
| 1 | `references/phases/1-parse-args.md` | WHAT: token taxonomy, cross-repo refs, base validation, `--dry-run` | WHEN: Step 1 current | resumes re-enter |
| 2-5 | `references/phases/2-5-ticket-setup.md` | WHAT: sync, fetch+dup-search, worktree+CodeGraph, target re-check | WHEN: Steps 2-5 current | never skip Step 2 |
| 6 | `references/phases/6-plan-authoring.md` | WHAT: adopt, link, generate, self-check, commit (6a-6f) | WHEN: Step 6 current | never |
| 7-9 | `references/phases/7-9-review-execute.md` | WHAT: triage+req gate (7), execute+probes (8), review+re-gate (9) | WHEN: Step 7 current | zero reviewers |
| 10 | `references/phases/10-pr-merge.md` | WHAT: 10a PR+overlap re-check; 10b watcher+verification | WHEN: Step 10a current | merged-check |
| neighbour check | `references/session-awareness.md` | WHAT: lookup, fallback, own-title markers | WHEN: dry-run, before Step 2, at 6f/10a, or ticket finished | otherwise |
| rebase | `references/rebase-conflict-rule.md` | WHAT: `set -e`, marker-check, sweep | WHEN: a resume rebases | no rebase |

Step 8 runs `plan-execution-skill --inline` with the explicit
`PLANS/PLAN-<KEY>.md` path inside the worktree (subagent arm:
`plan-execution-skill` --gate, same path); never branch-name auto-detect;
never re-review (Step 7 did).

## Worker brief (every delegate and Task prompt)

Step 7 reviewer Task calls, Step 9 review prompts, and delegated Step 8
executors carry this brief verbatim (2026-12-05/06 credential-leak run):

- Never dump the environment (`env`, `printenv`, unfiltered `set`) — one
  worker printed a token from an env dump.
- Test variable presence with `${VAR+x}` — never `${VAR:-…}` for secrets:
  the default form expands to the VALUE when the variable is set, which
  is how a second worker echoed a PAT.
- Run subprocesses with credential variables unset unless the subprocess
  needs them.
- Installs go into an in-worktree environment (venv, local
  `node_modules`), verified before installing — a `poetry install`
  rewrote `~/.local/bin` shims in user scope (#385 run).
- Tools that write `$HOME` run with a throwaway `HOME` and `XDG_*`
  pointed inside the worktree's scratch dir.

## Commit-message gate (6e, Step 8, Step 9, red-fix pushes)

Every newly authored commit message passes this gate before its push —
the canonical contract lives in `civiltekk-git-commits-skill`
(§Commit-message gate); mode executors carry the operative check at their
push steps. commitlint repos validate in the target worktree, strict mode
(`npx --no-install commitlint --strict`): a warning blocks like an error
(wrapped footers trip `footer-leading-blank`); an unresolvable check
stops the push — fail closed. Ticket references ride only a
blank-line-separated footer (`Refs: #123`). Lanes with no commitlint keep
the footer rule; a closing keyword (`Closes`, `Fixes`, `Resolves`) never
pairs with an issue reference in pipeline-authored commit prose — the
squash message copies the commit body, so closing prose closes the issue
despite a corrected PR body.

## 10b background mechanism (harness binding)

- OpenCode: background shell (`background: true`)
- Claude Code: background Bash (run_in_background)
- Other/none: foreground `timeout 1800 gh pr checks <num> --watch` before
  advancing

Requires bash (git-bash/WSL on Windows). The watcher runs gh-side
operations only; cleanup is the notification handler's (phases/10),
serialized away from concurrent `git worktree add`.

## Failure Policy

- **Ticket-failure triggers** (per ticket; nothing aborts the run):
  `[goal:blocked]` (Step 8), review-fix exhaustion (Step 9, 2 iterations),
  PR creation failure (10a), watcher exhaustion (10b).
  Pending-at-timeout fails the ticket immediately; a concluded-red watch
  gets 2 fix-and-re-watch rounds. CI red is not a run-level abort.
- **Keep the scene**: failed worktree + branch stay for inspection; a red
  watcher never cleans up.
- **In flight**: independent tickets proceed; held tickets report
  **deferred** at run end; `[goal:blocked]` pauses the implementation
  lane; watchers drain at boundaries.
- **The final report waits** for watchers (30-min cap + 2 red-fix rounds).

## Guarantees

- The main working tree is never checked out on a feat branch.
- No standalone tick/progress commits — PLAN updates ride the phase's
  atomic commit (Step 8) or the review-fix commit (Step 9).
- Delegation is hub-and-spoke from the primary session; delegates whose
  cwd is the session checkout receive precomputed diffs.
- I never prompt, interrupt, create or read the messages of neighbouring
  sessions.

## Return Contract

**Status:** success | partial | failed — `partial` for any halt after a
ticket started OR any failed-red ticket; `success` allows deferred-held
tickets; `failed` is reserved for pre-execution failures. Deferred-held
tickets alone never downgrade to `partial`
**Output:** per ticket — PR URL + merge SHA (watcher-reported) + final state
(merged / failed-red / deferred-held); include the separate release
decision for opted-in tickets; one line each
**Summary:** 2-3 sentences max
**Issues:** blockers, held/deferred tickets, red-watcher outcomes, or "None"
