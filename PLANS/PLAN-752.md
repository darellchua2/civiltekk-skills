# PLAN: Lean skill profile includes the skills its own skills require

**Branch**: feat/752
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/752
**Base**: dev

## Acceptance Criteria

- [x] Every skill a lean skill requires is itself in lean: `civiltekk-pr-workflow-skill`, `architecture-review-skill` and `solution-docs-skill` join `deploy/skill-profiles.json` `lean` (50 → 53).
- [x] `worktree-pipeline-skill` declares its hard dependencies as a `requiresSkills` edge (`plan-execution-skill`, `code-review-inline-skill`, `civiltekk-pr-workflow-skill`), mirrored by a `HANDOFF5` pair in the isolation guard; `architecture-review-skill` stays a soft route.
- [x] A test fails when a lean skill's declared `requiresSkills` target is missing from lean.
- [x] Count literals (README, `skill_profiles.bats`) and the AGENTS.md isolation-contract text match; the bats suites below pass.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/skill-profiles.json` (`lean`) | the skills exist on disk and in `deploy/opencode.json` allows (true for all three) | `deploy/apply-skill-profile.mjs` → every lean deploy; `tests/skill_profiles.bats`; `tests/test_count_drift.bats`; `tests/test_reconcile_skill_allows.bats` | med: changes what every default deploy allows |
| `tests/skill_profiles.bats` | lean list | CI/local gate | low |
| `README.md` §Skill profiles (count literal) | lean length | `tests/test_count_drift.bats`; readers | low |
| `installer/dependency-map.json` `requiresSkills` | `HANDOFF5` pair in the guard | `installer/init.mjs` add (auto-installs prerequisites); `tests/test_requires_skills.bats` | med: `add worktree-pipeline-skill` now pulls 3 more skills (+ their own deps) |
| `tests/test_skill_isolation.bats` (`HANDOFF5_*`) | — | the isolation contract; `tests/test_requires_skills.bats` | med: widens the cross-skill allowlist by one owner |
| `tests/test_requires_skills.bats` (map == guard) | `HANDOFF5` | gate | low |
| `tests/test_v2_pipeline_contract.bats` (lean pin) | lean list | gate | low |
| `installer/deploy-plan-items.mjs`, `deploy/setup.sh --select` | dependency map | interactive deploy selection | low: verify they read the map |
| `AGENTS.md` §Skill Isolation Contract | `HANDOFF5` | maintainers, `civiltekk-skills-assistant` audits | low |

## Implementation Phases

### Phase 1: Close the lean profile (test first)

- [x] **1.1** Add a `tests/skill_profiles.bats` case asserting lean is closed under `installer/dependency-map.json` `requiresSkills` (for every lean owner, every target is in lean), plus a negative fixture proving the check reports a removed target.
    — **Why:** nothing enforced closure, which is how the gap shipped; written first so it fails on today's tree.
    — **Done when:** the case FAILS on the unmodified lean list (reports `solution-docs-skill`) and the negative fixture reports its removed target.
    — **Consumers affected:** gate only.
    — **Done:** failing-first on the unmodified list (50 keys): `not ok 1 skill-profiles: lean is closed under requiresSkills` — "required skill refused by lean (owner -> target): requirements-inline-skill -> solution-docs-skill"; negative fixture ok in the same run — "removed testing-inline-skill from lean; guard reported: plan-execution-skill -> testing-inline-skill". Files: tests/skill_profiles.bats (helper `lean_closure_gaps`, 2 cases, header items 7–8); fixes: none
- [x] **1.2** Add a lean-membership pin for the pipeline's named skills to `tests/test_v2_pipeline_contract.bats` (pattern: `tests/test_code_review_inline_skill.bats:61`): `worktree-pipeline-skill`, `plan-execution-skill`, `code-review-inline-skill`, `civiltekk-pr-workflow-skill`, `architecture-review-skill` are in lean and have shipped allows.
    — **Why:** `architecture-review-skill` is a soft route with no map edge, so the closure test alone stays green if it is dropped (review finding 1).
    — **Done when:** the pin FAILS on the unmodified lean list (missing `civiltekk-pr-workflow-skill`, `architecture-review-skill`).
    — **Consumers affected:** gate only.
    — **Done:** failing-first on the unmodified list: `not ok 4 pipeline: named skills are lean-visible with shipped allows` — "not in lean: civiltekk-pr-workflow-skill, architecture-review-skill; no shipped allow: none" (11 pre-existing cases ok). Files: tests/test_v2_pipeline_contract.bats; fixes: none
- [x] **1.3** Add `civiltekk-pr-workflow-skill`, `architecture-review-skill` and `solution-docs-skill` to `lean` in `deploy/skill-profiles.json`, and update the count literals: `tests/skill_profiles.bats` (header, count test, apply test expected output) and README §Skill profiles `(50 primary-visible skills` → 53.
    — **Why:** lean skills need them, a `deny *` profile refuses anything unlisted, and the count tests pin the literal.
    — **Done when:** `lean` has 53 unique keys; 1.1 and 1.2 now pass; `bats tests/skill_profiles.bats tests/test_count_drift.bats tests/test_v2_pipeline_contract.bats` pass.
    — **Consumers affected:** every lean deploy; readers of README.
    — **Done:** lean 50 → 53 (length 53, 53 unique; closure gaps `[]`); all six 50-literals moved to 53 (skill_profiles.bats header ×2, count test name + `-eq`, apply test name + expected string) and README:243; the three suites pass 29/29. Landed atomically with 1.1/1.2 in one `fix(deploy)` commit so no commit in the history is red. Files: deploy/skill-profiles.json (3 keys + `_comment` names the closure rule), tests/skill_profiles.bats, README.md, PLANS/PLAN-752.md; fixes: none

### Phase 2: Declare the pipeline's hard dependencies (one commit)

- [x] **2.1** Make the map==guard pin in `tests/test_requires_skills.bats` derive every `^HANDOFF[0-9]+_(OWNER|TARGETS)=` pair from the guard instead of literal `HANDOFF1..4`, and make `tests/test_skill_isolation.bats` consume its pairs the same derived way.
    — **Why:** with literal enumeration a new pair can be defined but unwired, or exist in the guard but not the map, and both suites stay green (review finding 2).
    — **Done when:** adding a scratch `HANDOFF9` pair to a copy of the guard without a map entry makes the pin fail; both suites pass unchanged on the current pairs.
    — **Consumers affected:** isolation contract; dependency-map consumers.
    — **Done:** HANDOFF9 negative check (run before 2.2, on the four current pairs): guard copied and `HANDOFF9_OWNER="scratch-owner-skill"` / `HANDOFF9_TARGETS="scratch-target-skill"` appended → the pin exits 1 with "guard pair HANDOFF9 (scratch-owner-skill -> scratch-target-skill) has no matching requiresSkills entry (map has: (none))"; the same derivation on the real guard exits 0 ("ok: 4 handoff pairs mirrored (HANDOFF1..HANDOFF4)"). Both suites pass unchanged on the current pairs: 11/11 (was 4 + 5; +2 negative fixtures, incl. the map→guard direction). Isolation guard consumes by derivation — no skill makes a sibling path ref inside a runtime carrier today, so a synthetic two-skill catalog was used: copy of the guard without HANDOFF9 flags `scratch-owner-skill -> scratch-target-skill`; the same copy with the pair appended passes; a copy naming a different owner fails again. Files: tests/test_requires_skills.bats (helper `handoff_map_diff` <guard> <depmap>, both directions), tests/test_skill_isolation.bats (sibling-paths test parses its own var block via `$BATS_TEST_FILENAME`; 8 positional argv removed); fixes: none
    — **Review fix:** both derivations now carry ONE strict parser block, byte-identical (`# HANDOFF-PAIRS-BEGIN` … `-END`, 64 lines, pinned by `requires_skills_handoff_parser_is_the_isolation_guards_parser`). Same rules in both, nothing skipped: pair number defined twice, half-defined pair, OWNER naming ≠1 skill, OWNER declared by two pairs (sorted-numeric iteration, so 10 is blamed over 2), and a HANDOFF line that is not a strict OWNER/TARGETS definition (the old isolation parser ignored those and silently dropped half-defined pairs, and resolved a shared owner by hash order; the pin kept the higher number). The isolation scan is now `scan_sibling_skill_paths [guard] [skills root]` (defaults: this file, `skills`); a malformed var block fails it with "Malformed handoff var block in …:" and the reason. Evidence: the five shapes are rejected with identical messages by both derivations (isolation and pin fixtures, each on a reference-free catalog / empty map); mutation checks — dropping the shared-OWNER rule, skipping a half-defined pair, crashing on one, disabling the permit, disabling the violation report — each turn exactly the matching fixture red, and any parser edit trips the identity pin. Committed permit-path fixture `skill_isolation_declared_pair_permits_a_sibling_ref_negative_fixture`: synthetic catalog where `scratch-owner-skill` carries `skills/scratch-target-skill/` in a fenced block — "pair removed (this file's var block): Sibling skill path refs outside the declared handoffs: …/skills/scratch-owner-skill/SKILL.md:9: 'skills/scratch-target-skill/' (scratch-owner-skill -> scratch-target-skill)"; with `HANDOFF9` A→B appended to a copy of the var block: "ok". Real-catalog test unchanged in behaviour. dependency-map `$comment` says "the numbered HANDOFF<n> pairs" (range dropped); AGENTS.md contract sentence states the shared strict rules. Guard family 25/25, related suites 148/148. Files: tests/test_skill_isolation.bats, tests/test_requires_skills.bats, installer/dependency-map.json, AGENTS.md; fixes: see above
- [x] **2.2** In the same commit as 2.1, add `HANDOFF5_OWNER="worktree-pipeline-skill"` / `HANDOFF5_TARGETS="plan-execution-skill code-review-inline-skill civiltekk-pr-workflow-skill"` to the guard and the matching `requiresSkills` entry to `installer/dependency-map.json`.
    — **Why:** `add worktree-pipeline-skill` should install the skills it aborts without (1 → 10 skills, per review); guard and map must land together.
    — **Done when:** `bats tests/test_skill_isolation.bats tests/test_requires_skills.bats` pass and `init.mjs add worktree-pipeline-skill --project <tmp> --dry-run` lists the three targets plus their own deps.
    — **Consumers affected:** installer add; `installer/deploy-plan-items.mjs` / `deploy/setup.sh --select` (verify they read the map, not a fixed list).
    — **Done:** both suites pass 11/11 (pin: "ok: 5 handoff pairs mirrored (HANDOFF1..HANDOFF5)"). `node installer/init.mjs add worktree-pipeline-skill --project <tmp> --dry-run` exits 0, writes nothing, and lists 10 skills: worktree-pipeline-skill + the three targets + their own deps (testing-inline, linting-inline, civiltekk-documentation-inline, responsive-audit-inline via plan-execution-skill; reviewer-baseline, language-review-checklists via code-review-inline-skill); `--no-deps` still yields 1. Before (map at 4c1d6e73) the same resolver returned 1 skill. Consumers read the map: `deploy/tui.mjs select-items --print-plan --skills worktree-pipeline-skill` (deploy-plan-items.mjs) lists the 10 with `locked-by:worktree-pipeline-skill`; `setup.sh --select` installs direct picks and leaves the closure to `init.mjs add` (deploy/setup.sh `deploy_selected_group`). Files: tests/test_skill_isolation.bats, installer/dependency-map.json; fixes: none. SKILL.md prose untouched — its preflight already names exactly these three as hard deps
- [x] **2.3** Update every enumeration of the pairs: AGENTS.md §Skill Isolation Contract (the "sole declared exception" sentence and `HANDOFF1`–`HANDOFF4`), `installer/dependency-map.json` `$comment`, `tests/test_requires_skills.bats:7-9`, `tests/test_requirements_inline_skill.bats:7`.
    — **Why:** the contract text lists the declared exceptions; stale lists mislead maintainers and audits.
    — **Done when:** `rg -n "HANDOFF1.{0,4}HANDOFF4|HANDOFF\{1,2\}|sole declared exception"` outside `PLANS/`, `CHANGELOG.md` and `LEARNINGS/` returns nothing stale.
    — **Consumers affected:** maintainers; audits.
    — **Done:** the rg check returns no match (exit 1), also with `--hidden --no-ignore`; baseline was 3 hits (AGENTS.md:26, test_requires_skills.bats:7 and :67). AGENTS.md now lists all five declared exceptions (the "sole" sentence had been stale since #635) and `HANDOFF1`–`HANDOFF5`; dependency-map `$comment` rewritten (it named a retired `HANDOFF3_OWNERS` multi-owner shape and a HANDOFF5 that never existed); test_requires_skills.bats header describes the derivation; test_requirements_inline_skill.bats:7 said HANDOFF5 where the requirements pair is HANDOFF4 — corrected. Files: AGENTS.md, installer/dependency-map.json, tests/test_requires_skills.bats, tests/test_requirements_inline_skill.bats; fixes: none. Residual (outside this plan, by number only): the per-family greps at test_code_review_inline_skill.bats:48 and test_requirements_inline_skill.bats:52 still cite HANDOFF2/HANDOFF4 literally — valid while pairs are appended, never renumbered

### Phase 3: Verification

- [x] **3.1** Run the full bats loop exactly as CI does, plus `node installer/build-registry.mjs --check`.
    — **Why:** `release.yml` runs every `tests/*.bats` on PRs to `dev`; profile, isolation and installer tests share these files.
    — **Done when:** `for f in tests/*.bats; do bats "$f" || exit 1; done` passes and the registry check is clean without regenerating `registry.json` (open PR #738 also touches it).
    — **Consumers affected:** none (verification).
    — **Done:** run on the pushed head 9676f642 with a clean tree: the CI loop exited 0 — 63 files, TAP plan 767 = 766 ok + 1 skipped, 0 not ok, every file's plan equal to its ok count (1065 s). The one skip is the machine-state condition at tests/test_setup_flavor.bats:88 ("Desktop CLI is the PATH owner on this machine"), a file this branch does not touch. `node installer/build-registry.mjs --check`: "registry OK (agents=34, skills=79, no drift)"; registry.json not regenerated (no diff vs origin/dev). `git diff --check` clean, bare and over the branch's commits (origin/dev...HEAD). No pre-existing failures. Files: PLANS/PLAN-752.md; fixes: none

## Technical Notes

- All three skills already have shipped allows in `deploy/opencode.json`, so only the lean list changes on the deploy side.
- `architecture-review-skill` is a soft route of the pipeline (inline Step 7) and is added to lean for usability, not as an edge.
- `release.yml` runs every `tests/*.bats` on PRs to `dev`: that is the PR CI the merge watcher waits on.
- Plan review (architecture-review-subagent, approve-with-changes): findings 1-3, 5-6 applied above. Requirements gaps answered with the reviewer's recommendation: named non-edge dependencies get a lean-membership pin now (a named-load audit is a follow-up); a `responsive-audit-inline-skill` → `playwright-responsive-audit-skill` edge is a follow-up under #736 (lean already contains both).

## Dependencies

Related: #736 (missing-dependency install offer; adds no map edges), #625. Open PR #738 touches `installer/registry.json`: re-check overlap before the PR if the registry is regenerated here.

## Risks & Mitigation

- Lean grows by three descriptions (~270 tokens at startup): accepted; the alternative is refused skills.
- `add worktree-pipeline-skill` now installs more: intended (it is unusable without them); `--no-deps` still opts out.

## Trace

LOG Full verification at exit: deploy profile and installer dependency edges change.
- GATE 9676f642 tier=full phase=3: lint=t (git diff --check) typecheck=n.a build=n.a unit=t (all tests/*.bats; registry --check) e2e=n.a.
- GATE 92df02d0 tier=full phase=review: lint=t (git diff --check) typecheck=n.a build=n.a unit=t (all tests/*.bats: 781 ok, 0 not ok, 1 skip; registry --check) e2e=n.a.
