# PLAN: Lean skill profile includes the skills its own skills require

**Branch**: feat/752
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/752
**Base**: dev

## Acceptance Criteria

- [x] Every skill a lean skill requires is itself in lean: `civiltekk-pr-workflow-skill`, `architecture-review-skill` and `solution-docs-skill` join `deploy/skill-profiles.json` `lean` (50 → 53).
- [ ] `worktree-pipeline-skill` declares its hard dependencies as a `requiresSkills` edge (`plan-execution-skill`, `code-review-inline-skill`, `civiltekk-pr-workflow-skill`), mirrored by a `HANDOFF5` pair in the isolation guard; `architecture-review-skill` stays a soft route.
- [x] A test fails when a lean skill's declared `requiresSkills` target is missing from lean.
- [ ] Count literals (README, `skill_profiles.bats`) and the AGENTS.md isolation-contract text match; the bats suites below pass.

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

- [ ] **2.1** Make the map==guard pin in `tests/test_requires_skills.bats` derive every `^HANDOFF[0-9]+_(OWNER|TARGETS)=` pair from the guard instead of literal `HANDOFF1..4`, and make `tests/test_skill_isolation.bats` consume its pairs the same derived way.
    — **Why:** with literal enumeration a new pair can be defined but unwired, or exist in the guard but not the map, and both suites stay green (review finding 2).
    — **Done when:** adding a scratch `HANDOFF9` pair to a copy of the guard without a map entry makes the pin fail; both suites pass unchanged on the current pairs.
    — **Consumers affected:** isolation contract; dependency-map consumers.
- [ ] **2.2** In the same commit as 2.1, add `HANDOFF5_OWNER="worktree-pipeline-skill"` / `HANDOFF5_TARGETS="plan-execution-skill code-review-inline-skill civiltekk-pr-workflow-skill"` to the guard and the matching `requiresSkills` entry to `installer/dependency-map.json`.
    — **Why:** `add worktree-pipeline-skill` should install the skills it aborts without (1 → 10 skills, per review); guard and map must land together.
    — **Done when:** `bats tests/test_skill_isolation.bats tests/test_requires_skills.bats` pass and `init.mjs add worktree-pipeline-skill --project <tmp> --dry-run` lists the three targets plus their own deps.
    — **Consumers affected:** installer add; `installer/deploy-plan-items.mjs` / `deploy/setup.sh --select` (verify they read the map, not a fixed list).
- [ ] **2.3** Update every enumeration of the pairs: AGENTS.md §Skill Isolation Contract (the "sole declared exception" sentence and `HANDOFF1`–`HANDOFF4`), `installer/dependency-map.json` `$comment`, `tests/test_requires_skills.bats:7-9`, `tests/test_requirements_inline_skill.bats:7`.
    — **Why:** the contract text lists the declared exceptions; stale lists mislead maintainers and audits.
    — **Done when:** `rg -n "HANDOFF1.{0,4}HANDOFF4|HANDOFF\{1,2\}|sole declared exception"` outside `PLANS/`, `CHANGELOG.md` and `LEARNINGS/` returns nothing stale.
    — **Consumers affected:** maintainers; audits.

### Phase 3: Verification

- [ ] **3.1** Run the full bats loop exactly as CI does, plus `node installer/build-registry.mjs --check`.
    — **Why:** `release.yml` runs every `tests/*.bats` on PRs to `dev`; profile, isolation and installer tests share these files.
    — **Done when:** `for f in tests/*.bats; do bats "$f" || exit 1; done` passes and the registry check is clean without regenerating `registry.json` (open PR #738 also touches it).
    — **Consumers affected:** none (verification).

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
