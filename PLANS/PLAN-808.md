# PLAN: Routerize worktree-pipeline-skill into a hub-and-spoke router

**Branch**: feat/808
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/808
**Base**: dev

## Acceptance Criteria
- [x] Router body ≤ 8192 chars (`wc -c skills/worktree-pipeline-skill/SKILL.md`), weight line derived for the PR body
- [x] Every `references/phases/*.md` + `references/rebase-conflict-rule.md` named by a router load-table row and carries WHEN + WHAT; no preload instruction anywhere
- [x] Every-run contract resident in the router (arm selection + preflight, execution model, Worker brief verbatim, commit-gate summary, Failure Policy, Guarantees, Return Contract) — re-ticked on grep evidence after the Step-9 restore: `grep -c "never checked out on a feat branch"` = 1, `grep -c "No standalone tick/progress commits"` = 1, `grep -c "hub-and-spoke from the primary session"` = 1, all in SKILL.md; pins enforce all three (`tests/test_v2_pipeline_contract.bats` "Guarantees stay router-resident", green in the 886-test re-gate)
- [x] Description ≤50 words with trigger phrases preserved; frontmatter otherwise unchanged; `registry.json` byte-identical after `node installer/build-registry.mjs`
- [x] Per-phrase pin inventory listed in the atomic routerize commit; full bats suite green incl. re-pointed pins (`test_v2_pipeline_contract.bats`, `test_tiered_gating.bats`, portability guard decision applied) and the new load-rule guard
- [x] No roster change: README/setup.sh counts untouched

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/worktree-pipeline-skill/SKILL.md` | 2.x side files exist (load-table rows must resolve) | `tests/test_v2_pipeline_contract.bats` (~19 phrase-pin blocks), `tests/test_tiered_gating.bats` (4 tests), `tests/test_portability.bats` (binding-block scan), `skills/architecture-review-skill/SKILL.md` §6 (`worktree-pipeline-skill` Step 8 pointer), `skills/solution-docs-skill/SKILL.md:52` + `references/routes/brd.md` + `srs.md` (§6b anchors), `agents/requirements-specialist-subagent.md` (§6b), `installer/registry.json` (frontmatter), `deploy/skill-profiles.json` + preset (name-level), `deploy/opencode.json` preview template (step numbers) | high |
| `skills/worktree-pipeline-skill/references/phases/1-parse-args.md` | — | router Step-1 row (lazy) | med |
| `references/phases/2-5-ticket-setup.md` | — | router rows 2–5 | med |
| `references/phases/6-plan-authoring.md` | — | router row 6; external §6b anchors (sub-headings preserved) | med |
| `references/phases/7-9-review-execute.md` | — | router rows 7–9; `architecture-review-skill` §6 no-copy control greps (#782) | med |
| `references/phases/10-pr-merge.md` | — | router rows 10a/10b; jq-expression extraction in `test_v2_pipeline_contract.bats:559` | med |
| `references/rebase-conflict-rule.md` | — | phase files 2/6/10 pointers | low |
| `tests/test_v2_pipeline_contract.bats` | 3.1 router rewrite (pins re-point in the same commit) | CI | med |
| `tests/test_tiered_gating.bats` | 3.1 | CI | med |
| `tests/test_portability.bats` | 3.1 | CI | low |
| `tests/test_load_rules.bats` (new) | 2.x side files + 3.1 router rows | CI | low |
| `.gitignore` | — | git, all skills | low |
| `AGENTS.md` | — | repo conventions; OpenCode project rules | low |
| Pointer-only consumers (NO re-point — step numbers are a frozen cross-skill interface) | — | `agents/pr-workflow-subagent.md:156` (Step 10 skip contract); `skills/plan-execution-skill/SKILL.md:76` + `references/modes/inline.md:105,130` + `gate.md:72` (§6d anchor) + `update.md:36`; `skills/ticketing-skill/SKILL.md:31,136,168,216,226` + `references/phases/create.md:55` (Step 4 caller); `skills/civiltekk-git-commits-skill/references/commit-message-gate.md:3` (6e anchor); `skills/grilling-skill/SKILL.md:148`, `skills/wayfinder-skill/SKILL.md:36`, `skills/civiltekk-pr-workflow-skill/SKILL.md:45` (name-level) — all survive via frozen step numbers + preserved §6a–6f headings | frozen |
| `installer/registry.json` | frontmatter unchanged | installer | low |

## Implementation Phases

### Phase 1: Repo hygiene (pre-router housekeeping)
- [x] **1.1** Add `.agents/`, `.opencode/opencode.json`, `.opencode/models.json`, `.opencode/.opencode-init.manifest.json` to `.gitignore`
    — **Why:** project-scope installs (12 skill copies) are deploy artifacts inside the skill-source repo; untracked noise breaks every `git status` read and risks accidental commit.
    — **Done when:** `grep -q '^\.agents/' .gitignore` (fails on the unmodified tree, where no entry exists).
    — **Consumers affected:** none (ignored paths only).
    — **Done:** all four entries appended under a project-scope-install comment; `grep -q '^\.agents/' .gitignore` passes (read 1 on a tree that had no entry); files: `.gitignore`; fixes: none
- [x] **1.2** Append the "Skill & Agent Installation" routing block to `AGENTS.md`
    — **Why:** routes future catalog installs through `civiltekk-skills-assistant` (user-consented wire-up, installer route step 6).
    — **Done when:** `grep -c "Skill & Agent Installation" AGENTS.md` reads 1 (fails on the unmodified tree).
    — **Consumers affected:** agents reading repo conventions (append-only; no existing lines modified).
    — **Done:** block appended byte-identical to the main checkout's pre-run edit (that local edit is discarded at merge cleanup per Technical Notes); `grep -c "Skill & Agent Installation" AGENTS.md` reads 1 (0 pre-edit); files: `AGENTS.md`; fixes: none

### Phase 2: Side files (content move — spokes before hub)
- [x] **2.1** Add `references/phases/1-parse-args.md` from the seed authored in the main checkout, applying the F1 shrink: the `## 'blocked-by:' hold, not skip` section becomes a parse-time pointer (evaluation point = the Step 3 body fetch; the hold/auto-resume mechanics single-home in the router execution model per 3.1); keep the `../rebase-conflict-rule.md` pointer in the resume text
    — **Why:** the phase file's skip-when ("skip when past parsing") would hide hold semantics exactly when auto-resume fires; one rule, one home. The seed as authored still carries the full hold mechanics — 2.1 is real editing work, not a verbatim copy.
    — **Done when:** the file carries a `Load when:` header plus a WHAT clause (Gap-1 answer shape) and `grep -c "Auto-resume"` reads 0 (fails against the seed as authored, which carries the mechanics).
    — **Consumers affected:** router Step-1 row; the 3.5 guard's header shape.
    — **Done:** seed copied from the main checkout, skip-when removed from the header, WHAT clause added, hold section shrunk to a parse-time pointer (mechanics single-home in the router at 3.1); `grep -c "Auto-resume"` reads 0 (1 on the seed), `Load when:` + `WHAT:` + `../rebase-conflict-rule.md` each read 1; files: `references/phases/1-parse-args.md`; fixes: none
- [x] **2.2** Add `references/phases/2-5-ticket-setup.md` carrying Steps 2–5 mechanics and the `Duplicate-target search` / `target-state re-check` phrase pins
    — **Why:** per-step detail (merged-check, duplicate search, worktree, CodeGraph, probes) is dead weight at every other step.
    — **Done when:** the four pins from `test_v2_pipeline_contract.bats` #765 blocks (`Duplicate-target search`, `open AND closed`, `target-state re-check`, cat-file probe, `removal target`, `addition target`, `requested end state`) appear verbatim; WHEN+WHAT header present.
    — **Consumers affected:** pin re-points in 3.2.
    — **Done:** Steps 2–5 transcribed with all seven #765 pins verbatim (each reads 1) plus the `../rebase-conflict-rule.md` pointer in the Step-2 resume text; WHEN+WHAT header present; files: `references/phases/2-5-ticket-setup.md`; fixes: none
- [x] **2.3** Add `references/phases/6-plan-authoring.md` (6a–6f) preserving the `## 6a.`–`## 6f.` sub-headings verbatim and carrying the 6e commit snippet (`set -e -o pipefail`, `commitlint_gate=0`, commit→gate→push order)
    — **Why:** five external files anchor on `§6b` (solution-docs-skill ×3, requirements-specialist-subagent ×2); dropping the heading dangles them (review F5). The 6e snippet pins move here per the F2 split.
    — **Done when:** all six `^## 6[a-f].` headings present; the awk-order test target (commit → `commitlint --strict` → push inside one fenced block) matches `test_v2_pipeline_contract.bats:286`.
    — **Consumers affected:** `solution-docs-skill`, `requirements-specialist-subagent` anchors; 6e-snippet pins in 3.2.
    — **Done:** six `^## 6[a-f].` headings verified; `fails on the unmodified tree` ×2, `committed negative fixture` ×2, `Acceptance greps are referenced, not quoted` ×1, `commitlint_gate=0` ×1, `set -e -o pipefail` ×1 all read green; the 6e awk-order probe (commit → `commitlint --strict` → push in one fenced block) passes; files: `references/phases/6-plan-authoring.md`; fixes: none
- [x] **2.4** Add `references/phases/7-9-review-execute.md` carrying reviewer triage, the staged-tree grep rules and the #782 probe rules verbatim (`An alternation takes -E`, absence-probe base counterexample, both exact grep forms)
    — **Why:** `architecture-review-skill` §6 must keep pointing at one owner without carrying a copy (#782 one-owner rule); the phrases move wholesale here.
    — **Done when:** all six #782 pinned phrases + both exact grep-form lines present; no copy added to `architecture-review-skill`.
    — **Consumers affected:** `architecture-review-skill` §6 control greps (re-pointed in 3.3).
    — **Done:** all six #782 pins + both exact grep forms + `git grep --cached`/`--untracked` + the tier3 Step 8/9 pins (`ticket exit gate`/`is full` flat, `Re-gate after review fixes`, `gate once on the fixed tree`, `Step 9 code review`, `(unconditional) backstops`) verified in-file; no `architecture-review-skill` edit; files: `references/phases/7-9-review-execute.md`; fixes: 1 (three pins that had wrapped across lines re-set onto single lines — wrap-and-grep miss caught by the pin sweep)
- [x] **2.5** Add `references/phases/10-pr-merge.md` carrying 10a/10b mechanics, the single-line rollup jq expression, run-based verification sentences, lane-discovery classifier, notification handling, registry-purge snippet, harness binding block
    — **Why:** the jq expression is extracted from the skill body by `test_v2_pipeline_contract.bats:559` and executed — it must stay one line matching the extraction regex.
    — **Done when:** `grep -o "jq '\[\.statusCheckRollup\[\] .*'"` matches; the #791 rollup + run-based phrase pins present; `gh run watch <run-id>` literal present.
    — **Consumers affected:** rollup/run-based pin re-points in 3.2; `test_tiered_gating.bats` Step-10 pins in 3.3.
    — **Done:** extraction regex matches and the extracted program executes (1 on the #5239 cancelled shape, 0 on the clear shape); all #791 + run-based + zero-checks-lane pins read 1 each; `GATE <short-sha> tier=full` + `never satisfies this citation` present for the 3.3 Step-10 re-point; harness binding block NOT copied here — it stays router-resident per the 3.4 decision (a one-line pointer instead); files: `references/phases/10-pr-merge.md`; fixes: none
- [x] **2.6** Add `references/rebase-conflict-rule.md` (set -e, marker-check, whole-branch sweep) with the why rewritten as signature/mechanism/test
    — **Why:** three phase files reference it; a topic leaf avoids triple duplication.
    — **Done when:** the three numbered rules present; phase files point at `../rebase-conflict-rule.md`.
    — **Consumers affected:** phases 2/6/10 resume text.
    — **Done:** the three numbered rules carried verbatim; why rewritten as Signature/Mechanism/Test-evidence; `Load when:`+`WHAT:` header present; pointers verified in phases 1, 2-5, 6, 10 (1 each); files: `references/rebase-conflict-rule.md`; fixes: none

### Phase 3: Router rewrite + pin re-points + new guard (ONE atomic commit)
- [x] **3.1** Rewrite `skills/worktree-pipeline-skill/SKILL.md` as the router: identity, invocation, arm selection + dependency preflight, execution model (with the full blocked-by hold rule as its single home), per-step sequence/load table (step → one-line action → file → skip-when; Step-8 row carries `plan-execution-skill --inline` verbatim), Worker brief verbatim, commit-gate summary one-liners, rebase-rule pointer, 10b harness-binding block resident (three rows: OpenCode background shell / Claude Code background Bash / Other-foreground fallback), Failure Policy, Guarantees, Return Contract; body ≤ 8192 chars
    — **Why:** this is the ticket's core deliverable; every-run contract stays resident, per-step mechanics load on demand (generalize.md disposition (e)).
    — **Done when:** `wc -c` ≤ 8192 (fails on the unmodified tree at 51710); all router-owned pins present (`zero subagents`, `explicitly requested`, `resolved per arm`, `plan-execution-skill --inline`, `requirements-inline-skill`, `code-review-inline-skill`, `civiltekk-pr-workflow-skill`, `create route`, `reviewer-baseline-skill`, worker-brief set, commit-summary set incl. `canonical contract lives in`); the three harness-binding rows present; the two #791 forbidden sentences absent.
    — **Consumers affected:** every consumer in the map's first row; pointer-only consumers via frozen step numbers.
    — **Done:** router written at 7807 chars (148 lines; budget 8192, was 51710); every router pin swept green (22 phrase greps + both `${VAR…}` forms, each ≥1); binding block resident (`background: true` + OpenCode/Claude Code/Other-none rows); both #791 forbidden sentences read 0; the blocked-by hold rule single-homes in the execution model with the rebase-rule pointer; files: `skills/worktree-pipeline-skill/SKILL.md`; fixes: 3 compression passes (10947 → 10221 → 9346 → 8922 → 7807) to fit the budget with pins intact
- [x] **3.2** Re-point `test_v2_pipeline_contract.bats` pins per the per-phrase inventory: #758 pair + `Acceptance greps are referenced, not quoted` + 6e snippet phrases (`commitlint_gate=0`, `set -e -o pipefail`, awk order) → `phases/6`; #765 duplicate/target-state set → `phases/2-5`; staged-tree + #782 probe set → `phases/7-9` (incl. the `:483-488` `$wp` control greps); zero-checks + rollup (jq extraction `:559`) + run-based set → `phases/10`; router-owned pins unchanged
    — **Why:** pins must target the file that owns each phrase after the move (F2 traps: test-block names mislead — classified per-phrase, not per-block; inventory printed in the commit body).
    — **Done when:** every grep in the file resolves against its new target; suite green in 4.2 (the un-re-pointed suite fails on the post-rewrite tree — the failing-check property).
    — **Consumers affected:** CI; future pin authors (inventory documents the practice).
    — **Done:** failing-check property demonstrated pre-re-point (16 reds on the post-rewrite tree: 12 blocks in test_v2_pipeline_contract + 4 tier3 — matching the inventory); all re-points applied with per-block comments naming the owner file; suite green post-re-point; files: `tests/test_v2_pipeline_contract.bats`; fixes: none
- [x] **3.3** Re-point `test_tiered_gating.bats:139-165` (4 tests: exit-gate-full, re-gate, tier=full citation, unconditional backstop) → `phases/7-9` / `phases/10`
    — **Why:** those pins read Step 8/9/10 phrases that move with the split.
    — **Done when:** the 4 tests pass against the new files (fail on the post-rewrite tree without re-pointing).
    — **Consumers affected:** CI.
    — **Done:** `WP` re-pointed to `phases/7-9-review-execute.md`, `WP10` added for `phases/10-pr-merge.md`; all 4 tier3 tests green post-re-point (red pre-re-point, per the 3.2 demonstration); files: `tests/test_tiered_gating.bats`; fixes: none
- [x] **3.4** Keep the 10b harness-binding block router-resident; leave `test_portability.bats` untouched
    — **Why:** the branch condition was executed at authoring time (§6d derived-claims duty): extending the guard include to `references/**/*.md` reds on `skills/cad-redraw-skill/references/linux-toolchain.md:21` (xvfb-run match, no `os:` frontmatter) — the fallback branch is forced (review finding 3).
    — **Done when:** the router carries the binding rows (verified in 3.1's Done-when); `tests/test_portability.bats` shows no diff in the commit.
    — **Consumers affected:** non-OpenCode harness portability; 3.1's 8192-char budget absorbs ~250 chars for the resident block.
    — **Done:** binding rows router-resident (portability test green untouched — 0 diffs to `tests/test_portability.bats` in this commit); phases/10 carries a pointer, not a copy; files: none (decision recorded); fixes: none
- [x] **3.5** Add `tests/test_load_rules.bats` with three checks: (a) every file under this skill's `references/` (when the dir exists) is named by a router load-table row whose row text carries a when-clause and a what-clause; (b) a skill carrying `references/phases/` must have a load table in its router; (c) a committed orphan-file negative fixture (temp skill dir with an unrowed side file → the guard reports it)
    — **Why:** mechanically enforces generalize.md's orphan-module and preload anti-patterns (both caught in the wild by the architecture review) before #809's sweep routerizations copy the pilot's shape; check (b) gives the tree-state check a real pre-edit failure.
    — **Done when:** guard green on the pilot tree post-3.1; check (b) fails on the pre-3.1 tree (Phase-2 side files exist, monolith has no load table); the fixture fails identically pre- and post-edit as the can-fail proof; side-file `Load when:` + WHAT headers grep green.
    — **Done:** guard written with 3 checks; PRE-EDIT RUN (post-Phase-2, pre-router): (a) red with 6 orphan lines, (b) red naming only `worktree-pipeline-skill`, (c) green — the can-fail proof; POST-EDIT: all 3 green; side-file `Load when:`/`WHAT:` headers verified by the guard itself; one detector bug caught by the pre-edit run (check (b) grepped the phases dir instead of the skill root — falsely flagged ticketing-skill) and fixed before the router landed; files: `tests/test_load_rules.bats`; fixes: 1 (the check-(b) path bug, caught by the pre-edit demonstration)
- [x] **3.6** Commit 3.1–3.5 as ONE atomic commit with the per-phrase pin inventory in the body, footer `Refs: #808`, no closing keyword
    — **Why:** content move and pin re-points are inseparable — either alone leaves the suite red (review F3); separate commits cannot be green.
    — **Done when:** single commit touching SKILL.md + the 3 re-pointed suites + the new load-rule guard and nothing else; message passes the footer rule (no commitlint in this repo — gate not armed).
    — **Consumers affected:** all map consumers simultaneously.
    — **Done:** this commit carries exactly SKILL.md + 3 re-pointed suites + the new guard + the PLAN update; inventory in the body; footer `Refs: #808`; no closing keyword; files: as listed; fixes: none

### Phase 4: Verification
- [x] **4.1** Run `node installer/build-registry.mjs`; assert `installer/registry.json` is byte-identical to the pre-run committed version
    — **Why:** frontmatter is untouched by design; a diff would mean an accidental metadata edit.
    — **Done when:** `git diff --quiet installer/registry.json` AND `git diff` shows no hunk above the SKILL.md's second `---` (frontmatter untouched — covers keys the registry does not extract); fails on any drift.
    — **Consumers affected:** installer users.
    — **Done:** plain regeneration drifted only the `generatedAt` stamp; used the script's own drift guard (`build-registry.mjs --check`, which normalizes `generatedAt` per its line-251 rule) → `registry OK (agents=34, skills=79, no drift)`; committed file restored (`git diff --quiet` green); SKILL.md diff starts at body line 15 — no hunk above the second `---`; fixes: none
- [x] **4.2** Run the full bats suite; every guard green
    — **Why:** the ticket's green-exit-gate evidence; covers re-pointed pins, the new guard, isolation + requires-skills guards.
    — **Done when:** bats exits 0 across `tests/` (any red fails the phase and fixes before push).
    — **Consumers affected:** CI, all downstream skills relying on the guards.
    — **Done:** full suite 885 ok / 0 not ok (run 3× during the phase, consistent); files: none; fixes: none
- [x] **4.3** Derive and record the weight line (before: 888 lines / 51710 chars / ~12.9k tokens; after: router `wc -c` + per-file sizes) for the PR body
    — **Why:** AC1's evidence; generalize.md output contract requires it.
    — **Done when:** the weight line (chars + ~tokens + description word count before → after, derived at execution time) appears in the PR body (10a) and router ≤ 8192.
    — **Consumers affected:** PR reviewers; #809 sweep (copies the format).
    — **Done:** weight line derived (see below, returned to the orchestrator for the 10a PR body); router 7807 ≤ 8192; files: none; fixes: none

**Weight line (for the 10a PR body):** before: 888 lines / 51710 chars / ~12.9k tokens, description 28 words → after: router 148 lines / 7807 chars / ~1.9k tokens + six side files 42812 chars / ~10.7k tokens (combined 50619 chars — content conserved; the delta is the WHEN+WHAT headers and load pointers), description 28 words (unchanged).

## Technical Notes
- Worktree: `/home/silentx/VSCODE/worktrees/808`, branch `feat/808` from `origin/dev` @ `50bea447`; CodeGraph init soft-skipped (`.codegraph/` not ignored on the branch — rg/grep fallback per the pipeline's check-ignore rule).
- Commitlint: not configured in this repo → commit-message gate not armed; footer rule (`Refs: #808` blank-line-separated) and no-closing-keyword rule still apply. `Closes #808` lives ONLY in the PR body (Step 10a), never in commit prose (squash-copy risk).
- The #782 architecture-review-skill §6 pointer text (`worktree-pipeline-skill` Step 8) stays as-is — the router keeps a Step 8 row so the pointer resolves through one hop.
- Main-checkout pending state: the pre-run `AGENTS.md` edit and untracked `references/phases/1-parse-args.md` in the main checkout are duplicated by Phases 1–2 here; at merge cleanup main discards its local AGENTS.md edit (byte-identical) before pulling.
- #788 (open bug: architecture-review-subagent reaching Step 8 probe rules) is unaffected by the move — the phrases move to `phases/7-9`; the agent's access path is a session-level concern, not a path-level one.
- Plan-review adoption (2026-12-22, architecture-review-subagent): both Requirements Gaps closed with the reviewer's recommended answers — WHEN+WHAT lives in BOTH places (router rows carry when/what clauses; side files carry `Load when:` + WHAT headers); 3.5's pre-edit counterexamples are check (b) (no load table pre-3.1) and the committed fixture. Findings 1–5 applied to steps 2.1/3.1/3.4/3.5/3.6/4.1/4.3. Relay skipped: the reviewer supplied decisive recommended answers, no residual ambiguity (relay rounds used: 0/2).
- Capture candidates (2 gate-promotions: pointer-only consumer class / §6d duty extends to decision rules) — queued for Step 9 post-loop triage through `civiltekk-memory-skill`.

## Dependencies
- #809 (sweep) is blocked-by this ticket via the tracker's `blocked-by:` line — released on this ticket's PR merge.
- In-run: none earlier (first ticket).

## Risks & Mitigation
- Pin re-point misses a phrase (F2 trap class) → per-phrase inventory in the 3.6 commit body + Phase 4 full suite as the net.
- Router over budget after resident set → compress Guarantees to one-liners and preflight prose; `wc -c` gate at 3.1 catches it before commit.
- Extended portability guard reds other skills' reference files → decision rule in 3.4 falls back to keeping the binding block resident.
- Merge conflict on main's uncommitted `AGENTS.md` at pull time → merge-notification cleanup discards the byte-identical local edit before pull.

## Trace

Append-only run-level audit trail (grilling-skill §PLAN emission). GATE memos
name the SHA whose tree passed the gate; a memo appends with the next commit
(a commit cannot contain its own SHA) — the ticket exit gate memo is issued at
run end for the final pushed SHA and lands via the pipeline's follow-on docs
commit (plan-execution-skill gate.md §Commit + push).

GATE 0152f5d2 tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — Phase 1 hygiene: Done-when greps (`.gitignore` entry, AGENTS.md block count 0→1) + 5 affected suites (62 ok)
GATE f597d5a5 tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — Phase 2 side files: per-file Done-when pin greps (2.1 Auto-resume→0; 2.3 six 6[a-f] headings; 2.4/2.5 pin sweeps; jq extraction executes 1/0) + isolation/portability/requires-skills (58 ok)
LOG full-gate escalation Phase 3-4: critical-area anchor — the routerize commit touches the Dependency & Consumer Map's first-row node (cross-module consumers: 3 suites, §6b/§6d anchors, registry, profiles); full gate = build-registry --check + full bats (885 ok)
GATE fa966c67 tier=full lint=n.a typecheck=n.a build=t unit=t e2e=n.a — Step-9 re-gate after fixes (Guarantees restore + pointer trim + 3 new pins; commit 4cae46c7 tree): build-registry --check green (34 agents, 79 skills, no drift) + full bats 886 ok / 0 not ok — the final implementation SHA this memo names is 4cae46c7; commit fa966c67..4cae46c7 = review-fix + 6d gate-extension commits
Capture (Step 9 triage): 3 candidates — 2 promoted into the owning gate (§6d items 8-9, commit 4cae46c7); 1 to docs/decisions.md "Routerization compressions need a section-inventory diff" (generalize.md promotion deferred to #809's second-repo evidence). Requirements Gaps relay: 0/2 rounds used (both reviewers supplied decisive recommended answers, adopted and recorded in Technical Notes / this Trace).
