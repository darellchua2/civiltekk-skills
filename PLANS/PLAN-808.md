# PLAN: Routerize worktree-pipeline-skill into a hub-and-spoke router

**Branch**: feat/808
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/808
**Base**: dev

## Acceptance Criteria
- [ ] Router body ≤ 8192 chars (`wc -c skills/worktree-pipeline-skill/SKILL.md`), weight line derived for the PR body
- [ ] Every `references/phases/*.md` + `references/rebase-conflict-rule.md` named by a router load-table row and carries WHEN + WHAT; no preload instruction anywhere
- [ ] Every-run contract resident in the router (arm selection + preflight, execution model, Worker brief verbatim, commit-gate summary, Failure Policy, Guarantees, Return Contract)
- [ ] Description ≤50 words with trigger phrases preserved; frontmatter otherwise unchanged; `registry.json` byte-identical after `node installer/build-registry.mjs`
- [ ] Per-phrase pin inventory listed in the atomic routerize commit; full bats suite green incl. re-pointed pins (`test_v2_pipeline_contract.bats`, `test_tiered_gating.bats`, portability guard decision applied) and the new load-rule guard
- [ ] No roster change: README/setup.sh counts untouched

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
| `installer/registry.json` | frontmatter unchanged | installer | low |

## Implementation Phases

### Phase 1: Repo hygiene (pre-router housekeeping)
- [ ] **1.1** Add `.agents/`, `.opencode/opencode.json`, `.opencode/models.json`, `.opencode/.opencode-init.manifest.json` to `.gitignore`
    — **Why:** project-scope installs (12 skill copies) are deploy artifacts inside the skill-source repo; untracked noise breaks every `git status` read and risks accidental commit.
    — **Done when:** `grep -q '^\.agents/' .gitignore` (fails on the unmodified tree, where no entry exists).
    — **Consumers affected:** none (ignored paths only).
- [ ] **1.2** Append the "Skill & Agent Installation" routing block to `AGENTS.md`
    — **Why:** routes future catalog installs through `civiltekk-skills-assistant` (user-consented wire-up, installer route step 6).
    — **Done when:** `grep -c "Skill & Agent Installation" AGENTS.md` reads 1 (fails on the unmodified tree).
    — **Consumers affected:** agents reading repo conventions (append-only; no existing lines modified).

### Phase 2: Side files (content move — spokes before hub)
- [ ] **2.1** Add `references/phases/1-parse-args.md` (content authored in the main checkout pre-run) with the blocked-by hold section shrunk to a parse-time pointer — the full hold rule single-homes in the router execution model (review F1)
    — **Why:** the phase file's own skip-when ("skip when past parsing") would hide hold semantics exactly when auto-resume fires; one rule, one home.
    — **Done when:** the file contains no `Auto-resume` mechanics, only the pointer; router-owned resume text lands in 3.1.
    — **Consumers affected:** router Step-1 row.
- [ ] **2.2** Add `references/phases/2-5-ticket-setup.md` carrying Steps 2–5 mechanics and the `Duplicate-target search` / `target-state re-check` phrase pins
    — **Why:** per-step detail (merged-check, duplicate search, worktree, CodeGraph, probes) is dead weight at every other step.
    — **Done when:** the four pins from `test_v2_pipeline_contract.bats` #765 blocks (`Duplicate-target search`, `open AND closed`, `target-state re-check`, cat-file probe, `removal target`, `addition target`, `requested end state`) appear verbatim; WHEN+WHAT header present.
    — **Consumers affected:** pin re-points in 3.2.
- [ ] **2.3** Add `references/phases/6-plan-authoring.md` (6a–6f) preserving the `## 6a.`–`## 6f.` sub-headings verbatim and carrying the 6e commit snippet (`set -e -o pipefail`, `commitlint_gate=0`, commit→gate→push order)
    — **Why:** five external files anchor on `§6b` (solution-docs-skill ×3, requirements-specialist-subagent ×2); dropping the heading dangles them (review F5). The 6e snippet pins move here per the F2 split.
    — **Done when:** all six `^## 6[a-f].` headings present; the awk-order test target (commit → `commitlint --strict` → push inside one fenced block) matches `test_v2_pipeline_contract.bats:286`.
    — **Consumers affected:** `solution-docs-skill`, `requirements-specialist-subagent` anchors; 6e-snippet pins in 3.2.
- [ ] **2.4** Add `references/phases/7-9-review-execute.md` carrying reviewer triage, the staged-tree grep rules and the #782 probe rules verbatim (`An alternation takes -E`, absence-probe base counterexample, both exact grep forms)
    — **Why:** `architecture-review-skill` §6 must keep pointing at one owner without carrying a copy (#782 one-owner rule); the phrases move wholesale here.
    — **Done when:** all six #782 pinned phrases + both exact grep-form lines present; no copy added to `architecture-review-skill`.
    — **Consumers affected:** `architecture-review-skill` §6 control greps (re-pointed in 3.3).
- [ ] **2.5** Add `references/phases/10-pr-merge.md` carrying 10a/10b mechanics, the single-line rollup jq expression, run-based verification sentences, lane-discovery classifier, notification handling, registry-purge snippet, harness binding block
    — **Why:** the jq expression is extracted from the skill body by `test_v2_pipeline_contract.bats:559` and executed — it must stay one line matching the extraction regex.
    — **Done when:** `grep -o "jq '\[\.statusCheckRollup\[\] .*'"` matches; the #791 rollup + run-based phrase pins present; `gh run watch <run-id>` literal present.
    — **Consumers affected:** rollup/run-based pin re-points in 3.2; `test_tiered_gating.bats` Step-10 pins in 3.3.
- [ ] **2.6** Add `references/rebase-conflict-rule.md` (set -e, marker-check, whole-branch sweep) with the why rewritten as signature/mechanism/test
    — **Why:** three phase files reference it; a topic leaf avoids triple duplication.
    — **Done when:** the three numbered rules present; phase files point at `../rebase-conflict-rule.md`.
    — **Consumers affected:** phases 2/6/10 resume text.

### Phase 3: Router rewrite + pin re-points + new guard (ONE atomic commit)
- [ ] **3.1** Rewrite `skills/worktree-pipeline-skill/SKILL.md` as the router: identity, invocation, arm selection + dependency preflight, execution model (with the full blocked-by hold rule as its single home), per-step sequence/load table (step → one-line action → file → skip-when; Step-8 row carries `plan-execution-skill --inline` verbatim), Worker brief verbatim, commit-gate summary one-liners, rebase-rule pointer, Failure Policy, Guarantees, Return Contract; body ≤ 8192 chars
    — **Why:** this is the ticket's core deliverable; every-run contract stays resident, per-step mechanics load on demand (generalize.md disposition (e)).
    — **Done when:** `wc -c` ≤ 8192 (fails on the unmodified tree at 51710); all router-owned pins present (`zero subagents`, `explicitly requested`, `resolved per arm`, `plan-execution-skill --inline`, `requirements-inline-skill`, `code-review-inline-skill`, `civiltekk-pr-workflow-skill`, `create route`, `reviewer-baseline-skill`, worker-brief set, commit-summary set incl. `canonical contract lives in`); the two #791 forbidden sentences absent.
    — **Consumers affected:** every consumer in the map's first row.
- [ ] **3.2** Re-point `test_v2_pipeline_contract.bats` pins per the per-phrase inventory: #758 pair + `Acceptance greps are referenced, not quoted` + 6e snippet phrases (`commitlint_gate=0`, `set -e -o pipefail`, awk order) → `phases/6`; #765 duplicate/target-state set → `phases/2-5`; staged-tree + #782 probe set → `phases/7-9` (incl. the `:483-488` `$wp` control greps); zero-checks + rollup (jq extraction `:559`) + run-based set → `phases/10`; router-owned pins unchanged
    — **Why:** pins must target the file that owns each phrase after the move (F2 traps: test-block names mislead — classified per-phrase, not per-block; inventory printed in the commit body).
    — **Done when:** every grep in the file resolves against its new target; suite green in 4.2 (the un-re-pointed suite fails on the post-rewrite tree — the failing-check property).
    — **Consumers affected:** CI; future pin authors (inventory documents the practice).
- [ ] **3.3** Re-point `test_tiered_gating.bats:139-165` (4 tests: exit-gate-full, re-gate, tier=full citation, unconditional backstop) → `phases/7-9` / `phases/10`
    — **Why:** those pins read Step 8/9/10 phrases that move with the split.
    — **Done when:** the 4 tests pass against the new files (fail on the post-rewrite tree without re-pointing).
    — **Consumers affected:** CI.
- [ ] **3.4** Apply the portability-guard decision rule: if extending `test_portability.bats` include to `references/**/*.md` keeps every other skill's reference files green, extend it; otherwise keep the 10b harness-binding block resident in the router
    — **Why:** the binding block exiled to `phases/10` escapes the `--include='SKILL.md'` scan and the fallback-row rule goes unguarded (review F4).
    — **Done when:** the binding block (OpenCode background shell / Claude Code background Bash / Other-foreground fallback rows) is either scanned in `phases/10` by the extended guard or present in the router; `bash test_portability` (or the bats file) green.
    — **Consumers affected:** non-OpenCode harness portability.
- [ ] **3.5** Add `tests/test_load_rules.bats`: every `references/phases/*.md` + `rebase-conflict-rule.md` is named by a router load-table row, carries a WHEN+WHAT header, and no file instructs preloading side files; ships a committed negative fixture (a temp skill dir with an orphan side file the guard reports)
    — **Why:** mechanically enforces generalize.md's two anti-patterns the architecture review caught in the wild (orphan side file, preload instruction) before three sweep routerizations copy the pilot's shape.
    — **Done when:** guard green on the pilot tree; its negative fixture fails on a tree lacking a router row (the fixture demonstrates the failure — fails on the unmodified pre-2.x tree where no side files exist).
    — **Consumers affected:** sweep routerizations (#809) that reuse the guard.
- [ ] **3.6** Commit 3.1–3.5 as ONE atomic commit with the per-phrase pin inventory in the body, footer `Refs: #808`, no closing keyword
    — **Why:** content move and pin re-points are inseparable — either alone leaves the suite red (review F3); separate commits cannot be green.
    — **Done when:** single commit touching SKILL.md + 3 test files + no other consumers; message passes the footer rule (no commitlint in this repo — gate not armed).
    — **Consumers affected:** all map consumers simultaneously.

### Phase 4: Verification
- [ ] **4.1** Run `node installer/build-registry.mjs`; assert `installer/registry.json` is byte-identical to the pre-run committed version
    — **Why:** frontmatter is untouched by design; a diff would mean an accidental metadata edit.
    — **Done when:** `git diff --quiet installer/registry.json` (fails if frontmatter drifted).
    — **Consumers affected:** installer users.
- [ ] **4.2** Run the full bats suite; every guard green
    — **Why:** the ticket's green-exit-gate evidence; covers re-pointed pins, the new guard, isolation + requires-skills guards.
    — **Done when:** bats exits 0 across `tests/` (any red fails the phase and fixes before push).
    — **Consumers affected:** CI, all downstream skills relying on the guards.
- [ ] **4.3** Derive and record the weight line (before: 888 lines / 51710 chars / ~12.9k tokens; after: router `wc -c` + per-file sizes) for the PR body
    — **Why:** AC1's evidence; generalize.md output contract requires it.
    — **Done when:** the weight line appears in the PR body (10a) and router ≤ 8192.
    — **Consumers affected:** PR reviewers; #809 sweep (copies the format).

## Technical Notes
- Worktree: `/home/silentx/VSCODE/worktrees/808`, branch `feat/808` from `origin/dev` @ `50bea447`; CodeGraph init soft-skipped (`.codegraph/` not ignored on the branch — rg/grep fallback per the pipeline's check-ignore rule).
- Commitlint: not configured in this repo → commit-message gate not armed; footer rule (`Refs: #808` blank-line-separated) and no-closing-keyword rule still apply. `Closes #808` lives ONLY in the PR body (Step 10a), never in commit prose (squash-copy risk).
- The #782 architecture-review-skill §6 pointer text (`worktree-pipeline-skill` Step 8) stays as-is — the router keeps a Step 8 row so the pointer resolves through one hop.
- Main-checkout pending state: the pre-run `AGENTS.md` edit and untracked `references/phases/1-parse-args.md` in the main checkout are duplicated by Phases 1–2 here; at merge cleanup main discards its local AGENTS.md edit (byte-identical) before pulling.
- #788 (open bug: architecture-review-subagent reaching Step 8 probe rules) is unaffected by the move — the phrases move to `phases/7-9`; the agent's access path is a session-level concern, not a path-level one.

## Dependencies
- #809 (sweep) is blocked-by this ticket via the tracker's `blocked-by:` line — released on this ticket's PR merge.
- In-run: none earlier (first ticket).

## Risks & Mitigation
- Pin re-point misses a phrase (F2 trap class) → per-phrase inventory in the 3.6 commit body + Phase 4 full suite as the net.
- Router over budget after resident set → compress Guarantees to one-liners and preflight prose; `wc -c` gate at 3.1 catches it before commit.
- Extended portability guard reds other skills' reference files → decision rule in 3.4 falls back to keeping the binding block resident.
- Merge conflict on main's uncommitted `AGENTS.md` at pull time → merge-notification cleanup discards the byte-identical local edit before pull.
