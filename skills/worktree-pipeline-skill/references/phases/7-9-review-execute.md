# Phases 7-9 — review triage, execute, code review

**Load when:** Step 7 is current — after the 6f overlap gate, through
execution (Step 8) and code review (Step 9). **WHAT:** reviewer triage and
the requirements detection gate (7), the `plan-execution-skill` execution
contract with staged-tree grep and probe-writing rules (8), and the code
review loop with its re-gate and capture rules (9).

## Step 7 — Plan review (adaptive)

You triage before delegating — from the ticket, the PLAN's Dependency &
Consumer Map, and the touched paths, select reviewers, then issue
**parallel Task calls** for the selected ones only (every Task prompt
carries the §Worker brief verbatim — the router owns that brief; a
selected reviewer absent from this session's agent list → skip it with a
note; per-skill installs may not carry every reviewer):

- `architecture-review-subagent` iff the Consumer Map has **cross-module
  nodes** (a consumer beyond the node itself). Default (inline arm): run
  the review in-session via skill `architecture-review-skill`
  (reviewer-baseline-skill first) — the Task-call route is the opt-in
  subagent arm.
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

## Step 8 — Execute

Run `plan-execution-skill --inline` with `PLANS/PLAN-<KEY>.md` **inside
the worktree** — always pass the explicit PLAN path, never rely on
branch-name auto-detect (opt-in subagent arm: `plan-execution-skill`
--gate with the same explicit path). Plan review happened upstream in
Step 7 — the executor must not re-review. Gate sequence, tier selection
(light default per phase; the run's last gate — the **ticket exit
gate** — is full), pass semantics, and memo format come from
`verification-loop-skill` §The gate contract (this pipeline defines none
of them); the executor commits + pushes per phase and writes the gate
memo.

**Staged-tree gate greps.** Gate and acceptance greps run against the
**staged tree**: stage only the intended phase files, then grep what is
staged with `git grep --cached <pattern>` — that is staged-tree evidence.
Grepping the working tree after `git add -A` is not staged-tree
evidence: a plain grep reads the working tree, including unstaged
edits and untracked noise, and `-A` may stage files the phase never
intended. `git grep --untracked` remains the form for a working-tree
check (an authoring-time grep before staging). Plain `git grep` skips
untracked files, so one run's PLAN verification passed on files grep
could not see.

**Probe-writing rules** (two rules keep a probe from reading as a pass
without searching):

- An alternation takes `-E`: by default `git grep` reads a basic regex,
  `|` is a literal, and the probe finds nothing on any tree and exits 1
  exactly as a real absence does.
- An **absence probe** (an old form should be gone) is run against the base tree first;
  the same pattern must match there before its staged result counts:
  `git grep -E -e '<pattern>' origin/<base> -- <paths>`
  exits 0 with the hit the base is known to carry, and only then does
  `git grep --cached -E -e '<pattern>' -- <paths>` exiting 1 count. A
  form this branch itself introduced has no base counterexample: probe
  `HEAD` (the commit before the edit) in place of `origin/<base>`. A
  counterexample that also reads 1 means the pattern is wrong, not the
  tree (betekk-skills #166: a form without `-E` read 0 against 0 on
  both trees, caught only by its base counterexample).

Every newly authored commit message passes the router's commit-message
gate summary (canonical contract in `civiltekk-git-commits-skill`)
before its push — inline AND delegated executors alike.

## Step 9 — Code review

Default — inline arm: invoke `code-review-inline-skill`; it owns
baseline-first, checklist resolution, and the review loop; the remainder
of this section describes the opt-in subagent arm:
`code-review-subagent` has `edit: deny` (bash is allowlisted to
read-only git, and its cwd is the session checkout, not the worktree) —
**you compute the diff** (`git diff origin/<base>...feat/<KEY>` and
`--stat`) and embed it (file list + hunks) in the Task prompt — the
prompt carries the §Worker brief verbatim. Fix findings: severity ≥
Major mandatory; Minor by judgment.

**Re-gate after review fixes**: fix commits land after the exit gate, so
before pushing a fix commit re-run the **full** gate once on the fixed tree,
pass the fix message through the commit-message gate, and append
its `tier=full` memo line — the final pushed SHA must carry a green
`tier=full` memo (a review-fix push without one breaks Step 10's
citation). Relay any non-empty `Requirements Gaps` array per Step 7's
relay rule before fixing.

**Capture is yours, not the reviewer's**: reviewers have no write
access — they return capture candidates as report content (a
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

**Bounded loop: max 2 fix-and-re-review iterations** — exhaustion →
halt per the router's Failure Policy.
