# PLAN: Lean skill profile includes the skills its own skills require

**Branch**: feat/752
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/752
**Base**: dev

## Acceptance Criteria

- [ ] Every skill a lean skill requires is itself in lean: `civiltekk-pr-workflow-skill`, `architecture-review-skill` and `solution-docs-skill` join `deploy/skill-profiles.json` `lean` (50 → 53).
- [ ] `worktree-pipeline-skill` declares its hard dependencies as a `requiresSkills` edge (`plan-execution-skill`, `code-review-inline-skill`, `civiltekk-pr-workflow-skill`), mirrored by a `HANDOFF5` pair in the isolation guard; `architecture-review-skill` stays a soft route.
- [ ] A test fails when a lean skill's declared `requiresSkills` target is missing from lean.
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
| `AGENTS.md` §Skill Isolation Contract | `HANDOFF5` | maintainers, `civiltekk-skills-assistant` audits | low |

## Implementation Phases

### Phase 1: Close the lean profile

- [ ] **1.1** Add `civiltekk-pr-workflow-skill`, `architecture-review-skill` and `solution-docs-skill` to `lean` in `deploy/skill-profiles.json`.
    — **Why:** lean skills (`worktree-pipeline-skill`, `requirements-inline-skill`) need them, and a `deny *` profile refuses anything unlisted.
    — **Done when:** `lean` has 53 unique keys, each present on disk and in `deploy/opencode.json` skill allows.
    — **Consumers affected:** every lean deploy; skill-profile and count-drift tests.
- [ ] **1.2** Update the lean count literals: `tests/skill_profiles.bats` (header, count test, apply test expected output) and README §Skill profiles `(50 primary-visible skills` → 53.
    — **Why:** the count tests pin the literal; drift fails them.
    — **Done when:** `bats tests/skill_profiles.bats tests/test_count_drift.bats` pass.
    — **Consumers affected:** readers of README.
- [ ] **1.3** Add a `tests/skill_profiles.bats` case asserting lean is closed under `installer/dependency-map.json` `requiresSkills` (for every lean owner, every target is in lean), plus a negative fixture proving the check catches a removed target.
    — **Why:** nothing enforced closure, which is how the gap shipped.
    — **Done when:** the case passes on the fixed list and the negative fixture reports the missing target.
    — **Consumers affected:** gate only.

### Phase 2: Declare the pipeline's hard dependencies

- [ ] **2.1** Add `HANDOFF5_OWNER="worktree-pipeline-skill"` / `HANDOFF5_TARGETS="plan-execution-skill code-review-inline-skill civiltekk-pr-workflow-skill"` to `tests/test_skill_isolation.bats`, wired into every place the guard consumes `HANDOFF1..4`.
    — **Why:** the guard pairs are the source of truth for cross-skill edges (AGENTS.md §Skill Isolation Contract); the map must not get an edge the guard lacks.
    — **Done when:** `bats tests/test_skill_isolation.bats` passes with the new pair consumed.
    — **Consumers affected:** isolation contract; `test_requires_skills.bats`.
- [ ] **2.2** Add the matching `worktree-pipeline-skill` entry to `installer/dependency-map.json` `requiresSkills`, and extend `tests/test_requires_skills.bats` map==guard check to `HANDOFF5`.
    — **Why:** `add worktree-pipeline-skill` should install the skills it aborts without, and the closure test (1.3) then covers them.
    — **Done when:** `bats tests/test_requires_skills.bats` passes, and `init.mjs add worktree-pipeline-skill --project <tmp> --dry-run` lists the three targets.
    — **Consumers affected:** installer add; anyone installing the pipeline skill.
- [ ] **2.3** Update AGENTS.md §Skill Isolation Contract to name the `HANDOFF5` exception (`HANDOFF1`–`HANDOFF5`), and any `$comment`/prose that enumerates the pairs.
    — **Why:** the contract text lists the declared exceptions; it must match the guard.
    — **Done when:** `rg -n "HANDOFF1.{0,3}HANDOFF4"` finds no stale enumerations outside `PLANS/`/`CHANGELOG.md`.
    — **Consumers affected:** maintainers; audits.

### Phase 3: Verification

- [ ] **3.1** Run the affected suites and the registry check on the final tree.
    — **Why:** profile, isolation and installer tests share these files.
    — **Done when:** `bats tests/skill_profiles.bats tests/test_count_drift.bats tests/test_reconcile_skill_allows.bats tests/test_skill_isolation.bats tests/test_requires_skills.bats tests/test_requirements_inline_skill.bats tests/test_code_review_inline_skill.bats` pass and `node installer/build-registry.mjs --check` is clean (or the regenerated `registry.json` is committed).
    — **Consumers affected:** none (verification).

## Technical Notes

- All three skills already have shipped allows in `deploy/opencode.json`, so only the lean list changes on the deploy side.
- `architecture-review-skill` is a soft route of the pipeline (inline Step 7) and is added to lean for usability, not as an edge.
- No PR CI in this repo (only `pr-conflict-labeler.yml`, `release.yml`): the gate is the local bats run.

## Dependencies

Related: #736 (missing-dependency install offer; adds no map edges), #625. Open PR #738 touches `installer/registry.json`: re-check overlap before the PR if the registry is regenerated here.

## Risks & Mitigation

- Lean grows by three descriptions (~270 tokens at startup): accepted; the alternative is refused skills.
- `add worktree-pipeline-skill` now installs more: intended (it is unusable without them); `--no-deps` still opts out.

## Trace

LOG Full verification at exit: deploy profile and installer dependency edges change.
