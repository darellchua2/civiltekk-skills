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

I run the **full ticket-to-merged-PR pipeline**, one ticket at a time, each in
its own **git worktree** so the main working tree stays free. I am the
orchestrator: heavy knowledge lives in the skills/subagents I drive
(`ticketing-skill` for new tickets, `plan-execution-skill` --inline by
default (`plan-execution-skill` --gate on explicit subagent opt-in) for
execution, skill `civiltekk-pr-workflow-skill` create route by default
(`pr-workflow-subagent` on the opt-in subagent arm) for the PR) — I own
sequencing, PLAN authoring, worktree lifecycle, and re-validation.

Invoke with ticket refs: `--dry-run` optional, `[base-branch]`,
`<ticket-refs...>` — auto-triggers on "run the worktree pipeline …"
(frontmatter triggers unchanged).

## Step 1 — Parse arguments

- Leading `--`-flags are stripped before the first-token test (`--dry-run`
  is the only flag).
- First token is a **base-branch** iff it fails the ticket regex
  `^(tracker#\d+|[\w.-]+/tracker#\d+|#\d+|[\w.-]+/[\w.-]+#\d+|[A-Z][A-Z0-9]+-\d+|[\w.-]+/[A-Z][A-Z0-9]+-\d+)$`
  **and is not purely numeric**. Full first-token taxonomy, in test order:
  `--`flags → ticket forms (`#N` GitHub · `owner/repo#N` cross-repo GitHub ·
  bare numeric `N` (auto-`#N`) · `KEY` tracker · `repo/KEY` cross-repo
  tracker · `tracker#N` tracker-repo GitHub · `repo/tracker#N` cross-repo
  work + tracker-repo ticket) →
  base-branch fallthrough. Every accepted token shape is listed here — a
  variant that matches none of them is the base-branch, never silently
  dropped. The `tracker#…` alternatives sit **before** the generic
  `owner/repo#N` in the regex — `tracker` is a reserved repo-segment word in
  this position; a GitHub repo actually named `tracker` must be referenced
  by an explicit full-`owner/repo#N` form that does not collide.
- Bare numerics (`351`) auto-normalize to GitHub issue refs (`#351`).
- **`repo/KEY` cross-repo refs** (`acme-workflow-engine/ABC-123`) name
  a foreign repo: resolve it to the sibling checkout `../<repo>` relative to
  the main checkout; it must exist and be a git repo — missing → one batched
  user ask for the local path, still unresolved → abort with a clear error.
  Bare `KEY`/`#N`/`owner/repo#N` behave exactly as before (session repo or
  named GitHub repo). Everything repo-scoped downstream — base branch, its
  validation, the worktree root, and the gh context — resolves **per
  ticket's repo** (Steps 2–4 run `git -C <repo>` and `gh ... -R
  <owner/name>` for foreign repos; the session repo is unchanged).
- **`tracker#N` / `repo/tracker#N` tracker-repo refs**: the ticket lives in
  the org's issue-tracker GitHub repo — `$TRACKER_REPO`, resolved from the
  `WORKTREE_PIPELINE_TRACKER_REPO` env override (`owner/name`), default
  `betekk/canvastekk-tracker` (the catalog author's org tracker — set the
  override to your org's tracker repo). `tracker#N` works the **session repo**
  (branch `feat/N`, KEY `N`); `repo/tracker#N` works the sibling
  `../<repo>` checkout (same resolution and abort rules as `repo/KEY`).
  Ticket fetch/transition/close run against `$TRACKER_REPO`
  (`gh issue view -R <TRACKER_REPO> N --json title,body`); everything
  work-scoped — base branch, validation, worktree root, PR gh context,
  merged-ticket check — resolves per the **work repo**, exactly as `#N`/`repo/KEY` do. The
  normalized `$TICKET_ID` is the fully-qualified `<owner/name>#N`
  (e.g. `<owner>/<tracker-repo>#3982`) so the PR body's
  `Closes <TICKET_ID>` resolves cross-repo in the work repo.
- Zero ticket refs → print usage and stop.
- The base-branch sets **both** where feat branches are cut from AND the PR
  target. Default (omitted): repo default branch via
  `git symbolic-ref --short refs/remotes/origin/HEAD` (yields
  `origin/<base>`; strip the prefix; fallback `main`).
- **Validate the base** after resolving it (per repo for `repo/KEY`
  tickets): `git ls-remote --exit-code --heads origin <base>`; non-zero exit
  → abort with a clear error naming the attempted base (fail-fast — never
  reach Step 2 with a typo'd base).
- **`--dry-run`**: print the resolved base (per repo), ticket execution
  order, per-ticket predictions — merged / held-on-`blocked-by:` /
  held-on-open-PR-overlap — which PRs will get background merge watchers,
  and the would-be `feat/<KEY>` branch + worktree names (per repo), then
  stop before Step 2. Read-only: no writes, no branch/worktree/remote
  mutations.
- **Arm selection (default inline — capability binding per AGENTS.md
  §Portability contract)**: every invocation runs the **inline arm** —
  fully in-session, zero subagents — unless the **subagent arm is opted
  in**, which requires ALL three: (1) the user explicitly requested
  subagent orchestration, (2) the harness is OpenCode, (3) the subagent
  deps resolve (preflight below). Any unmet condition → run inline with a
  prominent note (requested-but-unavailable → say so and proceed inline;
  never abort on a subagent-arm miss once the inline deps resolve).
  - OpenCode: subagent tool + deployed agents — opt-in only
  - Claude Code: subagents not wired for this skill — inline always
  - Other/none: inline always
- **Dependency preflight (per-skill installs, resolved per arm)**: the
  inline arm (the default) hard-requires skill
  `plan-execution-skill` (Step 8, any mode) + skill `code-review-inline-skill`
  (Step 9 — the wrapper resolves the deployed `agents/code-review-subagent.md`
  checklist itself) + skill `civiltekk-pr-workflow-skill` (Step 10, create
  route), resolved by the skill loader. The
  opt-in subagent arm hard-requires skill `plan-execution-skill` --gate
  (Step 8) and agents `code-review-subagent` (Step 9) +
  `pr-workflow-subagent` (Step 10). Any missing dep for the arm actually
  running → abort (`failed`) with the install hint
  `npx github:darellchua2/civiltekk-opencode-claude-skills add <name>`
  (sole exception: the opted-in subagent arm with unresolvable deps falls
  back inline per the arm-selection rule). Soft deps
  degrade with a note: `ticketing-skill` (only for new-work tickets,
  Step 3), `architecture-review-subagent` / `uiux-reviewer-subagent` /
  `requirements-specialist-subagent` (Step 7 skip-with-note rule),
  `requirements-inline-skill` (inline arm only — the Step 7 detection gate
  is a quality gate, not a correctness backstop; skip-with-note when
  absent). The
  inline arm routes architecture review to skill `architecture-review-skill`
  (reviewer-baseline-skill first) instead of the deployed agent file.
- **Execution model (pipelined)**: ticket order = authoring order, but only
  **one implementation runs at a time**. The next ticket's implementation
  starts once the active ticket has **created its PR (Step 10a)** — not once
  it merges — AND this ticket's own blockers (below) have merged; unblocked
  tickets never wait on CI. A held ticket (blocked-by, 6f, or 10a overlap)
  **releases the implementation lane** — the next implementable ticket
  starts immediately. Each PR ships with a **background merge
  watcher** (Step 10b), so any number of PRs may be awaiting merge
  concurrently while the next implementation proceeds.
- **`blocked-by:` hold, not skip**: if a ticket's body contains
  `blocked-by: <ref>` naming a ticket that is not yet merged (an open PR
  counts as unmerged), **hold** it — report as held, keep it in run order.
  Evaluation point: the Step 3 body fetch (dry-run predicts it earlier); a
  blocked-by hold parks with whatever state exists — typically none, before
  branch/worktree/PLAN. **Auto-resume** when the blocker's merge
  notification arrives: re-enter at the first unexecuted step — rebase
  `feat/<KEY>` onto the updated base **only if the branch already exists**
  (push `--force-with-lease` after a resume rebase; conflicts resolve per
  the §Rebase conflict rule). Contrast: 6f/10a
  overlap holds park AFTER PLAN authoring, so their resume continues at
  Step 7 / 10a. Tickets still held when nothing else is runnable are
  reported deferred at run end, not failed. (No tracker link traversal —
  body text only.)

## Steps 2-10 — per ticket (in order)

2. **Sync + branch** (all git/gh run in the ticket's repo — `git -C <repo>`
   and `gh ... -R <owner/name>` for foreign repos; session repo unchanged):
   `git fetch origin <base>`. **Merged-ticket check**:
   `gh pr list --state merged --head feat/<KEY>` non-empty → the ticket is
   already merged; report the skip with a note and advance to the next
   ticket. Otherwise cut `git branch feat/<KEY> origin/<base>` (`<base>` = the
   ticket repo's default branch unless an explicit base was resolved in
   Step 1). If the
   branch or worktree already exists (mid-pipeline failure leftovers OR a
   held ticket resuming), report state and ask: prune / resume / refuse —
   never clobber silently; **resume** is the held path (Step 1): rebase
   `feat/<KEY>` onto the updated `origin/<base>` (push `--force-with-lease`
   after the rebase; conflicts resolve per the §Rebase conflict rule) and
   re-enter at the first unexecuted step.
3. **Ticket fetch/create**: existing ref → fetch its description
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
4. **Worktree**: locate the **main** checkout via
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
5. **Re-validate**: cross-check the ticket description once more against the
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
   state. Delivered → stop and report, never author a PLAN for finished
   work. Why: a duplicate ticket had already delivered the target on the
   base, and only a branch-existence check ran first (workflow-nodes
   #816/#817).
6. **PLAN authoring** (self-contained — this skill owns it; see §PLAN
   Authoring): adopt/generate the ticket-scoped PLAN in the worktree, run the
   atomicity self-check, commit and push it on `feat/<KEY>`.
7. **Plan review (§Adaptive Review)**: you triage before delegating — from
   the ticket, the PLAN's Dependency & Consumer Map, and the touched paths,
   select reviewers, then issue **parallel Task calls** for the selected
   ones only (every Task prompt carries the §Worker brief verbatim; a
   selected reviewer absent from this session's agent list →
   skip it with a note; per-skill installs may not carry every reviewer):
   - `architecture-review-subagent` iff the Consumer Map has **cross-module
     nodes** (a consumer beyond the node itself). Default (inline arm): run
     the review in-session via skill `architecture-review-skill`
     (reviewer-baseline-skill first) — the Task-call route below is the
     opt-in subagent arm.
   - `uiux-reviewer-subagent` iff **frontend signal** (tsx/jsx/vue/svelte/css
     files, components/pages/app paths, UI keywords in the diff).
   **Requirements detection gate (before reviewer selection)**: run the
   inline skill `requirements-inline-skill` — its decision tree inspects
   the ticket + PLAN acceptance criteria (thin set, ambiguity markers,
   conflicting ACs) plus the triage outcome (zero reviewers selected on
   new-work tickets) and either skips with a one-line reason or
   interrogates the ACs inline (grilling-shaped, answers applied to the
   ticket/PLAN before reviewers run). This is data-driven AC
   interrogation, NOT a PLAN review by requirements-specialist — the
   stage-mismatch decision stands. Inline arm: the skill degrades soft
   with a note when absent (quality gate, not a correctness backstop);
   subagent arm: skip the gate.
   No proactive requirements review — requirements coverage is
   reviewer-owned: each selected reviewer verifies the PLAN against the
   ticket's stated requirements and emits **Requirements Gaps** for
   anything missing or ambiguous (never a silent assumption). A thin-map
   backend ticket may select zero reviewers — Step 9 code review
   (unconditional) backstops, and the detection gate above covers AC
   quality when no reviewer runs.
   **Requirements Gaps relay**: any reviewer (here or Step 9) returning a
   non-empty `Requirements Gaps` array → relay it (inline arm: invoke
   `requirements-inline-skill` Mode R — it loads the deployed
   `requirements-specialist-subagent.md` as checklist; subagent arm:
   delegate to `requirements-specialist-subagent` **Mode R**) and apply
   the answers to the PLAN before proceeding (max 2 relay rounds — agent
   contract bound; skill/agent absent → surface the gaps to the user
   directly and proceed on their answers).
   Triage assumptions (stated, not hidden): a thin Consumer Map may skip
   architecture review, so author the map honestly at Step 6.
   `coverage-subagent` is NOT part of plan review — it is a coverage
   *reporting* agent, so reviewing a pre-implementation PLAN is a stage
   mismatch (nothing measurable exists yet). Apply findings to the
   PLAN; re-review only when findings were structural. Zero selected
   reviewers → skip delegation entirely.
8. **Execute**: run `plan-execution-skill --inline` with
   `PLANS/PLAN-${KEY}.md` **inside the worktree** — always pass the explicit
   PLAN path, never rely on branch-name auto-detect (opt-in subagent arm:
   `plan-execution-skill` --gate with the same explicit path). Plan review
   happened upstream in Step 7 — the executor must not re-review. Gate
   sequence, tier selection (light default per phase; full per
   `verification-loop-skill` §Tiered gating), pass semantics, and memo
   format come from `verification-loop-skill` §The gate contract (this
   skill defines none of them); the executor commits + pushes per phase and
   writes the gate memo, and the run's last gate — the **ticket exit
   gate** — is full. Gate and acceptance greps run against the **staged
   tree**: stage only the intended phase files, then grep what is staged
   with `git grep --cached <pattern>` — that is staged-tree evidence.
   Grepping the working tree after `git add -A` is not staged-tree
   evidence: a plain grep reads the working tree, including unstaged
   edits and untracked noise, and `-A` may stage files the phase never
   intended. `git grep --untracked` remains the form for a working-tree
   check (an authoring-time grep before staging). Plain `git grep` skips
   untracked files, so one run's PLAN verification passed on files grep
   could not see. Two rules keep a probe from reading as a pass without
    searching. An alternation takes `-E`: by default `git grep` reads a
    basic regex, `|` is a literal, and the probe finds nothing on any
    tree and exits 1 exactly as a real absence does. An **absence probe**
    (an old form should be gone) is run against the base tree first;
    the same pattern must match there before its staged result counts:
    `git grep -E -e '<pattern>' origin/<base> -- <paths>` exits 0 with
    the hit the base is known to carry, and only then does
    `git grep --cached -E -e '<pattern>' -- <paths>` exiting 1 count. A
    form this branch itself introduced has no base counterexample: probe
    `HEAD` (the commit before the edit) in place of `origin/<base>`. A
    counterexample that also reads 1 means the pattern is wrong, not the
    tree (betekk-skills #166: a form without `-E` read 0 against 0 on
    both trees, caught only by its base counterexample). Every
   newly authored commit message passes the §Commit-message gate before
   its push — inline AND delegated executors alike.
9. **Code review** (default — inline arm: invoke `code-review-inline-skill`; it owns
   baseline-first, checklist resolution, and the review loop; the remainder
   of this section describes the opt-in subagent arm): `code-review-subagent` has `edit: deny` (bash is allowlisted to read-only git, and its cwd is the session checkout, not the worktree) — **you compute
   the diff** (`git diff origin/<base>...feat/<KEY>` and `--stat`) and embed
   it (file list + hunks) in the Task prompt — the prompt carries the
   §Worker brief verbatim. Fix findings: severity ≥
   Major mandatory; Minor by judgment. **Re-gate after review fixes**: fix
   commits land after the exit gate, so before pushing a fix commit re-run
   the **full** gate once on the fixed tree, pass the fix message through
   the §Commit-message gate, and append its `tier=full` memo
   line — the final pushed SHA must carry a green `tier=full` memo (a
   review-fix push without one breaks Step 10's citation). Relay any
   non-empty `Requirements Gaps` array per Step 7's relay rule before fixing.
   **Capture is yours, not the reviewer's**: reviewers have no
   write access — they return capture candidates as report content (a
   `Capture candidates:` block, shape per `reviewer-baseline-skill`
   §Mandatory Post-Review Learning Gate). After the bounded review loop and
   before Step 10a, triage every candidate through `civiltekk-memory-skill`
   — a gate edit, a `docs/runbooks.md` or `docs/decisions.md` entry, or
   nothing — and commit what survives: a doc entry rides a `docs(…)`
   commit, together with any PLAN re-ticks / gate-memo appends from review
   fixes — that commit's tree is docs-only and its memo names the gated
   implementation SHA Step 10a cites. A gate edit is code-shaped: it lands
   as its own fix commit and takes the re-gate rule. If any tracked file
   restates the capture rule, refresh it in the docs commit.
   **Bounded loop: max 2
   fix-and-re-review iterations** — exhaustion → halt per §Failure Policy.
10. **PR + merge watching** — split: 10a foreground, 10b background.
    **10a — PR creation (foreground).** Default (inline arm): invoke skill
    `civiltekk-pr-workflow-skill` (create route) — it owns framework
    detection, the gate-memo check, the PR body, and the semver label; the
    pipeline pins below (target `<base>`, the `tier=full` memo citation,
    `Closes <TICKET_ID>`) still apply, and the merge watcher is 10b's
    background shell (never a subagent); the remainder of this section
    describes the subagent arm. First the **authoritative overlap
    re-check** (the §6f early leg is advisory only): `comm -12` of
    `git -C <ticket-repo> diff --name-only origin/<base>...feat/<KEY> | sort`
    against each earlier
    in-run ticket's still-open PR diff (per repo, likewise sorted) —
    non-empty → hold ticket
    N pre-PR (worktree kept); auto-resume on that PR's merge notification:
    rebase (conflicts per the §Rebase conflict rule), re-run the full gate
    (the SHA changes), push
    `--force-with-lease`, then create the PR. A PR
    that would show merge conflicts because an earlier in-run PR merged
    inside the 6e→10a window (stale base) classifies the same way —
    overlap-hold, never a failed ticket. Clear → `pr-workflow-subagent`
    creates the PR **target
    `<base>`** — the Task prompt MUST state gates are green by citing the
    final `GATE <short-sha> tier=full` memo line for the pushed SHA from the PLAN's
    `## Trace` section (that citation IS the pipeline-mode gate memo per
    `verification-loop-skill` §Gate memo; a `tier=light` line is phase
     evidence and never satisfies this citation) and instruct it to skip its
    steps 2 / 2.5 / 3 / 4: run-plan verified the gate per phase, docstrings
    were filled before the gate, coverage badges
    stay out (README must not change after Step 9 review — CI carries the
    coverage signal), and the PLAN is ticked and committed; the CI gate
    below is the merge decision. The Task
    prompt MUST instruct it to include `Closes <TICKET_ID>`
    in the PR body (keep the `#` — `Closes #366`, not `Closes 366`; for
    `tracker#N` tickets `<TICKET_ID>` is already the fully-qualified
    `owner/name#N` form — use it verbatim; must
    predate the merge). On PR creation the orchestrator **advances to the
    next implementable ticket** — it does NOT wait for CI (Step 1 execution
    model).
    **10b — merge watcher (background).** Spawn a background shell (harness
    binding below) that: `timeout 1800 gh pr checks -R <owner/name> <num>
    --watch` (GNU
    coreutils; macOS: `gtimeout`) — 30-minute timeout; merge only when green
    with `gh pr merge -R <owner/name> <num> --squash` — the `feat/<KEY>` head is
    short-lived, so squash is the classifier verdict
    (`civiltekk-pr-workflow-skill` merge route, `references/merge.md`
    §Phase 1 head-class rule); capture the merge
    SHA via `gh pr view -R <owner/name> <num> --json mergeCommit`; report the outcome to the
    main session (merge SHA on success; the failing check names on red).
    **Red-verdict guard — the rollup authorizes the merge, never the exit
    code alone.** Whatever the watch's exit status, count the red
    `statusCheckRollup` conclusions before any merge:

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
    **Run-based verification — merge on the run's own attempt, not the
    checks view.** The rollup guard reads checks as GitHub reports them; a
    rerun or a just-pushed head leaves that view stale. Before
    `gh pr merge`, confirm the exact workflow run for the current head SHA
    concluded `success` on its current attempt: after a `gh run rerun`,
    wait for the new attempt to start, `gh run watch <run-id>`, and merge
    only on that attempt's `<attempt> completed success`
    (`gh run view <run-id>` shows the attempt and the conclusion). Why:
    `gh pr checks --watch` exited 0 twice on 2026-12-19
    (betekk/canvastekk-frontend-nextjs#5206,
    betekk/canvastekk-devops#2038) while a required check had failed or
    been cancelled — the checks view carries the previous attempt's
    conclusion until the rerun reports, so the only reliable merge signal
    is the run's own completed-success reading.
    The `-R <owner/name>` flags are mandatory — the watcher runs
    unattended, so prose scoping rules elsewhere never reach it (session
    repo ≠ ticket repo for `repo/KEY` tickets).
    Zero reported checks (the watch exits non-zero with "no checks
    reported") → run the lane discovery on the PR base, matching EITHER
    trigger kind anywhere in the workflow files, so both block and list
    YAML forms surface:
    `git grep -ilE '(pull_request|push)' "origin/<base>" -- .github/workflows`
    Discovery is deliberately broad — a prose mention such as a `git
    push` step over-matches, which is the safe direction for discovery.
    The final decision then separates cleanly:
    - Any discovery hit — a validation workflow, or an uncertain
      trigger — means zero fired checks is a trigger gap, not a pass:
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
    Red or pending-at-timeout → report and stop. The watcher performs **gh-side
    operations only** — watch → merge → SHA capture → report; it performs
    **no local git mutations** (worktree/ref mutations are the main
    session's, below, keeping them serialized away from concurrent
    `git worktree add` calls).
    **Notification handling** — main session, at step/ticket boundaries
    only (never mid-Task: a Step 8 run-plan or Step 9 review may run many
    minutes), in arrival order, each notification exactly once. On a merge
    notification: report the merge SHA, then run the cleanup the watcher
    must not — `git -C <ticket-repo> worktree remove <root>/<KEY>`, purge
    the worktree from the opencode registry (below), delete the remote
    branch, and `git -C <ticket-repo> fetch` in the ticket
    repo's main checkout (**fetch-only** — never
    `pull` in the user's main worktree; uncommitted state may conflict);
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
    Tracker tickets: ensure exactly one `ticketing-skill` §Close transition to
    Done — check the ticket status first, transition only if still open. On
    a red notification: the fix is queued for the next boundary (immediate
    if idle), bounded at **2 fix-and-re-watch rounds per ticket**; red-fix
    pushes ride Step 9's re-gate rule (re-gate plus the
    §Commit-message gate) — run the **full** gate once on the
    fixed tree and append its green `tier=full` memo for the new final SHA
    before re-watch (the 10a citation names the final pushed SHA).
    Harness binding (§Portability contract) for the background mechanism:
    - OpenCode: background shell (`background: true`) with completion
      notification.
    - Claude Code: background Bash (run_in_background).
    - Other/none: foreground `timeout 1800 gh pr checks <num> --watch`
      before advancing (the pre-#560 behavior).
    Requires bash (git-bash/WSL on Windows).

## Worker brief (every delegate and Task prompt)

Step 7 reviewer Task calls, Step 9 review prompts, and delegated Step 8
executors carry this brief verbatim — workers leaked credentials or wrote
outside the worktree because nothing in their prompt forbade it
(2026-12-05/06 run):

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

## Rebase conflict rule (resume / 6f / 10a holds)

Every hold resume that rebases `feat/<KEY>` onto the updated base resolves
conflicts under this rule — why: a resolver that hit its own assertion
without stopping the shell staged its half-resolved file and
`git rebase --continue` buried conflict markers inside one commit (engine
#1855, caught and amended before the push).

1. The resolver runs under `set -e` — a failed assertion stops the chain
   instead of staging a half-resolved file.
2. Before `git add` + `git rebase --continue`, marker-check the resolved
   file — either `git diff --check` (reports `leftover conflict marker`
   while the path is unresolved) or a grep for the marker lines:
   `grep -nE '^(<{7}|={7}|>{7})' <file>` — non-empty output → keep
   resolving (the grep form also catches markers already staged or
   committed, which `git diff --check` does not).
3. After the rebase completes, sweep the whole branch — this must print
   nothing (git grep exits 1 on zero matches):
   `git grep -nE '^(<{7}|={7}|>{7})' $(git rev-list "origin/<base>..HEAD")`

Requires bash (git-bash/WSL on Windows).

## Commit-message gate (6e, Step 8, Step 9, red-fix pushes)

Every newly authored commit message passes this gate before its push —
the PLAN commit (6e), each phase commit (Step 8, inline AND delegated),
review fixes (Step 9), and CI red-fix pushes (they ride Step 9's re-gate
rule). The canonical contract lives in `civiltekk-git-commits-skill`
(§Commit-message gate); the mode executors (`plan-execution-skill`
inline and gate) carry the operative check at their own push steps.

- **Repositories that use commitlint**: validate the exact message inside
  the target worktree — its own config, limits and presets apply; never
  hardcode one repository's lengths — in strict mode, e.g.
  `printf '%s\n' "$msg" | npx --no-install commitlint --strict` with the
  worktree as cwd. Fix every warning and error and re-run until it
  passes; a warning blocks the push like an error. If the configured
  check cannot run (commitlint unresolvable, broken config), stop and
  report why — fail closed, never push unvalidated. Why: an issue
  reference on the second line of a wrapped body triggered
  `footer-leading-blank` (a warning) even beside a correctly spaced
  footer, and the strict run exited 2 — three backend repos let such a
  message reach the push unvalidated.
- **Ticket references live only in a blank-line-separated footer**
  (`Refs: #123`) — never inline in the subject or body. Why: that footer
  is the form that passes the rule above; inline references warn.
- **Non-closing lanes keep the footer rule even when
  the repo has no commitlint**, and never pair a closing keyword
  (`Closes`, `Fixes`, `Resolves`) with an issue reference in
  pipeline-authored commit prose on any lane. Why: GitHub copies the
  commit body into the squash message, so a closing prose reference
  can close the issue even after the PR body was corrected — the
  accidentally-closing squash case from the 2026-12-05/06 run.

## PLAN Authoring (Step 6 detail)

All commands run **in the worktree** (`worktrees/<KEY>`), on `feat/<KEY>`.
`$TICKET_ID` is the normalized ref (`#123` or `PROJ-123`; `<owner/name>#N`
for `tracker#N` forms — the close-keyword-safe fully-qualified form);
`$KEY` is its alphanumeric form (`123` or `PROJ-123`).

### 6a. Adopt or rename an existing PLAN draft

Before generating from scratch, check whether an existing draft should be
adopted (avoids duplicate plans, preserves git history). Canonical filename:
`PLANS/PLAN-${KEY}.md` — Step 8 invokes this exact path. Drafts named
`PLAN-GIT-<issue-number>.md` or other variants are `git mv`'d to the
canonical form on adoption.

1. **Search candidates in `PLANS/` only** (never repo root — a root
   `PLAN.md` may belong to unrelated active work):
   `ls PLANS/PLAN.md PLANS/PLAN-DRAFT-*.md PLANS/TODO-*.md 2>/dev/null`
   Also prior-iteration canonical names (`PLANS/PLAN-GIT-*.md` etc.).
2. **Already adopted?** Canonical name exists → skip to 6d.
3. **Single candidate → auto-adopt** via `git mv` (preserves history):
   `git mv "PLANS/PLAN-DRAFT-<slug>.md" "PLANS/PLAN-${KEY}.md"`.
   Before auto-adopting a generic `PLANS/PLAN.md`, verify its `**Issue:**`
   header matches this ticket; mismatch → non-candidate + warn.
4. **Multiple candidates → prompt the user** which to adopt, via the `question`
   tool with this payload shape (instantiate options from the actual drafts —
   best three matches plus the decline option, keeping within the 2-4 option
   cap; keep payloads small per deployed `AGENTS.md` §Question Tool Payloads):

   ```json
   {
     "questions": [
       {
         "question": "Multiple PLAN drafts match this ticket. Which should be adopted as PLANS/PLAN-<KEY>.md?",
         "header": "PLAN draft adoption",
         "multiple": false,
         "options": [
           {
             "label": "Adopt <draft-name>",
             "description": "git mv the draft to the canonical PLANS/PLAN-<KEY>.md form and continue with it."
           },
           {
             "label": "Keep drafts in place",
             "description": "Adopt nothing now; generate a fresh PLAN from the ticket and leave the drafts for manual cleanup."
           }
         ]
       }
     ]
   }
   ```
5. **Non-adopted candidates → left in place with a warning** (user cleans up).
6. **No candidate / no `PLANS/` dir** → `mkdir -p PLANS`, continue to 6b.

> Note: 6a searches relative to the worktree cwd — drafts must be
> **committed to `<base>`** to be adoptable here; uncommitted main-worktree
> drafts are invisible by design.

### 6b. BRD/SRS draft linking

Document-ladder order: **BRD first, then SRS**. For each:

```bash
ls docs/brd/BRD-draft-*.md 2>/dev/null   # then docs/srs/SRS-draft-*.md
```

If drafts found, ask the user (via `question` — harness binding, §Portability contract: OpenCode `question` · Claude Code `AskUserQuestion` · Other/none — plain-reply ask, skip linking if unanswered) whether to link one, using this
payload shape (instantiate `<BRD|SRS>`, `<key>`, and the draft name per ladder
order):

```json
{
  "questions": [
    {
      "question": "Found <BRD|SRS> draft(s). Link one to this ticket's PLAN?",
      "header": "Draft linking",
      "multiple": false,
      "options": [
        {
          "label": "Link <draft-name>",
          "description": "Rename the draft to the <BRD|SRS>-<key> form, repoint its **PLAN**: header, and record the path for 6c header injection."
        },
        {
          "label": "Skip — no link",
          "description": "Leave drafts in place; continue with an empty doc path (backward-compatible)."
        }
      ]
    }
  ]
}
```

On link:
- Rename: `git mv docs/brd/BRD-draft-{slug}.md docs/brd/BRD-{key}.md`
  (plain `mv` + `git add` if untracked); same for SRS.
- Update the doc header `**PLAN**:` placeholder to `PLANS/PLAN-{key}.md`.
- Record `BRD_PATH` / `SRS_PATH` for header injection in 6c.
- Declined/absent → empty path (skip — backward-compatible).

### 6c. Generate the PLAN

Write `PLANS/PLAN-${KEY}.md` using this template:

```markdown
# PLAN: <title>

**Branch**: feat/<KEY>
**Issue**: <ticket URL>          ← + `**BRD**: <path>` / `**SRS**: <path>` lines when linked
**Base**: <base>

## Acceptance Criteria
- [ ] <checkable criteria from the ticket>

## Dependency & Consumer Map

_Before writing steps, list each touched file/module and who consumes it. Use `codegraph_explore` (its call paths list consumers) or `tofu graph` + grep (IaC)._

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `path/to/file`      | —                         | caller-A, module-B              | low/med/high |

## Implementation Phases

_Every step MUST be atomic and carry rationale. Reject any step missing a "Why"._

### Canonical step format
- [ ] **N.M** <single atomic action — verb + target + outcome>
    — **Why:** <what this unblocks / why it must precede others>
    — **Done when:** <objective, checkable completion signal>
    — **Consumers affected:** <who depends on this; none if N/A>

### Phase 1: <name>
- [ ] **1.1** <atomic action> (per canonical format)
…

## Technical Notes
<from ticket>

## Dependencies
<external dependencies / blocked-by tickets>

## Risks & Mitigation
<risks + mitigations>
```

**Step authoring rules** (enforced by 6d):
- **Atomic**: one reversible concern per step; two concerns → split.
- **Rationale mandatory**: every step has **Why**; a step without it is malformed.
- **Completion signal**: objective **Done when**, never subjective "done".
- **Consumers explicit**: blast radius visible to reviewers; "none" if isolated.
- **Checks that can fail**: a step that adds or changes a test or guard
  names a **Done when** check that fails on the unmodified tree; the
  execution evidence shows that failure before the step makes it pass. A
  check that already passes before the edit proves nothing.
- **Derived guards carry their fixture**: a guard that derives its input
  (parses a list or var block, scans files) ships a
  committed negative fixture showing it reports a violation — a manual
  proof recorded in the PLAN is not regression coverage.
- **Acceptance greps are referenced, not quoted**: a PLAN cites where a
  check's grep pattern lives (the ticket's AC line, the repo's lint rule)
  and states the intent; it never spells the raw pattern out. Why: a PLAN
  that quotes the pattern verbatim makes a no-exclusion run of that very
  grep fail on the PLAN itself (three repos in the 2026-12-05/06 run).

### 6d. Atomicity self-check (commit gate)

1. Read the PLAN back from disk.
2. For every `- [ ] **N.M**` / `- [x] **N.M**` step, confirm the three
   rationale lines follow it: `— **Why:**`, `— **Done when:**`,
   `— **Consumers affected:**`.
3. **Any step missing any field → do NOT commit.** Surface malformed steps
   (line number + text), fix, re-check. Gate must pass with zero malformed
   steps.
4. Also verify: Dependency & Consumer Map section exists; phase ordering
   matches the map's constraints; every Acceptance Criterion is addressed
   by ≥1 implementation step (catches silently forgotten requirements at
   authoring time — belt for thin-map tickets that select zero reviewers);
   every test/guard step's **Done when** fails on the unmodified tree, and
   every derived guard step names its committed negative fixture.
5. **Citations are read, not recalled**: every count and `file:line`
   citation in the PLAN was derived from the worktree at authoring time
   (`rg -c` for counts, `grep -n` for line numbers) — never copied from
   another PLAN or recalled from memory (why: two recalled citations in
   one PLAN — a `Superseded-by` count and line numbers from a sibling
   PLAN — survived authoring and were caught only by review, engine
   #1923). The same derivation duty covers the gate's own claims: run
   every sweep grep and derive its allowed-hit list from the post-edit
   tree before writing the done-when, and verify every cited issue number
   resolves in its named repo. After a roster or table-row removal, re-read
   the surrounding paragraph as a reader and sweep count words and
   positional referents ("three", "first two", "both") with the same rigor
   as the removed name — a name-keyed grep passes while stale ordinals
   remain. Phrase pins in wrapped markdown pin a single-line fragment, or
   normalize newlines (`tr '\n' ' ' < file | tr -s ' ' | grep -qiF …`)
   before grepping.
6. **No step writes to `LEARNINGS/`**: memory captures go to
   `docs/decisions.md`, `docs/runbooks.md`, or a gate skill — legacy
   LEARNINGS entries are read-only (repo memory policy, AGENTS.md §Project
   Memory); a step targeting `LEARNINGS/` is malformed.
7. **Deleting a pinned artifact re-points every pin in the same step**: when
   a PLAN removes a config artifact a guard greps, the same step re-points
   the guard at the surviving single source and its Done-when asserts the
   pin's survival — plus an absence guard that fails on the pre-edit tree;
   a dropped test can never fail (third occurrence of the pattern: #656's
   -v2 keys, #774's command template).

### 6e. Commit and push the PLAN

Stage only paths that exist, and fail loudly when the PLAN itself did not
stage — `git add A B C` rejects the whole pathspec list when any path is
missing, and `2>/dev/null` hid that failure: nothing was staged, the commit
failed, and the PLAN was never pushed (ifc-service-app #888):

```bash
set -e -o pipefail   # one failed check stops the chain — no silent partial staging
plan="PLANS/PLAN-${KEY}.md"
if [ -e "$plan" ]; then git add -- "$plan"; fi
if [ -d docs/brd ]; then git add -- docs/brd/; fi
if [ -d docs/srs ]; then git add -- docs/srs/; fi
if git diff --cached --quiet -- "$plan"; then
    echo "ERROR: $plan was not staged - refusing to commit without the PLAN" >&2
    exit 1
fi
git commit -m "docs(plan): add PLAN-${KEY}.md" -m "Refs: ${TICKET_ID}"
# Commit-message gate (§Commit-message gate): validate the exact queued
# message before the push — strict, the worktree's own config; any nonzero
# exit (warning, error, commitlint unresolvable) stops here, fail closed.
# Detection checks each config pattern on its own: a repo with only
# commitlint.config.mjs arms the gate even though .commitlintrc* is absent.
commitlint_gate=0
for f in commitlint.config.* .commitlintrc*; do
    if [ -f "$f" ]; then commitlint_gate=1; fi
done
if [ "$commitlint_gate" -eq 1 ] || grep -q '"commitlint"' package.json 2>/dev/null; then
    git show -s --format=%B HEAD | npx --no-install commitlint --strict
fi
git push -u origin "feat/${KEY}"
```

`/run-plan` commits implementation phases, not an untracked PLAN — an
untracked PLAN file would be lost on worktree removal, which is why this
step pushes it. The commit message passes the §Commit-message gate before
the push — the check runs inside the snippet above, before `git push` —
and the reference rides a blank-line-separated footer (the second `-m`
paragraph is exactly that), leaving the staging guards above untouched.

> Skipped by design in pipeline context: initial ticket progress comment
> (execution follows immediately; ticket updates flow through Step 5
> re-validation and pr-workflow) and the branch-workflow setup signal
> (pipeline runs assume an established repo; run `/create-ticket` standalone
> if you want that signal).

### 6f. Overlap hold gate (between 6e and Step 7)

**Early leg (advisory)**: while any earlier in-run ticket still has an open
PR, intersect that PR's branch diff with THIS ticket's PLAN **Dependency &
Consumer Map touch-set** (materialize the map's first-column file paths,
normalize, `sort` — `comm -12` needs sorted input; the map 6d just
validated — at this boundary the branch diff contains only the PLAN commit,
so a `comm -12` on branch diffs would be vacuous here). Non-empty
intersection → **hold** ticket N: keep the worktree, report held, and
auto-resume when that PR's merge notification arrives — rebase `feat/<KEY>`
onto the updated base (push `--force-with-lease` after the rebase; conflicts
per the §Rebase conflict rule) and
continue at Step 7, re-running the **full** gate iff the rebase touched
implementation commits (at this boundary the tree is PLAN-only — Step 8's
exit gate re-gates the real tree). Advisory default: an empty or missing
Consumer Map skips the early leg — worst case is a late hold at the 10a
authoritative check, never a wrong merge.

## Failure Policy

- **Ticket-failure triggers** (per ticket — nothing aborts the remaining
  run): the executor's `[goal:blocked]` terminal marker on the active
  ticket (Step 8), review-fix exhaustion after 2 iterations (Step 9), PR
  creation failure (Step 10a), or watcher exhaustion (Step 10b) — a
  pending-at-timeout watch fails the ticket immediately (pending CI has no
  concluded failure to fix; keep the worktree, report under Issues), while
  a concluded-red watch enters the 2 fix-and-re-watch rounds and fails the
  ticket once exhausted. CI red is
  **not** a run-level abort: a failed watcher fails that ticket
  only.
- **Keep the scene**: the failed ticket's worktree + `feat/<KEY>` branch
  stay in place for inspection (Step 2's prune/resume/refuse ask handles
  clean reruns); a red watcher never cleans up.
- **Tickets in flight when a ticket fails**: independent tickets proceed;
  dependent (held) tickets stay held and are reported **deferred** at run
  end. A `[goal:blocked]` on the active ticket pauses the implementation
  lane — background watchers keep running and notifications keep draining
  at boundaries.
- **Final report waits** for outstanding watchers (each bounded by the
  30-minute cap plus up to 2 red-fix rounds) before the Return Contract.
- **Return Contract semantics**: `partial` for any halt after a ticket has
  started OR any failed-red ticket; `success` allows deferred-held tickets
  (listed under Issues); `failed` is reserved for pre-execution failures
  (invalid base branch, zero tickets resolved, missing hard dependency from
  Step 1's preflight, unresolvable foreign repo).

## Guarantees

- One active implementation at a time; any number of background merge
  watchers. A ticket's worktree lives until its PR resolves — merge →
  cleaned up by the main session's notification handler; red → kept for
  fixes. Every merge is green-only; the watcher performs no local git
  mutations.
- Every ticket re-validated against latest `origin/<base>` before execution.
- The main working tree is never checked out on a feat branch.
- Every PLAN passes the atomicity self-check before commit.
- No standalone tick/progress commits at any step — PLAN updates ride the
  phase's atomic commit (Step 8) or fold into the review-fix commit
  (Step 9); the squash merge keeps PLAN noise out of release notes.
- Delegation is hub-and-spoke from the primary session (build agent allows
  `task: {"*": allow}`); delegates whose cwd is the session checkout (not the
  worktree) receive precomputed diffs.
- Each worktree gets a CodeGraph index when the main checkout has one
  (skipped with a note when the index would be unignored, the CLI is
  absent, or init fails).

## Return Contract

**Status:** success | partial | failed — deferred-held tickets alone do not
downgrade to `partial`; any failed-red ticket does
**Output:** per ticket — PR URL + merge SHA (watcher-reported) + final state
(merged / failed-red / deferred-held); one line each
**Summary:** 2-3 sentences max
**Issues:** blockers, held/deferred tickets, red-watcher outcomes, or "None"
