# PLAN: PLAN steps must name checks that fail before the edit

**Branch**: feat/758
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/758
**Base**: dev

## Acceptance Criteria

- [x] §6c lists both rules; §6d's self-check names them
- [x] Registry, count and pipeline contract tests pass (registry regenerated only if `--check` reports drift)
- [x] The full `tests/*.bats` loop passes

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/worktree-pipeline-skill/SKILL.md` §6c/§6d | — | every pipeline run's PLAN authoring; `tests/test_v2_pipeline_contract.bats`, `tests/test_tiered_gating.bats` (grep this file) | low: two authoring rules, one self-check item |
| `tests/test_v2_pipeline_contract.bats` | the §6c/§6d text | gate | low |
| `installer/registry.json` | skill body (only if `--check` drifts) | installer, catalog | low; open PR #738 also touches it |

## Implementation Phases

### Phase 1: Rules and their pin

- [x] **1.1** Add a `tests/test_v2_pipeline_contract.bats` case pinning both rules in §6c ("fails on the unmodified tree", "committed negative fixture") and their §6d self-check item.
    — **Why:** the rule this ticket adds applies to itself: the pin must exist and fail before the skill text changes.
    — **Done when:** the case FAILS on the unmodified `SKILL.md`.
    — **Consumers affected:** gate only.
    — **Done:** `pipeline: step authoring rules demand checks that can fail (#758)` added; it failed on the unmodified SKILL.md (`not ok 1`); files: `tests/test_v2_pipeline_contract.bats`; fixes: none
- [x] **1.2** Add the two rules to §6c "Step authoring rules" and a matching check to §6d item 4 in `skills/worktree-pipeline-skill/SKILL.md`.
    — **Why:** both lessons recurred in reviews (#703, #752) without a gate.
    — **Done when:** 1.1 passes and `bats tests/test_v2_pipeline_contract.bats tests/test_tiered_gating.bats` pass.
    — **Consumers affected:** PLAN authoring in every pipeline run.
    — **Done:** §6c gains "Checks that can fail" and "Derived guards carry their fixture"; §6d item 4 names both; contract + tiered-gating suites 36/36; files: `skills/worktree-pipeline-skill/SKILL.md`; fixes: rewrapped one line so "committed negative fixture" sits on one line for the grep pin

### Phase 2: Verification

- [x] **2.1** Run `node installer/build-registry.mjs --check` (regenerate and commit `registry.json` only if it reports drift) and the full `tests/*.bats` loop.
    — **Why:** skill prose edits can drift the registry; the loop is the PR CI.
    — **Done when:** registry check clean and the loop reports 0 not ok.
    — **Consumers affected:** none (verification).
    — **Done:** registry `--check` clean (no regeneration, no overlap with #738); full loop on `5e14fb13`: 63 files, 785 ok, 0 not ok, 1 skip; files: none; fixes: none

## Technical Notes

Rules wording follows the #752 review evidence recorded in `docs/decisions.md`.

## Dependencies

None.

## Risks & Mitigation

- Registry drift would overlap open PR #738: only regenerate if `--check` demands it.

## Trace

LOG Full verification at exit: a deployed skill's text changes.
- GATE 5e14fb13 tier=full phase=2: lint=t (git diff --check) typecheck=n.a build=n.a unit=t (all tests/*.bats: 785 ok, 0 not ok, 1 skip; registry --check) e2e=n.a.
