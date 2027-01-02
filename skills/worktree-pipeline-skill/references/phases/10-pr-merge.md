# Phase 10 — PR creation (10a) and merge watching (10b)

**Load when:** Step 10a is current — after the Step 8/9 exit gate and the
capture triage, at PR creation time; reload for 10b watcher verdicts and
merge notifications. **WHAT:** 10a foreground PR creation (overlap
re-check, pr-workflow route, memo citation) and 10b background merge
watching (watch → rollup count → run-attempt verification → merge), plus
the notification-driven cleanup the main session runs at boundaries.

## 10a — PR creation (foreground)

Use `../session-awareness.md` for a report-only neighbour check.

Default (inline arm): invoke skill `civiltekk-pr-workflow-skill` (create
route) — it owns framework detection, the gate-memo check, the PR body,
and the semver label; the pipeline pins below (target `<base>`, the
`tier=full` memo citation, ticket reference below) still apply, and the
merge watcher is 10b's background shell (never a subagent); the
subagent-arm route is `pr-workflow-subagent`. First the **authoritative
overlap re-check** (the §6f early leg is advisory only): `comm -12` of
`git -C <ticket-repo> diff --name-only origin/<base>...feat/<KEY> | sort`
against each earlier in-run ticket's still-open PR diff (per repo,
likewise sorted) — non-empty → hold ticket N pre-PR (worktree kept);
resume on that PR's merge notification: rebase (conflicts per the
rebase-conflict rule, `../rebase-conflict-rule.md`), re-run the full
gate (the SHA changes), push `--force-with-lease`, then create the PR. A
PR that would show merge conflicts because an earlier in-run PR merged
inside the 6e→10a window (stale base) classifies the same way —
overlap-hold, never a failed ticket. Clear → the PR is created **target
`<base>`** — the prompt MUST state gates are green by citing the final
`GATE <short-sha> tier=full` memo line for the pushed SHA from the PLAN's
`## Trace` section (that citation IS the pipeline-mode gate memo per
`verification-loop-skill` §Gate memo; a `tier=light` line is phase
evidence and never satisfies this citation) and instruct it to skip its
steps 2 / 2.5 / 3 / 4: run-plan verified the gate per phase, docstrings
were filled before the gate, coverage badges stay out (README must not
change after Step 9 review — CI carries the coverage signal), and the
PLAN is ticked and committed; the CI gate below is the merge decision.
Refresh SKILL.md §Release impact after any hold. Pass the decision to
either caller even when skipping step 4. On defer, require only
`Refs: <TICKET_ID>` and the pending action in the body, with no closing
keywords. Otherwise instruct it to include `Closes <TICKET_ID>` in the PR
body (keep the `#` — `Closes #366`, not `Closes 366`; for `tracker#N`
tickets `<TICKET_ID>` is already the fully-qualified `owner/name#N` form
— use it verbatim; must predate the merge). On PR creation the
orchestrator **advances to the next implementable ticket** — it does NOT
wait for CI (router execution model).

## 10b — merge watcher (background)

For opt-in, verify the rendered reference before starting or restarting
a watcher. Require a fresh pre-merge decision for the actual head and
base. Check PR title/body, commits, squash text and linked issues for
unintended closure. If deferred and any could close the ticket, or the
watcher cannot verify the decision, return to the main session without
merging. This applies even on the CI-less path.

Spawn a background shell (mechanism per the router's harness-binding
rows) that: `timeout 1800 gh pr checks -R <owner/name> <num> --watch`
(GNU coreutils; macOS: `gtimeout`) — 30-minute timeout; merge only when
green with `gh pr merge -R <owner/name> <num> --squash` — the
`feat/<KEY>` head is short-lived, so squash is the classifier verdict
(`civiltekk-pr-workflow-skill` merge route, `references/merge.md`
§Phase 1 head-class rule); capture the merge SHA via
`gh pr view -R <owner/name> <num> --json mergeCommit`; report the
outcome to the main session (merge SHA on success; the failing check
names on red).

**Red-verdict guard — the rollup authorizes the merge, never the exit code alone.**
Whatever the watch's exit status, count the red `statusCheckRollup`
conclusions before any merge:

```bash
gh pr view -R <owner/name> <num> --json statusCheckRollup \
  | jq '[.statusCheckRollup[] | select(.conclusion == "FAILURE" or .conclusion == "TIMED_OUT" or .conclusion == "CANCELLED")] | length'
```

Merge only when the watch exited 0 **and** the count is 0. `gh pr checks
--watch` exits 0 on a `CANCELLED` check (gh tallies cancellations apart
from failures and reads only its failed and pending counts for the exit
status), which merged betekk/canvastekk-frontend-nextjs#5239 on
2026-12-19 with its test run cancelled. Count above zero → red; zero on
a non-zero exit → not red — report for manual verdict rather than
auto-merge. `SKIPPED` and `NEUTRAL` are never red (GitHub marks
not-applicable jobs `SKIPPED`, so docs-only PRs carry them in the rollup
and stay green).

**Run-based verification — merge on the run's own attempt, not the checks view.**
The rollup guard reads checks as GitHub reports them; a rerun or a
just-pushed head leaves that view stale. Before `gh pr merge`, confirm
the exact workflow run for the current head SHA concluded `success` on
its current attempt: after a `gh run rerun`, wait for the new attempt to
start, `gh run watch <run-id>`, and merge only on that attempt's
`<attempt> completed success` (`gh run view <run-id>` shows the attempt
and the conclusion). Why: `gh pr checks --watch` exited 0 twice on
2026-12-19 (betekk/canvastekk-frontend-nextjs#5206,
betekk/canvastekk-devops#2038) while a required check had failed or
been cancelled — the checks view carries the previous attempt's
conclusion until the rerun reports, so the only reliable merge signal
is the run's own completed-success reading.

The `-R <owner/name>` flags are mandatory — the watcher runs
unattended, so prose scoping rules elsewhere never reach it (session
repo ≠ ticket repo for `repo/KEY` tickets).

**Zero reported checks** (the watch exits non-zero with "no checks
reported") → run the lane discovery on the PR base, matching EITHER
trigger kind anywhere in the workflow files, so both block and list
YAML forms surface:
`git grep -ilE '(pull_request|push)' "origin/<base>" -- .github/workflows`
Discovery is deliberately broad — a prose mention such as a `git
push` step over-matches, which is the safe direction for discovery.
The final decision then separates cleanly:
- Any discovery hit — a validation workflow, or an uncertain trigger —
  means zero fired checks is a trigger gap, not a pass:
  stop and report, never merge. A push-only validation lane never
  green-lights a checkless PR: it fires on the base after the merge,
  not on the PR, so a `push` match alone classifies nothing for the
  final decision.
- No lane at all — no workflow files, or only files without either
  trigger (a manual-only workflow runs nothing on this head) →
  genuinely CI-less for this PR → merge directly with the "no CI
  configured" note — only when the repo verifiably runs no
  applicable check for this head (the discovery above is that
  verification) and the local/static gate is green where the run
  produces one.

Red or pending-at-timeout → report and stop. The watcher performs
**gh-side operations only** — watch → merge → SHA capture → report; it
performs **no local git mutations** (worktree/ref mutations are the main
session's, below, keeping them serialized away from concurrent
`git worktree add` calls).

## Notification handling (main session, at boundaries only)

At step/ticket boundaries only (never mid-Task: a Step 8 run-plan or
Step 9 review may run many minutes), in arrival order, each notification
exactly once. On a merge notification: report the merge SHA, then run
the cleanup the watcher must not —
`git -C <ticket-repo> worktree remove <root>/<KEY>`, purge the worktree
from the opencode registry (below), delete the remote branch, and
`git -C <ticket-repo> fetch` in the ticket repo's main checkout
(**fetch-only** — never `pull` in the user's main worktree; uncommitted
state may conflict).

**opencode registry purge** — OpenCode keeps a `worktree` row plus a
phantom `project` row per worktree directory in
`~/.local/share/opencode/opencode.db` and never garbage-collects them;
any dangling path makes `opencode reload` fail whole-command with
`ENOENT ... FileSystem.realPath <dir>` (seen 2026-09-26 with 56 stale
rows from prior pipelines), so run this in the same cleanup step:

```bash
node -e 'const{DatabaseSync}=require("node:sqlite");const p=process.argv[1];const db=new DatabaseSync(process.env.HOME+"/.local/share/opencode/opencode.db");db.prepare("DELETE FROM worktree WHERE directory=?").run(p);db.prepare("DELETE FROM project WHERE worktree=?").run(p)' "<root>/<KEY>"
```

Requires Node ≥23.4 (`node:sqlite` built in); older Node fallback:
`sqlite3 ~/.local/share/opencode/opencode.db "DELETE FROM worktree WHERE directory='<root>/<KEY>';DELETE FROM project WHERE worktree='<root>/<KEY>'"`.

Refresh SKILL.md §Release impact after merge. On defer, report the
merge separately, record evidence and next action on the ticket, and
leave it open (no manual close or Done). Resume via Step 2. On allow,
check status and follow the policy's close procedure once, including
for previously deferred GitHub issues. Without a policy, tracker
tickets: ensure exactly one `ticketing-skill` §Close transition
to Done — check the ticket status first, transition only if still open.
On a red notification: the fix is queued for the next boundary
(immediate if idle), bounded at **2 fix-and-re-watch rounds per
ticket**; red-fix pushes ride Step 9's re-gate rule (re-gate plus the
commit-message gate) — run the **full** gate once on the fixed tree and
append its green `tier=full` memo for the new final SHA before re-watch
(the 10a citation names the final pushed SHA).

Per `../session-awareness.md`, unmark each ticket once it is merged, failed
or deferred; at run end, unmark any that remain.
