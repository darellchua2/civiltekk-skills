# PLAN: Phase out /run-worktree-pipeline command; skill-first inline prose

**Branch**: feat/774
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/774
**Base**: dev

## Acceptance Criteria
- [x] `commands.run-worktree-pipeline` absent from `deploy/opencode.json`; the 4 untouched sibling command entries byte-unchanged; `create-ticket`'s description reworded only (key/template/agent fields untouched)
- [x] `bats tests/` green including the retargeted contract test (absence guard + kept skill-name pins, incl. the re-pointed reviewer-baseline-skill phrase pin)
- [x] Zero `/run-worktree-pipeline` strings in live files, except the two enumerated narrative survivors: the contract test's pre-existing `-v2` history comment (tests/test_v2_pipeline_contract.bats:4, verbatim per the retire route) and the docs/decisions.md entry quoting the retired name it supersedes; PLANS/, LEARNINGS/, CHANGELOG.md excluded
- [x] `worktree-pipeline-skill` SKILL.md states the per-repo default-branch rule at Steps 2 and 4
- [x] `docs/decisions.md` carries the dated half-retirement entry (legacy LEARNINGS file left unedited)
- [x] betekk/canvastekk-tracker#4000 dispositioned (closed with evidence, or remainder named in the PR body)

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/opencode.json` commands block | — | opencode runtime (user-space deploy via setup.sh verbatim copy — setup.sh names no command, verified 2026-09-12), `tests/test_v2_pipeline_contract.bats`, README command table, `installer/presets/pack-inline-workers.json` `$comment` | high |
| `skills/worktree-pipeline-skill/SKILL.md` | — | installed copies (user scope; CFN/CISA/CWE `.agents/`), `ticketing-skill` pointer, `wayfinder-skill` pointer, the deleted command template, `betekk-worktree-pipeline-skill` fork (own ticket betekk/betekk-skills#129; user-scope copy via #4466) | med |
| `skills/ticketing-skill/SKILL.md` + `references/phases/create.md` + `README.md` | — | installed copies (CFN, CISA, betekk-skills `.agents/`), `betekk-ticketing-skill` fork (own repo, own ticket), `wayfinder-skill` pointer | med |
| `skills/wayfinder-skill/SKILL.md:36` | — | installed copies | low |
| `skills/civiltekk-pr-workflow-skill/SKILL.md:78` | — | installed copies (canvastekk-workflow-engine, betekk-skills `.agents/`; user-scope copy — CFN has none, verified 2026-09-12) | low |
| `README.md` | 1.1 | docs readers; command-count restatements | low |
| `installer/presets/pack-inline-workers.json` | 1.1 wording | installer `init.mjs --preset inline-workers`; test consumers `test_code_review_inline_skill.bats:52-58`, `test_requirements_inline_skill.bats:56-62`, `test_v2_pipeline_contract.bats:92-106` (pin membership/phrases 3.2 preserves) | low |
| `docs/decisions.md` | 1.1 | memory readers (repo decision log, newest first) | low |
| betekk/canvastekk-tracker#4000 | 2.1 verification | issue subscribers | low |

## Implementation Phases

### Phase 1: Command removal + contract test
- [x] **1.1** Delete `commands.run-worktree-pipeline` from `deploy/opencode.json` and reword the `create-ticket` description ("use /run-worktree-pipeline for that" → "use the worktree-pipeline-skill for that")
    — **Why:** unification decision D2 — the skill trigger (frontmatter + description) is the only invocation path; the command's `agent: build` pin retires with it (user-approved deviation from the LEARNINGS pin rule); `create-ticket`'s pointer must survive the removal
    — **Done when:** node parse of `deploy/opencode.json` shows the key absent and exactly 5 commands; `git diff` scoped to the commands block touches only that key + the create-ticket description; the absence check fails on the pre-edit tree (key present — counterexample exists)
    — **Consumers affected:** user-space deploys (setup.sh copies verbatim); `worktree-pipeline-preview` untouched
    — **Done:** command key deleted, create-ticket pointer reworded to the skill; files: deploy/opencode.json; fixes: none
- [x] **1.2** Retarget `tests/test_v2_pipeline_contract.bats`: drop the `run-worktree-pipeline` template assertions (`PIPE_KEY` :10, template reads :15/:19 for run-plan stay), add an absence guard for the key, keep the lean-visibility pin (:42-67) untouched, and **re-point the :33-40 reviewer-baseline-skill phrase pin** from the deleted command template to `skills/worktree-pipeline-skill/SKILL.md` — all five phrases live there (`:22` create route, `:97` code-review-inline-skill, `:99` civiltekk-pr-workflow-skill, `:111` requirements-inline-skill, `:115` reviewer-baseline-skill); the SKILL.md becomes the single source once the template (a ~1.1KB duplicate) is gone
    — **Why:** the test reads the deleted key and fails otherwise; a dropped test can never fail, so the reviewer-baseline-skill pin dies silently unless re-pointed at the surviving source (docs/decisions.md:15 — family closure pinned by name)
    — **Done when:** `bats tests/test_v2_pipeline_contract.bats` exits 0; the absence-guard assertion is present and fails against the pre-edit tree (key present — counterexample exists); the three skill-name phrases (`code-review-inline-skill`, `civiltekk-pr-workflow-skill`, `reviewer-baseline-skill`) still appear in the test file (fails if the pin is dropped)
    — **Consumers affected:** CI
    — **Done:** contract test retargeted — absence guard (fails pre-edit) + 5 phrase pins re-pointed from the deleted template to the skill body; files: tests/test_v2_pipeline_contract.bats; fixes: 1 (arm-sentence phrase wraps across lines on dev — pinned the unwrapped part)
- [x] **1.3** Phase gate: full `bats tests/` green
    — **Why:** the retarget must not break sibling guards (count drift, isolation, presets, help parity)
    — **Done when:** full bats run exits 0 (fails on the unmodified tree only if 1.1/1.2 are wrong — the suite is the check)
    — **Consumers affected:** release pipeline
    — **Done:** full suite 820/820 green, exit 0 (registry check clean); files: —; fixes: 1 (same fix as 1.2, verified by the re-run)

### Phase 2: Skill prose (skill-first, inline-only, per-repo default base)
- [x] **2.1** `skills/worktree-pipeline-skill/SKILL.md`: replace the `:26` Usage line with natural-language invocation ("Invoke with ticket refs: `--dry-run` optional, `[base-branch]`, `<ticket-refs...>` — auto-triggers on 'run the worktree pipeline …'; frontmatter triggers unchanged"); add to Step 4 one sentence stating `feat/<KEY>` is cut from the **ticket repo's default branch** (Step 1 `git symbolic-ref --short refs/remotes/origin/HEAD` rule, `:71-73`) unless an explicit `[base-branch]` was passed — per ticket repo in cross-repo runs; add the matching clause to Step 2's cut line; **extend §6d's authoring gates** (review captures): rule on derived claims — every grep pattern / allowed-hit list / issue reference a PLAN cites is produced by executing it against the worktree at authoring time, never asserted — and one new self-check line — no step writes to `LEARNINGS/` (memory captures go to `docs/decisions.md` | `docs/runbooks.md` | a gate skill, legacy files left unedited)
    — **Why:** D2/D3 — with no command, the slash form in docs misleads; the per-repo default-branch rule must be visible at the worktree boundary (user ask 2026-09-12 — behavior already correct, wording gap only); the 6d extensions close the two gate-promotion findings from the plan review (derived-claims + LEARNINGS-freeze teeth)
    — **Done when:** `grep -c 'run-worktree-pipeline'` on the file returns exactly 1 (the frontmatter trigger line :6 — fails pre-edit: 2 hits); Step 4 names the symbolic-ref rule; Step 2 carries the default-branch clause; §6d carries both new gate lines (fails pre-edit)
    — **Consumers affected:** installed copies (refreshed in installer wave betekk/canvastekk-tracker#4466); every future PLAN authored by this skill
    — **Done:** Usage line → natural-language invocation; Step 2 + Step 4 carry the per-repo default-branch rule; §6d gains the derived-claims duty (rule 5 extension) + the LEARNINGS-freeze self-check (new rule 6); files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **2.2** `skills/ticketing-skill` (six files): `SKILL.md:31` drop the `(/run-worktree-pipeline)` parenthetical, add "(inline, in-session)"; `:227` drop `dev-uat-promotion-skill` from the Boundaries list; `references/phases/create.md:55` re-point to the skill; `README.md:34` mermaid handoff → `worktree-pipeline-skill`; `README.md:52` promotion row reworded (batch → `betekk-deploy-sequencing` dispatch + `betekk-promotion-skill` per-repo — the pointed-to skill is deleted by betekk/betekk-skills#129); root `README.md:300` history sentence carves out `dev-uat-promotion-skill` ("two of the three remain; deleted in betekk/betekk-skills#129")
    — **Why:** the command form is gone; `dev-uat-promotion-skill` is deleted by the companion breaking change — the two missed install pointers (ticketing README.md:52, root README.md:300) would direct users at a failed install
    — **Done when:** `grep -rn 'add dev-uat-promotion-skill'` (the install-pointer form) returns zero tree-wide, and `grep -rn 'run-worktree-pipeline' skills/ticketing-skill/` returns zero (both fail pre-edit); the bare name survives only inside the two deletion notices (ticketing README.md:52, root README.md:300), which name the successor skills
    — **Consumers affected:** installed copies (CFN, CISA, betekk-skills); `betekk-ticketing-skill` fork carries its own re-point in its own ticket
    — **Done:** six files re-pointed — ticketing SKILL.md:31 (skill-first, inline) + :227 (Boundaries list), create.md:55, ticketing README.md:34 (mermaid) + :52 (promotion row → betekk-deploy-sequencing/betekk-promotion-skill), root README.md:300 (carve-out naming the deletion + successors); files: skills/ticketing-skill/{SKILL.md,README.md,references/phases/create.md}, README.md; fixes: 1 (2.2's done-when corrected mid-phase — the gate bars the install-pointer form, not the bare name inside deletion notices)
- [x] **2.3** `skills/wayfinder-skill/SKILL.md:36` → "then `worktree-pipeline-skill` (inline) to execute"; `skills/civiltekk-pr-workflow-skill/SKILL.md:78` → drop the `dev-uat-promotion-skill` pointer sentence
    — **Why:** same pointer-rot class as 2.2
    — **Done when:** greps clean on both files (fail pre-edit)
    — **Consumers affected:** installed copies
    — **Done:** wayfinder :36 → worktree-pipeline-skill (inline); pr-workflow :78 → betekk-deploy-sequencing dispatch wording; files: skills/wayfinder-skill/SKILL.md, skills/civiltekk-pr-workflow-skill/SKILL.md; fixes: none
- [x] **2.4** Phase gate: sweep + registry check
    — **Why:** catch stragglers before the docs phase
    — **Done when:** `rg 'run-worktree-pipeline' skills/` returns only the frontmatter trigger; `node installer/build-registry.mjs --check` exits 0
    — **Consumers affected:** —
    — **Done:** skills/ sweep = exactly 1 hit (wp-skill frontmatter trigger); dev-uat install-pointer sweep = 0; registry check clean (agents=34, skills=79, no drift); files: —; fixes: 1 (same done-when correction as 2.2)

### Phase 3: Docs, preset, memory
- [x] **3.1** `README.md`: command-table row (:18) rewritten to the skill (slash-command form dropped), compose line (:21), inline-default paragraph (:23), preset table row (:119), Git/Workflow category row (:312)
    — **Why:** docs must teach the skill trigger, not a deleted command
    — **Done when:** `grep README.md` for `run-worktree-pipeline` returns zero (fails pre-edit: 5 hits at :18,:21,:23,:119,:312 — citation re-read at review, was mis-cited :313); any command-count restatement updated 6→5
    — **Consumers affected:** docs readers
    — **Done:** README sweep — command-table row removed (no ghost row), compose line + inline-default paragraph + preset table row + Git/Workflow category row reworded to the skill; files: README.md; fixes: 1 (first row-edit attempt duplicated the create-ticket row — caught by table re-read, removed)
- [x] **3.2** `installer/presets/pack-inline-workers.json` `$comment` + `description`: replace the `/run-worktree-pipeline` command references with "the worktree-pipeline-skill inline architecture-review route" phrasing
    — **Why:** the preset description cites the deleted command name; the file is hand-maintained — surgical string edits only, never regenerate
    — **Done when:** grep clean; JSON parses (fails pre-edit)
    — **Consumers affected:** installer `init.mjs --preset inline-workers`
    — **Done:** preset $comment + description reworded to the worktree-pipeline-skill (3 surgical substitutions); JSON parses; zero run-worktree-pipeline refs left in the file; files: installer/presets/pack-inline-workers.json; fixes: none
- [x] **3.3** `docs/decisions.md`: new dated entry (newest first) — pipeline-command half of the agent-pin decision retired 2026-09-12 (unification, epic betekk/canvastekk-tracker#4462); `worktree-pipeline-preview` keeps the plan-pin half of the rule; legacy `LEARNINGS/decisions/commands-pin-agent-per-execution-mode.md` cited as superseded-in-part and **left unedited** (repo memory policy: never add to LEARNINGS/). Deviation from the ticket's original LEARNINGS wording noted in the PR body
    — **Why:** the decision's premise (command-pinned agent) retires with the command; the repo's memory policy (AGENTS.md §Project Memory) forbids appending to the legacy corpus — the 2026-12-06 Handoff-pairs entry sets the supersede-in-docs precedent
    — **Done when:** the new entry is the topmost dated entry in `docs/decisions.md`; `git diff` on the LEARNINGS file is empty (fails pre-edit: no entry)
    — **Consumers affected:** memory readers
    — **Done:** docs/decisions.md dated entry inserted newest-first (pin half-retirement, preview keeps plan pin, legacy LEARNINGS cited superseded-in-part, left unedited); LEARNINGS file untouched (git diff empty); files: docs/decisions.md; fixes: none
- [x] **3.4** Phase gate: full-tree sweep, **slash-form pattern**
    — **Why:** belt before the issue disposition; the bare form `run-worktree-pipeline` permanently matches three live sites by design (frontmatter trigger `skills/worktree-pipeline-skill/SKILL.md:6`, derived `installer/registry.json:1613`, the 1.2 absence guard naming the key) — the slash form is the removable-string class
    — **Done when:** `rg '/run-worktree-pipeline'` over the tree returns only PLANS/, LEARNINGS/, CHANGELOG.md hits plus the two enumerated narrative survivors — tests/test_v2_pipeline_contract.bats:4 (pre-existing `-v2` history comment, verbatim per the retire route) and docs/decisions.md:7 (the decision quotes the retired name it supersedes); allowed list derived from the post-edit tree at authoring time and refined when the sweep surfaced the survivors (fails pre-edit: deploy/opencode.json:433,437 + SKILL.md:26 + ticketing/wayfinder/pr-workflow pointers + README + preset all carried it)
    — **Consumers affected:** —
    — **Done:** slash-form sweep = only the two enumerated narrative survivors (bats :4 -v2 history, decisions.md:7); my own new bats comment reworded to drop the slash form; JSON + contract test re-verified; files: tests/test_v2_pipeline_contract.bats, PLANS/PLAN-774.md; fixes: 2 (false-CLEAN from a grep-flag error caught by re-running with rg globs; allowed-list refinement for the two narrative survivors)

### Phase 4: Issue disposition + final gates
- [x] **4.1** Verify betekk/canvastekk-tracker#4000 ("[SKILLS] worktree-pipeline-skill: accept tracker#N and repo/tracker#N ticket refs", OPEN) against the shipped tracker#N override (`skills/worktree-pipeline-skill/SKILL.md` tracker-repo section — `WORKTREE_PIPELINE_TRACKER_REPO` env override + fully-qualified `<owner/name>#N` TICKET_ID); close #4000 with a completion comment if covered, else fold the remainder into this PR and note it in the body
    — **Why:** the open enhancement targets the same ref forms this PR touches — silent drift either way (re-pointed from the mis-cited darellchua2/civiltekk-skills#4000, which does not exist — review F4)
    — **Done when:** tracker#4000 closed with an evidence comment, or the PR body names the uncovered remainder (never silent)
    — **Consumers affected:** tracker#4000 subscribers
    — **Done:** tracker#4000 verified delivered on origin/dev (regex :33, taxonomy :37, override section :55-68 — predates this PR) and closed with an evidence comment; files: — (gh-side); fixes: none
- [x] **4.2** Final gates: `node installer/build-registry.mjs --check` + full `bats tests/`
    — **Why:** pre-PR verification contract
    — **Done when:** both exit 0
    — **Consumers affected:** release pipeline
    — **Done:** registry check clean (agents=34, skills=79, no drift) + full bats 820/820 exit 0 — ticket exit gate tier=full; files: —; fixes: none

## Technical Notes
- `deploy/setup.sh` copies the config verbatim and names no command — no setup.sh change (verified 2026-09-12).
- The user-space command-key deletion belongs to betekk/canvastekk-tracker#4466 (installer wave), NOT this PR.
- `worktree-pipeline-preview` stays (agent: plan). The `agent: build` pin retires with the command (D2, user-approved; LEARNINGS note 3.3).
- No commitlint config in this repo — the §Commit-message gate's footer rule still applies (`Refs:` footer only, never inline).

## Dependencies
- Companion breaking change betekk/betekk-skills#129 (`dev-uat-promotion-skill` deletion) — independent PRs; this repo's cross-repo pointer fixes (2.2, 2.3) land here regardless of merge order.
- Epic: betekk/canvastekk-tracker#4462.

## Risks & Mitigation
- Contract-test retarget misses a pin → Phase 1.3 full-suite gate catches it before push.
- Stray command strings in docs → Phase 3.4 sweep gate (slash-form; bare-form survivors enumerated).
- tracker#4000 uncovered remainder → explicit PR-body note (never silent).

## Trace

_Gate memos append here per verification-loop-skill §Gate memo; the final `GATE <short-sha> tier=full` line for the pushed SHA is the Step 10a citation._
LOG review round 1 (Step 9, code-review-subagent): 0 Critical / 1 Major / 3 Minor. Major fixed (README count word + positional referent after the row removal); Minors applied (Step 4 tense; betekk successor names verified present in betekk-skills/skills/ — betekk-deploy-sequencing, betekk-promotion-skill; PLAN atomicity covered by the Step 7 architecture review). 3 gate-promotion captures promoted into §6d rules 5/7 (count-word/referent sweep + phrase-pin robustness; pinned-artifact deletion re-points pins + absence guard).
GATE 025c45b6 tier=full lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — post-review-fix re-gate (registry clean, 820/820)
GATE b3dcd904 tier=full lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — ticket exit gate (registry clean, 820/820)
GATE db087d6b tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a
GATE 0818801a tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a
LOG fix-on-fail attempt 1 (Phase 1): opt-in arm-sentence grep pinned a phrase that wraps across lines on dev — re-pinned the unwrapped part; contract test green after fix, full suite re-run green.
GATE 5431fff5 tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a
